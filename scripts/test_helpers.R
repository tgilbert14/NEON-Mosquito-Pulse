#!/usr/bin/env Rscript
suppressWarnings(suppressMessages({
  library(dplyr)
  library(tibble)
}))
source("R/mos_bundle_contract.R")
source("R/mos_helpers.R")
source("R/sampling_notes.R")

fail <- function(message) stop("CONTRACT TEST FAILED: ", message, call. = FALSE)
expect <- function(condition, message) if (!isTRUE(condition)) fail(message)

trapping <- tibble::tibble(
  uid = c("u-night", "u-day", "u-held", "u-missed"),
  eventID = c("event-1", "event-1", "event-1", "event-2"),
  sampleID = c("sample-night", NA_character_, "sample-held", NA_character_),
  plotID = rep("TEST_001", 4),
  setDate = c("2024-07-01T18:00:00Z", "2024-07-02T06:00:00Z", "2024-07-03T18:00:00Z", "2024-07-04T18:00:00Z"),
  collectDate = c("2024-07-02T06:00:00Z", "2024-07-02T22:00:00Z", "2024-07-04T06:00:00Z", "2024-07-05T06:00:00Z"),
  trapHours = c(12, 12, 24, 12),
  nightOrDay = c("night", "day", "night", "night"),
  targetTaxaPresent = c("Y", "N", "Y", NA_character_),
  samplingImpractical = c(NA, "OK", NA, "logistical"),
  sampleCondition = "No known compromise",
  fanStatus = "OK", catchCupStatus = "OK", CO2Status = "OK",
  decimalLatitude = 32, decimalLongitude = -111, nlcdClass = "shrub"
)
sorting <- tibble::tibble(
  subsampleID = c("sub-night", "sub-held"),
  sampleID = c("sample-night", "sample-held"),
  proportionIdentified = c(0.5, 0)
)
ident <- tibble::tibble(
  subsampleID = c("sub-night", "sub-night", "sub-held"),
  plotID = "TEST_001", collectDate = as.Date("2024-07-02"),
  taxonID = c("AEDALB", "AEDSPP", "CULPIP"),
  scientificName = c("Aedes albopictus", "Aedes sp.", "Culex pipiens"),
  taxonRank = c("species", "genus", "species"),
  family = "Culicidae", genus = c("Aedes", "Aedes", "Culex"),
  sex = "F", individualCount = c(5, 2, 4),
  nativeStatusCode = NA_character_, identificationQualifier = NA_character_
)

bundle <- mos_build_bundle(list(
  mos_trapping = trapping,
  mos_sorting = sorting,
  mos_expertTaxonomistIDProcessed = ident
), "TEST")

expect(nrow(bundle$effort) == 4L, "all trapping records must survive into the effort table")
expect(length(unique(bundle$effort$effort_id)) == 4L, "day/night intervals must have distinct effort keys")
expect(bundle$meta$n_valid_intervals == 3L, "missed sampling must not enter the valid intervals")
expect(bundle$meta$n_occ_attempted == 2L, "an interval with a pending or held catch must not enter the rate denominator")
expect(abs(bundle$meta$effort_days - 1) < 1e-9, "resolved effort is the 12h positive + 12h zero intervals = one 24-hour unit")
expect(abs(bundle$meta$valid_effort_days - 2) < 1e-9, "12h + 12h + 24h of sampled effort must equal two 24-hour units")
expect(abs(bundle$meta$unavailable_effort_days - 1) < 1e-9 && bundle$meta$n_unavailable_outcome == 1L,
       "the held interval's 24h must be disclosed as unavailable effort, not dropped silently")
expect(abs(sum(bundle$effort_week$effort_days) - 1) < 1e-9, "effort_week must carry resolved effort only")
expect(identical(bundle$meta$schema_version, "mosquito-pulse-opportunity-v3"), "bundles with season_phase and the night/day split are schema v3")
expect(all(c("season_phase", "trapType") %in% names(bundle$effort)), "the producer carries season_phase and trapType on every interval")
expect(all(MOS_EFFORT_WEEK_V3 %in% names(bundle$effort_week)), "effort_week carries the night/day/off split and pending_positive")
expect(sum(bundle$effort_week$night_hours) == 12 && sum(bundle$effort_week$day_hours) == 12 &&
         sum(bundle$effort_week$night_catch) == 14 && sum(bundle$effort_week$day_catch) == 0,
       "the 12 h positive night and 12 h zero day split into night and day effort")
