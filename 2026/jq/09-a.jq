#!/bin/sh
# \
exec jq -n -R -f "$0" "$@"

[ inputs / "" ] |
[ to_entries[]  | .key as $i |                .value     |
  to_entries[]  | .key as $j | {"\([$i,$j])": .value } ] | add |

{ C: ., S: with_entries(select(.value == ".")) } |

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
) |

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

show | printTime