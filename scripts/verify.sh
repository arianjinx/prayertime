#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
trap 'echo "verify: RED. The failing check is printed above. Fix the code, never the check." >&2' ERR

bun install --frozen-lockfile --offline --silent || {
  echo "verify: the offline install failed; run .agents/setup once online" >&2
  exit 1
}

# Agent files: CLAUDE.md only points at AGENTS.md, and each harness runs .agents/setup.
[ -f CLAUDE.md ] && [ ! -L CLAUDE.md ] && [ "$(cat CLAUDE.md)" = "@AGENTS.md" ] || {
  echo "verify: CLAUDE.md must be a regular file holding only the line @AGENTS.md" >&2
  exit 1
}
grep -q '.agents/setup' .claude/settings.json && grep -q 'bash .agents/setup' .cursor/environment.json || {
  echo "verify: .claude/settings.json and .cursor/environment.json must run .agents/setup" >&2
  exit 1
}

# Installs: exact versions, a 3-day cooldown and a declared trustedDependencies (build/deps.md in arianjinx-mode).
bun -e '
const pkg = await Bun.file("package.json").json()
const toml = await Bun.file("bunfig.toml").text()
const age = Number(toml.match(/^minimumReleaseAge\s*=\s*(\d+)/m)?.[1] ?? 0)
const loose = Object.entries({ ...pkg.dependencies, ...pkg.devDependencies }).filter(([, v]) => !/^\d+\.\d+\.\d+(-[\w.]+)?$/.test(v))
const fails = [
  ...loose.map(([name, v]) => `package.json pins ${name} to ${v}, not an exact version`),
  ...(/^exact\s*=\s*true/m.test(toml) ? [] : ["bunfig.toml does not set exact = true"]),
  ...(age >= 259200 ? [] : [`bunfig.toml waits ${age} seconds for a new release, less than 3 days`]),
  ...(Array.isArray(pkg.trustedDependencies) ? [] : ["package.json declares no trustedDependencies"]),
]
for (const f of fails) console.error(`verify: ${f} (build/deps.md in arianjinx-mode)`)
process.exit(fails.length ? 1 : 0)'

bunx tsc --noEmit
bun test
# The Swift host builds only on a Mac. VERIFY_SKIP_APP=1 runs the rest in an orb or on Linux.
if [ "${VERIFY_SKIP_APP:-}" = 1 ]; then
  echo "verify: app not built (needs Mac)" >&2
else
  swiftc -typecheck host/*.swift
fi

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

echo "verify: green"
