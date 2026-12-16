## Resubmission

CRAN reported a Windows incoming check time of 12 minutes for freqTLS 1.4.0.
The ordinary Windows and Debian checks each reported Status: OK.
This revision reduces repeated fitting in tests and runs the comparator
vignette's mortality bootstrap only when the reader requests it. The
vignette still computes the four-hour absolute mortality temperatures. The
random-effects vignette also makes its slower profile fit interactive and
continues to compute Wald intervals.

## Package update

freqTLS 1.4.0 updates the existing CRAN package, version 0.2.0. GitHub
version 1.3.0 added genetic and phylogenetic covariance for random
intercepts and an opt-in bayesTLS compatibility preset. The version
numbers follow the paired package releases. Version 1.4.0 incorporates
those additions and improves fitting starts, grouping, prediction and
left-censored Beta handling.

The source archive omits the unpublished brown-shrimp and life-stage
zebrafish datasets. The retained teaching data and component-specific
licences are recorded in `inst/COPYRIGHTS`. Examples and check-time tests
keep their bootstrap and process counts low. The maintainer scripts
retain the longer recovery and stress runs.
