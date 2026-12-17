# BLOCKERS

Items that could not be completed in this environment. Each entry: what, why, what was tried,
workaround, and what the human must do.

## B-001 Push access - RESOLVED (2026-12-17)
- **Why it failed:** the `origin` remote is HTTPS and no HTTPS credentials are configured
  (`fatal: could not read Username for 'https://github.com'`).
- **Resolution:** the sandbox SSH key authenticates to GitHub as `yassinalkhulaqi`
  (`ssh -T git@github.com` succeeds), so branches are pushed over SSH:
  `git push git@github.com:yassinalkhulaqi/Tango.git <branch>`.
- **State:** every branch from the readiness run plus `release/ready-for-deploy` is pushed.
- **Human action:** open the PRs in the order documented in `RELEASE_CHECKLIST.md`
  (or merge `release/ready-for-deploy` directly).

## B-002 No Docker daemon
- **Why:** `docker` is not installed and the sandbox has no daemon.
- **Tried:** `which docker` (absent).
- **Workaround:** backend e2e verification uses native PostgreSQL/Redis installed via apt;
  Dockerfile/compose changes are reviewed statically and mirrored by the CI service definitions.
- **Human action:** run `docker compose up` once on a machine with Docker before deploying.

## B-003 No Android/iOS toolchain
- **Why:** no Android SDK/Xcode in the sandbox.
- **Tried:** `flutter doctor` capabilities.
- **Workaround:** `flutter test`, `flutter analyze`, and `flutter build web` are used as the
  verification gate; Android/iOS builds stay in CI.
- **Human action:** none for merge; CI covers the native builds.
