#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
trap 'echo "verify: RED. The failing check is printed above. Fix the code, never the check." >&2' ERR

# Agent files: CLAUDE.md only points at AGENTS.md, and each harness runs .agents/setup.
[ -f CLAUDE.md ] && [ ! -L CLAUDE.md ] && [ "$(cat CLAUDE.md)" = "@AGENTS.md" ] || {
  echo "verify: CLAUDE.md must be a regular file holding only the line @AGENTS.md" >&2
  exit 1
}
grep -q '.agents/setup' .claude/settings.json && grep -q 'bash .agents/setup' .cursor/environment.json || {
  echo "verify: .claude/settings.json and .cursor/environment.json must run .agents/setup" >&2
  exit 1
}

# Install: the frozen lockfile, offline, so bun.lock matches every package.json.
bun install --frozen-lockfile --offline >/dev/null 2>&1 || {
  echo "verify: bun install --frozen-lockfile --offline failed; run bash .agents/setup once online" >&2
  exit 1
}

scripts/lint-swift

# The app builds only on a Mac. VERIFY_SKIP_APP=1 runs the rest in an orb or on Linux.
if [ "${VERIFY_SKIP_APP:-}" = 1 ]; then
  echo "verify: app not built or tested (needs Mac)" >&2
else
  log=$(mktemp)
  if ! swift test --package-path apps/app >"$log" 2>&1 || ! grep -q "Test run with .* passed" "$log"; then
    grep -E "✘|error:" "$log" | head -40 >&2
    rm -f "$log"
    echo "verify: swift test failed" >&2
    false
  fi
  grep "Test run with" "$log"
  rm -f "$log"
  swift build --package-path apps/app -c release --arch arm64 >/dev/null
fi

verification/alerts/check

# Privacy: no tracked file names this computer or its home folder.
privacy=(-e "$HOME/")
if [ "$(uname)" = Darwin ]; then privacy+=(-e "$(scutil --get LocalHostName)"); fi
if git grep -nIF "${privacy[@]}" -- . >&2; then
  echo "verify: a tracked file names this computer or its home folder" >&2
  exit 1
fi

# Agents: no commit missing from the upstream names an agent as author, committer or Co-authored-by trailer.
# The list matches the goal guide's scripts/commit-as-owner.sh. An Amp-Thread-ID trailer is fine; it names no one.
agent='(^|[^a-z])(amp|claude|codex|copilot|cursor|devin|agent|bot)([^a-z]|$)|ampcode\.com|anthropic\.com|openai\.com|\[bot\]'
if upstream=$(git rev-parse -q --verify '@{u}' 2>/dev/null); then unpushed=("$upstream..HEAD"); else unpushed=(HEAD --not --remotes); fi
who=$(git log --format='%h %an <%ae> | %cn <%ce> | %(trailers:key=Co-authored-by,valueonly,separator=%x20)' "${unpushed[@]}")
if printf '%s\n' "$who" | grep -iE "$agent" >&2; then
  echo "verify: an unpushed commit names an agent; recommit it as the owner with the goal guide's scripts/commit-as-owner.sh" >&2
  exit 1
fi

# Secrets: none in any commit or in the changes not yet committed.
# A secret found in history stays a leak after the line is gone: rotate it,
# then add its fingerprint to .gitleaksignore.
if ! command -v gitleaks >/dev/null; then
  echo "verify: install gitleaks (https://github.com/gitleaks/gitleaks) to scan for secrets" >&2
  exit 1
fi
gitleaks git --no-banner --redact .
git diff HEAD | gitleaks stdin --no-banner --redact

# Advisories: no lockfile this push changes locks a package with a known advisory in OSV. It scans each tracked lockfile
# that differs, itself or through the osv-scanner.toml beside it, from where this branch left origin/main, committed or
# not. A warning published later against an unchanged lockfile waits for the daily run of the repo guide's
# scripts/advisories.py. ADVISORIES=all, or no origin/main to compare with, scans every lockfile. osv-scanner comes from
# .agents/setup and needs api.osv.dev; without either a scan fails and says so. Accept an advisory only in an
# osv-scanner.toml beside its lockfile, with a reason and an ignoreUntil date.
landed=
[ "${ADVISORIES:-}" = all ] || landed=$(git merge-base HEAD refs/remotes/origin/main 2>/dev/null) || landed=
lockfiles=()
while IFS= read -r -d '' lockfile; do
  if [ -z "$landed" ] || ! git --literal-pathspecs diff --quiet "$landed" -- "$lockfile" "$(dirname "$lockfile")/osv-scanner.toml"; then
    lockfiles+=(-L "$lockfile")
  fi
done < <(git ls-files -z -- ':(glob)**/bun.lock' ':(glob)**/package-lock.json' \
  ':(glob)**/pnpm-lock.yaml' ':(glob)**/yarn.lock' ':(glob)**/Cargo.lock' ':(glob)**/go.mod' ':(glob)**/uv.lock' \
  ':(glob)**/poetry.lock' ':(glob)**/Package.resolved' ':(glob)**/Gemfile.lock' ':(glob)**/pubspec.lock')
if [ "${#lockfiles[@]}" -gt 0 ]; then
  if ! command -v osv-scanner >/dev/null; then
    echo "verify: install osv-scanner with .agents/setup to check the lockfiles for advisories" >&2
    exit 1
  fi
  osv=0
  # The flag passes a lockfile with 0 packages. A file it cannot read or a dead network still exits 127.
  osv-scanner scan source --allow-no-lockfiles "${lockfiles[@]}" >&2 || osv=$?
  case "$osv" in
    0) ;;
    1) echo "verify: a locked package has a known advisory; bump it, or accept it in osv-scanner.toml with a reason" >&2 && exit 1 ;;
    *) echo "verify: osv-scanner exited $osv and checked nothing; it needs api.osv.dev" >&2 && exit 1 ;;
  esac
fi

echo "verify: green"