expect(sum(bundle$effort_week$pending_positive) == 1L, "the held Y interval is one pending positive, outside every rate")
expect(bundle$meta$n_zero_catch == 1L, "only targetTaxaPresent=N is a supported zero catch")
expect(bundle$meta$n_held_identifications == 1L, "invalid proportionIdentified must be held")
expect(abs(sum(bundle$obs$count) - 14) < 1e-9, "eligible identified counts must expand continuously by 1/p")
expect(sum(bundle$obs$is_species) == 1L, "genus-level rows must not pass the species gate")
expect(!mos_is_species("species", "Aedes vexans", "cf."),
       "qualified or uncertain identifications must remain in totals but not species richness")
expect(any(bundle$effort$outcome_status == "catch_unusable_or_pending"), "held catches must not be relabeled zero")
status_of <- function(uid) bundle$effort$effort_status[bundle$effort$source_uid == uid]
expect(identical(status_of("u-day"), "valid_sampled"),
       "samplingImpractical 'OK' (NEON User Guide Table 1: sampling occurred) must be valid effort")
expect(identical(status_of("u-missed"), "not_sampled"), "a documented impractical code must be not sampled")
expect(identical(mos_sampling_occurred(c(NA, "OK", " ok ", "other", "Temperature low", "Location snow covered")),
                 c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE)),
       "the samplingImpractical map must accept NA and OK and reject every documented impractical code")
expect(tryCatch({ mos_sampling_occurred(c("OK", "Road closure")); FALSE }, error = function(e) TRUE),
       "an unknown samplingImpractical code must stop the producer")
expect(tryCatch({ mos_build_effort(dplyr::mutate(trapping, samplingImpractical = "sampled"), "TEST"); FALSE },
                error = function(e) TRUE),
       "an unknown samplingImpractical code must stop the bundle build, not drop effort")
shuffled <- mos_build_bundle(list(
  mos_trapping = trapping[c(4, 2, 1, 3), ],
  mos_sorting = sorting[2:1, ],
  mos_expertTaxonomistIDProcessed = ident[c(3, 1, 2), ]
), "TEST")
expect(identical(shuffled, bundle), "bundle rows must be in canonical order whatever order NEON returns")

qc_obs <- tibble::tibble(
  scientificName = "Culex tarsalis", sampleID = c("s1", "s2"), plotID = "TEST_001", trapID = "001",
  year = 2024L, collectDate = as.Date("2024-07-02"), sex = "F", count = c(3, 4), trapHours = 12,
  targetTaxaPresent = "Y", sampleCondition = "No known compromise", nightOrDay = "night",
  expansionFactor = 1, taxonRank = "species", is_target = TRUE,
  identificationQualifier = c(NA_character_, "cf. species"),
  is_species = mos_is_species("species", "Culex tarsalis", c(NA_character_, "cf. species"))
)
qc_uncertain <- function(d) {
  f <- Filter(function(x) identical(x$key, "uncertain"), mos_qc(d, "Culex tarsalis")$flags)
  if (length(f)) f[[1]]$n else 0L
}
expect(qc_uncertain(qc_obs) == 1L,
       "only the 'cf.' row may raise the uncertain-identification flag; an NA qualifier is certain")
expect(qc_uncertain(qc_obs[, setdiff(names(qc_obs), "is_species")]) == 1L,
       "the qualifier fallback must not treat NA as a qualifier (nzchar(NA) is TRUE)")

board <- vector_board(bundle$obs, bundle$meta$n_occ_attempted, bundle$meta$effort_days)
headline <- site_vectors(bundle$obs, bundle$meta$n_occ_attempted, bundle$meta$effort_days,
                         bundle$effort_week, bundle$meta$n_traps)
expect(nrow(board) == 1L, "species board must include species-level target taxa only")
expect(abs(headline$index - 14) < 1e-9, "headline total must retain genus-level target catch over resolved effort (14 / 1)")
expect(isTRUE(headline$coarse_share > 0.28 && headline$coarse_share < 0.29), "coarse-ID share must count the genus-level catch (4 of 14)")
expect(isTRUE(headline$top_share == 71), "the largest single record (10 of 14) must be reported as its share of the catch")
expect(abs(vector_board(bundle$obs, bundle$meta$n_occ_attempted, 0.5)$index[1] - 20) < 1e-9,
       "continuous sub-day effort must not be silently floored to one 24-hour unit")

