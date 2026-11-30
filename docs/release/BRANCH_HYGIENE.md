# Branch hygiene proposal (requires approval)

An audit at `0f3bf80` found **76 local branches and 52 remote branches**,
with **every one already merged into `main` (0 unique commits)**. Most are
historical labels from earlier plans, not active work:

| Prefix | Local branches | Observation |
|---|---:|---|
| `feature/` | 40 | Superseded by `feat/` streams; includes duplicate pairs such as `ui-design-system` / `ui-design-system-v2` and `motion-animations-1` / `-2` |
| `feat/` | 31 | 15 primary UX streams plus connected/backend variants — all merged |
| `fix/` | 2 | Merged fixes |
| `refactor/` | 1 | Merged architecture refactor |
| `star/` | 1 | Experimental branch, merged |

## Recommended cleanup (not executed)

1. **Keep** `main`, the 15 branches produced by the current 15-branch plan,
   and any branch that still has unmerged commits.
2. **Archive** the remaining merged historical branches by renaming them under
   `archive/<original-name>` rather than deleting them. This preserves history
   and ref/stash references while decluttering `git branch`.
3. **Delete** archived branches only after an explicit approval and a backup
   tag, e.g. `git tag branch-cleanup-backup-2026-11-30`.
4. **Prune** remote tracking refs with `git remote prune origin` after the
   corresponding remote branches are archived or deleted.

## Commands (run only after approval)

```bash
git tag branch-cleanup-backup-2026-11-30
for b in $(git for-each-ref --format='%(refname:short)' refs/heads/); do
  # skip main and the active plan branches
  case "$b" in main|feat/*) continue ;; esac
  git branch -m "$b" "archive/$b"
done
git remote prune origin
```

The 15 plan branches are stacked in dependency order and remain unmerged by
design; do not delete them until their work is merged into `main`.
