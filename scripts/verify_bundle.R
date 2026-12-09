#!/usr/bin/env Rscript
# Fail-closed verification of opportunity-complete bundles and deploy bytes.
suppressMessages(library(jsonlite))
`%||%` <- function(a, b) if (is.null(a) || !length(a)) b else a
source("R/mos_release.R")
source("R/site_metadata.R")
problems <- character(0)
note <- function(x) problems[[length(problems)+1L]] <<- x
expected <- sort(unique(as.character(neon_sites$site)))
files <- sort(list.files("data/sites", pattern="[.]rds$", full.names=TRUE))
sites <- sub("[.]rds$", "", basename(files))
if (!identical(sites, expected)) note(sprintf("site roster mismatch missing=[%s] extra=[%s]",
  paste(setdiff(expected, sites), collapse=","), paste(setdiff(sites, expected), collapse=",")))

# samplingImpractical vocabulary, written out here on purpose rather than read
# from R/mos_bundle_contract.R, so the validator does not grade the producer's
# rule with that same rule. NEON User Guide vH Table 1: OK = sampling occurred.
sampled_codes <- c("ok")
impractical_codes <- c("location snow covered","location flooded","temperature low",
                       "logistical","management","extreme weather","other")
# Coverage lag gate (months) against NEON's availableMonths for the release.
# Measured at the first rebuild: raw effort reaches the last available month at
# all 47 sites and the last valid interval trails it by 0 to 2 months (winter
# off-season records). A truncated fetch or a dropped code moves these by years.
max_raw_lag <- 1L
max_valid_lag <- as.integer(Sys.getenv("MOS_MAX_COVERAGE_LAG_MONTHS", "6"))
month_index <- function(x) { x <- as.character(x); as.integer(substr(x,1,4))*12L + as.integer(substr(x,6,7)) }
warnings_out <- character(0)
warn <- function(x) warnings_out[[length(warnings_out)+1L]] <<- x
receipt <- tryCatch(utils::read.csv("data/source-receipt.csv", stringsAsFactors=FALSE), error=function(e)e)
coverage <- if (!inherits(receipt,"error") && all(c("site","available_last_month") %in% names(receipt)))
  setNames(as.character(receipt$available_last_month), receipt$site) else character(0)

# Schema v2 is the bundle as first built for RELEASE-2026; v3 adds season_phase
# and trapType to the effort table and the night/day/off split and
# pending_positive to effort_week. The app derives the v3 fields from a v2
# bundle with the producer's own functions, so either passes, one per roster.
schemas <- c("mosquito-pulse-opportunity-v2", "mosquito-pulse-opportunity-v3")
# Core sites, written out here rather than read from the producer (TOS Protocol
# NEON.DOC.014049vN, Appendix E, Tables 8 and 9): only they trap off season.
core_sites <- c("BONA","CLBJ","CPER","GUAN","HARV","KONZ","NIWO","ONAQ","ORNL","OSBS",
                "PUUM","SCBI","SJER","SRER","TALL","TOOL","UNDE","WOOD","WREF","YELL")
