# Canonical empirical examples: what can and cannot be compared

The active freqTLS case-study sequence mirrors the [pinned bayesTLS
supplement
source](https://github.com/daniel1noble/bayesTLS/blob/76510412e06c594c96894a1baba1f0e1a34a5aea/ms/supplement.qmd).
The table links to each walkthrough and shows the endpoint, response
family, threshold, and reference time needed to interpret each `CTmax`.

\
`cases`` ``<-`` `[`data.frame`](https://rdrr.io/r/base/data.frame.html)`(`\
`  Case ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(`\
`    ``'<a href="case-study-zebrafish.html">Zebrafish oxygen</a>'``,`\
`    ``'<a href="case-study-li-aphids.html">Cereal aphids</a>'``,`\
`    ``'<a href="case-study-snowgum.html">Snow-gum PSII</a>'``,`\
`    ``'<a href="case-study-suzukii.html">D. suzukii mortality</a>'``,`\
`    ``'<a href="case-study-suzukii-coma.html">D. suzukii awake/coma</a>'`\
`  ``)``,`\
`  Dataset ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"zebrafish_o2"``, ``"aphid_tdt"``, ``"snowgum_psii"``,`\
`              ``"dsuzukii"``, ``"dsuzukii"``)``,`\
`  Endpoint ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"survival"``, ``"survival"``, ``"retained PSII"``,`\
`               ``"mortality/survival"``, ``"awake/coma"``)``,`\
`  Family ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"beta-binomial"``, ``"beta-binomial"``, ``"Beta"``,`\
`             ``"beta-binomial"``, ``"beta-binomial"``)``,`\
`  Threshold ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"relative midpoint"``, ``"relative midpoint"``, ``"relative midpoint"``,`\
`                ``"relative midpoint and 50% absolute survival"``,`\
`                ``"relative midpoint"``)``,`\
``   `t_ref (min)`  ```=`` `[`c`](https://rdrr.io/r/base/c.html)`(``60``, ``60``, ``60``, ``240``, ``60``)``,`\
`  Report ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(`[`rep`](https://rdrr.io/r/base/rep.html)`(``"CTmax and z"``, ``3``)``,`\
`             ``"CTmax, z, and the four-hour 50% survival temperature"``,`\
`             ``"CTmax and z"``)``,`\
`  check.names ``=`` ``FALSE`\
`)`\
`knitr``::`[`kable`](https://rdrr.io/pkg/knitr/man/kable.html)`(``cases``, format ``=`` ``"html"``, escape ``=`` ``FALSE``)`

| Case | Dataset | Endpoint | Family | Threshold | t_ref (min) | Report |
|:---|:---|:---|:---|:---|---:|:---|
| [Zebrafish oxygen](https://itchyshin.github.io/freqTLS/articles/case-study-zebrafish.md) | zebrafish_o2 | survival | beta-binomial | relative midpoint | 60 | CTmax and z |
| [Cereal aphids](https://itchyshin.github.io/freqTLS/articles/case-study-li-aphids.md) | aphid_tdt | survival | beta-binomial | relative midpoint | 60 | CTmax and z |
| [Snow-gum PSII](https://itchyshin.github.io/freqTLS/articles/case-study-snowgum.md) | snowgum_psii | retained PSII | Beta | relative midpoint | 60 | CTmax and z |
| [D. suzukii mortality](https://itchyshin.github.io/freqTLS/articles/case-study-suzukii.md) | dsuzukii | mortality/survival | beta-binomial | relative midpoint and 50% absolute survival | 240 | CTmax, z, and the four-hour 50% survival temperature |
| [D. suzukii awake/coma](https://itchyshin.github.io/freqTLS/articles/case-study-suzukii-coma.md) | dsuzukii | awake/coma | beta-binomial | relative midpoint | 60 | CTmax and z |

## Scientific questions

- Oxygen-gradient zebrafish compare diploid normoxia and hyperoxia;
  hypoxia is excluded because `z` is weakly identified.
- Cereal aphids compare species at age 6, then extend to all heat-branch
  ages.
- Snow-gum PSII compares Dark and Light recovery with a plant random
  intercept on `CTmax`.
- *D. suzukii* mortality reports the direct model’s relative `CTmax` and
  `z` and estimates the temperature at 50% absolute survival after four
  hours.
- *D. suzukii* awake/coma uses the first cell duration and excludes
  duration zero because `log10(duration)` cannot represent it; those
  controls are not evidence against `up`. The supplement analyzes
  censored time-to-coma and hurdle productivity directly with brms.

## Reading estimates across cases

Before comparing `CTmax`, match the endpoint, threshold and reference
duration. For example, the zebrafish oxygen groups share the survival
endpoint, relative midpoint and one-hour reference. In the two *D.
suzukii* tutorials, the survival temperature at four hours and the
awake/coma midpoint temperature at one hour answer different questions.
`z` gives the change in temperature for a tenfold change in tolerated
duration. Keep the endpoint and model visible when comparing `z` across
cases.

freqTLS adds Confidence Eyes, profile/Wald/bootstrap confidence
intervals, likelihood contrasts, and explicit identifiability
diagnostics. Those are frequentist extensions to the shared scientific
examples, not substitute case studies.
