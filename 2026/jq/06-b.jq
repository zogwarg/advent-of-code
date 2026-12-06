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

# BFS distances from corner #
def dist_from($corner):
  { s: [$corner], dists: {($corner): 0} } |
  until (isempty(.s[]); .s[0] as $s | .s = .s[1:] |
    reduce (
      $G[$s][] as $n | select( (.dists[$n] // -1 ) == -1 ) | $n
    ) as $n (.;
      .dists[$n] = .dists[$s] + 1 | .s = .s + [$n]
    )
  ).dists
;

# Compute distances from A #
{ a: dist_from($a) } |


( # Make sure B is not diagonally across from A #
  .a | pick(.[$b,$c]) | to_entries | min_by(.value)
) as {key: $b, value: $ab } |

# Compute distances from B #
{ a, b: dist_from($b) } |

def find($target; $p123): $p123 as [[$x1,$y1], [$x2,$y2], [$x3,$y3]] |

  #   Solve coordinates for 1,2,3,target with A = (0,0), B = ($ab, 0)
  #   x + y = δa ;
  # - x + y = δb - δab ;
  #   x = ( δa - δb + δab ) / 2
  #   y = ( δb - δab + δa ) / 2

  [ ( "1", "2", "3", $target ) as $k |
    { key: $k, value: [
        (.a[$k] - .b[$k] + $ab | . / 2),
        (.b[$k] - $ab + .a[$k] | . / 2)
      ]
    }
  ] | from_entries

  | .d21 = ([ .["2","1"] ] | transpose | map(first - last))
  | .d31 = ([ .["3","1"] ] | transpose | map(first - last)) |

  [ # Find first compatible rotation
    first(
      (0, -1 , 1) as $ra | (0, -1 , 1) as $rb |
      (0, -1 , 1) as $rc | (0, -1 , 1) as $rd |
      select(
        ( [ $ra , $rd , $rc , $rb | abs ] | add ) == 2 and
        ( $ra * $rd - $rc * $rb | abs ) == 1 and
        .d21[0] * $ra + .d21[1] * $rc == $x2 - $x1 and
        .d21[0] * $rb + .d21[1] * $rd == $y2 - $y1 and
        .d31[0] * $ra + .d31[1] * $rc == $x3 - $x1 and
        .d31[0] * $rb + .d31[1] * $rd == $y3 - $y1
      ) |
      { $ra, $rb, $rc, $rd }
    ) // ("No compatible rotation found" | halt_error)
  ] as [{ $ra, $rb, $rc, $rd }] |

  # Rotate all entries #
  with_entries(.value = [
    ( .value[0] * $ra + .value[1] * $rc ),
    ( .value[0] * $rb + .value[1] * $rd )
  ])

  # Compute target translation vector #
  | ([ [$x1, $y1], .["1"] ] | transpose | map(first-last)) as $T |

  # Apply translation to all absolute positions #
  with_entries(
    if .key|test("d")|not then
      .value = [ ( .value[0] + $T[0] ), ( .value[1] + $T[1] ) ]
    end
  )

  # Assert that p1 p2 and p3 are in the correct final position #
  | if [ .["1","2","3"][] ] != [ $p123[][] ] then
      "Bad final coords" | halt_error
    end

  # Output coordinates of target #
  | .[$target] | join(",")
;

# find("7"; [[11,20], [10,22], [12,20]])
find("2026";[[47,30], [29,59], [56,35]])