acc <- mos_accum(bundle$obs, bundle$effort, perms = 8)
expect(nrow(acc) == 2L, "accumulation must include every resolved opportunity, including zero catch")

fallback <- trapping[1:2, ]
fallback$uid <- NA_character_
fallback_effort <- mos_build_effort(fallback, "TEST")
expect(all(fallback_effort$valid_effort) && length(unique(fallback_effort$effort_id)) == 2L,
       "complete fallback identity must preserve separate day/night intervals")
incomplete <- fallback[1, ]
incomplete$nightOrDay <- NA_character_
expect(!mos_build_effort(incomplete, "TEST")$valid_effort,
       "an incomplete fallback identity must not enter the denominator")
conflicting_effort <- dplyr::bind_rows(trapping[1, ], dplyr::mutate(trapping[1, ], trapHours = 9))
expect(tryCatch({ mos_build_effort(conflicting_effort, "TEST"); FALSE }, error = function(e) TRUE),
       "conflicting rows under one effort uid must fail closed")

invalid_props <- tibble::tibble(
  subsampleID = paste0("invalid-", 1:4), sampleID = paste0("sample-", 1:4),
  proportionIdentified = c(NA_real_, -0.1, 0, 1.1))
expect(all(mos_normalize_sorting(invalid_props)$expansion_status == "held_invalid_proportion"),
       "missing, negative, zero, and greater-than-one expansion proportions must all be held")

zero_trapping <- trapping[1:2, ]
zero_trapping$targetTaxaPresent <- "N"
zero_trapping$sampleID <- NA_character_
empty_sorting <- tibble::tibble(subsampleID = character(), sampleID = character(), proportionIdentified = numeric())
empty_ident <- tibble::tibble(subsampleID = character(), scientificName = character(), taxonRank = character(),
                              sex = character(), individualCount = numeric())
zero_bundle <- mos_build_bundle(list(mos_trapping = zero_trapping, mos_sorting = empty_sorting,
                                     mos_expertTaxonomistIDProcessed = empty_ident), "ZERO")
expect(nrow(zero_bundle$obs) == 0L && zero_bundle$meta$n_zero_catch == 2L,
       "an all-zero site must remain an eligible opportunity-complete bundle")
zero_acc <- mos_accum(zero_bundle$obs, zero_bundle$effort, perms = 8)
expect(nrow(zero_acc) == 2L && all(zero_acc$richness == 0),
       "an all-zero site accumulation must retain sampled opportunities at richness zero")
zero_pulse <- pulse_phenology(zero_bundle$obs, zero_bundle$effort_week)
expect(nrow(zero_pulse) >= 1L && all(zero_pulse$index == 0),
       "an all-zero site pulse must show sampled weeks at zero rather than disappear")

bad_sort <- dplyr::bind_rows(sorting, tibble::tibble(
  subsampleID = "sub-night", sampleID = "sample-night", proportionIdentified = 0.25))
errored <- tryCatch({ mos_normalize_sorting(bad_sort); FALSE }, error = function(e) TRUE)
expect(errored, "conflicting duplicate subsample mappings must fail closed")

# pulse_peak: a one-year spike must not beat a multi-year median peak
pk <- data.frame(week = 20:23, index = c(5, 9, 50, 4), q25 = 0, q75 = 0, n_years = c(3L, 4L, 1L, 4L))
pp <- pulse_peak(pk)
expect(identical(pp$week, 21L) && identical(pp$n_years, 4L) && identical(pp$years_total, 4L),
       "the peak week needs at least half the trapped years behind it")
expect(identical(pulse_peak(data.frame(week = 30L, index = 2, q25 = 2, q75 = 2, n_years = 1L))$years_total, 1L),
       "a one-season site still gets a peak, flagged as one season")
pk10 <- data.frame(week = 30:32, index = c(8, 3, 2), q25 = 0, q75 = 0, n_years = c(2L, 5L, 5L))
attr(pk10, "years_trapped") <- 10L
pp10 <- pulse_peak(pk10)
expect(identical(pp10$week, 31L) && identical(pp10$years_total, 10L),
       "the support denominator is the years the site was trapped, not the best week's count")
expect(identical(peak_support_text(pp10), "the median of the 5 years that week was trapped (of 10 years with trapping)"),
       "the peak sentence names the week's years and the site's years")
