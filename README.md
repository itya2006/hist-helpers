# hist-helpers

Timestamped, deduplicated shell history with a small search helper.

## Quick start

```sh
git clone https://github.com/itya2006/hist-helpers.git
cd hist-helpers
./bin/hist-search --config config/history.yml --query deploy --limit 3
```

Sample output:

```
2024-05-02T09:14:03Z  kubectl rollout status deploy/api
2024-05-03T16:02:41Z  kubectl rollout undo deploy/api
2024-05-04T08:20:17Z  kubectl -n staging get deploy
```

Each row is stored as TSV: an ISO-8601 UTC timestamp, a tab, then the
normalized command. Duplicates collapse so the newest copy wins.

## How it works

- `.bashrc.snippet` installs a `PROMPT_COMMAND` hook that records each command.
- `lib/history.sh` holds normalization, deduplication, trimming, and search.
- `bin/hist-search` is the command line front end over that same library.
- `config/history.yml` sets the store limit and an optional history path.

Commands are normalized before they are written: runs of whitespace become a
single space and surrounding padding is dropped. Repeating the previous
command is ignored, so held-down Enter does not flood the store. Once the
store passes the configured limit the oldest rows are dropped.

## Options

| Flag | Default | Purpose |
| --- | --- | --- |
| `-q`, `--query TEXT` | empty | Case-insensitive substring filter |
| `-n`, `--limit N` | 20 | Maximum rows printed |
| `-f`, `--file PATH` | `$HIST_FILE` | History store to read |
| `-c`, `--config PATH` | none | YAML file with `limit` and `history_file` |
| `-a`, `--add TEXT` | none | Append one timestamped entry |
| `-s`, `--stats` | off | Print store path, entry count, unique count |

Exit codes: `0` on success, `2` for bad usage or a non-numeric limit.

## Configuration

```yaml
limit: 2000
history_file: ""
```

Keys the loader does not recognise are ignored, so extra comments and future
keys are safe to leave in place. An empty `history_file` keeps the default
under `$XDG_DATA_HOME/hist-helpers`.

## Project layout

```
.bashrc.snippet   hook to source from ~/.bashrc
bin/hist-search   command line front end
config/           sample YAML configuration
lib/history.sh    recording, dedup, trim, search helpers
tests/            shell test cases
```

## Development and tests

```sh
bash tests/run_tests.sh
```

Each `tests/case_*.sh` script runs against its own temporary store, so the
suite never touches your real history file.

## Limitations

History is per-host and plain text; there is no sync and no encryption.
