# Mosquito Pulse scientific contract

## Product and release identity

- NEON product: **Mosquitoes sampled from CO₂ traps** (`DP1.10043.001`).
- Immutable source: **RELEASE-2026**, generated 2026-01-23. The release is named in one file, `R/mos_release.R`; the producer, bundler, validator, search index, app copy and the refresh workflow's release watch all read it.
- DOI: **10.48443/rmw1-me46**.
- Release coverage used here: 2014-01 through 2024-12, 47 terrestrial sites.
- Primary tables: `mos_trapping`, `mos_sorting`, `mos_expertTaxonomistIDProcessed`.

The source receipt records one row per site with release identity, table row counts, and the staged raw-package MD5. The release builder fails if any canonical site is absent or extra.

## Opportunity grain

A sampling opportunity is one physical CO₂-trap interval represented by a `mos_trapping` row. Day and night intervals remain distinct even when they share a plot and calendar date.

The stable key is:

1. NEON row `uid`, when present; otherwise
2. `eventID × plotID × setDate × collectDate × nightOrDay`.

`sampleID` links a non-empty collected sample to sorting and identification. It can be absent when no target mosquitoes were collected, so it cannot define or count opportunities.

An opportunity is **sampled** (`valid_effort`) when sampling occurred, `trapHours > 0`, and plot/date identity is usable. Its continuous contribution is `trapHours / 24`.

A sampled opportunity enters the **rate denominators** (activity index, pulse, ubiquity, incidence, Chao2, accumulation, map grids) only when its catch is resolved: `positive_catch` or `zero_catch` (`denominator_ok`). Sampled intervals whose catch is pending, held or unknown are counted (`meta$n_unavailable_outcome`, `meta$unavailable_effort_days`, `effort_week$unavailable_days`), shown in the app's effort tile and site data-quality card, and left out of every rate, because counting their hours with nothing in the numerator would read as a zero catch. The effort tile reports all sampled effort (`meta$valid_effort_days`). A pending interval with `targetTaxaPresent = Y` is a known positive treated as missing at random, a small residual low bias that is still smaller than imputing zero; `effort_week$pending_positive` counts them and a year where they reach 20% of positive plus pending intervals says so (see Effort across years).

Bundle schema `mosquito-pulse-opportunity-v3` from the next refresh: the effort table gains `season_phase` and `trapType`, and `effort_week` gains `night_hours`, `night_catch`, `day_hours`, `day_catch` (field-season resolved intervals), `off_hours`, `off_catch` (off-season resolved intervals) and `pending_positive`. The committed RELEASE-2026 bundles are v2; `mos_bundle_effort_fields()` derives the same fields from a v2 bundle with the producer's own functions, so the app, the derived indexes and the validator read one rule whichever schema is loaded.

"Sampling occurred" is read from `samplingImpractical` through an explicit code map taken from the NEON User Guide (vH, Table 1): `OK` and a missing value (rows that predate the field) mean the interval was sampled; `Location snow covered`, `Location flooded`, `Temperature low`, `Logistical`, `Management`, `Extreme weather` and `Other` mean it was not. Any other value stops the bundle build. The validator (`scripts/verify_bundle.R`) re-checks the vocabulary with its own copy of the list, fails any site where an `OK` or missing-code interval is classed not sampled, and fails any site whose last valid interval trails NEON's last available month for the release (recorded in the source receipt from the products endpoint) by more than six months.

Protocol eras remain explicit:

- 2013 to 2017: two nighttime intervals plus the intervening daytime interval per bout.
- 2018 to present: one nighttime interval plus the following daytime interval, approximately 24 hours total per plot/bout.
- From 2024 the network baits traps with CO₂ canisters instead of dry ice (NEON changeLog 2023-11-08); PUUM switched in mid-2022.

Multi-year site views (the hero, site cards, Pulse, Swarm Board activity, map grids) pool these designs and say so in a one-line caption under each, which ends with the link **How this site was sampled**. The yearly chart does not pool them (below).

## Effort across years

From 2018 daytime rose from about 23% to 34% of trap-hours, and a daytime interval catches about a quarter as many mosquitoes per hour as a night interval (median day-to-night rate ratio 0.26). A pooled per-24-trap-hour index therefore drops at 2018 for design reasons alone. Measured on the RELEASE-2026 bundles.

