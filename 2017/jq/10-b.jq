#!/bin/sh
# \
exec jq -n -rR -f "$0" "$@"

256 as $size | # Setting loop size

reduce (# Foreach input (character_as_ascii+suffix)*64
  inputs | range(64) as $y | explode[], 17,31,73,47,23
) as $i ({seq: [range($size)], pos: 0, off: 0 };

    # $b = number of chars looped back from start 0
  ( # $p = current pos, $pi end capped at loop size
    .pos + $i - $size  | if . > 0 then . else 0 end
  ) as $b | .pos as $p |([$p+$i,$size]|min) as $pi|

  # Get the current sub-set of seq,  and reverse it
  ( .seq[$p:$pi] + .seq[0:$b] | reverse ) as $rev |
  .seq[$p:$pi] = $rev[0:$pi-$p] | #Map "rev" to end
    .seq[0:$b] = $rev[$pi-$p:]  | #Map "rev" to beg

  # Update/loop .pos , and increase the offset by 1
  .pos+=($i + .off) | .pos|=(. % $size) | .off += 1
) | .seq       | # Output 264 bytes sparse sequence

now as $t1 | debug("Preparing 8bit xor lookup table") |

# Implementing 8bit "xor" as lookup table
[ def to_b:
    if . == 0 then [0] else { a: ., b: [] } | until (.a == 0;
        .a /= 2 |
        if .a == (.a|floor) then .b += [0]
                            else .b += [1] end | .a |= floor
    ) | .b end
  ;
  def from_b:
    { a: 0, b: ., l: length, i: 0 } | until (.i == .l;
      .a += .b[.i] * pow(2;.i) | .i += 1
    ) | .a
  ;
    range(256) as $a | range(256) as $b | [ $a, $b |   to_b ] 
  | transpose | map(if add == 1 then 1 else 0 end) | from_b
] as $xor 

| debug("Prepared, took: \(now-$t1|floor) seconds") |

# Implementing 8bit "hex" as lookup table
[
  [ "\(range(10))","a","b","c","d","e","f" ]
  | combinations(2) | add
] as $hex |

[
  # For each group of 16 bytes
  range(0;length;16) as $i | .[$i:($i+16)] |
  # Get condensed hex code, from running XOR
  reduce .[] as $i (0;
    $xor[.+$i*256]
  ) | $hex[.]
  # Output hash = concatenated hex string
] | add
