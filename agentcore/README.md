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
| `profile/policy.dw` | Scoped policy: model + named hosts only |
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
```

## Notes

- AgentCore Runtime requires a `linux/arm64` image serving
  `POST /invocations` and `GET /ping` on port 8080.
- Box on Linux needs glibc 2.34+; the image uses Amazon Linux 2023.
- Box telemetry is turned off in the image.
- Developer preview on both sides: expect rough edges.