pk2 <- data.frame(week = 30:31, index = c(8, 3), q25 = 0, q75 = 0, n_years = c(2L, 1L))
expect(identical(pulse_peak(pk2)$n_years, 2L) && grepl("average of the 2 years", peak_support_text(pulse_peak(pk2))),
       "a peak resting on two years says so instead of calling it a median")
expect(!chao2_collections(tibble::tibble(scientificName = c("a", "b", "b", "c", "c"), occ_id = as.character(1:5),
  is_target = TRUE, is_species = TRUE), n_occ = 10)$unstable, "Chao2 with one singleton has nothing to extrapolate, so it is not flagged volatile")
bp <- pulse_phenology(bundle$obs, bundle$effort_week)
expect(all(bp$q25 <= bp$index & bp$index <= bp$q75) && all(bp$q25 >= 0), "the pulse band is the 25th to 75th percentile and never below zero")
cy <- catch_by_year(bundle$obs, "Aedes albopictus", bundle$effort_week, bundle$effort)
expect(nrow(cy) == 1L && abs(cy$index - 10) < 1e-9 && !cy$raw, "the yearly chart divides catch by that year's resolved effort")
cz <- catch_by_year(bundle$obs, "Culex pipiens", bundle$effort_week, bundle$effort)
expect(nrow(cz) == 1L && cz$mosquitoes == 0, "a year with effort and no catch of the species is a zero, not a gap")
ch <- chao2_collections(tibble::tibble(scientificName = c("a", "b", "c", "c"), occ_id = c("1", "2", "3", "4"),
  is_target = TRUE, is_species = TRUE), n_occ = 10)
expect(abs(ch$chao2 - (3 + 0.9 * 2 * 1 / (2 * 2))) < 0.051, "Chao2 point estimate uses the bias-corrected (Q2 + 1) form")

# ---- season_phase: off season = a night-only event at 3 or fewer plots at a core site
season_trap <- function(site_events) {
  rows <- lapply(seq_len(nrow(site_events)), function(i) {
    e <- site_events[i, ]
    tibble::tibble(uid = paste0(e$event, "-", e$plot, "-", e$nod), eventID = e$event, sampleID = NA_character_,
      plotID = e$plot, setDate = "2018-05-01T18:00:00Z",
      collectDate = if (e$nod == "night") "2018-05-02T06:00:00Z" else "2018-05-02T18:00:00Z",
      trapHours = 12, nightOrDay = e$nod, targetTaxaPresent = "N", samplingImpractical = e$si,
      sampleCondition = NA_character_, fanStatus = NA_character_, catchCupStatus = NA_character_, CO2Status = NA_character_)
  })
  dplyr::bind_rows(rows)
}
ev <- tibble::tibble(
  event = c(rep("off3", 3), rep("field4", 4), "mixed", "mixed", rep("missed", 5)),
  plot = c("P1", "P2", "P3", "P1", "P2", "P3", "P4", "P1", "P1", "P1", "P2", "P3", "P4", "P5"),
  nod = c(rep("night", 7), "night", "day", rep("night", 5)),
  si = c(rep(NA, 9), NA, NA, NA, "logistical", "logistical"))
core_eff <- mos_build_effort(season_trap(ev), "CPER")
core_eff$denominator_ok <- core_eff$valid_effort; core_eff$zero_catch <- core_eff$valid_effort
core_eff$target_count <- 0; core_eff$unavailable_days <- 0
phase <- setNames(mos_season_phase(core_eff), core_eff$eventID)
expect(all(phase[names(phase) == "off3"] == "off"), "a core-site event of 3 night-only plots is off season")
expect(all(phase[names(phase) == "field4"] == "field"), "4 plots is a field bout")
expect(all(phase[names(phase) == "mixed"] == "field"), "an event with a day interval is a field bout")
expect(all(phase[names(phase) == "missed"] == "field"), "plots count over every row of the event, so missed plots keep a field bout a field bout")
expect(all(mos_season_phase(mos_build_effort(season_trap(ev[1:3, ]), "TEST")) == "field"), "only core sites trap off season")
core_eff$season_phase <- mos_season_phase(core_eff)
cw <- mos_effort_week(core_eff)
expect(sum(cw$off_hours) == 36 && sum(cw$night_hours) == 12 * 4 + 12 + 12 * 3 && sum(cw$day_hours) == 12,
       "off-season hours leave the night/day split; missed intervals add nothing")
