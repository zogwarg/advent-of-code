#!/bin/sh
# \
exec jq -n -rR -f "$0" "$@"

# ------------ Utilities: System of equations solver --------------- #

def GCD($a; $b): if $b == 0 then $a else GCD($b; $a % $b) end;
def mul_inv($a; $b):
  if $b == 0 then
    1
  else
    {$a, $b, x0: 0, x1: 1} | until (.a <= 1;
      .q = (.a / .b | floor) |
      .r = (.a % .b ) |
      .a = .b | .b = .r |
      .x = ( .x1 - .q * .x0 ) |
      .x1 = .x0 | .x0 = .x
    ) |
    if .x1 < 0 then .x1 + $b else .x1 end
  end
;

# --------- Sparse matrice getter -------- #
def get(m; $i; $j): m.mat[$i]["\($j)"] // 0;

# ---------------- Sparse matrices converters ----------------- #
def fromSparse: .dim as {$N,$M} | [
  range($N) as $i | [ range($M) as $j | .mat[$i]["\($j)"] // 0 ]
];

def toSparse: [ ., .[0] | length ] as [$N,$M] | {
  mat: ([
    range($N) as $i | [
      range($M) as $j | {"\($j)": .[$i][$j] }
    ] | add
  ] | del(..|numbers|select(.==0)) ),
  dim: {$N, $M}

};

def idMat($n): {
  mat: [ range($n) as $i | {"\($i)": 1} ],
  dim: {N: $n, M: $n}
};

# ---------- Matrix Multiplier ----------------- #
def mulMat($A;$B): reduce range($A.dim.N) as $i (
  { mat: [], dim: {N: $A.dim.N, M:$B.dim.M }};
  reduce range($B.dim.M) as $j (.;
    .mat[$i]["\($j)"] = reduce range($A.dim.M) as $k (
      0;
      . + get($A;$i;$k) * get($B;$k;$j)
    )
  )
);

# Solver #
def getSAT:
  [ length, ( [ .[] | keys[] | tonumber + 1 ] | max ) ] as [$N, $M] |
  { mat: ., dim: {$N, $M} } |

  def swapLine($a;$b): debug({swpLine:{$a,$b}}) | if $a != $b then
    .A.mat[$a] as $line | .A.mat[$a] = .A.mat[$b] |
                          .A.mat[$b] = $line      |
    .S.mat[$a] as $line | .S.mat[$a] = .S.mat[$b] |
                          .S.mat[$b] = $line
  end;

  def swapColumn($a;$b): debug({swpCol:{$a,$b}}) | if $a != $b then
    reduce range(.N) as $i (.;
      [ get(.A; $i; $a, $b) ] as [$A, $B] |
      .A.mat[$i]["\($a)"] = $B |
      .A.mat[$i]["\($b)"] = $A | del(.A.mat[$i][] | select(. == 0 ) )
    ) |
    reduce range(.M) as $i (.;
      [ get(.T; $i; $a, $b) ] as [$A, $B] |
      .T.mat[$i]["\($a)"] = $B |
      .T.mat[$i]["\($b)"] = $A | del(.T.mat[$i][] | select(. == 0 ) )
    )
  end;

  def addColumn($a;$b;$n):
    def addColumn(A; $a; $b; $n): ( reduce range(A.dim.N) as $i (.;
        [ get(A; $i; $a,$b) ] as [$A, $B] |
          A.mat[$i]["\($b)"] = $B + $n * $A
    ) | del(A.mat[]["\($b)"] | select(. == 0)));

    addColumn(.A; $a; $b; $n) | addColumn(.T; $a; $b; $n)
  ;

  def addLine($a;$b;$n):
    def addLine(A; $a; $b; $n): ( A.mat[$b] = (
      [
        ( A.mat[$b] | to_entries[] ),
        ( A.mat[$a] | to_entries[] | .value = .value * $n )
      ]
      | group_by(.key)
      | map({
          key: .[0].key, value: ([ .[].value ] | add )
        }|select(.value != 0))
      | from_entries
    ));

    addLine(.A; $a; $b; $n) | addLine(.S; $a; $b; $n)
  ;

  # Stream from pivot #
  def from_pivot(m; $a):
      m.mat
    | to_entries[$a:][] | .key as $i | .value
    | to_entries[] | (.key | tonumber ) as $j | .value
    | select($j >= $a and . != 0)
    | {$i, $j, v: . }
  ;

  { A: ., Ap: ., $N, $M, S: idMat($N), T: idMat($M) } | # INIT

  ([$N,$M]|min) as $L |

  reduce range($L) as $a (.;
    # Pick best Pivot #
    if (get(.A;$a;$a)|abs) != 1 then
      [
        [ from_pivot(.A; $a)] | min_by(.v != 1, (.v|abs), .j, .i )
      ] as                          [{        $v,         $j, $i }] |
      if $i then
        if get(.A;$a;$a) == 0 or ($v|abs) < (get(.A;$a;$a)|abs) then
          swapLine($a;$i) | swapColumn($a;$j)
        end
      end
    end |

    # Diagonalize and Normalize #
    get(.A;$a;$a) as $x |

    if ($x|abs) != 1 and $x != 0 then

      [ from_pivot(.A; $a)
        | select(.i == $a or .j == $a)
        | select([.i,.j] != [$a, $a])
        | select(GCD($x; .v)|abs == 1)
      ] as [{ $i, $j, $v }] |

      if $i then
        (mul_inv($x|abs;$v|abs))     as $inv     |
        ($inv*($x|abs)-1|./($v|abs)) as $m       |

        if $i == $a then
          if $x < 0 then addColumn($a;$a;-2) end |
          if $v < 0 then addColumn($j;$j;-2) end
        else
          if $x < 0 then addLine($a;$a;-2) end   |
          if $v < 0 then addLine($j;$j;-2) end
        end |

        if $i == $a then
          addColumn($a;$a;$inv-1) | addColumn($j;$a;-$m)
        else
            addLine($a;$a;$inv-1) | addLine($i;$a;-$m)
        end
      end

    end |

    get(.A;$a;$a) as $x |

    if ($x|abs) != 0 then
      reduce (
        [ .A.mat[] | .["\($a)"] // 0 ]
        | to_entries[$a+1:][]
        | select(.key!=$a and .value != 0)
      ) as {key: $b, value: $n} (.;

        get(.A;$a;$a) as $x |

        if ($x|abs) != 1 then
          if $x < 0 then addLine($a;$a;-2) end        |
          if $n < 0 then addLine($b;$b;-2) end        |
          get(.A;$a;$a) as $x  | get(.A;$b;$a) as $n  |
             GCD($x;$n) as $g  |
            ( $x / $g ) as $g1 |   ($n / $g )  as $g2 |
          addLine($b;$b;$g1-1) | addLine($a;$b;-$g2)
        else
          addLine($a; $b; -$x * $n)
        end
      ) |

      reduce (
        .A.mat[$a]
        | to_entries[] | .key = ( .key | tonumber)
        | select(.key > $a)
        | select(.key != $a and .value != 0)
      ) as {key: $b, value: $n} (.;
        if ($x|abs) != 1 then
          if $x < 0 then addColumn($a;$a;-2) end        |
          if $n < 0 then addColumn($b;$b;-2) end        |
          get(.A;$a;$a) as $x    | get(.A;$a;$b) as $n  |
          GCD($x;$n)    as $g    |
          ( $x / $g )   as $g1   |   ($n / $g )  as $g2 |
          addColumn($b;$b;$g1-1) | addColumn($a;$b;-$g2)
        else
          addColumn($a; $b; -$x * $n)
        end
      )
    end |

    get(.A;$a;$a) as $x |

    if $x < 0 then addColumn($a;$a;-2) end
  ) |

  # Verify that Solution is valid   #
  ( [ range(.N) as $i | get(.A;$i;$i)
                      | select(. != 0 and . != null) | $i + 1
    ] | max
  ) as $N |
    if [ range($N) as $i | get(.A;$i;$i) ] | unique | contains([0])
  then
    "Bad Diagonal!" | halt_error
  end

  # Output Final Matrix for solving equations
  | { A: .Ap, B: .A, S, T, $N }
  | .Binv.mat = ( .B | fromSparse | transpose | map(map(if . != 0 then 1 / . end )) | toSparse.mat )
  | .Binv.dim = ( .B.dim | {N: .M, M: .N})

  # With: B = S A T; Y = Tinv X
  #
  # A      X =        C
  # B Tinv X =      S C
  #        Y = Binv S C
  #
  # X = T Binv S C
;

# ------------------------ MAIN PROGRAM ---------------------------- #

#   Parse Inputs   #
[ inputs | capture(
    "(?<name>\\w+) is at (?<x>\\d+),(?<y>\\d+)"
  ) // capture(
    "(?<name>\\w+) is (?<dx>[+-]\\d+),(?<dy>[+-]\\d+) from (?<from>\\w+)"
  ) // capture(
    "(?<name>\\w+) is between (?<a>\\w+) and (?<b>\\w+)"
  ) // ( "No match for: \(.)!" | halt_error ) |
  ( .x, .y, .dx, .dy | strings ) |= tonumber |
  if .x then
    { name: ["\(.name)-x"], m: [1], c: .x },
    { name: ["\(.name)-y"], m: [1], c: .y }
  elif .dx then
    { name: ["\(.name)-x", "\(.from)-x"], m: [1,-1], c: .dx },
    { name: ["\(.name)-y", "\(.from)-y"], m: [1,-1], c: .dy }
  elif .a then
    { name: ["\(.name)-x", "\(.a)-x", "\(.b)-x"], m: [2,-1,-1], c: 0 },
    { name: ["\(.name)-y", "\(.a)-y", "\(.b)-y"], m: [2,-1,-1], c: 0 }
  end
] |

