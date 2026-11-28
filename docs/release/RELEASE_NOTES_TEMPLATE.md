# CodeBro vX.Y.Z — Release Notes

> Copy this file to `docs/release/RELEASE_NOTES_vX.Y.Z.md`, fill it in, and paste
> the result into the GitHub release and store listings.

## Highlights

- One sentence on the most visible change for learners.
- One sentence on platform/reliability work.

## What's new

- **Learn** — lessons, quizzes, playground, courses.
- **Gamification** — XP, levels, streaks, quests, badges, leaderboards.
- **Social** — activity feed, friends and notifications.
- **Platform** — i18n (en/ar/fr/es/tr/ur), RTL, accessibility, offline resilience.

## Fixes

- List user-visible fixes with the area they affect.

## Quality gates

- [ ] `flutter analyze` — clean
- [ ] `dart format --output=none --set-exit-if-changed lib test` — clean
- [ ] `flutter test --coverage` — green
- [ ] Backend `npm run lint && npm run build && npm test` — green
- [ ] `git diff --check` and secret scan — clean
- [ ] Migrations applied with `npm run prisma:migrate:deploy`

## Artifacts

- Android (prod bundle), iOS, web (dev/staging/prod), API image.

## Known limitations

- No bundled email provider; password reset returns a token only when
  `PASSWORD_RESET_RETURN_TOKEN=true` in dev.
- No native code-execution sandbox; playground runs illustrative local output.
