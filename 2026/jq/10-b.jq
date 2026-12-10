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

def short: { 
  grid: ., 
  robots: with_entries(select(.value == "@"))|keys|map(fromjson)|sort,
  shltrs: with_entries(select(.value == "S"))|keys|map(fromjson)|sort,
};

def a_star($start; $goal; $data): 1e12 as $inf |
  def dist($a; $b): 1;
  def h($node):
    [[$node[][]],[$goal[][]]]
    | transpose | map(last-first) | add
  ;
  def neighbours($node):
    ([0,1] , [0,-1], [-1,0], [1, 0]) as [ $di, $dj ] |
    [
      $node[] as [$bi, $bj] |
      
      [$bi,$bj] as $bot |
      [$bi+$di, $bj+$dj ] as $new |
      if ( $data.grid["\($new)"] // "#" ) == "#" then
        $bot
      else
        $new
      end
    ] |
    # new # dist #
    [ .   ,  1   ]
  ;

  { 
    open_set: { "\($start)": true }, 
    came_from: {}, 
    g_score: { "\($start)": 0 },
    f_score: { "\($start)": h($start) }
  } |

  until (.open_set|length == 0; debug([.open_set,.came_from|length]) |
    (
      [ (.open_set|keys[]) as $k | [$k , (.f_score[$k] // $inf )] ]
      | min_by(last)[0] | fromjson
    ) as $current | del(.open_set["\($current)"]) |
    
    if $current == $goal then
      .open_set = {}
    else
      reduce neighbours($current) as [$n, $d] (.;
        ( .g_score["\($current)"] + $d ) as $tg |
        if $tg < ( .g_score["\($n)"] // $inf ) then
          .came_from["\($n)"] = "\($current)" |
          .g_score["\($n)"] = $tg |
          .f_score["\($n)"] = $tg + h($n) |
          .open_set["\($n)"] = true
        end
      )
    end
  ) |
  last(
    .came_from as $came_from
    | [ "\($goal)", 0 ] | recurse( 
      . as [$a, $d] | $came_from[$a] as $b | 
      if $b == null then empty else
        [ $b, ($d + dist($a; $b)) ]
      end
    )
    | .[1]
  )
;

$grids[0] | short | a_star(.robots;.shltrs; {grid})

