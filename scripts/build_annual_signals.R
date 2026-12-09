#!/usr/bin/env Rscript
# ===========================================================================
# build_annual_signals.R: the yearly mosquito signals the Cross-Product
# Response Atlas reads, as one long table in data/annual_signals.rds.
#
# Columns: site, year, signal, value, unit, effort, effort_unit, thin, note.
# One row per site, year and signal for every year with resolved effort, built
# with the app's own functions (mos_year_index, site_incidence,
# rarefy_incidence, genus_share) from the committed bundles only:
#   mosq_activity_night   24 x field-season night catch / night trap-hours.
#                         From 2018 a bout drops its second night and daytime
#                         rose from about 23% to 34% of hours, so this is the
#                         series to compare across years.
#   mosq_activity_pooled  whole-trap catch / resolved 24-hour units, day and
#                         night, field and off season (the app's headline unit)
#   mosq_richness_rare    species richness rarefied to t resolved intervals,
#                         t = max(100, the site's fewest intervals in a year);
#                         NA in a year with fewer than t intervals
#   mosq_culex_share      Culex share of the whole-trap catch, %
# effort is trap-hours / 24 of the intervals behind the value. thin is TRUE
# when the year's sampled weeks or that effort are under half the site's median
# year; value stays filled and note says why. A Culex share is also thin when it
# rests on fewer than 30 mosquitoes identified that year (each record's count
# divided by its expansionFactor; CULEX_SHARE_FLOOR and culex_share_support()
# in R/mos_helpers.R), and note gives the number. A year in which 20% or more of
# the known-positive samples have no species identification says so in note.
# value is NA only where the signal is undefined: richness in a year with fewer
# than t intervals (thin, note says so) and Culex share in a year with no catch.
#
# The file meets the suite feed contract neon-annual-signals-v1: a plain data
# frame with the columns above in that order, attributes contract, product,
# release, data_through, thin_rule and signals, and nothing that changes from
# run to run, so the same bundles always give the same object. value and
# effort are rounded to 6 decimals before anything reads them: sums of doubles
# differ in the last bits between platforms (R accumulates in long double, which
# is 80-bit on x86_64 Linux and 64-bit on Apple silicon), and the rounding keeps
# a Linux rebuild within 1e-6 of a file built on a Mac.
# Run: Rscript --vanilla scripts/build_annual_signals.R [output.rds]
# (default data/annual_signals.rds; ci/test.sh rebuilds into a temporary file
# and compares it with the committed one by content)
# ===========================================================================
suppressWarnings(suppressMessages({ library(dplyr); library(tibble) }))
source("R/mos_release.R")
source("R/mos_bundle_contract.R")
source("R/mos_helpers.R")

RICHNESS_FLOOR <- 100L
out_path <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(out_path) || !nzchar(out_path)) out_path <- "data/annual_signals.rds"
files <- sort(list.files("data/sites", pattern = "[.]rds$", full.names = TRUE))
if (!length(files)) stop("No site bundles in data/sites; run scripts/bundle_mos_data.R first.", call. = FALSE)

thin_note <- function(weeks, med_w, eff, med_e, what, coverage = NA_real_) {
  tw <- weeks < YEAR_THIN_SHARE * med_w; te <- eff < YEAR_THIN_SHARE * med_e
  tc <- is.finite(coverage) & coverage < YEAR_THIN_SHARE & !tw & !te
  ifelse(tc, sprintf("thin: trapping covered %.0f%% of this site's usual season", 100 * coverage),
  ifelse(tw & te, sprintf("thin: %s sampled and %s units of %s, against a site median of %s weeks and %s units",
                          weeks_txt(weeks), fmt_num1(eff), what, fmt_num1(med_w), fmt_num1(med_e)),
  ifelse(tw, sprintf("thin: %s sampled, against a site median of %s", weeks_txt(weeks), fmt_num1(med_w)),
  ifelse(te, sprintf("thin: %s units of %s, against a site median of %s", fmt_num1(eff), what, fmt_num1(med_e)), ""))))
}
join_notes <- function(...) { x <- cbind(...); apply(x, 1, function(r) paste(r[nzchar(r)], collapse = "; ")) }

