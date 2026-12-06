#!/usr/bin/env Rscript
# Static checks on how a site load reaches the browser (2026-12-05). Each one
# failed on master before the fix it guards. The browser check for the first two
# is scripts/check_tab_after_load.mjs.
#
# 1. A load ends with nav_select("tabs", "overview"), which reaches the browser
#    with the rest of that flush. The successful load's loadDone and the
#    count-up go out from session$onFlushed(), after that flush, so the browser
#    hears "ready" only once the switch to Overview and the hero are applied and
#    a tab picked then is not switched back. A refused load (nothing to show,
#    no tab switch queued) still sends its bare loadDone at once.
# 2. Only the loadDone handler in www/app.js calls smtLoadDone(), the routine
#    that says ready; the hero's count-up must not (it renders partway through
#    the flush, before the switch to Overview). The 90 s safety timer passes the
#    function by name and is not a call. Because loadDone now arrives after the
#    hero has rendered, the handler focuses the hero band at once.
# 3. kickMaps also calls the picker map widget's own resize(): after a ?site=
#    load the picker's render arrived while it was hidden, and a window resize
#    alone left a map with zoom buttons and no tiles or sites.
#    It also closes a picker popup once (2026-12-06): one left open while a site
#    loaded from the list showed again on "change site".
# 4. The picker popup's Explore link closes its popup before it starts a load.
# 5. The overlay's safety net (2026-12-06): every timer smtLoadStart() sets is
#    stored in smtSafetyTimer, so an earlier load's 5 s lift cannot close a later
#    load's overlay, and each start puts the page's own note back.
# 6. The climate card's page text (layer 2026-12-4): the card lines, the
#    detail's setting line and its "in context" sentence pass through
#    climate_nbsp(), so a phone keeps "r =", "p =" and a degree value on one line
#    with its number; the "Why this driver" line takes no call.
# 7. Focus after a load (2026-12-06): a person on a visible control outside the
#    splash and the map popup keeps their focus and place; otherwise a running
#    scroll stops, the band takes focus without scrolling, and the page goes to
#    the top only when the band's top is off screen.

fails <- character(0)
check <- function(ok, msg) if (!isTRUE(ok)) fails <<- c(fails, msg)
srv_exprs <- parse("server.R", keep.source = FALSE)

# ---- 1. server.R: the ready messages after the flush -------------------------
on_session <- function(f, fn) is.call(f) && identical(f[[1]], as.name("$")) &&
  identical(f[[2]], as.name("session")) && identical(f[[3]], as.name(fn))
sends <- list()
walk_srv <- function(e, flushed) {
  if (!is.call(e)) return(invisible())
  if (on_session(e[[1]], "sendCustomMessage") && length(e) >= 3L && is.character(e[[2]]) &&
      e[[2]] %in% c("loadDone", "countUp"))
    sends[[length(sends) + 1L]] <<- data.frame(msg = e[[2]], ok = is.call(e[[3]]) && "ok" %in% names(e[[3]]),
                                               flushed = flushed)
  inner <- flushed || on_session(e[[1]], "onFlushed")
  for (i in seq_along(e)[-1L]) if (!identical(e[[i]], quote(expr = ))) walk_srv(e[[i]], inner)
}
for (ex in srv_exprs) walk_srv(ex, FALSE)
sends <- do.call(rbind, c(list(data.frame(msg = character(0), ok = logical(0), flushed = logical(0))), sends))
ready <- sends[sends$ok | sends$msg == "countUp", , drop = FALSE]
check(any(ready$ok) && any(ready$msg == "countUp") && all(ready$flushed),
      "server.R must send the successful load's loadDone (list(ok = TRUE)) and the count-up from session$onFlushed(), after the flush that switches to Overview")
check(any(sends$msg == "loadDone" & !sends$ok) && !any(sends$flushed[sends$msg == "loadDone" & !sends$ok]),
      "server.R: a refused load's bare loadDone() must go out at once; it queues no tab switch to wait for")

# ---- www/app.js, comments removed --------------------------------------------
js <- paste(readLines("www/app.js", warn = FALSE), collapse = "\n")
js <- gsub("(?s)/\\*.*?\\*/", " ", js, perl = TRUE)
js <- gsub("(?m)^((?:[^\"'\n/]|/(?!/)|\"[^\"\n]*\"|'[^'\n]*')*)//[^\n]*", "\\1", js, perl = TRUE)
# The body of the function passed to Shiny.addCustomMessageHandler("<name>", ...),
# from its opening brace to the matching closing brace.
handler_body <- function(src, name) {
  m <- regexpr(sprintf("addCustomMessageHandler\\(\\s*[\"']%s[\"']\\s*,\\s*function\\s*\\([^)]*\\)\\s*\\{", name), src, perl = TRUE)
  if (m < 0) return(NULL)
  start <- m + attr(m, "match.length") - 1L
  chars <- strsplit(substring(src, start), "")[[1]]
  end <- start + which(cumsum((chars == "{") - (chars == "}")) == 0L)[1] - 1L
  if (is.na(end)) NULL else c(start = start, end = end)
}
positions <- function(src, pattern) {
  m <- gregexpr(pattern, src, perl = TRUE)[[1]]
  if (m[1] < 0) integer(0) else as.integer(m)
}

