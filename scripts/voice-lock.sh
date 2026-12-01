#!/usr/bin/env bash
# Offline, lock-only voice command using PocketSphinx keyword spotting.

set -uo pipefail

phrase=${VOICE_LOCK_PHRASE:-lock}
threshold=${VOICE_LOCK_THRESHOLD:-1e-5}
confirmation_window=${VOICE_LOCK_CONFIRM_WINDOW:-5}
last_detection=0

if [[ ! $confirmation_window =~ ^[1-9][0-9]*$ ]]; then
    printf 'voice-lock: confirmation window must be a positive integer\n' >&2
    exit 2
fi

for command in canberra-gtk-play hyprctl jq pgrep pocketsphinx pw-record; do
    if ! command -v "$command" >/dev/null 2>&1; then
        printf 'voice-lock: required command not found: %s\n' "$command" >&2
        exit 127
    fi
done

printf 'voice-lock: listening for %q twice within %ss (threshold %s)\n' \
    "$phrase" "$confirmation_window" "$threshold" >&2

while IFS= read -r result; do
    recognized=$(jq -r --arg phrase "$phrase" '
        " " + (.t // "") + " "
        | if contains(" " + $phrase + " ") then $phrase else empty end
    ' <<<"$result" 2>/dev/null) || continue

    result_text=$(jq -r '.t // empty' <<<"$result" 2>/dev/null) || result_text=""
    [ -z "$result_text" ] || printf 'voice-lock: recognized %q\n' "$result_text" >&2

    [ "$recognized" = "$phrase" ] || continue

    if pgrep -x hyprlock >/dev/null 2>&1; then
        last_detection=0
        continue
    fi

    now=$EPOCHSECONDS
    if ((last_detection == 0 || now - last_detection > confirmation_window)); then
        last_detection=$now
        printf 'voice-lock: confirmation required within %ss\n' \
            "$confirmation_window" >&2
        canberra-gtk-play --id=dialog-information \
            --description='Say lock again to confirm' >/dev/null 2>&1 || true
        continue
    fi
    last_detection=0

    canberra-gtk-play --id=complete --description='Voice lock detected' \
        >/dev/null 2>&1 || true
    if hyprctl eval 'hl.exec_cmd("hyprlock")' >/dev/null; then
        printf 'voice-lock: requested hyprlock\n' >&2
    else
        printf 'voice-lock: failed to request hyprlock\n' >&2
    fi
done < <(
    pw-record --rate 16000 --channels 1 --channel-map MONO \
        --format s16 --raw - 2>/dev/null \
        | pocketsphinx \
            -keyphrase "$phrase" \
            -kws_threshold "$threshold" \
            -loglevel WARN \
            live -
)

printf 'voice-lock: audio or recognizer stream ended\n' >&2
exit 1
