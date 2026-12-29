#!/usr/bin/env node
// npx installer. Run it as `npx 'github:YQuaresma/skills#semver:*'`: the
// `#semver:*` suffix makes npm fetch the newest release tag instead of main.
"use strict";

const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

const env = process.env;
const home = path.resolve(env.SKILLS_HOME || os.homedir());
const skillsDir = env.SKILLS_REPO_DIR || path.join(home, "Developer", "Repos", "skills");
const agentDir = env.SKILLS_AGENT_DIR || path.join(home, ".agents", "skills");
const binDir = env.SKILLS_BIN_DIR || path.join(home, "bin");
const repoUrl = env.SKILLS_REPO || "https://github.com/YQuaresma/skills.git";
const branch = env.SKILLS_BRANCH || "main";

const NPX = "npx 'github:YQuaresma/skills#semver:*'";

const USAGE = `Usage: ${NPX} [command]

  install           clone the repo at the latest release and link every skill (default)
  upgrade [vX.Y.Z]  fast-forward the checkout to the latest release (or the given
                    one) and relink
  check             report whether a newer release exists (exit 1 if so, 2 on failure)
  uninstall         remove the links (checkout and backups stay)

Env: SKILLS_HOME (default your home folder; the defaults below and the tool
folders ~/.claude, ~/.codex, ~/.copilot, ~/.gemini, ~/.config/opencode, ~/.omp,
~/.pi live under it),
SKILLS_REPO_DIR (default ~/Developer/Repos/skills), SKILLS_AGENT_DIR
(default ~/.agents/skills), SKILLS_BIN_DIR (default ~/bin), SKILLS_REPO,
SKILLS_BRANCH (default main, used for the clone).
Releases are the git tags matching v<major>.<minor>.<patch>.`;

function git(args, { cwd = skillsDir, inherit = false } = {}) {
  const r = spawnSync("git", args, {
    cwd,
    encoding: "utf8",
    stdio: inherit ? "inherit" : ["ignore", "pipe", "pipe"],
    env: { ...env, GIT_TERMINAL_PROMPT: "0" },
  });
  if (r.error) throw new Error(`git is required (${r.error.message})`);
  return { ok: r.status === 0, status: r.status, out: (r.stdout || "").trim() };
}

function lstat(p) {
  try {
    return fs.lstatSync(p);
  } catch {
    return null;
  }
}

function install() {
  let fresh = false;
  const st = lstat(skillsDir);
  if (st && fs.existsSync(path.join(skillsDir, ".git"))) {
    console.log(`Using the existing checkout in ${skillsDir}`);
  } else if (st) {
    throw new Error(`${skillsDir} exists and is not a git checkout; remove it or set SKILLS_REPO_DIR`);
  } else {
    fs.mkdirSync(path.dirname(skillsDir), { recursive: true });
    const r = git(["clone", "--quiet", "--branch", branch, repoUrl, skillsDir], {
      cwd: process.cwd(),
      inherit: true,
    });
    if (!r.ok) throw new Error("git clone failed");
    fresh = true;
  }
  if (fresh) {
    // Fresh clone, nothing to lose: put the branch on the latest release.
    const tag = latestTag();
    if (tag) git(["reset", "--hard", "--quiet", tag]);
    console.log(tag ? `Release ${tag}` : "No releases yet; using the tip of the branch");
  }
  link();
  if (!(env.PATH || "").split(path.delimiter).includes(binDir)) {
    console.log(`\n${binDir} is not on your PATH; add it so the agent can run ${binScripts.join(", ")}.`);
  }
  console.log("\nInstalled. Skills are read at the start of a session, so start a new one.");
  console.log(`Update with: ${NPX} upgrade`);
}

