# freqTLS 1.4.0 website review

The strict profile example now uses a display range of 34 to 38 °C
and labels both confidence limits as unavailable. The hollow point
represents the fitted one-hour CTmax from the sparse binomial example.
The profile remains open in both directions, so the figure contains
no interval geometry. The article also describes the Student's t
critical value used by the Wald implementation.

## Manual review of the 1.4.0 baseline

Three reviewers read the generated site from 61164d4. Coverage was all
14 article pages, 82 reference pages including redirects, and the
homepage, authors, licence, roadmap, news and 404 pages. The tutorials
directory had no separate HTML pages. The article list includes Getting
Started and the worked tutorials.

| Page | Finding |
| --- | --- |
| Profile-likelihood intervals | Widened the open-profile figure and corrected the Wald critical value in this branch. The inherited message for the Wald fallback on up still uses the word profiled. |
| clock_to_minutes | The advice to pass numeric values can trigger Excel-day conversion for values between zero and one. Character numerals take the minutes route. |
| Two-stage reference examples | ts_ci, ts_curve and ts_stage2 show simulated durations multiplied by 60 even though the simulator already uses minutes. |
| Comparison article | The Drosophila walkthrough says 50 refits, but the displayed call requests 30. Distinguish this interval example from the standalone case's absolute point estimate. |
| Homepage and Getting Started | Align download instructions with the actual release destination before publishing. Identify the pinned Snow-gum example as the comparison vignette fit when discussing its clamp. |
| Roadmap | Refresh candidate-version wording and account for both constant and varying heat-injury shapes and envelopes. |
| Reference copy | Clarify the inverse in derive_ctmax, repair the lethal argument in extract_tdt, limit shared constant defaults to the ungrouped make_4pl_formula case, move survival_median into the value description, and simplify the heat-injury model-scope sentence. |
| Formula and prediction reference | Clarify which random intercepts are independent in tls_bf and list both supported fitted object classes in the shared predict help. |
| Awake/coma case | Label the fitted curve as probability of no recorded coma. The generic survival labels misidentify the endpoint. |
| Mortality and Snow-gum figures | Move the clipped mortality caption into the article. Clarify that the Snow-gum mixed-fit eye displays Wald limits and point readers to confint for a profile request. |
| Case study summary | Remove the repeated word pinned. |

The December 14 Win-builder result covers 61164d4 and its original
vignette bytes. Rebuilding a package with the edited vignette requires
a new archive and refreshed checks. The original archive and the public
site were left intact.

## Revised render

`Rscript --vanilla tools/build-site.R .` exited 0.
`python3 tools/check-generated-site.py pkgdown-site` exited 0 and
reported 102 HTML pages, 105 images and
`PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK`. Comparing normalized main text
across both renders identified only the profile-likelihood page as
changed. The rebuilt figure was inspected directly. A focused execution
of the vignette chunks asserted an open profile, two NA limits and a
34 to 38 °C horizontal range.