seen_schema <- character(0)
annual_oracle <- list()
totals <- c(rows=0, effort=0, valid=0, zero=0, catch=0, held=0)
index_oracle <- list()
for (file in files) {
  site <- sub("[.]rds$", "", basename(file))
  b <- tryCatch(readRDS(file), error=function(e)e)
  if (inherits(b,"error") || !is.list(b)) { note(paste(site,"unreadable")); next }
  missing <- setdiff(c("obs","effort","traps","effort_week","held_identifications","meta"), names(b))
  if (length(missing)) { note(paste(site,"missing bundle members",paste(missing,collapse=","))); next }
  er <- b$effort; ob <- b$obs
  er_req <- c("effort_id","source_uid","eventID","sampleID","plotID","setDate","collectTimestamp","collectDate","nightOrDay","trapHours","valid_effort",
              "effort_status","effort_days","outcome_status","zero_catch","target_count","protocol_era")
  ob_req <- c("sampleID","effort_id","occ_id","plotID","collectDate","taxonRank","is_species",
              "scientificName","count","is_target","proportionIdentified","expansionFactor")
  er_missing <- setdiff(er_req,names(er)); ob_missing <- setdiff(ob_req,names(ob))
  if (length(er_missing)) note(paste(site,"effort schema incomplete"))
  if (length(ob_missing)) note(paste(site,"observation schema incomplete"))
  if (length(er_missing) || length(ob_missing)) next
  if (!nrow(er) || anyDuplicated(er$effort_id)) note(paste(site,"missing or duplicate effort identity"))
  valid <- er[er$valid_effort %in% TRUE,,drop=FALSE]
  if (!nrow(valid)) note(paste(site,"has no valid opportunities"))
  if (nrow(valid)) {
    identity_ok <- !is.na(valid$source_uid) |
      (!is.na(valid$eventID) & !is.na(valid$plotID) & !is.na(valid$setDate) &
         !is.na(valid$collectTimestamp) & !is.na(valid$nightOrDay))
    if (any(!identity_ok)) note(paste(site,"valid opportunity has incomplete physical identity"))
  }
  if (nrow(valid) && any(!is.finite(valid$trapHours) | valid$trapHours<=0 |
                         abs(valid$effort_days-valid$trapHours/24)>1e-10)) note(paste(site,"invalid effort conversion"))
  if (any(er$zero_catch != (er$outcome_status=="zero_catch"), na.rm=TRUE)) note(paste(site,"zero-catch classification mismatch"))
  if (any(er$zero_catch & !(toupper(substr(er$targetTaxaPresent,1,1)) %in% "N"), na.rm=TRUE)) note(paste(site,"unsupported zero catch"))
  if (nrow(ob)) {
    if (any(!is.finite(ob$count) | ob$count<=0 | !is.finite(ob$proportionIdentified) |
            ob$proportionIdentified<=0 | ob$proportionIdentified>1 |
            abs(ob$expansionFactor-(1/ob$proportionIdentified))>1e-10)) note(paste(site,"invalid expanded catch"))
    if (any(!(ob$effort_id %in% valid$effort_id))) note(paste(site,"catch without valid effort"))
    if (any(ob$occ_id != ob$effort_id)) note(paste(site,"incidence key differs from effort key"))
  }
  schema <- as.character(b$meta$schema_version %||% "")
  if (!identical(as.character(b$meta$release),MOS_RELEASE$release) ||
      !identical(as.character(b$meta$product),MOS_RELEASE$product) ||
      !identical(as.character(b$meta$doi),MOS_RELEASE$doi) ||
      !identical(as.character(b$meta$release_generated),MOS_RELEASE$release_generated) ||
      !(length(schema) == 1L && schema %in% schemas)) note(paste(site,"wrong release identity"))
  seen_schema <- union(seen_schema, schema)
  code <- if ("samplingImpractical" %in% names(er)) tolower(trimws(as.character(er$samplingImpractical))) else rep(NA_character_, nrow(er))
  code[!is.na(code) & !nzchar(code)] <- NA_character_
  unknown <- sort(unique(code[!is.na(code) & !(code %in% c(sampled_codes, impractical_codes))]))
  if (length(unknown)) note(paste(site,"unknown samplingImpractical code(s):",paste(unknown,collapse=",")))
  occurred <- is.na(code) | code %in% sampled_codes
  if (any(occurred & er$effort_status == "not_sampled")) note(sprintf("%s %d interval(s) coded NA/OK (sampling occurred) are classed not_sampled",
    site, sum(occurred & er$effort_status == "not_sampled")))
  if (any(code %in% impractical_codes & er$effort_status != "not_sampled")) note(paste(site,"impractical interval classed as sampled"))
  if (!identical(as.integer(sort(unique(b$meta$years))), as.integer(sort(unique(valid$year[is.finite(valid$year)])))))
    note(paste(site,"meta years differ from the years with valid intervals"))
  if (!(site %in% names(coverage)) || is.na(coverage[[site]]) || !grepl("^[0-9]{4}-[0-9]{2}$", coverage[[site]])) {
    note(paste(site,"source receipt has no NEON availableMonths coverage"))
  } else {
    last_raw <- suppressWarnings(max(er$collectDate, na.rm=TRUE))
    last_valid <- suppressWarnings(max(valid$collectDate, na.rm=TRUE))
    raw_lag <- month_index(coverage[[site]]) - month_index(format(last_raw, "%Y-%m"))
    valid_lag <- month_index(coverage[[site]]) - month_index(format(last_valid, "%Y-%m"))
    if (!is.finite(raw_lag) || raw_lag > max_raw_lag) note(sprintf("%s raw effort ends %s but NEON lists data through %s",
      site, format(last_raw, "%Y-%m"), coverage[[site]]))
    if (!is.finite(valid_lag) || valid_lag > max_valid_lag) note(sprintf("%s valid intervals end %s, %s months before NEON's last available month %s",
      site, format(last_valid, "%Y-%m"), valid_lag, coverage[[site]]))
  }
  held_effort <- sum(b$held_identifications$hold_reason %in% "held_invalid_effort")
  ids <- nrow(ob) + nrow(b$held_identifications)
  if (ids > 0 && held_effort / ids > 0.01) warn(sprintf("%s %.1f%% of identifications are held for invalid effort (%d of %d)",
    site, 100 * held_effort / ids, held_effort, ids))
  # Resolved-effort oracle, rebuilt from the catch rows and NEON's own
  # targetTaxaPresent flag rather than from outcome_status: an interval enters a
  # rate denominator only if it has target catch or NEON recorded no target taxa.
  target <- ob[ob$is_target %in% TRUE,,drop=FALSE]
  species <- target[target$is_species %in% TRUE,,drop=FALSE]
  caught_ids <- unique(as.character(target$effort_id))
  flag_n <- toupper(substr(as.character(valid$targetTaxaPresent),1,1)) %in% "N"
  resolved_oracle <- (valid$effort_id %in% caught_ids) | (flag_n & !(valid$effort_id %in% caught_ids))
  if (!("denominator_ok" %in% names(er)) || !identical(as.logical(valid$denominator_ok), resolved_oracle))
    note(paste(site,"resolved-effort flag differs from the catch/targetTaxaPresent oracle"))
  if ("denominator_ok" %in% names(er) && any(er$denominator_ok & !er$valid_effort, na.rm=TRUE)) note(paste(site,"resolved effort outside valid effort"))
  rs <- valid[resolved_oracle,,drop=FALSE]
  resolved_days <- sum(rs$effort_days)
  if (!isTRUE(all.equal(as.numeric(b$meta$effort_days),resolved_days))) note(paste(site,"meta effort mismatch"))
  if (!identical(as.integer(b$meta$n_occ_attempted),as.integer(nrow(rs)))) note(paste(site,"meta opportunity mismatch"))
  if (!identical(as.integer(b$meta$n_valid_intervals %||% -1L),as.integer(nrow(valid)))) note(paste(site,"meta valid-interval count mismatch"))
  if (!isTRUE(all.equal(as.numeric(b$meta$unavailable_effort_days %||% NA),sum(valid$effort_days)-resolved_days))) note(paste(site,"meta unavailable effort mismatch"))
  if (!identical(as.integer(b$meta$n_zero_catch),as.integer(sum(valid$zero_catch)))) note(paste(site,"meta zero mismatch"))
  ew <- b$effort_week
  if (!isTRUE(all.equal(sum(as.numeric(ew$effort_days)),resolved_days))) note(paste(site,"effort_week does not sum to resolved effort"))
  wk_oracle <- tapply(rs$effort_days, paste(rs$year, rs$week), sum)
  wk_bundle <- setNames(as.numeric(ew$effort_days), paste(ew$year, ew$week))[names(wk_oracle)]
  if (length(wk_oracle) && !isTRUE(all.equal(as.numeric(wk_bundle), as.numeric(wk_oracle)))) note(paste(site,"effort_week differs from the per-week resolved-effort oracle"))
  total_target <- sum(as.numeric(target$count),na.rm=TRUE)
  index_oracle[[site]] <- data.frame(site=site, collections=nrow(rs), effort_days=resolved_days,
    zero_catches=sum(valid$zero_catch), individuals=round(total_target),
    taxa=length(unique(species$scientificName)),
    mos_per_24h=if (resolved_days>0) total_target/resolved_days else NA_real_)
  # Season oracle, written apart from the producer's mos_season_phase(): an event
  # at a core site is off season when it has 3 or fewer plots over all its rows
  # and every sampled interval in it is a night interval.
  off_events <- character(0)
  if (site %in% core_sites) {
    has_ev <- !is.na(er$eventID)
    by_ev <- split(which(has_ev), er$eventID[has_ev])
    off_events <- names(by_ev)[vapply(by_ev, function(i) {
      length(unique(stats::na.omit(er$plotID[i]))) <= 3L &&
        all(tolower(er$nightOrDay[i][er$valid_effort[i] %in% TRUE]) %in% "night")
    }, logical(1))]
  }
  off_row <- !is.na(er$eventID) & er$eventID %in% off_events
  catch_id <- tapply(as.numeric(target$count), as.character(target$effort_id), sum)
  rs$catch <- as.numeric(catch_id[as.character(rs$effort_id)]); rs$catch[is.na(rs$catch)] <- 0
  rs$off <- off_row[match(rs$effort_id, er$effort_id)]
  rs$nod <- tolower(as.character(rs$nightOrDay))
  if (identical(schema, "mosquito-pulse-opportunity-v3")) {
    if (!all(c("season_phase","trapType") %in% names(er))) note(paste(site,"v3 effort lacks season_phase or trapType"))
    else if (!identical(er$season_phase %in% "off", off_row) || any(!(er$season_phase %in% c("field","off"))))
      note(paste(site,"season_phase differs from the off-season oracle"))
    v3_cols <- c("night_hours","night_catch","day_hours","day_catch","off_hours","off_catch","pending_positive")
    if (!all(v3_cols %in% names(ew))) note(paste(site,"v3 effort_week lacks the night/day split")) else {
      key_rs <- paste(rs$year, rs$week); key_ew <- paste(ew$year, ew$week)
      sum_by <- function(x, keep) { s <- tapply(x[keep], key_rs[keep], sum); v <- as.numeric(s[key_ew]); v[is.na(v)] <- 0; v }
      fn <- !rs$off & rs$nod %in% "night"; fd <- !rs$off & rs$nod %in% "day"
      pend_y <- valid[!resolved_oracle & toupper(substr(as.character(valid$targetTaxaPresent),1,1)) %in% "Y",,drop=FALSE]
      pend_n <- as.numeric(table(factor(paste(pend_y$year, pend_y$week), levels = key_ew)))
      want <- list(night_hours = sum_by(rs$trapHours, fn), night_catch = sum_by(rs$catch, fn),
                   day_hours = sum_by(rs$trapHours, fd), day_catch = sum_by(rs$catch, fd),
                   off_hours = sum_by(rs$trapHours, rs$off), off_catch = sum_by(rs$catch, rs$off), pending_positive = pend_n)
      for (k in names(want)) if (!isTRUE(all.equal(as.numeric(ew[[k]]), want[[k]], tolerance = 1e-9)))
        note(paste(site,"effort_week",k,"differs from the resolved-interval oracle"))
    }
  }
  # Yearly oracle for data/annual_signals.rds, from the catch rows and resolved
  # intervals directly (no app function).
  yrs <- sort(unique(rs$year))
  if (length(yrs)) {
    fn <- !rs$off & rs$nod %in% "night"
    yo <- do.call(rbind, lapply(yrs, function(y) {
      i <- rs$year == y; tg <- target[target$year %in% y,,drop=FALSE]; sp <- tg[tg$is_species %in% TRUE,,drop=FALSE]
      tot <- sum(as.numeric(tg$count))
      data.frame(site = site, year = as.integer(y), weeks = length(unique(rs$week[i])), eff = sum(rs$effort_days[i]),
        neff = sum(rs$trapHours[i & fn]) / 24, pooled = sum(rs$catch[i]) / sum(rs$effort_days[i]),
        night = if (sum(rs$trapHours[i & fn]) > 0) 24 * sum(rs$catch[i & fn]) / sum(rs$trapHours[i & fn]) else NA_real_,
        culex = if (tot > 0) 100 * sum(as.numeric(tg$count[tg$genus %in% "Culex"])) / tot else NA_real_,
        ident = round(sum(as.numeric(tg$count) * as.numeric(tg$proportionIdentified)), 6),
        T = sum(i), S = length(unique(sp$scientificName)))
    }))
    half <- function(x) x < 0.5 * stats::median(x)
    base_thin <- half(yo$weeks) | half(yo$eff)
    # Seasonal coverage, recounted here: 4-week periods weighted by their usual
    # field-season night rate over the years that pass the weeks and effort
    # tests; a year covering under half of that season is thin as well.
    cov <- rep(NA_real_, nrow(yo))
    if (sum(!base_thin) >= 3L && any(fn)) {
      per <- (as.integer(rs$week) - 1L) %/% 4L
      h <- tapply(rs$trapHours[fn], list(rs$year[fn], per[fn]), sum); k <- tapply(rs$catch[fn], list(rs$year[fn], per[fn]), sum)
      rate <- 24 * k / h; rate[!(h > 0)] <- NA
      base_rows <- rownames(rate) %in% as.character(yo$year[!base_thin])
      usual <- apply(rate[base_rows, , drop = FALSE], 2, stats::median, na.rm = TRUE)
      usual[!is.finite(usual)] <- 0
      if (sum(usual) > 0) {
        got <- !is.na(rate)
        cy <- as.numeric(got %*% (usual / sum(usual)))
        cov <- cy[match(as.character(yo$year), rownames(rate))]
      }
    }
    thin_cov <- is.finite(cov) & cov < 0.5
    yo$thin_pool <- base_thin | thin_cov
    med_ne <- stats::median(yo$neff[yo$neff > 0])
    yo$thin_night <- half(yo$weeks) | yo$neff < 0.5 * med_ne | !(yo$neff > 0) | thin_cov
    yo$t <- max(100L, min(yo$T))
    annual_oracle[[site]] <- yo
  }
  totals <- totals + c(nrow(ob)+nrow(er),nrow(er),nrow(valid),sum(valid$zero_catch),nrow(ob),nrow(b$held_identifications))
}
if (length(seen_schema) > 1L) note(paste("bundles mix schemas:", paste(sort(seen_schema), collapse = ", ")))

