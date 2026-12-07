#!/bin/sh
# \
exec jq -n -rR -f "$0" "$@"

[ inputs | capture(
    "(?<node>\\w+) is at (?<x>\\d+),(?<y>\\d+)"
  ) // capture(
    "(?<node>\\w+) is (?<dx>[+-]\\d+),(?<dy>[+-]\\d+) from (?<from>\\w+)"
  ) // capture(
    "(?<node>\\w+) is between (?<a>\\w+) and (?<b>\\w+)"
  ) // ( "No match for: \(.)!" | halt_error ) |
  ( .x, .y, .dx, .dy | strings ) |= tonumber  |
  if .dx then ., {node:.from, from:.node, dx: -.dx, dy: -.dy} end |
  if .a then ., {node: .a, m: .node, a: .b}, {node: .b, m: .node, a: .a} end  
] |

{ 
  set: with_entries(select(.value.x) | .key = .value.node),
  rem: map(select(.x|not)) | group_by(.node) | with_entries({
    key: .value[0].node,
    value
  })
} | 

until (.set.X or .i > 500; .set as $set | .i = .i + 1 | debug({i,set: (.set|length)}) |

  def from: $set[.from // .value.from // ""] | objects;
  def a: $set[.a // .value.a // ""] | objects;
  def b: $set[.b // .value.b // ""] | objects;
  def m: $set[.m // .value.m // ""] | objects;

  reduce (.rem[][] | select(from)) as $r (.;
    del(.rem[$r.node]) |
    .set[$r.node] = {
      node: $r.node,
      x: ($r|from).x + $r.dx, y: ($r|from).y + $r.dy
    }
  ) | 
  reduce (.rem[][] | select(a and b)) as $r (.;
    del(.rem[$r.node]) |
    .set[$r.node] = {
      node: $r.node,
      x: [ ($r|a,b).x ] | add / 2,
      y: [ ($r|a,b).y ] | add / 2,
    }
  ) |
  reduce (.rem[][] | select(a and m)) as $r (.;
    del(.rem[$r.node]) |
    .set[$r.node] = {
      node: $r.node,
      x: 2 * ($r|m).x - ($r|a).x,
      y: 2 * ($r|m).y - ($r|a).y,
    }
  )
) | empty

