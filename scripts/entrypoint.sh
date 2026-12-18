#!/usr/bin/env bash
set -euo pipefail

export LAB_ROOT="${LAB_ROOT:-/workspace/microduck_rl_tutorial}"
export MICRODUCK_ROOT="${MICRODUCK_ROOT:-/opt/microduck_rl_unilab}"
export UNILAB_EXTRA_REGISTRY_PACKAGES="${UNILAB_EXTRA_REGISTRY_PACKAGES:-microduck_rl_unilab.tasks}"
# Offscreen rendering for eval videos. LAB_RENDER=auto (default) uses the GPU
# through EGL when the GPU has a graphics engine (Radeon, Ryzen AI) and keeps
# CPU OSMesa otherwise (Instinct). LAB_RENDER=egl or osmesa forces one.
LAB_RENDER="${LAB_RENDER:-auto}"
if [[ "${LAB_RENDER}" == "auto" ]]; then
  LAB_RENDER="$(timeout 60 python3 "${LAB_ROOT}/scripts/detect_gl.py" \
    2>/tmp/microduck-detect-gl.log || true)"
  [[ "${LAB_RENDER}" == "egl" ]] || LAB_RENDER=osmesa
fi
export LAB_RENDER
export MUJOCO_GL="${LAB_RENDER}"
export PYOPENGL_PLATFORM="${LAB_RENDER}"

mkdir -p /workspace/runs
# XML assets are resolved relative to the task repo, not the notebook repo.
cd "${MICRODUCK_ROOT}"

if [[ "${1:-}" == "jupyter" || "${1:-}" == "lab" ]]; then
  shift || true
  "${LAB_ROOT}/scripts/start_web_desktop.sh"
  # Notebook 02 launches teleop on demand; autostart would hold a GPU context idle.
  if [[ "${TELEOP_AUTOSTART:-off}" != "off" ]]; then
    bash "${LAB_ROOT}/scripts/run_teleop.sh" "${TELEOP_AUTOSTART}" \
      > /tmp/microduck-teleop-autostart.log 2>&1 &
  fi
  exec jupyter lab \
    --ip=0.0.0.0 \
    --port="${JUPYTER_PORT:-8888}" \
    --no-browser \
    --allow-root \
    --notebook-dir="${LAB_ROOT}/notebooks" \
    "$@"
fi

if [[ "${1:-}" == "bash" ]]; then
  exec bash "$@"
fi

exec "$@"