index <- tryCatch(readRDS("data/site_index.rds"), error=function(e)e)
index_required <- c("site","collections","effort_days","zero_catches","individuals","taxa","mos_per_24h")
if (inherits(index,"error") || !is.data.frame(index) || length(setdiff(index_required,names(index))) ||
    !identical(sort(as.character(index$site)),expected)) note("site_index roster or schema mismatch") else {
  if (length(index_oracle) != length(expected)) note("site_index oracle incomplete") else {
    oracle <- do.call(rbind,index_oracle); oracle <- oracle[order(oracle$site),,drop=FALSE]
    observed <- index[order(index$site),index_required,drop=FALSE]
    if (!identical(as.character(observed$site),as.character(oracle$site))) note("site_index order/identity mismatch")
    for (field in setdiff(index_required,"site"))
      if (!isTRUE(all.equal(as.numeric(observed[[field]]),as.numeric(oracle[[field]]),tolerance=1e-10)))
        note(paste("site_index derived mismatch",field))
  }
}
search <- tryCatch(readRDS("data/search_index.rds"), error=function(e)e)
if (inherits(search,"error") || !is.list(search) || !is.data.frame(search$sites) ||
    !identical(sort(as.character(search$sites$site)),expected) ||
    !identical(as.character(search$release %||% ""),MOS_RELEASE$release)) note("search_index roster or release mismatch")
