# ===========================================================================
# NEON Mosquito Pulse — global.R
# A NEONize sibling (Desert Data Labs) for Mosquitoes sampled from CO2 traps
# (DP1.10043.001). Chrome + bundling spine + pin-card interaction ported from
# the prior siblings; the analysis layer is CO2-trap / activity-index native.
#
# Honesty grain: abundance is a WITHIN-SITE activity index (mosquitoes per
# 24 trap-hours), never a population. CO2 traps lure host-seeking females, so the
# catch is a measure of host-seeking activity, not a headcount.
# ===========================================================================
suppressPackageStartupMessages({
  library(shiny); library(bslib); library(bsicons)
  library(dplyr); library(tidyr); library(stringr); library(tibble)
  library(plotly); library(leaflet); library(DT)
  library(shinyjs); library(shinycssloaders); library(RColorBrewer); library(htmltools)
})
# ---- basemap --------------------------------------------------------------
# CARTO watermarks unauthenticated basemaps.cartocdn.com raster tiles ("API KEY
# REQUIRED", since 2026-08-26; suite record: NEON-Driver-Cascade
# docs/SUITE-BASEMAP-INCIDENT-2026-08.md). The key rides in the tile URL, so it
# is a public rate-limited identifier, not a credential; Sys.getenv keeps it out
# of git and makes rotation a Connect Cloud setting. addProviderTiles() cannot
# carry it (the bundled CartoDB template has no {apikey} slot), hence addTiles().
# Accepts either a leaflet provider name or a CARTO variant, so ui.R basemap
# choices stay exactly as they are and any non-CARTO provider passes straight
# through. Without the key it falls back to Esri's keyless grey canvas — clean,
# but content-free past z16 at rural sites, so the cap keeps the zoom honest.
# The site map's Esri layers keep leaflet-providers' credits word for word,
# minus the dash after "Tiles (c) Esri".
ESRI_CREDITS <- c(
  Esri.WorldTopoMap = "Tiles &copy; Esri, sources: Esri, DeLorme, NAVTEQ, TomTom, Intermap, iPC, USGS, FAO, NPS, NRCAN, GeoBase, Kadaster NL, Ordnance Survey, Esri Japan, METI, Esri China (Hong Kong), and the GIS User Community",
  Esri.WorldImagery = "Tiles &copy; Esri, sources: Esri, i-cubed, USDA, USGS, AEX, GeoEye, Getmapping, Aerogrid, IGN, IGP, UPR-EGP, and the GIS User Community")
add_suite_basemap <- function(map, basemap = "light_all", noWrap = FALSE) {
  variant <- switch(basemap,
    "light_all" = ,
    "CartoDB.Positron" = "light_all",
    "dark_all" = ,
    "CartoDB.DarkMatter" = "dark_all",
    NULL)
  if (is.null(variant)) {
    opts <- leaflet::providerTileOptions(noWrap = noWrap)
    if (basemap %in% names(ESRI_CREDITS)) opts$attribution <- ESRI_CREDITS[[basemap]]
    return(leaflet::addProviderTiles(map, basemap, options = opts))
  }
  key <- Sys.getenv("CARTO_BASEMAP_KEY", "")
  if (nzchar(key)) {
    leaflet::addTiles(map,
      urlTemplate = sprintf(
        "https://{s}.basemaps.cartocdn.com/%s/{z}/{x}/{y}{r}.png?key=%s", variant, key),
      attribution = paste(
        '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
        '&copy; <a href="https://carto.com/attributions">CARTO</a>'),
      options = leaflet::tileOptions(subdomains = "abcd", maxZoom = 20, noWrap = noWrap))
  } else {
    leaflet::addTiles(map,
      urlTemplate = sprintf(
        "https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_%s_Gray_Base/MapServer/tile/{z}/{y}/{x}",
        if (identical(variant, "dark_all")) "Dark" else "Light"),
      attribution = 'Tiles &copy; Esri, sources: Esri, HERE, Garmin, &copy; OpenStreetMap contributors',
      options = leaflet::tileOptions(maxNativeZoom = 16, maxZoom = 19, noWrap = noWrap))
  }
}
# The leaflet R binding removes the old map and builds a new one on every
# re-render. Leaflet 1.3.1's map.remove() leaves the 200 ms 'moveend' timer of a
# window-resize invalidateSize() running, so a tab switch just before a site map
# re-rendered fired 'moveend' on the removed map: a console TypeError
# ("reading '_leaflet_pos'") on phones. Clearing the pending resize work first
# keeps the console clean; the visible map is unchanged.
leaflet_safe_remove <- function(map) htmlwidgets::onRender(map, "function(el, x) {
  var m = (this && this.getMap) ? this.getMap() : this;
  if (!m || !m.remove || m._safeRemove) return;
  m._safeRemove = true;
  var remove = m.remove;
  m.remove = function () {
    clearTimeout(this._sizeTimer);
    if (window.cancelAnimationFrame && this._resizeRequest) window.cancelAnimationFrame(this._resizeRequest);
    return remove.apply(this, arguments);
  };
}")

