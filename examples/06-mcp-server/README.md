# 06 — MCP server under policy

Give the agent an MCP server, and put limits on how it uses it.

Server used: **AWS Knowledge MCP** (public, remote, no key):
`https://knowledge-mcp.global.api.aws`

Two sides to configure:

1. **Box side** — `[mcp.aws-knowledge]` in `profile.toml`.
   Box writes the server's network and call permits itself.
2. **Agent side** — Claude Code needs the server in its own config.
   Copy `mcp.json` from this folder to `.mcp.json` in your project root.

Then `mcp-rules.dw` caps it: at most 30 MCP responses per hour.

## Run

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
cp examples/06-mcp-server/mcp.json .mcp.json
./install-profiles.sh   # once: installs the example profiles
box run mcp-demo
```

## Try it

Ask the agent:

1. "Use the aws-knowledge MCP server to look up AgentCore Runtime."
   → works, and the call shows in the banner (`Ctrl+]`).
2. Keep asking — after 30 calls in the hour:
   `[policy: mcp_rate_limit]: At most 30 aws-knowledge MCP responses in one hour.`

## Notes

- `claude.import-mcp = "false"` keeps your host MCP servers OUT of
  the box. Only the server declared here exists inside it.
- A local (stdio) MCP server works too:
  `type = "stdio"` with `command = ["/path/to/server"]`.
- You can also forbid single tools:
  `when { context.input.server == "x" && context.input has tool && context.input.tool == "dangerous_tool" }`.
