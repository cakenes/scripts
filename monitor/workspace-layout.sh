#!/bin/bash
# Dynamic screen + workspace layout for sway. Runs as a background listener.
#
# Screens are ordered left -> right: laptop, ASUS, Philips (others after).
# They are packed edge to edge, top aligned, from x=0.
#
# Workspaces: the first two screens (from the left) get one workspace each,
# the last screen gets the rest:
#   3 screens: 9 | 8 | 1-7
#   2 screens: 9 | 1-8
#   1 screen:  1-9
#
# noctalia's bar is shown only on the last (rightmost) screen.

if [ "$1" != child ]; then
  # stop an older instance, then detach into our own process group
  pgrep -f "workspace-layout.sh child" | grep -vx "$$" | xargs -r kill 2>/dev/null
  exec setsid "$0" child
fi
# clear the trap before killing the group, or "kill 0" re-triggers it forever
trap 'trap - EXIT TERM INT; kill 0' EXIT TERM INT

LOG=${XDG_RUNTIME_DIR:-/tmp}/workspace-layout.log
log() { echo "$(date +%T) $*" >> "$LOG"; }
: > "$LOG"

ACTIVE='def rank:
    if (.name | startswith("eDP")) then 0
    elif ((.model // "") | test("PA348CGV")) then 1
    elif ((.model // "") | test("PHL 345E2")) then 2
    else 3 end;
  [.[] | select(.active)] | sort_by([rank, .rect.x]) | .[]'

outputs_sorted() { swaymsg -t get_outputs -r | jq -r "$ACTIVE | \"\(.name) \(.rect.x) \(.rect.y) \(.rect.width)\""; }

# Pack the screens next to each other, only touching ones that are off.
place_outputs() {
  local x=0 name ox oy w
  while read -r name ox oy w; do
    if [ "$ox" != "$x" ] || [ "$oy" != 0 ]; then
      swaymsg "output $name pos $x 0" >/dev/null
    fi
    x=$((x + w))
  done < <(outputs_sorted)
}

# target output for workspace $1, given the sorted output names in OUTS[]
target_for() {
  local w=$1 n=${#OUTS[@]}
  if [ "$w" = 9 ] && [ "$n" -ge 2 ]; then echo "${OUTS[0]}"
  elif [ "$w" = 8 ] && [ "$n" -ge 3 ]; then echo "${OUTS[1]}"
  else echo "${OUTS[$((n - 1))]}"; fi
}

load_outputs() { mapfile -t OUTS < <(outputs_sorted | cut -d' ' -f1); }

# Move every existing workspace to the screen it belongs on.
place_workspaces() {
  load_outputs
  [ "${#OUTS[@]}" -eq 0 ] && return
  local focused w cur want
  focused=$(swaymsg -t get_workspaces -r | jq -r '.[] | select(.focused) | .name')
  while read -r w cur rep; do
    case "$w" in [1-9]) ;; *) continue ;; esac
    # empty workspaces are placeholders sway adds to bare screens; leave them
    [ "$rep" = "-" ] && continue
    want=$(target_for "$w")
    if [ "$cur" != "$want" ]; then
      log "move ws$w $cur -> $want: $(swaymsg "workspace number $w; move workspace to output $want" 2>&1 | tr -d '\n ')"
    fi
  done < <(swaymsg -t get_workspaces -r | jq -r '.[] | "\(.name) \(.output) \(.representation // "-")"')
  # every screen needs a workspace of its own, or sway invents a placeholder
  local have
  have=$(swaymsg -t get_workspaces -r | jq -r '.[].name')
  for w in 9 8; do
    want=$(target_for "$w")
    [ "$want" = "${OUTS[$((${#OUTS[@]} - 1))]}" ] && continue
    grep -qx "$w" <<<"$have" || log "create ws$w on $want: $(swaymsg "focus output $want; workspace number $w" 2>&1 | tr -d '\n ')"
  done
  # put focus back, unless that workspace was a placeholder that is gone now
  if [ -n "$focused" ] && swaymsg -t get_workspaces -r | jq -e --arg f "$focused" 'any(.[]; .name == $f)' >/dev/null; then
    swaymsg "workspace \"$focused\"" >/dev/null
  fi
}

# A freshly created workspace $1 lands on the focused screen; send it home.
place_new_workspace() {
  local w=$1 cur want
  case "$w" in [1-9]) ;; *) return ;; esac
  load_outputs
  [ "${#OUTS[@]}" -eq 0 ] && return
  want=$(target_for "$w")
  cur=$(swaymsg -t get_workspaces -r | jq -r --arg w "$w" '.[] | select(.name == $w) | .output')
  local count
  count=$(swaymsg -t get_workspaces -r | jq --arg o "$cur" '[.[] | select(.output == $o)] | length')
  if [ -n "$cur" ] && [ "$cur" != "$want" ] && [ "${count:-0}" -gt 1 ]; then
    log "new ws$w $cur -> $want: $(swaymsg "workspace number $w; move workspace to output $want" 2>&1 | tr -d '\n ')"
  fi
}

# noctalia's bar only on the rightmost screen. noctalia creates a screen's bar
# a moment after the screen appears, so retry briefly until every bar exists.
place_bar() {
  load_outputs
  local n=${#OUTS[@]} i try ok
  [ "$n" -eq 0 ] && return
  for try in 1 2 3 4 5; do
    ok=1
    for i in "${!OUTS[@]}"; do
      if [ "$i" -eq $((n - 1)) ]; then
        noctalia msg bar-show main "${OUTS[$i]}" >/dev/null 2>&1 || ok=0
      else
        noctalia msg bar-hide main "${OUTS[$i]}" >/dev/null 2>&1 || ok=0
      fi
    done
    [ "$ok" = 1 ] && { log "bar on ${OUTS[$((n - 1))]}"; return; }
    sleep 1
  done
  log "bar placement incomplete (noctalia not ready?)"
}

apply_all() { /usr/local/bin/philips-hbr2 >/dev/null 2>&1; place_outputs; place_workspaces; place_bar; }

apply_all

swaymsg -t subscribe -m '["output","workspace"]' -r \
  | jq --unbuffered -r 'if has("current") then (if .change == "init" then "ws \(.current.name)" else empty end) else "output" end' \
  | { last=0; n=0; while read -r kind arg; do
      case "$kind" in
        output)
          # debounce bursts of output events
          while read -r -t 0.7 _; do :; done
          apply_all ;;
        ws)
          now=$(date +%s)
          if [ "$now" = "$last" ]; then n=$((n + 1)); else last=$now; n=1; fi
          [ "$n" -le 5 ] && place_new_workspace "$arg" ;;
      esac
    done; }
