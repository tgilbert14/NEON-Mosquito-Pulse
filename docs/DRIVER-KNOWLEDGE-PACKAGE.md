# Driver knowledge package · Mosquito Pulse

## Decision — two explicit axes

**Scientific-contract and suite-platform axis: ADOPT.** The suite should adopt
outcome-state reconciliation for every opportunity-complete sampling product:
positive, supported zero, unavailable/unknown, held, and ineligible are distinct
states before aggregation. It should also adopt the independently validated
producer/validator plus restricted, reviewer-authenticated publisher contract.

**Ecological Driver axis: CONTEXT / HOLD DRIVER INGESTION / NO DRIVER BYTE
CHANGE.** Whole-trap-scaled target catch per 24 trap-hours remains a within-site
activity index. The released support and calendar overlap do not by themselves
define an eligible Driver adapter, registered seasonal/thermal model, or ecological
vote. Do not infer mosquito population, biting rate, pathogen presence, infection,
transmission, exposure, disease risk, or a causal climate response.

## Evidence

- `sampleID` is an outcome linkage and can be absent when the trap contains no target mosquitoes.
- `plotID × collectDate` is not a safe interval key because day and night samples can share a plot/date.
- NEON's `uid`, or a full event/plot/set/collect/day-night composite, preserves physical interval identity.
- A positive-catch-only denominator and a zero-catch-only fix both remain incomplete unless pending/held outcomes are represented separately.
- Coarse target identifications belong in total activity but not species richness.
- Subsample expansion must fail closed when the proportion is not in `(0, 1]`.

## Eligible joins

`mos_trapping effort interval` ←(`sampleID`, optional on zero catch)→ `mos_sorting` ←(`subsampleID`)→ `mos_expertTaxonomistIDProcessed`

The leftmost effort table owns identity, validity, and duration. Downstream catch rows cannot create opportunities.

### Driver synthesis diagnostic · 2026-08-04

- The reviewed release contributes 203 app-supported mosquito site-years.
- Exactly 200 of those site-years match the Driver calendar, across 46 Driver
  sites; 7 sites have at least 6 matched supported years.
- PUUM is the one released mosquito site outside the Driver site roster. Its
  mosquito bundle remains eligible in the app, while its climate-gradient overlay
  remains held.
- These are measured compatibility diagnostics, not an ingestion decision.
  Calendar support alone is not an eligible adapter or a registered model, so no
  ecological vote or Driver byte follows from the match count.

## Engineering learning

- Separate producer, validator, and restricted publisher jobs. Only the publisher writes, and it opens/updates a review PR.
- Exact site rosters are release contracts. Numeric minimum thresholds are not.
- A release receipt needs product, release, DOI, generation date, per-site row counts, and raw digest.
- Keep build-only download packages outside the deploy manifest.
- Static cover art should be local, checksum-locked, described by meaningful alt
  text, backed by durable provenance, and reused between Pages and the app. The
  depicted trap must match the protocol; the poster face needs no visible art
  badge or caption.
- Semantic ready markers make deployment health testable; HTTP 200 alone is insufficient.

## Suite implication

Audit other sampling apps for a binary catch/absence model that lacks pending/held states. Opportunity completeness is not only “add zero rows”; it is explicit outcome reconciliation at the physical sampling grain.

## Production disposition · 2026-07-26

**ADOPT** — The outcome-state reconciliation and restricted producer/validator/publisher pattern are production-proven at 47 sites. The exact release contains 99,456 valid opportunities, including 46,341 supported zeros (corrected 2026-10-20; the 2026-07-26 build reported 55,114 and 25,076 because samplingImpractical `OK` was read as not sampled); unavailable, held, and ineligible states never enter that zero claim.

**CONTEXT** — Semantic HTTP markers prove that the intended shell is reachable, not that hidden reactive outputs render. Add one real-bundle `shiny::testServer()` render to every Shiny app's exact-head gate, and browser-check an initially hidden output both before and after it becomes visible. This release caught and fixed that distinction in PR #4.

**HOLD** — Do not place PUUM on the climate gradient until an equivalent pinned environmental overlay is available. Its RELEASE-2026 mosquito bundle remains valid for every non-climate view.

### Exact evidence

- Production revision: `935420e1e1aa79dcc3cf54d03ef150f6f0332b8d`.
- Release validator run: `30207972162`; artifact SHA-256 `2679408c4af5387811f2b3ac12642ea22b962fd996c855eb9216e0545838f3ed`.
- Final manifest: R 4.5.2, 91 packages, 112 runtime files; SHA-256 `acef14509ce44347d53a99b252cd92814797df1698b5a4365c9e0ac0724cc4ce`.
- Final exact merge CI `30213225754`, Pages `30213225369`, and production smoke `30213225753`: passed.
- Fresh production browser session at 390 px: zero Shiny output errors before and after loading SRER, no overflow, and all 19 audited in-app interaction targets at least 44 × 44 CSS px.