# ---- 2. only the loadDone handler says ready ---------------------------------
done <- handler_body(js, "loadDone")
calls <- positions(js, "(?<!function )\\bsmtLoadDone\\s*\\(")
inside <- if (is.null(done)) 0L else sum(calls > done[["start"]] & calls < done[["end"]])
check(!is.null(done) && length(calls) == 1L && inside == 1L,
      sprintf("www/app.js: only the loadDone handler may call smtLoadDone(); found %d call(s), %d inside that handler",
              length(calls), inside))
anim <- regmatches(js, regexpr("function animateCount\\s*\\([^)]*\\)\\s*\\{[\\s\\S]*?\\n\\}", js, perl = TRUE))
check(length(anim) == 1L && !grepl("smtLoadDone", anim, fixed = TRUE),
      "www/app.js: the hero count-up (animateCount) must not mark a site ready")
done_body <- if (is.null(done)) "" else substr(js, done[["start"]], done[["end"]])
check(grepl("smtFocusHeroBand\\s*\\(", done_body, perl = TRUE),
      "www/app.js: the loadDone handler must focus the hero band at once (smtFocusHeroBand()); the hero has rendered by then")

# ---- 3. kickMaps redraws a picker held back while hidden ----------------------
kick <- handler_body(js, "kickMaps")
kick_body <- if (is.null(kick)) "" else substr(js, kick[["start"]], kick[["end"]])
check(grepl("HTMLWidgets.find(\"#nationalPicker\")", kick_body, fixed = TRUE) &&
        grepl("\\.resize\\(\\s*el\\.clientWidth\\s*,\\s*el\\.clientHeight\\s*\\)", kick_body, perl = TRUE) &&
        grepl("el.clientWidth > 0", kick_body, fixed = TRUE),
      "www/app.js: kickMaps must call the nationalPicker widget's own resize() when the map has a width")
# ... and closes a popup left open by a load from the list, once: inside the
# handler but outside the repeated kick(), which runs for 900 ms and would close
# a popup the person opens in that time.
kick_fn <- regexpr("var\\s+kick\\s*=\\s*function\\s*\\(\\s*\\)\\s*\\{", kick_body, perl = TRUE)
kick_fn_body <- if (kick_fn < 0) "" else {
  rest <- substring(kick_body, kick_fn + attr(kick_fn, "match.length") - 1L)
  chars <- strsplit(rest, "")[[1]]
  substr(rest, 1L, which(cumsum((chars == "{") - (chars == "}")) == 0L)[1])
}
check(grepl("\\.closePopup\\(\\)", kick_body, perl = TRUE) && kick_fn > 0 &&
        !grepl("closePopup", kick_fn_body, fixed = TRUE) &&
        regexpr("closePopup", kick_body, fixed = TRUE) < kick_fn,
      "www/app.js: kickMaps must close the picker popup once, before the repeated kick()")

# ---- 4. Explore closes the picker popup ---------------------------------------
# The string constants of the js_load assignment in the nationalPicker render,
# in order: closePopup() must come before smtLoadStart().
js_load <- NULL
find_js_load <- function(e) {
  if (!is.call(e)) return(invisible())
  if (identical(e[[1]], as.name("<-")) && identical(e[[2]], as.name("js_load"))) js_load <<- e[[3]]
  for (i in seq_along(e)[-1L]) if (!identical(e[[i]], quote(expr = ))) find_js_load(e[[i]])
}
for (ex in srv_exprs) find_js_load(ex)
strings <- character(0)
collect <- function(e) {
  if (is.character(e)) strings <<- c(strings, e)
  else if (is.call(e)) for (i in seq_along(e)[-1L]) if (!identical(e[[i]], quote(expr = ))) collect(e[[i]])
}
if (!is.null(js_load)) collect(js_load)
onclick <- paste(strings, collapse = "")
close_at <- regexpr("getMap().closePopup()", onclick, fixed = TRUE)
start_at <- regexpr("smtLoadStart(", onclick, fixed = TRUE)
check(grepl("HTMLWidgets.find('#nationalPicker')", onclick, fixed = TRUE) && close_at > 0 && start_at > close_at,
      "server.R: the picker popup's Explore link (js_load) must close the popup before smtLoadStart()")

