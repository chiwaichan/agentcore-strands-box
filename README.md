# agentcore-strands-box

Trying out [Strands Box](https://strandsagents.com/docs/user-guide/box/quickstart/) — a sandbox for AI coding agents —
alone first, then inside [Amazon Bedrock AgentCore Runtime](https://aws.amazon.com/bedrock/agentcore/).

**Start here: [WHAT-WAS-DONE.md](WHAT-WAS-DONE.md)** — a short, plain write-up of everything in this repo.
**Tracking: [ROADMAP.md](ROADMAP.md)** — every example done so far vs the full list to build, local and AgentCore.

## The idea

- A coding agent (Claude Code) runs **inside a box**.
- It can only touch the project folder.
- Every command, file access, and network call is checked against a **policy** first.
- Your keys stay outside the box — the agent only ever sees a stand-in.

## Quick start

```sh
brew install --cask strands-agents/tap/box
./install-profiles.sh
export AWS_PROFILE=dev-admin
box run net-scoped
```

## The examples

| # | Folder | Shows |
| --- | --- | --- |
| 01 | [examples/01-hello-box](examples/01-hello-box) | Run Claude Code in a box via Bedrock |
| 02 | [examples/02-network-scoped](examples/02-network-scoped) | Allow only named hosts, deny the rest |
| 03 | [examples/03-filesystem-guardrails](examples/03-filesystem-guardrails) | Denied folders, read-only folders, no `rm` |
| 04 | [examples/04-command-guards](examples/04-command-guards) | `git push` only after `npm test` passed |
| 05 | [examples/05-budgets-rate-limits](examples/05-budgets-rate-limits) | Caps per hour: file writes, API calls |
| 06 | [examples/06-mcp-server](examples/06-mcp-server) | An MCP server with a call limit |
| 07 | [examples/07-credentialed-route](examples/07-credentialed-route) | Use an API key the agent never sees |
| 08 | [examples/08-audit-history](examples/08-audit-history) | Read back every allow/deny decision |
| 09 | [examples/09-headless-ci](examples/09-headless-ci) | Headless runs and a CI gate on exit codes |
| 10 | [examples/10-other-agents](examples/10-other-agents) | Codex and Kiro in the same box |
| 11 | [examples/11-model-providers](examples/11-model-providers) | Anthropic API, claude.ai subscription, OpenAI |
| 12 | [examples/12-tool-packs](examples/12-tool-packs) | gh + uv packs, and a custom jq tool |
| 13 | [examples/13-local-mcp](examples/13-local-mcp) | Local stdio MCP servers (and a Box 0.3.3 limit) |
| 14 | [examples/14-conditions](examples/14-conditions) | One profile, per-OS routes and values |
| 15 | [examples/15-egress-advanced](examples/15-egress-advanced) | Wildcard subdomains, ports as identity |
| 16 | [examples/16-storage-sessions](examples/16-storage-sessions) | Storage, sessions, selective copies, reset |
| 17 | [examples/17-native-fs-policy](examples/17-native-fs-policy) | Experimental kernel-level file checks (fails closed) |
| 18 | [examples/18-escape-hatches](examples/18-escape-hatches) | contain_egress and file-watching: what they cost |
| 19 | [examples/19-storage-mounts](examples/19-storage-mounts) | Incoming mounts on Linux, one profile both OSes |
| 20 | [examples/20-git-workflow](examples/20-git-workflow) | Capstone: clone→commit→guarded push, end to end |
| ☁️ | [agentcore](agentcore) | The same box, deployed inside AgentCore Runtime |

Each folder has its own README with copy-paste commands.

## Requirements

- Apple Silicon Mac (macOS 15+) or Linux
- Claude Code from the **native installer** (`curl -fsSL https://claude.ai/install.sh | bash`) —
  a Homebrew/npm Claude Code crashes inside the box
- An AWS profile that can call Claude on Bedrock (here: `dev-admin`)
