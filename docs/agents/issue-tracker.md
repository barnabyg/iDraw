# GitHub Issues

Track tickets and specs in [barnabyg/iDraw](https://github.com/barnabyg/iDraw/issues).
Prefer the connected GitHub app. When using `gh`, verify the target with
`gh repo view --json nameWithOwner` before filing issues.

- Publish a ticket or spec with `gh issue create --title "..." --body-file <file>`.
- Fetch a ticket with `gh issue view <number> --comments`.
- Find work with `gh issue list --state open --label <label>`.
- Use native sub-issues for parent relationships and native dependencies
  for blockers. If unavailable, record `Part of #<parent>` and
  `Blocked by: #<number>` in the child body. Check that every blocker is closed
  before treating the ticket as unblocked.
- Post the resolution before closing an issue.

**PRs as a request surface: no.**
