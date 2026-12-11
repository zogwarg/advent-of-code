#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

def never($if; $b): if $if then "Panic: \($b)!" | halt_error end;

reduce ( inputs/" " ) as [ $_, $_, $a, $op, $b, $_, $_, $cmp, $c ] (
  #   Working on ranges: '[l, r['  right excluded    #
  [{l: ("-inf"|tonumber), r: ("+inf"|tonumber), c: 1}]
  ;

  #    Some observations about input should hold     #
  never( $a == "acc" and $b == "acc"; "Double accs") |
  never( $a != "acc" and $b != "acc"; "acc missing") |
  never($op == "+"   and $a != "acc"; "<num> + acc") |
  never($op == "-"   and $b != "acc"; "acc - <num>") |
  never($op != "-"  and $op != "+"  ; "op = \($op)") |
  [($a,$b,$c)|tonumber?] as [$n, $c] | # a or b -> n #

  def op: if $op == "+" then {l: .l + $n, r: .r + $n, c }
                        else {l: $n-.r+1, r: $n-.l+1, c } end;
  def noop: .; # Purely here for readability #

  if $c then
    [ .[] | # Handle noop, full op, and split cases #
        if $cmp == "<" and .l >= $c   then noop
      elif $cmp == "<" and .r >  $c   then ( .r=$c |op),( .l=$c |noop)
      elif $cmp == "<"                then  op
      elif $cmp == ">" and .r <= $c+1 then noop
      elif $cmp == ">" and .l <  $c+1 then (.l=$c+1|op),(.r=$c+1|noop)
      elif $cmp == ">"                then  op
      else noop end
    ] |

    reduce .[] as {$l, $r, $c} (
      # All unique boundary markers ### fences: [  a,  b,  c, d    ]
      {fences: ([.[]|.l,.r]|unique)}; # counts: [ ab, bc, cd, null ]

      # Get first and last bucket where current range should add to #
      [.fences|bsearch($l,$r)|if . < 0 then -1 - . end ] as [$a,$b] |

      # Add count to new ranges #
      .counts[range($a;$b)] += $c
    ) |

    [ # Restructure to list of non empty {l,r,c} ranges    #
      [ .fences[:-1], .fences[1:], .counts ] | transpose[] |
      { l: .[0], r: .[1], c: .[2] } | select(.c > 0)
      | never( # Make sure operations stay within precision limits #
          any(.l,.r; abs | . != ("inf"|tonumber) and . > pow(2;50));
          "Possibly imprecise range: \(.)"
        )
    ]
  else
    [ .[] | op ]
  end
)

#             Result range should be one wide                    #
| max_by(.l == 2026) | never(.l != 2026 or .r != 2027; "\(.)").c
