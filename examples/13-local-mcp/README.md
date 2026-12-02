# 13 — Local stdio MCP servers

Example 06 gave the agent a REMOTE MCP server (HTTP). This one declares
LOCAL servers — programs the box starts itself and speaks to over stdio —
two launcher styles:

```toml
[mcp.everything]              # a program installed on the host PATH
type = "stdio"                #   npm i -g @modelcontextprotocol/server-everything
command = ["mcp-server-everything"]

[mcp.time]                    # a package through a supported launcher
type = "stdio"                #   uvx resolves it from PyPI, with its own
command = ["uvx", "mcp-server-time"]   # route and persistent cache
```

Box writes each server's spawn and call permits itself (see them in
`box profile show local-mcp --full`), and `mcp-rules.dw` caps the calls:
at most 10 `everything` responses per hour.

## Rules for local servers worth knowing

- The program must live where the box CANNOT write. A script inside the
  (writable) project gets no generated policy — the agent could edit it.
  Global npm/Homebrew bins qualify.
- `npx -y <pkg>` works as a command too, but it re-resolves the package on
  every server start — in testing it blew past even `MCP_TIMEOUT=120000`.
  Prefer an installed program, or `uvx` (which caches persistently).
- The agent side needs the same servers declared. Project `.mcp.json`
  sits behind Claude Code's trust dialog (invisible in headless runs) —
  pass `--mcp-config <file> --strict-mcp-config` instead.

## Run

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
npm i -g @modelcontextprotocol/server-everything   # once, on the host
./install-profiles.sh                              # once
box run local-mcp -- --mcp-config examples/13-local-mcp/mcp.json --strict-mcp-config
```

## Status: a Box 0.3.3 limitation, documented live

What works, proven live:
- Both servers SPAWN inside the box under their generated permits —
  `box runs history` shows `mcp_everything_spawn` / `spawn_uvx` permits.
- The same remote-HTTP pattern (example 06) answers tool calls fine:
  the aws-knowledge server searched and returned results under the box.
- Both local servers answer instantly OUTSIDE the box (same Claude Code,
  same `--mcp-config`).

What doesn't, yet: the stdio HANDSHAKE through the box never completes —
Claude Code 2.1.331 reports "server failed to connect (timeout)" for both
a Node server and a Python server, with zero denials in the box history.
Everything points at Box 0.3.3's stdio MCP interception not speaking the
current protocol revision. Box is a developer preview; re-test this
example on each Box release (`brew upgrade --cask box`, then the Run
steps above — it should just start answering).
