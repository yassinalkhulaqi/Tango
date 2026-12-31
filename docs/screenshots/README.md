# Screenshots

These are real captures of the Flutter **web** build (`flutter build web`) talking to a local
NestJS API backed by PostgreSQL 16 and Redis 7, using the seeded demo account
(`demo01@codebro.app`). They are not mockups.

| File | Screen |
|---|---|
| `01-onboarding.png` | First-run onboarding |
| `02-home.png` | Home / today dashboard |
| `03-courses.png` | Searchable course catalog with filters |
| `04-course.png` | Course detail with the real lesson curriculum |
| `05-lesson.png` | Authored lesson with rich text and a code block |
| `06-quiz.png` | Server-graded quiz (answers hidden until submit) |
| `07-leaderboard.png` | Weekly leaderboard |
| `08-profile.png` | Profile, stats and settings |

## Regenerate

These are produced with a headless-Chrome (Playwright) script against the local stack. The
script is environment tooling, not part of the shipped app; the steps it performs are:

1. Start PostgreSQL 16 + Redis 7, run the API (`cd backend && npm run start:prod` with the
   variables from the root README) and seed it with a known `SEED_DEMO_PASSWORD`.
2. Build and serve the web app with the API origin baked in, using any static server that
   falls back to `index.html` for client routes:

   ```bash
   flutter build web --dart-define=API_BASE_URL=http://localhost:3000/api/v1
   # serve build/web on http://localhost:8080 with SPA fallback
   ```

3. Log in through `POST /api/v1/auth/login`, then seed the web session store. On web the
   session uses `shared_preferences`, whose keys are `flutter.codebro.session.*` and whose
   values are JSON-encoded strings (so a token must be stored as `JSON.stringify(token)`).
4. Walk the routes (`#/home`, `#/courses`, `#/courses/flutter`,
   `#/lesson/course-flutter-m1-l1`, `#/quiz/quiz-flutter`, `#/leaderboard`, `#/profile`) and
   capture at a 390×844 CSS viewport.

Only ever capture seeded/demo accounts; do not commit screenshots containing real user data.
