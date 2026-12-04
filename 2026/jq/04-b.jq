#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

def group_of($n): . as $in | [ range(0;length;$n) | $in[.:(.+$n)] ];

[ inputs ] | add as $s | $s / "" |

first (
  range(1; length+1) as $i | group_of($i) | transpose |
  if $i % 100 == 0 then debug($i) end |
  map(unique | .[] |= if . == null or . == "?" then empty end ) |
  select(all(.[]; length <= 1)) | $i
  # Failsafe
) // ( "\($s)" | halt_error )