source("R/mos_release.R", local = FALSE)
source("R/site_metadata.R", local = FALSE)
source("R/mos_bundle_contract.R", local = FALSE)   # season_phase and the split effort_week for v2 bundles
source("R/mos_helpers.R",   local = FALSE)
source("R/sampling_notes.R", local = FALSE)
# Each site's stated climate driver (R/climate.R, the same file in every app of
# the suite): Daymet seasons, the site's climate setting, and the driver stated
# for that setting before any test. CLIM_FEED is this app's yearly night
# activity per site with its thin years marked (scripts/build_annual_signals.R).
source("R/climate.R", local = FALSE)
CLIM <- tryCatch(climate_load("data/climate.rds"), error = function(e) NULL)
CLIM_FEED <- tryCatch({
  f <- readRDS("data/annual_signals.rds")
  f[f$signal == "mosq_activity_night", c("site", "year", "value", "effort", "thin", "note"), drop = FALSE]
}, error = function(e) NULL)
# The other seasons shown one click away, never on the main card.
CLIM_EXPLORE <- c(precip_gs = 0L, temp_summer = 0L, precip_spring = 0L)
source("R/mos_report_pdf.R", local = FALSE)

NEON_DPID <- "DP1.10043.001"   # Mosquitoes sampled from CO2 traps

# Build identity the post-deploy smoke compares with the merged commit's manifest.
APP_REVISION <- if (file.exists("manifest.json")) unname(tools::md5sum("manifest.json")) else "unknown"

# The NEON explorer suite, for the in-app registry (About) and the persistent
# Atlas route. The cover keeps only the Atlas link (Living Poster V1).
ATLAS_COVER_URL <- "https://tgilbert14.github.io/NEON-Driver-Cascade/"
SUITE_APPS <- data.frame(
  key = c("small-mammal", "plant-diversity", "breeding-birds", "phenology", "veg-structure",
          "ground-beetle", "water-chem", "mosquito", "inverts", "atlas"),
  name = c("Small Mammal Tracker", "Plant Diversity Explorer", "Breeding Bird Explorer", "Plant Phenology Explorer",
           "Vegetation Structure Explorer", "Ground Beetle Tracker", "Water Chemistry Analyte Viewer", "Mosquito Pulse",
           "My Little Inverts", "NEON Cross-Product Response Atlas"),
  dpid = c("DP1.10072.001", "DP1.10058.001", "DP1.10003.001", "DP1.10055.001", "DP1.10098.001",
           "DP1.10022.001", "DP1.20093.001", "DP1.10043.001", "DP1.20120.001", "several products"),
  app_url = c("https://019ec337-7100-317e-5052-c3bf32ffcb79.share.connect.posit.cloud/",
              "https://019ee109-30ae-006e-cb3b-143afeac57e3.share.connect.posit.cloud/",
              "https://019ee116-75d9-5940-8ccd-9b8c7afabce4.share.connect.posit.cloud/",
              "https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/",
              "https://019ee110-8fd3-abae-aee3-02ea8e4274c8.share.connect.posit.cloud/",
              "https://019ec8ff-2a4b-e0e9-871d-07a047a571d3.share.connect.posit.cloud/",
              "https://019ebf59-b2ff-a20a-cb35-6d227ca6261a.share.connect.posit.cloud/",
              "https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/",
              "https://019ef4fb-c6c4-7ddf-2667-7e1021b2ef10.share.connect.posit.cloud/",
              "https://019ee1cf-a484-44eb-a181-cd495df24b3b.share.connect.posit.cloud/"),
  cover_url = paste0("https://tgilbert14.github.io/", c("NEON-Small-Mammal-Tracker-App", "NEON-Plant-Diversity",
    "NEON-Breeding-Birds", "NEON-Plant-Phenology-Explorer", "NEON-Vegetation-Structure-Explorer", "NEON-Ground-Beetle-Tracker",
    "NEON-WaterChemistry-Analyte-Viewer-App", "NEON-Mosquito-Pulse", "NEON-My-Little-Inverts", "NEON-Driver-Cascade"), "/"),
  stringsAsFactors = FALSE)

