# 16 — Storage and sessions

Where a boxed agent's state lives, what survives a run, and how to wipe it.

The layout, per profile:

```text
~/.strands/box/storage/<profile>/default/
  agent/config/     Claude Code's settings, session history
  agent/tmp/        its TMPDIR
  agent/notes/      ← the [storage] directory this profile declares
  tool/npm/cache/   each tool's own storage
```

Shared by every project and every run of the profile. The boxes themselves
(`box profile clean`) and the profile are separate things — `reset` wipes
only this storage.

## Run — all four proofs, in order

```sh
export AWS_PROFILE=dev-admin
cd ~/repos/agentcore-strands-box
./install-profiles.sh   # once

# 1. Persistence: run 1 writes, run 2 (a NEW box) reads it back
box run storage-demo --no-banner -- -p "Create ~/.strands/box/storage/storage-demo/default/agent/notes/memo.txt containing: memo-42"
box run storage-demo --no-banner -- -p "Read that notes/memo.txt and reply with its contents"
#   → memo-42

# 2. Selected-key copy: the [[storage.files]] row copied ONE key of
#    ~/.claude/settings.json on first run
cat ~/.strands/box/storage/storage-demo/default/agent/notes/host-theme.json
#   → {"theme": "light-daltonized"}  — nothing else came along

# 3. Sessions: conversations live in storage too
box run storage-demo --no-banner -- -p "Remember: the codeword is kereru. Reply OK."
box run storage-demo --no-banner -- --continue -p "What is the codeword?"
#   → kereru

# 4. Fresh start: wipe the storage, keep the profile
box profile reset storage-demo --no-ask
#   → notes/, sessions, settings all gone; next run starts clean
```

All four ran live on this machine as written.

## Notes

- A `[storage] directories` entry gets agent grants and permits
  automatically — no policy to write.
- `[[storage.files]]` copy rows run on the profile's FIRST run only
  (host edits don't propagate; `sync = true` re-copies changed files,
  but avoid that for files the agent maintains). `keep` + `kind` select
  keys, so you never copy a credential-bearing file wholesale.
- Sources can't be in the project or anywhere the box can write — the
  agent must not be able to seed its own future trusted files.
- `box profile clean` removes a profile's BOXES (recorded runs);
  `box profile reset` removes its STORAGE; `box profile delete` removes
  everything including the profile.
