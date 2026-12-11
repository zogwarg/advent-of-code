#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

reduce ( inputs/" " ) as [ $_, $_, $a, $op, $b, $_, $_, $cmp, $c ] (
  2026;
  def get($x): ($x|tonumber?) // .;

  if ($c|not) or
     ($cmp == "<" and . < ($c|tonumber)) or
     ($cmp == ">" and . > ($c|tonumber)) then
     . = get($a) + {"+":1,"-":-1}[$op] * get($b)
  end
)
