#!/bin/sh
# Send one prompt to the deployed Box-in-AgentCore runtime.
#   ./agentcore/invoke.sh "say hi"
#   ./agentcore/invoke.sh --stream "say hi"   # SSE: one event per step
set -e

#   ./agentcore/invoke.sh --session my-chat-1 "remember X"
#   ./agentcore/invoke.sh --session my-chat-1 --continue "what was X?"
STREAM=false; CONT=false; SESSION=""; USER_ID=""; GATEWAY=false; ASYNC=false; TASK=""
while :; do
  case "$1" in
    --stream)   STREAM=true; shift ;;
    --continue) CONT=true; shift ;;
    --session)  SESSION="$2"; shift 2 ;;
    --user)     USER_ID="$2"; shift 2 ;;
    --gateway)  GATEWAY=true; shift ;;
    --async)    ASYNC=true; shift ;;
    --task)     TASK="$2"; shift 2 ;;   # poll: needs the same --session
    *) break ;;
  esac
done
[ -n "$TASK" ] && [ $# -eq 0 ] && set -- "-"   # polling needs no prompt

: "${AWS_PROFILE:=dev-admin}"
export AWS_PROFILE
REGION="${REGION:-us-west-2}"
NAME="${NAME:-agentcore_strands_box}"
PROMPT="${1:?usage: invoke.sh \"prompt\"}"

ARN=$(aws bedrock-agentcore-control list-agent-runtimes --region "$REGION" \
  --query "agentRuntimes[?agentRuntimeName=='$NAME'].agentRuntimeArn" --output text)
[ -n "$ARN" ] || { echo "runtime $NAME not found — run deploy.sh first"; exit 1; }

OUT=$(mktemp)
# AgentCore keeps one microVM per session id (33+ chars required).
SESSION_ARGS=""
if [ -n "$SESSION" ]; then
  SESSION_ARGS="--runtime-session-id $(printf 'box-session-%s-0000000000000000000000' "$SESSION" | cut -c1-40)"
fi

aws bedrock-agentcore invoke-agent-runtime --region "$REGION" \
  --cli-binary-format raw-in-base64-out \
  --agent-runtime-arn "$ARN" $SESSION_ARGS \
  --payload "$(printf '{"prompt": %s, "stream": %s, "continue": %s, "user_id": "%s", "gateway": %s, "async": %s, "task": "%s"}' "$(printf '%s' "$PROMPT" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')" "$STREAM" "$CONT" "$USER_ID" "$GATEWAY" "$ASYNC" "$TASK")" \
  "$OUT" >/dev/null

cat "$OUT"; echo
rm -f "$OUT"
