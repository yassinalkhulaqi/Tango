# BLOCKERS

Items that could not be completed in this environment. Each entry: what, why, what was tried,
workaround, and what the human must do.

## B-001 Cannot push branches to origin
- **Why:** no GitHub credentials/SSH key are configured in the sandbox
  (`fatal: could not read Username for 'https://github.com'`).
- **Tried:** `git push --dry-run origin main`, credential helper inspection, `gh` (not installed).
- **Workaround:** branches are committed locally with final messages; nothing is lost.
- **Human action:** `git push -u origin <branch>` for each branch listed in
  `release/ready-for-deploy:RELEASE_CHECKLIST.md`, then open PRs in the documented order.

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
