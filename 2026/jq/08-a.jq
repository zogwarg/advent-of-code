#!/bin/sh
# \
exec jq -n -rR -f "$0" "$@"

[ inputs / " " | last | tonumber? // . ] as [$seed, $start, $len] |

first(
  [ $seed, 0, 1 ] | recurse(
    . as [$s, $p, $l]
    | [ ( $s + ($s[$p:$p+$l]|explode|reverse|implode)), $p+1, $l+1]
  )
  | .[0][$start-1:$start-1+$len]
  | select(length == $len)
)