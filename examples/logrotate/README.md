# logrotate with QZip

logrotate pipes each rotated log through `compresscmd` (stdin to stdout). The standalone `qze` engine works on files,
so [`qze-pipe`](qze-pipe) wraps it: it buffers stdin in a private temp directory, runs `qze c -2` (Quick), and writes
the result to stdout. `qze-pipe -d` decompresses.

```bash
sudo install -m 755 qze-pipe /usr/local/bin/qze-pipe
sudo install -m 755 qze-1.2.0-linux-x86_64 /usr/local/bin/qze      # from the release page, checked with SHA256SUMS
sudo cp qzip.logrotate /etc/logrotate.d/myapp                       # edit the log path first
sudo logrotate -d /etc/logrotate.d/myapp                            # dry run
```

Read a rotated log: `qze-pipe -d < app.log.2.qze | less`. `test_example.sh` runs the whole thing against a temp
directory with a forced rotation and checks the decompressed log is byte-identical.

On Quick's numbers for logs (three Loghub logs: 4,083,546 B vs 7,509,588 B for xz -6 and 10,687,147 B for zstd -3),
see [docs/USE-WHEN.md](../../docs/USE-WHEN.md#logs). The buffered copy means each rotation needs temp space about the
size of the log.
