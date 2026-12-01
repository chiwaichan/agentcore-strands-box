#!/bin/sh
# Show the latest box run and its policy decisions.
set -e

echo "== Recent runs =="
box runs list

echo
echo "Enter a box ID from the list above to see its decisions:"
read -r BOX_ID

echo
echo "== Decisions for $BOX_ID =="
box runs history "$BOX_ID"
