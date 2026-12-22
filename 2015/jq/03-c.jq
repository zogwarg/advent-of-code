#!/bin/sh
# \
exec jq -cnRf "$0" "$@"

reduce (
  { "v": [1,0], "^": [-1,0], ">": [0,1], "<": [0,-1] }
         [ inputs / "" | .[] ] // [0,0]
) as [$i, $j] (
    { s: "r", r: "s", c: "s" }              #    Santa <=> Robot    #
  | (.a.p, .b.s.p, .b.r.p) = [0,0]          #   Initial positions   #
  | (.a.v, .b.s.v, .b.r.v)[ "[0,0]" ] = 1;  #         Visits        #
  #-----------------------------------------#-----------------------#
  ( .a.p,            .b[.c].p )                |= [.[0]+$i,.[1]+$j] |
  ( .a.v["\(.a.p)"], .b[.c].v["\(.b[.c].p)"] ) += 1 |  .c = .[.c]
)

| { a: (.a.v|length), b: (.b.r.v + .b.s.v|length) } # Unique Visits #
