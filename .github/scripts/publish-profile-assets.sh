#!/usr/bin/env bash
set -euo pipefail

target_branch="${1:?usage: publish-profile-assets.sh BRANCH SOURCE_DIR FILE...}"
source_dir="${2:?usage: publish-profile-assets.sh BRANCH SOURCE_DIR FILE...}"
shift 2
if (($# == 0)); then
  echo "At least one generated file is required." >&2
  exit 2
fi

publish_path="$(mktemp -d "${RUNNER_TEMP:-/tmp}/profile-output.XXXXXX")"
git fetch origin "$target_branch" --depth=1 2>/dev/null || true

if git show-ref --verify --quiet "refs/remotes/origin/$target_branch"; then
  git worktree add --detach "$publish_path" "origin/$target_branch"
  git -C "$publish_path" switch -c "publish-$target_branch"
else
  git worktree add --detach "$publish_path" HEAD
  git -C "$publish_path" switch --orphan "publish-$target_branch"
  git -C "$publish_path" rm -r --cached --ignore-unmatch -f .
fi

for file in "$@"; do
  if [[ ! -s "$source_dir/$file" ]]; then
    echo "Generated asset is missing or empty: $source_dir/$file" >&2
    exit 1
  fi
  mkdir -p "$publish_path/$(dirname "$file")"
  cp "$source_dir/$file" "$publish_path/$file"
  git -C "$publish_path" add -f -- "$file"
done

if git -C "$publish_path" diff --cached --quiet; then
  echo "Generated assets are unchanged."
  exit 0
fi

git -C "$publish_path" config user.name "github-actions[bot]"
git -C "$publish_path" config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git -C "$publish_path" commit -m "ci(profile): refresh generated assets ($target_branch)"
git -C "$publish_path" push origin "HEAD:refs/heads/$target_branch"
