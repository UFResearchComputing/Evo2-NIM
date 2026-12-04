# Evo2-NIM
Tutorial to run Evo2 NIM on the University of Florida's HiPerGator (HPG) using Apptainer and Slurm.

Evo 2 is a biological foundation model for genomic sequence modeling at single-nucleotide resolution. Developed by Arc Institute and collaborators, it was trained on approximately nine trillion nucleotides from across the domains of life. NVIDIA NIM provides an HTTP API for running Evo 2 locally on GPU resources.

## Features

- DNA sequence generation from an input nucleotide sequence.
- Forward-pass inference for sequence analysis, including optional logits and layer outputs.
- 7B and 40B model variants using the same NIM container image.
- GPU-accelerated inference through a local REST API, accessible from shell and Python clients.
- Centrally managed model caches to avoid redundant downloads.

## Prerequisites

- A HiPerGator account with access to GPU resources and writable `/blue` storage.
- Apptainer and an NVIDIA GPU allocation.
- Access to the prepared Evo 2 NIM 2.2 Apptainer image and its B200 compatibility patch.
- Read access to the centrally prepared model caches. The launcher uses the shared caches without an NGC API key; if artifacts are missing, contact the installation maintainer.
- `curl` and optionally Python 3 or `jq` for API requests and JSON inspection.

### Tested configuration on HiPerGator

The following are local test configurations, not minimum hardware requirements. Both model variants completed startup on one B200 using the patched image. The unified launcher has also been tested successfully in interactive and Slurm batch sessions. The 40B run selected a maximum sequence length of 20,000 tokens automatically; the full research-model context length was not validated.

| Resource | Evo 2 7B | Evo 2 40B |
| --- | --- | --- |
| GPU | 1 B200 | 1 B200 |
| CPU cores (example request) | 16 | 16 |
| Host RAM (starting request) | 128 GiB | 128 GiB |
| NVIDIA published disk requirement | 50 GB | 110 GB |
| NIM variant | `7b` | `40b` |

> **Resource note for Evo 2 40B:** One B200 GPU and a Slurm host-memory request of `--mem=128G` are sufficient for the tested basic workload. This is not a minimum or a guarantee for every workload. Longer input sequences, more generated tokens, larger batches or more demanding analyses may require more GPU memory, additional GPUs, more host RAM (for example, `--mem=256G`), additional CPUs or longer wall time. Monitor GPU and host memory usage and increase resources as needed. Additional GPUs must be supported by the model parallelism configuration; allocation alone does not guarantee that they will be used. The `--mem` option requests host RAM, not disk storage or GPU memory.