# ---- 5. the overlay's safety net (2026-12-06) ---------------------------------
# When no loadDone comes, smtLoadStart() writes a note at 90 s and lifts the
# overlay 5 s later. The 5 s lift was an unstored setTimeout inside the 90 s
# callback, so a late loadDone and a new start inside those 5 s let the earlier
# load's lift close the new load's overlay; and nothing put the note back, so
# after one slow load every later load opened with the 90 s note. Each step is
# now stored in smtSafetyTimer, which smtLoadDone() and the next smtLoadStart()
# clear first, and each start puts the page's own note back before it sets the
# timer (as in Small Mammal's scripts/test_ready_signal.R). Both checks fail on
# master aa0426a; the browser version is the safety-net part of
# scripts/check_tab_after_load.mjs.
function_body <- function(src, name) {
  m <- regexpr(sprintf("function\\s+%s\\s*\\([^)]*\\)\\s*\\{", name), src, perl = TRUE)
  if (m < 0) return("")
  start <- m + attr(m, "match.length") - 1L
  chars <- strsplit(substring(src, start), "")[[1]]
  end <- which(cumsum((chars == "{") - (chars == "}")) == 0L)[1]
  if (is.na(end)) "" else substr(substring(src, start), 2L, end - 1L)
}
load_start <- function_body(js, "smtLoadStart")
load_done <- function_body(js, "smtLoadDone")
n_set <- length(positions(load_start, "\\bsetTimeout\\s*\\("))
n_kept <- length(positions(load_start, "\\bsmtSafetyTimer\\s*=\\s*setTimeout\\s*\\("))
lift_re <- "\\bsmtSafetyTimer\\s*=\\s*setTimeout\\s*\\(\\s*smtLoadDone\\s*,\\s*5000\\s*\\)"
clear_at <- regexpr("clearTimeout(smtSafetyTimer)", load_start, fixed = TRUE)
set_at <- regexpr("smtSafetyTimer = setTimeout(", load_start, fixed = TRUE)
check(n_set >= 2L && n_kept == n_set &&
        length(positions(js, "\\bsetTimeout\\s*\\(\\s*smtLoadDone\\b")) == 1L &&
        length(positions(load_start, lift_re)) == 1L &&
        grepl("^\\s*clearTimeout\\(smtSafetyTimer\\);", load_done) && clear_at > 0 && set_at > clear_at,
      sprintf(paste("www/app.js: every timer smtLoadStart() sets must be stored in smtSafetyTimer (%d of %d), the one",
                    "timed lift must be smtSafetyTimer = setTimeout(smtLoadDone, 5000), and smtLoadDone() and",
                    "smtLoadStart() must clear smtSafetyTimer first"), n_kept, n_set))
note_keep <- regexpr("if (!note.dataset.base) note.dataset.base = note.textContent;", load_start, fixed = TRUE)
note_back <- regexpr("note.textContent = note.dataset.base;", load_start, fixed = TRUE)
check(grepl('var note = document.querySelector(".load-note");', load_start, fixed = TRUE) &&
        note_keep > 0 && note_back > note_keep && set_at > note_back,
      "www/app.js: smtLoadStart() must put the overlay's first note back before it sets the safety timer")

# ---- 6. the climate card's page text keeps each statistic on one line ---------
# climate_nbsp() (R/climate.R, layer 2026-12-4) puts a no-break space beside the
# "=" in "r = " and "p = " and before "°C". It belongs where a line becomes
# HTML: the three card lines, the detail's setting line and its "in context"
# sentence. The "Why this driver" line is table text with no statistic. Fails on
# master 003f40a.
call_name <- function(e) if (is.call(e)) paste(deparse(e[[1]]), collapse = "") else ""
call_text <- function(e) paste(deparse(e, width.cutoff = 500L), collapse = " ")
find_calls <- function(e, pred) {
  hits <- list()
  visit <- function(x) {
    if (is.call(x)) {
      if (pred(x)) hits[[length(hits) + 1L]] <<- x
      for (i in seq_along(x)[-1L]) if (!identical(x[[i]], quote(expr = ))) visit(x[[i]])
    } else if (is.expression(x) || is.list(x)) {
      for (i in seq_along(x)) if (!identical(x[[i]], quote(expr = ))) visit(x[[i]])
    }
  }
  visit(e)
  hits
}
unnamed_args <- function(call) {
  a <- as.list(call)[-1L]
  nm <- names(a)
  if (is.null(nm)) a else a[!nzchar(nm)]
}
wrapped <- function(call) {
  u <- unnamed_args(call)
  length(u) == 1L && call_name(u[[1]]) == "climate_nbsp"
}
card_def <- find_calls(srv_exprs, function(e) call_name(e) %in% c("<-", "=") &&
                         identical(call_text(e[[2]]), "output$climateDriver"))
card_lines <- if (length(card_def) == 1L) find_calls(card_def[[1]], function(e)
  call_name(e) == "div" && is.character(e$class) && grepl("^ec-clim-line ", e$class)) else list()
