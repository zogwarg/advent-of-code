#!/bin/sh
# \
exec jq -cn -R -f "$0" "$@"

def max(s): [s]|max; def add(s): [s]|add;
def min(s): [s]|min; def abs(s):   s|abs;

# -------- GCD functions for 2 inputs or stream of inputs ---------- #
def GCD($a; $b): if $b == 0 then $a else GCD($b; $a % $b) end;
def GCD(s): [s]|unique| until(length==1; [GCD(.[0];.[1])]+.[2:])|.[0];

# --- Finds the inverse of a (mod) b ----- #
def mul_inv($a; $b): if $b == 0 then 1 else
  {$a, $b, x0: 0, x1: 1} | until (.a <= 1;
    .q = ( .a / .b   | floor ) |
    .r = ( .a % .b )           |
    .a =        .b   | .b = .r |
    .x = ( .x1 - .q * .x0 )    |
    .x1 = .x0        | .x0 = .x
  )
  | if .x1 < 0 then .x1 + $b else .x1 end
end;

# NUMBER TYPES
# plain: x                         | where type of x is 'number'
# var: [x, [ i, "var_i"], [...] ]  | where val = x + i * var_i + ...
# num: plain|var                   | either plain or var

# -------- Addition for (num x num) ---------- #
def addVar($A;$B): [ $A,$B | type[0:1] ] as $T |
    if $T == ["n", "n"] then $A + $B
  elif $T == ["n", "a"] then addVar([$A];$B)
  elif $T == ["a", "n"] then addVar($A;[$B])
  else
    [ #    Sum plain part    #
      add($A[],$B[]|numbers),
      ( # Group and sum vars #
        [$A[],$B[]|arrays]|group_by(last)[]| [ add(.[][0]), .[0][1] ]
      )
    ]
  end
;

# --- Multiplication for (plain x num) --- #
def mulVar($A;$B): [$A,$B|type[0:1]] as $T |
    if $T == ["n", "n"] then $A * $B
  elif $T == ["n", "a"] then $B | ( .[0] , .[1:][][0] ) *= $A
  else
    "mulVar(\($T)): Not Implemented!"
  end
;

# ---- Multiplication for matrices of numbers ------ #
def mulMat($A;$B):
  reduce range($A|length) as $i ([];
    reduce range($B[0]|length) as $j (.;
      .[$i][$j] = reduce range($A[0]|length) as $k (0;
        . + $A[$i][$k] * $B[$k][$j]
      )
    )
  )
;
def mulVarMat($A;$B):
  reduce range($A|length) as $i ([];
    reduce range($B[0]|length) as $j (.;
      .[$i][$j] = reduce range($A[0]|length) as $k (0;
        addVar(.; mulVar($A[$i][$k];$B[$k][$j]))
      )
    )
  )
;

