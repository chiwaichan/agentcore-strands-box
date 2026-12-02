# 17 — Experimental: native filesystem policy

Box's ordinary file decisions cover its SHELL and what runs through it.
This experimental feature adds checks at the operating-system level —
Endpoint Security on macOS, seccomp notifications + BPF LSM on Linux
ARM64 — for file operations processes perform DIRECTLY.

## What the profile shows

```toml
[experimental-features]              # only profile.toml may hold this
native-filesystem-policy = true     # bare boolean, no quotes

[agent]
native-filesystem-policy = false    # per-process opt-out
```

- The global selection turns it on for the agent, every tool, and every
  local MCP server — each can opt out in its own table.
- A per-process `true` needs the global `true` first.
- A local MCP server started through a launcher pack (`@box/npx`) NEEDS
  the opt-out — the policy can't tell it from the agent, and the box
  won't start it otherwise.
- Packs can never carry this table; Box rejects such a pack outright.

## Requirements (Box 0.3.3)

- macOS 27 or later, AND a `box` binary built with the macOS 27 SDK,
  signed, and holding Apple's Endpoint Security entitlement.
- Or Linux ARM64 with seccomp user notifications, BPF LSM, and a trusted
  Box process started with `CAP_BPF` + `CAP_PERFMON`.
- Linux x86-64: refused.

## What happens on a host that doesn't qualify — proven live

This machine (macOS 26, Homebrew box 0.3.3) does not qualify. Box
**fails closed**: the profile refuses to start, nothing runs without the
checks it asked for:

```text
box: error: Box Core cannot check the policy: experimental feature
            `native-filesystem-policy` requires a supported macOS or
            Linux ARM64 build with `native-filesystem-policy`
```

That refusal is the demonstration: a selected guarantee Box can't honor
stops the run, it is never silently dropped. (A `when = "macos"`
condition wouldn't change this — conditions test the OS, not its version
or build support.)

## Caveat to remember when it IS active (macOS)

Native checks live only as long as the `box` process. A `SIGKILL` to
`box` leaves boxed programs alive with their filesystem grants and NO
native checks — one more reason this is experimental.

## When this Mac can run it

macOS 27+ and a Box build with the entitlement (watch the Box release
notes). Then: `box run native-fs` and ask the agent to touch a denied
path with a direct (non-shell) file operation.
