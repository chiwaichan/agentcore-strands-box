# 14 — Conditions: one profile, per-OS shapes

A `when` condition makes part of a profile exist only on one OS (or only
when an input has a value). One file serves this Mac AND the Linux
container in `agentcore/` — no forked profiles drifting apart.

The three places a condition goes:

```toml
# 1. A whole table (here: a route)
[egress.mac-docs]
destinations = ["developer.apple.com"]
when = "macos"

# 2. A single value, wrapped
BOX_OS = { value = "macos", when = "macos" }

# 3. An input comparison (not used here)
{ value = "...", when = { variable = "inputs.claude.host", equals = "bedrock" } }
```

`when` accepts `"macos"`, `"linux"`, a boolean input placeholder, or the
`variable`/`equals` table. There is no `not` — write the complement as a
second conditioned entry (see the two routes).

## Run

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once
box run per-os
```

## Proven live (on macOS)

One headless run, asking the agent to try both routes:

- `curl -sI https://developer.apple.com` → `HTTP/1.1 200 OK` (mac route resolved)
- `curl -sI https://kernel.org` → `Box policy denied (no permit matched)` —
  the linux route doesn't just deny here, its permits don't EXIST:
  `box profile show per-os --full` has `route_mac-docs_*` and no kernel.org.

On Linux the same file flips: kernel.org routed, developer.apple.com gone.

## Traps to know

- `when` on the whole `[agent.env]` table strips EVERY merged variable
  when false — your model pin included. Condition individual values.
- `[agent.env]` reaches the AGENT process, not the box shell: `echo $BOX_OS`
  in the agent's shell prints nothing, while the resolved profile shows
  `BOX_OS = "macos"`. Verify conditions with `box profile show --full`,
  not with shell echoes.
- A route's `secret` takes no `when` — condition the entire route, one
  route per sign-in variant (the `@box/bedrock-mantle` pack is a good
  model of this pattern).
- Linux-only settings that macOS REFUSES outright (like
  `filesystem.receive_mounts`, example 19) must be guarded with
  `when = "linux"` for a profile shared across both.