SITE_DIR  <- "data/sites"

read_bundle <- function(f) {
  if (!file.exists(f)) return(NULL)
  out <- tryCatch(readRDS(f), error = function(e) { warning(sprintf("read_bundle('%s'): %s", f, conditionMessage(e))); NULL })
  if (is.null(out)) return(NULL)
  if (is.data.frame(out)) return(out)
  if (is.null(out$effort) || !any(out$effort$valid_effort %in% TRUE)) NULL else out
}
load_site_bundle <- function(site) {
  site <- as.character(site %||% "")[1]
  if (is.na(site) || !grepl("^[A-Z]{4}$", site)) return(NULL)   # a four-letter NEON code, never a path
  read_bundle(file.path(SITE_DIR, paste0(site, ".rds")))
}

SITE_INDEX <- tryCatch(readRDS("data/site_index.rds"), error = function(e) NULL)
if (!is.null(SITE_INDEX)) {
  if (!"effort_days" %in% names(SITE_INDEX) && "trap_nights" %in% names(SITE_INDEX)) SITE_INDEX$effort_days <- SITE_INDEX$trap_nights
  if (!"mos_per_24h" %in% names(SITE_INDEX) && "mos_per_tn" %in% names(SITE_INDEX)) SITE_INDEX$mos_per_24h <- SITE_INDEX$mos_per_tn
}
BUNDLED <- if (!is.null(SITE_INDEX)) SITE_INDEX$site else character(0)
site_table <- if (length(BUNDLED)) {
  m <- neon_sites[match(BUNDLED, neon_sites$site), ]
  cbind(m, SITE_INDEX[match(m$site, SITE_INDEX$site),
    intersect(c("taxa", "individuals", "collections", "effort_days", "trap_nights", "zero_catches", "mos_per_24h", "mos_per_tn", "top_taxon", "top_genus", "synthetic"), names(SITE_INDEX))])
} else neon_sites[0, ]

# Data-state flags drive the honest banners. NO_DATA: nothing bundled yet (the
# app boots, but there are no sites to pick) -> show a "build the data" banner.
# ANY_SYNTHETIC: placeholder catches loaded -> show a "preview build" banner.
NO_DATA <- is.null(SITE_INDEX) || !length(BUNDLED) || !nrow(site_table)
ANY_SYNTHETIC <- !NO_DATA && (isTRUE(any(SITE_INDEX$synthetic %in% TRUE)) || isTRUE(attr(SITE_INDEX, "synthetic")))