receipt_req <- c("product","release","doi","release_generated","site","trapping_rows","sorting_rows","identification_rows","raw_md5",
                 "available_first_month","available_last_month","available_month_count")
receipt_ok <- !inherits(receipt,"error") && is.data.frame(receipt) && !length(setdiff(receipt_req,names(receipt)))
if (receipt_ok) receipt_ok <- identical(sort(as.character(receipt$site)),expected) &&
  all(!is.na(receipt$release) & receipt$release == MOS_RELEASE$release) &&
  all(!is.na(receipt$product) & receipt$product == MOS_RELEASE$product) &&
  all(!is.na(receipt$doi) & receipt$doi == MOS_RELEASE$doi) &&
  all(!is.na(receipt$release_generated) & receipt$release_generated == MOS_RELEASE$release_generated) &&
  all(!is.na(receipt$raw_md5) & grepl("^[0-9a-f]{32}$",tolower(receipt$raw_md5))) &&
  all(is.finite(receipt$trapping_rows) & receipt$trapping_rows > 0)
if (!receipt_ok) note(paste("source receipt is missing or not exact", MOS_RELEASE$release))
for (path in c("data/cross_site.rds","data/search_index.rds","data/site_climate.rds","data/site_month_clim.rds","data/annual_signals.rds"))
  if (!file.exists(path)) note(paste("missing derived index",path))

