# Writes one regression graph from its TLA+ definition in WarpSpec 0960518f1:
#   jq -nc --arg model ViewShared -f generate.jq > ViewShared.json
def edge($from; $to; $action): {from: $from, to: $to, action: $action};
def view_init_collapse:
  # state x * 3 + t; Init has x in 0..2, Next increments x and keeps tag
  ["a", "b", "c"] as $tags
  | {complete: true,
     states: [range(4) as $x | $tags[] | {name: "/\\ x = \($x)\n/\\ tag = \"\(.)\"", holds: (. != "c")}],
     init: [range(9)],
     edges: [range(9) | edge(.; . + 3; "Next")],
     reduction: {kind: "View", keys: [range(4) as $x | $tags[] | "\($x)"]}};
def view_shared:
  {complete: true,
   states: [range(17) | {name: "x = \(.)", holds: (. <= 1)}],
   init: [0],
   edges: [range(1; 17) | edge(0; .; "Next")],
   reduction: {kind: "View", keys: [range(17) | "\(. > 0)"]}};
def view_pressure:
  {complete: true,
   states: [range(1; 9) | {name: "x = \(.)", holds: true}],
   init: [range(8)],
   edges: [range(8) | edge(.; .; "Next")],
   reduction: {kind: "View", keys: [range(8) | "0"]}};
def sym_across:
  # state 0 is the empty set; state 3x + p - 2 holds the pair <<p, x>>
  def lift($images): [0] + [range(23) as $x | $images[] | 1 + 3 * $x + .];
  {complete: true,
   states: [{name: "s = {}", holds: true}]
     + [range(1; 24) as $x | ("a", "b", "c") | {name: "s = {<<\(.), \($x)>>}", holds: true}],
   init: [0],
   edges: [range(1; 70) | edge(0; .; "Put"), edge(.; 0; "Clear")],
   reduction: {kind: "Symmetry", generators: [lift([1, 0, 2]), lift([1, 2, 0])]}};
{ViewInitCollapse: view_init_collapse, ViewShared: view_shared,
 ViewPressure: view_pressure, SymAcross: sym_across}[$model]