const rootFiles = ["AGENTS.md", "RULES.md"];
// Instruction files other tools read from their own folder. Each row is
// [tool folder, link path inside it, what it links to]; a row is skipped when
// the tool folder does not exist. `target` is "skills" (agentDir) or a file in
// agentDir's parent.
const toolLinks = [
  [".claude", "skills", "skills"],
  [".claude", "CLAUDE.md", "AGENTS.md"],
  [".codex", "AGENTS.md", "AGENTS.md"], // Codex reads skills from ~/.agents/skills itself
  [".copilot", "copilot-instructions.md", "AGENTS.md"],
  [".gemini", "GEMINI.md", "AGENTS.md"],
  [path.join(".config", "opencode"), "AGENTS.md", "AGENTS.md"],
  [".omp", path.join("agent", "AGENTS.md"), "AGENTS.md"],
  [".omp", path.join("agent", "RULES.md"), "RULES.md"],
  [".pi", path.join("agent", "AGENTS.md"), "AGENTS.md"],
  [".pi", path.join("agent", "RULES.md"), "RULES.md"],
];

// Resolve the rows whose tool folder exists to { to, from, label }.
function installedToolLinks() {
  return toolLinks
    .filter(([tool]) => fs.existsSync(path.join(home, tool)))
    .map(([tool, rel, target]) => ({
      to: path.join(home, tool, rel),
      from: target === "skills" ? agentDir : path.join(path.dirname(agentDir), target),
      label: path.join(tool, rel),
    }));
}
const binScripts = ["sys-branch.sh"]; // from bin/ of the checkout, linked into binDir

// Link `from` at `to`; move anything in the way to `backup` first.
function linkOne(from, to, backup, label) {
  const st = lstat(to);
  if (st?.isSymbolicLink() && fs.readlinkSync(to) === from) return;
  if (st) {
    fs.mkdirSync(backup, { recursive: true });
    fs.renameSync(to, path.join(backup, label.replace(/^\./, "").replaceAll(path.sep, "_")));
    console.log(`backed up ${label} to ${backup}/`);
  }
  fs.symlinkSync(from, to);
  console.log(`linked ${label}`);
}

// Link every skill of the checkout into agentDir, and AGENTS.md and RULES.md
// into its parent (~/.agents); back up what is in the way; remove links of this
// checkout whose skill is gone.
function link() {
  const src = path.join(skillsDir, "skills");
  const backup = path.join(
    `${agentDir}.backup`,
    new Date().toISOString().replace(/\D/g, "").slice(0, 14),
  );
  fs.mkdirSync(agentDir, { recursive: true });

  for (const entry of fs.readdirSync(src, { withFileTypes: true })) {
    const from = path.join(src, entry.name);
    if (!entry.isDirectory() || !fs.existsSync(path.join(from, "SKILL.md"))) continue;
    linkOne(from, path.join(agentDir, entry.name), backup, entry.name);
  }

  for (const name of rootFiles) {
    linkOne(path.join(skillsDir, name), path.join(path.dirname(agentDir), name), backup, name);
  }

  for (const { to, from, label } of installedToolLinks()) {
    fs.mkdirSync(path.dirname(to), { recursive: true });
    linkOne(from, to, backup, label);
  }

  fs.mkdirSync(binDir, { recursive: true });
  for (const name of binScripts) {
    linkOne(path.join(skillsDir, "bin", name), path.join(binDir, name), backup, name);
  }

  for (const name of fs.readdirSync(agentDir)) {
    const p = path.join(agentDir, name);
    if (lstat(p)?.isSymbolicLink() && !fs.existsSync(p) && fs.readlinkSync(p).startsWith(src + path.sep)) {
      fs.unlinkSync(p);
      console.log(`removed ${name} (gone from the repo)`);
    }
  }
}

const releasePattern = "v[0-9]*.[0-9]*.[0-9]*";

function latestTag() {
  return git(["tag", "--list", releasePattern, "--sort=-v:refname"]).out.split("\n")[0] || null;
}

// Fetch tags, then resolve the release to move to (the given one, else the
// latest). Returns { tag, remote, local }, or null when the fetch fails.
function fetchTarget(version) {
  const f = git(["-c", "http.lowSpeedLimit=1000", "-c", "http.lowSpeedTime=10", "fetch", "--quiet", "--tags", "origin"]);
  if (!f.ok) return null;
  const tag = version || latestTag();
  if (!tag) throw new Error("skills: no releases found (tags like v1.2.3)");
  const rev = git(["rev-parse", "--verify", "--quiet", `refs/tags/${tag}^{commit}`]);
  if (!rev.ok) throw new Error(`skills: no release ${tag}`);
  return { tag, remote: rev.out, local: git(["rev-parse", "HEAD"]).out };
}

