# Reproduce the QZip benchmarks

Every number in the README is a sha256-checked round trip measured on our machines. We would like to see them
re-run on other hardware and other data, including results where QZip loses. This page is the short path.

## One command

```bash
git clone https://github.com/EHankinson08/QZip.git && cd QZip
bash bench/reproduce.sh --smoke        # 10 seconds, no downloads: checks the kit and your tools
bash bench/reproduce.sh                # public corpus, everyday settings
bash bench/reproduce.sh --strong       # adds zstd -19 -T, xz -9, 7z -9, brotli -11 (brotli -11 is slow)
```

`bench/reproduce.sh`:

1. **Gets the engine.** It uses `$QZE_BIN` if set, else a local build (`make native`), else downloads the
   prebuilt `qze` for your OS/CPU from the GitHub release that matches `pyproject.toml` and checks it against that
   release's `SHA256SUMS`. No compiler needed on Linux x86-64/arm64, macOS Intel/Apple Silicon or Windows x64.
2. **Fetches the inputs** with `bench/reproduce/fetch.sh` and checks every file against
   [`bench/reproduce/SHA256SUMS`](bench/reproduce/SHA256SUMS). Groups (pick with `--groups "mix loghub silesia"`):

   | group | files | source |
   |---|---|---|
   | `mix` | 11 of the 14 files in the README's everyday mix | Loghub (SSH, OpenStack `openstack_normal2.log`, HealthApp), GH Archive 2024-01-15-15 (first 64 MiB at a line end), CPython v3.12.7 GitHub archive, enwik8, Silesia samba and mozilla, Northwind SQLite, arXiv 1706.03762v7 PDF |
   | `loghub` | the ten Loghub inputs of the v1.2 table | [Zenodo record 8196385](https://zenodo.org/records/8196385); archives checked against Zenodo's md5 |
   | `silesia` | the 12-file Silesia corpus | sun.aei.polsl.pl |

3. **Runs** QZip Quick (`qze -2`) and Fast (`qze -1`) against **zstd -3, gzip -6, xz -6, 7z -5 and brotli -5**
   (each tool's everyday setting), plus the strong settings with `--strong`. Each codec runs as its own process;
   it records size, compress and decompress wall time, peak RAM and a sha256 round-trip check. Missing tools are
   skipped with a note.
4. **Writes** `bench/reproduce/results/<groups>-<host>-<time>.jsonl` and a markdown table next to it, and prints
   totals per codec.

Install the reference tools first if you want them compared:

```bash
sudo apt install zstd xz-utils p7zip-full brotli gzip lz4     # Debian/Ubuntu
brew install zstd xz p7zip brotli lz4                         # macOS
```

Options: `--threads N` (default min(8, cores)), `--corpus DIR`, `--out DIR`. Disk: the full corpus is about
1.1 GB unpacked plus the downloads.

## What is not automatic

- **The three headline CSVs** (`youth.csv`, `TRI_By_Name_1987_2014.csv`, `Panel_2000_2022.csv`) are not downloaded
  by the kit. If you have them, put them in `bench/reproduce/corpus/csv/` (or set `QZIP_CSV_DIR`) and the kit
  checks their SHA-256 and includes them.
- **`mixed_pystdlib.tar`** (a tar of one machine's Python standard library) is not reproducible elsewhere and is
  left out.
- **`Hadoop.tar`** is rebuilt as a deterministic GNU tar of Loghub's `application_*` folders. Its bytes may differ
  from the tar in our v1.2 run, so compare QZip with the other tools on *your* run rather than with our table.
- **Classic and `--max`** (the context-mixing engines) are not in the kit: they need `make native` and several GB
  of RAM. `python3 bench/everyday/bench.py --codecs qzip-strong,...` runs them from a source build.

## Our reference numbers

- 14-file mix, everyday and strong settings: [`docs/everyday_pareto.jsonl`](docs/everyday_pareto.jsonl), summarised
  in the README and [`docs/USE-WHEN.md`](docs/USE-WHEN.md).
- Silesia and Loghub (v1.2, strong settings): the README's "Silesia and Loghub (v1.2)" section.

Expect different absolute speeds on different CPUs and thread counts. Sizes from `qze` do not depend on the
machine for a fixed `-T`; Quick's block split can change with `-T` (see [docs/EVERYDAY.md](docs/EVERYDAY.md)).

## Share your results

Open an issue with the **Benchmark result** template:
<https://github.com/EHankinson08/QZip/issues/new?template=benchmark_result.yml>. Attach the `.jsonl` and paste the
`.md` table. Results on your own data are just as useful as the public corpus, and so are losses.
