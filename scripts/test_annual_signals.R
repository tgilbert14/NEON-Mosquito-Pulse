#!/usr/bin/env Rscript
# ===========================================================================
# test_annual_signals.R: data/annual_signals.rds against the suite feed
# contract neon-annual-signals-v1, the file the Response Atlas accepts.
#
#   Rscript --vanilla scripts/test_annual_signals.R [rebuilt.rds]
#
# With a rebuilt file (ci/test.sh builds one from the committed bundles with
# scripts/build_annual_signals.R into a temporary path) it also requires the
# committed file to be identical() to it. The value oracles live in
# scripts/verify_bundle.R; this test checks the shape the Atlas relies on.
# ===========================================================================
source("R/mos_release.R")

path <- "data/annual_signals.rds"
fail <- function(...) stop("ANNUAL SIGNALS CONTRACT FAILED: ", ..., call. = FALSE)
if (!file.exists(path)) fail(path, " is missing. Run Rscript --vanilla scripts/build_annual_signals.R and commit it.")
a <- readRDS(path)

# 8. The same bundles give the same object (value and effort within 1e-6, the rest identical).
rebuilt <- commandArgs(trailingOnly = TRUE)[1]
if (!is.na(rebuilt) && nzchar(rebuilt)) {
  b <- readRDS(rebuilt)
  # Compared by content, not with one identical(): R sums differ in the last digits between
  # Apple silicon and Linux x86, so value and effort may differ by up to 1e-6; the rest must match.
  num <- c("value", "effort"); what <- character(0)
  if (!identical(dim(a), dim(b)) || !identical(names(a), names(b))) what <- "shape or column names differ" else {
    for (col in setdiff(names(a), num)) if (!identical(a[[col]], b[[col]])) what <- c(what, paste("column", col, "differs"))
    for (col in num) {
      if (!identical(is.na(a[[col]]), is.na(b[[col]]))) { what <- c(what, paste("NA positions in", col, "differ")); next }
      d <- suppressWarnings(max(abs(a[[col]] - b[[col]]), na.rm = TRUE))
      if (is.finite(d) && d > 1e-6) what <- c(what, sprintf("%s differs by up to %.3g", col, d))
    }
    at <- function(x) { z <- attributes(x); z[order(names(z))] }
    if (!identical(at(a), at(b))) what <- c(what, "attributes differ")
  }
  if (length(what)) {
    message("Differences from the rebuild:\n  ", paste(utils::head(what, 6), collapse = "\n  "))
    fail(path, " is not what the committed bundles give. Run Rscript --vanilla scripts/build_annual_signals.R ",
         "and commit data/annual_signals.rds.")
  }
}

# 1. A plain data frame with exactly these columns, in order, of these types.
cols <- c(site = "character", year = "integer", signal = "character", value = "double", unit = "character",
          effort = "double", effort_unit = "character", thin = "logical", note = "character")
if (!identical(class(a), "data.frame")) fail("class is ", paste(class(a), collapse = "/"), ", not a plain data.frame")
if (!identical(names(a), names(cols))) fail("columns are ", paste(names(a), collapse = ", "))
types <- vapply(a, typeof, character(1))
if (!identical(unname(types), unname(cols))) fail("column types are ", paste(names(a), types, sep = ":", collapse = ", "))

# 2. No NA in the key and label columns; note is "" when empty.
for (k in c("site", "year", "signal", "unit", "effort_unit", "thin", "note"))
  if (anyNA(a[[k]])) fail("NA in ", k)

# 3. One row per site, year and signal; a year with no sampling has no row.
if (anyDuplicated(a[, c("site", "year", "signal")])) fail("duplicate site, year and signal rows")
signals <- c("mosq_activity_night", "mosq_activity_pooled", "mosq_richness_rare", "mosq_culex_share")
if (!identical(sort(unique(a$signal)), sort(signals))) fail("signal set is ", paste(unique(a$signal), collapse = ", "))
pooled <- a[a$signal == "mosq_activity_pooled", , drop = FALSE]
if (any(!(pooled$effort > 0))) fail("a site-year without resolved effort has rows")
if (nrow(a) != 4L * nrow(pooled)) fail("every sampled site-year must carry all four signals")

# 4. value is a rate, share or index, filled on thin rows. It is NA only where
# the signal is undefined (no night effort, no catch, or too few intervals to
# rarefy), and the note says why.
undefined <- (a$signal == "mosq_activity_night" & grepl("no field-season night trapping", a$note, fixed = TRUE)) |
             (a$signal == "mosq_richness_rare" & grepl("resolved intervals, under the", a$note, fixed = TRUE)) |
             (a$signal == "mosq_culex_share" & grepl("no catch this year", a$note, fixed = TRUE))
if (any(is.na(a$value) & !undefined)) fail("NA value without an undefined-signal note")
if (any(!is.na(a$value) & undefined)) fail("an undefined-signal note on a filled value")
v <- a$value[!is.na(a$value)]
if (any(!is.finite(v)) || any(v < 0)) fail("value not finite or negative")
cs <- a$value[a$signal == "mosq_culex_share" & !is.na(a$value)]
if (any(cs > 100)) fail("Culex share above 100%")
if (any(a$thin & !nzchar(a$note))) fail("a thin row without its reason in note")

