# 02 — Scoped network

The agent reaches only the hosts you name. Everything else is refused before TLS.

Allowed here:
- Bedrock (the `@box/bedrock` pack's route — signed outside the box)
- npm registry and git hosts (their tool packs' routes)
- `strandsagents.com` and `docs.aws.amazon.com` (the two `[egress.*]` routes in `profile.toml`)

Everything else: `default-deny`.

## Run

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once: installs the example profiles
box run net-scoped
```

## Try it

Ask the agent to:

1. `curl https://strandsagents.com` → works (routed).
2. `curl https://example.com` → refused: `policy denied this operation on 'example.com:443' [default-deny]`.

## How it works

- A route in `profile.toml` is one line of config; Box generates the
  `net:connect` and `http:request` permits for it.
- `policy.dw` here is the **scoped** starter: it has no "connect anywhere"
  rule, so anything without a route is refused.
- Press `Ctrl+]` during the run to watch the deny happen live.