## Authority separation and current platform head · 2026-08-04

- Science/data/runtime authority remains
  `935420e1e1aa79dcc3cf54d03ef150f6f0332b8d`; its documentation/receipt authority
  remains `91b4c713ebbdc717128de584273b995ec49dd622`.
- Compact Pages authority remains
  `ec0f2ba4df71040d1760c23338da39233b92db96`; its cover receipt remains
  `6450f0197ac3ee535c0059b80a5e041b5dfe0b9a`.
- Current default/workflow head
  `c86d775b8870995018818a48199899ca5670fc53` is platform-only. It repairs the
  restricted refresh handoff and exact-review-byte checks; it changes no source,
  scientific helper, bundle, estimator, manifest, runtime, Pages presentation, or
  ecological disposition.
- Current-head validation `30819020636`, Pages `30819018628`, and production
  smoke `30819021005` passed. Full refresh workflow `30863101351` also passed.
- Therefore the top-level split remains deliberate: **ADOPT** the reusable
  opportunity/outcome-state and restricted-publisher contracts; keep the mosquito
  ecological signal **CONTEXT / HOLD DRIVER INGESTION / NO DRIVER BYTE CHANGE**.

## Living Poster flow correction · 2026-07-26

**NONE / NO DRIVER BYTE CHANGE** — Trimming the Pages cover to the approved Suite
Living Poster V1 flow changes presentation only. The public face now stops after
the hook, promise, one CTA, dominant artwork, and compact collapsed honesty footer;
the full effort, expansion, and CAN/CANNOT explanation remains in the app and
durable scientific documents. No source, opportunity, zero, estimator, bundle,
manifest, app runtime, Driver adapter, or ecological disposition changed.

Reusable suite rule: a cover can preserve the load-bearing zero/missing and claim
boundary in one collapsed disclosure without turning the first impression into a
methods page. Artwork-first mobile order, one Driver route, one CTA, descriptive
alt text, durable provenance, accurate scientific depiction, no visible art badge,
and 44 px primary/disclosure controls remain part of the shared frame.

### Published cover authority

- Pages presentation authority: PR #7, exact head
  `db732ebaa1173f92e5a36511401060b4224cdde7`, merged as
  `ec0f2ba4df71040d1760c23338da39233b92db96`.
- Exact PR-head CI `30218822559`, merged-master CI `30218905672`, Pages
  `30218905198`, and production smoke `30218905626`: PASS.
- Fresh live 1440/390/320 browser acceptance confirmed the compact poster flow,
  intrinsic 1200×800 local artwork, no overflow, and empty warning/error logs.
- The prior `935420e` runtime/science disposition remains authoritative for the
  Connect product; `ec0f2ba` supersedes only the earlier verbose Pages-cover
  presentation.

## Visible art-label refinement · 2026-08-05

**NONE / NO DRIVER BYTE CHANGE** — Pages and the in-app poster remove only their
visible illustration badges. Both retain descriptive alt text naming the
screenprint and accurate unlit CO₂ fan-trap components, while
`docs/ART-PROVENANCE.md` retains the generator, prompt, derivation, dimensions,
and exact hashes. Executable absence assertions prevent either label or a visible
caption from returning.

The opportunity/outcome-state and restricted-publisher contracts remain
**ADOPT**; the ecological signal remains **CONTEXT / HOLD DRIVER INGESTION / NO
DRIVER BYTE CHANGE**. No release source, bundle, effort, zero, expansion,
estimator, join, support, adapter, vote, or Driver artifact changes in this
presentation-only refinement.

## samplingImpractical OK correction · 2026-10-20

**CORRECTION / DRIVER BYTE CHANGE** — `mos_sampling_occurred()` had no `ok` token, so every interval NEON marks `OK` (User Guide vH Table 1: sampling occurred) was classed not sampled. The 2026-07-26 counts above dropped 44,342 intervals, held 81,093 identifications for invalid effort, and stopped every site at 2019 or 2020. PR #14 (merge `a9ba89b`) replaced the rule with an explicit code map that stops on unknown codes and added a per-site coverage-lag gate against NEON `availableMonths`. The rebuilt RELEASE-2026 bundles (refresh run `39186286496`, data commit `f5e192b`) contain 99,456 valid opportunities, 46,341 supported zeros, 183,419 catch rows, 3,343 held rows (1 for invalid effort), and 420 site-years running to 2024 at all 47 sites. A Driver consumer rebuilding against these bundles moves from about 200 to about 420 mosquito site-years.

## Display polish · 2026-12-04

