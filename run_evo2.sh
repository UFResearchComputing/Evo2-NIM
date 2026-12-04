#!/bin/bash
#SBATCH --job-name=evo2-nim
#SBATCH --partition=hpg-b200
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --gres=gpu:1
#SBATCH --mem=128G
#SBATCH --time=01:00:00

set -euo pipefail
umask 077

# Shared installation (maintained by UF Research Computing)
BASE_DIR="/blue/data/ai/models/healthcare_life_science/evo2"
EVO2_IMAGE="$BASE_DIR/evo2_fixed.sif"
PATCH_DIR="$BASE_DIR/patches"
HYENA_PATH="/usr/local/lib/python3.12/dist-packages/nemo/collections/llm/gpt/model/hyena.py"

# Select model variant
VARIANT="${1:-7b}"
case "$VARIANT" in
    7b) LOCAL_NIM_CACHE="$BASE_DIR/nim_cache_7b" ;;
    40b) LOCAL_NIM_CACHE="$BASE_DIR/nim_cache_40b" ;;
    *) echo "Usage: bash run_evo2.sh [7b|40b]" >&2; exit 1 ;;
esac

# Personal storage: override BLUE_GROUP or EVO2_USER_DIR if needed
BLUE_GROUP="${BLUE_GROUP:-$(id -gn)}"
USER_DIR="${EVO2_USER_DIR:-/blue/$BLUE_GROUP/$USER/evo2}"
RUN_ID="${SLURM_JOB_ID:-interactive}-$$"
LOCAL_NIM_WORKSPACE="$USER_DIR/nim_workspace_${VARIANT}/$RUN_ID"
LOCAL_NIM_HOME="$USER_DIR/nim_home_${VARIANT}/$RUN_ID"
LOG_DIR="$USER_DIR/log"
PORT="${EVO2_PORT:-8000}"

# Validate shared installation before launching
for path in "$EVO2_IMAGE" "$PATCH_DIR/hyena.py"; do
    [[ -r "$path" ]] || { echo "Cannot read: $path" >&2; exit 1; }
done
[[ -d "$LOCAL_NIM_CACHE" && -r "$LOCAL_NIM_CACHE" && -x "$LOCAL_NIM_CACHE" ]] || {
    echo "Cannot access shared cache: $LOCAL_NIM_CACHE" >&2; exit 1;
}
mkdir -p "$LOCAL_NIM_WORKSPACE" "$LOG_DIR" \
    "$LOCAL_NIM_HOME/.cache/"{bionemo,torch,huggingface} \
    "$LOCAL_NIM_HOME/.triton"

# Remove conflicting overrides from previous launches
unset NIM_MODEL_PROFILE APPTAINERENV_NIM_MODEL_PROFILE SINGULARITYENV_NIM_MODEL_PROFILE
unset NIM_VARIANT SINGULARITYENV_NIM_VARIANT
unset SINGULARITYENV_NIM_SERVED_MODEL_NAME
unset APPTAINERENV_HOME SINGULARITYENV_HOME
for name in NVTE_FLASH_ATTN NVTE_FUSED_ATTN NVTE_UNFUSED_ATTN; do
    unset "$name" "APPTAINERENV_$name" "SINGULARITYENV_$name"
done

# Model selection and API configuration
export APPTAINERENV_NIM_VARIANT="$VARIANT"
export APPTAINERENV_NIM_SERVED_MODEL_NAME="arc/evo2-$VARIANT"
export APPTAINERENV_NIM_LOG_LEVEL=INFO
export APPTAINERENV_NIM_HTTP_API_PORT="$PORT"

# B200 compatibility settings
export APPTAINERENV_EVO2_FLASH_DECODE=False
export APPTAINERENV_NCCL_NET_MERGE_LEVEL=LOC
export APPTAINERENV_TORCHINDUCTOR_COMPILE_THREADS=1
export APPTAINERENV_NVTE_DEBUG=1
export APPTAINERENV_NVTE_DEBUG_LEVEL=2
if [[ -n "${CUDA_VISIBLE_DEVICES:-}" ]]; then
    export APPTAINERENV_CUDA_VISIBLE_DEVICES="$CUDA_VISIBLE_DEVICES"
fi

# Shared cache mode: no credentials passed to NIM
unset NGC_API_KEY APPTAINERENV_NGC_API_KEY SINGULARITYENV_NGC_API_KEY

# Check the requested port on this node (not a reservation)
if command -v ss >/dev/null && [[ -n "$(ss -H -ltn "sport = :$PORT")" ]]; then
    echo "Port $PORT is already in use on $(hostname). Set EVO2_PORT to another port." >&2
    exit 1
fi

# Launch server and retain a per-job runtime log
{
    echo "=========================================="
    echo "NVIDIA Evo2 $VARIANT NIM"
    echo "=========================================="
    echo "Compute node: $(hostname -f)"
    echo "Job ID: ${SLURM_JOB_ID:-interactive}"
    echo "Container: $EVO2_IMAGE"
    echo "Shared cache: $LOCAL_NIM_CACHE (read-only)"
    echo "Workspace: $LOCAL_NIM_WORKSPACE"
    echo "Runtime home: $LOCAL_NIM_HOME"
    echo "GPU devices: ${CUDA_VISIBLE_DEVICES:-not set}"
    echo "Requested API port: $PORT"
    echo "=========================================="
    nvidia-smi

    apptainer run \
        --nv \
        --cleanenv \
        --home "$LOCAL_NIM_HOME" \
        --bind "$LOCAL_NIM_CACHE:/opt/nim/.cache:ro" \
        --bind "$LOCAL_NIM_WORKSPACE:/opt/nim/workspace:rw" \
        --bind "$PATCH_DIR/hyena.py:$HYENA_PATH:ro" \
        --bind /dev/shm:/dev/shm \
        --pwd /opt/nim \
        "$EVO2_IMAGE"
} 2>&1 | tee "$LOG_DIR/evo2_${VARIANT}_${RUN_ID}.log"
