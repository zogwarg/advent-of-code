#!/bin/sh
# \
exec jq -cnRf "$0" "$@"

# ------- CONSTANTS -------- #
"()" | explode | add as $par |

# -----------------------–----- MAIN ------------------------------ #
last(foreach ( inputs | trim | explode[] | $par - 2 * . ) as $df ({};
  if $df != 1 and $df != -1 then
    "Unexpected char: '\([$par - $df | . / 2]|implode)'" | halt_error
  end
  | { a: .a + $df, i: .i + 1 , b: .b // select(.a < 0).i // null }
    #  New Floor #  New Step #        First Basement Step        #
))

| { a, b } # { a: Final Floor, b: First Basement Step }
