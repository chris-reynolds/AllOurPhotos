# filedup

Command-line tools for cataloguing and de-duplicating a large photo
collection against a MySQL database.

## What it does

A set of small scripts, all backed by a `fred` table in a local MySQL
database (`allourphotos_dev`):

- `filedup.dart` — walks a directory tree and inserts every file's size,
  modified date, name, and directory into `fred`.
- `db_identify_dups.dart` — scans `fred` for files with the same name and
  size whose dates fall within a week of each other, and flags the later
  one as a duplicate (`isdup`).
- `db_create_delete.dart` — emits an `rm` command for every row flagged as
  a duplicate, for manual review before running.
- `db_taken_date.dart` / `db_file_date_taken.dart` / `db_recover_dates.dart`
  — read each JPEG's EXIF "date taken" and cross-check it against the
  `aopsnaps` table (the "AllOurPhotos" app's own catalogue) to find files
  that are already safely imported there, writing matches out to a
  `dedup_on_taken_date.sh` script of `rm` commands.
- `lib/ui.dart` — shared terminal progress-counter helper used by the
  scripts above.

## Usage

Requires a local MySQL server with an `allourphotos_dev` database. Host,
port, user, and database name are hardcoded in each script's
`dbConnect()` function; the password is not — it's read at runtime via
`String.fromEnvironment('mysql_photos')`, so pass it on the command line
instead of committing it:

```
dart run --define=mysql_photos=<password> bin/filedup.dart <directory>
```

Run the relevant `bin/*.dart` script this way, generally pointed at a
directory to scan.

Typical flow: scan a directory with `filedup.dart` → run
`db_identify_dups.dart` → review/generate a delete list with
`db_create_delete.dart` → execute it.

## Status

Working but rough — one-off utilities meant to be run in sequence rather
than a packaged tool, with no automated test suite (only `testdata/`
fixtures). Written in 2022 as part of the same
disk/backup consolidation effort as
[`last_modified`, `mergedir`, and `dir_sync`](../../build_archive), now
archived there, specifically to merge old photo backups into the
AllOurPhotos collection. Not touched since mid-2022. Lives here, under
AllOurPhotos rather than in build_archive, because it's tied directly to
this project's photo database.

- Author: Chris Reynolds
- Dart SDK: `>=2.9.0 <3.0.0`
- Dependencies: `path`, `exif`, `intl`, `mysql1` (local path dependency on
  `../my_pub_dev/mysql1_dart` in `pubspec.yaml` — that folder doesn't
  currently exist under `my_pub_dev`, so this was already unresolvable
  before the move; needs a real `mysql1` version or a restored local copy
  to build)