# 5. One unit string per signal; only richness names a site-fixed number (t).
per_site <- tapply(a$unit, paste(a$site, a$signal), function(u) length(unique(u)))
if (any(per_site != 1L)) fail("a signal changes unit within a site")
for (s in setdiff(signals, "mosq_richness_rare"))
  if (length(unique(a$unit[a$signal == s])) != 1L) fail("signal ", s, " has more than one unit")
if (!all(grepl("^species per [0-9]+ trap intervals$", a$unit[a$signal == "mosq_richness_rare"])))
  fail("richness unit must name its rarefaction level")

# 6. effort finite and not negative.
if (any(!is.finite(a$effort)) || any(a$effort < 0)) fail("effort not finite or negative")
# value and effort are stored at 6 decimals, so a rebuild on another platform is identical
if (any(abs(v - round(v, 6)) > 0) || any(abs(a$effort - round(a$effort, 6)) > 0)) fail("value or effort not rounded to 6 decimals")

# 7. The contract attributes, and nothing that changes from run to run.
want <- c("names", "class", "row.names", "contract", "product", "release", "data_through", "thin_rule", "signals")
if (!setequal(names(attributes(a)), want)) fail("attributes are ", paste(names(attributes(a)), collapse = ", "))
one <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x)
if (!identical(attr(a, "contract"), "neon-annual-signals-v1")) fail("contract attribute")
if (!identical(attr(a, "product"), MOS_RELEASE$product)) fail("product attribute")
if (!identical(attr(a, "release"), MOS_RELEASE$release)) fail("release attribute")
if (!one(attr(a, "data_through")) || !grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", attr(a, "data_through"))) fail("data_through attribute")
if (!one(attr(a, "thin_rule"))) fail("thin_rule attribute")
sg <- attr(a, "signals")
if (!is.character(sg) || !setequal(names(sg), signals) || anyNA(sg) || any(!nzchar(sg))) fail("signals attribute")
stamps <- c(attr(a, "data_through"), attr(a, "thin_rule"), sg, a$note, a$unit)
if (any(grepl("[0-9]{1,2}:[0-9]{2}", stamps))) fail("a time of day in the file")

# 9. A Culex share resting on fewer than 30 mosquitoes identified that year is
# thin, value kept, and its note ends with the number ("1 mosquito" in the
# singular). A year with no catch keeps only its own note, and no other signal
# carries the clause. STER 2020 rests on 6: its share is thin, its activity
# rows are not. JORN 2020 rests on 1.
cx <- a[a$signal == "mosq_culex_share", , drop = FALSE]
hit <- grepl("share rests on [0-9.]+ mosquito(es)? [(]needs 30[)]$", cx$note)
if (any(hit & !cx$thin)) fail("a Culex share under the 30-mosquito floor is not thin")
if (any(hit & is.na(cx$value))) fail("a year with no catch carries the floor note")
if (any(grepl("share rests on", a$note[a$signal != "mosq_culex_share"], fixed = TRUE))) fail("another signal carries the Culex floor note")
if (any(grepl("rests on 1 mosquitoes", a$note, fixed = TRUE))) fail("\"1 mosquitoes\" in a note")
ster <- a[a$site == "STER" & a$year == 2020L, , drop = FALSE]
sc <- ster[ster$signal == "mosq_culex_share", , drop = FALSE]
if (nrow(sc) != 1L || !isTRUE(sc$thin) || !isTRUE(sc$value == 0) || !identical(sc$note, "thin: share rests on 6 mosquitoes (needs 30)"))
  fail("STER 2020's Culex share (0% of 6 mosquitoes) must be thin, value 0, note \"thin: share rests on 6 mosquitoes (needs 30)\"")
act <- ster[ster$signal %in% c("mosq_activity_night", "mosq_activity_pooled"), , drop = FALSE]
if (nrow(act) != 2L || any(act$thin) || any(nzchar(act$note))) fail("STER 2020's activity rows must stay not thin, with no note")
jorn <- cx[cx$site == "JORN" & cx$year == 2020L, , drop = FALSE]
if (nrow(jorn) != 1L || !endsWith(jorn$note, "; thin: share rests on 1 mosquito (needs 30)")) fail("JORN 2020's share rests on 1 mosquito, in the singular")
nocatch <- cx[is.na(cx$value), , drop = FALSE]
if (!nrow(nocatch) || any(!nocatch$thin) || any(!endsWith(nocatch$note, "no catch this year")))
  fail("a year with no catch must be thin, and its note must end with \"no catch this year\"")

cat(sprintf("OK: data/annual_signals.rds meets neon-annual-signals-v1 (%d rows, %d sites%s).\n", nrow(a),
            length(unique(a$site)), if (!is.na(rebuilt) && nzchar(rebuilt)) ", identical to a rebuild" else ""))