def getSAT: [.,.[0]|length] as [$N, $M] | # Dimensions of system #
                                          #     N Equations      #
  def ID($n): [                           #     M Unknowns       #
      range($n) as $i |
    [ range($n) as $j | if $i == $j then 1 else 0 end ]
  ];
  def swapLine($a;$b):
    .A[$a] as $line | .A[$a] = .A[$b] | .A[$b] = $line |
    .S[$a] as $line | .S[$a] = .S[$b] | .S[$b] = $line
  ;
  def swapCol($a;$b):
    reduce range(.N) as $i (.;
      .A[$i][$a] as $X | .A[$i][$a] = .A[$i][$b] | .A[$i][$b] = $X
    ) |
    reduce range(.M) as $i (.;
      .T[$i][$a] as $X | .T[$i][$a] = .T[$i][$b] | .T[$i][$b] = $X
    )
  ;
  def addCol($a;$b;$n):
    ( ID(.M) | .[$a][$b] = $n ) as $add
    | .A = mulMat(.A; $add)
    | .T = mulMat(.T; $add)
  ;
  def addLine($a;$b;$n):
    ( ID(.N) | .[$b][$a] = $n ) as $add
    | .A = mulMat($add; .A)
    | .S = mulMat($add; .S)
  ;

  {
    A: ., $N, $M, # Input system
    S: ID($N),    # Tracks Line   operations
    T: ID($M)     # Tracks Column operations
  }

  | min($N,$M) as $L |

  reduce range($L) as $a (.;

    # Find next best pivot #
    abs(.A[$a][$a]) as $x  |
    if $x != 1 then
      [
        [ .A
          | to_entries[$a:][] | .key as $i | .value
          | to_entries[$a:][] | .key as $j | .value | select(. != 0)
          | { $i, $j,  v: .}
        ] | min_by( .v != 1, abs(.v), .j, .i )
      ] as [{ $i, $j, $v }] | # (i,j) for Next smallest non-zero val #

      if $i and ( $x == 0 or abs($v) < $x ) then
        swapLine($a;$i) | swapCol($a;$j)
      end
    end

    | .A[$a][$a] as $x
    | if abs($x) != 1 and $x < 0 then addLine($a;$a;-1) end
    | if abs($x) != 1 and $x < 0 then  addCol($a;$a;-1) end |

    if $x != 0 then
      # ------ For current column 'a', zero out all other lines --- #
      reduce (
        [ .A[][$a] ] | to_entries[$a+1:][]
                     | select( .key != $a and .value != 0 )
      ) as {key: $b, value: $n} (.;
        if abs($x) != 1 then
          if $n < 0 then addLine($b;$b;-1) end     |
          .A[$a][$a] as $x   | .A[$b][$a] as $n    |
          GCD($x;$n) as $g   |   ($x/$g)  as $g1   | ($n/$g) as $g2 |
          addLine($b;$b;$g1) | addLine($a;$b;-$g2)
        else
          addLine($a; $b; -$x * $n)
        end
      ) |
      # ----- For current line 'a', zero out all other columns ---- #
      reduce (
        .A[$a] | to_entries[$a+1:][]
               | select( .key != $a and .value != 0 )
      ) as {key: $b, value: $n} (.;
        if ($x|abs) != 1 then
          if $n < 0 then addCol($b;$b;-1) end |
          .A[$a][$a] as $x   | .A[$a][$b] as $n    |
          GCD($x;$n) as $g   |   ($x/$g)  as $g1   | ($n/$g) as $g2 |
          addCol($b;$b;$g1)  | addCol($a;$b;-$g2)
        else
          addCol($a; $b; -$x * $n)
        end
      )
    end
  ) |

  max( # Maximum number of independent equations
      range(.N) as $i | .A[$i][$i]
    | select(. != 0 and . != null) | $i + 1
  ) as $N |

  {
    Binv: [ .A | transpose[] | map(if . != 0 then 1 / . end ) ],
    S, T, $N
  }
;

# With: B = S⋅A⋅T; Y = Tinv⋅X
#
# A   ⋅  X =        C
# B⋅Tinv⋅X =      S⋅C
#        Y = Binv⋅S⋅C
#
# X = T⋅Binv⋅S⋅C

