# Bloodground

Five standalone command-line programs written in [Blood](https://github.com/anomalyco/blood). Each package has its own tests and uses only the Blood standard library. The Markdown indexer also calls Git.

| Program | What it does |
| --- | --- |
| [Graph audit](blood-graph-audit) | Check whether combining graph states hides a violation. Print a path to the states that disagree. |
| [Speaker diff](blood-speaker-diff) | Match speaker names across two RTTM files and show when the labels disagree. |
| [Research index](blood-research-index) | Check the layout of a Git repository of notes and generate a Markdown index. |
| [Zeckendorf solver](blood-zeckendorf/solver) | Find the winning moves in the ordered Zeckendorf game and save a certificate. |
| [Zeckendorf checker](blood-zeckendorf/checker) | Verify every position in a certificate independently of the solver. |

## Try the solver and checker

Use Blood 0.0.19 with Clang 16 or later and LLD on your PATH. Run these commands from the repository root.

```sh
(cd blood-zeckendorf/solver && blood build --release -o zeckendorf)
(cd blood-zeckendorf/checker && blood build --release -o build/replay)
blood-zeckendorf/solver/zeckendorf solve 18 game18.bin
blood-zeckendorf/checker/build/replay 18 game18.bin
```

The solver requires a new output path. The checker should report a win for player two over 55,943 positions.

```text
verified n=18 winner=2 states=55943 losses=11467 openings=[]
```

See the [game definition](https://arxiv.org/abs/2508.20222v2) and [published results](https://doi.org/10.5281/zenodo.25250119).

## Test a package

Run the commands from the package directory so the tests can find their sample files.

```sh
cd blood-graph-audit
blood check
blood lint
blood test
```
