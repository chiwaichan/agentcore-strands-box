# 01 — Hello Box

Run Claude Code inside a box, talking to Claude on Amazon Bedrock.

The agent can edit files in the project you start it from.
It cannot read your other files, your AWS keys, or local services.

## Setup (once)

```sh
brew install --cask strands-agents/tap/box

box profile create claude --with claude,bedrock --policy open
```

This writes `~/.strands/box/profiles/claude/profile.toml` and `policy.dw`.
`profile.toml` in this folder is a reference copy of the result.

Pick a Bedrock model by adding this to the end of the profile:

```toml
[agent.env]
ANTHROPIC_MODEL = "us.anthropic.claude-haiku-4-5-20251001-v1:0"
```

## Run

```sh
export AWS_PROFILE=dev-admin     # credentials stay OUTSIDE the box
cd ~/repos/agentcore-strands-box # any project folder
box run claude
```

- `Ctrl+]` expands the activity banner: every allow / deny decision.
- `box run claude -- --continue` resumes the last conversation.
- `/exit` quits.

## What just happened

- Claude Code ran with full write access to this project only.
- Its Bedrock requests were signed outside the box — the agent never saw your AWS keys.
- The "open" policy let it reach any public host, but never loopback (127.0.0.1) or the cloud metadata address (169.254.169.254).

## Clean up

```sh
box profile clean claude   # remove the profile's boxes and storage
box profile delete claude  # remove the profile itself
```
