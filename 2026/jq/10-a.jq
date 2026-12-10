#!/bin/sh
# \
exec jq -n -sR -f "$0" "$@"

inputs / "\n\n" | map(
  trim /"\n" | map( . / "" ) | [
    to_entries[] | .key as $i | .value |
    to_entries[] | .key as $j | .value |
    { "\([$i,$j])": . }
  ] | add
) as $grids |

def dists($grid; $robot; $shltrs):
  { $grid , s: [$robot], d: {"\($robot)": 0} } | until (isempty(.s[]);
    .s[0] as $s | .s = .s[1:] | .d[$s] as $d | ($s|fromjson) as [$i,$j] |
    reduce (
      "\([$i-1,$j])", "\([$i+1,$j])", "\([$i,$j-1])", "\([$i,$j+1])"
    ) as $n (.;
      if (.d|has($n)|not) and (.grid[$n] // "#" | . != "#") then
        .d[$n] = $d + 1 |
        .s = .s + [$n]
      end
    )
  ) | .d | pick(.[$shltrs[]]|numbers)
; 

def short: 
  { 
    grid: ., 
    robots: with_entries(select(.value == "@"))|keys,
    shltrs: with_entries(select(.value == "S"))|keys,
  } |
  [ dists(.grid; .robots[]; .shltrs) ]
;

[ $grids[] | short ] |

if all(.[]; all(.[]; length == 1)) != true then
  "Some robot can reach more than one shelter: \(.)" | halt_error
end |

reduce ( .[] | [ .[][] ] | add ) as $s (1; . * $s)
