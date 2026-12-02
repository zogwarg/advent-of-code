#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

[ "roygbv"
  | split("")
  | with_entries({key:.value,value:.key})
  | ., length
] as [$idx, $l] |

reduce (        # sort by "r" first then, from the end #
  inputs / "" |   sort_by( $idx[.] != 0 ,   -$idx[.] )
  | .[] | $idx[.]
) as $c (
  {cur:  0, l: 0 };
  {cur: $c, l: .l + ( $l+$c - .cur | . % $l | if . == 0 then $l end )}
)

| .l
