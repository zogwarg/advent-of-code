#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

def group_of($n): . as $in | [ range(0;length;$n) | $in[.:(.+$n)] ];

[
  inputs as $s | $s / "" |

  first (
    range(1; length+1) as $i | group_of($i) | transpose |
    map(unique | .[] |= if . == null or . == "?" then empty end ) |
    select(all(.[]; length <= 1)) | $i
    # Failsafe
  ) // ( "\($s)" | halt_error )
] | add
