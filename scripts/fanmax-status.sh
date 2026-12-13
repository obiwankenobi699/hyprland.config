#!/usr/bin/env bash
source "$(dirname "$0")/fan-state.sh" || exit 1
case "$(fan_state)" in
    auto) echo '{"text":"","tooltip":"","class":"auto"}' ;;
    max) echo '{"text":"󰈐","tooltip":"Both fans at MAX — click to restore auto","class":"max"}' ;;
    manual) echo '{"text":"󰈐 !","tooltip":"Manual or mixed control — click to restore auto","class":"manual"}' ;;
    *) echo '{"text":"󰈐 ?","tooltip":"Fan status unavailable","class":"unknown"}' ;;
esac
