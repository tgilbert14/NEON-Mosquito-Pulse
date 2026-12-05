# ===========================================================================
# NEON Mosquito Pulse, sampling_notes.R
# The one table of dated sampling notes. The yearly chart's marks, the "How
# this site was sampled" modal, the PDF report and the summary CSV all read it
# through sampling_notes_for(). Every row is documented by NEON (the product's
# issue log, User Guide rev. H or the sampling protocol rev. N); a gap row is
# drawn on a chart only where the bundle shows that site-year thin or missing.
#
# kind: design = a network design change that persists (dashed line)
#       method = a method change that persists (dashed line)
#       gap    = a period of reduced or no sampling (light band)
#       site   = a standing arrangement at the site (modal only, not drawn)
# label: at most 40 characters. text: one sentence, at most 30 words.
# site notes cover the whole release (start 2014-01-01, end NA).
# ===========================================================================
if (!exists("MOS_CORE_SITES")) source("R/mos_bundle_contract.R")
if (!exists("neon_sites")) source("R/site_metadata.R")

MOS_ISSUE_LOG_URL  <- "https://data.neonscience.org/data-products/DP1.10043.001"
MOS_USER_GUIDE_URL <- "https://data.neonscience.org/api/v0/documents/NEON_mosquito_userGuide_vH"
MOS_PROTOCOL_URL   <- "https://data.neonscience.org/api/v0/documents/NEON.DOC.014049vN"

# Sites NEON's issue log (issued 2020-05-04) names as unsampled from April to
# December 2015; only BLAN, SCBI, SERC (D02) and HEAL were trapped.
MOS_2015_SUSPENDED <- c("BART", "CPER", "DSNY", "GUAN", "HARV", "JERC", "ONAQ", "ORNL", "OSBS",
                        "STER", "TALL", "UNDE", "WOOD")

mos_note_rows <- function(site, start, end, kind, label, text, source_label, source_url)
  data.frame(site = site, start = as.Date(start), end = as.Date(end), kind = kind, label = label,
             text = text, source_label = source_label, source_url = source_url, stringsAsFactors = FALSE)

SAMPLING_NOTES <- rbind(
  mos_note_rows("all", "2018-01-01", NA, "design", "1 night per bout from 2018",
    "From 2018 a bout is one night and the next day, not two nights; the larger daytime share lowers the pooled index, so yearly bars use night only.",
    "NEON User Guide rev. H, section 3.3", MOS_USER_GUIDE_URL),
  mos_note_rows(MOS_2015_SUSPENDED, "2015-04-01", "2015-12-31", "gap", "2015: sampling suspended",
    "NEON suspended sampling here from April to December 2015 for lack of sample storage and lab contracts, so 2015 is missing or thin here.",
    "NEON issue log, May 2020", MOS_ISSUE_LOG_URL),
  mos_note_rows("all", "2020-03-23", "2021-12-31", "gap", "COVID-19: fewer visits",
    "COVID-19 safety measures reduced or cancelled NEON sampling for long periods from March 2020 through 2021.",
    "NEON issue log, January 2021", MOS_ISSUE_LOG_URL),
  mos_note_rows("TOOL", "2020-03-23", "2022-12-31", "gap", "Quarantine: fewer visits",
    "A quarantine before each 2020 to 2022 field season at Toolik Field Station cut NEON staffing, so not all planned sampling was done.",
    "NEON issue log, September 2022", MOS_ISSUE_LOG_URL),
  mos_note_rows("YELL", "2022-06-12", "2022-10-31", "gap", "Flood closed park roads",
    "Flooding destroyed roads into Yellowstone in June 2022; NEON halted field sampling here until the end of October 2022.",
    "NEON issue log, September 2022", MOS_ISSUE_LOG_URL),
  mos_note_rows("PUUM", "2022-07-01", NA, "method", "CO₂ canisters from July 2022",
    "PUUM tried CO₂ canisters in 3 of 10 traps early in 2022 and moved all traps off dry ice in July 2022; the effect on catch is unmeasured.",
    "NEON issue log, June 2022", MOS_ISSUE_LOG_URL),
  mos_note_rows(setdiff(sort(neon_sites$site), "PUUM"), "2024-01-01", NA, "method", "CO₂ canisters from 2024",
    "From 2024 traps are baited with CO₂ canisters instead of dry ice, for a steadier flow; the effect on catch is unmeasured.",
    "NEON issue log, November 2023", MOS_ISSUE_LOG_URL),
  mos_note_rows(MOS_CORE_SITES, "2014-01-01", NA, "site", "Core site: off-season night trapping",
    "Outside the field season NEON traps here weekly when warm enough, one night at 3 plots; the pooled index includes those nights and yearly bars leave them out.",
    "NEON sampling protocol rev. N, Table 1", MOS_PROTOCOL_URL),
  mos_note_rows("PUUM", "2014-01-01", NA, "site", "Sampled monthly, not every 2 weeks",
    "Permits at Pu'u Maka'ala allow one bout a month here instead of one every two weeks, so each year has fewer sampled weeks than other core sites.",
    "NEON sampling protocol rev. N, Appendix F.4", MOS_PROTOCOL_URL)
)

