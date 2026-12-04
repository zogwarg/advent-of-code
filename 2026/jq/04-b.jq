#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

[inputs]|add | first(
  range(length) as $i | first(
  range(length) as $j
    | .[$j:$j+1] + .[$j+$i:$j+$i+1]
    | select( .[:1] != "?" and .[1:] != "?" and .[:1] != .[1:] )
  ) | select(length < 2) | $i
)