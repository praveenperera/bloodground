# speaker-diff

Compares two RTTM speaker label files. It finds the best match between their speaker names, then reports missed speech, false alarms, speaker confusion, the diarization error rate (DER) and every stretch of time where the files disagree. Written in Blood 0.0.19 with no dependencies.

## Build and run

Put `blood` 0.0.19, Clang 16+ and an `ld.lld` on `PATH`, then:

```sh
blood build -o speaker-diff
./speaker-diff fixtures/reference.rttm fixtures/hypothesis.rttm
./speaker-diff --json reference.rttm hypothesis.rttm
```

Rust's bundled LLD works for the native tests:

```sh
export PATH="$(rustc --print sysroot)/lib/rustlib/x86_64-unknown-linux-gnu/bin/gcc-ld:$PATH"
blood test && blood check && blood lint
```

Exit status is 0 when no time is in error, 1 when the files differ and 2 on bad input or usage. A failed run prints nothing to stdout. Files that differ only in speaker names agree.

## Recording IDs

One file can hold many recordings. Recordings with the same ID are compared. An ID found in only one file is an error, even when each file has a single recording, so nothing is paired by guesswork:

```sh
speaker-diff --map meeting_ref meeting_run7 ref.rttm hyp.rttm
speaker-diff --silent-hypothesis quiet_room ref.rttm hyp.rttm
speaker-diff --silent-reference quiet_room ref.rttm hyp.rttm
```

`--map REF_ID HYP_ID` says two IDs are the same recording and takes priority over equal names. RTTM can't list a recording with no speech, so `--silent-hypothesis` and `--silent-reference` say that a missing recording was silent. All three can be repeated.

## Scoring

- There is no collar, and overlapped speech counts once per speaker.
- While `R` reference and `H` hypothesis speakers talk, `max(0, R - H)` are missed, `max(0, H - R)` are false alarms, and `min(R, H)` minus the correctly matched pairs are confused.
- Each reference speaker maps to at most one hypothesis speaker. The mapping gives the largest total time together, found with the Hungarian algorithm. Speakers who never talk together stay unmatched. When several mappings tie, one is chosen the same way every time, whatever the line order.
- DER is missed + false alarm + confusion, divided by reference speech. Totals pool time over recordings, they don't average percentages. With no reference speech the DER is undefined, `null` in JSON.
- Times are whole nanoseconds from parsing to output, so interval edges are exact. Only the DER is rounded.
- One speaker's overlapping turns count once, and the report says how much time that was.

There is no support for scoring regions (UEM) or a collar.

## Input rules

`SPEAKER` lines need 8 to 10 fields. Blank lines, `;;` comments and other NIST record types are skipped. Any other line is an error with its file and line number. These are refused too:

- negative, exponent or non-numeric times, more than 9 significant decimals, or an end past 9,000,000 s
- `<NA>` as the recording ID or speaker label, and control characters
- one recording ID on two channels in one file. The channel is otherwise reported but not compared
- more than 1,000 speakers in one recording, or more than 1,000,000,000 s of speech in one file

A turn with zero duration adds no speech and no speaker.

## JSON

`--json` prints one object. `schema` is `speaker-diff/1`, and every `_ns` field is an exact integer in nanoseconds.

| Field | Meaning |
|---|---|
| `agrees` | true when no time is in error |
| `settings` | the collar and overlap rule used |
| `totals` | pooled `reference_speech_ns`, `hypothesis_speech_ns`, `correct_ns`, `missed_ns`, `false_alarm_ns`, `confusion_ns`, `error_ns`, `der` |
| `recordings[].reference_id`, `hypothesis_id` | the IDs compared, null for a side declared silent |
| `recordings[].reference_channel`, `hypothesis_channel` | the channel field of each file |
| `recordings[].reference_self_overlap_ns`, `hypothesis_self_overlap_ns` | time where a speaker's own turns overlapped |
| `recordings[].scores` | the same fields as `totals` |
| `recordings[].mapping` | `reference`, `hypothesis` and `overlap_ns` for each matched pair |
| `recordings[].unmapped_reference`, `unmapped_hypothesis` | speakers with no match |
| `recordings[].discrepancies` | `start_ns`, `end_ns`, who talks in each file, and how many speakers are `missed`, `false_alarm` and `confused` |

A discrepancy is the longest stretch where nobody starts or stops, so its counts hold throughout. During overlap the counts say how many speakers are wrong. They don't say which one was missed and which confused, since the scores don't define that.

## Worked example

The fixtures are synthetic. In `meeting`, alice maps to spk1 and bob to spk2:

| Time | Reference | Hypothesis | Error |
|---|---|---|---|
| 8 - 9 s | alice, bob | spk1 | 1 s missed |
| 9 - 10 s | alice, bob | spk2 | 1 s missed |
| 20 - 21 s | alice | silence | 1 s missed |
| 22 - 23 s | silence | spk1 | 1 s false alarm |
| 30 - 32 s | alice | spk2 | 2 s confused |

That is 6 s of error over 20 s of reference speech, a DER of 30%. In `call`, taking the longest overlap first would match A to X and get 5 s right. The best mapping is A to Y and B to X, which gets 8 s right and confuses 5 s of 13, or 38.4615%. Pooled, 11 s of 33 s is 33.3333%.
