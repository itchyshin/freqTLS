# After Task: Profile warning tests and candidate check

## 1. Goal

Add deterministic regression coverage for the profile warning paths identified in independent review, then rerun the complete freqTLS test suite and source check.

## 2. Implemented

Added mocked profile-curve tests for non-monotonicity, negative deviance away from the reported maximum, and failed inner profile re-optimization. Updated the unlazy ledger and check log with the result. No likelihood, parameterisation, interface, or paper files changed.

## 3a. Decisions and Rejected Alternatives

Mocked profile evaluations keep the tests deterministic and avoid additional TMB fits while directly exercising warning and status behavior. Assumption: the mocked evaluator represents the output contract of the inner profile optimizer; low-level optimizer error handling remains a separate limitation.

## 4. Files Touched

- `.unlazy/GATES.md`
- `tests/testthat/test-profile.R`
- `docs/dev-log/check-log.md`
- `docs/dev-log/after-task/2026-12-01-profile-warning-tests-and-final-check.md`
- `docs/dev-log/recovery-checkpoints/2026-12-01-124536-checkpoint.md`

## 5. Checks Run

- Focused profile test command passed and printed `PROFILE_WARNING_TESTS_OK`.
- Full `devtools::test()` passed.
- `devtools::check(document = FALSE)` passed with `Status: OK`, zero errors, warnings, and notes on R 4.6.0 macOS arm64.
- `git diff --check` passed.
- These checks ran against the worktree based on SHA `570d6a9cdc1aa9ff790d06be82a6903907453a4e`; the new regression test was uncommitted. A frozen commit and exact-source archive check remain required.

## 6. Tests of the Tests

The synthetic curves deliberately trigger the respective branches: a second local minimum, a negative deviance at a non-MLE point, and `NA` inner evaluations. The tests assert the emitted warning, missing deviance values, and open-both status where applicable. No deliberate code mutation was used to demonstrate failure.

## 7a. Issue Ledger

No new issue. The existing profile calibration question (Bates–Watts profile-t versus chi-square) remains open pending the full interval coverage results. Issue #67 remains fixed in the candidate; no GitHub comment or closure was made.

## 8. Consistency Audit

The tests exercise only diagnostic branches in `R/profile.R`; they do not change the documented profile calibration or model behavior. The full package suite and R CMD check passed. Current DRAC coverage run remains active and private; latest observed progress was 32/220 datasets in the five-group stratum, with completed fits reporting `fitted=TRUE` and `pdHess=TRUE`.

## 9. What Did Not Go Smoothly

The lane lease registry took longer than expected to respond during the refreshed ownership check. The session was continued only after the current scoped lease was confirmed. An initial closeout helper invocation targeted the Shinichi brain repository; that generated placeholder was immediately removed and no unrelated repository change remains.

## 10. Known Residuals

The exact committed-candidate archive and check, refreshed G4 candidate SHA, full DRAC coverage run, profile calibration decision, offline scientific review, and final local handoff packet are not complete. No manuscript or supplement material was accessed during this test slice.

## 11. Team Learning

Mocking profile objective evaluations gives cheap, deterministic coverage for warning and interval-status branches, while real optimizer failures still require a separate integration test.

## 12. Cross-Product Coverage

This change affects diagnostic handling of profile curves only. It covers the profile warning/status branches and the package test suite. It does NOT cover TMB likelihood behavior, low-level optimizer failure propagation, interval calibration, or few-group coverage; those remain under separate verification.
