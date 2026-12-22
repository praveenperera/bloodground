# Blood graph audit

Check whether a view or symmetry reduction hides behavior in a small finite
transition graph. The input is one JSON file and the output is one JSON report.

## Run

You need Blood 0.0.19, Clang 16 or later and LLD on your PATH.

```sh
blood build -o blood-graph-audit
./blood-graph-audit fixtures/view.json
./blood-graph-audit fixtures/view.json --cap 2
./blood-graph-audit - < fixtures/view.json
```

| Exit | `status` | Meaning |
| ---: | --- | --- |
| 0 | `SoundWithinBound` | Reachable members of every class behave alike in this graph |
| 1 | `Unsafe` | Some reachable members of one class differ |
| 2 | none | Bad arguments, unreadable or invalid input, or a report that could not be written |
| 3 | `Incomplete` | Part of the graph is missing, so neither answer is given |

Exit 2 prints a reason on standard error. Exit 0 means that the reduction is
sound, not that the invariant holds. Read `full_search` for the invariant.

## Input

```json
{
  "complete": true,
  "states": [
    {"name": "start", "holds": true},
    {"name": "x = 1", "holds": true},
    {"name": "x = 2", "holds": false}
  ],
  "init": [0],
  "edges": [
    {"from": 0, "to": 1, "action": "Next"},
    {"from": 0, "to": 2, "action": "Next"}
  ],
  "reduction": {"kind": "View", "keys": ["zero", "positive", "positive"]}
}
```

- State numbers are zero-based positions in `states`. Names must be unique and
  nonempty. `holds` says whether the one invariant is true in that state.
- `complete` is your claim that every initial state and transition is listed.
  The tool cannot check it.
- Label every edge with an `action`, or none of them.
- A view gives one key per state. States with equal keys share a class.
- A symmetry is `{"kind": "Symmetry", "generators": [[0, 2, 1]]}`. Each generator
  lists the image of every state, so this one swaps states 1 and 2. States
  linked by any chain of generators share a class.

Unknown, missing and repeated fields are refused.

## Report

The search is breadth first from every initial state and takes lower state
numbers first. Paths in `full_search`, `reached_search` and findings are therefore
shortest paths.

- `reached` and `classes` count the reachable states and their classes.
- `full_search` gives the invariant verdict over all reachable states, with a
  shortest path to a violation.
- `reduced_search` gives the verdict of a checker that keeps only the first
  state it finds in each class. Its path can be longer than the shortest one,
  because that checker drops states.
- `hidden_violation` is true when the full search finds a violation and the
  reduced search passes. It depends on the search order, so an `Unsafe` report
  with `false` here can still hide the violation in another order.
- `findings` compares each reachable state with the lowest numbered reachable
  state in its class. Each finding has shortest paths to both states and at least
  one reason. `Invariant`, `Deadlock`, `Successors` (the classes reached),
  `EnabledActions`, or `ActionTargets` (the classes reached by each action, when
  the two sets before it agree). `class` is the name of the first listed state in
  the class, which can be unreachable.

An `Incomplete` report has `input_complete`, `cap_hit`, `reached_search` and
`confirmed_findings` instead. `Holds` there covers only the states reached.
Confirmed findings remain true whatever is missing. With `"complete": false`,
only invariant differences qualify, because an unlisted edge could remove any
other difference.

## Limits

- The answer covers only the graph and observations in the file. It does not
  cover fairness, liveness, several invariants or unbounded models.
- There is no TLA+ parser. Translate the model to JSON first.
- The report repeats both paths in every finding. Many findings on long paths
  make a large report.

## Tests

Run these from this directory, because some tests read `fixtures/`.

```sh
blood test
blood check
blood lint
```

One test runs all 143,360 three-state systems (every edge set, initial set,
invariant and view) in both state orders and compares them with a separate oracle.

[generate.jq](fixtures/generate.jq) writes the four WarpSpec regression graphs
from [these public TLA+ models](https://github.com/praveenperera/warpspec/tree/0960518f1874e94e4c4867c5692016b6e60788ae).

| Fixture | States | Classes | Result |
| --- | ---: | ---: | --- |
| ViewInitCollapse | 12 | 4 | Unsafe, 4 invariant findings, violation hidden |
| ViewShared | 17 | 2 | Unsafe, 15 invariant findings, violation hidden |
| ViewPressure (N = 8) | 8 | 1 | SoundWithinBound |
| SymAcross | 70 | 24 | SoundWithinBound, `Incomplete` with a cap of 69 |
| view | 3 | 2 | Unsafe, 1 invariant finding, violation hidden |
