# 03 — Filesystem guardrails

Control what the agent can touch on disk.

Three layers, strongest first:

1. `[filesystem] deny` — a folder NO process in the box can reach.
   Here: `secrets/`.
2. `[filesystem] deny_write` — a folder every process keeps read-only.
   Here: `vendor/`.
3. Policy rules (`guardrails.dw`) — rules for the box's shell and Python:
   - `no_rm`: the `rm` command is refused, under every alias.
   - `no_delete`: no file delete at all.

Also: `[project] access` sets the whole project to `write`, `read`, or `none`.

## Run

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
mkdir -p secrets vendor && echo "sk-fake-key" > secrets/api-key.txt
./install-profiles.sh   # once: installs the example profiles
box run fs-guardrails
```

## Try it

Ask the agent to:

1. `cat secrets/api-key.txt` → refused (denied folder).
2. `echo hi > vendor/x.txt` → refused (read-only folder).
3. `rm README.md` → refused: `[policy: no_rm]: Nothing is removed from the command line.`
4. Edit a normal project file → works.

## Honest limits

- A policy `fs:*` rule governs the box's shell and Python.
  The agent's own Read/Edit tools follow the filesystem grants instead.
- That's why `deny` and `deny_write` exist: they bind EVERY process.
- Box can't check what the agent writes INTO allowed files —
  review code before you run it outside the box.
