# 19 — Incoming storage mounts (Linux only)

A trusted process on the HOST mounts data into a directory while the box
runs — an EFS volume, an S3 mount, a dataset the orchestrator prepares —
and the agent sees it appear. That's `receive_mounts`:

```toml
[agent.filesystem]
read  = [{ path = "/mnt/data", when = "linux" }]
write = [{ path = "/mnt/data", when = "linux" }]
exec  = [{ path = "/mnt/data", when = "linux" }]
receive_mounts = { value = ["/mnt/data"], when = "linux" }
```

## The rules

- **Linux only.** macOS refuses the setting even as `[]` — the
  `when = "linux"` guard is what lets one profile serve both OSes.
  (Proven live here: `box run mounts` on this Mac answers BOX-OK; without
  the guard it refuses to start.)
- The setting adds NO grants by itself: give the agent whole-directory
  `read`/`write`, and an `exec` entry naming EXACTLY the selected
  directory (a covering parent works for read/write, not for exec).
- The directory must exist beforehand, absolute, no wildcards, no
  overlap with denied paths, protected programs, credentials, or Box
  state. Only the agent, a tool, or a local stdio MCP server can select
  one, each for itself — it never inherits between processes.
- Box connects mounts at process startup and does not wait for data:
  later mounts keep whatever flags the publisher set.
- Policy still decides hosted operations on those paths, using the
  canonical (symlink-resolved) path.

## Syntax trap found while building this

Conditional FILESYSTEM entries use `{ path = ..., when = ... }` — the
`{ value = ..., when = ... }` wrapper used everywhere else is an
"unknown key" error inside `read`/`write`/`exec` lists. `receive_mounts`
itself is a value, so it DOES take `value`.

## Where this gets real: the AgentCore container

In `agentcore/` the runtime is Linux ARM64 — exactly where this feature
applies. The pattern: the container entrypoint (trusted, outside the box)
mounts session or dataset storage into `/mnt/data`, starts `box run`, and
the boxed agent works on the data without the container ever widening the
box's own grants. Try it there:

```sh
mkdir -p /mnt/data && echo "hello from the host" > /mnt/data/hello.txt
box run mounts --no-banner -- -p "Read /mnt/data/hello.txt and reply with its contents"
```