v2_like <- list(effort = core_eff[, setdiff(names(core_eff), "season_phase")],
                effort_week = cw[, c("year", "week", "opportunities", "zero_catches", "unavailable_days", "effort_days")])
v2_fixed <- mos_bundle_effort_fields(v2_like)
expect(identical(v2_fixed$effort$season_phase, core_eff$season_phase) &&
         isTRUE(all.equal(as.data.frame(v2_fixed$effort_week[, MOS_EFFORT_WEEK_V3]), as.data.frame(cw[, MOS_EFFORT_WEEK_V3]))),
       "a v2 bundle gains the same season_phase and effort_week split the producer writes")

# ---- mos_year_index: night index, pooled index, thin years and pending notes
yi_eff <- tibble::tibble(
  effort_id = letters[1:8], year = c(2016L, 2016L, 2017L, 2017L, 2018L, 2018L, 2019L, 2017L), week = 20L,
  nightOrDay = c("night", "day", "night", "day", "night", "night", "night", "night"),
  season_phase = c("field", "field", "field", "field", "field", "off", "field", "field"),
  trapHours = c(12, 12, 12, 12, 12, 12, 6, 12), target_count = c(6, 1, 3, 0, 2, 0, 0, 0),
  valid_effort = TRUE, denominator_ok = c(rep(TRUE, 7), FALSE), targetTaxaPresent = c("Y", "Y", "Y", "N", "Y", "N", "N", "Y"))
yi_eff$effort_days <- yi_eff$trapHours / 24
yi_eff$zero_catch <- yi_eff$denominator_ok & yi_eff$target_count == 0
yi_eff$unavailable_days <- ifelse(yi_eff$denominator_ok, 0, yi_eff$effort_days)
yi_obs <- tibble::tibble(effort_id = c("a", "b", "c", "e"), occ_id = c("a", "b", "c", "e"), year = c(2016L, 2016L, 2017L, 2018L),
  scientificName = "Culex tarsalis", count = c(6, 1, 3, 2), is_target = TRUE, is_species = TRUE, genus = "Culex",
  sex = "F", trapkey = "P1", vernacularName = NA_character_)
yi <- mos_year_index(yi_obs, mos_effort_week(yi_eff), yi_eff)
expect(isTRUE(all.equal(yi$index, c(7, 3, 2, 0))) && isTRUE(all.equal(yi$night_index, c(12, 6, 4, 0))),
       "pooled = catch / 24-hour units; night = 24 x field-season night catch / night hours, the off-season night left out")
expect(identical(yi$thin, c(FALSE, FALSE, FALSE, TRUE)) && grepl("effort units, against a usual 1$", yi$thin_reason[4]),
       "a year under half the site's median effort is thin and says why")
expect(identical(yi$pending_note, c(FALSE, TRUE, FALSE, FALSE)) && yi$pending_positive[2] == 1,
       "a year with 1 pending positive against 1 positive (50%) carries the pending note")
vb <- vector_board(yi_obs, 7, 3.25, night_ids = night_intervals(yi_eff))
expect(isTRUE(all.equal(vb$ubiquity, round(100 * 3 / 5, 1))) && vb$n_night == 5L,
       "ubiquity is the share of resolved night intervals (field and off season) with the species")
expect(isTRUE(all.equal(vector_board(yi_obs, 7, 3.25)$ubiquity, round(100 * 4 / 7, 1))),
       "without night intervals the board keeps the share of all resolved intervals")

# ---- SAMPLING_NOTES: the one source of truth for marks, the modal, PDF and CSV
expect(identical(names(SAMPLING_NOTES), c("site", "start", "end", "kind", "label", "text", "source_label", "source_url")),
       "SAMPLING_NOTES has the suite's columns")
expect(all(nchar(SAMPLING_NOTES$label) <= 40), "every note label is at most 40 characters")
expect(all(lengths(strsplit(SAMPLING_NOTES$text, "\\s+")) <= 30), "every note is one sentence of at most 30 words")
expect(!any(grepl("—", c(SAMPLING_NOTES$label, SAMPLING_NOTES$text))), "notes carry no em dash")
expect(all(SAMPLING_NOTES$kind %in% c("design", "gap", "site", "method")) && all(grepl("^https://", SAMPLING_NOTES$source_url)),
       "every note has a known kind and a NEON source link")
