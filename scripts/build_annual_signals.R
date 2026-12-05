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
# year; value stays filled and note says why. A year in which 20% or more of
# the known-positive intervals still await identification says so in note.
# Run: Rscript --vanilla scripts/build_annual_signals.R
# ===========================================================================
suppressWarnings(suppressMessages({ library(dplyr); library(tibble) }))
source("R/mos_release.R")
source("R/mos_bundle_contract.R")
source("R/mos_helpers.R")

RICHNESS_FLOOR <- 100L
files <- sort(list.files("data/sites", pattern = "[.]rds$", full.names = TRUE))
if (!length(files)) stop("No site bundles in data/sites; run scripts/bundle_mos_data.R first.", call. = FALSE)

thin_note <- function(weeks, med_w, eff, med_e, what) {
  tw <- weeks < YEAR_THIN_SHARE * med_w; te <- eff < YEAR_THIN_SHARE * med_e
  ifelse(tw & te, sprintf("thin: %d sampled weeks and %s units of %s, against a site median of %s weeks and %s units",
                          weeks, fmt_num1(eff), what, fmt_num1(med_w), fmt_num1(med_e)),
  ifelse(tw, sprintf("thin: %d sampled weeks, against a site median of %s", weeks, fmt_num1(med_w)),
  ifelse(te, sprintf("thin: %s units of %s, against a site median of %s", fmt_num1(eff), what, fmt_num1(med_e)), "")))
}
join_notes <- function(...) { x <- cbind(...); apply(x, 1, function(r) paste(r[nzchar(r)], collapse = "; ")) }

rows <- list()
for (f in files) {
  site <- sub("[.]rds$", "", basename(f))
  b <- mos_bundle_effort_fields(readRDS(f))
  yt <- mos_year_index(b$obs, b$effort_week, b$effort)
  if (is.null(yt) || !nrow(yt)) next
  med_w <- stats::median(yt$weeks)
  pend <- ifelse(yt$pending_note, sprintf("%d of %d positive intervals still await identification, so the activity is likely low",
                                          as.integer(yt$pending_positive), as.integer(yt$positives + yt$pending_positive)), "")

  # pooled activity and Culex share: all resolved intervals
  eff <- yt$effort_days; med_e <- stats::median(eff)
  tn_pool <- thin_note(yt$weeks, med_w, eff, med_e, "effort")
  pooled <- data.frame(site = site, year = yt$year, signal = "mosq_activity_pooled", value = yt$index,
    unit = "mosquitoes per 24 trap-hours, day and night", effort = eff, effort_unit = "24 trap-hours",
    thin = nzchar(tn_pool), note = join_notes(tn_pool, pend), stringsAsFactors = FALSE)

  # night activity: field-season night intervals; its own effort decides thin
  ne <- yt$night_hours / 24; ne[!is.finite(ne)] <- 0
  med_ne <- stats::median(ne[ne > 0])
  tn_night <- ifelse(ne > 0, thin_note(yt$weeks, med_w, ne, med_ne, "night effort"), "no field-season night trapping")
  night <- data.frame(site = site, year = yt$year, signal = "mosq_activity_night", value = yt$night_index,
    unit = "mosquitoes per 24 trap-hours, field-season night", effort = ne, effort_unit = "24 trap-hours",
    thin = nzchar(tn_night), note = join_notes(tn_night, pend), stringsAsFactors = FALSE)

  # Culex share of the year's whole-trap catch
  culex <- vapply(yt$year, function(y) {
    gs <- genus_share(b$obs[b$obs$year %in% y, , drop = FALSE])
    if (is.null(gs) || !nrow(gs) || !(sum(gs$total) > 0)) NA_real_ else 100 * sum(gs$total[gs$genus %in% "Culex"]) / sum(gs$total)
  }, numeric(1))
  culex_row <- data.frame(site = site, year = yt$year, signal = "mosq_culex_share", value = culex,
    unit = "% of whole-trap catch", effort = eff, effort_unit = "24 trap-hours",
    thin = nzchar(tn_pool), note = join_notes(tn_pool, ifelse(is.na(culex), "no catch this year", "")), stringsAsFactors = FALSE)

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

out <- dplyr::bind_rows(rows)
out$year <- as.integer(out$year)
out$signal <- as.character(out$signal)
out <- out[order(out$site, out$signal, out$year, method = "radix"), , drop = FALSE]
rownames(out) <- NULL
attr(out, "release") <- MOS_RELEASE$release
attr(out, "method") <- paste(
  "Built by scripts/build_annual_signals.R from the committed RELEASE bundles with the app's own functions.",
  "Night activity uses field-season night intervals (season_phase field, nightOrDay night); off season is a",
  "night-only bout at 3 or fewer plots at a core site. thin: weeks or the row's effort under half the site's median year.")
saveRDS(out, "data/annual_signals.rds", compress = "xz", version = 3)
cat(sprintf("Wrote data/annual_signals.rds: %d rows, %d sites, %d site-years, %d thin night rows, %d NA richness rows\n",
            nrow(out), dplyr::n_distinct(out$site), nrow(unique(out[, c("site", "year")])),
            sum(out$thin[out$signal == "mosq_activity_night"]), sum(is.na(out$value[out$signal == "mosq_richness_rare"]))))
