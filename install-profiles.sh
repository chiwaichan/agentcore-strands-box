#!/bin/sh
# Copy the example profiles into ~/.strands/box/profiles so you can run
# them from ANY project folder by name:  box run net-scoped
#
# Box refuses to run a profile that lives inside the project the agent
# can write (it could edit its own rules), so this copy step is required
# when you work inside this repo itself.
set -e

BOX_PROFILES="${BOX_HOME:-$HOME/.strands/box}/profiles"
HERE="$(cd "$(dirname "$0")" && pwd)"

for dir in "$HERE"/examples/*/ "$HERE"/examples/*/*/; do
  [ -f "$dir/profile.toml" ] || continue
  name=$(sed -n 's/^name = "\(.*\)"/\1/p' "$dir/profile.toml")
  [ -n "$name" ] || continue
  mkdir -p "$BOX_PROFILES/$name"
  cp "$dir"profile.toml "$BOX_PROFILES/$name/"
  for dw in "$dir"*.dw; do
    [ -f "$dw" ] && cp "$dw" "$BOX_PROFILES/$name/"
  done
  # The box needs Claude Code's native build. If one is installed, pin it,
  # so a Homebrew/npm claude on PATH doesn't shadow it.
  if [ -x "$HOME/.local/bin/claude" ]; then
    perl -i -pe "s|^claude\.host = \"(bedrock\|anthropic)\"\$|claude.host = \"\$1\"\nclaude.path = \"$HOME/.local/bin/claude\"|" \
      "$BOX_PROFILES/$name/profile.toml"
  fi
  # Program paths must be absolute: expand a leading ~ in any *.path option.
  perl -i -pe "s|^(\w+\.path = \")~/|\$1$HOME/|" "$BOX_PROFILES/$name/profile.toml"
  echo "installed: $name  (from $(basename "$dir"))"
done

echo
echo "Run one with:  box run <name>   e.g.  box run net-scoped"
box profile list
