# ABC vs. RDT Infrastructure

This workspace keeps ABC and RDT as independently versioned Git submodules.
They share the host's large-storage and experiment infrastructure, but their
data preparation and training paths are intentionally separate.

## Repository Topology

```mermaid
flowchart TB
    Workspace["pretraining-workspace<br/>parent repository"]

    subgraph Code["Versioned code"]
        ABC["abc/<br/>yandaboa/abc submodule"]
        RDT["RoboticsDiffusionTransformer/<br/>yandaboa/RoboticsDiffusionTransformer submodule"]
        Setup["scripts/setup-workspace.sh<br/>storage directories and dataset link"]
    end

    subgraph Storage["Ignored large storage"]
        ABCYAM["abc_yam/<br/>ABC manifests, MCAP staging, converted cache"]
        Datasets["datasets/<br/>TFDS and other RDT source datasets"]
        Buffer["rdt_buffer/<br/>RDT disk-shuffle chunks"]
        Checkpoints["checkpoints/<br/>optional shared model staging"]
        WandB["wandb/<br/>experiment logs"]
    end

    Workspace -->|pins commit| ABC
    Workspace -->|pins commit| RDT
    Workspace --> Setup
    Setup -.->|creates directories| Storage
    Setup -.->|relative symlink| Datasets
    ABC --> ABCYAM
    ABC -.-> Checkpoints
    ABC -.-> WandB
    RDT --> Datasets
    RDT --> Buffer
    RDT -.-> Checkpoints
    RDT -.-> WandB
```

Solid arrows are required data paths. Dotted arrows are setup, logging, or
optional shared-output paths. Both projects can also keep ignored checkpoints
inside their own submodule directories.

## Data and Training Pipelines

```mermaid
flowchart LR
    subgraph ABCFlow["ABC lane - abc-yam environment"]
        ABCSource["Hugging Face<br/>XDOF/ABC-130k MCAP"]
        Windows["build_yam_windows.py<br/>episode and rolling-window manifests"]
        Ingest["run_yam_ingest.py<br/>pipelined download and conversion"]
        Staging["abc_yam/cache/staging<br/>raw MCAP windows"]
        Export["export_mcap.py<br/>aligned video plus state/action"]
        Cache["abc_yam/cache<br/>ready, active, evictable"]
        ABCTrain["train.py<br/>ABC-DiT training"]
        ABCOutput["ABC checkpoints<br/>and W&B metrics"]

        ABCSource --> Windows --> Ingest
        Ingest --> Staging --> Export --> Cache --> ABCTrain --> ABCOutput
    end

    subgraph RDTFlow["RDT lane"]
        RDTSource["Open X-Embodiment<br/>TFDS and TFRecord datasets"]
        Producer["rdt-data environment<br/>python -m data.producer"]
        Shuffle["rdt_buffer/<br/>disk producer-consumer buffer"]
        RDTTrain["rdt environment<br/>pretrain.sh to main.py"]
        RDTOutput["RDT checkpoints<br/>and W&B or TensorBoard metrics"]

        RDTSource --> Producer --> Shuffle --> RDTTrain --> RDTOutput
    end

    HFCache["HF_HOME<br/>/mnt/storage/hf_cache"]
    SharedLogs["wandb/<br/>shared log root"]
    HFCache -.-> ABCTrain
    HFCache -.-> RDTTrain
    ABCOutput -.-> SharedLogs
    RDTOutput -.-> SharedLogs
```

The important operational difference is the training boundary:

| Concern | ABC | RDT |
| --- | --- | --- |
| Primary source | ABC-130k MCAP episodes | Open X-Embodiment TFDS/TFRecord datasets |
| Preparation | Download, video/state conversion, validation, rolling-cache management | TensorFlow producer decompresses and preprocesses samples |
| Intermediate storage | Converted episode directories under `abc_yam/cache/` | Shuffled sample chunks under `rdt_buffer/` |
| Environment split | `abc-yam` handles preparation and training | `rdt-data` produces data; `rdt` trains with PyTorch |
| Training entrypoint | `abc/train.py` | `RoboticsDiffusionTransformer/pretrain.sh` / `main.py` |
| Default configuration | Explicit train/validation episode directories and normalization stats | `configs/base.yaml` plus dataset lists and sampling weights |

## Git Ownership

Changes to either model stack are committed and pushed inside that submodule
first. The parent repository then records the new submodule commit. Datasets,
credentials, generated checkpoints, and logs never belong in a submodule or
the parent Git history.
