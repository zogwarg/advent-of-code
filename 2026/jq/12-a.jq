#!/bin/sh
# \
exec jq -n -sR -f "$0" "$@"

#  Assert Never   #  Can be disabled with --arg skip_assert 1   #
def never($if; $b): if $if and ($ARGS.named.skip_assert|not) then
  "Panic: \($b)!" | halt_error
end;

# Parse input #
[ inputs / "\n\n\n" | .[] / "\n\n" |
   (.[0] / "\""     | .[1]) as $r  |
  [
    .[1:][] / "\n" |  map(./"") | [
      to_entries[] | .key as $i | .value |
      to_entries[] | .key as $j | .value | { "\([$i,$j])": . }
    ] | add
  ]   | { ($r): { rec: .[0], mun: .[1] } }
] | add as $schema |


#  Get tile dimensions and expected tile-coordinate of doors  #
[ first(.[][].mun | [ keys[] | fromjson[] ] | max ) ] as [$N] |
   ($N/2) as $M   | [[0,$M],[$M,0],[$N,$M],[$M,$N]] as $doors |

never(                                          # ┌∙┐ Expecting doors
  any($schema[].mun["\($doors[])"]; . != ".");  # ∙ ∙     at '∙'
  "Wall found at mid-point"                     # └∙┘
) |

never(any(                 # All other points on the edges should   #
  $schema[].mun|           #               be walls                 #
  del(.["\($doors[])"]) |  #                                        #
  del(.["\(range(1;$N) as $i | range(1;$N) as $j | [$i,$j])"]) | .[];
  . != "#"
); "Opening found at non mid-point") |

# Within mundane tile get ditances from door to door, using BFS.   #
def door2door($room; $start; $ends):
  {$room, s: [$start], d: { "\($start)": 0}} | until (isempty(.s[]);
    .s[0] as [$si,$sj] | .s = .s[1:] | .d["\([$si,$sj])"] as $d |
    reduce (
      [$si+1,$sj], [$si-1,$sj], [$si,$sj+1], [$si,$sj-1] | "\(.)"
    ) as $n (.;
      if ( .room[$n] // "#" ) != "#" and (.d[$n]|not) then
        .d[$n] = $d + 1 |
        .s = .s + [ $n | fromjson ]
      end
    )
  ) | pick(.d["\($ends[])"]) | { "\($start)": .d } | del(..|nulls)
;

# Replace mundane informationm with door2door cost #
$schema | with_entries(.value |= (
  .mun = ([
    $doors[] as $s | door2door(.mun; $s; $doors )
  ]|add)
)) as $schema | { $schema } |

# Make sure recursively tiles can only be entered by midpoints #
never( # This is stated too strongly for the example, but the  #
  def wm: range($N+1) | select(. != $M); # code still works    #
  def wall($door; wd): any(
    $schema[ [$schema[].rec[wd]]|unique[] ].mun[$door] | length;
    . != 1
  );

  wall("\([ 0,$M])"; "\(wm| [ 0, .])") or
  wall("\([$N,$M])"; "\(wm| [$N, .])") or
  wall("\([$M, 0])"; "\(wm| [ ., 0])") or
  wall("\([$M,$N])"; "\(wm| [ .,$N])");

  "Rescursive room allows for entry at non-midpoint"
) |

# Also using BFS for recursive req, rooms only works if transition #
#              cost of each tile is roughly the same               #
# otherwise would need to implement dijikstra, too lazy right now  #
def rdoor2door($schema; $room; $start; $ends):
  {$room, s: [$start], d: {"\($start)": 0 }} | until (isempty(.s[]);
    .s[0] as [[$si,$sj], $f ] | .s = .s[1:]  |

    .d["\([[$si,$sj],$f])"]  as    $d      | # Current distance      #
     .room["\([$si,$sj])"]   as    $r      | # Current room name     #
        $schema[$r].mun      as    $s      | # Current costs to next #
         ($f|fromjson)       as [$fi,$fj]  | # postion within room   #

    reduce (
      ( #        Within same room, go to another door         #
        $s[$f] | to_entries[] | (.key|fromjson) as [$ki, $kj] |
        [[$si,$sj], "\([$ki,$kj])", .value]
      ),
      (
        ($f|fromjson) as [$ki,$kj]        | # From current position #
        [$ki-$M,$kj-$M|./$M] as [$di,$dj] | #   try to step into    #
        [1-$di,1-$dj|.*$M] as $n          | #     adjacent tile     #
        [[$si+$di,$sj+$dj], "\($n)", 1 ]
      )
    ) as $n (.;
      if
        ( .room["\($n[0])"] // "#" ) != "#" and (.d["\($n[:2])"]|not)
      then
        .d["\($n[:2])"] = $d + $n[2] |
        .s = .s + [ $n[:2] ]
      end
    )
  ) | .d |
  with_entries(select(.key | fromjson | "\(first)" == last)
    | .key |= (fromjson|"\(first)")
  )
;

# Compute costs layer by layer #
reduce range(8+1) as $_ (.; debug({$_})| .schema as $schema |
  never( # Switch to dijikstra otherwise  #
    [ .schema[].mun[][] | select(.!= 0) ] | ( max/min|debug ) > 1.99;
    "Costs unsafe with BFS"
  ) |

  reduce ( $schema|keys[] ) as $rk ({$schema};
    .schema[$rk].mun = ([
      $doors[] as $s | {
        "\($s)": rdoor2door(
          $schema; $schema[$rk].rec;
          [$s, "\($s)"];
          $doors
        )
      }
    ]|add)
  )
)

| .schema["T"].mun["\([$M,0])"]["\([$M,$N])"]
