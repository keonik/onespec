# Working here

Write no new comments, `///` included. Put a reason in a name, a test name, an ADR in `docs/adr` or a `wiki/decision-*.md` page.
`scripts/comments.sh check` enforces this in CI. Comments it counts are held per file in `comment-baseline.json`, which only goes down: after deleting some, run `scripts/comments.sh baseline`; after renaming a file, move its entry by hand.
