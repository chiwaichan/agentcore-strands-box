# 11 — Other model providers

Examples 01–10 use Bedrock. Box 0.3.3 ships four other provider packs, and
they all follow one pattern: **a credentialed route**. The real key stays
outside the box; the agent sees a stand-in; the box swaps in the real value
only on requests to that provider's host.

| Profile | Agent → provider | Key, and how it rides |
| --- | --- | --- |
| `anthropic-api` | Claude Code → api.anthropic.com | `ANTHROPIC_API_KEY`, `x-api-key` header, stand-in starts `sk-ant-` |
| `claude-sub` | Claude Code → api.anthropic.com | `CLAUDE_CODE_OAUTH_TOKEN` from `claude setup-token`, stand-in `sk-ant-oat01-`, `inject = "always"` |
| `codex-openai` | Codex → api.openai.com | `OPENAI_API_KEY`, `Authorization: Bearer`, stand-in `sk-` |

(The fourth, `@box/bedrock-mantle` — Bedrock's OpenAI-compatible endpoint —
is example 10's Codex profile.)

## Run one

```sh
./install-profiles.sh    # once
export ANTHROPIC_API_KEY=sk-ant-...
box run anthropic-api --no-banner -- -p "Reply with exactly: BOX-OK"
```

## The three route settings worth knowing

From each pack's `[egress.*]` table:

- `secret.ref = "env://NAME"` — which host variable holds the real value.
- `secret.header = "x-api-key"` — carry it as this header instead of
  `Authorization: Bearer`.
- `secret.phantom_prefix = "sk-ant-"` — the stand-in the agent sees keeps
  the real key's format, so a harness that validates key shape accepts it.
- `secret.inject = "always"` (subscription pack only) — put the token on
  every request to the host, even ones the agent sends with no stand-in;
  Claude Code calls a few unauthenticated paths and this covers them.

## Proven live (with a deliberately fake key)

You don't need a real key to watch the machinery work:

```sh
ANTHROPIC_API_KEY=sk-ant-fake box run anthropic-api --no-banner -- -p "hi"
```

Claude Code starts, the box routes it, and Anthropic answers
`Invalid API key` — to the FAKE key the box injected, not to a stand-in.
`box runs history <box-id>` shows the permits:

```text
permit  net:connect   api.anthropic.com:443                    route_anthropic_connect
permit  http:request  api.anthropic.com:443/api/claude_code/…  route_anthropic_request
```

With a real key the same run answers `BOX-OK`. Swap in your own and the
profile is done — nothing else changes.

## Notes

- `claude.host` picks the provider side of Claude Code (`bedrock` or
  `anthropic`); the matching pack (`@box/bedrock`, `@box/anthropic` or
  `@box/claude-subscription`) routes and credentials it. Set both together.
- `@box/anthropic` and `@box/claude-subscription` route the same host —
  a profile lists exactly one of the two.
- One credential per route, one destination per credentialed route: Box
  refuses to attach a secret to a multi-host route, so a key can never
  ride to the wrong place.
