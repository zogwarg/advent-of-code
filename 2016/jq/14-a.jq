#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

#═════════════════════ Bit operations Utilities! ════════════════════#

def to_bytes: { a: ., b: [] } | until(.a == 0;
  .b = .b + [ .a % pow(2; 8) ]|
  .a = ( .a | significand * pow(2; logb-8) | floor )
) | .b;

#    A jq poor man's 8-bit hashmaps, used in the 32 bit functions    #
(
  now as $t1 | debug("Preparing 8bit hashmaps...") |
  def to_b:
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
  reduce (
    range(256) as $a | range(256) as $b |
    [ $a, $b | to_b ] | transpose |
    { $a, $b, ab: map(add) }
  ) as { $a, $b, $ab } (
    {
      to_hex: [
        [ "\(range(10))","a","b","c","d","e","f" ]
        | combinations(2) | add
      ]
    };
    if $b < 8 then
      .rot8_l[$a][$b] = ( $a | to_b | [ range($b) | 0 ] + . | .[:8] | from_b ) |
      .rot8_r[$a][$b] = ( $a | to_b | .[8-$b:] | from_b ) |
      if $b == 0 then
        .not_8[$a] = (
          $a | to_b + [range(7)|0]
             | [ if .[:8][] == 1 then 0 else 1 end ]
             | from_b
        )
      end
    end
    | .and_8[$a][$b] = ([ if $ab[] == 2 then 1 else 0 end ] | from_b)
    |  .or_8[$a][$b] = ([ if $ab[] >= 1 then 1 else 0 end ] | from_b)
    | .xor_8[$a][$b] = ([ if $ab[] == 1 then 1 else 0 end ] | from_b)
  ) | debug("Prepared, took: \(now-$t1|floor) seconds.")
) as { $and_8, $or_8, $xor_8, $not_8, $to_hex, $rot8_l, $rot8_r } |

def and32($a;$b): [
  $and_8[$a[0]][$b[0]], $and_8[$a[1]][$b[1]],
  $and_8[$a[2]][$b[2]], $and_8[$a[3]][$b[3]]
];

def or32($a;$b): [
  $or_8[$a[0]][$b[0]], $or_8[$a[1]][$b[1]],
  $or_8[$a[2]][$b[2]], $or_8[$a[3]][$b[3]]
];

def xor32($a;$b): [
  $xor_8[$a[0]][$b[0]], $xor_8[$a[1]][$b[1]],
  $xor_8[$a[2]][$b[2]], $xor_8[$a[3]][$b[3]]
];

def not32($a): [
  $not_8[$a[0]], $not_8[$a[1]], $not_8[$a[2]], $not_8[$a[3]]
];

def add32($nums): reduce range(4) as $i (
  { $nums, out: [], carry: 0 };
  .out[$i] = ( [ .carry, .nums[][$i] ] | add ) |
  .carry =  ( .out[$i] / 256 | floor ) |
  .out[$i] = .out[$i] % 256
) | .out;
def add32($a;$b):       add32([$a,$b]);
def add32($a;$b;$c;$d): add32([$a,$b,$c,$d]);

def leftrot32($a;$n): [
  range(4) as $i | ($i - ($n/8| floor)) as $j | ( $n % 8 ) as $n |
  $rot8_l[$a[(4 + $j) % 4]][$n] + $rot8_r[$a[(7 + $j) % 4]][$n]
];

#════════════════════ A Very inefficient MD5SUM! ════════════════════#

[
  [
    7,12,17,22,7,12,17,22,7,12,17,22,7,12,17,22,
    5, 9,14,20,5, 9,14,20,5, 9,14,20,5, 9,14,20,
    4,11,16,23,4,11,16,23,4,11,16,23,4,11,16,23,
    6,10,15,21,6,10,15,21,6,10,15,21,6,10,15,21
  ],
  [
    pow(2;32) * (range(1;65)|sin) | abs | trunc | to_bytes
  ],
  [
    1732584193, 4023233417, 2562383102, 271733878 | to_bytes
  ]
] as [$s,$K,[$A0,$B0,$C0,$D0]] |

def md5sum:
  # Explode into bytes, this only works for ascii.
  { message: explode } | (.message|length) as $L |

  # Pad until length ≡ 56 (mod 64), then append L mod 2^64
  .message = .message + [ 128 ] + [
    range(56 - $L - 1 | . % 64 | . + 64 | . % 64 ) | 0
  ] + (
    $L * 8 | to_bytes + [ range(7) | 0 ] | .[:8]
  ) |

  # Not really necessary since only one chunk, but iterate on chunks!
  reduce (
    range(0;.message|length;64) as $chunk |
    .message[$chunk:$chunk+64] |
    ( . as $in | [ range(0;length;4) | $in[.:(.+4)]] )
  ) as $M (
    { hash: [$A0,$B0,$C0,$D0] };
    reduce range(0;64) as $i (
      .ABCD = .hash;
      if   $i < 16 then .g = $i |
        .F = or32(
          and32(.ABCD[1]; .ABCD[2]);
          and32(not32(.ABCD[1]); .ABCD[3])
        )
      elif $i < 32 then .g = ( 5 * $i + 1 ) % 16 |
        .F = or32(
          and32(.ABCD[3]; .ABCD[1]);
          and32(not32(.ABCD[3]); .ABCD[2])
        )
      elif $i < 48 then .g = ( 3 * $i + 5 ) % 16 |
        .F = xor32(
          .ABCD[1];
          xor32(.ABCD[2]; .ABCD[3])
        )
      else .g = ( 7 * $i ) % 16 |
        .F = xor32(
          .ABCD[2];
          or32(.ABCD[1]; not32(.ABCD[3]))
        )
      end
      | .F = add32(.F; .ABCD[0]; $K[$i]; $M[.g] )
      | .ABCD[0] = .ABCD[3] | .ABCD[3] = .ABCD[2]
      | .ABCD[2] = .ABCD[1] | .ABCD[1] = add32(
          .ABCD[1];
          leftrot32(.F; $s[$i])
        )
    )
    | .hash[0] = add32(.hash[0]; .ABCD[0])
    | .hash[1] = add32(.hash[1]; .ABCD[1])
    | .hash[2] = add32(.hash[2]; .ABCD[2])
    | .hash[3] = add32(.hash[3]; .ABCD[3])
  ) | .hash | ( [ .[][] | $to_hex[.]] | add )
;

#═══════════════════════════ Main Function ══════════════════════════#

inputs as $in |

last(
  label $out |
  foreach (
    range(1000; 1e9) as $i | [ $i , ( "\($in)\($i)" | md5sum ) ]
  ) as [$i, $hash] (
    { w: [ range(1000) as $i | "\($in)\($i)" | md5sum |
           if $i % 100 == 0 then debug({hash:., $i, l: 0}) end
         ] #   Using a sliding window of size 1000 or 1001   #
    } ;

    if $i % 100 == 0 then debug({$hash, $i, l: (.l|length)}) end

    | .w = .w + [ $hash ]
    | .hit = false
    | [ .w[0] | capture("(?<a>.)\\1\\1").a ] as [$l]
    | if $l and any(.w[1:][]; test("\($l){5}") ) then
        .l = .l + [ $i - 1000 ] | .hit = true
      end
    | .w = .w[1:] | if .l[63] and .hit == false then break $out end
  )
) | .l[63]