mos_state_choices <- function() {
  st <- sort(unique(site_table$state)); if (!length(st)) return(NULL)
  setNames(st, sprintf("%s (%d)", state_names[st] %||% st, as.integer(table(site_table$state)[st])))
}
mos_sites_in_state <- function(stt) {
  rows <- site_table[site_table$state == stt, ]; rows <- rows[order(rows$name), ]
  if (!nrow(rows)) return(character(0))
  setNames(rows$site, sprintf("%s · %s", rows$site, rows$name))
}

# ---------------------------------------------------------------------------
# "Monsoon Nightstorm" palette (Vera). Storm-violet night + an electric swarm
# lime + a monsoon-amber reserved for descriptive Culex context. OLD key
# names are kept and remapped so shared code paths (server.R's DDL$sky etc.) keep
# working. The genus + sex DATA palettes below are LOCKED — they are data, not
# theme, and are never aliased to a CSS token.
# ---------------------------------------------------------------------------
DDL <- list(
  paper = "#fbfaff", bg = "#f3f1fa",
  ink = "#221d36", ink2 = "#463d63", muted = "#6f6790", line = "#ddd6ee",
  violet = "#7c52e0", violet2 = "#5e39c4", lime = "#5f9e12", lime_ink = "#4a7d0e",
  amber = "#e8920f", amber_ink = "#9a5f08",
  # legacy aliases -> nightstorm, so shared code paths stay on-theme
  navy = "#2a2342", navy2 = "#4b3d78", cardinal = "#7c52e0",
  gold = "#e8920f", gold2 = "#9a5f08", sky = "#3fb6c9",
  green = "#5f9e12", green2 = "#4a7d0e", terra = "#7c52e0", rust = "#7c52e0")

# ---- LOCKED DATA palettes (data, never theme; never read from var(--…)) ----
# Mosquito genera — fixed legend order; Culex leads as descriptive taxonomic context.
GENUS_COL <- c(Culex = "#e8920f", Aedes = "#7c52e0", Anopheles = "#3fb6c9",
               Culiseta = "#5f9e12", Psorophora = "#d94f7a", Coquillettidia = "#8a6fb0",
               other = "#8a8fa3")
genus_col <- function(g) { out <- unname(GENUS_COL[g]); ifelse(is.na(out), unname(GENUS_COL["other"]), out) }
# Sex — fixed order female -> male -> undetermined. CO2 traps catch mostly
# host-seeking females, so female owns the brand-violet; "U" is always grey.
SEX_COL <- c(F = "#7c52e0", M = "#3fb6c9", U = "#9aa0b4")
sex_col <- function(s) { s <- toupper(substr(as.character(s), 1, 1)); out <- unname(SEX_COL[s]); ifelse(is.na(out), unname(SEX_COL["U"]), out) }
sex_lab <- c(F = "Female", M = "Male", U = "Undetermined")
# Standard two-letter mosquito genus abbreviations (Reinert 2001), used only
# where full binomials would crowd a phone chart. Falls back to full names if
# two species would read the same.
GENUS_ABBR <- c(Aedes = "Ae.", Anopheles = "An.", Culex = "Cx.", Culiseta = "Cs.", Coquillettidia = "Cq.",
  Psorophora = "Ps.", Uranotaenia = "Ur.", Orthopodomyia = "Or.", Wyeomyia = "Wy.", Mansonia = "Ma.",
  Toxorhynchites = "Tx.", Deinocerites = "De.", Haemagogus = "Hg.", Ochlerotatus = "Oc.")
abbr_species <- function(x) {
  x <- as.character(x); g <- sub(" .*", "", x); rest <- sub("^\\S+\\s*", "", x)
  ab <- unname(GENUS_ABBR[g]); ab[is.na(ab)] <- paste0(substr(g[is.na(ab)], 1, 1), ".")
  out <- ifelse(nzchar(rest) & rest != x, paste(ab, rest), x)
  if (anyDuplicated(out)) x else out
}

# The UI uses only locally available system fonts. No font or CDN request is
# required at app startup or in the browser.
rubik_stack <- bslib::font_collection(
  "system-ui", "-apple-system", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "sans-serif")