- **Season phase.** NEON keeps trapping outside the field season at 20 core sites (protocol NEON.DOC.014049vN, Appendix E, Tables 8 and 9): weekly, one night at 3 plots. The release carries no season field, so `season_phase` is `off` when a core site's event sets night traps only, at 3 or fewer plots counted over all of the event's rows; `field` otherwise. It is a proxy: a small field bout with 3 or fewer night traps also reads as off season.
- **Yearly chart.** Bars are the field-season night index, `24 × Σ night catch / Σ night trap-hours` over resolved field-season night intervals, comparable across the 2018 change. Diamonds are the pooled index (all resolved intervals, the hero's unit). The axis reads "per 24 trap-hours".
- **Thin years.** A year is thin when its sampled weeks or its resolved effort fall under half the site's median year, or when its night trapping covered under half of the site's usual season. Coverage cuts the year into 4-week periods, weights each by its usual field-season night catch rate (the median over the years that pass the first two tests) and sums the weights of the periods the year trapped at night, so a year that started after the peak is thin even with normal hours. The cutoff was fixed at one half before any result was read; 18 of 420 site-years are thin for this reason alone (TOOL 2017 at 3%, TEAK 2023 at 3%, OSBS 2020 at 34%). HARV 2020 covers 94% and stays in: its trapping began in week 27, inside the usual peak period. Its bar is grey with the reason on hover; its value is kept.
- **Pending positives.** A year where `pending_positive / (positive + pending_positive)` is 0.20 or more carries the note "n positive samples from this year have no species identification in this release, so species counts for this year are low" (the same words for every year, with no promise that the identification is coming), as a star over the bar and in the hover. In 2021 to 2024, 17 of 188 site-years qualify; over the whole release, 34 of 420.
- **Dated marks.** `SAMPLING_NOTES` in `R/sampling_notes.R` is the one table of dated notes (`site`, `start`, `end`, `kind`, `label`, `text`, `source_label`, `source_url`), each row documented by NEON: the 2015 suspension at 13 sites (issue log, May 2020), COVID-19 (issue log, January 2021), the 2018 design (User Guide rev. H, section 3.3), CO₂ canisters (issue log, June 2022 for PUUM and November 2023 for the network), the TOOL quarantine and the YELL flood (issue log, September 2022), core-site off-season trapping and PUUM's monthly bouts (protocol rev. N). Design and method changes draw a dashed line; a gap draws a light band only over a thin or missing year inside its window, never a line across the gap.
- **Ubiquity** is the share of resolved night intervals (field and off season) with the species, on the Swarm Board, the species tiles, the species search and the cross-site `mean_ubiquity`, so it does not fall at 2018 when half of all intervals became daytime.
- **Species search** ranks sites by the species' activity index and shows the effort beside it. The estimated total, which grows with years trapped, is in the search CSV next to the effort.
- **How this site was sampled** shows, per year, weeks trapped, resolved effort in 24 trap-hours, the daytime share and a note (thin reason, pending positives, off-season share of 10% or more), then the site's dated notes with their NEON source.

## Atlas feed

`scripts/build_annual_signals.R` writes `data/annual_signals.rds` with the app's own functions, to the suite feed contract `neon-annual-signals-v1`: columns `site, year, signal, value, unit, effort, effort_unit, thin, note`, one row per site, year and signal for every year with resolved effort, effort in 24 trap-hours, and the attributes `contract`, `product`, `release`, `data_through`, `thin_rule` and `signals`.

| Signal | Value |
| --- | --- |
| `mosq_activity_night` | field-season night index; effort is night effort, and its thin rule uses it |
| `mosq_activity_pooled` | pooled index, the app's headline unit |
| `mosq_richness_rare` | incidence richness rarefied to the site's fixed `t = max(100, fewest intervals in a year)`; NA in a year with fewer than `t` intervals |
| `mosq_culex_share` | Culex share of the whole-trap catch, % |

`thin` follows the yearly chart's rule and is TRUE for richness below `t`; `value` stays filled on thin rows and is NA only where a signal is undefined (no field-season night effort, no catch, too few intervals to rarefy), with the reason in `note`. A `mosq_culex_share` row is also thin when the share rests on fewer than 30 mosquitoes identified that year (each record's whole-trap `count` divided by its `expansionFactor`; `CULEX_SHARE_FLOOR` and `culex_share_support()` in `R/mos_helpers.R`), because with 30 a share of 0% still allows a true share of up to about 10%; the value stays and `note` gives the number, as in "thin: share rests on 6 mosquitoes (needs 30)" (STER 2020, 0%). `value` and `effort` are stored at 6 decimals: R sums doubles in long double, 80-bit on x86_64 Linux and 64-bit on Apple silicon, so unrounded values differ in the last bits between a Mac build and a Linux rebuild. `ci/test.sh` rebuilds the feed from the committed bundles and fails unless the committed file is identical; `scripts/test_annual_signals.R` checks the contract.

