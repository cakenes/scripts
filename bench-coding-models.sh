#!/usr/bin/env bash
# Coding-task benchmark: serves Luce Fast, unsloth Qwen4, Swift Qwen4 and Muse Glimmer one at a time
# on 127.0.0.1:8890 and runs an identical prompt suite through each (greedy, capped).
# Stops gufo.service for exclusive RAM; restores it on exit (including Ctrl-C).
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GUFO="$(command -v gufo || echo /usr/bin/gufo)"
HARNESS="$SCRIPT_DIR/bench-coding-harness.py"
TASKS="$SCRIPT_DIR/bench-coding-tasks.json"
LUCE="$HOME/models/LuceQwen4-35B-Fast-GGUF/UD-Q4_K_XL/LuceQwen4-35B-Fast-UD-Q4_K_XL-00001-of-00002.gguf"
QWEN4="$HOME/models/Qwen4-35B-A3B-GGUF/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
SWIFT_DIR="$HOME/models/Swift-Qwen4-35B-A3B-GGUF/Q4_K_XL"
SWIFT="$SWIFT_DIR/Swift-Qwen4-35B-A3B-Q4_K_XL-00001-of-00002.gguf"
MUSE_DIR="$HOME/.local/share/gufo/models/muse-glimmer-30b-ud-q4-k-xl"
MUSE="$MUSE_DIR/Muse-Glimmer-30B-UD-Q4_K_XL.gguf"
PORT=8890
MAX_TOKENS="${2:-2048}"
LOGDIR="${XDG_STATE_HOME:-$HOME/.local/state}/bench-coding-models"
RUNDIR="$LOGDIR/run-$(date +%Y%m%d-%H%M%S)"
LOG="$RUNDIR/run.log"

for f in "$GUFO" "$HARNESS" "$TASKS" "$LUCE" "$QWEN4" "$MUSE"; do
  [[ -e "$f" ]] || { echo "missing: $f" >&2; exit 1; }
done
# Swift is optional — checked when selected so other runs still work before its download.
mkdir -p "$RUNDIR"

log() { printf '%s\n' "$@" | tee -a "$LOG"; }

SERVE_PID=""
cleanup() {
  [[ -n "$SERVE_PID" ]] && kill "$SERVE_PID" 2>/dev/null
  systemctl --user start gufo.service 2>/dev/null
}
trap cleanup EXIT

run_model() { # name, serve-args...
  local name="$1"; shift
  local api="" prev="" a
  for a in "$@"; do
    [[ "$prev" == "--served-model-name" ]] && api="$a"
    prev="$a"
  done
  log ""
  log "--- [$name] serving on 127.0.0.1:$PORT (api model: $api) ---"
  "$GUFO" serve llm "$@" -i 127.0.0.1 -p "$PORT" --log-level warn \
    >"$RUNDIR/serve-$name.log" 2>&1 &
  SERVE_PID=$!

  local ready=0
  for _ in $(seq 1 240); do
    kill -0 "$SERVE_PID" 2>/dev/null || break
    curl -sf "http://127.0.0.1:$PORT/health" >/dev/null 2>&1 && { ready=1; break; }
    sleep 1
  done
  if [[ "$ready" != 1 ]]; then
    log "!! [$name] server not healthy within 240s — see $RUNDIR/serve-$name.log"
    kill "$SERVE_PID" 2>/dev/null; wait "$SERVE_PID" 2>/dev/null; SERVE_PID=""
    return 1
  fi
  log "--- [$name] ready; running suite (max_tokens=$MAX_TOKENS, temp 0) ---"
  python3 "$HARNESS" --url "http://127.0.0.1:$PORT/v1/chat/completions" \
    --model "$api" --tasks "$TASKS" --outdir "$RUNDIR/$name" \
    --max-tokens "$MAX_TOKENS" 2>&1 | tee -a "$LOG"

  kill "$SERVE_PID" 2>/dev/null; wait "$SERVE_PID" 2>/dev/null; SERVE_PID=""
}

log "=== bench-coding-models $(date) ==="
log "log: $LOG"
log "outputs + serve logs: $RUNDIR/"

if ss -ltn 2>/dev/null | grep -q ":$PORT "; then
  log "!! port $PORT already in use — refusing to start" >&2
  exit 1
fi

log ""
log "--- stopping gufo.service to free RAM ---"
systemctl --user stop gufo.service
sleep 3

run_one() {
  case "$1" in
    qwen4) run_model qwen4 --served-model-name qwen4-q4 -m "$QWEN4" --speculative mtp -c 16384 ;;
    swift)
      if [[ ! -e "$SWIFT" ]]; then log "!! swift weights missing ($SWIFT) — skipping"; return 0; fi
      run_model swift --served-model-name swift-q4 -m "$SWIFT" --speculative mtp -c 16384 \
        || { log "!! swift failed (see serve-swift.log; try without --speculative mtp)"; return 0; } ;;
    luce)  run_model luce  --served-model-name luce-q4  -m "$LUCE"  --speculative mtp -c 16384 ;;
    muse)  run_model muse  --served-model-name muse-q4  -m "$MUSE" \
             --muse-tokenizer "$MUSE_DIR/tokenizer" --muse-dflash "$MUSE_DIR/dflash-kquant.gguf" ;;
    *)     echo "unknown model: $1 (want qwen4|swift|luce|muse)" >&2; exit 1 ;;
  esac
}

if [[ "${1:-all}" == "all" ]]; then
  run_one qwen4; run_one swift; run_one luce; run_one muse
else
  IFS=',' read -ra SELECTED <<< "$1"
  for m in "${SELECTED[@]}"; do run_one "$m"; done
fi

log ""
log "--- metrics collected ---"
grep '^METRIC' "$LOG" | cut -f2- | column -t -s$'\t' || true
grep '^METRIC_ERR' "$LOG" || true
log ""
log "done. outputs in $RUNDIR/<model>/ — full log: $LOG"
log "gufo.service restored (Qwen4 reloads on demand)."