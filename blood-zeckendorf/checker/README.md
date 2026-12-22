# Zeckendorf replay checker

`replay N FILE` checks a complete certificate for the ordered Zeckendorf game of weight `N`. It is written in Blood and shares no code with the programs that make certificates. It works out every legal move itself, checks every label and all padding, and then reports the winner, the number of losing positions and the winning first moves.

```console
$ build/replay 26 game26.bin
verified n=26 winner=1 states=9315811 losses=1540376 openings=[2, 7]
```


| Exit | Meaning |
| --- | --- |
| 0 | The file is the certificate of `N`. The report is on standard output |
| 1 | The file was rejected or could not be read. The reason is on standard error |
| 2 | The command line is wrong. `N` must be from 1 to 54 |

## Build and test

Use Blood 0.0.19 with Clang 16 or newer and LLD on `PATH`. Run these from this directory, because one test reads `fixtures/18.bin`.

```sh
blood test
blood check
blood lint
blood build --release -o build/replay
```

The tests cover a certificate of 4 worked out by hand, a slow reference solver for weights 1 to 10, every single-bit change to the certificates of 1 to 8, wrong sizes and the Rust certificate of 18.

## Format

The file has no header. It has one row for each length from 1 to `N`. A row lists all words of Fibonacci parts 1, 2, 3, 5, 8, ... with that length and total `N`, in ascending lexicographic order. Each word has one bit, starting at the low bit of the first byte, and a set bit means that the player to move loses. Zero bits pad each row to a multiple of 64. A row with no words takes no bytes, and nothing follows the last row.

## Rules

A move acts on two neighbours `a`, `b`:

- If `a > b`, they trade places.
- Otherwise, if `a + b` is a part, they merge into it.
- Otherwise, if `a = b`, they become `a + b - c`, `c`, where `c` is the next part after `a`.
- Otherwise there is no move.

A player who cannot move loses. A decreasing pair can only trade places, even when its sum is a part.

## How it checks

The file size must be exactly right before any row is read. The checker then steps through each row in order and tries the moves of each word until one reaches a loss. A word must be marked as a loss exactly when no move does. Every game ends, so only one labelling passes. Running sums give the rank of each result without rebuilding the word, and the program stops if those sums ever disagree with the position in the row.

A file that passes is correct as far as this program and compiler are. This is a computational check, not a formal proof.

## Limits

- It uses one thread.
- It holds two neighbouring rows in memory: 2.39 GB at 40 and 15.87 GB at 43.
- It accepts regular files only. It refuses pipes and directories.
- Do not change the file during a check. A change in length is caught, but a change to a row that was already read is not.
