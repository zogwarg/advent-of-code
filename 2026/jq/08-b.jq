#!/bin/sh
# \
exec jq -n -rR -f "$0" "$@"

[ inputs / " " | last | tonumber? // . ] as [$seed, $start, $len] |

($seed | length) as $l |

# The boundaries lie on the triangular numbers offest by 'l'
# solving for with s = start
# l + ( n * (n + 1) / 2 ) > s
# n^2 + n - 2 * ( l - s ) > 0

def from($start):
  def N($s): -1 + ( 1 - 2 * 4 * ( $l - $s) | sqrt ) / 2 | floor;
  def R($n): ($n + 1) as $n | $l + ($n * ($n + 1) / 2 );

  first( $start - 1 | recurse(
    N(.) as $n |
    # Fix times window has slid left
    ( if . >= R($n) then $n + 1 else $n end ) as $n |
    $n + ( R($n) - . - 1 )
  ) | $seed[.:.+1] | select(length > 0))
;

[ from(range($len) + $start + 10e13 ) ] | add
