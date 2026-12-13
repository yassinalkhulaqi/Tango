#!/usr/bin/env bash
# Scans the full git history (or the staged diff with --staged) for secrets.
# Uses a local gitleaks binary when available; otherwise falls back to the
# same credential pattern grep used by CI.
set -euo pipefail
cd "$(dirname "$0")/.."

MODE="${1:-history}"
PATTERN='(AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----)'

if command -v gitleaks >/dev/null 2>&1; then
  if [ "$MODE" = "--staged" ] || [ "$MODE" = "staged" ]; then
    exec gitleaks protect --staged --config .gitleaks.toml --redact --no-banner
  fi
  exec gitleaks detect --source . --config .gitleaks.toml --redact --no-banner
fi

echo "gitleaks not installed; running the credential pattern fallback"
if [ "$MODE" = "--staged" ] || [ "$MODE" = "staged" ]; then
  if git diff --cached -U0 | grep -nIE "$PATTERN"; then
    echo "Possible credential in staged changes" >&2
    exit 1
  fi
else
  if git grep -nIE "$PATTERN" -- . ':!pubspec.lock' ':!backend/package-lock.json'; then
    echo "Possible credential in tracked files" >&2
    exit 1
  fi
fi
echo "no credentials found"