See the [NVIDIA prerequisites and support matrix](https://docs.nvidia.com/nim/bionemo/evo2/get-started/prerequisites) for vendor-supported configurations. The published disk requirements refer to model storage; the shared installation avoids duplicating those weights in each user directory. Allow space for runtime files and logs.

## Getting Started

### 1. Prepare your working directory

Replace `groupname` with your allocated HiPerGator storage group. Use your own writable directory for logs, runtime home, workspace and any private cache metadata.

```bash
export BLUE_GROUP=groupname
export EVO2_USER_DIR="/blue/$BLUE_GROUP/$USER/evo2"
mkdir -p "$EVO2_USER_DIR/log"
cd "$EVO2_USER_DIR"
```

Clone the tutorial repository into your working directory:

```bash
git clone https://github.com/UFResearchComputing/Evo2-NIM.git
cd Evo2-NIM
```

The prepared image and compatibility patch are located in the shared installation directory used for the local test:

```bash
export EVO2_INSTALL_DIR=/blue/data/ai/models/healthcare_life_science/evo2
ls -l "$EVO2_INSTALL_DIR/evo2_fixed.sif" "$EVO2_INSTALL_DIR/patches/hyena.py"
```

If access is unavailable, contact UF Research Computing. Do not copy or rebuild the image unless needed. The same SIF is used for both variants.

### 2. Shared installation and repository layout

The centrally managed installation is intended to provide both model variants without requiring individual downloads:

```text
/blue/data/ai/models/healthcare_life_science/evo2/
├── evo2_fixed.sif
├── nim_cache_7b/             
├── nim_cache_40b/
└── patches/
    └── hyena.py
```

The GitHub tutorial repository contains lightweight scripts and documentation only:

```text
Evo2-NIM/
├── README.md
├── run_evo2.sh
├── .gitignore
├── images/
└── evo2_tutorial/
    ├── evo2_client.py
    ├── compare_sequences.py
    └── benchmark_evo2.py
```

Each user keeps writable runtime files under their own `/blue` allocation:

```text
/blue/groupname/gatorlink/evo2/
├── Evo2-NIM/
├── log/
├── nim_workspace_7b/
├── nim_workspace_40b/
├── nim_home_7b/
└── nim_home_40b/
```

> **Deployment validation:** The unified launcher has been reported working in both interactive and Slurm batch sessions using the shared installation. The launcher mounts the model cache read-only and creates separate writable runtime directories per job. Simultaneous use by different accounts and every port configuration have not yet been independently validated.

### 3. Launch script

Use the provided [run_evo2.sh](run_evo2.sh) for both model variants and both execution modes. No separate `.slurm` file or submission wrapper is required.

The launcher selects the shared cache based on the model argument, applies the prepared B200 compatibility settings, creates private per-job workspace and runtime home directories, and records a runtime log under `$EVO2_USER_DIR/log`. The default model is `7b`; the default API port is `8000`. Set `BLUE_GROUP` or `EVO2_USER_DIR` explicitly to match your storage allocation. The launcher defaults to one B200, 16 CPUs, 128 GB of host memory and one hour when submitted through Slurm; batch command-line options can override these defaults.

## Launch Evo 2 on HPG Desktop (Interactive)

1. Go to [Open OnDemand (OOD)](https://ood.rc.ufl.edu/) and launch a HiPerGator Desktop with one B200 GPU, 16 CPUs and 128 GiB of host RAM. Select the appropriate Slurm account, QoS and job duration for your group.
2. Open a terminal within the allocated desktop session. Configure your storage directory and navigate to the cloned repository:

   ```bash
   export BLUE_GROUP=groupname
   export EVO2_USER_DIR="/blue/$BLUE_GROUP/$USER/evo2"
   cd "$EVO2_USER_DIR/Evo2-NIM"
   ```

3. Start either model (choose one command):

   ```bash
   bash run_evo2.sh 7b
   # Or launch the 40B model:
   # bash run_evo2.sh 40b
   ```

4. Keep the server terminal open. In a second terminal on the same compute node, check readiness:

   ```bash
   curl -i http://localhost:8000/v1/health/ready
   ```

   An HTTP 200 response indicates readiness. Startup includes checkpoint restoration and warmup. The shared cache avoids downloading another copy of the model weights.

### Alternative: Interactive Slurm allocation from a terminal

Instead of using the desktop, request an interactive GPU allocation from the login node (replace `groupname` with your Slurm account):

```bash
srun --partition=hpg-b200 --account=groupname \
    --nodes=1 --ntasks=1 --cpus-per-task=16 \
    --gres=gpu:1 --mem=128G --time=01:00:00 \
    --pty /bin/bash -i
```

Add `--qos` if required by your allocation. Once on the compute node, set the storage variables as above, navigate to the repository and run `bash run_evo2.sh 7b` or `bash run_evo2.sh 40b`.

## Launch Evo 2 with Slurm (Batch)

Use the same launcher as a batch script. From the login node, configure your personal storage and Slurm account. The account and storage group may differ.

```bash
export BLUE_GROUP=groupname
export SLURM_ACCOUNT=groupname
export EVO2_USER_DIR="/blue/$BLUE_GROUP/$USER/evo2"
mkdir -p "$EVO2_USER_DIR/log"
cd "$EVO2_USER_DIR/Evo2-NIM"
```

The log directory must exist before submission.

### Evo 2 7B

```bash
sbatch --account="$SLURM_ACCOUNT" --mem=128G \
    --output="$EVO2_USER_DIR/log/evo2_7b_%j.out" \
    --error="$EVO2_USER_DIR/log/evo2_7b_%j.err" \
    run_evo2.sh 7b
```

### Evo 2 40B

```bash
sbatch --account="$SLURM_ACCOUNT" --mem=128G \
    --output="$EVO2_USER_DIR/log/evo2_40b_%j.out" \
    --error="$EVO2_USER_DIR/log/evo2_40b_%j.err" \
    run_evo2.sh 40b
```

For a more demanding 40B workload, increase the host-memory request to `--mem=256G` as appropriate, and consider other resource adjustments described in the prerequisites. Add the appropriate `--qos` if required. The shared weights stay on disk regardless of the requested host RAM.

### Monitor the job

```bash
squeue -u "$USER" -o '%.18i %.20j %.10T %.20N'
```

Record the job ID and compute node. Replace `JOB_ID` below with the actual job ID:

```bash
tail -f "$EVO2_USER_DIR/log/evo2_40b_JOB_ID.out"
```

For 7B, use the corresponding `evo2_7b_JOB_ID.out` file. The server is ready when the log reports `Application startup complete`. If permitted by cluster access rules, open another terminal on the allocated node, or use the compute node hostname from an authorized client.

### Multiple servers

Jobs use independent runtime directories. If port 8000 is already occupied on the compute node, the launcher reports a conflict. Set a different port before launching or submitting, for example:

```bash
export EVO2_PORT=8001
```

Use the same port in your client URL. The launcher requests this port through `NIM_HTTP_API_PORT`; verify the actual listening port in the startup log. Distinct ports do not provide authentication or network isolation.

## Running Inference

### 1. Verify the API service

On the server node:

```bash
export EVO2_BASE_URL=http://localhost:8000
```

From another permitted HiPerGator node, replace `COMPUTE_NODE` with the assigned hostname:

```bash
export EVO2_BASE_URL=http://COMPUTE_NODE:8000
```

Check the service:

```bash
curl -i "$EVO2_BASE_URL/v1/health/ready"
curl -i "$EVO2_BASE_URL/v1/health/live"
curl -fsS "$EVO2_BASE_URL/v1/models"
curl -fsS "$EVO2_BASE_URL/v1/metadata"
curl -fsS "$EVO2_BASE_URL/v1/manifest" -o evo2_manifest.json
```

If `jq` is available, inspect the saved manifest with `jq . evo2_manifest.json`. Run `nvidia-smi` on the server node to inspect GPU memory usage. For completed batch jobs, `sacct -j JOB_ID --format=JobID,State,Elapsed,ReqMem,MaxRSS` can help assess host-memory usage (replace `JOB_ID` with your job ID).

> The service binds to port 8000 on all interfaces in the tested default configuration. If you set `EVO2_PORT`, use the actual listening port in all API commands. Do not expose it publicly or assume it has authentication. Follow HiPerGator access and data-security policies. Run one service per node/port unless separate ports are configured.

### 2. Generate a DNA sequence using curl

The example uses a short, artificial DNA string for API validation. The input is a DNA sequence, and `num_tokens` specifies the requested number of generated tokens.

```bash
curl --fail-with-body -sS \
    -H 'Content-Type: application/json' \
    -X POST "$EVO2_BASE_URL/biology/arc/evo2/generate" \
    -d '{"sequence":"ACTGACTGACTGACTG","num_tokens":8,"top_k":1,"enable_sampled_probs":true}' \
    -o evo2_output.json
cat evo2_output.json
```

The response contains generation results and, when requested, probabilities associated with sampled tokens. Consult the [endpoint documentation](https://docs.nvidia.com/nim/bionemo/evo2/endpoints) for the exact response schema and supported options. Generated sequences are model predictions, not experimentally validated results.

## Advanced Usage

The `evo2_tutorial/` directory contains three Python examples. Keep the NIM service running while executing them in a separate terminal.

```bash
cd "$EVO2_USER_DIR/Evo2-NIM/evo2_tutorial"
export EVO2_BASE_URL=http://localhost:8000
```

If the service is running on another compute node, replace `localhost` with its hostname. The examples assume the scripts read `EVO2_BASE_URL`; verify their configuration if using a different version of the scripts.

### 1. Basic DNA sequence generation

[evo2_client.py](evo2_tutorial/evo2_client.py) demonstrates submitting an example DNA sequence to the REST API and displaying the response.

```bash
python3 evo2_client.py
```

### 2. Compare DNA sequences

[compare_sequences.py](evo2_tutorial/compare_sequences.py) demonstrates comparing inference responses for different example DNA sequences.

```bash
python3 compare_sequences.py
```

### 3. Benchmark inference performance

[benchmark_evo2.py](evo2_tutorial/benchmark_evo2.py) demonstrates evaluating inference performance. Run it against each model variant separately for comparison.

```bash
python3 benchmark_evo2.py
```

Keep the GPU type, input sequences, generation settings and benchmark procedure consistent when comparing 7B and 40B. Record the actual checkpoint variant, latency and throughput where reported by the benchmark. Results depend on sequence length, runtime configuration and attention backend.

## Stopping the NIM Service

### Interactive Session

To stop the NIM service, press `Ctrl+C` in the server terminal. 
If the service does not respond, press `Ctrl+\` as an alternative.

> **Note:** `Ctrl+\` sends a `SIGQUIT` signal, which may terminate 
> the process abruptly and generate a core dump.

Once the service has stopped, exit the interactive allocation 
if you no longer need the allocated resources:

```bash
exit
```

### Slurm Batch Job

Check your running jobs:

```bash
squeue -u "$USER"
```

Cancel the corresponding job using its actual Slurm job ID:

```bash
scancel JOB_ID
```

### Verify Shutdown

Confirm that the NIM service is no longer responding by checking 
the readiness endpoint on the server node:

```bash
curl http://localhost:8000/v1/health/ready
```

A connection failure indicates that the endpoint is no longer accessible.

Check whether the server processes have released GPU memory 
while you still have access to the compute node:

```bash
nvidia-smi
```

Verify that the Slurm job has terminated:

```bash
squeue -u "$USER"
```

> **Important:** Stopping the NIM service within an interactive session does not automatically release the Slurm allocation. You must exit the interactive session or cancel the Slurm job to release the allocated GPU, CPU, and memory resources. Keep the model cache for future launches. There is no need to remove the downloaded checkpoints after each run. Do not delete shared or other users' files.

## Troubleshooting

| Issue | Recommended action |
| --- | --- |
| Connection refused | Verify the Slurm job is running, check readiness and confirm the hostname and port. |
| Missing or incomplete model cache | Contact the shared installation maintainer to verify cache completeness and permissions. |
| Read-only filesystem or permission errors | Verify shared-cache read access and writable private workspace/home; if NIM attempts cache writes, ask the maintainer to validate a private metadata cache. |
| FlashAttention unavailable on B200 | Use the prepared Hyena attention-backend patch and disable Flash Decode as shown in the launcher. |
| NCCL topology merge error | Retain `NCCL_NET_MERGE_LEVEL=LOC` in the tested launcher. |
| GPU out of memory | Reduce the requested sequence length or evaluate additional GPU resources. |
| `/v1/models` reports 7B after selecting 40B | Verify the selected profile, actual checkpoint and parameter count in the startup logs. The default manifest contains `model: arc/evo2-7b`; the launcher sets `NIM_SERVED_MODEL_NAME` to the chosen variant, but the API label should still be verified. |

### Verify the 40B checkpoint

```bash
apptainer exec --cleanenv --env NIM_VARIANT=40b \
    "$EVO2_INSTALL_DIR/evo2_fixed.sif" \
    python /opt/nim/select_profile.py
```

In the tested image, this returned profile `c0efd4ff4b5cb005a1ef69834a5df3ae37484d637fccda5d1d041693399f8554`. The 40B startup log showed `hyena40b_arclong_context_config_1`, 41,119,409,152 parameters, successful checkpoint restoration, cuDNN FusedAttention and successful warmup on one B200. These provide stronger evidence of the loaded variant than the advertised model ID alone.

## References

- [NVIDIA Evo 2 NIM documentation](https://docs.nvidia.com/nim/bionemo/evo2/2.1.0/quickstart-guide)
- [NVIDIA Evo 2 NIM endpoints](https://docs.nvidia.com/nim/bionemo/evo2/endpoints)
- [Arc Institute Evo 2 source code](https://github.com/ArcInstitute/evo2)
- [Evo 2 research paper (Nature)](https://doi.org/10.1038/s41586-026-10176-5)
- [Evo Designer](https://arcinstitute.org/tools/evo/evo-designer)
- [Evo Mech Interp Visualizer](https://arcinstitute.org/tools/evo/evo-mech-interp)
- [UF Research Computing documentation](https://docs.rc.ufl.edu/)
