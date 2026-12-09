#!/bin/sh
# \
exec jq -cn -R -f "$0" "$@"

[ inputs / "" ] |
[ to_entries[]  | .key as $i |                .value     |
  to_entries[]  | .key as $j | {"\([$i,$j])": .value } ] | add |

{ C: . } |

def fill: .S = ( .C | with_entries(select(.value == ".")) ) |

  until (.S|length == 0;
    (.S|keys_unsorted[0]|fromjson) as [$i,$j] | del(.S["\([$i,$j])"])  |
    if    (.S|length%100==0)      then        debug({S:.S|length}) end |

    def t($l; $c): $l | index($c) / 4 | "#-."[floor:floor+1];
    def l: "\([$i,$j-1])"; def r: "\([$i,$j+1])";
    def u: "\([$i-1,$j])"; def d: "\([$i+1,$j])";
    def z(d): reduce d[] as $d (.;
      if ( .C[$d] // "#" ) == "." then
        .S[$d] = "."
      end
    );

    [
      {
        "#.#.": "F", "#-#.": "F", "##..": "|", "##-.": "|",
        "#.#-": "F", "#-#-": "F", "##.-": "|", "##--": "|",
        ".-#-": "F", ".-.-": "F", ".#--": "|", "..--": "|",
        "#..#": "L", "#-.#": "L", ".#.#": "J", "-#.#": "J",
        "#.-#": "L", "#--#": "L", ".#-#": "J", "-#-#": "J",
        ".--#": "L", ".--.": "L", "-.-#": "J", "-.-.": "J",
        ".##.": "7", "-##.": "7", "..##": "-", "-.##": "-",
        ".##-": "7", "-##-": "7", ".-##": "-", "--##": "-",
        "-.#-": "7", "-..-": "7", "--.#": "-", "--..": "-",
        "#-.-": "F", "#.--": "|", "#--.": "L", "-#-.": "J",
        "-#.-": "7", "--#.": "-", "####": "#"
      }[
        [
          t("|#7JLF-^."; .C[l] // "#" ),
          t("|#LFJ7-^."; .C[r] // "#" ),
          t("-#LJF7|^."; .C[u] // "#" ),
          t("-#F7LJ|^."; .C[d] // "#" )
        ] | add
      ]
    ] as [$n] |

    if $n then
      .C["\([$i,$j])"] = $n | z([l,r,u,d])
    end
  )
;

def show: debug(
  reduce (.C|to_entries[]|.key|=fromjson)
    as {key: [$i,$j], value: $v } ([];
    .[$i][$j] = (
      ["│","─","┌","┐","└","┘","█"," "]["|-F7LJ#."|index($v)]
    )
  ) | .[] | add
);

def printTime: (
  reduce (.C|to_entries[]|.key|=fromjson)
    as {key: [$i,$j], value: $v } (0; . + (
      ([2,3,5,7,11,13][("|-F7LJ.#"|index($v))] // 0 ) *
      (1 + $i + 1000 * $j)
    )
  )
);

def reset_lines: reduce (.C|keys_unsorted[]) as $ij (del(.line,.lidx,.s);
  if (.line[$ij]|not) and (.C[$ij]|test("[#.]")|not) then .lidx += 1
    | if .lidx % 100 == 0 then debug({lidx}) end |
    .s = [$ij] | until (isempty(.s[]);
      (.s[0]|fromjson) as [$i,$j] | .s = .s[1:] | def i: "\([$i,$j])";
      .line[i] = .lidx |

      def d: .line["\([$i+1,$j])"] // "\([$i+1,$j])" | strings;
      def u: .line["\([$i-1,$j])"] // "\([$i-1,$j])" | strings;
      def l: .line["\([$i,$j-1])"] // "\([$i,$j-1])" | strings;
      def r: .line["\([$i,$j+1])"] // "\([$i,$j+1])" | strings;

      .C[i] as $C |

        if .C[i] == "F" then .s = .s + [ d,r ]
      elif .C[i] == "L" then .s = .s + [ u,r ]
      elif .C[i] == "7" then .s = .s + [ d,l ]
      elif .C[i] == "J" then .s = .s + [ u,l ]
      elif .C[i] == "|" then .s = .s + [ u,d ]
      elif .C[i] == "-" then .s = .s + [ l,r ] end
    )
  end
) | .rem = (
  (.line|keys)                                as $l |
  (.C|with_entries(select(.value=="."))|keys) as $c | $l - ($l - $c)
);

fill | show | reset_lines | until (isempty(.rem[]); .i += 1 |

  if .i % 5000 == 0 then
    fill | reset_lines
  end

  | .rem[0] as $ij      | ($ij|fromjson) as [$i,$j]
  | .rem = .rem[1:]     | .line[$ij] as $lin
  | (.rem|length) as $R
  | if $R % 25 == 0       then  debug({rem: $R})  end              |
  [ if (.rem|length) == 1 then .rem[0] else empty end ] as [$last] |

  if .C[$ij] != "." then . else

    def dir($d): {
        l: "\([$i,$j-1])", r: "\([$i,$j+1])",
        u: "\([$i-1,$j])", d: "\([$i+1,$j])"
    }[$d//""];

    def conn_same($IJ;$s): $IJ == $last or (.line[$IJ] == $lin and (
      (.C[$IJ]//"#") as $C | $s | index($C) > -1
    ));
    def conn_diff($IJ;$s): .line[$IJ] != $lin and (
      (.C[$IJ]//"#") as $C | $s | index($C) > -1
    );
    def emptydiff($IJ): .line[$IJ] != $lin and (
      .C[$IJ] == "."
    );
    def status($IJ; $s): [
      conn_same($IJ; $s),
      emptydiff($IJ),
      conn_diff($IJ; $s)
    ];
    def next: (
      {
        l: status(dir("l"); "-FL"),
        r: status(dir("r"); "-J7"),
        u: status(dir("u"); "|F7"),
        d: status(dir("d"); "|LJ")
      }
      | [   with_entries(select(.value|.[0] or .[2])),
            with_entries(select(.value|.[0] or.[1] or .[2]))
          | select(length==2) | keys | add
        ] as [$L]
      | {
          "du": "|", "lr": "-", "dl": "7",
          "dr": "F", "lu": "J", "ru": "L"
        }[$L//""] as $c
      | [
          with_entries(select(.value |.[1] or .[2]))
          | keys[] | select(inside($L//""))
        ] as [ $d ]
      | [$c, dir($d) ]
    );

    next as [$c, $n] |

    if $c then
      .C[$ij] = $c |
      if $n then
        ( .line[$n] // $lin ) as $LIN |
        if .C[$n] != "." then
          (.line[] | select(. == $LIN)) = $lin
        end
        | .line[$n] = $lin | .rem = [$n] + .rem
      end
    else
      .rem = .rem + [$ij]
    end
  end
)

| show | printTime