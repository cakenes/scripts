#!/usr/bin/env bash
# gufo bench (pp2048/tg128, 2 reps) across Luce Fast, unsloth Qwen4 UD-Q4_K_XL, Swift Qwen4 Q4_K_XL, and Muse Glimmer Q4.
# Stops gufo.service for exclusive RAM; restores it on exit (including Ctrl-C).
set -uo pipefail

GUFO="$(command -v gufo || echo /usr/bin/gufo)"
LUCE="$HOME/models/LuceQwen4-35B-Fast-GGUF/UD-Q4_K_XL/LuceQwen4-35B-Fast-UD-Q4_K_XL-00001-of-00002.gguf"
QWEN4="$HOME/models/Qwen4-35B-A3B-GGUF/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
SWIFT_DIR="$HOME/models/Swift-Qwen4-35B-A3B-GGUF/Q4_K_XL"
SWIFT="$SWIFT_DIR/Swift-Qwen4-35B-A3B-Q4_K_XL-00001-of-00002.gguf"
MUSE_DIR="$HOME/.local/share/gufo/models/muse-glimmer-30b-ud-q4-k-xl"
MUSE="$MUSE_DIR/Muse-Glimmer-30B-UD-Q4_K_XL.gguf"
MUSE_DFLASH="$MUSE_DIR/dflash-kquant.gguf"
LOGDIR="${XDG_STATE_HOME:-$HOME/.local/state}/bench-model-speeds"
LOG="$LOGDIR/run-$(date +%Y%m%d-%H%M%S).log"

for f in "$LUCE" "$QWEN4" "$MUSE"; do
  [[ -e "$f" ]] || { echo "missing: $f" >&2; exit 1; }
done
# Swift is optional — only required when selected, so `all` still works before its download.
SWIFT_MISSING() { [[ ! -e "$SWIFT" ]]; }
mkdir -p "$LOGDIR"

log() { printf '%s\n' "$@" | tee -a "$LOG"; }

restore_gufo() { systemctl --user start gufo.service 2>/dev/null; }
trap restore_gufo EXIT

log "=== bench-model-speeds $(date) ==="
log "log: $LOG"

log ""
log "--- stopping gufo.service to free RAM ---"
systemctl --user stop gufo.service
sleep 3

run_bench() { # name, then args
  local name="$1"; shift
  log ""
  log "--- $name: gufo bench $* ---"
  if "$GUFO" bench "$@" -r 2 2>&1 | tee -a "$LOG"; then
    return 0
  fi
  return 1
}

run_luce()  { run_bench "[luce]  LuceQwen4-35B-Fast UD-Q4_K_XL" -m "$LUCE" || log "!! luce bench failed"; }
run_qwen4() { run_bench "[qwen4] Qwen4-35B-A3B UD-Q4_K_XL (unsloth)" -m "$QWEN4" || log "!! qwen4 bench failed"; }
run_swift() {
  if SWIFT_MISSING; then log "!! swift weights missing ($SWIFT) — skipping"; return 0; fi
  run_bench "[swift] Swift-Qwen4-35B-A3B Q4_K_XL" -m "$SWIFT" --speculative mtp \
    || log "!! swift bench failed (try without --speculative mtp if MTP head is rejected)"
}
run_muse()  { run_bench "[muse]  Muse-Glimmer-30B UD-Q4_K_XL" -m "$MUSE" \
                --muse-tokenizer "$MUSE_DIR/tokenizer" --muse-dflash "$MUSE_DFLASH" \
              || log "!! muse bench failed"; }

case "${1:-all}" in
  luce)   run_luce ;;
  qwen4)  run_qwen4 ;;
  swift)  run_swift ;;
  muse)   run_muse ;;
  all)    run_luce; run_qwen4; run_swift; run_muse ;;
  *)      echo "usage: $0 [luce|qwen4|swift|muse|all]" >&2; exit 1 ;;
esac

log ""
log "done. full log: $LOG"
log "gufo.service restored (Qwen4 reloads on demand)."