rows <- list(); through <- character(0)
for (f in files) {
  site <- sub("[.]rds$", "", basename(f))
  b <- mos_bundle_effort_fields(readRDS(f))
  through <- c(through, as.character(b$meta$data_through %||% NA_character_))
  yt <- mos_year_index(b$obs, b$effort_week, b$effort)
  if (is.null(yt) || !nrow(yt)) next
  med_w <- stats::median(yt$weeks)
  pend <- ifelse(yt$pending_note, sprintf("%d of %d positive samples have no species identification in this release, so species counts for this year are low",
                                          as.integer(yt$pending_positive), as.integer(yt$positives + yt$pending_positive)), "")

  # pooled activity and Culex share: all resolved intervals
  eff <- round(yt$effort_days, 6); med_e <- stats::median(eff)
  tn_pool <- thin_note(yt$weeks, med_w, eff, med_e, "effort", yt$coverage)
  pooled <- data.frame(site = site, year = yt$year, signal = "mosq_activity_pooled", value = yt$index,
    unit = "mosquitoes per 24 trap-hours, day and night", effort = eff, effort_unit = "24 trap-hours",
    thin = nzchar(tn_pool), note = join_notes(tn_pool, pend), stringsAsFactors = FALSE)

  # night activity: field-season night intervals; its own effort decides thin
  ne <- round(yt$night_hours / 24, 6); ne[!is.finite(ne)] <- 0
  med_ne <- stats::median(ne[ne > 0])
  tn_night <- ifelse(ne > 0, thin_note(yt$weeks, med_w, ne, med_ne, "night effort", yt$coverage), "no field-season night trapping")
  night <- data.frame(site = site, year = yt$year, signal = "mosq_activity_night", value = yt$night_index,
    unit = "mosquitoes per 24 trap-hours, field-season night", effort = ne, effort_unit = "24 trap-hours",
    thin = nzchar(tn_night), note = join_notes(tn_night, pend), stringsAsFactors = FALSE)

  # Culex share of the year's whole-trap catch
  culex <- vapply(yt$year, function(y) {
    gs <- genus_share(b$obs[b$obs$year %in% y, , drop = FALSE])
    if (is.null(gs) || !nrow(gs) || !(sum(gs$total) > 0)) NA_real_ else 100 * sum(gs$total[gs$genus %in% "Culex"]) / sum(gs$total)
  }, numeric(1))
  # The floor: a share resting on fewer than CULEX_SHARE_FLOOR mosquitoes
  # identified that year (count / expansionFactor, culex_share_support() in
  # R/mos_helpers.R) is thin, value kept. A year with no catch keeps its own note.
  sup <- lapply(yt$year, function(y) culex_share_support(b$obs[b$obs$year %in% y, , drop = FALSE]))
  under <- !is.na(culex) & !vapply(sup, function(s) s$supported, logical(1))
  floor_note <- ifelse(under, vapply(sup, function(s) s$note, character(1)), "")
  culex_row <- data.frame(site = site, year = yt$year, signal = "mosq_culex_share", value = culex,
    unit = "% of whole-trap catch", effort = eff, effort_unit = "24 trap-hours",
    thin = nzchar(tn_pool) | is.na(culex) | under,
    note = join_notes(tn_pool, ifelse(is.na(culex), "no catch this year", floor_note)), stringsAsFactors = FALSE)

  # rarefied richness: incidence over the year's resolved intervals
  res <- b$effort[b$effort$denominator_ok %in% TRUE, , drop = FALSE]
  T_y <- as.integer(table(factor(res$year, levels = yt$year)))
  t_site <- max(RICHNESS_FLOOR, min(T_y))
  rich <- vapply(seq_along(yt$year), function(i) {
    if (T_y[i] < t_site) return(NA_real_)
    si <- site_incidence(b$obs[b$obs$year %in% yt$year[i], , drop = FALSE], n_occ = T_y[i])
    if (is.null(si)) 0 else rarefy_incidence(si$Y, si$T, t_site)
  }, numeric(1))
  rich_note <- ifelse(T_y < t_site, sprintf("%d resolved intervals, under the %d needed", T_y, t_site),
                      sprintf("rarefied to %d of %d resolved intervals", t_site, T_y))
  rich_row <- data.frame(site = site, year = yt$year, signal = "mosq_richness_rare", value = rich,
    unit = sprintf("species per %d trap intervals", t_site), effort = eff, effort_unit = "24 trap-hours",
    thin = nzchar(tn_pool) | T_y < t_site, note = join_notes(tn_pool, rich_note), stringsAsFactors = FALSE)

  rows[[site]] <- rbind(night, pooled, rich_row, culex_row)
}

out <- as.data.frame(dplyr::bind_rows(rows), stringsAsFactors = FALSE)
out <- data.frame(site = as.character(out$site), year = as.integer(out$year), signal = as.character(out$signal),
                  value = round(as.numeric(out$value), 6), unit = as.character(out$unit), effort = round(as.numeric(out$effort), 6),
                  effort_unit = as.character(out$effort_unit), thin = as.logical(out$thin), note = as.character(out$note),
                  stringsAsFactors = FALSE)
out$note[is.na(out$note)] <- ""
out <- out[order(out$site, out$signal, out$year, method = "radix"), , drop = FALSE]
rownames(out) <- NULL
attr(out, "contract") <- "neon-annual-signals-v1"
attr(out, "product") <- MOS_RELEASE$product
attr(out, "release") <- MOS_RELEASE$release
attr(out, "data_through") <- max(through, na.rm = TRUE)
attr(out, "thin_rule") <- paste(
  "A row is thin when the year's sampled weeks or the row's effort (night effort for night activity) fall under half",
  "the site's median year, when its night trapping covered under half of the site's usual season (4-week periods",
  "weighted by their usual night catch rate), or when the signal cannot be computed for that year.",
  sprintf(paste("A Culex share row is also thin when the share rests on fewer than %d mosquitoes identified that year",
                "(each record's whole-trap count divided by its expansion factor); its value stays."), CULEX_SHARE_FLOOR))
attr(out, "signals") <- c(
  mosq_activity_night = paste(
    "Mosquitoes per 24 trap-hours over field-season night intervals with a resolved catch (24 x night catch / night",
    "trap-hours), comparable across the 2018 change from two nights to one night and a day per bout."),
  mosq_activity_pooled = paste(
    "Mosquitoes per 24 trap-hours over every interval with a resolved catch, day and night, field and off season,",
    "the app's headline unit, which drifts at 2018 because daytime rose from about 23% to 34% of trap-hours."),
  mosq_richness_rare = paste(
    "Species richness from incidence over the year's resolved trap intervals, rarefied to the site's fixed t, the",
    "larger of 100 and its fewest intervals in a year, and NA in a year with fewer than t intervals."),
  mosq_culex_share = "Culex share of the year's whole-trap catch in percent, NA in a year with no catch.")
saveRDS(out, out_path, compress = "xz", version = 3)
cat(sprintf("Wrote %s: %d rows, %d sites, %d site-years, %d thin night rows, %d NA richness rows\n", out_path,
            nrow(out), dplyr::n_distinct(out$site), nrow(unique(out[, c("site", "year")])),
            sum(out$thin[out$signal == "mosq_activity_night"]), sum(is.na(out$value[out$signal == "mosq_richness_rare"]))))
