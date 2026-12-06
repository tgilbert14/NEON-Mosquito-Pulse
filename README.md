# NEON Mosquito Pulse

A Shiny app for exploring mosquito catches from the National Ecological Observatory Network
(NEON), a U.S. National Science Foundation program that monitors ecosystems at field sites
across the country. It reads NEON's *Mosquitoes sampled from CO2 traps* data product at 47
sites and shows, one site at a time, which species the traps catch, how mosquito activity
rises and falls through the year, how the site compares with the rest of the network by
climate, and which records are worth a second look. Counts are an activity index (mosquitoes
per 24 trap-hours), not a population estimate.

[![Shiny](https://img.shields.io/badge/built%20with-Shiny-1f9bcf?logo=rstudio)](https://shiny.posit.co/)
[![R](https://img.shields.io/badge/R-4.5.2-276DC3?logo=r)](https://www.r-project.org/)
[![Data](https://img.shields.io/badge/data-NEON%20DP1.10043.001-1a7f37)](https://data.neonscience.org/data-products/DP1.10043.001)

**Live:** the [Posit Connect Cloud app](https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/)
and the [cover page](https://tgilbert14.github.io/NEON-Mosquito-Pulse/). It is one of the
[NEON explorers](#the-rest-of-the-suite) built by Desert Data Labs.

![The app's first screen: the title What rises after rain? beside a screenprint illustration of a mosquito at a moonlit wetland with an unlit CO2 fan trap, and a Choose a field site button](assets/hero-first-screen.jpg)

## Use it in a minute

1. **Choose a field site.** Press *Choose a field site* to reach the map of all 47 sites,
   colored by biome. Tap a dot for its species count and activity index, then press
   *Explore this site*. The panel under the map picks a site by state and name instead.
   SRER, the Santa Rita Experimental Range south of Tucson, is pre-selected.

   ![The national site map with the popup for SRER open: Desert / shrub, Arizona, 21 species, 9.56 per 24 trap-hours, with Explore this site and About this site links](assets/walkthrough-01-site-map.png)

2. **Read the headline numbers.** Four cards give the species caught, the activity index,
   the share of females and the sampling effort; the (i) on each card says how it is
   measured. Below them the Overview ranks the most active species.

   ![SRER loaded: cards for 21 species, 9.6 per 24 trap-hours, 99.9% female and 2,152 24-hour effort units, above the most-active species chart led by Psorophora columbiae](assets/walkthrough-02-overview.png)

3. **Follow the seasonal pulse.** *The Pulse* draws the median activity index for each week
   of the year, with the middle half of the sampled years shaded. A green band marks the
   summer-rain window where a NEON rain gauge shows one.

   ![The Pulse at SRER: weekly median activity near zero until late June, peaking around week 32 inside a green summer-monsoon band, with a grey band for the middle half of years](assets/walkthrough-03-pulse.png)

4. **Pin a species on the Swarm Board.** Each dot is a species, placed by the share of
   night intervals it turns up in and by its activity index. Tap a dot to pin its card.

   ![The Swarm Board at SRER with Psorophora columbiae pinned: 7.76 per 24 trap-hours, in 10.3% of sampled intervals, more than 99.9% female, 16,464 caught, and an Open species profile button](assets/walkthrough-04-swarm-board.png)

5. **Open its species profile.** *Open species profile* on the card shows the sex split and
   the catch per 24 trap-hours by year: bars for field-season night intervals, which stay
   comparable across years, and a diamond for all intervals pooled. Dashed lines mark 2018,
   when NEON cut each trapping bout from two nights to one, and 2024, when the traps switched
   from dry ice to CO₂ canisters. Grey bars are thin years, a light band marks a documented
   gap such as 2015 or COVID-19, and a star marks a year with many samples that have no
   species identification in this release.

   ![The species profile for Psorophora columbiae: tiles for activity, ubiquity, female share, 10 traps and 433 records, the sex split, and catch per 24 trap-hours by year with dashed and dotted method-change lines](assets/walkthrough-05-species-profile.png)

6. **Check a review flag.** The flags under the profile point at records worth verifying
   (verify, not wrong). Tap one to list the exact records behind it and download them as CSV.

   ![Review flags for Psorophora columbiae, Compromised sample condition (6) and Daytime trap interval (32), with the first flag opened as a table of its six records and a Download these button](assets/walkthrough-06-review-flag.png)

7. **Compare across the continent.** *Across the continent* places the 46 sites with climate
   data by warm-season temperature or summer rain against their mosquito community. The gold
   diamond is the site you are viewing; the Spearman correlation and its interval sit above
   the chart.

   ![Across the continent: 46 sites placed by warm-season air temperature against effort-rarefied species richness, colored by biome, with SRER as a gold diamond and Spearman rho 0.20, 95% CI -0.10 to 0.47, above the chart](assets/walkthrough-07-across-the-continent.png)

## Highlights

**Overview.** The most active species, colored by genus; a short written summary of the
site; a data-quality card that counts every record (genus and family identifications
included) along with the trap intervals and identifications NEON could not use; and the
genus and sex make-up of the catch. When one collection is a quarter or more of a site's
catch, a note under the headline gives the index without it.

**The Pulse.** Weekly median activity with the middle 50% of years, the summer-rain window, a
species accumulation curve, and a Chao2 estimate of how many species use the site, with a 95%
interval and the sample coverage.

**Swarm Board.** Every species at once by ubiquity (share of night intervals) and activity
index. Pinned cards can be dragged and resized, and each opens its species profile.

**Species profile.** Headline tiles, the sex split, catch per 24 trap-hours by year with method
changes, gaps and thin years marked, the review flags, and downloads: a species card (PNG), the
records, the QC report and the column codebook (CSV).

**How this site was sampled.** The link at the end of each effort caption opens the site's
effort by year (weeks trapped, effort in 24 trap-hours, daytime share, thin and pending notes)
and its dated notes, each with the NEON document it comes from.

**Across the continent.** Five community measures (activity index on a log scale, rarefied
richness, observed richness, Culex share and common-species diversity) against warm-season
temperature, or warm-season rain at sites with a NEON rain gauge, with the cross-site table
to download. PUUM in Hawaii is left off this chart because its climate data are not bundled
yet.

**Map.** The site's CO₂-trap grids on terrain, light or satellite tiles, sized by richness
and colored by richness or activity. Tap a grid for the species caught there.

![The Map tab at SRER: CO2-trap grids on a terrain map, colored by species richness, with the species list for grid 032 (13 species) below](assets/highlight-trap-map.jpg)

**Search the network.** Every site where a species has been caught, ranked by its activity
index with the effort beside it, or every site above a Culex-share or activity threshold, each
row with a link that loads that site. The species table's CSV adds the estimated total caught
next to the effort.

![Search the network for Culex tarsalis: 30 of 47 sites, a table of site, name, activity index, ubiquity, total caught and years, each with a Go to site link](assets/highlight-search.png)

**About.** What the trap measures, the two method changes, how richness is estimated, the
West Nile virus caveat, the data license, the column codebook and the rest of the suite.

**Reports and links.** A one-page site report (PDF) and summary (CSV) from the header, and
`?site=CODE` links that open a site directly, for example
[`?site=JORN`](https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/?site=JORN).

**On a phone.** The same app in one column. The most-active chart switches to standard genus
abbreviations (*Ps. columbiae*) so the bars keep their room.

<img src="assets/phone-first-screen.jpg" width="300" alt="The first screen on a phone: the Mosquito Pulse header, the title What rises after rain? and the Choose a field site button">

## How the numbers work

### This site's climate driver

The Pulse tab opens with three lines: the site's climate setting (set by rule from 30-year normals), the driver stated for that setting in `data/driver_priors.csv` before any test, and what this site's yearly night activity (mosquitoes per 24 trap-hours over field-season nights, thin years left out) shows against it. At Santa Rita: "Monsoon desert: 52% of the year's rain falls in July to September. Expected main driver: July to September rain. Night activity was higher in years with a wetter July to September, r = +0.83 over 8 years, 2016 to 2024. Suggestive, not settled: p = 0.029 for this one stated test and 0.056 when all 3 seasonal drivers on this card are counted." When one year carries the link the card names it; at Blandy it ends "Without 2018, r = +0.06." Weather is Daymet v4 R1, 1991 to 2025. Under 6 years no correlation is shown, and the card counts the years so far ("4 of 6 years so far."). "Why this driver, and the years behind it" opens the reason, a scatter with each year labelled, every driver tried with its corrected p, and the years left out.

| Measure | Definition | Read it as |
| --- | --- | --- |
| Activity index (per 24 trap-hours) | Whole-trap-scaled mosquitoes per 24 trap-hours: each eligible identification counts `individualCount × (1 / proportionIdentified)`, summed and divided by sampled effort in 24-hour units over intervals whose catch is known. Genus and family identifications count toward a site's total. | A within-site index of host-seeking activity, not a population. Weather, lure response and trap encounter all affect it. |
| Sampling effort (24-hour units) | `trapHours ÷ 24` over every sampled interval. Day and night intervals stay separate opportunities even when they share a date. | Intervals whose catch is pending, held or unknown are counted here but left out of every rate rather than counted as zero. |
| Species | The number of different species caught across all years. Only species and subspecies identifications count (no `sp.` or slash names). | CO₂ traps miss day-active and rare species, so the true total is higher (see Chao2). |
| Female share | Share of sexed mosquitoes that were female. | CO₂ traps select host-seeking females by design, so a near-all-female catch is the trap working, not a real sex ratio. |
| Ubiquity | Share of night intervals (with a known catch) in which the species was caught. | Night only, because from 2018 half of all intervals are daytime against a third before. Less catch-biased than the index, still bound by what the trap detects. |
| Yearly index (species profile) | Bars: 24 × field-season night catch ÷ night trap-hours. Diamonds: the activity index over all intervals. Grey: a thin year, with under half the site's usual weeks or effort. A star: 20% or more of the year's positive samples still await identification. | The bars compare across the 2018 change. The pooled diamonds drop at 2018 for design reasons, because daytime rose from about 23% to 34% of trap-hours. |
| Seasonal pulse | Median activity index for each week of the year across the sampled years; the band is the 25th to 75th percentile of years. The summer-rain band is drawn only at sites with a NEON rain gauge and a summer rain peak. | Weeks with no trapping are gaps, not zeros. Overlap with the rain window is descriptive and correlational, within one site. |
| Chao2 | Incidence-based, bias-corrected minimum estimate of richness (Chao 1987), with one sampled interval as the sampling unit and a 95% interval. Sample coverage (Chao & Jost 2012) is the share of trap records that belong to species already caught. | A minimum. When few species turned up exactly twice the point estimate is volatile: read the range and the coverage. Coverage near 1 means the uncaught species are rare in these traps, not that few are missing. |
| Rarefied richness | Species richness rarefied to a common number of sampled intervals, the smallest among the compared sites (incidence rarefaction; Colwell et al. 2012). | Compares sites at equal effort; still a comparison of different places. |
| Culex share | Percent of a site's whole-trap catch assigned to the genus *Culex*. | Descriptive taxonomic context, not a pathogen result or health-risk measure. |
| Common-species diversity (Hill q1) | Hill number q = 1 (the exponential of Shannon entropy): an effective species count from incidence frequencies, the share of sampled intervals each species appears in. | Built from how often species turn up, not from catch size. |
| Cross-site correlation | Spearman ρ between the climate axis and the chosen measure, with a 95% interval (Fisher z). | Space-for-time (different places, not one site warming), correlational, confounded by biome and latitude. |
| Review flags | Per species: catch present but "no target taxa" recorded (high); subsample expansion above 10x (warn); compromised sample condition (warn); uncertain identification (info); daytime trap interval (info). | Verify, not wrong. Uncertain identifications are left out of richness but kept in the activity index; daytime intervals are a standard half of a NEON bout. |

Two NEON method changes run through the multi-year views: from 2018 each trapping bout has one
night instead of two, and from 2024 the traps are baited with CO₂ canisters instead of dry ice
(PUUM from mid-2022). NEON also documents gaps, such as the 2015 suspension at 13 sites and
reduced COVID-19 sampling in 2020 and 2021. Pooled views say so in one caption line that links
to *How this site was sampled*; the yearly chart uses night intervals and marks the changes and
gaps. The dated notes live in one table, `SAMPLING_NOTES` in `R/sampling_notes.R`. The full
rules (what counts as a zero, what is held, which records are eligible) are in
[docs/SCIENCE-CONTRACT.md](docs/SCIENCE-CONTRACT.md).

## Data

- **Product:** NEON *Mosquitoes sampled from CO2 traps*,
  [DP1.10043.001](https://data.neonscience.org/data-products/DP1.10043.001), from the
  `mos_trapping`, `mos_sorting` and `mos_expertTaxonomistIDProcessed` tables.
- **Release:** RELEASE-2026 (generated 2026-01-23), DOI
  [10.48443/rmw1-me46](https://doi.org/10.48443/rmw1-me46): 47 terrestrial sites, data from
  2014-01 through 2024-12. The release is named in one file, `R/mos_release.R`.
- **Bundles:** one `.rds` file per site in `data/sites/`, plus national indexes for the picker,
  the search and the climate chart, and `data/annual_signals.rds`, the yearly signals the
  Cross-Product Response Atlas reads (feed contract `neon-annual-signals-v1`). The app reads
  only these files and makes no NEON request.
  The bundles were last rebuilt on 2026-10-22; `data/source-receipt.csv` records each site's
  row counts, raw-package MD5 and NEON's available months.
- **Columns:** the codebook download in the app's About tab describes every CSV column;
  [docs/BUNDLE-CODEBOOK.csv](docs/BUNDLE-CODEBOOK.csv) describes the bundle fields.
- **License:** NEON data are CC BY 4.0. This app is independent and is not endorsed by NEON,
  Battelle or the NSF.

To cite the data, NEON's format for a release is:

> NEON (National Ecological Observatory Network). Mosquitoes sampled from CO2 traps
> (DP1.10043.001), RELEASE-2026. https://doi.org/10.48443/rmw1-me46. Dataset accessed from
> https://data.neonscience.org/data-products/DP1.10043.001/RELEASE-2026 on [date].

NEON's [data policies and citation guidelines](https://www.neonscience.org/data-samples/data-policies-citation)
give the acknowledgement text.

## Run it locally

You need R 4.5 (production runs R 4.5.2) and these packages:

```r
install.packages(c(
  "shiny", "bslib", "bsicons", "dplyr", "tidyr", "stringr", "tibble",
  "plotly", "leaflet", "DT", "shinyjs", "shinycssloaders", "RColorBrewer", "htmltools"
))
```

Then, from the repository folder:

```bash
Rscript -e 'shiny::runApp(".", port = 7419, launch.browser = FALSE)'
```

and open <http://127.0.0.1:7419/>. The data ship with the repository, so the app needs no NEON
token. `CARTO_BASEMAP_KEY` (see `.env.example`) is optional; without it the national map uses
Esri's grey base map instead of CARTO's.

Before you push, run the same checks CI runs:

```bash
bash ci/local.sh
```

If you changed a file the app publishes, `node ci/manifest.mjs fix` updates its checksum in
`manifest.json`. [`ci/README.md`](ci/README.md) explains each step.

## How it refreshes and deploys

- **Deploy.** Posit Connect Cloud publishes the app from the `master` branch, so a reviewed
  merge to `master` is the deploy; GitHub Pages serves the cover from `docs/`. After each
  merge, the `live` workflow waits until Connect serves the merged revision (its
  `neon-app-revision` meta equals the md5 of `manifest.json`) and checks the page title and
  language; a failure opens or updates a production-health issue.
- **Checks.** Every pull request has to pass one workflow, `check`. It parses the code, runs
  the helper, bundle and server tests, starts the app, and checks that `manifest.json` lists
  the published files with their checksums and the package versions CI installs from the
  dated snapshot ([`ci/README.md`](ci/README.md)).
- **Refresh.** `refresh-data.yml` runs every Saturday at 06:17 Arizona time and proceeds only
  in the first week of the month. It tests the `NEON_TOKEN` secret against a NEON data
  endpoint, rebuilds all 47 sites from the pinned release in an empty folder, validates the
  candidate, pushes it to the `automation/mosquito-release-2026` branch and stops. When the
  data change it opens or updates one `data-refresh` issue; a person opens the pull request
  and merges it. The workflow never pushes to `master`. A release watch opens a `neon-release`
  issue when NEON publishes a newer release; moving to it is a reviewed change to
  `R/mos_release.R`.
- **Manifest.** `manifest.json` lists the packages Connect installs. It is generated, never
  edited by hand; `terra` stays at 1.8-50 because newer versions do not compile against
  Connect's GDAL, and `neonUtilities` stays out because the app never downloads data.

Details: [DEPLOY.md](DEPLOY.md) and the [build and test handoff](docs/BUILD-TEST-HANDOFF.md).

## Repo layout

```
global.R                  packages, theme, bundle loaders, number formats, base maps
ui.R                      page layout: cover, site picker, headline cards, tabs
server.R                  every chart, table, download and interaction
R/mos_helpers.R           the numbers: activity index, pulse, Swarm Board, Chao2, rarefaction, flags
R/mos_bundle_contract.R   how NEON's raw tables become a site bundle (intervals, outcomes, expansion)
R/mos_release.R           the pinned NEON release
R/sampling_notes.R        dated sampling notes (design changes, gaps) with their NEON sources
R/mos_report_pdf.R        the one-page site report (PDF)
R/site_metadata.R         site names, states and one-line descriptions
www/                      app CSS and JavaScript (pin cards, loader) and the cover illustration
data/sites/               one bundle per site (47 .rds files)
data/env/                 per-site climate overlays
data/*.rds                national indexes (picker, search, climate, cross-site) and the Atlas feed
data/source-receipt.csv   per-site release receipt
data-sample/demo.rds      a copy of the SRER bundle, kept as a sample
docs/                     cover page (GitHub Pages), science contract, codebook, status and handoff notes
scripts/                  fetch, bundle, index, manifest, verification and smoke-test scripts
assets/                   README screenshots (not part of the deployed app)
manifest.json             the files and package list Connect Cloud installs
ci/                       what the check and live workflows run (see ci/README.md)
.github/workflows/        check.yml, live.yml, refresh-data.yml
DEPLOY.md                 deploy steps and production URLs
AGENTS.md                 working rules for coding agents
```

## The rest of the suite

One explorer per NEON data product, plus an atlas that lines them up.

| App | NEON product | Links |
| --- | --- | --- |
| Small Mammal Tracker | DP1.10072.001 | [app](https://019ec337-7100-317e-5052-c3bf32ffcb79.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Small-Mammal-Tracker-App/) |
| Plant Diversity Explorer | DP1.10058.001 | [app](https://019ee109-30ae-006e-cb3b-143afeac57e3.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Plant-Diversity/) |
| Breeding Bird Explorer | DP1.10003.001 | [app](https://019ee116-75d9-5940-8ccd-9b8c7afabce4.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Breeding-Birds/) |
| Plant Phenology Explorer | DP1.10055.001 | [app](https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/) |
| Vegetation Structure Explorer | DP1.10098.001 | [app](https://019ee110-8fd3-abae-aee3-02ea8e4274c8.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Vegetation-Structure-Explorer/) |
| Ground Beetle Tracker | DP1.10022.001 | [app](https://019ec8ff-2a4b-e0e9-871d-07a047a571d3.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Ground-Beetle-Tracker/) |
| Water Chemistry Analyte Viewer | DP1.20093.001 | [app](https://019ebf59-b2ff-a20a-cb35-6d227ca6261a.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-WaterChemistry-Analyte-Viewer-App/) |
| My Little Inverts | DP1.20120.001 | [app](https://019ef4fb-c6c4-7ddf-2667-7e1021b2ef10.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-My-Little-Inverts/) |
| NEON Cross-Product Response Atlas | several products | [app](https://019ee1cf-a484-44eb-a181-cd495df24b3b.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Driver-Cascade/) |
| NEON Site Explorer and Living X-Ray | static site, no single product | [cover](https://tgilbert14.github.io/NEON-Site-Explorer/) |

## Built by Desert Data Labs

Custom data apps, dashboards and analytics. Questions or feedback:
**desertdatalabs@gmail.com** · [desertdatalabs.com](https://desertdatalabs.com)

Not affiliated with NEON, Battelle or the NSF. An educational data-exploration tool.

## License

The code in this repository is released under the [MIT License](LICENSE): use it, change it and share it, and keep the copyright and license notice with any copy. Copyright (c) 2026 Desert Data Labs LLC.

The NEON data shown here is not covered by that license. It belongs to the National Ecological Observatory Network and is used under [NEON's data policy](https://www.neonscience.org/data-samples/data-policies-citation), which asks that you cite the data product and release you use.
