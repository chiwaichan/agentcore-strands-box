#!/bin/sh
# Deploy the Box-in-AgentCore example.
# Needs: AWS_PROFILE with admin rights (dev-admin), Docker with buildx.
set -e

: "${AWS_PROFILE:=dev-admin}"
export AWS_PROFILE
REGION="${REGION:-us-west-2}"
NAME="${NAME:-agentcore_strands_box}"
REPO="agentcore-strands-box"
HERE="$(cd "$(dirname "$0")" && pwd)"

ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
ECR="$ACCOUNT.dkr.ecr.$REGION.amazonaws.com"

echo "== 1/4 ECR repo =="
aws ecr describe-repositories --region "$REGION" --repository-names "$REPO" >/dev/null 2>&1 ||
  aws ecr create-repository --region "$REGION" --repository-name "$REPO" >/dev/null
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$ECR"

echo "== 2/4 Build and push (linux/arm64) =="
docker buildx build --platform linux/arm64 --provenance=false \
  -t "$ECR/$REPO:latest" --push "$HERE"

echo "== 3/4 Execution role =="
ROLE="agentcore-strands-box-role"
if ! aws iam get-role --role-name "$ROLE" >/dev/null 2>&1; then
  aws iam create-role --role-name "$ROLE" --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Principal": {"Service": "bedrock-agentcore.amazonaws.com"},
      "Action": "sts:AssumeRole"
    }]
  }' >/dev/null
  aws iam put-role-policy --role-name "$ROLE" --policy-name inline --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {"Effect": "Allow", "Action": ["bedrock:InvokeModel", "bedrock:InvokeModelWithResponseStream"], "Resource": "*"},
      {"Effect": "Allow", "Action": ["ecr:GetAuthorizationToken"], "Resource": "*"},
      {"Effect": "Allow", "Action": ["ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer"], "Resource": "*"},
      {"Effect": "Allow", "Action": ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogGroups", "logs:DescribeLogStreams"], "Resource": "*"},
      {"Effect": "Allow", "Action": ["xray:PutTraceSegments", "xray:PutTelemetryRecords", "cloudwatch:PutMetricData"], "Resource": "*"}
    ]
  }'
  echo "waiting 10s for the role to propagate"; sleep 10
fi
ROLE_ARN=$(aws iam get-role --role-name "$ROLE" --query Role.Arn --output text)

echo "== 4/4 AgentCore runtime =="
EXISTING=$(aws bedrock-agentcore-control list-agent-runtimes --region "$REGION" \
  --query "agentRuntimes[?agentRuntimeName=='$NAME'].agentRuntimeId" --output text)
if [ -n "$EXISTING" ] && [ "$EXISTING" != "None" ]; then
  aws bedrock-agentcore-control update-agent-runtime --region "$REGION" \
    --agent-runtime-id "$EXISTING" \
    --agent-runtime-artifact "{\"containerConfiguration\":{\"containerUri\":\"$ECR/$REPO:latest\"}}" \
    --role-arn "$ROLE_ARN" --network-configuration '{"networkMode":"PUBLIC"}' >/dev/null
  echo "updated runtime $EXISTING"
else
  aws bedrock-agentcore-control create-agent-runtime --region "$REGION" \
    --agent-runtime-name "$NAME" \
    --agent-runtime-artifact "{\"containerConfiguration\":{\"containerUri\":\"$ECR/$REPO:latest\"}}" \
    --role-arn "$ROLE_ARN" --network-configuration '{"networkMode":"PUBLIC"}'
fi

echo "Done. Invoke with: ./agentcore/invoke.sh \"your prompt\""
