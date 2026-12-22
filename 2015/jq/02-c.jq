#!/bin/sh
# \
exec jq -cnRf "$0" "$@"

reduce (      inputs          # Sorting makes the formulas below #
  | [ scan("\\d+")|tonumber ] | sort #        work               #
  | if length != 3 then "Unexpected box: \(.)" | halt_error end
  | [ # For Nth Box: [ Square Ft of Wrapping Paper, Ft of Ribbon ]
      .[0]*.[1]      + 2 * ( .[0]*.[1] + .[0]*.[2] + .[1]*.[2] ),
      .[0]*.[1]*.[2] + 2 * ( .[0]+.[1] )
    ]
) as [ $sqft, $f ] ({}; { a: .a + $sqft, b: .b + $f })
