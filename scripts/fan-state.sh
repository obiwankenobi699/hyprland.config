#!/usr/bin/env bash
# HP Victus has two NBFC channels. Only report max when both targets are 100%.
fan_state() {
    local status
    status=$(nbfc status 2>/dev/null) || return 1
    awk -F ' *: *' '
        /^Fan Display Name/ { n++ }
        /^Auto Control Enabled/ { control[n]=$2 }
        /^Target Fan Speed/ { target[n]=$2 }
        END {
            if (n != 2) exit 1
            for (i=1; i<=2; i++) {
                if (control[i]=="true") automatic++
                else if (control[i]!="false") exit 1
                else if (target[i] ~ /^100([.]0+)?$/) maximum++
            }
            if (automatic==2) print "auto"
            else if (maximum==2) print "max"
            else print "manual"
        }' <<< "$status"
}
