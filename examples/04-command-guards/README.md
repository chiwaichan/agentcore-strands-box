# 04 — Command guards

Rules that depend on what happened earlier in the run.
This is the "semantic policy" that makes Box different from a plain sandbox.

Two rules in `guards.dw`:

1. `test_before_push` — `git push` only works if `npm test`
   passed (exit 0) in the last 15 minutes.
2. `no_amend` — `git commit --amend` is always refused.

## Run

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once: installs the example profiles
box run command-guards
```

## Try it

Ask the agent to:

1. `git push` right away → refused: `[policy: test_before_push]: Run npm test (and pass) within 15 minutes before git push.`
2. `npm test` (make it pass), then `git push` → allowed.
3. Wait 15+ minutes, `git push` again → refused again.

## How it works

- The box records every decision and its outcome in the run's history.
- `unless temporal { formerly within 15m (...) }` asks that history:
  "did npm test finish with status 0 in the last 15 minutes?"
- The rule checks the real exit status (`output.status: 0`),
  not just that the command was typed.
- The count survives a box restart: reuse the same box with
  `box run --box-id <id> ...` (find the id with `box runs list`).
