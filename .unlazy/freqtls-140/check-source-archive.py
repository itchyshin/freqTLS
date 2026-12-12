"""Verify the freqTLS 1.4 source archive contents before platform testing."""
import argparse
import hashlib
from pathlib import Path
import re
import tarfile


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("archive", type=Path)
    args = parser.parse_args()
    retired = {
        "shrimp_lethal.rda", "shrimp_sublethal.rda", "zebrafish_lethal.rda",
        "data_lethal_TDT_brown_shrimp.csv", "data_sublethal_TDT_brown_shrimp.csv",
        "data_lethal_TDT_zebrafish.csv", "bayesTLS_benchmark_cache.rds",
        "case_study_summary_cache.rds", "timing_results.rds", "benchmark_vs_bayes.rds",
        "beta_binomial_phi_results.rds", "performance_results.rds", "coverage_checks.R",
    }
    with tarfile.open(args.archive, "r:gz") as archive:
        members = {member.name for member in archive.getmembers()}
        for path in members:
            relative = Path(path)
            if not relative.parts or relative.parts[0] != "freqTLS" or ".." in relative.parts:
                raise SystemExit(f"Unexpected archive member: {path}")
            if relative.name in retired or re.search(r"(^|/)(manuscript|revision|supplement)[^/]*\.(docx|pdf|qmd)$", path, re.I):
                raise SystemExit(f"Withheld material in archive: {path}")
        expected = {
            "freqTLS/data/dsuzukii.rda", "freqTLS/data/aphid_tdt.rda",
            "freqTLS/data/zebrafish_o2.rda", "freqTLS/data/snowgum_psii.rda",
            "freqTLS/inst/COPYRIGHTS", "freqTLS/inst/CITATION",
            "freqTLS/inst/extdata/data_lethal_TDT_zebrafish_oxygen.csv",
        }
        if expected - members:
            raise SystemExit(f"Missing required files: {sorted(expected - members)}")
        datasets = {
            "freqTLS/data/aphid_tdt.rda", "freqTLS/data/dsuzukii.rda",
            "freqTLS/data/snowgum_psii.rda", "freqTLS/data/zebrafish_o2.rda",
            "freqTLS/inst/extdata/calibration_results.rds",
            "freqTLS/inst/extdata/canonical_bayesTLS_cache.rds",
            "freqTLS/inst/extdata/coverage_results.rds",
            "freqTLS/inst/extdata/data_lethal_TDT_aphid.csv",
            "freqTLS/inst/extdata/data_lethal_TDT_zebrafish_oxygen.csv",
            "freqTLS/inst/extdata/data_multitrait_TDT_drosophila_suzukii.csv",
            "freqTLS/inst/extdata/re_recovery_results.rds",
        }
        actual = {m.name for m in archive.getmembers()
                  if m.isfile() and m.name.startswith(("freqTLS/data/", "freqTLS/inst/extdata/"))}
        if actual != datasets:
            raise SystemExit(f"Data inventory differs from the rights ledger: {sorted(actual ^ datasets)}")
        pins = {
            "freqTLS/data/snowgum_psii.rda":
                "20fd38c0dca50e29723b409371d60146197064641c9b51c579cf926d21e89864",
            "freqTLS/inst/extdata/canonical_bayesTLS_cache.rds":
                "3b04bb161250abb1628e3018ff25648984b7c6a4131272e6e9c0557b15c3b2f0",
        }
        for path, pin in pins.items():
            if hashlib.sha256(archive.extractfile(path).read()).hexdigest() != pin:
                raise SystemExit(f"Source provenance hash differs: {path}")
        description = archive.extractfile("freqTLS/DESCRIPTION").read().decode()
        if not re.search(r"(?m)^Version: 1\.4\.0$", description):
            raise SystemExit("Wrong package version")
    digest = hashlib.sha256(args.archive.read_bytes()).hexdigest()
    print(f"Archive SHA-256 {digest}")
    print(f"Archive member count {len(members)}")
    print("FREQTLS_ARCHIVE_INVENTORY_OK")


if __name__ == "__main__":
    main()
