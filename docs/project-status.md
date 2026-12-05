# Project status

Last updated 2026-12-04.

## Current state

- The app is live on Posit Connect Cloud, published from `master`:
  <https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/>.
  The cover is on GitHub Pages: <https://tgilbert14.github.io/NEON-Mosquito-Pulse/>.
  On 2026-12-04 Connect served the `master` revision with every tab loading
  and no console errors.
- Data: NEON DP1.10043.001, RELEASE-2026 (DOI 10.48443/rmw1-me46, CC BY 4.0),
  47 field sites, data through 2024-12. The pinned release is named once, in
  `R/mos_release.R`. RELEASE-2026 is still NEON's newest release for this
  product (checked 2026-12-04).
- The bundles were rebuilt after the `samplingImpractical = OK` fix, which counts
  those periods as sampled (PR #14); the last bundle change on `master` is
  2026-10-22.
- Refresh: `.github/workflows/refresh-data.yml` runs every Saturday and builds
  only in the first week of the month (America/Phoenix). It validates the
  candidate, pushes `automation/mosquito-release-2026`, and stops. When the
  candidate changes data, a `notify` job opens or updates one `data-refresh`
  issue with a rows and data-through summary; a change to checksums or
  provenance alone opens none. A person opens and merges the PR. The same
  workflow warns, and opens a `neon-release` issue, when NEON lists a release
  newer than the pinned one, and lists NEON issue-log entries dated after the
  pinned release.
- Calendar gate: October 2026's scheduled first-week run (2026-10-04) skipped
  because the old gate read the late wall-clock start of the Sunday cron; PR #13
  (merged 2026-10-21) moved the cron to Saturday 13:17 UTC and judges the
  scheduled Saturday instead. October's data were still rebuilt, by full
  dispatches on feature branches (runs 39186286496 and 39729695797) whose
  candidates merged as PRs #14 and #18; the suite probe counts only dispatches
  on `master`, so it reports October as not executed. The 2026-11-07 run built,
  validated and published; the later November Saturdays skipped by design. The
  next build is due 2026-12-05.
- Waiting review branch: `automation/mosquito-release-2026` (2026-11-07, one
  commit ahead of `master`, none behind) changes only `data/source-receipt.csv`
  (a `data_through` column per site) and that file's manifest checksum. No
  bundle bytes change, but do not merge it as it stands: its manifest was
  written before the runtime drift below, so CI can no longer reproduce it.
  Until a candidate merges, each first-week run republishes the change as a new
  commit with a "Replacing a waiting candidate" warning.
- Runtime drift (found 2026-12-04): `setup-r` listed a live CRAN mirror
  beside the dated snapshot, so bare `shiny` resolved to CRAN's 1.15.0
  (2026-11-20) and pulled in a new compiled import, `watcher`; Posit's
  snapshot also rebuilt `glue` on 2026-12-01, which changes its `Built` line.
  Any manifest check run since then fails against a manifest written before.
  Branch `polish/2026-12-cleanup` sets `cran:` to the 2026-07-15 snapshot on
  every `setup-r` step (the old `ci.yml`, the refresh producer and validator), the
  suite fix from Small Mammal #102 and Ground Beetle #29, and rolls the cache
  keys. The producer's `neonUtilities` then comes from the snapshot too (4.0.1,
  the suite's minimum for NEON's token authentication; 4.0.2 built the current
  bundles). A refresh that runs on `master` before that merges publishes a
  manifest with shiny 1.15.0 and `watcher` under "Provenance only": do not
  merge that candidate. After the fix merges, the next full run publishes a
  clean one.
- Checks: every pull request has to pass `check` (`.github/workflows/check.yml`,
  explained in `ci/README.md`); `bash ci/local.sh` runs the same steps. It
  replaced `ci.yml` and the byte-exact manifest gate on 2026-12-04: file
  checksums are fixed locally with `node ci/manifest.mjs fix`, and package
  records are compared by name, version and source.
- Post-deploy: the `live` workflow runs `scripts/post_deploy_smoke.sh`, which
  requires the Pages poster marker and a Connect page whose `neon-app-revision`
  meta matches the md5 of the merged `manifest.json`. A failure opens the issue
  "Production health: Mosquito Pulse live check failed".

## Open items

- Set the Connect content variable `CARTO_BASEMAP_KEY`. On 2026-12-04 the live
  national map still drew Esri tiles, so the key is not set (`DEPLOY.md`
  step 7).
- RELEASE-2027: when NEON publishes it, the release watch opens an issue. Moving
  to it is a reviewed change to `R/mos_release.R` plus a full rebuild through
  the review branch.

## This round (2026-12, branch `polish/2026-12-cleanup`)

- Fixed a Leaflet console error (`_leaflet_pos`) when a site map re-rendered
  during a tab switch; it showed on phones and in WebKit.
- One number format across the app: whole numbers with separators from 100
  up, two decimals below, shares that never round to a false 0% or 100%
  (SRER's female share now reads 99.9%, not 100%).
- Chart labels, legends and the 2018 and 2024 method-change marks on the
  yearly chart; a phone layout for the hero, the most-active chart (genus
  abbreviations) and the data-quality table; plain copy without em dashes.
- Removed dead code (the old live-fetch and demo paths, unused site helpers
  and about 5.7 KB of unused CSS).
- README rewritten with a walkthrough and screenshots in `assets/`.
- R packages in CI and the refresh now resolve only from the dated snapshot
  (see Runtime drift above); the manifest keeps every package version.
- MIT license added for the code (the owner's choice); NEON data keeps NEON's
  terms.

## This round (2026-12, branch `effort/2026-12`)

- The yearly chart's bars use the field-season night index (24 × night catch ÷
  night trap-hours), with the pooled index as diamonds and the unit on the axis;
  thin years are grey with the reason, and a year with many pending positives
  carries a note.
- Marks for 2015, COVID-19, 2018 and the CO₂ canisters, all from one table,
  `SAMPLING_NOTES` in `R/sampling_notes.R`, each row with its NEON source.
- Ubiquity is a share of night intervals (Swarm Board, search, cross-site).
- Species search ranks by the activity index with effort beside it; the total
  is in the CSV.
- Each effort-sensitive view has one caption line ending in "How this site was
  sampled", a per-year effort table with the site's dated notes.
- `data/annual_signals.rds`, the Atlas feed (contract `neon-annual-signals-v1`).
- Bundle schema v3 (season phase, night and day effort, pending positives,
  trapType) from the next refresh; the app reads v2 and v3.

## Deliberately deferred

- Switching releases automatically. The workflow only reports a newer release.
- Opening or merging the refresh PR from the workflow. A person does both.
- Two-week bins for the Pulse. NEON bouts are biweekly, so each week of the
  year is trapped in about half the years; the headline names that support
  instead. Changing the bin is a methods call for fauna.
- Fan and CO₂ status as effort (audit D10) and the climate context (the
  monsoon band, `build_climate.R`): not in the effort round.
- Reading each site's canister switch from `trapType` once v3 bundles exist;
  the yearly chart still marks the network date (2024; PUUM July 2022).
- Checking record SRER_041.20200116.0803 against `mos_sorting` (needs a NEON
  token and fauna's verdict); after the rebuild it is 10% of the SRER catch,
  under the 25% note threshold.
