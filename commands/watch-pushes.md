---
description: Watch the current git repo for new pushes; alerts on branch / hash / description. No-arg toggles on/off.
argument-hint: "[interval e.g. 10m | 3m | 300s]  |  stop   (no arg toggles off if running)"
allowed-tools: Bash, Write, ScheduleWakeup
---

You are arming, toggling, or stopping the remote push-watcher loop for the CURRENT git repository.

## 1. Resolve repo and script

- REPO = output of `git rev-parse --show-toplevel`. If this fails, the cwd is not a git repo — tell the user and STOP. Do nothing else.
- Ensure the watcher exists at `~/.claude/scripts/watch-pushes.sh`. If missing, `mkdir -p ~/.claude/scripts`, write it verbatim from the "Watcher script" section below, and `chmod +x` it.
- Refer to it as S = `~/.claude/scripts/watch-pushes.sh`.

## 2. Parse the argument

The user's argument is `$ARGUMENTS` (may be empty). Trim it.
- If it equals `stop` (any case) → this is STOP MODE.
- Otherwise parse it as a duration → DELAY in seconds: `<n>m` = minutes, `<n>s` = seconds, bare `<n>` = minutes. Clamp DELAY to [60, 3600]. If empty, set DELAY = 600 and mark NO_INTERVAL = true.

## 3. Decide the action

1. **STOP MODE** → run `bash S stop "REPO"`. Confirm "Push-watcher stopped for <repo name>." Do NOT call ScheduleWakeup. Stop here.
2. Otherwise run `bash S status "REPO"` and read the first word:
   - If NO_INTERVAL is true AND status is `live` → **TOGGLE OFF**: run `bash S stop "REPO"`, confirm "Push-watcher was running — toggled off." Do NOT call ScheduleWakeup. Stop here.
   - Otherwise → **START** (below). (A `stale` or `inactive` status, or any explicit interval, means start/restart.)

## 4. Start

- Run `bash S start "REPO" DELAY` and capture output. Extract EPOCH from the line beginning `EPOCH=`.
- Confirm to the user in 1–2 lines: repo name, cadence (DELAY/60 minutes), that it alerts here on any new push as `branch | hash | author | subject` and stays silent when nothing changed. List the three ways to stop it: re-type `/watch-pushes` (toggles off), `/watch-pushes stop`, or `touch "<git-dir>/loop_push_watch.STOP"`.
- As the FINAL action of the turn, call ScheduleWakeup with `delaySeconds` = DELAY and `prompt` = the tick prompt below, substituting REPO, EPOCH, and DELAY literally.

If ScheduleWakeup is unavailable in this session, tell the user the loop could not be armed and that they can run `/loop <interval> /watch-pushes` instead.

## Tick prompt (substitute REPO, EPOCH, DELAY)

```
/watch-pushes tick: Run `bash ~/.claude/scripts/watch-pushes.sh tick "REPO" "EPOCH"`.
- If the output contains "=== LOOP STOPPED ===": tell the user "Push-watcher stopped." and do NOT call ScheduleWakeup.
- If the output contains "=== LOOP SUPERSEDED ===": stay completely silent and do NOT call ScheduleWakeup (a newer run owns the loop).
- If the output contains "=== CONTINUE ===": if it ALSO contains "=== PUSHES DETECTED ===", alert the user with the branch/hash/author/subject lines as a clear, scannable notification; otherwise emit no narration at all. Then, as the final action of the turn, call ScheduleWakeup again with this exact same prompt and delaySeconds=DELAY to keep the loop alive.
```

## Watcher script (write verbatim to ~/.claude/scripts/watch-pushes.sh only if missing)

