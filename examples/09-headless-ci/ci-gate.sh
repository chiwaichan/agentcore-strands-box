#!/bin/sh
# A CI gate: a boxed agent reviews the staged diff and passes or fails
# the pipeline with its exit code.
#
# Usage, from the repo you want checked:
#   export AWS_PROFILE=dev-admin
#   ./examples/09-headless-ci/ci-gate.sh
#
# Exit 0  -> the agent answered PASS
# Exit 1  -> the agent answered FAIL (its reason is printed)
# Exit 2+ -> the run itself failed (box error, network, model)
set -u

PROMPT='Review the output of `git diff HEAD` in this project.
Answer on the FIRST line with exactly PASS or FAIL.
FAIL only for: committed secrets/keys, deleted tests, or syntax errors.
After the first line, give one short reason.'

# --no-banner: plain stdout. Box's own notes go to stderr.
answer=$(box run headless --no-banner -- -p "$PROMPT") || exit 2

echo "$answer"
case "$answer" in
  PASS*) exit 0 ;;
  *)     exit 1 ;;
esac
