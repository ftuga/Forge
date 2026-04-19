# batch dispatcher

`forge batch` turns a plain markdown spec file into N parallel `claude -p` invocations, each isolated in its own git worktree.

## spec format

```markdown
# any heading you like

- [ ] ID:TASK-01 | branch:feat/users-api     | prompt: "implement GET /users with offset/limit pagination"
- [ ] ID:TASK-02 | branch:feat/orders-api    | prompt: "implement POST /orders with idempotency key"
- [ ] ID:TASK-03 | branch:chore/deps-bump    | prompt: "bump all @types/* to latest minor"
```

- `ID:` — any unique string; used as worktree name
- `branch:` — branch name; created off HEAD if absent
- `prompt:` — quoted prompt passed to `claude -p`

unchecked `[ ]` items run; checked `[x]` are skipped (useful for resuming a batch).

## workflow

```bash
forge batch plan   tasks.md                   # validate + preview, no side effects
forge batch run    tasks.md --parallel 3      # spawn 3 concurrent worktrees
forge batch status tasks.md                   # running / done / failed per task
forge batch cleanup tasks.md                  # remove worktrees after merging
```

each worktree lives at `./.forge-worktrees/<ID>/` with:

- its own branch checked out
- a `forge.log` capturing stdout/stderr of the `claude -p` call
- isolated staging — a runaway task can't pollute your main tree

## why worktrees and not temp clones

- **shared object database.** clones would duplicate `.git/objects`; worktrees share, so disk overhead is O(working files) not O(repo size).
- **native git support.** `git worktree list`, `git worktree remove`, `git prune` all work.
- **branch isolation without clone overhead.** each worktree has its own HEAD; merging is just `git merge <branch>` from main.

## caveats

- **no inter-task communication.** tasks are independent by design. if TASK-02 depends on TASK-01, either chain them sequentially or wait for TASK-01 to merge before starting TASK-02.
- **claude -p is non-interactive.** if a task prompts for input (permission dialog, missing arg), it hangs. check `forge.log` and kill with `forge batch cleanup <ID>`.
- **merge is manual.** forge creates branches; it does not merge them. you decide what's good.
