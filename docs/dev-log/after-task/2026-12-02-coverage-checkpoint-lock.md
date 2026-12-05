# Coverage checkpoint single-writer guard

The resumable interval-coverage runner previously used one fixed temporary
checkpoint name and allowed multiple processes to write the same output. Two
continuations from the older source snapshot collided during atomic rename.
This change gives each resumable output an exclusive lock directory and each
checkpoint write a unique temporary file in the destination directory.
Resume now validates the coverage-helper source hash as well as the runner and
package fingerprints. It also binds the R version, platform, and RNG kinds into
resume metadata and the runtime identity. Output paths are canonicalized before
the lock is created, so relative `..` and symlink aliases share the same lock.
The runner acquires its output lock after computing the fingerprints, so a
fingerprinting error does not strand a lock. The resumable runner now fails
early on Windows because safe replacement relies on POSIX atomic rename. It is
intended for macOS and Linux.

The lock records its process ID, host, and UTC start time. A new run refuses an
existing lock and tells the operator to verify that no process is active before
removing a stale lock. The active old-base DRAC run remained untouched. This
guard must be present on the exact candidate used for any future full study.

The focused tests passed on R 4.6.0/macOS arm64. The private smoke run stopped
after one dataset, left a durable checkpoint, and released its lock. A second
invocation resumed from that checkpoint, completed the two-dataset smoke, wrote
the expected ten intervals, and released its lock. Both fits converged with
positive definite Hessians. These checks test locking and restart behavior;
they do not measure interval coverage.

A negative integration check pre-created a lock for a separate private output.
The runner exited with status 1 before modifying that output and printed the
expected active-or-stale lock guidance. The test wrapper then removed its own
test lock.

After adding helper-hash resume validation, the full focused Follow-up A/B,
censoring, multiple-intercept, and lock-test selection passed again. A fresh
private smoke stopped after one dataset and resumed to two datasets with all
ten requested interval rows available and no fallback.

An independent reproducibility review found the runtime, path-alias, and
platform boundaries. The focused tests now cover canonical path identity and
runtime-fingerprint mismatch. A new stop/resume smoke passed after these
changes, recording R, platform, and RNG metadata. Lock instructions explain
that any aborted run, including a validation failure, can leave a lock that
requires explicit owner inspection.

Grace's independent review then found that a dangling final-component symlink
could still point two output names to the same future file. The runner now
rejects dangling output symlinks before creating a lock. The regression suite
passed all 16 expectations, and Grace independently verified the edge case and
reported no remaining runner issue. A final stop/resume smoke passed with the
updated runner fingerprint and all ten interval rows available.

Exact commands and outputs are recorded in `.unlazy/GATES-followup.md`. The
project check-log was not edited because Cursor PR #66 owns that shared file in
the overlapping worktree. The source change remains uncommitted in the local
candidate worktree; no output was uploaded or published.
