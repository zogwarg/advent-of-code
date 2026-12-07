#!/bin/sh
# \
exec jq -n -rR -f "$0" "$@"

[ inputs | 
  capture("(?<node>\\w+) is at (?<x>\\d+),(?<y>\\d+)") //
  capture("(?<node>\\w+) is (?<dx>[+-]\\d+),(?<dy>[+-]\\d+) from (?<from>\\w+)") //
  capture("(?<node>\\w+) is between (?<a>\\w+) and (?<b>\\w+)") //
  ( "No match for: \(.)!" | halt_error ) |
  ( .x, .y, .dx, .dy | strings ) |= tonumber
] | 

{ 
  set: with_entries(select(.value.x) | .key = .value.node),
  rem: with_entries(select(.value.x|not) | .key = .value.node) 
} | 

until (.set.SHOVEL; .set as $set |
  reduce ( .rem  | to_entries[] | select($set[.value.from // ""]) ) as $r (
    .;
    del(.rem[$r.value.node]) |
    .set[$r.value.node] = {
      node: $r.value.node,
      x: $set[$r.value.from].x + $r.value.dx,
      y: $set[$r.value.from].y + $r.value.dy,
    }
  ) | reduce ( .rem  | to_entries[] | select($set[.value.a // ""] and $set[.value.b // ""]) ) as $r (
    .;
    del(.rem[$r.value.node]) |
    .set[$r.value.node] = {
      node: $r.value.node,
      x: ( $set[$r.value.a].x + $set[$r.value.b].x ) / 2,
      y: ( $set[$r.value.a].y + $set[$r.value.b].y ) / 2,
    } 
  )
) | .set.SHOVEL | "\(.x),\(.y)"
