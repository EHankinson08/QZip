# Use QZip when…

Where QZip helps most, where it helps a little, and where another tool is the better choice. Every size and time below is a sha256-verified round trip recorded in this repository, and each section names its source file. Check them on your own machine with [REPRODUCE.md](../REPRODUCE.md).

**Default for everyday files: `qzip compress` (Quick, engine `qze -2`).** Reach for `--fast` when encode speed matters more than size, and `--classic` or `--max` only when you are archiving data you rarely reread.

Honest limits, up front:

- These are our runs, one machine per table, not a leaderboard result.
- Quick and 7-Zip ran with 8 threads; the zstd -3 and xz -6 rows are single-threaded (their `-T8` rows are in the README's everyday-settings table and below).
- zstd and brotli still decompress faster than Quick. On the 14-file mix, zstd -19 -T decoded at 862.8 MB/s vs Quick at 134.8 MB/s (`README.md`, Quick table).
- Some wins are thin (CPython vs 7z -9 is 18,317 B, 0.09%). Source tarballs can use 2.77 GB of RAM.
- **gzip -6 is not in the everyday result files**, so it is not compared here. `bench/reproduce.sh` now measures it.
- v1.2 further shrank some logs and `samba` on a different machine; those later sizes are called out separately and are not mixed into the everyday-settings table.

---

## CSVs

Quick applies a column transform and is the clearest win in the mix.

Three public tables, 182,143,293 B together, from `docs/everyday_pareto.jsonl` (Quick measured 25 Nov 2026 04:22 CST; rival everyday settings on the same machine earlier that night, 24 Nov 2026). Every row `roundtrip: ok`.

| file | input | Quick | zstd -3 | xz -6 | 7z -5 (7-Zip default) |
|---|---:|---:|---:|---:|---:|
| youth.csv | 55,547,651 | **1,740,984 · 1.71 s** | 6,016,617 · 0.14 s | 3,909,692 · 18.13 s | 4,983,602 · 9.48 s |
| TRI_By_Name_1987_2014.csv | 68,403,261 | **6,040,734 · 2.83 s** | 14,806,623 · 0.27 s | 7,918,732 · 28.63 s | 8,365,529 · 18.42 s |
| Panel_2000_2022.csv | 58,192,381 | **10,756,456 · 2.43 s** | 16,932,418 · 0.27 s | 13,044,616 · 38.29 s | 13,005,059 · 30.88 s |
| **three CSVs together** | **182,143,293** | **18,538,174 · 6.97 s** | **37,755,658 · 0.68 s** | **24,873,040 · 85.05 s** | **26,354,190 · 58.78 s** |

Together, Quick is 50.9% smaller than zstd -3, 25.5% smaller than xz -6, and 29.7% smaller than 7z -5. The trade-off is encode speed against zstd -3 (about 0.68 s vs 6.97 s for the three files). Against xz -6 and 7z -5, Quick is both smaller and faster.

youth.csv is the headline case: 71.1% smaller than zstd -3 (1,740,984 vs 6,016,617) and 55.5% smaller than xz -6.

If you want still smaller CSVs and can wait, Classic (`--classic`) on the same youth file is 1,435,856 B in 10.1 s, 20.2% smaller than mcm 0.84 -x11 (`README.md` Classic table; `bench/LAUNCH_FACTS.md`). That engine compresses and decompresses at about 2 MB/s and uses several GB of RAM, so it is an archive mode, not an everyday one.

---

## Logs

Quick routes system logs through a field/column transform. Same source as the CSV table: `docs/everyday_pareto.jsonl`, v1.1 Quick, 14-file mix machine.

| file | input | Quick | zstd -3 | xz -6 | 7z -5 |
|---|---:|---:|---:|---:|---:|
| ssh.log | 73,417,506 | **868,404 · 0.50 s** | 5,115,342 · 0.10 s | 3,506,216 · 14.75 s | 3,932,570 · 4.66 s |
| openstack.log | 40,506,365 | **1,966,506 · 0.57 s** | 3,219,876 · 0.07 s | 2,513,240 · 7.35 s | 2,726,960 · 3.13 s |
| healthapp.log | 23,529,930 | **1,248,636 · 1.21 s** | 2,351,929 · 0.07 s | 1,490,132 · 6.90 s | 1,754,014 · 2.32 s |
| **three logs together** | **137,453,801** | **4,083,546 · 2.28 s** | **10,687,147 · 0.24 s** | **7,509,588 · 28.99 s** | **8,413,544 · 10.11 s** |

Together, Quick is 61.8% smaller than zstd -3, 45.6% smaller than xz -6, and 51.5% smaller than 7z -5. ssh.log alone is 83.0% smaller than zstd -3 (868,404 vs 5,115,342).

v1.2, measured on a different machine (Intel Core i9-14900KF, 26 Nov 2026, America/Denver), shrank two of these further against *strong* settings, and is not mixed into the table above: HealthApp.log 412,746 B vs xz -9e 1,238,780 B; SSH.log 825,932 B vs xz -9e 2,334,756 B (`README.md`, Silesia and Loghub section). Ten Loghub files together: Quick 7,376,662 B vs xz -9e 14,443,644 B (48.9% smaller). That v1.2 set does not include zstd -3, xz -6, 7z -5 or gzip -6.

---

## Mixed source trees

Quick can beat 7-Zip on source tarballs, but the margin is small and the RAM cost is real. Figures from the same `docs/everyday_pareto.jsonl` rows.

| file | input | Quick | zstd -3 | xz -6 | 7z -5 | 7z -9 |
|---|---:|---:|---:|---:|---:|---:|
| cpython-3.12.7.tar | 105,717,760 | **19,965,372 · 11.89 s** | 26,447,328 · 0.39 s | 20,597,224 · 32.51 s | 20,577,578 · 19.62 s | 19,983,689 · 31.75 s |
| mixed_pystdlib.tar | 26,583,040 | **5,360,713 · 4.84 s** | 7,585,222 · 0.15 s | 5,583,156 · 8.60 s | 5,460,528 · 4.56 s | 5,383,198 · 5.97 s |

CPython is 24.5% smaller than zstd -3, 3.1% smaller than xz -6, 3.0% smaller than 7z -5, and only 18,317 B (0.09%) smaller than 7z -9, at 11.89 s vs 31.75 s. Peak RAM for that file is 2,771.4 MB (`comp_rss_MB` in the jsonl; also `README.md` honest caveats).

On `mixed_pystdlib.tar`, Quick is smaller than 7z -5 (5,360,713 vs 5,460,528) but slightly slower (4.84 s vs 4.56 s). Use Quick here when size matters; do not expect a large ratio jump over 7-Zip.

v1.2 packs the full 12-file Silesia corpus, including source-tree members, as `silesia.tar` at 42,678,988 B in 11.75 s vs xz -9e 48,419,296 B and 7z -mx9 48,688,397 B in 33.91 s (`README.md`). That comparison is strong settings only, on the i9-14900KF, and is a separate test from the 14-file mix.

---

## SQLite dumps

Quick groups SQLite pages by type, then uses LZMA. Same jsonl source, file `northwind.db` (24,702,976 B):

| codec | size | compress time |
|---|---:|---:|
| **Quick** | **5,297,382** | **0.70 s** |
| zstd -3 | 10,351,360 | 0.12 s |
| xz -6 | 5,552,396 | 8.03 s |
| 7z -5 | 5,545,581 | 2.89 s |
| 7z -9 | 5,534,760 | 4.30 s |
| xz -9 | 5,533,856 | 8.45 s |

Quick is 48.8% smaller than zstd -3, and 4.5–4.6% smaller than xz -6 and 7z -5, at 0.70 s vs 8.03 s (xz -6) and 2.89 s (7z -5). This is a good everyday case: clearly smaller than default zstd, a modest but cheaper win over xz/7z.

---

## JSON

`gh_events.json` (GH Archive, 67,108,760 B; same jsonl): Quick 4,012,606 B in 1.34 s, zstd -3 6,688,330 B in 0.13 s, xz -6 4,656,412 B in 10.91 s, 7z -5 4,500,929 B in 6.42 s. Quick is 40.0% smaller than zstd -3 and 10.8% smaller than 7z -5.

---

## The 14-file mix, everyday vs strong settings

Same jsonl, 14 files, 718,751,754 B. Quick total 97,454,666 B in 41.03 s (17.5 MB/s), which matches the published v1.1 mix table in `README.md` and the opening of `docs/EVERYDAY.md`.

| codec | total size | vs Quick | compress time (sum of file times) |
|---|---:|---:|---:|
| **Quick (`qze -2`)** | **97,454,666** | — | **41.03 s** |
| 7z -9 | 110,222,916 | Quick 11.6% smaller | 253.56 s |
| xz -9 | 110,391,832 | 11.7% smaller | 363.64 s |
| 7z -5 (default) | 114,605,197 | 15.0% smaller | 181.50 s |
| xz -6 (xz default) | 113,473,496 | 14.1% smaller | 273.34 s |
| zstd -19 -T | 118,478,095 | 17.7% smaller | 215.68 s |
| zstd -3 (zstd default) | 159,298,197 | 38.8% smaller | 2.58 s |
| zstd -3 -T8 | 159,298,197 | 38.8% smaller | 0.94 s |
| Fast (`qze -1`) | 144,464,120 | Fast is 9.3% smaller than zstd -3 | 1.84 s |

zstd -3 is much faster to encode (2.58 s vs 41.03 s for the mix). Quick’s job is the size/speed region above xz and 7-Zip, not the “finish in a second” region. For that, use `--fast` or zstd.

`--fast` on this mix is 144,464,120 B vs zstd -3 at 159,298,197 B (9.3% smaller). Summed encode time is 1.84 s vs 2.58 s for single-thread zstd -3, but zstd -3 -T (same size as zstd -3, 8 threads) is 0.94 s, so Fast is not a strict speed win against threaded zstd. `docs/EVERYDAY.md` reports the same Fast size (144.46 MB) and makes the same point.

Published v1.1 mix speeds in `README.md` (17.5 MB/s compress, 134.8 MB/s decompress for Quick) are the official write-up of these Quick rows.

---

## When to use which mode

- **Quick (`qzip compress`)** — CSVs, logs, JSON, SQLite, and mixed folders where you want a smaller file than xz -6 / 7z -5 / zstd -3 and can spend tens of MB/s rather than hundreds. This is the default.
- **Fast (`--fast`)** — the same file types, when encode speed is the priority and a ~9% size win over zstd -3 on the mix is enough.
- **Classic (`--classic`)** — Wikipedia-scale text and CSVs you will store and rarely reread. Smaller than Quick on those (youth 1,435,856 vs 1,740,984 B) but ~2 MB/s and ~6 GB RAM on enwik8 (`README.md` Classic table).
- **`--max`** — only when you want QZip’s own x18 / qzs codecs. Sometimes smaller, 3–15× slower (`README.md`, `bench/LAUNCH_FACTS.md`).
- **`--deep`** — placeholder; on the 14-file mix it was dominated by Quick (`docs/EVERYDAY.md`).

---

## When not to use QZip

- **You need the fastest compress or decompress.** zstd -3 -T encoded the 14-file mix in 0.94 s (764.6 MB/s) and zstd -19 -T decompressed it at 862.8 MB/s. Quick is 41 s / 17.5 MB/s encode and 134.8 MB/s decode (`docs/everyday_pareto.jsonl`, `README.md`).
- **Already-compressed formats.** Ordinary JPEG/PNG/photos are not a lossless win (`docs/USAGE.md`). paper.pdf in the mix is only 124 B smaller than brotli -11 (1,029,021 vs 1,029,145) and 5,895 B smaller than xz -6 (`docs/everyday_pareto.jsonl`, `README.md` caveats).
- **You need a world-record text ratio.** Classic enwik9 is 136,854,237 B, 1.24% smaller than mcm -x11, and well behind cmix/nncp-class compressors (`README.md`, `bench/LAUNCH_FACTS.md`).
- **RAM on large source tarballs is tight.** CPython Quick peaked at 2,771.4 MB.
- **Interoperability.** Recipients need QZip to decompress `.qz` / QZE1. v1.2.0 can read v1.1.0 files; v1.1.0 cannot read every v1.2.0 stream (`README.md`).

NIfTI medical volumes are a separate, strong case for `qzm` (20 volumes: 56.6 MB vs gzip -9 109.6 MB and xz -9 67.6 MB; `README.md` Medical imaging). That comparison uses gzip -9, not gzip -6.

---

## Sources

- `docs/everyday_pareto.jsonl` — per-file sizes, times, RAM, host, timestamps, `roundtrip: ok`. Everyday-settings columns and the 14-file totals in this guide are summed from those rows; `python3 bench/everyday/everyday_settings.py` prints the same totals. Quick (`qzip-balanced`) timestamps: 2026-11-25T04:22:20-0600 through 04:23:07-0600. Rival everyday settings: 2026-11-24 evening on the same host, except `7z-9` / some `zstd-19-T` remasures later that night into 25 Nov.
- `README.md` — official v1.1 mix table (strong settings), v1.2 Silesia/Loghub table, Classic table, medical table, honest caveats.
- `docs/EVERYDAY.md` — published mix commentary, Fast vs zstd -3, recommended modes.
- `docs/USAGE.md` — “When not to use QZip” (images).
- `bench/LAUNCH_FACTS.md` — Classic CSV vs mcm percentages; “not a record” caveat.

Method notes already in those files: Linux x86-64 VM, 8 threads, `nice 19` + `ionice -c3` for the 14-file mix (24–25 Nov 2026, America/Chicago); i9-14900KF for v1.2 Silesia/Loghub and Classic (America/Denver or as stated in the README). MB = 10^6 bytes. 7z -5 is 7-Zip’s default `-mx=5`. xz default is -6. zstd default is -3.
