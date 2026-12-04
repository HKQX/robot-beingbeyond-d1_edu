#!/usr/bin/env bash
# Shutdown may trigger arm homing and hand opening; see README.
set -euo pipefail
# Shared environment prep (inlined; former config/runtime.sh): deploy root,
# EDU deployment venv, rbnx, repo-local URDF, PATH.
DEPLOY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PYTHON="${D1_EDU_PYTHON:-$HOME/d1_edu_deploy/venv-py310/bin/python}"
RBNX="${RBNX_BIN:-$HOME/.cargo/bin/rbnx}"
[[ -x "$PYTHON" && -x "$RBNX" ]] || { echo "Set D1_EDU_PYTHON and RBNX_BIN to installed executables" >&2; exit 1; }
export D1_ARM_PYTHON="$PYTHON" D1_HAND_PYTHON="$PYTHON" D1_CAMERA_PYTHON="$PYTHON"
export RBNX_CODEGEN_PYTHON="$PYTHON" RBNX_BIN="$RBNX"
export D1_EDU_URDF="${D1_EDU_URDF_OVERRIDE:-$DEPLOY_ROOT/urdf/robot_right_hand.urdf}"  # repo copy; hash matches the SDK default URDF
export PATH="$(dirname "$PYTHON"):$(dirname "$RBNX"):$PATH"
cd "$DEPLOY_ROOT"
export D1_ARM_DEVICE="${D1_ARM_DEVICE:-/dev/d1-arm-build-placeholder}"
export D1_HAND_CAN="${D1_HAND_CAN:-build_placeholder}"
export D1_CAMERA_DEVICE="${D1_CAMERA_DEVICE:-/dev/d1-camera-build-placeholder}"
exec "$RBNX" shutdown -f "$DEPLOY_ROOT/robonix_manifest.yaml"