# data/annual_signals.rds, the Atlas feed: schema, roster, one row per site,
# year and signal, and every value and thin flag against the yearly oracle.
annual <- tryCatch(readRDS("data/annual_signals.rds"), error=function(e)e)
annual_cols <- c("site","year","signal","value","unit","effort","effort_unit","thin","note")
annual_signals <- c("mosq_activity_night","mosq_activity_pooled","mosq_richness_rare","mosq_culex_share")
if (inherits(annual,"error") || !is.data.frame(annual) || !identical(names(annual), annual_cols)) {
  note("annual_signals schema mismatch")
} else if (!identical(sort(unique(as.character(annual$site))), expected) ||
           !identical(sort(unique(as.character(annual$signal))), sort(annual_signals)) ||
           anyDuplicated(annual[, c("site","year","signal")]) || !is.logical(annual$thin) || anyNA(annual$thin)) {
  note("annual_signals roster, signal set or key mismatch")
} else if (length(annual_oracle) != length(expected)) {
  note("annual_signals oracle incomplete")
} else {
  yo <- do.call(rbind, annual_oracle)
  if (nrow(annual) != 4L * nrow(yo)) note("annual_signals rows differ from the site-years with resolved effort")
  pick <- function(sig) { a <- annual[annual$signal == sig,,drop=FALSE]; a[match(paste(yo$site, yo$year), paste(a$site, a$year)),,drop=FALSE] }
  # the feed rounds value and effort to 6 decimals (so a rebuild on another
  # platform is identical); compare at that precision, NA where NA
  same <- function(x, y) { x <- as.numeric(x); y <- as.numeric(y)
    identical(is.na(x), is.na(y)) && all(abs(x - y) <= 1e-6 * pmax(1, abs(y)), na.rm = TRUE) }
  an <- pick("mosq_activity_night"); ap <- pick("mosq_activity_pooled"); ac <- pick("mosq_culex_share"); ar <- pick("mosq_richness_rare")
  if (anyNA(an$site) || anyNA(ap$site) || anyNA(ac$site) || anyNA(ar$site)) note("annual_signals misses an oracle site-year") else {
    if (!same(ap$value, yo$pooled) || !same(ap$effort, yo$eff)) note("annual_signals pooled activity differs from the oracle")
    if (!same(an$value, yo$night) || !same(an$effort, yo$neff)) note("annual_signals night activity differs from the oracle")
    if (!same(ac$value, yo$culex)) note("annual_signals Culex share differs from the oracle")
    if (!identical(ap$thin, yo$thin_pool)) note("annual_signals thin flag (pooled) differs from the oracle")
    # A Culex share resting on fewer than 30 mosquitoes identified that year
    # (count x proportionIdentified, recounted above) is thin, value kept, and
    # its note ends with that number; a year with no catch keeps its own note.
    cx_floor <- !is.na(yo$culex) & yo$ident < 30
    if (!identical(ac$thin, yo$thin_pool | is.na(yo$culex) | cx_floor)) note("annual_signals Culex share thin flag differs from the oracle")
    cx_n <- suppressWarnings(as.numeric(sub("^.*share rests on ([0-9.]+) mosquito(es)? [(]needs 30[)]$", "\\1", ac$note)))
    if (!identical(!is.na(cx_n), cx_floor) || any(cx_n[cx_floor] != yo$ident[cx_floor]) ||
        any(grepl("rests on 1 mosquitoes", ac$note, fixed = TRUE)) ||
        any(grepl("share rests on", c(an$note, ap$note, ar$note), fixed = TRUE))) note("annual_signals Culex share floor note differs from the oracle")
    if (!identical(an$thin, yo$thin_night)) note("annual_signals thin flag (night) differs from the oracle")
    if (any(ap$thin & !grepl("^thin: ", ap$note)) || any(an$thin & !nzchar(an$note))) note("annual_signals thin row without its reason")
    rich_na <- yo$T < yo$t
    if (!identical(is.na(ar$value), rich_na)) note("annual_signals richness NA rule differs from T < t")
    ok_r <- !rich_na
    if (any(ar$value[ok_r] < 0 | ar$value[ok_r] > yo$S[ok_r] + 0.05)) note("annual_signals rarefied richness outside 0 to observed S")
    full <- ok_r & yo$T == yo$t
    if (any(abs(ar$value[full] - yo$S[full]) > 0.05)) note("annual_signals richness rarefied to every interval differs from observed S")
    if (!identical(ar$thin, yo$thin_pool | rich_na)) note("annual_signals richness thin flag differs from the oracle")
  }
  if (!identical(as.character(attr(annual, "release") %||% ""), MOS_RELEASE$release)) note("annual_signals release mismatch")
}

