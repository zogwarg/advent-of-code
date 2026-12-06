#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

def press($op):
  if $op | test("^\\d+$") then
    if . == "0" then $op else . + $op end
  elif $op | test("^\\*") then
    ( . | tonumber * ( $op | scan("\\d+") | tonumber)) | tostring
  elif $op | test("^/") then
    ( . | tonumber / ( $op | scan("\\d+") | tonumber) | floor ) | tostring
  elif $op | test("->") then
    ( $op / "->" ) as [$a, $b] | . | gsub($a; $b)
  elif $op == "oct" then
    { a: tonumber, n: 0, r: "" } | until (.a == 0;
      .a % 8 as $s
      | .r = ( $s | tostring ) + .r
      | .a = ( .a - $s ) / 8
    ).r
  elif $op == "bksp" then
    .[:-1]
  elif $op == "noop" then
    .
  else
    halt_error
  end | if . == "" then "0" end
;

( inputs / " " | map(.[1:-1]) ) as $ops |

reduce range(3) as $i (
  { "0": 0 };
  reduce $ops[] as $op (
    .;
    .[ with_entries(select(.value == $i)) | keys[] | press($op) ] |= ( . // $i + 1 )
  )
)

| keys | map(tonumber) | add
