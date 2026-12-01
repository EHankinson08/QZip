# QZip Deep 1.0: enwik9 result for the Large Text Compression Benchmark

**enwik9 → 88,966,086 bytes** as a self-extracting `archive9` (decoder, weights
and dictionary included, so the decompressor counts as 0 bytes). Decompression
was checked by `cmp` and SHA-256 against the original enwik9.

That is **17,038 bytes smaller** than ex-girlfriend 2.0 (88,983,124 bytes), the
current LTCB #1.

## What this is, and what it is not

QZip Deep 1.0 is **ex-girlfriend 2.0 with a smaller decoder stub**. The
compressed format and the model are unchanged:

| Part of archive9 | ex-girlfriend 2.0 (official) | QZip Deep 1.0 |
|---|---:|---:|
| Compressed payload (weights container + data + trailer) | 88,784,547 | 88,784,547 (byte-for-byte identical) |
| Decoder stub (self-extracting executable) | 198,577 | 181,539 |
| **Total archive9** | **88,983,124** | **88,966,086** |

The last 88,784,547 bytes of both archives were compared with `cmp` and are
identical. The whole 17,038-byte difference is in the decoder stub:

* about **16,767 bytes** come from the patch in this directory. Built with the
  same toolchain, the unmodified ex-girlfriend 2.0 stub is 198,306 bytes and the
  patched stub is 181,539 bytes;
* the other **271 bytes** come from the toolchain. Our clang build of
  unmodified ex-girlfriend 2.0 produces a 198,306-byte stub, while the
  official binary's stub is 198,577 bytes.

The patch (`s3_slim_v2_vs_egf2.patch`, 3 files, +67 / −407 lines) changes
`src/cmx_meas.h`, `src/predictor.cpp` and `src/runner.cpp`. It turns
research-time tuning switches into compile-time constants, which lets the
compiler drop the code behind them, and it removes measurement and research
code paths and writes that the decoder never uses. It does not change any
prediction, so the compressed output is unchanged.

This is a straightforward engineering reduction of someone else's excellent
compressor, not a new model. Ryan Landay, Marcus Wölk, Byron Knoll and the
earlier authors listed below did all of the compression work.

## Credits and license

* **ex-girlfriend 2.0** by Ryan Landay: <https://github.com/rlanday/ex-girlfriend>
* **cmix-neif 2.0** by Marcus Wölk, on which ex-girlfriend is based
* **cmix** by Byron Knoll: <https://github.com/byronknoll/cmix>
* and the authors of the components those projects credit (paq8, phda9/STARLIT preprocessing, PPMd, LSTM mixer and others). See the ex-girlfriend source tree for the full notices.

ex-girlfriend 2.0 is licensed under the GNU General Public License v3.0, so
this derived work is too. The full license text is in [`LICENSE`](LICENSE).
The corresponding source is the ex-girlfriend 2.0 source tarball plus
`s3_slim_v2_vs_egf2.patch`.

## Files

Release <https://github.com/EHankinson08/QZip/releases/tag/qzip-deep-v1.0>:

| File | Bytes | SHA-256 |
|---|---:|---|
| `archive9` | 88,966,086 | `7d139ed6314a6bfcb581e1740b0bd03daf6401e0115c2f11be7e593a3f27327d` |
| `comp9_S3` (compressor) | 4,039,889 | `ae83ebb988a87d22a1a6f6a1ff6c33d86b8416f2f3fb9d4f94cb80ada2145b39` |
| `s3_slim_v2_vs_egf2.patch` | text | `357266242247c687d12d999c39e2d10c42329e2e47b064c393e8129d9d846881` |
| `SHA256SUMS` | text | (also lists enwik9 and the ex-girlfriend 2.0 source tarball) |

Reference hashes:
* enwik9: `159b85351e5f76e60cbe32e04c677847a9ecba3adc79addab6f4c6c7aa3744bc` (1,000,000,000 bytes)
* `ex-girlfriend-2.0-source.tar.gz` (ex-girlfriend v2.0 release): `ef635459bba7a19b9582266d4b5a20451798891aa631a5e78b388fe93b1aedfa`
* official ex-girlfriend 2.0 `archive9`: `0b65bc79917f84b78f4974a2dc94d4d4c3fc6c0c53234bdcb6c282db802635a3`

## Decode

You need x86-64 Linux with AVX2/FMA, at least 32 GiB of RAM (peak resident set
is about 24.3 GiB) and about 30 GB of free disk. Decoding uses one core and
took about 54 hours on our machine. In a new, empty, writable directory:

