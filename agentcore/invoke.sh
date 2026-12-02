#!/bin/sh
# Send one prompt to the deployed Box-in-AgentCore runtime.
#   ./agentcore/invoke.sh "say hi"
set -e

: "${AWS_PROFILE:=dev-admin}"
export AWS_PROFILE
REGION="${REGION:-us-west-2}"
NAME="${NAME:-agentcore_strands_box}"
PROMPT="${1:?usage: invoke.sh \"prompt\"}"

ARN=$(aws bedrock-agentcore-control list-agent-runtimes --region "$REGION" \
  --query "agentRuntimes[?agentRuntimeName=='$NAME'].agentRuntimeArn" --output text)
[ -n "$ARN" ] || { echo "runtime $NAME not found — run deploy.sh first"; exit 1; }

OUT=$(mktemp)
aws bedrock-agentcore invoke-agent-runtime --region "$REGION" \
  --cli-binary-format raw-in-base64-out \
  --agent-runtime-arn "$ARN" \
  --payload "$(printf '{"prompt": %s}' "$(printf '%s' "$PROMPT" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')")" \
  "$OUT" >/dev/null

cat "$OUT"; echo
rm -f "$OUT"
