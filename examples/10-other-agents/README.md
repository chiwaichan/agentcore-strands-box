# 10 — Other agents: Codex and Kiro

The box is agent-agnostic. Box 0.3.3 ships three starters — Claude Code,
OpenAI Codex, and Kiro CLI — and the policy ideas from examples 02–08
apply to all of them unchanged. Two profiles here:

| Profile | Agent | Model provider |
| --- | --- | --- |
| `codex-box` | OpenAI Codex CLI | Bedrock's OpenAI-compatible endpoint (Mantle) |
| `kiro-box` | Kiro CLI (AWS) | Kiro's own login, done inside the box |

## Codex

Box needs the NATIVE codex binary — the npm wrapper script cannot start in
a box (same story as Homebrew Claude Code). With the npm install, link the
real binary out and the profile pins it:

```sh
npm install -g @openai/codex
ln -sf "$(dirname "$(readlink -f "$(which codex)")")/../node_modules/@openai/codex-darwin-arm64/vendor/aarch64-apple-darwin/bin/codex" ~/.local/bin/codex

./install-profiles.sh
export AWS_PROFILE=dev-admin
box run codex-box -- exec -m <model-id> "Reply with exactly: BOX-OK"
```

Codex's two Bedrock hosts, and the pack each one needs:

- `codex.host = "amazon-bedrock"` → `@box/bedrock-mantle` →
  `bedrock-mantle.<region>.api.aws` (the OpenAI-compatible endpoint). Used here.
- `codex.host = "amazon-bedrock-runtime"` → `@box/bedrock` →
  `bedrock-runtime.<region>.amazonaws.com/openai/v1/responses`.

Either way the request is signed with your AWS profile OUTSIDE the box —
Codex never holds the credential.

**Status on this account (Dec 2026):** the box side is proven live — the
native binary runs boxed, and requests arrive at Bedrock signed (the service
answers). But no model this account can use speaks Codex's Responses API:
`gpt-5.x` is account-gated (403, like Claude 5), `gpt-oss` only serves the
chat API, and Codex ≤/≥ 0.170 refuses `wire_api = "chat"`. The moment the
account gets a `gpt-5.x`-class model, the one-liner above works as-is.
The box denials that got each step there are in `box runs history`.

## Kiro

Kiro brings its OWN login (Builder ID / IAM Identity Center, or a Kiro API
key) — you sign in inside the box on first run, and the login lands in the
profile's private storage, not in your home folder.

One host-side step first: Kiro unpacks a runtime (node, bun, its agent
server) that the box must read but never write. Fill it on the host:

```sh
KIRO_RUNTIME_DIR=~/.kiro-runtime kiro-cli --v3 chat --list-sessions
```

Then:

```sh
./install-profiles.sh
box run kiro-box
```

**Status:** profile authored against the `@box/kiro` pack (which pins that
runtime layout); not yet run live here — Kiro CLI isn't installed on this
machine and its login is interactive. Install `kiro-cli`, do the two steps
above, and it's a live test.

## Why `agent.skip-permissions` again

Same reasoning as every example since 02: each agent's own permission
prompts are OFF (`--trust-all-tools` for Kiro, `approval_policy=never` for
Codex), because the box policy — not the agent's self-restraint — is the
guardrail. The `policy.dw` in each folder is the same scoped baseline:
shell allowed, network only where a pack or route permits.
