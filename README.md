# Pretraining Workspace

This repository pins the code used for robotics pretraining and keeps large
datasets, caches, checkpoints, shuffle buffers, and logs outside Git history.

See the [ABC vs. RDT infrastructure map](docs/architecture.md) for the
repository topology, data pipelines, environments, and storage boundaries.

## Repository Layout

```text
pretraining-workspace/
  abc/                              # yandaboa/abc submodule
  RoboticsDiffusionTransformer/     # yandaboa/RoboticsDiffusionTransformer submodule
  abc_yam/                          # ABC-130k manifests, cache, and converted episodes
  datasets/                         # shared dataset root
  checkpoints/                      # downloaded and generated checkpoints
  rdt_buffer/                       # RDT producer/consumer shuffle buffer
  wandb/                            # local Weights & Biases files
  scripts/setup-workspace.sh        # creates directories and the RDT dataset link
```

The code repositories are forks with their own histories:

- [yandaboa/abc](https://github.com/yandaboa/abc), forked from
  [amazon-far/abc](https://github.com/amazon-far/abc)
- [yandaboa/RoboticsDiffusionTransformer](https://github.com/yandaboa/RoboticsDiffusionTransformer),
  forked from
  [thu-ml/RoboticsDiffusionTransformer](https://github.com/thu-ml/RoboticsDiffusionTransformer)

## Clone

```bash
git clone --recurse-submodules git@github.com:yandaboa/pretraining-workspace.git
cd pretraining-workspace
./scripts/setup-workspace.sh
```

For an existing clone made without submodules:

```bash
git submodule update --init --recursive
./scripts/setup-workspace.sh
```

The setup script creates the storage directories and links
`RoboticsDiffusionTransformer/data/datasets` to the workspace-level
`datasets/` directory. It does not install dependencies or download data.

## Storage

The storage directories contain tracked `.gitignore` sentinels. Everything
else below them is ignored, including credentials such as `abc_yam/.env`.
Never force-add datasets, model weights, caches, logs, or generated outputs.

Portable defaults used by the forks:

- ABC uses the sibling `abc_yam/` directory. Set `ABC_YAM_ROOT` to override it.
- RDT uses the sibling `rdt_buffer/` directory through `../rdt_buffer` in
  `RoboticsDiffusionTransformer/configs/base.yaml`.

Shared environment defaults for this machine are:

```bash
export HF_HOME=/mnt/storage/hf_cache
export WANDB_DIR="$PWD/wandb"
export ABC_CACHE="$PWD/abc/cache"
export PYTHONNOUSERSITE=1
```

Tokens belong in environment variables or ignored `.env` files, never in Git.

## Environments

The workspace currently uses three separate Conda environments:

- `rdt`: PyTorch training, fine-tuning, inference, and evaluation
- `rdt-data`: TensorFlow/TFDS dataset preparation and the RDT producer
- `abc-yam`: ABC training plus the ABC-130k ingestion and conversion tools

Refer to each submodule's README for its base dependencies. Useful smoke tests
for the configured environments are:

```bash
(cd RoboticsDiffusionTransformer && conda run -n rdt python main.py -h)
(cd RoboticsDiffusionTransformer && conda run -n rdt-data python -m data.producer -h)
(cd abc && conda run -n abc-yam python train.py --help)
```

## Submodule Workflow

Work and commit inside a submodule first, then record its new commit in this
repository:

```bash
cd abc
git add <files>
git commit
git push origin main
cd ..
git add abc
git commit -m "Update ABC submodule"
git push
```

Fresh submodule clones only know about the fork. Add the source project as an
`upstream` remote before syncing upstream changes:

```bash
git -C abc remote add upstream https://github.com/amazon-far/abc.git
git -C RoboticsDiffusionTransformer remote add upstream \
  https://github.com/thu-ml/RoboticsDiffusionTransformer.git
```

To restore every submodule to the exact commit pinned by this repository:

```bash
git submodule update --init --recursive
```
