# What was done

A short record of this setup, written 1 December 2026.
One idea per line. Read top to bottom.

## 1. Installed Strands Box on the Mac

- `brew install --cask strands-agents/tap/box`
- Version installed: **box 0.3.3**.
- This Mac qualifies: Apple M4, macOS 26.

## 2. Created the first working profile

- `box profile create claude --with claude,bedrock --policy open`
- It lives at `~/.strands/box/profiles/claude/`.
- Claude Code runs inside the box.
- Bedrock requests are signed with the `dev-admin` AWS profile, outside the box.

## 3. Hit two problems, fixed both

**Problem A: Claude Code crashed inside the box (EPERM).**
- Cause: the Homebrew copy of Claude Code doesn't work in a box.
- Fix: use the native install at `~/.local/bin/claude` (updated it to 2.1.331).
- Every profile now pins `claude.path` to the native binary.
- `install-profiles.sh` does this pinning automatically.

**Problem B: Bedrock said "model not available for this account".**
- Cause: the AWS account had no Anthropic model agreement.
- Fix: accepted the agreement with `aws bedrock create-foundation-model-agreement`.
- Claude 5 models are still gated for this account (403).
- **Claude Haiku 4.5 works**, so every profile uses
  `us.anthropic.claude-haiku-4-5-20251001-v1:0`.

## 4. Built eight examples (see the table in README.md)

- Each has a `profile.toml`, policy files, and a README with copy-paste steps.
- `./install-profiles.sh` copies them into `~/.strands/box/profiles/`.
- Why the copy: Box refuses to run a profile stored inside the project —
  the agent could edit its own rules.
- Examples 02–07 turn Claude Code's permission prompts OFF
  (`agent.skip-permissions`) — the box policy is the guardrail instead.

## 5. Proved it works, live

Test 1 — agent answers from inside a box:
- Asked boxed Claude Code to reply "BOX-OK" via Bedrock. It did.

Test 2 — network policy enforced:
- In the `net-scoped` profile, the agent ran two curls.
- `strandsagents.com` (routed) → **200 OK**.
- `example.com` (not routed) → **denied**:
  `policy denied this operation on 'example.com:443' [default-deny]`.

## 6. Built the AgentCore version (folder: `agentcore/`)

- A `linux/arm64` container: Amazon Linux 2023 + Box + native Claude Code.
- `app.py` answers AgentCore's `/invocations` and `/ping`.
- Each request runs Claude Code inside a box, in the microVM.
- `deploy.sh` builds, pushes to ECR, and creates the runtime (uses `dev-admin`).
- `invoke.sh` sends a prompt to the deployed runtime.

## Things to know

- The Bedrock model agreement is an **account-level change** (no cost until use).
- Box telemetry is ON by default; turn off with `box telemetry off`.
- See every decision of a past run: `box runs list`, then `box runs history <box-id>`.
- Developer preview: expect changes between Box versions.
