# Ordered Zeckendorf solver in Blood

This tool finds the winner and every winning first move of the ordered Zeckendorf game, and can save the full table of results as a certificate. It is a separate implementation in [Blood](https://github.com/anomalyco/blood) with no Rust, C or foreign calls.

The game starts from a row of N ones. A move changes one adjacent pair, and a player who cannot move loses. Opening `i` merges the ones at positions `i` and `i + 1`, counted from one.

## Build

You need Blood 0.0.19, Clang 16 or later and LLD.

```sh
blood test
blood check
blood lint
blood build -o ./zeckendorf
```

If a build or a native test cannot find LLD, put the one from your Rust toolchain on the path.

```sh
export PATH="$(rustc --print sysroot)/lib/rustlib/x86_64-unknown-linux-gnu/bin/gcc-ld:$PATH"
```

## Use

```sh
./zeckendorf size 26
./zeckendorf solve 26
./zeckendorf solve 26 game26.bin
./zeckendorf solve --serial 26
./zeckendorf replies 26 game26.bin
```

- `size N` prints the number of positions, the bytes the two largest neighboring rows take and the certificate size. It solves nothing. Run it first, because memory is the real limit. Allow up to about 100 MB more than the two rows, since the allocator keeps some freed memory for reuse.
- `solve N [new-file]` prints the winner, the losing positions and the winning openings. With a path it also writes the certificate. It never replaces an existing file, and it removes its own file if solving or writing fails. If the process is killed or stops on an internal check, delete the partial file yourself.
- `--serial` uses one thread. Otherwise rows with at least 2,000,000 positions are spread over the CPU. Set `BLOOD_THREADS` to limit the threads. Both ways give the same bytes.
- `replies N file` explains the openings from the last three rows. It checks the file length and that those rows agree with each other, but not the rest, so run it only on a certificate you have verified.

N is 1 to 54 for `size` and `solve`, and 3 to 54 for `replies`. A composition of 55 could use the part 55, which the part table leaves out. The exit status is 0 on success, 1 when a run fails and 2 for bad arguments.

At 26 player one wins with openings 2 and 7. The certificate is 1,164,592 bytes with SHA-256 `d4ab51984b29e5a989ee1a4e3393ae7ad944d1bf796e83e5ce6b66d78343ac45`.

## Certificate format

There is no header, so the reader must know N. The file holds one row for each length from 1 through N. A row lists every composition of N into that many Fibonacci numbers in ascending lexicographic order. A set bit means the player to move loses. Rank zero is the low bit of the row's first byte. Zero bits pad each row to a multiple of 64, and an empty row takes no bytes.

## How it works

Every move either shortens the word or keeps its length and lowers its rank. So the solver labels rows from the shortest up and keeps only two in memory. Small blocks of words that share a prefix are labeled together from a bit table. For the parallel run, prefixes are grouped into waves that depend only on earlier waves.

After each row the solver checks up to 1,024 evenly spaced positions with separate code that builds and ranks each move as a plain list. The `sampled` count in the output is the number of positions checked this way. This is not a full check of the certificate. The tests run the same check on every position up to size 16. For a full check use the [independent checker](../checker).
