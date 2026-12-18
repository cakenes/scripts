#!/usr/bin/env bash
# Benchmark llama.cpp vs gufo on Qwen4-35B-A3B.
# Phases: live llama-server (PLE+MTP) -> unload -> llama-bench AR -> gufo bench AR -> gufo bench MTP.
set -uo pipefail

LLAMA_BENCH="$HOME/.unsloth/llama.cpp/build/bin/llama-bench"
GUFO="$(command -v gufo || echo /usr/bin/gufo)"
Q4="$HOME/models/Qwen4-35B-A3B-GGUF/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
API="http://127.0.0.1:8888"
MODEL="unsloth/Qwen4-35B-A3B-GGUF"
KEYFILE="$HOME/.config/llama-server/api-key"
LOGDIR="${XDG_STATE_HOME:-$HOME/.local/state}/bench-engines"
LOG="$LOGDIR/run-$(date +%Y%m%d-%H%M%S).log"

for f in "$LLAMA_BENCH" "$Q4" "$KEYFILE"; do
  [[ -e "$f" ]] || { echo "missing: $f" >&2; exit 1; }
done
mkdir -p "$LOGDIR"

log() { printf '%s\n' "$@" | tee -a "$LOG"; }
api() { curl -s -m 15 -H "Authorization: Bearer $(cat "$KEYFILE")" "$@"; }

log "=== bench-engines $(date) ==="
log "log: $LOG"

if api "$API/v1/models" | grep -q "$MODEL"; then
  log ""
  log "--- [1/4] llama-server live: $MODEL (PLE + MTP, wall time incl. prefill) ---"
  python3 - "$API" "$MODEL" "$KEYFILE" <<'PY' 2>&1 | tee -a "$LOG"
import json, os, sys, time, urllib.request
api, model, keyfile = sys.argv[1], sys.argv[2], sys.argv[3]
key = open(keyfile).read().strip()

def ask(max_tokens):
    body = {"model": model,
            "messages": [{"role": "user", "content": "Write a 300-word essay about bridges."}],
            "max_tokens": max_tokens}
    req = urllib.request.Request(f"{api}/v1/chat/completions", data=json.dumps(body).encode(),
                                 headers={"Authorization": f"Bearer {key}",
                                          "Content-Type": "application/json"})
    return json.load(urllib.request.urlopen(req, timeout=900))

ask(1)  # warm-up: loads the model if it was idle-unloaded
t = time.time()
d = ask(300)
dt = time.time() - t
n = d["usage"]["completion_tokens"]
print(f"llama live: {n} tok in {dt:.1f}s -> {n / dt:.1f} tok/s")
PY
else
  log ""
  log "--- [1/4] llama-server not reachable; skipping live measurement ---"
fi

log ""
log "--- [2/4] unloading llama-server model ---"
if api -X POST "$API/models/unload" -H "Content-Type: application/json" -d "{\"model\": \"$MODEL\"}" | grep -q .; then
  log "unloaded (auto-reloads on your next chat request)"
else
  log "unload failed or server down; continuing"
fi
sleep 3

log ""
log "--- [3/4] llama-bench: UD-Q4_K_XL, AR, pp2048/tg128, 2 reps (check backend in output) ---"
"$LLAMA_BENCH" -m "$Q4" -ngl 99 -fa on -p 2048 -n 128 -r 2 2>&1 | tee -a "$LOG"

log ""
log "--- [4/4] gufo bench: same file ---"
log ">> AR (fair engine comparison):"
"$GUFO" bench -m "$Q4" --speculative none -r 2 2>&1 | tee -a "$LOG"
log ">> MTP (gufo's real serving config):"
"$GUFO" bench -m "$Q4" --speculative mtp -r 2 2>&1 | tee -a "$LOG"

log ""
log "done. full log: $LOG"
log "reminder: llama-server is unloaded — your next chat message reloads it (spec-draft-n-max 7)."