# blood-research-index

Build a Markdown catalog of topics in a Git repository. Each topic needs a README.md with a title, status, update date and summary.

## Use

Run it from any directory inside the repository to index:

```sh
blood-research-index            # same as --check
blood-research-index --check    # report broken rules and a stale INDEX.md
blood-research-index --write    # regenerate INDEX.md, then check
```

Problems and the final count go to stderr. The exit status is 0 when clean, 1 for problems or a failed run, and 2 for bad arguments. It needs `git` on `PATH`, which it uses to find the root and list tracked files. `--check` writes nothing.

## Build and test

Needs Blood 0.0.19 and Clang 16 or later. Native tests also need LLD on `PATH`.

```sh
blood check && blood lint
blood test                      # add --engine native to run compiled tests
blood build -o bin/blood-research-index
```


Lowercasing, digits and whitespace follow Python rather than Blood's standard library. The tables in `src/python_tables.blood` come from Python 3.14 (Unicode 16). Another Python version can differ for characters added to Unicode since. To rebuild them:

```sh
scripts/gen-python-tables.py > src/python_tables.blood
```

## Layout

- `src/main.blood`: arguments, the run and its report
- `src/repo.blood`: Git and file access
- `src/topic.blood`: README headers and which topics count
- `src/layout.blood`: the layout rules and their messages
- `src/render.blood`: `INDEX.md`
- `src/python_text.blood`: Python's text rules

## Example topic

In a Git repository of notes, create and stage a file such as `math/sequences/README.md` with this content.

```markdown
# Sequences

Status: active · Updated: 2026-01-02

Compare two ways to generate Fibonacci numbers.
```

Run `blood-research-index --write` in that repository. The indexer reads tracked files and replaces the root `INDEX.md`. It accepts active, finished, superseded and archived topics. It checks for a 512 KiB file limit and allows Markdown, CSV, TSV, text, JSON and HTML inside topics.

The generated character tables use [Unicode data](UNICODE-LICENSE.txt).
