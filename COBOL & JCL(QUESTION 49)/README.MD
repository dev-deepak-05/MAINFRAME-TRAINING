# PS-49: CDR Ingestion, Cleaning & Dedup (COBOL + JCL)

A mainframe batch job that cleans a file of telecom Call Detail Records (CDRs). It removes duplicate records, validates each one, and splits the result into a **clean file** and an **error file** with reason codes.

Built and run on IBM Z Xplore (z/OS) using the Mocha TN3270 emulator and ISPF.

## Tech used

| Area | Details |
|---|---|
| Language | Enterprise COBOL (`TELPGM49`) |
| Job control | JCL with the `IGYWCL` compile-and-link procedure |
| Utilities | `IEFBR14` (cleanup), DFSORT (`SORT` with `SUM FIELDS=NONE`) |
| Data | Sequential (PS) datasets, fixed block (`FB`) records |
| Tools | Mocha TN3270, ISPF, SDSF, Zowe Explorer, Git |

## How the job flows

```
CDR.RAW.PS --> [DFSORT: sort on CDR ID, drop duplicates] --> CDR.DEDUP.PS
                                                                  |
                                                                  v
                                                  [TELPGM49: validate each CDR]
                                                       |                |
                                                       v                v
                                                 CDR.VAL.PS        CDR.ERR.PS
                                                 (clean, 150)     (rejects, 120)
```

## Datasets

`<HLQ>` stands for the TSO user ID.

| Role | Dataset | Format | DD name |
|---|---|---|---|
| Raw input | `<HLQ>.TEL.CDR.RAW.PS` | FB, 150 | |
| Deduplicated work file | `<HLQ>.TEL.CDR.DEDUP.PS` | FB, 150 | `INCDR` (program input) |
| Clean output | `<HLQ>.TEL.CDR.VAL.PS` | FB, 150 | `OUTVAL` |
| Error output | `<HLQ>.TEL.CDR.ERR.PS` | FB, 120 | `OUTERR` |
| Copybook library | `<HLQ>.TEL.COPYLIB` | FB, 80 | |

## Record layout (150 bytes)

| Field | Columns | Length | Picture |
|---|---|---|---|
| CDR ID (unique) | 1-12 | 12 | `X(12)` |
| MSISDN (phone number) | 13-22 | 10 | `X(10)` |
| Service type | 23-27 | 5 | `X(05)` |
| Cell tower ID | 28-35 | 8 | `X(08)` |
| Start time (`YYYYMMDDHHMMSS`) | 36-49 | 14 | `X(14)` |
| End time (`YYYYMMDDHHMMSS`) | 50-63 | 14 | `X(14)` |
| Duration / volume | 64-71 | 8 | `S9(07)`, sign leading separate |
| Called number | 72-81 | 10 | `X(10)` |
| Filler | 82-150 | 69 | `X(69)` |

Error record (120 bytes): error code (1-4), reason text (5-34), CDR ID (35-46), MSISDN (47-56), filler (57-120).

## Validation rules and error codes

The first rule a record fails decides its error code.

| Code | Rule | Reason text |
|---|---|---|
| `E001` | MSISDN must be 10 numeric digits | `INVALID MSISDN` |
| `E002` | Service type must be `VOICE`, `SMS` or `DATA` | `INVALID SERVICE TYPE` |
| `E003` | Cell tower ID must not be blank | `BLANK CELL TOWER ID` |
| `E004` | End time must not be earlier than start time | `END TIME BEFORE START TIME` |
| `E005` | Duration / volume must be numeric and not negative | `NEGATIVE DURATION` / `INVALID DURATION` |

Every file operation checks `FILE STATUS`. At the end the program prints the counts of records read, Voice, SMS, Data and rejected CDRs to `SYSOUT`.

## Repository structure

```
cobol/TELPGM49.cbl       COBOL program
copybooks/CDRIN.cpy      input record layout
copybooks/CDRERR.cpy     error record layout
jcl/TELCOMP.jcl          compile and link-edit job
jcl/TELRUN.jcl           3-step run job
data/CDR.RAW.txt         test input records
README.md
```

## JCL jobs

**`TELCOMP`** compiles and link-edits the program with `IGYWCL`. The `COBOL.SYSLIB` DD points to the copybook library, and the load module is stored in the load library.

**`TELRUN`** has three steps:

| Step | Program | What it does |
|---|---|---|
| `CLEANUP` | `IEFBR14` | Deletes the previous clean and error files so the job can be rerun |
| `DEDUP` | `SORT` | Sorts on the CDR ID (columns 1-12) and drops repeats with `SUM FIELDS=NONE` |
| `EXECPGM` | `TELPGM49` | Validates the deduplicated file, skipped unless `DEDUP` ends with return code 0 |

## How to run

1. Allocate the datasets above and load the raw records into `CDR.RAW.PS`.
2. Save the copybooks in the copybook library and the program in an 80-byte source library.
3. Submit `TELCOMP` and check for return code 0000 or 0004.
4. Submit `TELRUN` and check that all steps end with return code 0000.
5. Browse the clean file, the error file and the `SYSOUT` of the `EXECPGM` step.

## Test results

| Measure | Result |
|---|---|
| Raw records | 23 |
| Duplicates removed by DFSORT | 3 |
| Records read by the program | 20 |
| Valid (Voice 5, SMS 5, Data 4) | 14 |
| Rejected | 6 |
| Reconciliation | Read 20 = Valid 14 + Rejected 6 |

The test data covers duplicate CDR IDs, a bad phone number, an invalid service type, a blank tower ID, an end time before the start time, and a negative duration.

## What I learned

- A COBOL compiler needs its source in a dataset with a record length of 80, otherwise the step ends with `S013` (`IEC141I 013-20`).
- Statements must start in column 12 or later (Area B). A statement in column 11 gives `IGYPS0009-E`.
- `COPY` members need a `SYSLIB` DD in the compile step.
- `DISP=(MOD,DELETE,DELETE)` with `IEFBR14` makes output files safe to recreate on every run.
- `SUM FIELDS=NONE` in DFSORT removes records with a repeated sort key and keeps the first one.
- Time values stored as `YYYYMMDDHHMMSS` text can be compared directly.
- Always log off properly (`F3` out of ISPF, then `LOGOFF`) to avoid the "already logged on" error.