manifest <- tryCatch(jsonlite::fromJSON("manifest.json",simplifyVector=FALSE), error=function(e)e)
if (inherits(manifest,"error")) note("manifest unreadable") else {
  mf <- manifest$files
  expected_files <- sort(unique(c("global.R","ui.R","server.R",
    list.files("R", pattern="[.]R$", full.names=TRUE),
    list.files("www", recursive=TRUE, full.names=TRUE),
    list.files("data", recursive=TRUE, full.names=TRUE),
    list.files("data-sample", recursive=TRUE, full.names=TRUE))))
  expected_files <- expected_files[file.exists(expected_files) & !dir.exists(expected_files)]
  if (!identical(sort(names(mf)), expected_files)) note(sprintf("manifest file set mismatch missing=[%s] extra=[%s]",
    paste(setdiff(expected_files,names(mf)),collapse=","), paste(setdiff(names(mf),expected_files),collapse=",")))
  missing <- names(mf)[!file.exists(names(mf))]
  if (length(missing)) note(paste("manifest missing files",paste(missing,collapse=",")))
  present <- setdiff(names(mf),missing)
  bad <- vapply(present,function(path)!identical(tolower(as.character(mf[[path]]$checksum %||% "")),
                                               tolower(unname(tools::md5sum(path)))),logical(1))
  if (any(bad)) note(paste("manifest checksum mismatch",paste(present[bad],collapse=",")))
  if (!identical(as.character(manifest$platform %||% ""),"4.5.2")) note("manifest R platform mismatch")
  repos <- vapply(manifest$packages,function(x)as.character(x$Repository %||% ""),character(1))
  allowed <- c("https://packagemanager.posit.co/cran/__linux__/jammy/2026-07-15","https://cran.r-project.org")
  if (any(!(repos %in% allowed))) note("manifest contains moving package source")
  if (length(intersect(names(manifest$packages),c("neonUtilities","arrow")))) note("manifest leaks build-only packages")
}
cat(sprintf("bundles: %d files, %d rows, %d valid opportunities, %d supported zeros, %d catch rows, %d held rows\n",
            length(files),totals[["rows"]],totals[["valid"]],totals[["zero"]],totals[["catch"]],totals[["held"]]))
for (w in unique(warnings_out)) cat(sprintf("::warning title=Mosquito verification::%s\n",w))
if (length(problems)) {
  for (problem in unique(problems)) cat(sprintf("::error title=Mosquito verification::%s\n",problem))
  stop(sprintf("Mosquito verification FAILED with %d problem(s)",length(unique(problems))),call.=FALSE)
}
cat("OK: Mosquito release, opportunities, zeros, indexes, and manifest passed.\n")