**NONE / NO DRIVER BYTE CHANGE.** Branch `polish/2026-12-cleanup` changes presentation only (number formatting, labels and legends, the phone layout, a Leaflet console-error fix, dead-code removal and the README) plus a CI fix that resolves R packages only from the dated 2026-07-15 snapshot, so `shiny` stays at 1.14.0 where `manifest.json` is written. The refresh producer now installs the snapshot's `neonUtilities` 4.0.1, the suite's minimum for NEON's token authentication, rather than CRAN's newest; 4.0.2 built the current bundles. No release source, bundle, effort, zero, expansion, estimator, QC rule, join, search index or Driver artifact changes; `scripts/verify_bundle.R` reproduces the counts above (99,456 valid opportunities, 46,341 supported zeros, 183,419 catch rows, 3,343 held rows). One display correction a Driver reader may meet: a share between 99.5% and 100% now reads to one decimal instead of rounding to 100% (SRER's female share, 8 males among 20,275 sexed, reads 99.9%). Evidence: `docs/BUILD-TEST-HANDOFF.md`, 2026-12-04.

## Effort across years and the Atlas feed · 2026-12-04

**NEW DRIVER INPUT / NO BUNDLE BYTE CHANGE.** Branch `effort/2026-12` adds `data/annual_signals.rds`, built by `scripts/build_annual_signals.R` from the committed RELEASE-2026 bundles with the app's own functions, to the suite feed contract `neon-annual-signals-v1` (columns `site, year, signal, value, unit, effort, effort_unit, thin, note`; attributes `contract`, `product`, `release`, `data_through`, `thin_rule`, `signals`). 1,680 rows: 4 signals over 420 site-years at 47 sites.

- `mosq_activity_night`: 24 × field-season night catch ÷ night trap-hours. Use this one across years. From 2018 a bout drops its second night, daytime rises from about 23% to 34% of trap-hours, and a daytime interval catches about a quarter as many per hour, so the pooled index drifts down at 2018 for design reasons (CPER 2018: 9.95 pooled against 19.38 night).
- `mosq_activity_pooled`: the app's headline unit, all resolved intervals.
- `mosq_richness_rare`: incidence richness rarefied to the site's fixed `t = max(100, fewest intervals in a year)`; NA in 66 site-years with fewer than `t` intervals.
- `mosq_culex_share`: Culex share of the whole-trap catch.

`thin` marks a year whose sampled weeks or effort fall under half the site's median year, or whose night trapping covered under half of the site's usual season (49 night rows) and richness below `t`; `value` stays filled on thin rows and is NA only where a signal is undefined. A year where 20% or more of positive intervals still await identification says so in `note` (34 site-years; 17 of 188 in 2021 to 2024). Season phase is a proxy, because the release has no season field: off season is a night-only event at 3 or fewer plots at one of the 20 core sites. `ci/test.sh` fails unless the committed file is identical to a rebuild from the committed bundles. The ecological disposition for the Driver stays **CONTEXT**: these signals are per unit of effort and now consistent across the 2018 change, but remain a within-site activity index, not a population.

## Ready signal, picker and popup · 2026-12-05

**NONE / NO DRIVER BYTE CHANGE.** Branch `fix/ready-after-flush` changes when the app says a site is ready (after the flush that switches to Overview and draws the hero, so a tab chosen then stays chosen), redraws the picker map when "change site" shows it after a deep-linked load, and closes the picker popup when Explore starts a load. No release source, bundle, effort, zero, expansion, estimator, feed, index or Driver artifact changes. Evidence: `docs/BUILD-TEST-HANDOFF.md`, 2026-12-05.

## Picker popup close on change site · 2026-12-06

**NONE / NO DRIVER BYTE CHANGE.** Branch `fix/popup-close-on-kick` closes a picker popup left open while a site loaded from the browse list or a search link, so it no longer shows again on "change site". Browser behaviour only: no release source, bundle, effort, zero, expansion, estimator, feed, index or Driver artifact changes. Evidence: `docs/BUILD-TEST-HANDOFF.md`, 2026-12-06.

## Culex share floor and dialog focus · 2026-12-09

**THIN RULE / DRIVER BYTE CHANGE.** Branch `fix/culex-share-floor` marks a `mosq_culex_share` row thin when the share rests on fewer than 30 mosquitoes identified that year (each record's whole-trap count divided by its `expansionFactor`), and `note` gives the number ("thin: share rests on 6 mosquitoes (needs 30)"); the value stays. With 30, a share of 0% still allows a true share of up to about 10%. 20 of the 420 share rows gain the note; 4 of them were not thin before: STER 2020 (0% of 6), PUUM 2019 (90.9% of 11), PUUM 2020 (84.6% of 13) and RMNP 2020 (0% of 18). No value, effort, unit or other signal changes, and no bundle byte changes; the Atlas reads this signal as context only. The same branch returns keyboard focus to the control that opened a dialog and lets the page scroll again after a dialog opened from a dialog, browser behaviour only. Evidence: `docs/BUILD-TEST-HANDOFF.md`, 2026-12-09.
