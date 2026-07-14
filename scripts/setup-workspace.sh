#!/usr/bin/env bash
set -euo pipefail

workspace_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
storage_dirs=(abc_yam checkpoints datasets rdt_buffer wandb)

for directory in "${storage_dirs[@]}"; do
  mkdir -p "$workspace_root/$directory"
done

dataset_link="$workspace_root/RoboticsDiffusionTransformer/data/datasets"
expected_target="../../datasets"

if [[ -L "$dataset_link" ]]; then
  if [[ $(readlink "$dataset_link") != "$expected_target" ]]; then
    ln -sfn "$expected_target" "$dataset_link"
  fi
elif [[ -e "$dataset_link" ]]; then
  printf 'Refusing to replace non-symlink path: %s\n' "$dataset_link" >&2
  exit 1
else
  ln -s "$expected_target" "$dataset_link"
fi

printf 'Workspace storage is ready at %s\n' "$workspace_root"
