#!/usr/bin/env bash
# Usage: sys-branch.sh <-l | -d BRANCH... | --delete-all | -h>   (no arguments: shows this usage)
#   Deletes local branches whose work has landed in a main branch. A branch is
#   deletable only when ALL of these hold:
#     1. No pull request: it is merged, rebased or squashed into a MAIN_BRANCH.
#        With a pull request: that PR is merged and its head is the branch tip.
#     2. The branch is in sync with its remote copy: neither ahead of it nor behind it.
#   The script refuses to run while there is uncommitted work. It never touches the
#   remote branch.
#   -l, --list        Table of every local branch: Locked (MAIN_BRANCHES), Keep, Delete
#   -d, --delete BRANCH...
#                     Delete the listed local branches that are deletable; the others are
#                     reported and left alone (exit 1). When the current branch is among
#                     those deleted, switches to the default branch and fast-forwards it first.
#   --delete-all      Delete every branch --list marks Delete. Takes no branch names.
#   -h, --help        Show this help
#
# Layout: constants, argument parsing, repository setup, git checks, pull request lookup,
# classification, table rendering, the --list and delete flows, then main() at the bottom.
# Speed: spawning a process costs ~25 ms here, so git facts are read in two calls for all
# branches and pull requests in one GraphQL call (one gh pr list per branch is the fallback).

set -euo pipefail

# ----------------------------------------------------------------------- helpers
# Colors, icons and one-line loggers; every helper prints its message verbatim (%s).
GREEN="\033[32m"
YELLOW="\033[93m"
RED="\033[31m"
CYAN="\033[0;36m"
RESET="\033[0m"

ICON_SUCCESS="🟢"
ICON_WARN="🟡"
ICON_ERROR="🔴"
ICON_INFO="💡"

# log_message "message" "color" "icon" — one colored line with an icon prefix.
log_message() { printf '%b%s %s%b\n' "$2" "$3" "$1" "${RESET}"; }
warning()     { log_message "$*" "${YELLOW}" "${ICON_WARN}"; }
error()       { log_message "$*" "${RED}" "${ICON_ERROR}"; }
info()        { log_message "$*" "${CYAN}" "${ICON_INFO}"; }
# error_abort "message" — print an error, then exit 1.
error_abort() { error "$*"; exit 1; }

# ------------------------------------------------------------------- constants
MAIN_BRANCHES=(master main)
GH_TIMEOUT="${GH_TIMEOUT:-20}"   # seconds each gh call may take before it is killed
PARALLEL_JOBS=8                  # branches classified at the same time
PR_CHUNK=50                      # branches asked about per GraphQL call
PR_PER_BRANCH=100                # pull requests read per branch
PR_FIELDS='number state headRefName headRefOid headRepositoryOwner{login}'
PR_JQ='.data.repository | to_entries[] | .value.nodes[] | "\(.headRefName) \(.state) \(.headRefOid) \(.number) \(.headRepositoryOwner.login // "-")"'

# Table cells reuse the icons above; the lock is the only one they lack.
ICON_LOCK="🔒"
A_LOCKED="${ICON_LOCK} Locked" A_KEEP="${ICON_SUCCESS} Keep" A_DELETE="${ICON_ERROR} Delete"   # Action column cells
M_YES="${ICON_SUCCESS}" M_NO="${ICON_ERROR}" M_LOCK="${ICON_LOCK}" M_UNKNOWN="${ICON_WARN}"   # Merged column cells
WIDE_ICONS=("${ICON_LOCK}" "${ICON_SUCCESS}" "${ICON_ERROR}" "${ICON_WARN}")                  # every icon above is 2 columns wide

# State shared between functions: set once by the setup functions, read afterwards.
MODE=""             # list | delete | delete-all
TARGETS=()          # branch names after --delete
DEFAULT_BRANCH=""   # this repo's main branch (main or master)
MAIN_REF=""         # ref work lands in: origin/<default> when it exists, else <default>
BASE_REF=""         # origin/<default>, the ref the default branch is fast-forwarded to
ORIGIN_OWNER=""     # owner of origin when it is a github.com URL, else ""
RES_DIR=""          # directory holding the parallel classification results
HAVE_GH=false       # gh is installed
PR_DIR=""           # scratch directory for gh output and the per-branch lookup cache
PR_DATA=""          # PRs found so far, "<branch> <STATE> <headOid> <number>" per line, newest first
PR_SEEN=$'\n'       # branches PR_DATA answers for (newline-delimited, with leading newline)
PR_TIMED_OUT=false  # the single lookup timed out: branches it did not cover are reported unknown

# ------------------------------------------------------------------- arguments
usage() {
    printf "Usage: %s <-l | -d BRANCH... | --delete-all | -h>\n" "$(basename "$0")"
    printf "  -l, --list           Table of all local branches: Locked, Keep, Delete (read-only)\n"
    printf "  -d, --delete BRANCH...  Delete the listed branches that are deletable\n"
    printf "  --delete-all         Delete every branch --list marks Delete (no branch names allowed)\n"
    printf "  -h, --help           Show this help\n"
    exit "${1:-0}"
}