```bash
#!/usr/bin/env bash
# ABOUTME: Generic remote push watcher with start/tick/stop/status control for the /watch-pushes loop.
# ABOUTME: Per-repo snapshot, STOP-file kill switch, and epoch-based supersede all live in .git/.
set -euo pipefail

CMD="${1:?usage: watch-pushes.sh <start|tick|stop|status> <repo-root> [arg]}"
REPO="${2:?repo-root required}"
cd "$REPO"
GITDIR="$(git rev-parse --git-dir)"
CONTROL="$GITDIR/loop_push_watch.control"   # key=value lines: epoch, delay, heartbeat
STOPFILE="$GITDIR/loop_push_watch.STOP"
STATE="$GITDIR/loop_push_watch_state"

now() { date +%s; }

read_kv() { # read_kv <key> <file> -> value (always exits 0)
  [[ -f "$2" ]] || return 0
  grep -m1 "^$1=" "$2" | cut -d= -f2- || true
}

snapshot() {
  git for-each-ref --format='%(refname:short) %(objectname)' refs/remotes/origin
}

detect() {
  local cur report="" old ref sha
  cur="$(snapshot)"
  if [[ -f "$STATE" ]]; then
    while read -r ref sha; do
      [[ -z "${ref:-}" ]] && continue
      old="$(grep -m1 "^${ref} " "$STATE" | awk '{print $2}' || true)"
      if [[ -z "$old" ]]; then
        report+="[NEW BRANCH] ${ref}"$'\n'
        report+="$(git log -1 --format='  %h | %an | %s' "$sha")"$'\n'
      elif [[ "$old" != "$sha" ]]; then
        report+="[${ref}]"$'\n'
        report+="$(git log --format='  %h | %an | %s' "${old}..${sha}")"$'\n'
      fi
    done <<< "$cur"
    while read -r ref sha; do
      [[ -z "${ref:-}" ]] && continue
      grep -q "^${ref} " <<< "$cur" || report+="[DELETED] ${ref}"$'\n'
    done < "$STATE"
  fi
  printf '%s\n' "$cur" > "$STATE"
  if [[ -n "$report" ]]; then
    echo "=== PUSHES DETECTED ==="
    printf '%s' "$report"
  else
    echo "No new pushes since last check."
  fi
}

case "$CMD" in
  start)
    DELAY="${3:?delay seconds required}"
    rm -f "$STOPFILE"
    git fetch --all --prune --quiet
    snapshot > "$STATE"            # baseline so the first tick stays quiet
    EPOCH="$(now)-${RANDOM}"
    { echo "epoch=$EPOCH"; echo "delay=$DELAY"; echo "heartbeat=$(now)"; } > "$CONTROL"
    echo "EPOCH=$EPOCH"
    echo "Baseline saved ($(wc -l < "$STATE" | tr -d ' ') branches). Watching $REPO every $((DELAY/60))m."
    ;;
  tick)
    MYEPOCH="${3:?epoch required}"
    if [[ -f "$STOPFILE" ]]; then
      rm -f "$STOPFILE" "$CONTROL"
      echo "=== LOOP STOPPED ==="
      echo "reason: stop file"
      exit 0
    fi
    CUREPOCH="$(read_kv epoch "$CONTROL")"
    if [[ -z "$CUREPOCH" || "$CUREPOCH" != "$MYEPOCH" ]]; then
      echo "=== LOOP SUPERSEDED ==="
      echo "reason: epoch mismatch (mine=$MYEPOCH current=${CUREPOCH:-none})"
      exit 0
    fi
    git fetch --all --prune --quiet
    detect
    DELAY="$(read_kv delay "$CONTROL")"
    { echo "epoch=$CUREPOCH"; echo "delay=$DELAY"; echo "heartbeat=$(now)"; } > "$CONTROL"
    echo "=== CONTINUE ==="
    ;;
  stop)
    rm -f "$CONTROL" "$STOPFILE"
    echo "=== LOOP STOPPED ==="
    ;;
  status)
    if [[ ! -f "$CONTROL" ]]; then
      echo "inactive"
      exit 0
    fi
    HB="$(read_kv heartbeat "$CONTROL")"
    DELAY="$(read_kv delay "$CONTROL")"
    AGE=$(( $(now) - ${HB:-0} ))
    THRESH=$(( ${DELAY:-600} * 2 + 120 ))
    if (( AGE < THRESH )); then
      echo "live epoch=$(read_kv epoch "$CONTROL") delay=${DELAY}s age=${AGE}s"
    else
      echo "stale epoch=$(read_kv epoch "$CONTROL") delay=${DELAY}s age=${AGE}s"
    fi
    ;;
  *)
    echo "usage: watch-pushes.sh <start|tick|stop|status> <repo-root> [arg]" >&2
    exit 2
    ;;
esac
```
