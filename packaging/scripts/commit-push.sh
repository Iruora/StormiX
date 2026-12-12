#!/usr/bin/env bash
# Commits everything in a cloned repository and pushes it:
#   commit-push.sh DIR MESSAGE [BRANCH]
# BRANCH defaults to the clone's current branch (main for a new repository).
# Nothing to commit, as on a rerun for the same release, is not an error.
set -euo pipefail
dir=$1 message=$2
cd "$dir"
branch=${3:-$(git symbolic-ref --short HEAD 2> /dev/null || echo main)}
git add -A
if git diff --cached --quiet; then
  echo "$dir: already up to date"
  exit 0
fi
git -c user.name="${GIT_NAME:-stormix-release-bot}" -c user.email="${GIT_EMAIL:-actions@users.noreply.github.com}" \
  commit -q -m "$message"
git push origin "HEAD:$branch"
echo "$dir: pushed \"$message\" to $branch"
