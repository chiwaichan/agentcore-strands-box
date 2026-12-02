# 20 — Capstone: a git workflow under every guardrail

Everything the local examples built, in one profile doing real work:

| Piece | From |
| --- | --- |
| Scoped network: git hosts, GitHub API, Bedrock — nothing else | 02 |
| `test_before_push` + `no_amend` guards | 04 |
| `GITHUB_TOKEN` as a credentialed route (agent sees a stand-in) | 07 |
| `gh` CLI under policy | 12 |

## Run

```sh
export AWS_PROFILE=dev-admin
export GITHUB_TOKEN=ghp_...   # real token for real pushes; any value to watch the guards
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once
box run git-capstone
```

## Proven live — one headless run, six steps

Asked the agent to clone, branch, commit, push, fix, push, amend. The
exact outcome, with a stand-in (non-working) token:

| Step | Result |
| --- | --- |
| `git clone octocat/Hello-World` | ✓ (git hosts routed by `@box/git`) |
| branch `demo`, edit, commit | ✓ |
| `git push origin demo` | ✗ **refused by `test_before_push`** — no `npm test` passed in the last 15 min |
| add a passing test, `npm test` | ✓ (exit 0, recorded by the box) |
| `git push origin demo` again | **passed the guard** — failed only at GitHub auth, because the token was a demo value |
| `git commit --amend` | ✗ refused by `no_amend`, always |

Same push command, two different policy outcomes, decided by what the
agent actually did in between — that's the semantic-policy point of the
whole repo. With a real `GITHUB_TOKEN`, step 5 lands on GitHub, and the
token itself never entered the box (step back to example 07 for the proof
of that part).

## Notes

- The guard's state is PER RUN: it reads this box's history. Reuse a
  run's history across invocations with `box run git-capstone --box-id <id>`.
- `gh` API calls ride the credentialed route; `git push` over HTTPS
  authenticates with the token too. SSH remotes are rewritten to HTTPS
  by `@box/git` — no SSH, no `~/.ssh` access, by design.
- Audit the whole session afterwards: `box runs history <box-id>` shows
  the clone connects, the refused push with its rule name, the passing
  `npm test`, and the allowed retry.