app_theme <- bs_theme(version = 5, bg = "#fbfaff", fg = DDL$ink,
  primary = DDL$violet, secondary = DDL$amber, success = DDL$lime, info = DDL$sky,
  warning = DDL$amber, danger = "#d94f7a",
  base_font = rubik_stack, heading_font = rubik_stack, "border-radius" = "10px")

asset_url <- function(path) { f <- file.path("www", path)
  v <- if (file.exists(f)) as.integer(as.numeric(file.mtime(f))) else 0L; sprintf("%s?v=%s", path, v) }
spin <- function(x, img = NULL) shinycssloaders::withSpinner(x, color = DDL$violet, type = 6)
info_pop <- function(title, ..., placement = "auto")
  bslib::popover(tags$span(class = "info-dot", `aria-label` = paste("About", title), bsicons::bs_icon("info-circle")), ..., title = title, placement = placement)
# A string as a JavaScript literal (quoted and escaped), for inline handlers.
js_str <- function(x) as.character(jsonlite::toJSON(as.character(x)[1], auto_unbox = TRUE))
insight_banner <- function(icon, ..., tone = "navy")
  div(class = paste("chart-insight", paste0("ci-", tone)), bsicons::bs_icon(icon), div(class = "ci-text", ...))
# The one link to the "How this site was sampled" view. site = "" means the
# loaded site; the About-this-site modal on the picker passes its own code.
how_link <- function(site = "") tags$button(type = "button", class = "how-sampled",
  onclick = sprintf("Shiny.setInputValue('howSampled',%s,{priority:'event'})", js_str(site %||% "")),
  "How this site was sampled")
# One muted line under an effort-sensitive chart: the unit, then the link.
effort_cap <- function(text, site = "") p(class = "qc-cap-note effort-cap", text, " ", how_link(site))
glow_badge <- function(label, color = "#7c52e0", glow = color)
  span(class = "glow-badge", style = sprintf("color:#fff; background:%s; border-color:%s;", color, color), label)
card_head <- function(icon, title, ...)
  bslib::card_header(class = "with-info", bsicons::bs_icon(icon), tags$span(class = "ch-title", " ", title), ...)
fmt_int <- function(x) format(round(as.numeric(x)), big.mark = ",", trim = TRUE)
# A percentage for display with one decimal. A share that is not exactly 100%
# or 0% never prints as one ("100% female" with eight males in the catch).
# The same rule as a number, for a headline: whole percent, except a share
# strictly between 99.5 and 100 (or 0 and 0.5) keeps one decimal, cut toward
# the middle, so it can never print 100 or 0.
share_num <- function(p) {
  p <- as.numeric(p)
  ifelse(is.na(p), NA_real_, ifelse(p > 99.5 & p < 100, floor(p * 10) / 10,
    ifelse(p > 0 & p < 0.5, ceiling(p * 10) / 10, round(p))))
}
# Activity index for display: two decimals under 100, a whole number with
# thousands separators from 100 up (8,074 rather than 8073.93).
fmt_index <- function(x) { x <- as.numeric(x)
  ifelse(is.na(x), "n/a", ifelse(abs(round(x, 2)) >= 100, format(round(x), big.mark = ",", trim = TRUE), formatC(x, format = "f", digits = 2))) }
share_lab <- function(p) {
  p <- as.numeric(p); out <- sprintf("%.1f%%", p)
  out[!is.na(p) & p > 99.9 & p < 100] <- ">99.9%"
  out[!is.na(p) & p > 0 & p < 0.1] <- "<0.1%"
  out[!is.na(p) & p == 100] <- "100%"; out[!is.na(p) & p == 0] <- "0%"
  out[is.na(p)] <- "n/a"
  out
}

