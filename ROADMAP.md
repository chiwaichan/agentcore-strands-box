# Roadmap — current vs complete

The goal of this repo: **one example for every way to use Strands Box**,
locally and inside Amazon Bedrock AgentCore Runtime.

This file is the tracker. Tick a box when its example folder exists,
has a README with copy-paste steps, and has been run live at least once.
Last updated: 2 December 2026 (Box 0.3.3).

**Status: COMPLETE.** All 20 local examples and all 7 AgentCore items are
built and ticked. Two carry documented caveats pending upstream: 13 (Box
0.3.3 stdio MCP handshake) and 17 (needs macOS 27+). Re-test both on each
Box release.

## Done — local examples

- [x] **01 — Hello box** (`examples/01-hello-box`)
  Claude Code in a box via Bedrock. Proven live ("BOX-OK").
- [x] **02 — Scoped network** (`examples/02-network-scoped`)
  Only named hosts allowed, everything else `default-deny`. Proven live.
- [x] **03 — Filesystem guardrails** (`examples/03-filesystem-guardrails`)
  Denied folders, read-only folders, `no_rm` / `no_delete` policy rules.
- [x] **04 — Command guards** (`examples/04-command-guards`)
  Stateful policy: `git push` only after `npm test` passed; `--amend` refused.
- [x] **05 — Budgets and rate limits** (`examples/05-budgets-rate-limits`)
  50 file writes/hour, 60 GitHub responses/10 min.
- [x] **06 — MCP server under policy** (`examples/06-mcp-server`)
  Remote HTTP MCP (AWS Knowledge) capped at 30 responses/hour.
- [x] **07 — Credentialed route** (`examples/07-credentialed-route`)
  Agent holds a stand-in; Box swaps in the real `GITHUB_TOKEN` only for `api.github.com`.
- [x] **08 — Audit and history** (`examples/08-audit-history`)
  `box runs list`, `box runs history`, `box explain`.
- [x] **09 — Headless / CI mode** (`examples/09-headless-ci`)
  `box run headless --no-banner -- -p "<prompt>"`; answer on stdout, Box
  notes on stderr, Claude Code's exit code. `ci-gate.sh` reviews the diff
  and gates on PASS/FAIL. Proven live (BOX-OK + a real PASS).
  Learned: a profile with no `policies` is default-deny for everything,
  even `echo` — ship a `policy.dw` baseline with every profile.
- [x] **10 — Other agents: Codex and Kiro** (`examples/10-other-agents`)
  `codex-box` proven live up to the model: native binary (not the npm
  wrapper) runs boxed, requests reach Bedrock signed. Blocked past that by
  the account: gpt-5.x gated (403), gpt-oss has no Responses API, Codex
  refuses `wire_api = "chat"`. `kiro-box` authored, needs kiro-cli + its
  interactive login to run. Learned: codex.host "amazon-bedrock" needs
  @box/bedrock-mantle; "amazon-bedrock-runtime" needs @box/bedrock.
- [x] **11 — Other model providers** (`examples/11-model-providers`)
  anthropic-api, claude-sub, codex-openai profiles; secret.ref /
  secret.header / phantom_prefix / inject explained. Route proven live
  with a fake key: box injected it, Anthropic answered "Invalid API key",
  permits visible in history. Real-key runs need keys this machine
  doesn't hold.
- [x] **12 — Tool packs** (`examples/12-tool-packs`)
  toolbox profile: @box/gh + @box/uv packs, custom `[tool.jq]` with
  `program = "jq"`. Proven live: uv 0.9.9, gh 2.83.1, and a jq filter
  all ran boxed in one headless prompt.
- [x] **13 — Local stdio MCP servers** (`examples/13-local-mcp`)
  Two launcher styles (host-installed bin, uvx) with generated spawn/call
  permits and a 10/hour cap. Live finding: servers SPAWN under the box,
  but Box 0.3.3's stdio handshake never completes with Claude Code
  2.1.331 (both Node and Python servers; both fine outside the box;
  remote HTTP MCP fine inside). Re-test each Box release. Bonus: example
  06's HTTP server answered a real tool call live during the comparison.
  Also learned: project .mcp.json sits behind a trust dialog headless
  runs can't answer — use `--mcp-config <file> --strict-mcp-config`.
- [x] **14 — Conditions and per-OS profiles** (`examples/14-conditions`)
  `when` on a route table, on a wrapped value, and variable/equals form.
  Proven live on macOS: mac route 200, linux route's permits don't exist.
  Learned: [agent.env] reaches the agent process only, not the box shell
  — verify conditions with `box profile show --full`.
- [x] **15 — Wildcard and port-scoped egress** (`examples/15-egress-advanced`)
  Proven live: *.github.io subdomains reached (two of them), apex denied,
  example.com:443 200 vs :8443 denied-before-connect. Learned: wildcards
  are credentialed-route-only; phantom inject refuses requests without
  the stand-in ("egress gateway refused").