# parse_args ARG... — sets MODE and TARGETS; prints usage and exits on any misuse.
parse_args() {
    [[ $# -gt 0 ]] || usage 1

    local list=false del=false del_all=false modes=0
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -d|--delete)
                del=true; shift
                while [[ $# -gt 0 && "$1" != -* ]]; do TARGETS+=("$1"); shift; done
                continue ;;
            --delete-all) del_all=true ;;
            -l|--list)    list=true ;;
            -h|--help)    usage ;;
            -*) warning "Unknown option: $1"; usage 1 ;;
            *)
                if "${del_all}"; then warning "--delete-all does not accept a list of branches: $1"
                else warning "Unexpected argument: $1 (branch names only follow --delete)"; fi
                usage 1 ;;
        esac
        shift
    done

    if "${list}"; then MODE=list; modes=$(( modes + 1 )); fi
    if "${del}"; then MODE=delete; modes=$(( modes + 1 )); fi
    if "${del_all}"; then MODE=delete-all; modes=$(( modes + 1 )); fi
    (( modes <= 1 )) || { warning "--list, --delete and --delete-all cannot be combined."; usage 1; }
    if [[ "${MODE}" == delete ]] && (( ${#TARGETS[@]} == 0 )); then
        warning "--delete needs at least one branch name."; usage 1
    fi
}

# ------------------------------------------------------------ repository setup
# ref_exists REF — true when REF resolves to an object.
ref_exists() { git rev-parse --verify --quiet "$1" >/dev/null; }

# is_main NAME — true when NAME is one of MAIN_BRANCHES.
is_main() {
    local m
    for m in "${MAIN_BRANCHES[@]}"; do [[ "$1" == "${m}" ]] && return 0; done
    return 1
}

# is_locked NAME — main branches and this repo's default branch are never deleted.
is_locked() { [[ "$1" == "${DEFAULT_BRANCH}" ]] || is_main "$1"; }

require_clean_repo() {
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || error_abort "Not inside a git repository."
    [[ -z "$(git status --porcelain)" ]] || error_abort "Uncommitted work: commit or stash it before running."
}

fetch_origin() {
    info "Fetching origin..."
    git fetch --quiet origin || error_abort "Could not fetch origin."
}

# resolve_origin_owner — a pull request whose head is a same-named branch on someone else's
# fork is not this branch's pull request, so remember who owns origin.
resolve_origin_owner() {
    local url
    url="$(git config --get remote.origin.url 2>/dev/null || true)"
    if [[ "${url}" =~ github\.com(:|/)([A-Za-z0-9._-]+)/[^/]+$ ]]; then
        ORIGIN_OWNER="${BASH_REMATCH[2]}"
    fi
}

# resolve_default_branch — sets DEFAULT_BRANCH, MAIN_REF and BASE_REF. origin's HEAD decides;
# without it (or when it names a missing branch) main is preferred over master.
resolve_default_branch() {
    local m
    DEFAULT_BRANCH="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)"
    DEFAULT_BRANCH="${DEFAULT_BRANCH#origin/}"
    DEFAULT_BRANCH="${DEFAULT_BRANCH:-main}"

    if ! ref_exists "refs/remotes/origin/${DEFAULT_BRANCH}" && ! ref_exists "refs/heads/${DEFAULT_BRANCH}"; then
        DEFAULT_BRANCH=""
        for m in main master; do
            if ref_exists "refs/remotes/origin/${m}" || ref_exists "refs/heads/${m}"; then
                DEFAULT_BRANCH="${m}"; break
            fi
        done
        [[ -n "${DEFAULT_BRANCH}" ]] || error_abort "Neither main nor master exists in this repository."
    fi

    BASE_REF="origin/${DEFAULT_BRANCH}"
    if ref_exists "refs/remotes/${BASE_REF}"; then MAIN_REF="${BASE_REF}"; else MAIN_REF="${DEFAULT_BRANCH}"; fi
}

discard_results() { if [[ -n "${RES_DIR}" ]]; then rm -rf "${RES_DIR}"; RES_DIR=""; fi; }
cleanup() { discard_results; if [[ -n "${PR_DIR}" ]]; then rm -rf "${PR_DIR}"; fi; }

# init_gh — remember whether gh exists (once, not once per branch) and make its scratch directory.
init_gh() {
    if command -v gh >/dev/null 2>&1; then HAVE_GH=true; PR_DIR="$(mktemp -d)"; fi
}

# ------------------------------------------------------------------ git checks
# Facts about every local branch, read once per classify_all in two git calls instead of
# several per branch: name, tip and configured upstream, and the branches merged into MAIN_REF.
F_NAMES=() F_TIPS=() F_UPSTREAMS=()
MERGED_NAMES=$'\n'   # branches merged into MAIN_REF, newline-delimited with a leading newline
F_TIP="" F_UPSTREAM=""

load_branch_facts() {
    local name tip up
    F_NAMES=() F_TIPS=() F_UPSTREAMS=()
    while IFS=$'\t' read -r name tip up; do
        F_NAMES+=("${name}"); F_TIPS+=("${tip}"); F_UPSTREAMS+=("${up}")
    done < <(git for-each-ref --format='%(refname:short)%09%(objectname)%09%(upstream:short)' refs/heads)
    MERGED_NAMES=$'\n'"$(git for-each-ref --merged="${MAIN_REF}" --format='%(refname:short)' refs/heads)"$'\n'
}

# branch_facts NAME — sets F_TIP and F_UPSTREAM (the configured upstream, or "") for NAME.
branch_facts() {
    local i
    for i in "${!F_NAMES[@]}"; do
        if [[ "${F_NAMES[i]}" == "$1" ]]; then
            F_TIP="${F_TIPS[i]}" F_UPSTREAM="${F_UPSTREAMS[i]}"
            return 0
        fi
    done
    F_TIP="$(git rev-parse "refs/heads/$1")"
    F_UPSTREAM="$(git rev-parse --abbrev-ref --symbolic-full-name "$1@{upstream}" 2>/dev/null || true)"
}

# landed_by_patch TIP — prints the reason and returns 0 when TIP's work is in MAIN_REF without
# being reachable from it: rebased or squashed. Read-only, no processes beyond git.
landed_by_patch() {
    local tip="$1" cherry newlines mb want ids

    # Rebase without a PR: every branch commit has a patch-equivalent commit on the main
    # branch (`git cherry` marks each "-"; any "+" is a commit main lacks).
    cherry="$(git cherry "${MAIN_REF}" "${tip}")"
    if [[ -n "${cherry}" && "${cherry}" != *+* ]]; then
        # One commit: a squash and a rebase leave the same patch, so say both.
        newlines="${cherry//[!$'\n']/}"
        if (( ${#newlines} == 0 )); then echo "Branch rebased or squashed"; else echo "Branch rebased"; fi
        return 0
    fi

    # Squash without a PR: the branch's whole diff from its merge-base is one patch; main
    # holds it when a commit there has the same patch ID. Fails when later commits changed
    # the same lines.
    mb="$(git merge-base "${MAIN_REF}" "${tip}" 2>/dev/null || true)"
    [[ -n "${mb}" ]] || return 1
    want="$(git diff --no-ext-diff "${mb}" "${tip}" | git patch-id)" || want=""
    want="${want%% *}"
    [[ -n "${want}" ]] || return 1
    ids="$(git log --no-merges --no-ext-diff -p "${mb}..${MAIN_REF}" | git patch-id)" || ids=""
    if [[ $'\n'"${ids}" == *$'\n'"${want} "* ]]; then
        echo "Branch squashed"
        return 0
    fi
    return 1
}

# landed_in_main COMMIT — prints the reason and returns 0 when COMMIT's work is in MAIN_REF
# (merged, rebased or squashed); returns 1 otherwise.
landed_in_main() {
    # Regular or fast-forward merge: the commit is reachable from the main branch.
    # The two cannot be told apart from the branch side, so both read "merge".
    if git merge-base --is-ancestor "$1" "${MAIN_REF}"; then
        echo "Branch merged"
        return 0
    fi
    landed_by_patch "$1"
}

# sync_counts BRANCH — sets SYNC_AHEAD (local commits missing from the remote copy),
# SYNC_BEHIND (remote commits missing from the branch) and SYNC_HAS_REMOTE (1/0). Compares
# with the upstream branch_facts found, else with origin/<branch>. No remote branch (never
# pushed, or deleted after the merge) means nothing to be out of sync with: 0 0 0.
SYNC_AHEAD=0 SYNC_BEHIND=0 SYNC_HAS_REMOTE=0
sync_counts() {
    local b="$1" remote="${F_UPSTREAM:-origin/$1}" counts
    if counts="$(git rev-list --left-right --count "refs/remotes/${remote}...refs/heads/${b}" 2>/dev/null)"; then
        read -r SYNC_BEHIND SYNC_AHEAD <<< "${counts}"
        SYNC_HAS_REMOTE=1
    else
        SYNC_AHEAD=0 SYNC_BEHIND=0 SYNC_HAS_REMOTE=0
    fi
}

# detail_of REMOTE LOCAL — "N on remote, N on local"; a side with no commits is left out.
detail_of() {
    local d=""
    (( $1 > 0 )) && d="$1 on remote"
    (( $2 > 0 )) && d="${d:+${d}, }$2 on local"
    printf '%s' "${d}"
}

# ----------------------------------------------------------- pull request lookup
# One GraphQL call answers for many branches (load_pull_requests). A branch that call did not
# cover, because it failed, is looked up on its own (prs_for_branch). A timeout is not retried
# branch by branch: gh is stalled, so every branch it did not cover is reported unknown.

# run_bounded OUTFILE CMD... — runs CMD with its stdout in OUTFILE; after GH_TIMEOUT seconds it
# is killed and the status is 124. One watchdog process instead of a polling loop.
run_bounded() {
    local out="$1" pid watcher rc=0 expired="$1.expired"
    shift
    "$@" > "${out}" 2>/dev/null &
    pid=$!
    (
        sleep "${GH_TIMEOUT}" &
        trap 'kill "$!" 2>/dev/null; exit 0' TERM
        wait
        : > "${expired}"
        kill "${pid}" 2>/dev/null
    ) > /dev/null 2>&1 &
    watcher=$!
    wait "${pid}" 2>/dev/null || rc=$?
    kill "${watcher}" 2>/dev/null || true
    wait "${watcher}" 2>/dev/null || true
    if [[ -e "${expired}" ]]; then rm -f "${expired}"; rc=124; fi
    return "${rc}"
}

# build_pr_query NAME... — sets PR_QUERY: one pullRequests lookup per branch, newest first.
PR_QUERY=""
build_pr_query() {
    local i=0 b esc
    PR_QUERY='query($owner:String!,$name:String!){repository(owner:$owner,name:$name){'
    for b in "$@"; do
        esc="${b//\\/\\\\}"; esc="${esc//\"/\\\"}"
        PR_QUERY+="b${i}:pullRequests(headRefName:\"${esc}\",first:${PR_PER_BRANCH},orderBy:{field:CREATED_AT,direction:DESC}){nodes{${PR_FIELDS}}}"
        i=$(( i + 1 ))
    done
    PR_QUERY+='}}'
}

# fetch_pr_batch NAME... — one GraphQL call for NAME...; adds their PRs (origin's owner only,
# not same-named branches on forks) to PR_DATA. Returns 1 when the call failed.
fetch_pr_batch() {
    local out="${PR_DIR}/batch" rc=0 b
    build_pr_query "$@"
    run_bounded "${out}" gh api graphql -F owner='{owner}' -F name='{repo}' -f query="${PR_QUERY}" -q "${PR_JQ}" || rc=$?
    if (( rc == 124 )); then PR_TIMED_OUT=true; fi
    (( rc == 0 )) || return 1
    PR_DATA+="$(awk -v o="${ORIGIN_OWNER}" 'o == "" || tolower($5) == tolower(o) { print $1, $2, $3, $4 }' "${out}")"$'\n'
    for b in "$@"; do PR_SEEN+="${b}"$'\n'; done
}

# load_pull_requests NAME... — fetches the PRs of the NAME... not fetched yet, PR_CHUNK
# branches per call. Stops at the first failure; prs_for_branch covers what is left.
load_pull_requests() {
    local -a missing=()
    local b
    if ! "${HAVE_GH}" || "${PR_TIMED_OUT}"; then return 0; fi
    for b in "$@"; do
        if is_main "${b}"; then continue; fi
        if [[ "${PR_SEEN}" != *$'\n'"${b}"$'\n'* ]]; then missing+=("${b}"); fi
    done
    while (( ${#missing[@]} > 0 )); do
        fetch_pr_batch "${missing[@]:0:PR_CHUNK}" || return 0
        missing=("${missing[@]:PR_CHUNK}")
    done
}

# prs_for_branch BRANCH — prints "<STATE> <headOid> <number>" per PR whose head is BRANCH, newest
# first, from one gh call per branch (cached for the run). Fails when gh does; status 124 on a timeout.
prs_for_branch() {
    local b="$1" cache="${PR_DIR}/b.${1//\//%2F}" out line rc=0 first=true
    if [[ ! -f "${cache}" ]]; then
        out="$(mktemp "${PR_DIR}/q.XXXXXX")"
        run_bounded "${out}" gh pr list --head "${b}" --state all --json number,state,headRefOid,headRepositoryOwner \
            -q '.[] | "\(.state) \(.headRefOid) \(.number) \(.headRepositoryOwner.login // "-")"' || rc=$?
        {
            echo "${rc}"
            if (( rc == 0 )); then
                awk -v o="${ORIGIN_OWNER}" 'o == "" || tolower($4) == tolower(o) { print $1, $2, $3 }' "${out}"
            fi
        } > "${cache}"
        rm -f "${out}"
    fi
    while IFS= read -r line; do
        if "${first}"; then rc="${line}"; first=false; else echo "${line}"; fi
    done < "${cache}"
    return "${rc}"
}

# prs_for BRANCH — prints "<STATE> <headOid> <number>" per PR whose head is BRANCH, newest first.
# Fails when gh does; status 124 when it timed out.
prs_for() {
    local b="$1" name state oid num
    if [[ "${PR_SEEN}" == *$'\n'"${b}"$'\n'* ]]; then
        while read -r name state oid num; do
            if [[ "${name}" == "${b}" ]]; then echo "${state} ${oid} ${num}"; fi
        done <<< "${PR_DATA}"
        return 0
    fi
    if "${PR_TIMED_OUT}"; then return 124; fi
    prs_for_branch "${b}"
}

# pick_pr PRS — sets PICK_STATE/PICK_OID/PICK_NUM to the PR that speaks for the branch:
# a merged one wins over an open one, which wins over a closed one, else the newest.
PICK_STATE="" PICK_OID="" PICK_NUM=""
pick_pr() {
    local want state oid num
    for want in MERGED OPEN; do
        while read -r state oid num; do
            if [[ "${state}" == "${want}" ]]; then
                PICK_STATE="${state}" PICK_OID="${oid}" PICK_NUM="${num}"
                return 0
            fi
        done <<< "$1"
    done
    read -r PICK_STATE PICK_OID PICK_NUM <<< "${1%%$'\n'*}"
}

# --------------------------------------------------------------------- classify
# classify BRANCH — sets the globals C_VERDICT (keep|delete), C_PR ("#N (state)" or -),
# C_MERGED (yes|no|unknown: has the work landed in MAIN_REF) and C_REASON.
C_VERDICT="" C_PR="" C_MERGED="" C_REASON=""
set_result() { C_VERDICT="$1"; C_PR="$2"; C_MERGED="$3"; C_REASON="$4"; }

# classify_without_pr BRANCH GH_OK GH_RC — the branch has not landed and has no PR to say
# otherwise: keep it, and say how it stands against its remote copy (or why that is unknown).
classify_without_pr() {
    local b="$1" gh_ok="$2" gh_rc="$3"
    if "${gh_ok}"; then
        sync_counts "${b}"
        if (( SYNC_HAS_REMOTE == 0 )); then
            set_result keep - no "Branch not merged (local only)"
        elif (( SYNC_AHEAD > 0 || SYNC_BEHIND > 0 )); then
            set_result keep - no "Branch not merged (local and remote differ: $(detail_of "${SYNC_BEHIND}" "${SYNC_AHEAD}"))"
        else
            set_result keep - no "Branch not merged"
        fi
    elif ! "${HAVE_GH}"; then
        set_result keep - unknown "PR status unknown (gh not installed)"
    elif [[ "${gh_rc}" == 124 ]]; then
        set_result keep - unknown "PR status unknown (gh timed out after ${GH_TIMEOUT}s)"
    else
        set_result keep - unknown "PR status unknown (gh failed: run gh auth status)"
    fi
}

# classify_pr_not_at_tip BRANCH TIP PRS MERGED — PRs exist but none was merged at the branch
# tip, so the picked PR decides; the branch is always kept.
classify_pr_not_at_tip() {
    local b="$1" tip="$2" prs="$3" merged="$4" lower pr added detail
    pick_pr "${prs}"
    case "${PICK_STATE}" in
        MERGED) lower=merged ;;
        OPEN)   lower=open ;;
        CLOSED) lower=closed ;;
        *)      lower="$(tr '[:upper:]' '[:lower:]' <<< "${PICK_STATE}")" ;;
    esac
    pr="#${PICK_NUM} (${lower})"

    case "${PICK_STATE}" in
        MERGED)
            # The PR head may not exist in this clone: Merged cannot be checked.
            if ! git cat-file -e "${PICK_OID}^{commit}" 2>/dev/null; then
                set_result keep "${pr}" unknown "PR merged (PR head not found locally)"
                return 0
            fi
            # Commits after the PR's head, and where they live.
            added="$(git rev-list --count "${PICK_OID}..${tip}")"
            sync_counts "${b}"
            if (( SYNC_HAS_REMOTE == 0 )); then
                detail="${added} on local"
            else
                detail="$(detail_of $(( added > SYNC_AHEAD ? added - SYNC_AHEAD : 0 )) "${SYNC_AHEAD}")"
            fi
            # Merged: has the PR's head landed in main?
            if landed_in_main "${PICK_OID}" >/dev/null; then merged=yes; else merged=no; fi
            set_result keep "${pr}" "${merged}" "PR merged (commits beyond PR head: ${detail})" ;;
        OPEN) set_result keep "${pr}" "${merged}" "PR open" ;;
        *)    set_result keep "${pr}" "${merged}" "PR closed" ;;
    esac
}

classify() {
    local b="$1" tip landed="" merged=no prs="" gh_ok=false gh_rc=0
    local reason="" pr="-" lead state oid num
    branch_facts "${b}"
    tip="${F_TIP}"

    # Merged column: has the branch's work landed in MAIN_REF? Git alone answers it,
    # whether or not a pull request exists.
    if [[ "${MERGED_NAMES}" == *$'\n'"${b}"$'\n'* ]]; then
        landed="Branch merged"; merged=yes
    elif landed="$(landed_by_patch "${tip}")"; then
        merged=yes
    fi

    if "${HAVE_GH}"; then
        if prs="$(prs_for "${b}")"; then gh_ok=true; else gh_rc=$?; prs=""; fi
    fi

    # Rule 1: how the work landed. A pull request, when one exists, decides.
    if [[ -n "${prs}" ]]; then
        while read -r state oid num; do
            if [[ "${state}" == MERGED && "${oid}" == "${tip}" ]]; then
                reason="Branch merged via PR"
                pr="#${num} (merged)"
            fi
        done <<< "${prs}"
        if [[ -z "${reason}" ]]; then
            classify_pr_not_at_tip "${b}" "${tip}" "${prs}" "${merged}"
            return 0
        fi
    elif [[ "${merged}" == yes ]]; then
        reason="${landed}"
    else
        classify_without_pr "${b}" "${gh_ok}" "${gh_rc}"
        return 0
    fi

    # Rule 2: the branch must be exactly in sync with its remote copy. Local-only
    # commits, remote-only commits, or both block the delete.
    sync_counts "${b}"
    if (( SYNC_AHEAD > 0 || SYNC_BEHIND > 0 )); then
        lead="Branch merged"
        [[ "${pr}" == *"(merged)" ]] && lead="PR merged"
        set_result keep "${pr}" "${merged}" "${lead} (local and remote differ: $(detail_of "${SYNC_BEHIND}" "${SYNC_AHEAD}"))"
        return 0
    fi

    set_result delete "${pr}" "${merged}" "${reason}"
}

# classify_parallel DIR NAME... — classify every non-main NAME, PARALLEL_JOBS at a time: each
# worker runs its own git checks and waits on its own gh call. Results land in DIR/<index>.
classify_parallel() {
    local dir="$1" i running=0
    shift
    local -a names=("$@")
    for i in "${!names[@]}"; do
        is_main "${names[i]}" && continue
        (
            classify "${names[i]}"
            printf '%s\n%s\n%s\n%s\n' "${C_VERDICT}" "${C_PR}" "${C_MERGED}" "${C_REASON}" > "${dir}/${i}"
        ) &
        (( ++running >= PARALLEL_JOBS )) && { wait; running=0; }
    done
    wait
}

# classify_all NAME... — classify into a fresh RES_DIR (the previous one is removed).
classify_all() {
    discard_results
    RES_DIR="$(mktemp -d)"
    load_branch_facts
    load_pull_requests "$@"
    classify_parallel "${RES_DIR}" "$@"
}

# load_result INDEX — sets the C_* globals from the classify_all result for NAME number INDEX.
load_result() {
    if [[ -f "${RES_DIR}/$1" ]]; then
        { read -r C_VERDICT; read -r C_PR; read -r C_MERGED; read -r C_REASON; } < "${RES_DIR}/$1"
    else
        set_result keep - unknown "Could not classify this branch"
    fi
}

# --------------------------------------------------------------- table helpers
# display_width TEXT — sets DW to the terminal columns TEXT takes: its characters, plus
# one extra for each double-width icon (a character count alone would misalign the table).
DW=0
display_width() {
    local s="$1" icon stripped
    DW=${#s}
    for icon in "${WIDE_ICONS[@]}"; do
        stripped="${s//${icon}/}"
        DW=$(( DW + ${#s} - ${#stripped} ))
    done
}

# make_rule VAR WIDTH — sets VAR to WIDTH '─' characters, without starting a process.
make_rule() {
    local blanks
    printf -v blanks '%*s' "$2" ''
    printf -v "$1" '%s' "${blanks// /─}"
}

# widen VAR VALUE — raises VAR to VALUE when VALUE is larger.
widen() { if (( $2 > ${!1} )); then printf -v "$1" '%d' "$2"; fi; }

# ------------------------------------------------------------ --list rendering
# The list table is described by parallel arrays (one entry per branch) and column widths.
L_GROUP=() L_BR=() L_SHA=() L_PR=() L_MG=() L_RE=()
W_ACT=0 W_BR=6 W_PR=11 W_MG=0 W_RE=6 W_TOTAL=0 W_RULE="" W_J1=0 W_J2=0 W_J3=0 W_J4=0 W_J5=0

# collect_list_rows — classify every local branch and fill the L_* arrays.
collect_list_rows() {
    local -a branches=() shas=()
    local b sha i
    L_GROUP=() L_BR=() L_SHA=() L_PR=() L_MG=() L_RE=()
    while read -r b sha; do
        branches+=("${b}"); shas+=("${sha}")
    done < <(git for-each-ref --format='%(refname:short) %(objectname:short)' refs/heads)

    classify_all "${branches[@]}"

    for i in "${!branches[@]}"; do
        b="${branches[i]}"
        L_BR+=("${b}"); L_SHA+=("${shas[i]}")
        if is_main "${b}"; then
            L_GROUP+=(locked); L_PR+=("-"); L_MG+=(lock); L_RE+=("Branch is locked")
            continue
        fi
        load_result "${i}"
        L_GROUP+=("${C_VERDICT}"); L_PR+=("${C_PR}"); L_MG+=("${C_MERGED}"); L_RE+=("${C_REASON}")
    done
}

# default_branch_footer — prints how the local default branch stands against origin.
default_branch_footer() {
    local sha behind ahead d="${DEFAULT_BRANCH}"
    sha="$(git rev-parse --short --verify --quiet "refs/heads/${d}" || true)"
    if [[ -z "${sha}" ]]; then
        echo "${ICON_WARN} No local ${d} branch."
    elif ! ref_exists "refs/remotes/${BASE_REF}"; then
        echo "${ICON_WARN} ${d} has no ${BASE_REF} to compare with (${sha})."
    else
        read -r behind ahead <<< "$(git rev-list --left-right --count "${BASE_REF}...${d}")"
        if (( behind == 0 && ahead == 0 )); then
            echo "${ICON_SUCCESS} ${d} is already in sync with ${BASE_REF} (${sha})."
        elif (( ahead == 0 )); then
            echo "${ICON_WARN} ${d} is behind ${BASE_REF} by ${behind} commit(s) (${sha})."
        elif (( behind == 0 )); then
            echo "${ICON_WARN} ${d} is ahead of ${BASE_REF} by ${ahead} commit(s) (${sha})."
        else
            echo "${ICON_WARN} ${d} has diverged from ${BASE_REF}: ${ahead} ahead, ${behind} behind (${sha})."
        fi
    fi
}

# set_list_geometry FOOTER — column widths in terminal columns, the frame width (wide enough
# for FOOTER) and the offsets of the five column dividers within the frame.
set_list_geometry() {
    local i cell
    W_ACT=0 W_BR=6 W_PR=11 W_RE=6
    display_width "Merged"; W_MG=${DW}
    for cell in "${A_LOCKED}" "${A_KEEP}" "${A_DELETE}"; do
        display_width "${cell}"; widen W_ACT "${DW}"
    done
    for i in "${!L_BR[@]}"; do
        widen W_BR "${#L_BR[i]}"; widen W_PR "${#L_PR[i]}"; widen W_RE "${#L_RE[i]}"
    done

    W_TOTAL=$(( 1 + W_ACT + 3 + W_BR + 3 + 7 + 3 + W_PR + 3 + W_MG + 3 + W_RE + 1 ))
    display_width "$1"
    if (( W_TOTAL < DW + 2 )); then W_RE=$(( W_RE + DW + 2 - W_TOTAL )); W_TOTAL=$(( DW + 2 )); fi
    make_rule W_RULE "${W_TOTAL}"

    W_J1=$(( 1 + W_ACT + 1 ))
    W_J2=$(( W_J1 + 3 + W_BR ))
    W_J3=$(( W_J2 + 3 + 7 ))
    W_J4=$(( W_J3 + 3 + W_PR ))
    W_J5=$(( W_J4 + 3 + W_MG ))
}

# list_border LEFT JUNCTION RIGHT — horizontal rule with a junction under each divider.
list_border() {
    local r="${W_RULE}"
    echo "$1${r:0:W_J1}$2${r:W_J1+1:W_J2-W_J1-1}$2${r:W_J2+1:W_J3-W_J2-1}$2${r:W_J3+1:W_J4-W_J3-1}$2${r:W_J4+1:W_J5-W_J4-1}$2${r:W_J5+1}$3"
}

# center_merged TEXT — sets CELL to TEXT centred in the Merged column.
CELL=""
center_merged() {
    display_width "$1"
    local left=$(( (W_MG - DW) / 2 ))
    printf -v CELL '%*s%s%*s' "${left}" "" "$1" $(( W_MG - DW - left )) ""
}

# list_rows GROUP COLOR ACTION_CELL — the rows of one group. Only the action cell is
# coloured; it is padded by hand, after the colour is reset.
list_rows() {
    local group="$1" color="$2" acell="$3" pad i icon
    display_width "${acell}"
    pad=$(( W_ACT - DW ))
    for i in "${!L_GROUP[@]}"; do
        [[ "${L_GROUP[i]}" == "${group}" ]] || continue
        case "${L_MG[i]}" in
            yes)     icon="${M_YES}" ;;
            no)      icon="${M_NO}" ;;
            unknown) icon="${M_UNKNOWN}" ;;
            *)       icon="${M_LOCK}" ;;
        esac
        center_merged "${icon}"
        printf '│ %b%s%b%*s │ %-*s │ %-7s │ %-*s │ %s │ %-*s │\n' \
            "${color}" "${acell}" "${RESET}" "${pad}" "" "${W_BR}" "${L_BR[i]}" "${L_SHA[i]}" \
            "${W_PR}" "${L_PR[i]}" "${CELL}" "${W_RE}" "${L_RE[i]}"
    done
}

# print_list [FOOTER] — the table of every local branch. The footer is one line inside the
# frame under the last row: FOOTER, else how the default branch stands against origin.
print_list() {
    local footer="${1:-}"
    collect_list_rows
    [[ -n "${footer}" ]] || footer="$(default_branch_footer)"
    set_list_geometry "${footer}"

    list_border '┌' '┬' '┐'
    center_merged "Merged"
    printf '│ %-*s │ %-*s │ %-7s │ %-*s │ %s │ %-*s │\n' \
        "${W_ACT}" "Action" "${W_BR}" "Branch" "SHA" "${W_PR}" "PR (Status)" "${CELL}" "${W_RE}" "Reason"
    list_border '├' '┼' '┤'
    list_rows locked "" "${A_LOCKED}"
    list_rows keep "${GREEN}" "${A_KEEP}"
    list_rows delete "${RED}" "${A_DELETE}"
    list_border '├' '┴' '┤'
    display_width "${footer}"
    printf '│ %s%*s │\n' "${footer}" $(( W_TOTAL - 2 - DW )) ""
    list_border '└' '─' '┘'
}

# show_status TITLE [FOOTER] — the list table under a title line.
show_status() {
    info "$1"
    print_list "${2:-}"
}

# ------------------------------------------------------------- delete flow
# The results table has one row per candidate; R_* are parallel arrays.
R_ACT=() R_COL=() R_BR=() R_RE=()
CANDIDATES=()     # branches this run may delete
TO_DELETE=()      # the candidates classified Delete
TO_DELETE_ROW=()  # their row index in the R_* arrays
SKIPPED=0         # named branches that were kept
FAILED=0          # branches git could not delete
OLD_SHA="" NEW_SHA=""   # default branch tip before and after the update

# print_results — table of this run: Action, Branch, Reason. Only the action cell is coloured.
print_results() {
    local aw bw=6 rw=6 i pad cell ra rb rr
    display_width "Action"; aw=${DW}
    for cell in "${R_ACT[@]}"; do
        display_width "${cell}"; widen aw "${DW}"
    done
    for i in "${!R_BR[@]}"; do
        widen bw "${#R_BR[i]}"; widen rw "${#R_RE[i]}"
    done
    make_rule ra $(( aw + 2 )); make_rule rb $(( bw + 2 )); make_rule rr $(( rw + 2 ))

    printf '┌%s┬%s┬%s┐\n' "${ra}" "${rb}" "${rr}"
    printf '│ %-*s │ %-*s │ %-*s │\n' "${aw}" "Action" "${bw}" "Branch" "${rw}" "Reason"
    printf '├%s┼%s┼%s┤\n' "${ra}" "${rb}" "${rr}"
    for i in "${!R_BR[@]}"; do
        display_width "${R_ACT[i]}"
        pad=$(( aw - DW ))
        printf '│ %b%s%b%*s │ %-*s │ %-*s │\n' \
            "${R_COL[i]}" "${R_ACT[i]}" "${RESET}" "${pad}" "" "${bw}" "${R_BR[i]}" "${rw}" "${R_RE[i]}"
    done
    printf '└%s┴%s┴%s┘\n' "${ra}" "${rb}" "${rr}"
}

# select_candidates — CANDIDATES: every unlocked branch for --delete-all, else the named
# branches (each must exist and not be locked; repeats are dropped).
select_candidates() {
    local b seen=" "
    CANDIDATES=()
    if [[ "${MODE}" == delete-all ]]; then
        while read -r b; do
            is_locked "${b}" || CANDIDATES+=("${b}")
        done < <(git for-each-ref --format='%(refname:short)' refs/heads)
        return 0
    fi
    for b in "${TARGETS[@]}"; do
        ref_exists "refs/heads/${b}" || error_abort "No local branch named ${b}."
        is_locked "${b}" && error_abort "${b} is a main branch and is locked."
        [[ "${seen}" == *" ${b} "* ]] && continue
        seen+="${b} "
        CANDIDATES+=("${b}")
    done
}

# build_delete_plan — fills the R_* rows, TO_DELETE and SKIPPED from the classify_all results.
build_delete_plan() {
    local i b
    R_ACT=() R_COL=() R_BR=() R_RE=()
    TO_DELETE=() TO_DELETE_ROW=() SKIPPED=0
    for i in "${!CANDIDATES[@]}"; do
        b="${CANDIDATES[i]}"
        load_result "${i}"
        if [[ "${C_VERDICT}" == delete ]]; then
            TO_DELETE+=("${b}"); TO_DELETE_ROW+=("${#R_BR[@]}")
            R_ACT+=("${A_DELETE}d"); R_COL+=("${RED}"); R_BR+=("${b}"); R_RE+=("${C_REASON}")
        elif [[ "${MODE}" == delete ]]; then
            # Only branches the user named are reported when kept; --delete-all leaves them to --list.
            R_ACT+=("${A_KEEP}"); R_COL+=("${GREEN}"); R_BR+=("${b}"); R_RE+=("${C_REASON}")
            SKIPPED=$(( SKIPPED + 1 ))
        fi
    done
}

# update_default_branch CURRENT — brings the default branch up to BASE_REF: once, before
# anything is deleted, whether or not the current branch is among those deleted.
update_default_branch() {
    local current="$1" b switch=false
    for b in "${TO_DELETE[@]}"; do
        if [[ "${b}" == "${current}" ]]; then switch=true; fi
    done
    if "${switch}"; then git checkout --quiet "${DEFAULT_BRANCH}"; fi

    OLD_SHA="$(git rev-parse --short --verify --quiet "refs/heads/${DEFAULT_BRANCH}" || true)"
    if [[ "$(git branch --show-current)" == "${DEFAULT_BRANCH}" ]]; then
        git -c advice.diverging=false merge --ff-only --quiet "${BASE_REF}" || error_abort "Cannot fast-forward ${DEFAULT_BRANCH} to ${BASE_REF}."
    elif [[ -n "${OLD_SHA}" ]]; then
        # Another branch stays checked out: move the default branch's ref without checking it out.
        git merge-base --is-ancestor "${DEFAULT_BRANCH}" "${BASE_REF}" \
            || error_abort "Cannot fast-forward ${DEFAULT_BRANCH} to ${BASE_REF}."
        git branch -f "${DEFAULT_BRANCH}" "${BASE_REF}" >/dev/null \
            || error_abort "Cannot update ${DEFAULT_BRANCH} to ${BASE_REF}."
    fi
    NEW_SHA="$(git rev-parse --short --verify --quiet "refs/heads/${DEFAULT_BRANCH}" || true)"
}

# delete_branches — deletes TO_DELETE; a branch git refuses becomes a Failed row.
delete_branches() {
    local i row
    FAILED=0
    for i in "${!TO_DELETE[@]}"; do
        # -D: a squash merge leaves the branch's commits outside the default branch, so -d would refuse.
        if ! git branch -D "${TO_DELETE[i]}" >/dev/null; then
            row="${TO_DELETE_ROW[i]}"
            R_ACT[row]="${M_UNKNOWN} Failed"; R_COL[row]="${YELLOW}"; R_RE[row]="git branch -D failed"
            FAILED=1
        fi
    done
}

# delete_footer — prints what the default branch update did, for the status table.
delete_footer() {
    local d="${DEFAULT_BRANCH}"
    if [[ -z "${NEW_SHA}" ]]; then
        echo "${ICON_WARN} No local ${d} branch to update."
    elif [[ "${OLD_SHA}" != "${NEW_SHA}" ]]; then
        echo "${ICON_SUCCESS} ${d} has been updated and is in sync with ${BASE_REF} (${NEW_SHA})."
    else
        echo "${ICON_SUCCESS} ${d} is already in sync with ${BASE_REF} (${NEW_SHA})."
    fi
}

# run_delete — the --delete and --delete-all flow; returns 1 when a named branch was kept or
# git could not delete one.
run_delete() {
    local current
    current="$(git branch --show-current)"

    select_candidates
    if (( ${#CANDIDATES[@]} == 0 )); then
        info "No local branches to delete."
        show_status "Current status:"
        return 0
    fi

    classify_all "${CANDIDATES[@]}"
    build_delete_plan

    if (( ${#TO_DELETE[@]} == 0 )); then
        if (( ${#R_BR[@]} > 0 )); then print_results; fi
        info "Nothing to delete."
        # Nothing changed, so the default branch was not updated: the footer shows where it stands.
        show_status "Current status:"
        (( SKIPPED == 0 )) || return 1
        return 0
    fi

    update_default_branch "${current}"
    delete_branches
    print_results
    show_status "Status after delete:" "$(delete_footer)"
    (( SKIPPED == 0 && FAILED == 0 )) || return 1
}

# ------------------------------------------------------------------------ main
main() {
    parse_args "$@"
    require_clean_repo
    trap cleanup EXIT
    fetch_origin
    resolve_origin_owner
    resolve_default_branch
    init_gh

    case "${MODE}" in
        list) print_list ;;
        *)    run_delete ;;
    esac
}

main "$@"
