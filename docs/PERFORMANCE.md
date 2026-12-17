# Performance audit

Method: `backend/scripts/benchmark-queries.ts` times representative hot-path
Prisma queries against the seeded PostgreSQL database (25 iterations for the
baseline, 100 for the final run) and reports p50/p95. Plans were inspected with
`EXPLAIN` on the same database. Wall-clock numbers on a shared machine are
noisy; the query shapes and plans are the durable evidence.

## Baseline (before)

| Query | p50 (ms) | p95 (ms) | Shape |
|---|---|---|---|
| course catalogue page | 1.20 | 1.46 | `Course[published] ORDER BY createdAt, take 20 + category` |
| course detail (modules + lessons) | 1.47 | 1.68 | `Course[slug] + Module[] + Lesson[]` |
| lesson progress for a user | 0.47 | 0.84 | `LessonProgress[userId]` |
| XP aggregate | 0.46 | 0.63 | `XPTransaction[userId] aggregate` |
| global leaderboard top 50 | 0.85 | 2.34 | `User ORDER BY xp DESC take 50` |
| notifications page | 0.53 | 1.19 | `Notification[userId] ORDER BY read, createdAt take 20` |
| social feed page | 1.40 | 1.72 | `SocialPost take 20 + author + counts + viewer likes` |
| achievement counters (one round trip) | 1.62 | 2.73 | `5 parallel counts for a user` |

Baseline plans (with `enable_seqscan = off`, i.e. "could an index serve this?"):

- Social feed ordering: `Seq Scan on "SocialPost"` + `Sort` - **no index
  existed** for the global feed order.
- Course catalogue: `Bitmap Index Scan on Course_published_idx` + `Sort` -
  the filter used an index but the ordering did not.

## Findings and fixes

| # | Finding | Fix |
|---|---|---|
| 1 | `AchievementsService.evaluate` ran one `count` query per locked badge (N+1 over the badge list, sequential). | Counters for the five criteria are computed once in parallel (`counters()`), and badges are evaluated in memory (`qualifies()` is now pure). Worst case drops from *N sequential queries* to *5 parallel queries*, independent of the badge catalogue size. |
| 2 | The social feed orders by `createdAt` but `SocialPost` had no index on it (sequential scan + sort). | `@@index([createdAt])` (`SocialPost_createdAt_idx`). |
| 3 | The course catalogue filters `published` and orders by `createdAt`, forcing an index scan plus sort. | `@@index([published, createdAt])` (`Course_published_createdAt_idx`). |

Reviewed and left unchanged (already indexed for their access pattern):
`Notification[userId, read, createdAt]`, `User[xp]`, `XPTransaction[userId, createdAt]`,
`LessonProgress[userId, lessonId]`, `QuizAttempt[userId, completedAt]`,
`PostComment[postId, createdAt]`, `AuditLog[action, createdAt]`.

## After

| Query | p50 (ms) | p95 (ms) | Shape |
|---|---|---|---|
| course catalogue page | 1.41 | 4.86 | `Course[published] ORDER BY createdAt, take 20 + category` |
| course detail (modules + lessons) | 1.81 | 4.10 | `Course[slug] + Module[] + Lesson[]` |
| lesson progress for a user | 0.57 | 0.70 | `LessonProgress[userId]` |
| XP aggregate | 0.53 | 0.65 | `XPTransaction[userId] aggregate` |
| global leaderboard top 50 | 0.89 | 1.22 | `User ORDER BY xp DESC take 50` |
| notifications page | 0.66 | 1.05 | `Notification[userId] ORDER BY read, createdAt take 20` |
| social feed page | 1.75 | 2.80 | `SocialPost take 20 + author + counts + viewer likes` |
| achievement counters (one round trip) | 2.66 | 5.41 | `5 parallel counts for a user` |

After plans:

```
Limit
  -> Index Scan Backward using "SocialPost_createdAt_idx" on "SocialPost"
```

```
Limit
  -> Index Scan Backward using "Course_published_createdAt_idx" on "Course"
       Index Cond: (published = true)
```

## Honest reading

The seeded dataset is tiny (hundreds of rows), so absolute times are dominated
by round-trip latency and machine noise - the after run is not uniformly faster
in wall-clock terms. The durable improvements are structural: both feed queries
now walk an index in the requested order with no sort, and badge evaluation
issues a bounded number of queries instead of one per badge. Growth is what
matters: with a large badge catalogue and a deep table, the old shapes degrade
linearly while the new ones stay flat.

Re-run any time:

```bash
cd backend
DATABASE_URL=postgresql://codebro:codebro@localhost:5432/codebro npx ts-node scripts/benchmark-queries.ts 100
```

## Web bundle budget

`flutter build web --release` is measured by `scripts/web_budget.sh` (enforced in CI
on the dev flavor). CanvasKit (~38 MB) is excluded: it is an engine artifact served
from the Flutter CDN and cached separately from the app bundle. Budgets sit ~12%
above the measured baseline:

| Metric | Measured | Budget |
|---|---|---|
| `main.dart.js` raw | 3,916,890 | 4,400,000 |
| `main.dart.js` gzip | 1,117,782 | 1,300,000 |
| Bundled fonts (TTF) | 1,988,096 | 2,200,000 |
| `assets/` total | 3,457,541 | 3,800,000 |

Measured on Flutter 3.50.3 with the default HTML renderer output. Raise a budget
only with a note here explaining what grew and why.

**Lazy route imports:** deferred imports were evaluated and not applied. go_router
builds its route table synchronously and every page shares the same design system,
networking and localization core, so splitting pages into deferred libraries would
save little while adding loading states and fragile library boundaries. The budget
above is the regression guard; revisit if a heavy, rarely used page appears.
