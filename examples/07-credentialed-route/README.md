# 07 — Credentialed route (keys stay outside)

The agent calls an authenticated API, but never holds the real key.

How it works:

1. You set `GITHUB_TOKEN` in YOUR shell, outside the box.
2. The agent sees only a stand-in (placeholder) value.
3. When a request leaves the box for `api.github.com`,
   Box replaces the stand-in with the real token.
4. For any other host, no swap happens — so the key can't be
   exfiltrated by sending it somewhere else.

The Bedrock route works the same way: requests are SIGNED with your
AWS credentials outside the box. The agent never sees them.

## Run

```sh
export AWS_PROFILE=dev-admin
export GITHUB_TOKEN=ghp_yourtoken
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once: installs the example profiles
box run cred-route
```

## Try it

Ask the agent to:

1. `curl -H "Authorization: Bearer $GITHUB_TOKEN" https://api.github.com/user`
   → works; GitHub sees your real token.
2. `echo $GITHUB_TOKEN` → prints the stand-in, not your token.
3. Send the "token" to any other host → the real value never leaves.

## Notes

- Rules: one credential per route, one destination per credentialed route.
- `secret.ref` forms: `env://NAME` (shell variable),
  `aws://profile` (SigV4 signing), or a vault scheme like `op://...`
  via a password-manager plugin.
- `secret.phantom_prefix = "ghp_"` makes the stand-in look real
  when an SDK checks the key format.