{ # Build system of equations
  rem: (
    sort_by((.name|length), .name[]) |
    [ range(length) as $ri | .[$ri] | .ri = $ri ]
  ),
  D: {}, M: [], lin: 0, col: 0
} |

# Make sure matrix is already mostly Diagonal #
until (all(.rem[].done; . );
  [
    first(
      range(.rem|length) as $r |
      ( .rem[$r] | select(.done != true)) as { $name, $m, $c, $ri } |
      ( $name - [ $name[] as $k | select(.D[$k]) | $k  ] ) as $N |
      (
        select($N|length == 0) |
        {
          $ri,
          dcol: 0,
          set: [
            range($name|length) as $nj | .lin as $i |
            [$name[$nj], $i, .D[$name[$nj]], $m[$nj], $c ]
          ]
        }
      ),
      (
        select($N|length == 1)
        | ($name|index($N[0])) as $n1 |
        {
          $ri,
          dcol: 1,
          set: [
            range($name|length) as $nj | .lin as $i |
            if $nj == $n1 then
              [$name[$nj], $i, .col, $m[$nj], $c]
            else
              [$name[$nj], $i, .D[$name[$nj]], $m[$nj], $c ]
            end
          ]
        }
      ),
      (
        select($N|length == 2)
        | ($name|index($N[0])) as $n1
        | ($name|index($N[1])) as $n2 |
        {
          $ri,
          dcol: 2,
          set: [
            range($name|length) as $nj | .lin as $i |
            if $nj == $n1 then
              [$name[$nj], $i, .col, $m[$nj], $c]
            elif $nj == $n2 then
              [$name[$nj], $i, (.col + 1 ), $m[$nj], $c]
            else
              [$name[$nj], $i, .D[$name[$nj]], $m[$nj], $c ]
            end
          ]
        }
      ),
      (
        select($N|length == 3)
        | ($name|index($N[0])) as $n1
        | ($name|index($N[1])) as $n2
        | ($name|index($N[2])) as $n3 |
        {
          $ri,
          dcol: 3,
          set: [
            range($name|length) as $nj | .lin as $i |
            if $nj == $n1 then
              [$name[$nj], $i, .col, $m[$nj], $c]
            elif $nj == $n2 then
              [$name[$nj], $i, (.col + 1 ), $m[$nj], $c]
            elif $nj == $n3 then
              [$name[$nj], $i, (.col + 2 ), $m[$nj], $c]
            else
              "Oh no! \([$nj,$n1,$n2,$n3])" | halt_error
            end
          ]
        }
      )
    )
  ] as [{$ri, $dcol,$set}]

  | .rem[$ri].done = true
  | .col = .col + $dcol
  | .lin += 1 |

  reduce ( $set[] ) as [$name, $i, $j, $mij, $ci ] (.;
    .M[$i]["\($j)"] = $mij | .C[$i] = $ci | .D[$name] = $j
  )
) | del(.rem)


#            Solve !                #
| (.M | getSAT ) as { $T, $Binv, $S }
| ( .C | map([.]) | toSparse ) as $C
| mulMat($T;mulMat($Binv;mulMat($S;$C))) as $X

#    X      marks the spot        !          #
| [ $X.mat[ .D["X-x","X-y"] ][] ] | join(",")
