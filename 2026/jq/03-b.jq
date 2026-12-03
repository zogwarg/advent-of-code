#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

[ inputs ] | with_entries(
  { y: .key, x: .value | indices("#")[] } |
  { key: "\([.x,.y])", value: 1}
) as $grid |

[
  $grid | keys | map(fromjson)
  | combinations(2)
  | . as [[$ax,$ay],[$bx,$by]]
  | .[1][0] - .[0][0] as $dx
  | .[1][1] - .[0][1] as $dy
  | select($dx > 0 and $dy >= 0)
  | select(
      $grid["\([($bx-$dy),($by+$dx)])"] and
      $grid["\([($ax-$dy),($ay+$dx)])"]
    )
  | 1
] | length