```sh
echo "7d139ed6314a6bfcb581e1740b0bd03daf6401e0115c2f11be7e593a3f27327d  archive9" | sha256sum -c -
chmod +x archive9
./archive9            # no arguments; writes enwik9_uncompressed
echo "159b85351e5f76e60cbe32e04c677847a9ecba3adc79addab6f4c6c7aa3744bc  enwik9_uncompressed" | sha256sum -c -
cmp /absolute/path/to/enwik9 enwik9_uncompressed
```

## Encode

The compressor takes no arguments. Put `comp9_S3` and the original file, named
`enwik9`, in a new directory and run it there:

```sh
chmod +x comp9_S3
ln -s /absolute/path/to/enwik9 enwik9
./comp9_S3            # writes archive9 (88,966,086 bytes)
```

`run_cert.sh` is the exact script used for the certification run below
(encode, decode in a fresh directory, then `cmp` and SHA-256). It reads its
paths from environment variables:

```sh
ORIG=/absolute/path/to/enwik9 COMP9=/absolute/path/to/comp9_S3 CERT_DIR=$PWD/cert CERT_CORE=7 ./run_cert.sh
```

## Build the compressor from source

```sh
tar -xzf ex-girlfriend-2.0-source.tar.gz        # from the ex-girlfriend v2.0 release
cd ex-girlfriend-2.0
patch -p1 < /path/to/s3_slim_v2_vs_egf2.patch   # zero-context diff; with git use: git apply --unidiff-zero
cd ..
mkdir build-qzip-deep && cd build-qzip-deep
bash ../ex-girlfriend-2.0/build.sh                 # unchanged ex-girlfriend build script; produces comp9
```

`comp9_S3` was built with **clang/LLVM 18.1.8 (Debian) and GCC 14 support
files** on x86-64 Debian. This is not the Ubuntu clang 18.1.3 toolchain that
ex-girlfriend uses for its byte-identical builds, so a rebuild with another
toolchain gives a working `comp9` that is not byte-identical, and its stub size
can differ by a few hundred bytes (the 271-byte difference above is that effect).
The compressed payload does not depend on the toolchain.

## Certification run

| | Compression | Fresh-directory decompression |
|---|---:|---:|
| Wall time | 202,302 s (56.2 h) | 195,626 s (54.3 h) |
| User CPU time | 189,868.7 s | 185,056.9 s |
| System CPU time | 4,912.4 s | 4,901.9 s |
| Peak RSS | 25,470,192 KiB (24.29 GiB) | 25,450,000 KiB (24.27 GiB) |
| Exit status | 0 | 0 |

* Machine: Intel Core i9-14900KF, 125.6 GiB RAM, Ubuntu 24.04.2 LTS, Linux 6.14, x86-64
* Each run was pinned to one logical CPU at nice 19 / idle I/O priority, with a 28 GiB memory cap and no swap
* Encode: 2026-11-26 09:01:07 → 2026-11-28 17:12:49 MST. Decode: finished 2026-11-30 23:33:15 MST
* Encoder output: `encoding preprocessed enwik9: 797096359 bytes -> 85039910 bytes`
* Decoder output: `decoding preprocessed enwik9: 85039910 bytes -> 797128456 bytes`

Result file written by `run_cert.sh`:

```
status=PASS
archive9_bytes=88966086
archive9_sha256=7d139ed6314a6bfcb581e1740b0bd03daf6401e0115c2f11be7e593a3f27327d
vs_LTCB1_ex-girlfriend-2.0=88983124 delta=-17038
cmp_exit=0 decoded_sha256=159b85351e5f76e60cbe32e04c677847a9ecba3adc79addab6f4c6c7aa3744bc orig_sha256=159b85351e5f76e60cbe32e04c677847a9ecba3adc79addab6f4c6c7aa3744bc
comp9_sha256=ae83ebb988a87d22a1a6f6a1ff6c33d86b8416f2f3fb9d4f94cb80ada2145b39
finished=2026-11-30T23:33:16-07:00
```

## Scope

* enwik9 only. Like ex-girlfriend 2.0, this build is tuned for enwik9 and there is no enwik8 result.
* This is one verified local run on our machine. It has not been listed or independently verified by the LTCB maintainer.
* Because the change only shrinks the decoder and does not change the compressed format, it may count as an extension of an existing program under the LTCB rules and may not be eligible for a listing.
* This is not a Hutter Prize entry. Those use enwik9 under different time and memory limits, and this run exceeds them.