check(length(card_def) == 1L && length(card_lines) == 3L && all(vapply(card_lines, wrapped, logical(1))),
      sprintf("server.R: the climate card's lines must print climate_nbsp(ln$...) (%d of %d do)",
              sum(vapply(card_lines, wrapped, logical(1))), length(card_lines)))
detail <- find_calls(srv_exprs, function(e) call_name(e) == "observeEvent" &&
                       identical(call_text(e[[2]]), "input$climDetail"))
ctx_p <- if (length(detail) == 1L) find_calls(detail[[1]], function(e)
  call_name(e) == "tags$p" && identical(e$class, "clim-context")) else list()
check(length(ctx_p) == 1L && wrapped(ctx_p[[1]]),
      "server.R: the climate detail's \"in context\" sentence must pass through climate_nbsp()")
set_b <- if (length(detail) == 1L) find_calls(detail[[1]], function(e)
  call_name(e) == "tags$b" && grepl("ln$setting", call_text(e), fixed = TRUE)) else list()
check(length(set_b) == 1L && identical(call_text(unnamed_args(set_b[[1]])[[1]]), "climate_nbsp(ln$setting)"),
      "server.R: the climate detail's setting line must be tags$b(climate_nbsp(ln$setting))")
why_p <- if (length(detail) == 1L) find_calls(detail[[1]], function(e)
  call_name(e) == "tags$p" && grepl("Why this driver", call_text(e), fixed = TRUE)) else list()
check(length(why_p) == 1L && !length(find_calls(why_p[[1]], function(e) call_name(e) == "climate_nbsp")),
      "server.R: the \"Why this driver\" line is table text and takes no climate_nbsp() call")

# ---- 7. focus after a load leaves a person in use alone ------------------------
# smtFocusHeroBand() scrolled to the top and focused the hero band on every
# successful load, and the loadDone handler scrolled to the top again on the
# next frame (smtScrollToHero()), whatever the person was doing. Now, as in
# Small Mammal (scripts/test_ready_signal.R, check 6): a person on a visible
# control outside the splash and the map popup keeps their focus and place;
# otherwise a running scroll is stopped, the band (tabindex -1) takes focus with
# preventScroll, and the page goes to the top only when the band's top is off
# screen. Both checks fail on master 003f40a.
focus_fn <- function_body(js, "smtFocusHeroBand")
at <- function(s, x) regexpr(x, s, fixed = TRUE)[[1]]
guard_terms <- c("var a = document.activeElement;", "a !== document.body", "a !== document.documentElement",
                 "a !== band", "document.contains(a)", "a.getClientRects().length > 0",
                 'a.closest("#splash")', 'a.closest(".leaflet-popup")')
stop_scroll <- 'window.scrollTo({ top: window.scrollY, left: window.scrollX, behavior: "instant" });'
measure_top <- "var top = band.getBoundingClientRect().top;"
set_tabindex <- 'band.setAttribute("tabindex", "-1");'
focus_call <- "band.focus({ preventScroll: true })"
to_top <- "if (top < 0 || top >= window.innerHeight) window.scrollTo(0, 0);"
check(nzchar(focus_fn) &&
        at(focus_fn, 'var band = document.querySelector("#heroStats .hero-band");') > 0L &&
        all(vapply(guard_terms, function(x) at(focus_fn, x) > 0L, logical(1))) &&
        at(focus_fn, "if (inUse) return true;") > 0L &&
        at(focus_fn, "if (inUse) return true;") < at(focus_fn, stop_scroll) &&
        at(focus_fn, stop_scroll) < at(focus_fn, measure_top) &&
        at(focus_fn, measure_top) < at(focus_fn, set_tabindex) &&
        at(focus_fn, set_tabindex) < at(focus_fn, focus_call) &&
        at(focus_fn, to_top) > at(focus_fn, focus_call) &&
        length(positions(focus_fn, "scrollTo\\(")) == 2L,
      paste("www/app.js: smtFocusHeroBand() must leave a person on a visible control outside the splash and the",
            "map popup, then stop a running scroll, focus the band (tabindex -1) with preventScroll, and go to",
            "the top only when the band's top is off screen"))
check(!is.null(done) && !grepl("scrollTo|smtScrollToHero", done_body) &&
        !length(positions(js, "\\bsmtScrollToHero\\b")),
      "www/app.js: the loadDone handler must not scroll to the top itself; smtFocusHeroBand() goes there only when the band is off screen")

if (length(fails)) {
  cat(paste0("FAIL: ", fails, collapse = "\n"), "\n")
  quit(status = 1)
}
cat("ui-contract checks: PASS (ready after the flush, one ready caller, picker redraw, popup close, overlay safety net, statistics on one line, focus left with a person in use)\n")
