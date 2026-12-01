# 08 — Audit and history

Every decision the box makes is recorded. Read it back after a run.

## Commands

```sh
box runs list
```
Shows earlier runs and their box IDs.

```sh
box runs history <box-id>
```
Shows every policy decision of that run:
what was asked, which rule decided, allow or deny.

```sh
box explain B0102
```
Explains any Box message code, offline.

Or run the helper in this folder:

```sh
./examples/08-audit-history/audit.sh
```

## During a run

- `Ctrl+]` — expand the live activity banner (allow/deny feed).
- `Ctrl+\` — toggle policy on-screen.
- `Ctrl+Alt+R` — apply a policy edit mid-run (banner shows UPDATE READY).

## Continuity

- Reuse a box so time-window rules keep counting:
  `box run --box-id <id> <profile>`.
- Raw decision records live in the run folder under `~/.strands/box/r/`
  as `records.jsonl`.

## Caveat

Sandbox refusals (OS-level) don't appear in the banner or history —
only policy decisions do.