expect(all(SAMPLING_NOTES$site %in% c("all", neon_sites$site)), "every note names a bundled site or all")
puum_lines <- sampling_notes_for("PUUM", 2018:2024)
expect(sum(puum_lines$kind == "method") == 1L && grepl("July 2022", puum_lines$label[puum_lines$kind == "method"]),
       "PUUM gets its own July 2022 canister line, not the network's 2024 one")
mk <- sampling_marks("HARV", data.frame(year = c(2014L, 2016:2024), thin = FALSE))
expect(nrow(mk$bands) == 1L && mk$bands$year == 2015L && abs(mk$bands$x0 - note_x(as.Date("2015-04-01"))) < 1e-9,
       "a missing year inside a documented gap gets a band clipped to the gap's dates")
expect(identical(mk$lines$label, c("1 night per bout from 2018", "CO₂ canisters from 2024")) && isTRUE(all.equal(mk$lines$x, c(2017.5, 2023.5))),
       "design and method changes inside the years shown are dashed lines at their dates")
expect(nrow(sampling_marks("HARV", data.frame(year = 2016:2024, thin = c(rep(FALSE, 4), TRUE, rep(FALSE, 4))))$bands) == 1L,
       "a thin year inside the COVID-19 window gets a band; a normal one does not")

# ---- real-site regressions: RELEASE-2026 values where the old and new numbers differ
if (identical(MOS_RELEASE$release, "RELEASE-2026") && file.exists("data/sites/CPER.rds")) {
  real <- function(site) mos_bundle_effort_fields(readRDS(file.path("data/sites", paste0(site, ".rds"))))
  cper <- real("CPER"); cy18 <- mos_year_index(cper$obs, cper$effort_week, cper$effort); cy18 <- cy18[cy18$year == 2018, ]
  off18 <- with(cper$effort, sum(effort_days[denominator_ok & season_phase == "off" & year == 2018]) / sum(effort_days[denominator_ok & year == 2018]))
  expect(abs(off18 - 0.203) < 0.001 && abs(cy18$index - 9.95) < 0.005 && abs(cy18$night_index - 19.38) < 0.005,
         "CPER 2018: 20.3% of effort off season; pooled 9.95, field-season night 19.38 per 24 trap-hours")
  osbs <- real("OSBS"); oy <- mos_year_index(osbs$obs, osbs$effort_week, osbs$effort)
  pool <- function(y) sum(oy$mosquitoes[oy$year %in% y]) / sum(oy$effort_days[oy$year %in% y])
  ngt <- function(y) 24 * sum(oy$night_catch[oy$year %in% y]) / sum(oy$night_hours[oy$year %in% y])
  expect(round(pool(2016:2017)) == 471 && round(pool(2018:2019)) == 447 && round(ngt(2016:2017)) == 564 && round(ngt(2018:2019)) == 614,
         "OSBS 2016-17 against 2018-19: pooled falls 471 to 447 while night rises 564 to 614")
  abby <- real("ABBY"); ay <- mos_year_index(abby$obs, abby$effort_week, abby$effort); a23 <- ay[ay$year == 2023, ]
  expect(a23$positives == 22 && a23$pending_positive == 19 && isTRUE(a23$pending_note) && abs(a23$index - 3.40) < 0.005,
         "ABBY 2023: 19 of 41 positive intervals pending, so the year carries the pending note")
  onaq <- real("ONAQ"); ny <- mos_year_index(onaq$obs, onaq$effort_week, onaq$effort)
  expect(isTRUE(ny$thin[ny$year == 2020]) && ny$weeks[ny$year == 2020] == 3L && ny$index[ny$year == 2020] == 0,
         "ONAQ 2020 (3 weeks, 9% of its usual effort, zero catch) is a thin year")
  wood <- real("WOOD"); wb <- vector_board(wood$obs, wood$meta$n_occ_attempted, wood$meta$effort_days, night_intervals(wood$effort))
  wb_all <- vector_board(wood$obs, wood$meta$n_occ_attempted, wood$meta$effort_days)
  expect(wb$ubiquity[wb$scientificName == "Culex tarsalis"] == 42.0 && wb_all$ubiquity[wb_all$scientificName == "Culex tarsalis"] == 28.6,
         "WOOD Culex tarsalis: on 42.0% of night intervals, against 28.6% of all intervals")
  harv <- real("HARV"); h17 <- harv$obs[harv$obs$year == 2017, ]
  si17 <- site_incidence(h17, n_occ = sum(harv$effort$denominator_ok & harv$effort$year == 2017))
  expect(si17$T == 484L && length(si17$Y) == 25L && rarefy_incidence(si17$Y, si17$T, 100) == 21.7,
         "HARV 2017: 25 species over 484 intervals rarefy to 21.7 at 100 intervals")
  if (file.exists("data/search_index.rds")) {
    tx <- readRDS("data/search_index.rds")$taxa; ct <- tx[tx$scientificName == "Culex tarsalis" & tx$site %in% c("WOOD", "DCFS"), ]
    expect(ct$total[ct$site == "WOOD"] > ct$total[ct$site == "DCFS"] && ct$activity_index[ct$site == "DCFS"] > ct$activity_index[ct$site == "WOOD"],
           "Culex tarsalis: WOOD has the larger total, DCFS the higher index, so the search ranks by the index")
  }
}