// Equal, or the checkout is already past the release.
function upToDate({ remote, local }) {
  return remote === local || git(["merge-base", "--is-ancestor", remote, "HEAD"]).ok;
}

// One line for "nothing to update": at the release, or already past it.
function describeUpToDate({ tag, remote, local }, what) {
  return remote === local
    ? `skills: up to date at ${tag}`
    : `skills: nothing to update; this checkout is already past ${what} ${tag}`;
}

function requireCheckout() {
  if (!fs.existsSync(path.join(skillsDir, ".git"))) {
    throw new Error(`No checkout at ${skillsDir}. Run "install" first or set SKILLS_REPO_DIR.`);
  }
}

function check() {
  requireCheckout();
  let t;
  try {
    t = fetchTarget();
  } catch (e) {
    console.error(e.message);
    return 2;
  }
  if (!t) {
    console.error("skills: fetch failed");
    return 2;
  }
  if (upToDate(t)) {
    console.log(describeUpToDate(t, "latest release"));
    return 0;
  }
  console.log(`skills: release ${t.tag} is available`);
  return 1;
}

function upgrade() {
  requireCheckout();
  const t = fetchTarget(process.argv[3]);
  if (!t) throw new Error("skills: fetch failed");
  if (upToDate(t)) {
    console.log(describeUpToDate(t, "release"));
    link();
    return;
  }
  if (git(["status", "--porcelain"]).out) {
    throw new Error(`skills: ${skillsDir} has local changes; commit or discard them first`);
  }
  if (!git(["merge", "--ff-only", "--quiet", t.remote]).ok) {
    throw new Error(`skills: cannot fast-forward to ${t.tag}; resolve it by hand in ${skillsDir}`);
  }
  console.log(`skills: updated to ${t.tag}`);
  console.log(git(["log", "--oneline", `${t.local}..HEAD`]).out);
  link();
}

function uninstall() {
  const src = path.join(skillsDir, "skills") + path.sep;
  if (fs.existsSync(agentDir)) {
    for (const name of fs.readdirSync(agentDir)) {
      const p = path.join(agentDir, name);
      if (lstat(p)?.isSymbolicLink() && fs.readlinkSync(p).startsWith(src)) {
        fs.unlinkSync(p);
        console.log(`removed ${name}`);
      }
    }
  }
  for (const name of rootFiles) {
    const p = path.join(path.dirname(agentDir), name);
    if (lstat(p)?.isSymbolicLink() && fs.readlinkSync(p) === path.join(skillsDir, name)) {
      fs.unlinkSync(p);
      console.log(`removed ${name}`);
    }
  }
  for (const { to: p, from, label } of installedToolLinks()) {
    if (lstat(p)?.isSymbolicLink() && fs.readlinkSync(p) === from) {
      fs.unlinkSync(p);
      console.log(`removed ${label}`);
    }
  }
  for (const name of binScripts) {
    const p = path.join(binDir, name);
    if (lstat(p)?.isSymbolicLink() && fs.readlinkSync(p) === path.join(skillsDir, "bin", name)) {
      fs.unlinkSync(p);
      console.log(`removed ${name}`);
    }
  }
  console.log(`Checkout kept in ${skillsDir}; delete it yourself to finish. Backups, if any: ${agentDir}.backup/`);
}

const commands = { install, upgrade, check, uninstall };
const command = process.argv[2] || "install";

if (command === "-h" || command === "--help") {
  console.log(USAGE);
} else if (!(command in commands)) {
  console.error(USAGE);
  process.exitCode = 2;
} else {
  try {
    process.exitCode = commands[command]() ?? 0;
  } catch (e) {
    console.error(e.message);
    process.exitCode = 1;
  }
}
