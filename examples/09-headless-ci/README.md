# 09 — Headless / CI mode

No terminal UI, no questions. One prompt in, text out, exit code tells the story.
This is how you put a boxed agent in a script or a CI job.

## The one-liner

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once: installs the example profiles
box run headless --no-banner -- -p "Reply with exactly: BOX-OK"
```

Prints `BOX-OK`, exits `0`. Everything after `--` goes to Claude Code itself,
so any of its flags work: `-p` (print mode), `--output-format json`, `--continue`.

- Box's own notes go to **stderr**; the agent's answer is **stdout**.
  `2>/dev/null` gives you just the answer.
- The exit code is Claude Code's exit code.

## JSON out, for scripts

```sh
box run headless --no-banner -- -p "How many examples in this repo? Number only." \
  --output-format json 2>/dev/null | jq -r .result
```

## The CI gate

`ci-gate.sh` makes the boxed agent a merge gate: it reviews `git diff HEAD`
and exits 0 (PASS) or 1 (FAIL, with a reason):

```sh
./examples/09-headless-ci/ci-gate.sh && echo "gate passed"
```

In GitHub Actions the step is the same two lines — install the profile,
run the script. The box matters MORE in CI than locally: the agent runs
with no human watching, so the policy is the only thing saying no.

## Why a separate profile

Same packs as the others, but it exists so headless runs are reproducible:
model pinned, permission prompts off (`agent.skip-permissions` — nobody is
there to answer them; the box policy is the guardrail instead).

Replay what a headless run did:

```sh
box runs list
box runs history <box-id>
```