# This site's notes, oldest first. With years (the site's sampled years), only
# notes whose window overlaps them; site notes always apply.
sampling_notes_for <- function(site, years = NULL) {
  n <- SAMPLING_NOTES[SAMPLING_NOTES$site %in% c("all", toupper(as.character(site)[1])), , drop = FALSE]
  if (!is.null(years) && length(years) && any(is.finite(years))) {
    y0 <- min(years, na.rm = TRUE); y1 <- max(years, na.rm = TRUE)
    s <- as.integer(format(n$start, "%Y")); e <- ifelse(is.na(n$end), Inf, as.integer(format(n$end, "%Y")))
    n <- n[n$kind %in% "site" | (s <= y1 & e >= y0), , drop = FALSE]
  }
  n <- n[order(n$kind %in% "site", n$start), , drop = FALSE]
  rownames(n) <- NULL
  n
}

# When a note applies, in words: "from January 2018", "April to December
# 2015", "March 2020 to December 2021"; a site arrangement holds in all years.
note_when <- function(start, end, kind) {
  mon <- function(d) { d <- as.Date(d); paste(month.name[as.integer(format(d, "%m"))], format(d, "%Y")) }
  if (identical(kind, "site")) return("all years")
  if (is.na(end)) return(paste("from", mon(start)))
  s <- as.Date(start); e <- as.Date(end)
  if (identical(format(s, "%Y"), format(e, "%Y"))) paste(month.name[as.integer(format(s, "%m"))], "to", mon(e))
  else paste(mon(s), "to", mon(e))
}

# A date on the yearly chart's x axis, where the bar for year Y spans Y - 0.5
# to Y + 0.5: 1 January 2018 is 2017.5 and 1 July 2022 is about 2022.0.
note_x <- function(d) {
  d <- as.Date(d); y <- as.integer(format(d, "%Y"))
  len <- as.numeric(as.Date(paste0(y + 1L, "-01-01")) - as.Date(paste0(y, "-01-01")))
  y - 0.5 + (as.numeric(format(d, "%j")) - 1) / len
}

# Marks for the yearly chart of one site, from its notes and its yearly table
# (year, thin): a dashed line where a design or method change falls inside the
# years shown, and a band over each thin or missing year inside a gap's window,
# clipped to that window. Returns data frames lines and bands, each with x
# (or x0, x1), label and text.
sampling_marks <- function(site, yt) {
  empty <- list(lines = data.frame(x = numeric(0), label = character(0), text = character(0), stringsAsFactors = FALSE),
                bands = data.frame(x0 = numeric(0), x1 = numeric(0), year = integer(0), label = character(0), text = character(0), stringsAsFactors = FALSE))
  if (is.null(yt) || !nrow(yt)) return(empty)
  yrs <- as.integer(yt$year); y0 <- min(yrs); y1 <- max(yrs)
  n <- sampling_notes_for(site, yrs)
  out <- empty
  ln <- n[n$kind %in% c("design", "method"), , drop = FALSE]
  if (nrow(ln)) {
    x <- note_x(ln$start)
    keep <- x > y0 - 0.5 & x < y1 + 0.5 & vapply(x, function(v) any(yrs < v) && any(yrs > v), logical(1))
    out$lines <- data.frame(x = x[keep], label = ln$label[keep], text = ln$text[keep], stringsAsFactors = FALSE)
  }
  gp <- n[n$kind %in% "gap", , drop = FALSE]
  thin_or_missing <- setdiff(y0:y1, yrs[!(yt$thin %in% TRUE)])
  if (nrow(gp) && length(thin_or_missing)) {
    rows <- list()
    for (i in seq_len(nrow(gp))) {
      gx0 <- note_x(gp$start[i]); gx1 <- note_x(gp$end[i] + 1)
      for (y in thin_or_missing) {
        a <- max(gx0, y - 0.5); b <- min(gx1, y + 0.5)
        if (b - a > 0.05) rows[[length(rows) + 1L]] <- data.frame(x0 = a, x1 = b, year = y, label = gp$label[i],
                                                                   text = gp$text[i], stringsAsFactors = FALSE)
      }
    }
    if (length(rows)) {
      bands <- do.call(rbind, rows)
      # one band per year: a site gap (TOOL quarantine) wins over the network one
      bands <- bands[!duplicated(bands$year, fromLast = TRUE), , drop = FALSE]
      out$bands <- bands
    }
  }
  out
}
