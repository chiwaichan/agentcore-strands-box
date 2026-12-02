# Strands Box inside AgentCore Runtime

Run Box in the cloud, with AgentCore providing the microVM.

Why both?

- **AgentCore Runtime** gives every session its own microVM in AWS.
  Hard isolation, auto-scaling, per-session state.
- **Strands Box** runs INSIDE that microVM and adds the policy layer:
  default-deny network, command guards, budgets — the same `.dw`
  rules as the local examples.
- This stacking is the Strands team's own recommendation for
  multi-tenant / cloud use.

## What's in this folder

| File | What it is |
| --- | --- |
| `Dockerfile` | ARM64 image: Box + native Claude Code + the profile |
| `app.py` | Tiny HTTP server AgentCore calls (`/invocations`, `/ping`) |
| `profile/profile.toml` | The Box profile baked into the image |
| `profile/policy.dw` | Scoped policy: model + named hosts only, write budget |
| `profile/guards.dw` | Command guards: no `rm`, no `git commit --amend` |
| `deploy.sh` | Build (CodeBuild via ECR), create the runtime — uses the `dev-admin` AWS profile |
| `invoke.sh` | Send a prompt to the deployed runtime |

## How a request flows

1. Caller invokes the AgentCore runtime with a JSON prompt.
2. `app.py` receives it inside the microVM.
3. It starts Claude Code in a box: `box run claude -- -p "<prompt>"`.
4. The box checks every command, file, and network call against policy.
5. Bedrock calls are signed with the runtime's execution role —
   the agent never holds credentials.
6. The reply goes back to the caller.

## Deploy

```sh
export AWS_PROFILE=dev-admin
./agentcore/deploy.sh
```

## Invoke

```sh
export AWS_PROFILE=dev-admin
./agentcore/invoke.sh "List the files in your project and say hi"

# Streaming: one SSE event per step (init, tool use, text deltas, result)
./agentcore/invoke.sh --stream "say hi"
```

Streaming proven live: `--stream` returned 30+ `data:` events for a
short prompt — Claude Code's `stream-json` lines forwarded as SSE
through `/invocations` (`{"stream": true}` in the payload).

## Sessions

```sh
./agentcore/invoke.sh --session chat-a "Remember: the codeword is tui."
./agentcore/invoke.sh --session chat-a --continue "What is the codeword?"
#   -> tui
./agentcore/invoke.sh --session chat-b --continue "What is the codeword?"
#   -> NONE (different session, different microVM, no shared state)
```

All three lines ran live as shown. Same `--session` → AgentCore routes
to the same microVM, where the box's storage still holds the
conversation; `--continue` resumes it. Sessions end after ~15 min idle —
state inside the microVM is gone then (durable state belongs in
AgentCore Memory or your own store).

## Proven live in the microVM (2 Dec 2026)

One invocation, four checks, from inside the deployed runtime:

| Command | Result |
| --- | --- |
| `curl https://strandsagents.com` | `200 OK` — the one routed docs host |
| `curl https://example.com` | denied — default-deny network |
| `rm /tmp/x` | denied — `/tmp` outside grants, and `no_rm` |
| `git commit --amend` | denied — `no_amend` guard |

Same `.dw` rules as the local examples, enforced in the cloud.

## Identity-vended credentials (A5)

The demo key lives in an AgentCore Identity **API-key credential
provider** (`box-demo`) — not in the image, not in an env var, not in
code. Per request:

1. `app.py` gets a workload access token
   (`GetWorkloadAccessTokenForUserId`, the runtime's auto-created
   workload identity, `user_id` from the payload).
2. Trades it for the key (`GetResourceApiKey`) and hands it to `box run`
   as `DEMO_API_KEY`.
3. The profile's credentialed route (`postman-echo.com`) gives the agent
   a STAND-IN and injects the real key on the wire.

Proven live:

```sh
./agentcore/invoke.sh --user demo-user "curl postman-echo.com/get with Bearer $DEMO_API_KEY; show the header and your env value"
# env the agent sees:   strands_box_5640…   (stand-in)
# echo response header: Bearer [REDACTED]   (Box scrubs the real key
#                        from the RESPONSE too — unreadable both ways)
```

Setup once:
`aws bedrock-agentcore-control create-api-key-credential-provider --name box-demo --api-key …`
plus `bedrock-agentcore:GetWorkloadAccessTokenForUserId` /
`GetResourceApiKey` and `secretsmanager:GetSecretValue` on the execution role.

Note: the provider stores its key in a Secrets Manager secret (~$0.40/mo).
This demo's provider has been DELETED to avoid that — recreate it with the
command above to re-run A5. Without it, invocations still work; the route
just carries a placeholder.

## Gateway as the MCP server (A6)

AgentCore Gateway turns a Lambda into MCP tools; the box signs each MCP
call with the execution role (IAM inbound auth — no OAuth to manage):

```sh
./agentcore/invoke.sh --gateway "use add-tool___add_numbers with a=17 b=25"
#   -> 42     (proven live, locally and from inside the runtime)
```

Setup once: a Lambda (`box-gw-add`), a gateway role that may invoke it,
`create-gateway --authorizer-type AWS_IAM --protocol-type MCP`, and a
lambda target with an inline tool schema. The execution role gets
`bedrock-agentcore:InvokeGateway`.

The Box trick worth knowing: Box refuses to SigV4-sign for a host whose
service it can't derive ("refusing to sign with a guessed scope"). A
backend row states the scope explicitly:

```toml
[[egress.gateway.backends]]
url = "https://<gateway-id>.gateway.bedrock-agentcore.us-west-2.amazonaws.com"
auth.ref = "aws://"
auth.aws.region = "us-west-2"
auth.aws.service = "bedrock-agentcore"
```

## Async tasks (A7)

```sh
./agentcore/invoke.sh --session work-1 --async "big multi-step task"
#   -> {"accepted": true, "task": "27038388"}    (immediately)
./agentcore/invoke.sh --session work-1 --task 27038388
#   -> {"status": "done", "result": …}           (poll; same session!)
```

Proven live. While a task runs, `/ping` answers `HealthyBusy`, which
keeps the session's microVM alive. The task table lives in that microVM,
so polls must use the same `--session`. The profile's write budget keeps
a runaway task bounded.

## Audit in CloudWatch

After every invocation, `app.py` prints the box's full decision history,
one line per decision, prefixed `BOX-AUDIT`. Find denials in the runtime's
log group (`/aws/bedrock-agentcore/runtimes/<id>-DEFAULT`):

```sh
aws logs tail <log-group> --since 1h | grep 'BOX-AUDIT' | grep deny
```

Proven live — the denied curl from the guardrail test shows up as:

```text
BOX-AUDIT b-d517d4c9… deny  net:connect  example.com:443  <default-deny>  no permit matched
```

## Fixes that got it running (Dec 2026)

- AL2023 base image now ships `coreutils-single`; installing `coreutils`
  conflicts. Dropped it from the Dockerfile.
- `invoke.sh` needs `--cli-binary-format raw-in-base64-out`, or the CLI
  base64-mangles the JSON payload (runtime saw bytes, answered 500).
- `app.py` now prints tracebacks to stderr → CloudWatch.

## Notes

- AgentCore Runtime requires a `linux/arm64` image serving
  `POST /invocations` and `GET /ping` on port 8080.
- Box on Linux needs glibc 2.34+; the image uses Amazon Linux 2023.
- Box telemetry is turned off in the image.
- Developer preview on both sides: expect rough edges.
