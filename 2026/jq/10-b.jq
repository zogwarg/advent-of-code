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

#       Generic A* Implementation for jq       #
# ---------------------------------------------#
# Could be futher improved with better hash    #
# than simply using "\($node)", eg: "bitmat"   #
def a_star($start; $goal; $data): 1e12 as $inf |
  # Should implement:
  # -----------------
  # dist($a;$b)    the transition cost from $a to $b
  # neighbours($d) producing the stream of neighbours with distances
  # h($node)       the heuristic cost to reach goal

  def dist($a; $b): 1;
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

  # Preparing data for heuristic #
  def _dists($grid; $shelter):
    { $grid , s: [$shelter], d: {"\($shelter)": 0} } |
    until (isempty(.s[]);
      .s[0] as $s | .s = .s[1:] | .d[$s] as $d | ($s|fromjson) as [$i,$j] |
      reduce (
        "\([$i-1,$j])", "\([$i+1,$j])", "\([$i,$j-1])", "\([$i,$j+1])"
      ) as $n (.;
        if (.d|has($n)|not) and (.grid[$n] // "#" | . != "#") then
          .d[$n] = $d + 1 |
          .s = .s + [$n]
        end
      )
    ) | { "\($shelter)": .d }
  ;
  ([_dists($data.grid; "\($goal[])" )]|add) as $shelter_costs |

  def h($node):
    [
      ["\($node[])"],
      ["\($goal[])"]
    ] | transpose | map(
      $shelter_costs[.[1]]?[.[0]]? // (
        "Unreachable shelter!" | halt_error
      )
    ) | max
  ;

  {
    open_set: {},
    came_from: {},
    g_score: { "\($start)": 0 },
    f_score: { "\($start)": h($start) }
  } |

  # Much slower implementation for open_set
  #
  # def q_init($start; $f0): .open_set = { "\($start)": true } ;
  # def q_empty: .open_set|length == 0;
  # def q_pop($current): del(.open_set["\($current)"]);
  # def q_push($n; $fn): .open_set["\($n)"] = true;
  # def q_smallest:
  #   [ (.open_set|keys[]) as $k | [$k , (.f_score[$k] // $inf )] ]
  #   | min_by(last)[0] | fromjson
  # ;

  # "Priority Queue" implementation using bsearch #
  def q_init($start; $f0): .open_set = {
    q: [$start], v: [$f0], h: {"\($start)": true }
  };
  def q_empty: .open_set.q|length == 0;
  def q_pop($current): .open_set = (
    .open_set | { q: .q[1:], v: .v[1:], h: .h|del(.["\($current)"]) }
  );
  def q_push($n; $fn): (
    if .open_set.h|has("\($n)")|not then
      (   .open_set.v |   bsearch($fn)   ) as $idx |
      ( $idx | if . < 0 then - 1 - . end ) as $idx |
      .open_set = (
        .open_set | {
          q: .q[:$idx] + [  $n ] + .q[$idx:],
          v: .v[:$idx] + [ $fn ] + .v[$idx:],
          h: .h | .["\($n)"] = true
        }
      )
    end
  );
  def q_smallest: .open_set.q[0];
  def q_mincost:  .open_set.v[0];

  q_init($start; h($start)) |     .prev_t = now     |
  until (q_empty or (
    .came_from["\($goal)"] and .f_score["\($goal)"] <= q_mincost
  ); .i += 1 |

    # Progess/time debug information #
    if .i % 500 == 0 then .t = now |
      debug({
        open_set : .open_set.q |length,
        reached  : .came_from  |length,
        min_cost : q_mincost,
        i, dt: (.t - .prev_t)
      }) | .prev_t = .t
    end  |

    q_smallest as $current | q_pop($current) |

    reduce neighbours($current) as [$n, $d] (.;
      ( .g_score["\($current)"] + $d ) as $tg |
      if $tg < ( .g_score["\($n)"] // $inf ) then
        .came_from["\($n)"] = "\($current)" |
        .g_score["\($n)"]  = $tg | ($tg + h($n)) as $fn |
        .f_score["\($n)"]  = $fn |   q_push($n; $fn)
      end
    )

  ) |

  # Unroll distance from .came_from dictionary
  last(
    .came_from as $came_from
    | [ "\($goal)", 0 ] | recurse(
      . as [$a, $d] | $came_from[$a] as $b |
      if $b == null then empty else
        [ $b, ($d + dist($a; $b)) ]
      end
    )
    | .[1]
  ) | debug({done: .})
;

# Output #
reduce (
  $grids[] | short | a_star(.robots;.shltrs; {grid})
) as $n (1; . * $n)