# temperature display — Fahrenheit (default, US audience) or Celsius. Stored data
# is always °C; these convert for display only. (Spearman/rank stats are unit-free.)
temp_val  <- function(c, unit = "F") if (identical(unit, "C")) c else c * 9 / 5 + 32
temp_unit_lab <- function(unit = "F") if (identical(unit, "C")) "°C" else "°F"
temp_disp <- function(c, unit = "F") {
  c <- suppressWarnings(as.numeric(c))
  s <- if (identical(unit, "C")) sprintf("%.1f°C", c) else sprintf("%.0f°F", c * 9 / 5 + 32)
  s[is.na(c)] <- "n/a"; s
}

# ---- biome classification (cross-site gradient color / legend) --------------
SITE_BIOME <- c(
  BARR="tundra", TOOL="tundra", NIWO="tundra",
  JORN="desert", SRER="desert", MOAB="desert", ONAQ="desert",
  WOOD="grassland", DCFS="grassland", NOGP="grassland", KONZ="grassland", KONA="grassland",
  CPER="grassland", STER="grassland", OAES="grassland", CLBJ="grassland", YELL="grassland", SJER="grassland",
  GUAN="tropical", LAJA="tropical", PUUM="tropical")
biome_of  <- function(site) { b <- unname(SITE_BIOME[site]); ifelse(is.na(b), "forest", b) }
BIOME_COL <- c(forest="#2f7f4f", grassland="#e8a317", desert="#c1502e", tundra="#7fa8c9", tropical="#9c5fb0")
BIOME_LAB <- c(forest="Forest", grassland="Grassland / prairie", desert="Desert / shrub",
               tundra="Tundra / alpine", tropical="Tropical forest")
biome_col <- function(b) { out <- unname(BIOME_COL[b]); ifelse(is.na(out), "#9aa6b2", out) }

# Precip regime from the site's REAL climatology (data/site_climate.rds), NOT the
# biome label — so the pulse band + prose don't call a winter-rain Great-Basin site
# (ONAQ) or an Alaskan forest a "monsoon". Returns:
#   "monsoon"     — a real summer-DOMINANT rain peak (>=40% of annual in the window)
#   "summer_rain" — a warm-season rain bump, but not summer-dominant
#   "none"        — no gauge, or no summer rain peak at all
precip_regime <- function(cl) {
  if (is.null(cl) || !nrow(cl) || !isTRUE(cl$has_gauge[1]) ||
      !"monsoon_month_min" %in% names(cl) || is.na(cl$monsoon_month_min[1])) return("none")
  sh <- if (!is.na(cl$monsoon_precip_mm[1]) && !is.na(cl$precip_annual_mm[1]) && cl$precip_annual_mm[1] > 0)
          cl$monsoon_precip_mm[1] / cl$precip_annual_mm[1] else NA_real_
  if (!is.na(sh) && sh >= 0.40) "monsoon" else "summer_rain"
}

# ---- precomputed climate / cross-site tables (built by scripts/, loaded once) -
SITE_CLIMATE    <- tryCatch(readRDS("data/site_climate.rds"),    error = function(e) NULL)
SITE_MONTH_CLIM <- tryCatch(readRDS("data/site_month_clim.rds"), error = function(e) NULL)
CROSS_SITE      <- tryCatch(readRDS("data/cross_site.rds"),      error = function(e) NULL)

# Search-the-network index — one small precomputed .rds (scripts/build_search_index.R),
# loaded once at boot like site_index, filtered in memory by the Search tab (no live
# fetch). list(taxa = one row per species x site with the within-site activity index +
# ubiquity + years; sites = site_index + culex_share for the threshold query).
SEARCH_INDEX <- tryCatch(readRDS("data/search_index.rds"), error = function(e) NULL)
if (!is.null(SEARCH_INDEX) && !is.null(SEARCH_INDEX$sites)) {
  if (!"effort_days" %in% names(SEARCH_INDEX$sites) && "trap_nights" %in% names(SEARCH_INDEX$sites)) SEARCH_INDEX$sites$effort_days <- SEARCH_INDEX$sites$trap_nights
  if (!"mos_per_24h" %in% names(SEARCH_INDEX$sites) && "mos_per_tn" %in% names(SEARCH_INDEX$sites)) SEARCH_INDEX$sites$mos_per_24h <- SEARCH_INDEX$sites$mos_per_tn
}