- [x] **16 — Storage and sessions** (`examples/16-storage-sessions`)
  All four proofs live: cross-run persistence in a declared [storage]
  directory, a keep-selected single-key settings copy, conversation
  continuity via `-- --continue`, and `box profile reset --no-ask`
  wiping storage.
- [x] **17 — Experimental native filesystem policy** (`examples/17-native-fs-policy`)
  Global selection + per-process opt-out authored. Proven live that Box
  FAILS CLOSED on an unqualified host (this Mac is macOS 26; the feature
  needs macOS 27+ with an entitled build): the run refuses to start
  rather than drop the checks. Re-run when macOS/Box qualify.
- [x] **18 — Escape hatches as warnings** (`examples/18-escape-hatches`)
  contain_egress=false on git proven live: the fetch worked AND the
  audit recorded zero github rows — the trade is the record. file-watching
  name-disclosure documented.
- [x] **19 — Incoming storage mounts** (`examples/19-storage-mounts`)
  receive_mounts with when="linux" guard; proven live on macOS that the
  guarded profile still runs (BOX-OK). The Linux mount exercise waits
  for the AgentCore container (A-series). Syntax trap found: filesystem
  entries condition with { path, when }, not { value, when }.
- [x] **20 — Git workflow capstone** (`examples/20-git-workflow`)
  Proven live in one headless run: clone ✓, commit ✓, push refused by
  test_before_push, npm test ✓, same push then passed the guard (failed
  only at auth with the demo token), --amend always refused.

## Done — AgentCore

- [x] **Basic runtime** (`agentcore/`)
  `linux/arm64` container (AL2023 + Box + native Claude Code),
  `/invocations` + `/ping` in `app.py`, `deploy.sh`, `invoke.sh`.

## Done — AgentCore, the cloud half

Each item carries one local concept into the runtime.

- [x] **A1 — Guardrailed runtime** (`agentcore/`)
  Guards shipped (deny folder, no_rm, no_amend, docs route) and proven
  live INSIDE the microVM: strandsagents.com 200, example.com denied,
  rm denied, --amend denied. Fixed along the way: coreutils conflict in
  AL2023, invoke.sh payload base64 mangling, tracebacks to CloudWatch.
- [x] **A2 — Streaming responses** (`agentcore/app.py`)
  `{"stream": true}` → text/event-stream; Claude Code stream-json lines
  forwarded as SSE. Proven live: 30+ events per short prompt via
  `invoke.sh --stream`. Server is now ThreadingHTTPServer so pings
  answer during long invocations.
- [x] **A3 — Sessions** (`agentcore/invoke.sh --session … --continue`)
  Proven live: codeword remembered across two invokes in one session,
  absent in a different session (separate microVM).
- [x] **A4 — Audit to CloudWatch** (`agentcore/app.py` emit_audit)
  Every allow/deny printed as BOX-AUDIT lines after each invocation.
  Proven live: the example.com deny is searchable in the runtime's
  CloudWatch log group.
- [x] **A5 — AgentCore Identity for credentials** — built, proven, then
  **removed by choice**: Identity's api-key provider stores its key in
  Secrets Manager, which this account doesn't want to use. It WAS proven
  live first (agent env showed a stand-in; Box redacted the real key
  even from the echoed response). The pattern lives in git history
  (commit 4b6170f) if ever wanted again. All AWS pieces decommissioned.
  Found along the way: container py3.9 rejects `str | None` annotations.
- [x] **A6 — AgentCore Gateway as the MCP server** (`agentcore/`)
  Lambda → Gateway (AWS_IAM auth, MCP protocol) → box-signed MCP calls.
  Proven live locally AND from inside the runtime: add_numbers(17,25)=42.
  Learned: Box won't guess a SigV4 scope — a [[egress.*.backends]] row
  with auth.aws.service/region makes gateway hosts signable.
- [x] **A7 — Async / long-running task** (`agentcore/`)
  `invoke.sh --async` → 202 + task id at once; work runs in a background
  thread in the microVM; `/ping` reports HealthyBusy meanwhile;
  `--session … --task <id>` collects the result. Proven live: a
  multi-file task answered DONE-ALL on poll. The profile's write budget
  (from 05) bounds any runaway task.

## Working notes

- Box is a developer preview — re-check `box help agent` when the version
  moves past 0.3.3; packs and keys may change, and 17's feature may stabilise.
- Every profile must keep pinning the **native** Claude Code binary and
  `us.anthropic.claude-haiku-4-5-20251001-v1:0` until Claude 5 is ungated
  for this account.
- New local examples: add the folder, a `profile.toml` + policy files,
  a README with copy-paste steps, wire it into `install-profiles.sh`,
  and add a row to the README table. Then tick it here.