# ---- the floor under a yearly Culex share (culex_share_support) -------------
# It counts the mosquitoes identified (count / expansionFactor), not the
# whole-trap catch: 58 caught at expansion 2 is 29 identified, under the floor.
cx_obs <- function(count, ef) tibble::tibble(is_target = rep(TRUE, length(count)), genus = "Culex",
                                             scientificName = "Culex tarsalis", count = count, expansionFactor = ef)
cx29 <- culex_share_support(cx_obs(c(40, 18), c(2, 2)))
cx30 <- culex_share_support(cx_obs(c(20, 10), c(1, 1)))
cx1 <- culex_share_support(cx_obs(3, 3))
cx0 <- culex_share_support(cx_obs(numeric(0), numeric(0)))
expect(identical(CULEX_SHARE_FLOOR, 30L), "the Culex share floor is 30 mosquitoes identified")
expect(cx29$n == 29 && !cx29$supported && identical(cx29$note, "thin: share rests on 29 mosquitoes (needs 30)"),
       "58 caught at expansion 2 are 29 identified: under the floor, and the note says 29")
expect(cx30$n == 30 && cx30$supported && identical(cx30$note, ""), "30 mosquitoes identified reach the floor, with no note")
expect(cx1$n == 1 && identical(cx1$note, "thin: share rests on 1 mosquito (needs 30)"), "one mosquito identified reads in the singular")
expect(cx0$n == 0 && !cx0$supported && identical(cx0$note, ""), "no catch carries no floor note; it has its own")

# ---- the site's stated climate driver (R/climate.R) --------------------------
# The lead driver comes from the site's climate setting through the stated
# table, never from a search. Thin years are not used.
source("R/climate.R")
clim_b <- climate_load("data/climate.rds")
clim_feed <- readRDS("data/annual_signals.rds")
clim_feed <- clim_feed[clim_feed$signal == "mosq_activity_night", ]
clim_y <- clim_feed[clim_feed$site == "SRER" & !clim_feed$thin & is.finite(clim_feed$value), c("year", "value")]
clim_t <- climate_driver_test(clim_b, "SRER", "mosq_activity", clim_y, explore = c(precip_gs = 0L, temp_summer = 0L), nperm = 300L)
clim_l <- climate_card_lines(clim_t, "Night activity", "mosquitoes")
expect(identical(clim_t$setting$setting, "monsoon_desert") &&
         identical(clim_t$links$driver[clim_t$links$role == "lead"], "precip_monsoon") &&
         identical(clim_t$links$lag[clim_t$links$role == "lead"], 0L) &&
         grepl("Expected main driver: July to September rain", clim_l$driver, fixed = TRUE),
       "Santa Rita's mosquito card must state July to September rain of the same year")
expect(!any(clim_feed$year[clim_feed$site == "SRER" & clim_feed$thin] %in% as.integer(strsplit(clim_t$links$years[1], ",")[[1]])),
       "thin years must not enter the driver test")
expect(!grepl("drives|causes|explains", paste(unlist(clim_l), collapse = " ")),
       "the card must never say drives, causes or explains")
expect(all(clim_t$links$tier[clim_t$links$role != "lead"] != "supported"),
       "a second or explored driver must never read as supported")
lp <- label_positions(c(248, 258, 24, 455), c(-3.9, -4.2, -4.2, 23.8))
expect(lp[1] != lp[2] && identical(label_positions(10, 3), "top center"),
       "label_positions must put the years of close points on different sides")

cat("OK: Mosquito opportunity, zero-catch, expansion, richness, accumulation, season, Culex share floor, sampling-note and climate-driver contracts passed.\n")
