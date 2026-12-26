#!/usr/bin/env bash
# Guided reproduction: a person performs the steps while the agent reads the answers.
#
# Setup: copy this file into the Agent temp folder, swap the example steps in the
# marked block for your own, then run `bash guided-repro.sh`.
#
# Helpers available in the block:
#   do_step "<action>"        print an action and wait for Enter
#   ask NAME "<question>"     print a question and keep the typed reply under NAME
#
# Every reply is printed at the end as NAME=VALUE.
# The agent sees that output, so ask only for what was observed. Tokens,
# passwords and auth headers never go into an answer; make sign-in a do_step.
#
# Works with bash 3.2 (the macOS default): no associative arrays, no ${var,,}.

set -eu

answers_file="$(mktemp "${TMPDIR:-/tmp}/guided-repro.XXXXXX")"
trap 'rm -f "$answers_file"' EXIT

do_step() {
  printf '\n==> %s\n    press Enter when done ' "$1"
  read -r _pause
}

ask() {
  printf '\n==> %s\n    answer: ' "$2"
  read -r reply
  printf '%s=%s\n' "$1" "$reply" >> "$answers_file"
}

# ---- replace the example steps below -------------------------------------

do_step "Open http://localhost:3000 and sign in."

ask EXPORT_FAILED "Press 'Export'. Did it fail? (yes/no)"

ask ERROR_TEXT "Type the error text with secrets removed, or 'none':"

# ---- end of the block to replace -----------------------------------------

printf '\n--- what you reported ---\n'
cat "$answers_file"
