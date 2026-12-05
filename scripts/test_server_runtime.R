#!/usr/bin/env Rscript
suppressWarnings(suppressMessages({
  library(shiny)
}))

source("global.R", local = FALSE)
source("ui.R", local = FALSE)
source("server.R", local = FALSE)

fail <- function(message) stop("SERVER RUNTIME TEST FAILED: ", message, call. = FALSE)
expect <- function(condition, message) if (!isTRUE(condition)) fail(message)

# Exercise the same real-bundle path used after a visitor chooses a site. Source
# tests alone cannot catch render-time errors in Shiny outputs.
shiny::testServer(server, {
  # Before a site is chosen these outputs must suspend quietly. A regular R
  # error here is rendered by Shiny as the generic production error panel.
  hero_before <- tryCatch(output$heroStats, error = identity)
  insight_before <- tryCatch(output$siteInsights, error = identity)
  expect(inherits(hero_before, "shiny.silent.error"),
         "the pre-load hero must suspend without a visible error")
  expect(inherits(insight_before, "shiny.silent.error"),
         "the pre-load insights must suspend without a visible error")
})

# Use a fresh session for the loaded-state assertions. testServer keeps outputs
# it has read suspended as hidden, whereas the browser reveals these outputs when
# ingest() opens mainTabsWrap.
shiny::testServer(server, {
  load_site("SRER")

  hero_html <- output$heroStats$html
  insight_html <- output$siteInsights$html

  expect(grepl("hero-band", hero_html, fixed = TRUE),
         "the loaded-site hero statistics must render")
  expect(grepl("insight-list", insight_html, fixed = TRUE),
         "the loaded-site insight list must render")
  expect(grepl("hero-site", hero_html, fixed = TRUE), "the site name must render as the page heading")
  expect(grepl("week", output$pulseInsight$html, fixed = TRUE), "the pulse headline must name a peak week")
  expect(grepl("site-qc-tbl", output$siteQcCard$html, fixed = TRUE), "the site data-quality card must render")
  expect(grepl("codebookCsvAbout", output$aboutPanel$html, fixed = TRUE) &&
           grepl("Response Atlas", output$aboutPanel$html, fixed = TRUE), "About must carry the codebook and the suite registry")
  expect(nzchar(output$chaoBanner$html), "the Chao2 banner must render")
  pdf <- output$reportPdf
  expect(file.exists(pdf) && identical(readBin(pdf, "raw", 4), charToRaw("%PDF")), "the site report must download as a PDF")
  expect(grepl("How this site was sampled", hero_html, fixed = TRUE),
         "the hero caption must link to How this site was sampled")
  expect(length(rv$night_ids) > 0, "a loaded site must know its night intervals")
  expect(all(c("night_hours", "day_hours", "pending_positive") %in% names(rv$effw)),
         "the loaded effort_week must carry the night and day split, with or without a v3 bundle")
  session$setInputs(spSel = "Psorophora columbiae")
  expect(identical(rv$sp, "Psorophora columbiae"), "picking a species must open its profile")
  year_json <- as.character(jsonlite::toJSON(output$yearPlot, auto_unbox = TRUE, force = TRUE, null = "null"))
  expect(grepl("per 24 trap-hours", year_json, fixed = TRUE), "the yearly chart must carry its unit on the axis")
  expect(grepl("1 night per bout from 2018", year_json, fixed = TRUE), "the yearly chart must mark the 2018 design change")
  session$setInputs(spSel = "")
  expect(is.null(rv$sp), "clearing the species picker must clear the profile")
})

# How this site was sampled: capture the modal instead of sending it, for the
# loaded site and for a site that is not loaded (read from its bundle).
captured_modal <- NULL
showModal <- function(ui, session = getDefaultReactiveDomain()) { captured_modal <<- ui; invisible() }
shiny::testServer(server, {
  load_site("SRER")
  session$setInputs(howSampled = "SRER")
  html <- as.character(captured_modal)
  expect(grepl("How SRER", html, fixed = TRUE) && grepl("how-tbl", html, fixed = TRUE),
         "How this site was sampled must open with the per-year effort table")
  expect(grepl("1 night per bout from 2018", html, fixed = TRUE) && grepl("https://", html, fixed = TRUE),
         "How this site was sampled must list the dated notes with their NEON source")
  captured_modal <<- NULL
  session$setInputs(howSampled = "HARV")
  html <- as.character(captured_modal)
  expect(grepl("How HARV", html, fixed = TRUE) && grepl("2015: sampling suspended", html, fixed = TRUE),
         "an unloaded site's effort view must read its own bundle and notes")
})
rm(showModal)

# D8: the species search ranks by the activity index and keeps the raw total
# out of the table; the CSV carries the total with the effort beside it.
shiny::testServer(server, {
  session$setInputs(searchTaxon = "Culex tarsalis")
  head_html <- as.character(output$searchTaxonTbl)   # the widget's JSON, column headers included
  expect(grepl("Activity index", head_html, fixed = TRUE) && !grepl("Total caught", head_html, fixed = TRUE),
         "the species search must show the activity index, not a raw total")
  csv <- utils::read.csv(output$searchTaxonCsv, stringsAsFactors = FALSE)
  expect(all(c("activity_index", "total", "effort_days", "n_night_intervals") %in% names(csv)) && nrow(csv) > 0,
         "the species search CSV must carry the total, the effort and the index")
  expect(!is.unsorted(rev(csv$activity_index)), "the species search must rank by the activity index")
})

# Contract B: a site loaded from the map syncs the by-name selects.
shiny::testServer(server, {
  session$setInputs(stateSel = "AZ")
  session$setInputs(pickSite = "HARV")
  expect(identical(rv$site, "HARV"), "a map pick must load that site")
  expect(identical(rv$pendingSite, "HARV"), "a pick in another state must queue the site for the State observer")
  session$setInputs(pickSite = "../site_index")
  expect(identical(rv$site, "HARV"), "a non-roster pickSite value must never reach readRDS")
})

cat("OK: real bundled-site Shiny outputs rendered without error.\n")
