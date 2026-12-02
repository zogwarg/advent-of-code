#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

[ inputs | tonumber ]
| group_by(.) | sort_by(length)
| .[-3:] as [[$a],[$b],[$c]]
| $a * $b * $c