# One row per site for the "Across the continent" tab: climate + community
# metrics + biome, joined once at boot. NULL-safe so a missing precompute
# degrades the tab, never crashes boot.
GRADIENT <- local({
  if (is.null(SITE_CLIMATE) || is.null(SITE_INDEX)) return(NULL)
  keep <- intersect(c("site","taxa","individuals","collections","effort_days","mos_per_24h","top_taxon","top_genus"), names(SITE_INDEX))
  g <- merge(SITE_CLIMATE, SITE_INDEX[, keep], by = "site", all.x = TRUE)
  if (!is.null(CROSS_SITE)) g <- merge(g, CROSS_SITE, by = "site", all.x = TRUE)
  m <- neon_sites[match(g$site, neon_sites$site), ]
  g$name <- m$name; g$state <- m$state; g$bio <- m$bio
  g$biome <- biome_of(g$site); g$biome_col <- biome_col(g$biome); g$biome_lab <- unname(BIOME_LAB[g$biome])
  g[order(g$mat_c %||% g$site), ]
})

# ---------------------------------------------------------------------------
# The app mascot — "Skeeter," a flat (no-gradient, no-id so it's safely
# reusable) cheerful round mosquito in the nightstorm accent, used as the
# loading spinner. Wing paddles are
# classed mascot-ear-l/r so the CSS can flap them; eyes blink via mascot-eyes.
# ---------------------------------------------------------------------------
MASCOT_CRITTER <- htmltools::HTML(paste0(
  '<svg class="mascot" viewBox="0 0 120 120" aria-hidden="true">',
  # antennae
  '<g stroke="#b8f24a" stroke-width="3.2" stroke-linecap="round" fill="none">',
  '<path d="M52,40 Q46,26 50,18"/><path d="M68,40 Q74,26 70,18"/>',
  '<circle cx="50" cy="18" r="2.6" fill="#d6ff7a" stroke="none"/><circle cx="70" cy="18" r="2.6" fill="#d6ff7a" stroke="none"/></g>',
  # wings (the flap-able "ears")
  '<g class="mascot-ear-l"><path d="M34,54 Q14,52 18,76 Q40,74 48,60 Z" fill="#b8f24a" fill-opacity=".9"/></g>',
  '<g class="mascot-ear-r"><path d="M86,54 Q106,52 102,76 Q80,74 72,60 Z" fill="#b8f24a" fill-opacity=".9"/></g>',
  # legs
  '<g stroke="#6f4ad0" stroke-width="2.6" stroke-linecap="round" fill="none">',
  '<path d="M48,92 q-16,10 -28,8"/><path d="M50,98 q-14,16 -28,18"/>',
  '<path d="M72,92 q16,10 28,8"/><path d="M70,98 q14,16 28,18"/></g>',
  # body + belly
  '<ellipse cx="60" cy="66" rx="30" ry="33" fill="#7c52e0"/>',
  '<ellipse cx="60" cy="76" rx="18" ry="20" fill="#cdb6ff"/>',
  # blush
  '<g fill="#ff9ec4" opacity=".3"><ellipse cx="44" cy="66" rx="8" ry="5.5"/><ellipse cx="76" cy="66" rx="8" ry="5.5"/></g>',
  # cute amber proboscis (a friendly snout, not a needle)
  '<path d="M54,76 L66,76 L60,92 Z" fill="#ffc24a"/><path d="M57,80 L63,80 L60,90 Z" fill="#e8920f"/>',
  # eyes
  '<g class="mascot-eyes"><circle cx="50" cy="60" r="7" fill="#1a1030"/><circle cx="70" cy="60" r="7" fill="#1a1030"/>',
  '<circle cx="48" cy="57.5" r="2.6" fill="#ffffff"/><circle cx="68" cy="57.5" r="2.6" fill="#ffffff"/></g>',
  '</svg>'))
