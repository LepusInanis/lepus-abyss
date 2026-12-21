#!/usr/bin/env bash
set -euo pipefail
branch="${SOURCE_BRANCH:-}"
if [[ "$GITHUB_EVENT_NAME" == push ]]; then
  read -r branch < .github/android/branch.txt
fi
git check-ref-format "refs/heads/$branch"
[[ "$branch" != -* && "$branch" != *'@{'* && "$branch" != 'HEAD' ]]
printf 'branch=%s\n' "$branch" >> "$GITHUB_OUTPUT"