def solve($A;$C): $A | getSAT
  # Only complete Y up to rank of independent equations #
  | .Y = mulMat( mulMat(.Binv;.S); [$C]|transpose )[0:.N]
  | (.T|length) - (.Y|length) as $L #  Degeneracy rank  #

  #          Complete Y with remaining unknowns             #
  | if $L > 3 then "\({$A,$L})" | halt_error end
  | .Y = .Y + [ [[0,[1,"a"]]], [[0,[1,"b"]]], [[0,[1,"c"]]] ]
  | .Y = .Y[0:.T|length]

  #  Solve for X, and compute total number of button presses  #
  | .X = mulVarMat(.T;.Y)
  | .sum = reduce .X[1:][][0] as $x (.X[0][0]; addVar(.; $x)) |


  #           We now have a list of inequalities              #
  # X = [x, [a, "A"], [...] ] | where x + a * "A" + ... >= 0  #

  def det3: . as [[$a,$b,$c],[$d,$e,$f],[$g,$h,$i]] |
    $a * ($e * $i - $h * $f) -
    $b * ($d * $i - $g * $f) +
    $c * ($d * $h - $g * $e)
  ;
  def det2: . as [[$a,$b],[$c,$d]] |
    $a * $d - $c * $b
  ;
  def det3($M): $M|det3; def det2($M): $M|det2;

  #    From a take 1/n steps in every direction    #
  def step($a;$n): (
    [ $a * $n | ., .-1, .+1 | floor, ceil | . / $n ]
    | unique[]
  );

  . as { $X, sum: [$sum, [$A], [$B], [$C]] } ?// { $X, $sum } |

  [
    GCD(.X[]?[0]?[1]?[0]? // 0), #     1/n step sizes for each var
    GCD(.X[]?[0]?[2]?[0]? // 0), # so that each inequality increments
    GCD(.X[]?[0]?[3]?[0]? // 0)  #      to next possible integer
  ] as [ $da, $db, $dc ] |

  [
    if $L == 3 then
      # -- For every set of 3 inequalities -- #
      [ .X[] | [ .[0] | (-.[0]), .[1:][][0] ] ]
      | combinations(3)
      | select(.[0] > .[1] and .[1] > .[2])

      # -------- Which aren't degenerate --------- #
      | det3(map(.[1:])) as $det | select($det != 0)

      | [ # Solve for the intersection of 3 inequality planes  #
          map(.[0:1] + .[2:]),
          map(.[1:2] + .[0:1] + .[3:4] ),
          map(.[1:3] + .[0:1])             | det3 / $det
        ] as [$a,$b,$c]

      #  Verify around the intersection points  #
      | step($a;$da) as $a | step($b;$db) as $b | step($c;$dc) as $c

      # Only keep admissible points
      | select(all($X[][0]; . as [$x, [$A], [$B], [$C]] |
          $x + $A * $a + $B * $b + $C * $c >= 0 - 1e-12
        ))
      | $sum + $A * $a + $B * $b + $C * $c
    elif $L == 2 then
      # -- For every set of 2 inequalities -- #
      [ .X[] | [ .[0] | (-.[0]), .[1:][][0] ] ]
      | combinations(2)
      | select(.[0] > .[1])

      # -------- Which aren't degenerate --------- #
      | det2(map(.[1:])) as $det | select($det != 0)

      | [ # Solve for the intersection of 2 inequality lines #
          map(.[0:1] + .[2:]),
          map(.[1:2] + .[0:1]) | det2 / $det
        ] as [$a,$b]

      #  Verify around the intersection points  #
      | step($a;$da) as $a | step($b;$db) as $b

      # Only keep admissible points
      | select(all($X[][0]; . as [$x, [$A], [$B]] |
          $x + $A * $a + $B * $b >= 0 - 1e-12
        ))
      | $sum + $A * $a + $B * $b
    elif $L == 1 then
      # ---------- For each inequality ---------- #
      .X[][0] | .[1][0] as $det | select($det != 0)

      # Solve for boundary point #
      | (( - .[0] ) / $det) as $a

      #    Verify around   #
      | step($a;$da) as $a

      # Only keep admissible points
      | select(all($X[][0]; . as [$x, [$A]] |
          $x + $A * $a >= 0 - 1e-12
        ))
      | $sum + $A * $a
    elif $L == 0 then
      $sum
    else "\({$L})" | halt_error end
  ] | min # Get the minimum number of admissible presses #
;

[   inputs / " "
  | debug | map( [ scan("\\d+") | tonumber ])
  | solve(
      # Buttons
      reduce range(.[1:-1]|length) as $j (
        reduce (.[1:-1]|to_entries[]) as {key: $i, value: $v} ([];
          .[$v[]][$i] = 1
        );
        .[][$j] += 0
      );
      # Joltages
      .[-1]
    )
  | if ( . - round | abs ) <= 1e-12 then round end
] | debug | add