## Outcome and zero contract

Every trapping interval is retained with one outcome state:

- `positive_catch`: eligible target observations link to the interval.
- `zero_catch`: valid effort and `targetTaxaPresent = N`.
- `catch_unusable_or_pending`: target presence or held identification exists, but no eligible expanded observation is available.
- `outcome_unknown`: valid effort without enough evidence for positive or zero.
- `not_eligible`: the interval does not enter the denominator.

Only `zero_catch` is a zero. The other non-positive states are unavailable and cannot be silently imputed.

## Count expansion and taxonomic gates

NEON can identify a subsample of a large catch. Eligible whole-trap count is:

`individualCount × (1 / proportionIdentified)`

Eligibility requires one unambiguous sorting record per `subsampleID` and `0 < proportionIdentified ≤ 1`. Conflicting duplicate mappings fail. Missing, zero, negative, or greater-than-one proportions are held; they are never changed to 1×.

- Total activity and genus composition retain eligible target Culicidae at coarser ranks.
- Species richness, Chao2, rarefaction, accumulation, and the species board require accepted species/subspecies rank and reject `sp.` or slash-combined names.
- Incidence uses the effort key. Accumulation includes valid zero-catch opportunities.

## Measures and claims

### CAN

- Describe whole-trap-scaled catch per 24 trap-hours within a site.
- Show phenology across weeks with resolved-effort denominators and real zeros; a week whose sampled intervals are all pending is a gap.
- Compare species incidence against sampled intervals with a resolved catch, and ubiquity against resolved night intervals.
- Compare a site's activity across years with the field-season night index, thin years and pending notes in view.
- Describe day/night support, protocol era, sample condition, apparatus flags, and held records.
- Explore cross-site climate associations as descriptive, confounded space-for-time patterns.

### CANNOT

- Estimate mosquito population size, density, demographic abundance, or a population sex ratio.
- Infer pathogen presence, transmission, exposure, diagnosis, or human-health risk from `DP1.10043.001`.
- Treat a missing, missed, unusable, pending, or held outcome as zero.
- Treat coarser identifications as species richness.
- Claim rainfall or temperature caused an observed activity change.
- Rank sites as intrinsically “more mosquito-filled” without acknowledging lure response, effort, detection, habitat, and protocol context.
- Read a change in the pooled index across 2018 as a change in mosquito activity, or rank sites by a raw total that grows with years trapped.

### HELD

- Identifications with invalid/conflicting subsample expansion.
- Catches without an eligible sorting or effort linkage.
- Intervals without usable duration or identity.
- Sampled intervals whose catch is pending, held or unknown: counted and disclosed, never in a rate denominator.
- PUUM climate-gradient placement until an equivalent pinned environmental overlay is available; its mosquito bundle remains eligible elsewhere.

## Trap illustration boundary

NEON documentation calls the equipment a CDC light-trap assembly, but the
sampling protocol removes the bulb and deploys it without light; CO₂ is the lure.
Both Living Posters therefore show a moonlit scene and an unlit fan trap. Both
surfaces require descriptive alternative text, and `docs/ART-PROVENANCE.md`
durably records the illustration source, prompt, derivation, and checksums. The
poster face carries no visible illustration badge or caption; scientific claims
and apparatus details never derive from the artwork.

## Primary references

- [RELEASE-2026 product](https://data.neonscience.org/data-products/DP1.10043.001/RELEASE-2026)
- [NEON product Quick Start Guide](https://data.neonscience.org/api/v0/documents/quick-start-guides/NEON.QSG.DP1.10043.001v2?fallback=html&inline=true)
- [TOS Mosquito Sampling Protocol, revision N](https://data.neonscience.org/documents/10179/1883155/NEON.DOC.014049vN/7692f2a2-051d-36ef-7419-a6966aa181fd?download=true&version=1.0)
- [NEON mosquito collection overview](https://www.neonscience.org/data-collection/mosquitoes)
- [User Guide, revision G](https://data.neonscience.org/documents/10179/2237401/NEON_mosquito_userGuide_vG/b4fb257f-ef66-9fb0-e802-d3c701d09832?download=true&version=1.0)
- [User Guide, revision H](https://data.neonscience.org/api/v0/documents/NEON_mosquito_userGuide_vH) (section 3.3: the 2018 bout design and the bait change)
- [Product issue log](https://data.neonscience.org/data-products/DP1.10043.001) (2015 suspension, COVID-19, TOOL, YELL, CO₂ canisters)
