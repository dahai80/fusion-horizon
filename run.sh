#!/usr/bin/env bash
# fusion-horizon one-command rerun.
#
#   ./run.sh                  endpoint check + adapter validation + static floor
#   ./run.sh full             + the distill/align flywheel (real LLM calls, ~30 min)
#
# Provider: any OpenAI-compatible endpoint via
#   HORIZON_LLM_BASE (default http://localhost:11434/v1)
#   HORIZON_LLM_API_KEY (default: fusion-mlx settings key)
set -euo pipefail
cd "$(dirname "$0")/horizon"
HORIZON_DIR="$(dirname "$PWD")"
STAGE="${1:-quick}"

echo "== fusion-horizon rerun =="
echo "endpoint: ${HORIZON_LLM_BASE:-http://localhost:11434/v1 (default)}"

if [[ -z "${HORIZON_LLM_BASE:-}" ]]; then
    if curl -sf --max-time 5 http://localhost:11434/health > /dev/null; then
        echo "fusion-mlx: healthy"
    else
        echo "ERROR: no HORIZON_LLM_BASE set and fusion-mlx :11434 is not healthy." >&2
        echo "Start it (~/fusion/fusion-mlx/start.sh start) or export HORIZON_LLM_BASE." >&2
        exit 1
    fi
fi

echo "== stage 1/3: adapter validation (3 real calls) =="
python validate_adapter.py

echo "== stage 2/3: static floor (deterministic, no LLM) =="
python harness.py

if [[ "$STAGE" != "full" ]]; then
    echo "== done (quick) =="
    echo "flywheel (distill + align + replay): ./run.sh full"
    exit 0
fi

echo "== stage 3/3: distill + align flywheel (real LLM calls, ~30 min) =="
MODEL="${HORIZON_MODEL:-mlx-community/Qwen3-32B-4bit}" python distill_v7.py

echo "== done: results/ + logs in $HORIZON_DIR =="
