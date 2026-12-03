#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

[ inputs ] | [ ., ( . ,.[0] | length ) ] as [ $grid, $H, $W ] |

[
    range($W) as $x
  | range($H) as $y
  | select($grid[$y][$x:$x+1] == "#" )
  | range(1; $W - $x) as $dx
  | range(0; $H - $y) as $dy
  | ($x + $dx) as $ax
  | ($y + $dy) as $ay
  | select($grid[$ay][$ax:$ax+1] == "#")
  | ($ax - $dy) as $bx
  | select($bx >= 0 and $bx < $W)
  | ($ay + $dx) as $by
  | select($by >= 0 and $by < $H)
  | select($grid[$by][$bx:$bx+1] == "#")
  | ($bx - $dx) as $cx
  | select($cx >= 0 and $cx < $W)
  | ($by - $dy) as $cy
  | select($cy >= 0 and $cy < $H)
  | select($grid[$cy][$cx:$cx+1] == "#")
  | 1
] | length
