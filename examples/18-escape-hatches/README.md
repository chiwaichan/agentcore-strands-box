# 18 — Escape hatches, documented as warnings

Two settings that TRADE AWAY box guarantees. This example exists so you
recognise them in a profile review and know exactly what each one costs —
not as a recommendation.

## Hatch 1: `contain_egress = false`

```toml
[tool.git.network]
contain_egress = false
```

The tool — and every program it starts — connects DIRECTLY: outside the
gateway, outside policy, no gateway credential, no record.

**Proven live, and this is the warning.** With the hatch on:

```text
agent ran: git ls-remote https://github.com/strands-agents/samples.git HEAD
answer:    0c1a4c4… HEAD            ← worked
audit:     box runs history <id> | grep -c github  →  0   ← nothing
```

In every other example of this repo, git's GitHub traffic shows up as
`net:connect` / `http:request` rows. Here the fetch succeeded and the
audit is blind. If an incident review ever asks "what did the agent send
to that host?", the answer with this hatch is "no one knows".

The guardrails around the hatch:

- Only a **profile** may write it (`[tool.<name>.network]`); a pack that
  holds any `[network]` table is refused outright.
- Never on a general client (`curl`) or an interpreter (`node`,
  `python`) — that hands open network to anything they run.
- It is NOT an SSH enabler: `@box/git` still rewrites GitHub SSH remotes
  to HTTPS, grants nothing in `~/.ssh`, and Box Core refuses any grant
  there.
- Legitimate use: a client whose protocol the gateway cannot carry.

## Hatch 2: `file-watching = true`

```toml
[agent]
file-watching = true
```

Lets the process watch files through macOS FSEvents — needed by some dev
servers and watch-mode test runners. The cost: watching also **discloses
the names of files the process cannot read**. Off when omitted. `[agent]`,
`[tool.<name>]`, and stdio `[mcp.<name>]` all take it.

## The default is the feature

Everything else in this repo works WITHOUT these hatches: Bedrock, npm,
GitHub over HTTPS, PyPI, MCP — all through the gateway, credentialed,
recorded. Reach for a hatch only when a specific tool's protocol forces
you to, scope it to that one tool, and say why in a comment next to it.

## Run it yourself

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once
box run escape-hatches --no-banner -- -p "git ls-remote https://github.com/strands-agents/samples.git HEAD"
box runs list                 # take the top escape-hatches box id
box runs history <box-id> | grep -c github    # → 0
```
