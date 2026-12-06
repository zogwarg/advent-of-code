#!/bin/sh
# \
exec jq -n -rR -f "$0" "$@"

# Build Graph #
reduce (
    inputs
  | split("[-,]";"g")
  | {a: .[0], b: .[1:][] }
) as {$a, $b} ({};
    .[$a] = .[$a] + [$b]
  | .[$b] = .[$b] + [$a]
) as $G

# Find corners #
| $G | with_entries(select(.value | length == 2))
| keys as [ $a,$b,$c,$d ] |

# BFS from corners
{ s: [$a, $b, $c, $d] } | .dists[$a,$b,$c,$d] = 0 |

until (isempty(.s[]); .s[0] as $s | .s = .s[1:] |
  reduce (
    $G[$s][] as $n | select( (.dists[$n] // -1 ) == -1 ) | $n
  ) as $n (.;
    .dists[$n] = .dists[$s] + 1 | .s = .s + [$n]
  )
)

# Furthest point is at the center #
| .dists | to_entries | max_by(.value).key
