# shell-utils

A handful of bash scripts I keep on every server. Nothing clever, just the
things that get typed over and over.

| Script | Purpose |
| --- | --- |
| `backup.sh` | rsync a directory into a dated snapshot, prune old ones |
| `port-check.sh` | TCP connect test for a list of host:port pairs |
| `log-rotate.sh` | Compress and age out logs without logrotate |
| `disk-report.sh` | Top directories by size, one screen |
| `cert-check.sh` | Days until each host's TLS certificate expires |

## Usage

All scripts take `--help` and exit non-zero on bad arguments. They assume
`bash` 4+ and coreutils; nothing else is required.

```bash
chmod +x *.sh

# nightly backup of /srv/data into /backup, keep 7 days
./backup.sh --src /srv/data --dst /backup --keep 7

# check a few endpoints
./port-check.sh db.internal:5432 cache.internal:6379 1.1.1.1:443

# compress logs older than 3 days
./log-rotate.sh --dir /var/log/myapp --days 3 --gzip
```

## backup.sh

Snapshots are named `YYYY-MM-DD_HHMM` and hard-linked against the previous run
when the filesystem supports it, so unchanged files do not cost extra space.
The prune step only removes directories that match the snapshot pattern, which
means a stray folder in the destination is never deleted.

## port-check.sh

Runs checks in parallel with a per-target timeout. Exit status is 0 only if
every target answered. Useful from a cron job with `|| mail -s ...`.

## Notes

- Every script sets `set -euo pipefail`.
- Destructive operations print the plan and ask for `--yes` when run on a TTY.
- Tested on Debian 12 and Rocky 9.

## License

MIT
