## Package update

freqTLS 0.2.0 updates an existing CRAN package. This version fixes an R
session crash when a continuous CTmax predictor contains a missing value.
It also makes duration units explicit, corrects one-hour thermal
thresholds and prediction, and improves fit and summary diagnostics.

The package uses TMB and RcppEigen from CRAN. The bayesTLS comparisons
use versioned caches and do not run Stan during installation or checks.

The installed 394-row Snow-gum teaching dataset comes from the MIT-licensed
data component of bayesTLS 1.3.0. The source archive and copyright notice
are recorded in inst/COPYRIGHTS. The historical raw files are excluded
from the source package.

## Validation

The validated GitHub release is the starting point. Record the clean
main commit, exact submission tarball checksum, and the platform
check results here before upload. The current CRAN index reports no
reverse dependencies.
