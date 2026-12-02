# 12 — Tool packs, and a custom tool

The box runs ONLY the programs the profile names. This example adds three,
two ways:

1. **Packs Box ships** — one line each in `packs`:
   - `@box/gh` — GitHub CLI. Extends `@box/git`, routes `github.com` and
     `api.github.com`. Its login/config live in the tool's own box storage,
     never your `~/.config/gh` or Keychain.
   - `@box/uv` — Python package manager. Routes `pypi.org` and
     `files.pythonhosted.org`; caches INSIDE the project (the box refuses
     `~/.cache` writes).
   Box ships more: `cargo`, `go`, `rg`, `npx`, `pnpx`, `bunx`, `uvx`.
2. **A custom tool no pack covers** — a two-line table:

   ```toml
   [tool.jq]
   program = "jq"
   ```

   `program` finds jq on the host PATH; Box writes its command, spawn
   permits, runtime file grants, and a private tmp dir for it.

## Run

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once
box run toolbox
```

## Proven live

Headless run, all three in one go:

```sh
box run toolbox --no-banner -- -p "run: uv --version; gh --version; echo '{\"a\":42}' | jq .a"
```

answered: `uv 0.9.9`, `gh version 2.83.1`, and `42`.

## What to notice

- A program you DIDN'T name — `brew`, `python3`, anything — fails with
  `command not found` or `no tool runs`, even if the agent installs it
  mid-run: the box reads the tool list at start.
- A tool pack can open network: `@box/uv` adds `hosts = ["pypi.org", ...]`
  reachable by the whole box. Adding a tool is also a network decision —
  read the pack before you add it.
- `gh auth` tokens: a tool pack cannot hold a credential route. To call
  the GitHub API authenticated, add the `[egress.github]` route from
  example 07 — gh gets the stand-in, the box injects the real token.
- Skipped-tool notes at startup (`box: skipped tool cargo … not on PATH`)
  are normal: a pack for a tool the host lacks is simply dropped.
