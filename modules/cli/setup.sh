#!/usr/bin/env bash
set -euo pipefail
dir="$HOME/.local/share/fzf-marks"
# A reviewed commit: the shell sources this repo, and its master is one
# person's account.
commit=1adfd272aaae76850789b6106354492c1f05d3cb
[[ -d $dir ]] || git clone -q https://github.com/urbainvaes/fzf-marks "$dir"
if [[ $(git -C "$dir" rev-parse HEAD) != "$commit" ]]; then
  git -C "$dir" fetch -q --depth 1 origin "$commit"
  git -C "$dir" checkout -q "$commit"
fi
