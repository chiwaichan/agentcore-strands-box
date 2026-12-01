# 05 — Budgets and rate limits

Cap how much the agent can do over a time window.

Two rules in `budgets.dw`:

1. `write_budget` — at most 50 file writes per hour.
2. `github_rate_limit` — at most 60 GitHub API responses per 10 minutes.

When a cap is hit, the agent gets a clear refusal naming the rule,
and the action is retried automatically once the window moves on.

## Run

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once: installs the example profiles
box run budgets
```

## Try it

Ask the agent to:

1. Write lots of small files in a loop → around the 50th write:
   `[policy: write_budget]: At most 50 content writes completed in one hour.`
2. `for i in $(seq 70); do curl -s https://api.github.com/zen; done`
   → around the 60th: a `403` naming `github_rate_limit`.

## Notes

- A budget counts COMPLETED events, so a fast burst can slightly
  overshoot before earlier events finish recording.
- The longest window a rule may use is `24h`.
- To keep counting across restarts, reuse the box:
  `box runs list`, then `box run --box-id <id> ./examples/05-budgets-rate-limits/profile.toml`.
