#!/usr/bin/env bash
# V-Scheduler 部署时的容器入口：角色来自 V_SCHEDULER_BACKEND_CONFIG_B64 的 role 字段。
#
# V-Scheduler 的 docker run 不允许传命令，所以镜像必须有默认 CMD。
# compose 部署用各自的 command，不经过本脚本，行为不变。
set -euo pipefail

config="${V_SCHEDULER_BACKEND_CONFIG_B64:-}"
if [[ -z "$config" ]]; then
  echo "[worker-entrypoint] V_SCHEDULER_BACKEND_CONFIG_B64 未设置。" >&2
  echo "[worker-entrypoint] 本镜像由 compose 部署时请传 command；由 V-Scheduler 部署时必须有该变量。" >&2
  exit 1
fi

role="$(python3 - "$config" <<'PY'
import base64
import json
import sys

try:
    config = json.loads(base64.b64decode(sys.argv[1], validate=True))
except Exception:
    sys.exit("[worker-entrypoint] V_SCHEDULER_BACKEND_CONFIG_B64 不是合法的 base64 JSON")

role = config.get("role") if isinstance(config, dict) else None
if role not in ("scene-detect", "structure"):
    sys.exit(f"[worker-entrypoint] role 必须是 scene-detect 或 structure，实际是 {role!r}")
print(role)
PY
)"

export APP_ENV="${APP_ENV:-prod}"
workers="${WORKERS:-2}"

case "$role" in
  scene-detect)
    export APP_PORT="${APP_PORT:-8910}"
    exec bash -c "set -e; scene-detect-worker --workers '$workers' & exec scene-detect"
    ;;
  structure)
    export APP_PORT="${APP_PORT:-8911}"
    exec bash -c "set -e; structure-worker --workers '$workers' & exec structure"
    ;;
esac
