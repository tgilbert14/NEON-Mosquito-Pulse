# ===========================================================================
# NEON Mosquito Pulse — server.R
# ===========================================================================
server <- function(input, output, session) {
  is_dark <- function() identical(input$colorMode, "dark")
  plotly_theme <- function(p, legend = TRUE) {
    dark <- is_dark(); ink <- if (dark) "#e9e4fb" else "#221d36"
    grid <- if (dark) "rgba(233,228,251,0.09)" else "rgba(34,29,54,0.07)"; zero <- if (dark) "rgba(233,228,251,0.20)" else "rgba(34,29,54,0.14)"
    lin <- if (dark) "#2f2750" else "#ddd6ee"; legc <- if (dark) "#c3badf" else "#463d63"
    p %>% plotly::layout(paper_bgcolor = "rgba(0,0,0,0)", plot_bgcolor = "rgba(0,0,0,0)",
      font = list(color = ink, family = "system-ui, sans-serif"),
      xaxis = list(gridcolor = grid, zerolinecolor = zero, linecolor = lin),
      yaxis = list(gridcolor = grid, zerolinecolor = zero, linecolor = lin),
      legend = list(bgcolor = "rgba(0,0,0,0)", orientation = "h", y = -0.2, font = list(color = legc)),
      margin = list(l = 55, r = 30, t = 48, b = 44),
      hoverlabel = list(bgcolor = if (dark) "rgba(27,21,48,0.97)" else "rgba(34,29,54,0.95)", bordercolor = "#b8f24a", font = list(color = "#fff", family = "system-ui, sans-serif", size = 13))) %>%
      plotly::config(displayModeBar = FALSE, responsive = TRUE)
  }
  note_plot <- function(msg, icon = "\U0001F99F") plotly::plot_ly(type="scatter", mode="markers") %>%
    plotly::layout(paper_bgcolor="rgba(0,0,0,0)", plot_bgcolor="rgba(0,0,0,0)", xaxis=list(visible=FALSE), yaxis=list(visible=FALSE),
      annotations=list(list(text=paste0(icon,"<br>",msg), showarrow=FALSE, font=list(color=if(is_dark())"#9b91c0" else "#6f6790", size=15), align="center"))) %>%
    plotly::config(displayModeBar = FALSE)

  # A chart's own width, steadied (the Small Mammal Tracker pattern). A chart
  # that reads its width straight from session$clientData is redrawn on every
  # pixel of change, and each redraw swaps the chart for the loading spinner. A
  # scrollbar that comes and goes with the chart moves the width by about 17 px,
  # so a width is taken once and replaced only when it moves by 24 px or more;
  # a hidden chart (width 0) keeps its last width.
  chart_widths <- reactiveValues()
  for (id in c("topBar", "swarmBoard", "yearPlot")) local({
    key <- id; input_name <- paste0("output_", id, "_width")
    observe({
      x <- session$clientData[[input_name]]
      if (is.null(x) || !is.finite(x) || x <= 0) return()
      cur <- isolate(chart_widths[[key]])
      if (is.null(cur) || abs(x - cur) >= 24) chart_widths[[key]] <- x
    }, priority = 100)
  })
  chart_width <- function(id) chart_widths[[id]]

  # TRUE when a plot output is drawn narrower than 520 px (a phone), from the
  # steadied width; NULL (hidden, not yet bound) reads as wide.
  is_narrow <- function(id) { w <- chart_width(id)
    is.numeric(w) && length(w) == 1 && is.finite(w) && w > 0 && w < 520 }

  rv <- reactiveValues(obs=NULL, effort=NULL, traps=NULL, board=NULL, tn=0, nocc=0, effw=NULL, label=NULL, site=NULL, sp=NULL, grid=NULL,
                       meta=NULL, held=NULL, pendingSite=NULL, night_ids=NULL)

  # "One collection (sample, date, taxon) is N% of this catch; ..." with any
  # missing part left out.
  top_record_note <- function(sv) {
    parts <- c(sv$top_sample, if (!is.na(sv$top_date)) format(sv$top_date, "%d %b %Y") else NA_character_, sv$top_taxon)
    parts <- parts[!is.na(parts) & nzchar(parts)]
    sprintf("One collection%s is %d%% of this catch; without it the index is %s.",
            if (length(parts)) paste0(" (", paste(parts, collapse = ", "), ")") else "",
            as.integer(sv$top_share), fmt_index(sv$index_excl_top))
  }

  # "because no species / only 1 species / only N species turned up exactly twice"
  q2_phrase <- function(q2) if (q2 == 0) "no species" else sprintf("only %d species", q2)
  number_word <- function(n) if (n >= 1 && n <= 12) c("One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight",
    "Nine", "Ten", "Eleven", "Twelve")[n] else as.character(n)

  observe({ ch <- mos_state_choices(); updateSelectInput(session, "stateSel", choices = ch, selected = if ("AZ" %in% ch) "AZ" else NULL) })
  observeEvent(input$stateSel, {
    sites <- mos_sites_in_state(input$stateSel)
    sel <- if (!is.null(rv$pendingSite) && rv$pendingSite %in% sites) rv$pendingSite else unname(sites)[1]
    rv$pendingSite <- NULL
    updateSelectInput(session, "site", choices = sites, selected = sel)
  }, ignoreInit = FALSE)
  # ---- The site's stated climate driver (R/climate.R) -------------------------
  # The driver comes from the site's climate setting through the stated table
  # (data/driver_priors.csv), never from a search for the best correlation. The
  # response is this app's yearly night activity (mosquitoes per 24 trap-hours over field-season nights) with thin years removed, the
  # same series the Atlas reads; the weather is Daymet, complete for 1991 on.
  clim_site <- reactive({
    rv$site
  })
  clim_feed <- reactive({
    s <- clim_site(); if (is.null(s) || is.null(CLIM_FEED)) return(NULL)
    f <- CLIM_FEED[CLIM_FEED$site == s, , drop = FALSE]
    if (nrow(f)) f[order(f$year), , drop = FALSE] else NULL
  })
  clim_test <- reactive({
    s <- clim_site(); f <- clim_feed()
    if (is.null(s) || is.null(f) || is.null(CLIM)) return(NULL)
    y <- f[!f$thin & is.finite(f$value), c("year", "value"), drop = FALSE]
    tryCatch(climate_driver_test(CLIM, s, "mosq_activity", y, explore = CLIM_EXPLORE), error = function(e) NULL)
  })
  clim_lines <- reactive(climate_card_lines(clim_test(), "Night activity", "mosquitoes"))

  output$climateDriver <- renderUI({
    ln <- clim_lines(); if (is.null(ln)) return(NULL)
    rail <- switch(ln$tier %||% "none", supported = "rail-strong", suggestive = "rail-mod", "rail-weak")
    div(class = paste("ec ec-climate", rail),
      div(class = "ec-eyebrow", bs_icon("cloud-sun"), tags$span("this site's climate driver")),
      div(class = "ec-clim-line ec-clim-setting", climate_nbsp(ln$setting)),
      if (!is.null(ln$driver)) div(class = "ec-clim-line ec-clim-driver", climate_nbsp(ln$driver)),
      if (!is.null(ln$caveat)) div(class = "ec-clim-line ec-clim-caveat", climate_nbsp(ln$caveat)),
      div(class = "ec-clim-more",
        actionLink("climDetail", "Why this driver, and the years behind it")))
  })

  # the driver and response paired by year, for the scatter and the context line
  clim_pairs <- reactive({
    t <- clim_test(); f <- clim_feed(); s <- clim_site()
    if (is.null(t) || is.null(t$links) || is.null(f)) return(NULL)
    L <- t$links[t$links$role == "lead", , drop = FALSE]; if (!nrow(L)) return(NULL)
    y <- f[!f$thin & is.finite(f$value), c("year", "value"), drop = FALSE]
    m <- climate_pairs(climate_driver_series(CLIM, s, L$driver[1]), y, L$lag[1])
    if (is.null(m) || !nrow(m)) return(NULL)
    list(m = m, L = L[1, ], unit = climate_driver_words(CLIM, s, L$driver[1])$unit)
  })

  output$climScatter <- renderPlotly({
    cp <- clim_pairs()
    if (is.null(cp)) return(note_plot("No paired years yet", "\U0001F326"))
    m <- cp$m; L <- cp$L
    xlab <- sprintf("%s (%s)", L$label, cp$unit)   # the lag is in the note under the chart
    m$pos <- label_positions(m$x, m$y)   # close points put their years on different sides
    p <- plot_ly(m, x = ~x, y = ~y, type = "scatter", mode = "markers+text", text = ~response_year,
                 textposition = ~pos, textfont = list(size = 11), cliponaxis = FALSE,
                 marker = list(size = 9, color = "#1f8a8a"),
                 hovertemplate = paste0("%{text}<br>", L$label, ": %{x:.0f} ", cp$unit,
                                        "<br>mosquitoes per 24 trap-hours: %{y:.1f}<extra></extra>"))
    if (nrow(m) >= 6 && is.finite(L$r)) {
      fit <- stats::lm(y ~ x, data = m); xs <- range(m$x)
      p <- add_lines(p, x = xs, y = as.numeric(stats::predict(fit, data.frame(x = xs))), inherit = FALSE,
                     line = list(color = "#8a97a8", dash = "dash", width = 1.5), hoverinfo = "skip")
    }
    layout(p, showlegend = FALSE, margin = list(t = 18, r = 12),
           xaxis = list(title = xlab, zeroline = FALSE),
           yaxis = list(title = "Mosquitoes per 24 trap-hours, night", zeroline = FALSE, rangemode = "tozero")) |>
      config(displayModeBar = FALSE)
  })

  observeEvent(input$climDetail, {
    t <- clim_test(); ln <- clim_lines(); f <- clim_feed(); s <- clim_site()
    if (is.null(t) || is.null(ln)) return()
    pri <- t$priors; lead <- pri[pri$tier == "lead", , drop = FALSE]
    why_row <- if (nrow(lead)) lead[1, ] else if (!is.null(t$none)) as.data.frame(t$none, stringsAsFactors = FALSE) else NULL
    src <- if (!is.null(why_row) && nzchar(why_row$source_label %||% "")) {
      word <- if (identical(why_row$basis, "published study")) "Source: " else "Related: "
      lab <- htmltools::htmlEscape(why_row$source_label)
      HTML(paste0(word, if (nzchar(why_row$source_url %||% ""))
        sprintf("<a href='%s' target='_blank' rel='noopener'>%s</a>", htmltools::htmlEscape(why_row$source_url, attribute = TRUE), lab)
        else lab, "."))
    }
    cp <- clim_pairs()
    context <- if (!is.null(cp)) {
      m <- cp$m; yrs <- m$response_year - cp$L$lag
      pick <- unique(c(yrs[which.min(m$x)], yrs[which.max(m$x)]))
      words <- vapply(pick, function(yr) sprintf("%d: %s", yr,
        climate_rank_words(CLIM, s, cp$L$driver, yr) %||% ""), "")
      tags$p(class = "clim-context", climate_nbsp(paste0(paste(words, collapse = "; "), ".")))
    }
    links <- t$links
    tab <- if (!is.null(links) && nrow(links)) {
      fmt_r <- function(r) ifelse(is.finite(r), sprintf("%+.2f", r), "")
      fmt_p <- function(p) ifelse(is.finite(p), ifelse(p < 0.001, "under 0.001", formatC(p, format = "f", digits = 2)), "")
      role <- c(lead = "Expected main driver", second = "Second stated driver", explore = "Also tried")[links$role]
      tags$table(class = "table table-sm clim-table",
        tags$thead(tags$tr(tags$th("Driver"), tags$th("Role"), tags$th("Lag, years"), tags$th("Pairs"),
                           tags$th("r"), tags$th("Corrected p"))),
        tags$tbody(lapply(seq_len(nrow(links)), function(i) tags$tr(
          tags$td(links$label[i]), tags$td(unname(role[i])), tags$td(links$lag[i]), tags$td(links$n[i]),
          tags$td(if (links$n[i] >= 6) fmt_r(links$r[i]) else ""),
          tags$td(if (links$n[i] >= 6) fmt_p(links$p_adj[i]) else "")))))
    }
    thin <- if (!is.null(f)) f[f$thin, , drop = FALSE] else NULL
    showModal(modalDialog(
      title = HTML(sprintf("This site's climate driver <span class='si-code'>(%s)</span>", htmltools::htmlEscape(s))),
      easyClose = TRUE, size = "l", footer = modalButton("Close"),
      tags$p(tags$b(climate_nbsp(ln$setting))),
      if (!is.null(why_row)) tags$p(tags$b("Why this driver. "), paste0(sub("\\.$", "", why_row$reason), ". "), src),
      if (!is.null(cp)) tagList(
        plotlyOutput("climScatter", height = "320px"),
        tags$p(class = "clim-note",
          if (nrow(cp$m) < 6) sprintf("%d of 6 %s so far.", nrow(cp$m), if (cp$L$lag == 0L) "years" else "year-pairs")   # the card's own words
          else if (cp$L$lag == 1L) "Each point is one trapping year, labelled with that year and set against the season the year before. The dashed line is a straight-line fit."
          else "Each point is one trapping year, labelled with that year. The dashed line is a straight-line fit."),
        context),
      if (!is.null(tab)) tagList(
        tags$p(class = "clim-note", tags$b("Every driver tried on this card. "),
               "Only the expected main driver can be called supported; the others can say no more than suggestive. ",
               "The corrected p counts all of them."),
        div(class = "clim-table-wrap", tab)),
      if (!is.null(thin) && nrow(thin)) tags$p(class = "clim-note", tags$b("Years left out for thin sampling. "),
        paste0(paste(sprintf("%d (%s)", thin$year, sub("^thin: ", "", thin$note)), collapse = "; "), ".")),
      tags$p(class = "clim-note", tags$b("Where the weather comes from. "),
        HTML(sprintf(paste0("Seasonal rain and temperature are from <a href='%s' target='_blank' rel='noopener'>Daymet v4 R1</a>, ",
          "daily 1 km estimates at the site's coordinates for %d to %d. NEON's own gauge and sensors stay on the monthly ",
          "overlay below; the gauge has gaps that would drop whole seasons."),
          htmltools::htmlEscape(CLIM$meta$doi, attribute = TRUE), CLIM$meta$years[1], CLIM$meta$years[2])))))
  })

  output$siteBio <- renderUI({ req(input$site); b <- site_bio(input$site); if (is.null(b)) return(NULL); div(class="site-bio", bs_icon("info-circle-fill"), span(b)) })
  output$siteCards <- renderUI({
    if (is.null(SITE_INDEX) || !nrow(site_table)) return(NULL)
    div(class="site-cards", lapply(seq_len(nrow(site_table)), function(i){ r <- site_table[i,]
      tags$a(class="site-card", href="#",
        onclick=sprintf("smtLoadStart(%s);Shiny.setInputValue('pickSite',%s,{priority:'event'});return false;", js_str(paste0(r$name, " · loading…")), js_str(r$site)),
        div(class="sc-emoji","\U0001F99F"),
        div(class="sc-body", div(class="sc-name", tags$b(r$site), sprintf(" · %s", r$name)),
          div(class="sc-meta", sprintf("%s · %s species · %s / 24 trap-hours", r$state, r$taxa %||% "n/a", fmt_index(r$mos_per_24h %||% NA))))) }))
  })
  ingest <- function(b, label) {
    if (is.null(b) || is.null(b$effort) || !any(b$effort$valid_effort %in% TRUE)) {
      session$sendCustomMessage("loadDone", list())   # dismiss the overlay immediately; never wait on the 90s timer
      showNotification(HTML("No validated mosquito release is bundled. Run the reviewed refresh workflow before deployment."),
                       type = "error", duration = 12)
      return(invisible())
    }
    b <- mos_bundle_effort_fields(b)   # season_phase + night/day effort_week columns on a v2 bundle
    rv$obs <- b$obs; rv$effort <- b$effort; rv$traps <- b$traps; rv$meta <- b$meta; rv$held <- b$held_identifications
    rv$tn <- b$meta$effort_days %||% b$meta$trap_nights %||% (if (!is.null(b$traps$effort_days)) sum(b$traps$effort_days, na.rm = TRUE) else NA_real_)
    rv$nocc <- b$meta$n_occ_attempted %||% sum(b$effort$valid_effort %in% TRUE)
    rv$effw <- b$effort_week
    rv$night_ids <- night_intervals(b$effort)
    rv$board <- vector_board(b$obs, rv$nocc, rv$tn, rv$night_ids)
    rv$label <- label; rv$site <- b$meta$site; rv$sp <- NULL; rv$grid <- NULL
    shinyjs::show("mainTabsWrap"); shinyjs::show("spPickerWrap"); shinyjs::hide("splash")
    ch <- if (is.null(rv$board)) character(0) else setNames(rv$board$scientificName, sprintf("%s · %s", rv$board$scientificName, rv$board$genus))
    updateSelectizeInput(session, "spSel", choices = c("Pick a species…"="", ch), selected = "", server = TRUE)
    nav_select("tabs", "overview")
    # nav_select() and the update*Input() calls wait for the end of this flush,
    # but a custom message goes out at once. Sent here, "ready" reached the
    # browser first, and a tab chosen in that moment was switched back to
    # Overview when the flush landed. So the count-up and the ready message go
    # after the flush (the browser handles messages in order): by "ready", the
    # switch to Overview, the sidebar updates and the hero are applied.
    session$onFlushed(function() {
      session$sendCustomMessage("countUp", list())
      session$sendCustomMessage("loadDone", list(ok = TRUE))
    }, once = TRUE)
    invisible(TRUE)
  }
  # Every load path (map popup, browse list, search, by-name select, URL) goes
  # through load_site(). Only a bundled site code reaches readRDS(), and a
  # successful load syncs the State/Site selects and the ?site= URL.
  load_site <- function(site, from_url = FALSE){
    site <- toupper(as.character(site %||% "")[1])
    if (is.na(site) || !nzchar(site) || !(site %in% site_table$site)) {
      session$sendCustomMessage("loadDone", list())
      if (!is.na(site) && nzchar(site)) showNotification("That site isn't bundled.", type="error")
      return(invisible(FALSE)) }
    b <- load_site_bundle(site); if (is.null(b)) { session$sendCustomMessage("loadDone", list()); showNotification("That site isn't bundled.", type="error"); return(invisible(FALSE)) }
    row <- site_table[site_table$site==site,]
    if (!isTRUE(ingest(b, sprintf("%s · %s", site, if (nrow(row)) row$name else site)))) return(invisible(FALSE))
    st <- if (nrow(row)) row$state[1] else NA_character_
    if (!is.na(st)) {
      if (identical(input$stateSel, st)) updateSelectInput(session, "site", selected = site)
      else { rv$pendingSite <- site; updateSelectInput(session, "stateSel", selected = st) }
    }
    updateQueryString(paste0("?site=", site), mode = if (from_url) "replace" else "push")
    invisible(TRUE) }
  observeEvent(input$loadBtn, load_site(input$site)); observeEvent(input$pickSite, load_site(input$pickSite))
  # Deep links and browser back/forward: ?site=XXXX loads that site; an empty
  # query returns to the picker.
  url_seen <- FALSE
  observeEvent(session$clientData$url_search, {
    q <- tryCatch(parseQueryString(session$clientData$url_search %||% ""), error = function(e) list())
    want <- toupper(q$site %||% "")
    first <- !url_seen; url_seen <<- TRUE
    if (nzchar(want) && want %in% site_table$site) { if (!identical(want, rv$site)) load_site(want, from_url = TRUE) }
    else if (!first && !nzchar(want) && !is.null(rv$site)) reset_to_picker()   # back to a bare URL
  }, ignoreInit = FALSE)
  observeEvent(input$siteInfo, {
    code <- toupper(as.character(input$siteInfo %||% "")); req(code %in% site_table$site)
    row <- site_table[site_table$site == code, ]; bio <- site_bio(code)
    showModal(modalDialog(easyClose = TRUE, title = sprintf("%s · %s", code, row$name[1]),
      if (!is.null(bio)) p(bio),
      p(sprintf("%s · %s species caught · %s mosquitoes per 24 trap-hours", row$state[1], row$taxa[1] %||% "n/a", fmt_index(row$mos_per_24h[1] %||% NA))),
      effort_cap("Activity is mosquitoes per 24 trap-hours over all years, day and night pooled.", code),
      footer = tagList(modalButton("Close"),
        actionButton("siteInfoLoad", tagList(bs_icon("arrow-right-circle"), " Explore this site"), class = "btn-primary",
          onclick = sprintf("smtLoadStart(%s)", js_str(paste0(row$name[1], " · loading…")))))))
    rv$infoSite <- code
  })
  observeEvent(input$siteInfoLoad, { removeModal(); load_site(rv$infoSite) })

  # ---- How this site was sampled -------------------------------------------
  # The one effort view, reached from every effort-sensitive chart and from
  # About this site: resolved effort per year measured from the site's bundle,
  # then the site's dated notes from SAMPLING_NOTES with NEON's source.
  sampling_year_table <- function(b) {
    yt <- mos_year_index(b$obs, b$effort_week, b$effort); if (is.null(yt) || !nrow(yt)) return(NULL)
    ew <- as.data.frame(b$effort_week)
    per_year <- function(col) if (col %in% names(ew)) as.numeric(tapply(num(ew[[col]]), ew$year, sum)[as.character(yt$year)]) else NA_real_
    yt$day_share <- 100 * per_year("day_hours") / (24 * yt$effort_days)
    yt$off_share <- 100 * per_year("off_hours") / (24 * yt$effort_days)
    yt
  }
  show_how_sampled <- function(code) {
    b <- if (identical(code, rv$site) && !is.null(rv$effort)) list(obs = rv$obs, effort = rv$effort, effort_week = rv$effw)
         else mos_bundle_effort_fields(load_site_bundle(code))
    if (is.null(b) || is.null(b$effort)) return(invisible())
    yt <- sampling_year_table(b)
    notes <- sampling_notes_for(code, if (!is.null(yt)) yt$year else NULL)
    row <- site_table[site_table$site == code, ]
    note_cell <- function(i) paste(c(
      if (isTRUE(yt$thin[i])) paste0("Thin: ", yt$thin_reason[i]),
      if (isTRUE(yt$pending_note[i])) sprintf("%s positive samples await identification", fmt_int(yt$pending_positive[i])),
      if (is.finite(yt$off_share[i]) && yt$off_share[i] >= 10) sprintf("%.0f%% of effort off season", yt$off_share[i])), collapse = "; ")
    showModal(modalDialog(easyClose = TRUE, size = "l",
      title = sprintf("How %s was sampled", code),
      p(class = "qc-cap-note", if (nrow(row)) tagList(tags$b(paste0(row$name[1], ".")), " "),
        "Effort counts trap intervals with a known catch: their hours divided by 24. A thin year has under half this site's usual weeks or effort and is drawn grey on the yearly chart, whose bars use field-season night intervals."),
      if (!is.null(yt)) div(class = "how-tbl-wrap", tags$table(class = "inspect-tbl how-tbl",
        tags$thead(tags$tr(tags$th("Year"), tags$th(class = "grid-num", "Weeks trapped"), tags$th(class = "grid-num", "Effort (24 trap-hours)"),
                           tags$th(class = "grid-num", "Daytime share"), tags$th("Note"))),
        tags$tbody(lapply(seq_len(nrow(yt)), function(i) tags$tr(class = if (isTRUE(yt$thin[i])) "how-thin" else NULL,
          tags$td(yt$year[i]), tags$td(class = "grid-num", yt$weeks[i]), tags$td(class = "grid-num", fmt_num1(yt$effort_days[i])),
          tags$td(class = "grid-num", if (is.finite(yt$day_share[i])) sprintf("%.0f%%", yt$day_share[i]) else "n/a"),
          tags$td(note_cell(i))))))),
      if (nrow(notes)) tagList(h5(class = "how-notes-h", "Dated notes"),
        tags$ul(class = "how-notes", lapply(seq_len(nrow(notes)), function(i) tags$li(
          tags$b(notes$label[i]), sprintf(" (%s). ", note_when(notes$start[i], notes$end[i], notes$kind[i])), notes$text[i], " ",
          tags$a(href = notes$source_url[i], target = "_blank", rel = "noopener", notes$source_label[i], .noWS = "after"), ".")))),
      footer = modalButton("Close")))
  }
  observeEvent(input$howSampled, {
    code <- toupper(as.character(input$howSampled %||% "")); if (!nzchar(code)) code <- rv$site %||% ""
    if (code %in% site_table$site) show_how_sampled(code)
  })

  # "Change site" (in the hero band) -> back to the picker-map landing
  reset_to_picker <- function() {
    rv$obs <- NULL; rv$effort <- NULL; rv$traps <- NULL; rv$board <- NULL; rv$tn <- 0; rv$nocc <- 0
    rv$effw <- NULL; rv$label <- NULL; rv$site <- NULL; rv$sp <- NULL; rv$grid <- NULL; rv$meta <- NULL; rv$held <- NULL
    rv$night_ids <- NULL
    shinyjs::hide("mainTabsWrap"); shinyjs::hide("spPickerWrap"); shinyjs::show("splash")
    # the picker map was hidden while a site was loaded; nudge it to recompute
    # size now that it's visible again, so it never paints blank/grey on return
    session$sendCustomMessage("kickMaps", list())
  }
  observeEvent(input$changeSite, { reset_to_picker(); updateQueryString("?", mode = "push") })

  pick_species <- function(sci, navigate=FALSE){ if (is.null(sci)||is.na(sci)||sci=="") return()
    if (is.null(rv$board) || !(sci %in% rv$board$scientificName)) return()
    rv$sp <- sci; if (!identical(input$spSel, sci)) updateSelectizeInput(session, "spSel", selected=sci); if (navigate) nav_select("tabs","species") }
  observeEvent(input$spSel, if (nzchar(input$spSel %||% "")) pick_species(input$spSel, navigate=TRUE) else rv$sp <- NULL, ignoreInit=TRUE)
  observeEvent(input$qcCardRequest, if (nzchar(input$qcCardRequest %||% "")) pick_species(input$qcCardRequest, navigate=TRUE), ignoreInit=TRUE)
  observeEvent(input$surpriseBtn, { req(rv$board); pick_species(sample(rv$board$scientificName, 1), navigate=TRUE) })
  observeEvent(input$goPulse, nav_select("tabs","pulse")); observeEvent(input$goBoard, nav_select("tabs","board"))
  observeEvent(input$goSpecies, { if (is.null(rv$sp) && !is.null(rv$board)) rv$sp <- rv$board$scientificName[1]; nav_select("tabs","species") })
  observeEvent(input$goMap, nav_select("tabs","map"))
  observeEvent(input$goClimate, nav_select("tabs","climate"))

  # ---- Search the network ------------------------------------------------
  # Filters the small bundled SEARCH_INDEX in memory (no live fetch). Both
  # modes share the app's instant load path: a "Go to site" cell fires the
  # SAME pickSite input the picker map uses, so the row loads from the bundle
  # and lands on Overview, identical to every other site jump.
  go_cell <- function(site) sprintf(
    "<a href='#' class='search-go' onclick=\"smtLoadStart(%s);Shiny.setInputValue('pickSite',%s,{priority:'event'});return false;\">\U0001F99F Go to site &rarr;</a>",
    htmltools::htmlEscape(js_str(paste0(site, " · loading…")), attribute = TRUE), htmltools::htmlEscape(js_str(site), attribute = TRUE))
  # both tables put Site and Name first and four number columns after them
  dt_opts <- list(pageLength = 12, dom = "tip", scrollX = TRUE, columnDefs = list(list(className = "dt-body-right", targets = 2:5)))

  # populate the taxon autocomplete from the index, Culex flagged
  observe({
    if (is.null(SEARCH_INDEX) || is.null(SEARCH_INDEX$taxa)) return()
    tx <- SEARCH_INDEX$taxa
    nm <- sort(unique(tx$scientificName))
    cu <- unique(tx$scientificName[tx$is_culex %in% TRUE])
    lab <- ifelse(nm %in% cu, paste0(nm, "  \U2691 Culex"), nm)
    updateSelectizeInput(session, "searchTaxon", choices = c("Pick a species…" = "", setNames(nm, lab)), selected = "", server = TRUE)
  })

  searchTaxonRows <- reactive({
    req(SEARCH_INDEX, input$searchTaxon); validate(need(nzchar(input$searchTaxon), ""))
    d <- SEARCH_INDEX$taxa[SEARCH_INDEX$taxa$scientificName == input$searchTaxon, , drop = FALSE]
    d[order(-d$activity_index), , drop = FALSE]
  })
  output$searchTaxonCaption <- renderUI({
    if (is.null(SEARCH_INDEX)) return(span(class = "muted", "Search index not built yet. Run scripts/build_search_index.R."))
    if (!nzchar(input$searchTaxon %||% "")) return(span(class = "muted", "Pick a species to see every site where it has been caught."))
    d <- searchTaxonRows(); ns <- nrow(SEARCH_INDEX$sites)
    div(span(class = "search-count", sprintf("%d of %d sites", nrow(d), ns)),
        span(class = "muted", " · ranked by activity, the species' catch per 24 trap-hours at each site; a within-site index, not an absolute ranking between sites"))
  })
  # The estimated total grows with how long a site has been trapped, so the
  # table ranks by the index and shows the effort; the total stays in the CSV.
  output$searchTaxonTbl <- DT::renderDT({
    d <- searchTaxonRows(); validate(need(nrow(d) > 0, "No bundled site has caught this species."))
    nm <- neon_sites$name[match(d$site, neon_sites$site)]
    out <- data.frame(
      Site = d$site, Name = nm,
      `Activity index (per 24 trap-hours)` = d$activity_index,
      `Ubiquity (% of night intervals)` = d$ubiquity,
      `Effort (24 trap-hours)` = d$effort_days %||% rep(NA_real_, nrow(d)),
      Years = ifelse(is.finite(d$year_min) & d$year_min == d$year_max, as.character(d$year_min),
                     paste0(d$year_min, " to ", d$year_max)),
      ` ` = vapply(d$site, go_cell, character(1)),
      check.names = FALSE, stringsAsFactors = FALSE)
    DT::datatable(out, escape = -which(names(out) == " "), rownames = FALSE, selection = "none", options = dt_opts) %>%
      DT::formatRound("Activity index (per 24 trap-hours)", 2) %>% DT::formatRound("Ubiquity (% of night intervals)", 1) %>%
      DT::formatRound("Effort (24 trap-hours)", 0)
  })
  output$searchTaxonCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_species-search_%s_%s.csv",
      gsub("[^A-Za-z]", "", substr(input$searchTaxon %||% "species", 1, 24)), format(Sys.Date(), "%Y%m%d")),
    content = function(file) {
      d <- tryCatch(searchTaxonRows(), error = function(e) NULL)
      if (is.null(d) || !nrow(d)) { utils::write.csv(data.frame(note = "Pick a species first."), file, row.names = FALSE); return() }
      out <- data.frame(site = d$site, name = neon_sites$name[match(d$site, neon_sites$site)],
        scientificName = d$scientificName, genus = d$genus,
        activity_index = d$activity_index, ubiquity = d$ubiquity,
        n_night_intervals = d$n_night_intervals %||% rep(NA_integer_, nrow(d)),
        total = d$total, effort_days = d$effort_days %||% rep(NA_real_, nrow(d)),
        year_min = d$year_min, year_max = d$year_max, stringsAsFactors = FALSE)
      utils::write.csv(out, file, row.names = FALSE, na = "") },
    contentType = "text/csv")

  searchThreshRows <- reactive({
    req(SEARCH_INDEX, SEARCH_INDEX$sites)
    s <- SEARCH_INDEX$sites; v <- suppressWarnings(as.numeric(input$threshVal %||% 0)); if (is.na(v)) v <- 0
    if (identical(input$threshMetric, "index")) s[which((s$mos_per_24h %||% NA) > v), , drop = FALSE]
    else s[which((s$culex_share %||% NA) > v), , drop = FALSE]
  })
  output$searchThreshCaption <- renderUI({
    if (is.null(SEARCH_INDEX)) return(span(class = "muted", "Search index not built yet. Run scripts/build_search_index.R."))
    s <- searchThreshRows(); ns <- nrow(SEARCH_INDEX$sites); v <- input$threshVal %||% 0
    lab <- if (identical(input$threshMetric, "index")) sprintf("activity index over %s per 24 trap-hours", v)
           else sprintf("Culex share over %s%%", v)
    div(span(class = "search-count", sprintf("%d of %d sites", nrow(s), ns)),
        span(class = "muted", sprintf(" · %s · these are within-site indices, not an absolute ranking", lab)))
  })
  output$searchThreshTbl <- DT::renderDT({
    s <- searchThreshRows()
    validate(need(nrow(s) > 0, "No site passes that threshold. Lower the cutoff."))
    nm <- neon_sites$name[match(s$site, neon_sites$site)]
    s <- s[order(if (identical(input$threshMetric, "index")) -s$mos_per_24h else -s$culex_share), , drop = FALSE]
    nm <- neon_sites$name[match(s$site, neon_sites$site)]
    out <- data.frame(
      Site = s$site, Name = nm,
      `Culex share (%)` = s$culex_share,
      `Activity index (per 24 trap-hours)` = s$mos_per_24h,
      Species = s$taxa, `Effort (24-hour units)` = s$effort_days,
      ` ` = vapply(s$site, go_cell, character(1)),
      check.names = FALSE, stringsAsFactors = FALSE)
    DT::datatable(out, escape = -which(names(out) == " "), rownames = FALSE, selection = "none", options = dt_opts) %>%
      DT::formatRound("Culex share (%)", 1) %>% DT::formatRound("Activity index (per 24 trap-hours)", 2) %>%
      DT::formatRound("Effort (24-hour units)", 0)
  })

  # ---- hero ----
  output$heroStats <- renderUI({
    req(!is.null(rv$obs))
    sv <- site_vectors(rv$obs, rv$nocc, rv$tn, rv$effw, if (!is.null(rv$traps)) nrow(rv$traps) else NA); if (is.null(sv)) return(NULL)
    # the count-up prints a whole number with separators, or one decimal;
    # values from 100 up are passed whole so they read 8,074 rather than 8073.9
    hero <- function(v,l,suf="",icon,tone,info=NULL) div(class=paste0("hero-stat hero-",tone),
      div(class="hs-icon", bs_icon(icon)),
      div(if (is.na(v)) div(class="hs-v", "n/a") else div(class="hs-v count-up", `data-target`=if (abs(v) >= 100) round(v) else v, `data-suffix`=suf, "0"),
          div(class="hs-l", l, if (!is.null(info)) info)))
    sxs <- sex_split(rv$obs); f_n <- sum(sxs$count[sxs$sex == "F"]); m_n <- sum(sxs$count[sxs$sex == "M"])
    pct_f <- if (!is.null(sxs) && f_n + m_n > 0) share_num(100 * f_n / (f_n + m_n)) else NA_real_
    m <- rv$meta %||% list()
    valid_days <- m$valid_effort_days %||% sv$effort_days
    unavail_n <- m$n_unavailable_outcome %||% 0L
    dom_note <- if (is.finite(sv$top_share %||% NA) && sv$top_share >= 25)
      p(class = "hero-note", top_record_note(sv))
    div(class="hero-band",
      div(class="hero-title", bs_icon("broadcast"), tags$h1(class = "hero-site", rv$label),
        actionLink("changeSite", tagList(bs_icon("arrow-left-circle"), " change site"), class = "hero-change"),
        downloadLink("reportPdf", tagList(bs_icon("file-earmark-pdf"), " report (PDF)"), class = "hero-report"),
        downloadLink("reportCsv", tagList(bs_icon("filetype-csv"), " summary (CSV)"), class = "hero-report")),
      div(class="hero-grid",
        hero(sv$n_taxa, "species", icon="bug-fill", tone="navy",
          info=info_pop("Species", p("The number of different mosquito species ", tags$b("caught"), " here across all years. CO₂ traps miss day-active and rare species, so the true total is higher (see the Chao2 estimate)."))),
        hero(sv$index, "per 24 trap-hours", icon="activity", tone="terra",
          info=info_pop("Activity index", p("Whole-trap-scaled mosquitoes per ", tags$b("24 trap-hours"), ", a within-site ", tags$b("activity index, not a population"), ". Weather, lure response, and trap encounter all affect it."))),
        hero(pct_f, "female", suf="%", icon="gender-female", tone="pine",
          info=info_pop("Female share", p("Share of sexed mosquitoes that were female. CO₂ traps ", tags$b("select for host-seeking females"), " by design, so a near-all-female catch is the trap working, not a real sex ratio. Males are caught only incidentally."))),
        hero(round(valid_days, 1), "24-hour effort units", icon="clock-history", tone="gold",
          info=info_pop("Sampling effort", p("Sampled effort as ", tags$b("trapHours ÷ 24"), ". Day and night intervals remain separate opportunities even when they share a date."),
            if (unavail_n > 0) p(sprintf("%s of these intervals (%s units) still have a pending, held or unknown catch, so the activity index and the species charts leave them out rather than count them as zero.",
              fmt_int(unavail_n), fmt_int(m$unavailable_effort_days %||% 0)))))),
      effort_cap("Activity is mosquitoes per 24 trap-hours over all years, day and night intervals pooled.", rv$site %||% ""),
      dom_note)
  })

  # ---- Overview ----
  output$topBar <- renderPlotly({
    brd <- rv$board
    if (is.null(brd) || !nrow(brd)) return(note_plot("No target mosquitoes detected during valid sampled intervals", "○"))
    brd <- head(brd[order(-brd$index),], 16)
    # on a phone, full binomials leave no room for the bars: use the standard
    # genus abbreviations there (the hover keeps the full name)
    narrow <- is_narrow("topBar")
    nm <- brd$vernacular %||% brd$scientificName; lab <- if (narrow) abbr_species(nm) else nm
    if (narrow) { short <- ifelse(nchar(lab) > 18, paste0(substr(lab, 1, 17), "…"), lab); if (!anyDuplicated(short)) lab <- short }
    brd$lab <- factor(lab, levels = rev(lab)); brd$full <- nm
    plot_ly(brd, x=~index, y=~lab, type="bar", orientation="h", marker=list(color=genus_col(brd$genus)),
      text=~full, textposition="none", customdata=~ubiquity,
      hovertemplate="%{text}<br>%{x:.2f} per 24 trap-hours · on %{customdata}% of night intervals<extra></extra>") %>%
      plotly_theme(legend=FALSE) %>% plotly::layout(showlegend=FALSE,
        xaxis=list(title=if (narrow) "per 24 trap-hours" else "Activity index (mosquitoes / 24 trap-hours)", nticks=if (narrow) 4 else NULL, tickangle=0),
        yaxis=list(title="", automargin=TRUE), margin=list(l=if (narrow) 10 else 180, t=34),
        annotations=list(list(text=sprintf(if (narrow) "at <b>%s</b>" else "at <b>%s</b> · this site only · color = genus", rv$site %||% "this site"), x=0, y=1.07, xref="paper", yref="paper", showarrow=FALSE, xanchor="left", font=list(color=if(is_dark())"#9b91c0" else "#6f6790", size=11))))
  })
  output$overviewInsight <- renderUI({
    brd <- rv$board
    if (is.null(brd) || !nrow(brd)) return(insight_banner("circle", tone="navy",
      HTML("NEON recorded valid trap effort here but <b>no eligible target mosquitoes</b>. Supported zero catches stay zero; missed, unknown, and held outcomes are not added to that claim.")))
    top <- brd[which.max(brd$index),]; ubi <- brd[which.max(ifelse(is.finite(brd$ubiquity), brd$ubiquity, -1)),]
    sv <- site_vectors(rv$obs, rv$nocc, rv$tn, rv$effw)
    coarse <- if (!is.null(sv) && is.finite(sv$coarse_share %||% NA) && sv$coarse_share >= 0.05)
      sprintf(" %.0f%% of the catch was identified only to genus or family; it is in the site index but not on this species chart.", 100 * sv$coarse_share) else ""
    top_nm <- htmltools::htmlEscape(top$vernacular %||% top$scientificName); ubi_nm <- htmltools::htmlEscape(ubi$vernacular %||% ubi$scientificName)
    lead <- if (identical(top_nm, ubi_nm))
      sprintf("<b>%s</b> is both the most active mosquito here (%s per 24 trap-hours) and the most widespread (on %.0f%% of night intervals).", top_nm, fmt_index(top$index), ubi$ubiquity)
    else sprintf("<b>%s</b> is the most active mosquito here (%s per 24 trap-hours); <b>%s</b> is the most widespread (on %.0f%% of night intervals).", top_nm, fmt_index(top$index), ubi_nm, ubi$ubiquity)
    insight_banner("activity", tone="navy", HTML(sprintf("%s The site holds <span class='ci-hero'>%d</span> species.%s", lead, nrow(brd), coarse)))
  })
  output$siteInsights <- renderUI({
    req(!is.null(rv$obs), !is.null(rv$effort))
    brd <- rv$board
    if (is.null(brd) || !nrow(brd)) {
      valid <- rv$effort[rv$effort$valid_effort %in% TRUE,,drop=FALSE]
      yrs <- range(valid$year,na.rm=TRUE); yr_lab <- if (yrs[1]==yrs[2]) as.character(yrs[1]) else sprintf("%d to %d",yrs[1],yrs[2])
      pts <- c(
        sprintf("Across <b>%s</b>, NEON recorded <b>%s</b> valid day/night trap intervals and <b>%s</b> 24-hour effort units here.",yr_lab,fmt_int(nrow(valid)),fmt_int(sum(valid$effort_days))),
        sprintf("Of those intervals, <b>%s</b> are supported zero catches (<code>targetTaxaPresent = N</code>). Unknown, unusable, held, and missed outcomes remain separate.",fmt_int(sum(valid$zero_catch))),
        "No eligible target mosquitoes were identified, so activity is <b>zero for supported sampled intervals</b>; species richness and composition estimates are unavailable rather than invented.")
      return(tags$ul(class="insight-list",lapply(pts,function(t) tags$li(HTML(t)))))
    }
    ch <- chao2_collections(rv$obs, rv$nocc)
    yrs <- range(rv$meta$years %||% rv$obs$year, na.rm=TRUE); yr_lab <- if (yrs[1]==yrs[2]) as.character(yrs[1]) else sprintf("%d to %d", yrs[1], yrs[2])
    gs <- genus_share(rv$obs); culex <- if (!is.null(gs)) gs$share[gs$genus=="Culex"] else NA
    pts <- c(
      sprintf("Over <b>%s</b>, NEON recorded about <b>%s</b> 24-hour units of trap effort with a known catch here and an estimated <b>%s</b> mosquitoes from <b>%d</b> identified species.",
        yr_lab, fmt_int(rv$tn), fmt_int(sum(brd$total)), nrow(brd)))
    if (length(culex) && !is.na(culex) && culex > 0)
      pts <- c(pts, sprintf("<b>Culex</b> makes up about <b>%.0f%%</b> of the catch here. Some Culex species are West Nile virus vectors, but this is trap activity only, not an infection or health-risk measure.", culex))
    if (!is.null(ch)) {
      cov <- site_coverage(rv$obs, rv$nocc)
      ci_ok <- is.finite(ch$ci_lo) && is.finite(ch$ci_hi)
      if (ch$unstable && is.finite(cov))
        pts <- c(pts, if (ci_ok) sprintf("Traps caught <b>%d</b> species. Sample coverage is <b>%.0f%%</b>: almost every trap record belongs to a species already found, so the ones still missing are rare in these traps. Chao2 puts the total at <b>%.0f to %.0f</b> species, a wide range because %s turned up exactly twice.", ch$S_obs, round(100 * cov), ch$ci_lo, ch$ci_hi, q2_phrase(ch$Q2))
          else sprintf("Traps caught <b>%d</b> species. Sample coverage is <b>%.0f%%</b>: almost every trap record belongs to a species already found. Chao2 gives about <b>%.0f</b>, a volatile estimate because %s turned up exactly twice.", ch$S_obs, round(100 * cov), ch$chao2, q2_phrase(ch$Q2)))
      else
        pts <- c(pts, sprintf("Traps caught <b>%d</b> species; <b>Chao2</b> (across %s sampled intervals) estimates at least <b>%.0f</b> really use the site. CO₂ traps miss day-active and rare mosquitoes.", ch$S_obs, fmt_int(ch$m), ch$chao2))
    }
    tags$ul(class="insight-list", lapply(pts, function(t) tags$li(HTML(t))))
  })

  # ---- genus + sex composition strip ----
  output$compStrip <- renderPlotly({
    req(!is.null(rv$obs)); gs <- genus_share(rv$obs); sx <- sex_split(rv$obs)
    if (is.null(gs) || is.null(sx)) return(note_plot("No composition data"))
    sx$share <- round(100 * sx$count / max(1, sum(sx$count)), 1)
    p <- plot_ly()
    for (i in seq_len(nrow(gs))) p <- p %>% add_trace(x = gs$share[i], y = "By genus", type="bar", orientation="h",
      name = gs$genus[i], showlegend = FALSE, marker=list(color=genus_col(gs$genus[i])),
      hovertemplate=sprintf("%s · %.1f%% of catch<extra></extra>", gs$genus[i], gs$share[i]))
    # No plotly legend: the locked sex palette reuses two genus hues (Female =
    # Aedes violet, Male = Anopheles cyan), so the key is two labelled HTML rows
    # under the banner (compInsight), which also wrap on a phone.
    for (i in seq_len(nrow(sx))) { lab <- unname(sex_lab[sx$sex[i]])
      p <- p %>% add_trace(x = sx$share[i], y = "By sex", type="bar", orientation="h",
        name = lab, showlegend = FALSE, marker=list(color=sex_col(sx$sex[i])),
        hovertemplate=sprintf("%s · %.1f%% of all catch<extra></extra>", lab, sx$share[i])) }
    p %>% plotly_theme() %>% plotly::layout(barmode="stack", showlegend=FALSE,
      xaxis=list(title="", ticksuffix="%", range=c(0,100)),
      yaxis=list(title="", categoryorder="array", categoryarray=c("By sex", "By genus")), margin=list(l=70, t=6, b=30))
  })
  output$compInsight <- renderUI({
    req(!is.null(rv$obs)); gs <- genus_share(rv$obs); sx <- sex_split(rv$obs)
    if (is.null(gs) || is.null(sx)) return(insight_banner("circle", tone="terra",
      "No eligible target catch is available, so genus and sex composition are not estimated."))
    f <- sum(sx$count[sx$sex=="F"]); m <- sum(sx$count[sx$sex=="M"]); u <- sum(sx$count[sx$sex=="U"])
    femp <- if (f + m > 0) share_num(100 * f / (f + m)) else NA_real_       # of SEXED, the same denominator as the hero badge
    pct_u <- round(100 * u / max(1, f + m + u))
    chip <- function(name, col, share) tags$span(class = "comp-chip", tags$i(class = "comp-sw", style = sprintf("background:%s", col)), sprintf("%s %s", name, share))
    sx_in <- sx[sx$count > 0, , drop = FALSE]
    key <- div(class = "comp-key",
      div(class = "comp-key-row", tags$span(class = "comp-key-lab", "Genus"),
        lapply(seq_len(nrow(gs)), function(i) chip(gs$genus[i], genus_col(gs$genus[i]), share_lab(100 * gs$total[i] / sum(gs$total))))),
      div(class = "comp-key-row", tags$span(class = "comp-key-lab", "Sex"),
        lapply(seq_len(nrow(sx_in)), function(i) chip(unname(sex_lab[sx_in$sex[i]]), sex_col(sx_in$sex[i]), share_lab(100 * sx_in$count[i] / sum(sx$count))))))
    tagList(insight_banner("pie-chart", tone="terra", HTML(sprintf("The catch is <b>%.0f%%</b> %s, and <span class='ci-hero'>%s%% of the sexed mosquitoes are female</span>%s. CO₂ traps mainly draw host-seeking females, so this split describes the trap, not the population.",
      gs$share[1], htmltools::htmlEscape(gs$genus[1]), ifelse(is.na(femp), "n/a", as.character(femp)),
      if (pct_u >= 20) sprintf(" (%d%% of the catch was left unsexed)", pct_u) else ""))), key)
  })

  # ---- Site-level data quality (Overview) ----
  site_qc_r <- reactive({ req(!is.null(rv$obs)); site_qc(rv$obs, rv$effort, rv$held, rv$meta) })
  output$siteQcCard <- renderUI({
    q <- site_qc_r(); req(!is.null(q))
    r <- q$rows
    tagList(
      tags$table(class = "inspect-tbl site-qc-tbl",
        tags$thead(tags$tr(tags$th("Check"), tags$th(class = "grid-num", "Count"), tags$th("What it means"))),
        tags$tbody(lapply(seq_len(nrow(r)), function(i) tags$tr(
          tags$td(r$check[i]), tags$td(class = "grid-num", fmt_int(r$n[i])), tags$td(r$detail[i]))))),
      div(class = "sizelab-toolbar",
        downloadButton("siteQcCsv", "Site data-quality summary (CSV)", class = "smt-clear-btn"),
        if (!is.null(q$held) && nrow(q$held)) downloadButton("heldCsv", "Held identifications (CSV)", class = "smt-clear-btn")))
  })
  output$siteQcCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_site-QC_%s_%s.csv", rv$site %||% "site", format(Sys.Date(), "%Y%m%d")),
    content = function(file) { q <- site_qc_r(); utils::write.csv(cbind(site = rv$site %||% NA_character_, q$rows), file, row.names = FALSE, na = "") },
    contentType = "text/csv")
  output$heldCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_held-identifications_%s_%s.csv", rv$site %||% "site", format(Sys.Date(), "%Y%m%d")),
    content = function(file) { h <- rv$held; req(!is.null(h)); utils::write.csv(cbind(site = rv$site %||% NA_character_, as.data.frame(h)), file, row.names = FALSE, na = "") },
    contentType = "text/csv")

  # ---- The Pulse (signature) ----
  output$pulsePlot <- renderPlotly({
    req(!is.null(rv$obs)); pk <- pulse_phenology(rv$obs, rv$effw); if (is.null(pk) || nrow(pk) < 2) return(note_plot("Not enough weekly trapping to draw a pulse"))
    cl <- if (!is.null(SITE_CLIMATE)) SITE_CLIMATE[SITE_CLIMATE$site == rv$site, , drop = FALSE] else NULL
    muted <- if (is_dark()) "#9b91c0" else "#6f6790"
    reg <- precip_regime(cl)
    band_fill <- if (is_dark()) "rgba(149,118,255,0.26)" else "rgba(124,82,224,0.14)"   # brighten on the dark surface so the IQR/monsoon bands don't vanish
    mons_fill <- if (is_dark()) "rgba(120,200,40,0.22)"  else "rgba(95,158,18,0.14)"
    p <- plot_ly()
    # band = the middle 50% of years (25th to 75th percentile across years)
    if (any(pk$q75 > pk$q25)) p <- p %>%
      add_trace(x=c(pk$week, rev(pk$week)), y=c(pk$q75, rev(pk$q25)), type="scatter", mode="lines",
        fill="toself", fillcolor=band_fill, line=list(width=0), name="middle 50% of years", hoverinfo="skip", showlegend=FALSE)
    p <- p %>% add_trace(x=~pk$week, y=~pk$index, type="scatter", mode="lines+markers", name="Activity (median)",
      line=list(color=DDL$violet, width=3), marker=list(color=DDL$violet, size=6),
      customdata=~pk$n_years, hovertemplate="week %{x}<br>%{y:.1f} / 24 trap-hours (median of %{customdata} yrs)<extra></extra>")
    shp <- list()
    if (reg %in% c("monsoon","summer_rain")) {
      wlo <- (cl$monsoon_month_min[1] - 1) * 4.345; whi <- cl$monsoon_month_max[1] * 4.345
      shp <- list(list(type="rect", xref="x", yref="paper", x0=wlo, x1=whi, y0=0, y1=1,
        fillcolor=mons_fill, line=list(width=0), layer="below"))
    }
    band_note <- switch(reg,
      monsoon     = " · shaded band = the summer-monsoon window",
      summer_rain = " · shaded band = the warm-season-rain window",
      if (!is.null(cl) && nrow(cl) && isTRUE(cl$has_gauge[1])) " · no summer-rain peak here (winter/spring-rain site)" else " · no NEON rain gauge here, so no precip band")
    p %>% plotly_theme() %>% plotly::layout(shapes=shp,
      xaxis=list(title="Week of the year", range=c(0,53)), yaxis=list(title="Mosquitoes / 24 trap-hours", rangemode="tozero"),
      margin=list(l=56, r=20, t=44, b=44),
      annotations=list(list(text=sprintf("at <b>%s</b>%s", rv$site %||% "this site", band_note), x=0, y=1.1, xref="paper", yref="paper", showarrow=FALSE, xanchor="left", font=list(color=muted, size=11))))
  })
  output$pulseInsight <- renderUI({
    req(!is.null(rv$obs)); pk <- pulse_phenology(rv$obs, rv$effw); req(!is.null(pk), nrow(pk) >= 2)
    if (!any(pk$index > 0,na.rm=TRUE)) {
      any_catch <- isTRUE(sum(num(target_only(rv$obs)$count), na.rm = TRUE) > 0)
      return(insight_banner("circle", tone="navy", HTML(if (any_catch)
        "No week has a non-zero median across the years it was trapped, so this explorer does not name a seasonal peak."
        else "Valid trapping weeks are shown at <b>zero activity</b>. No target mosquitoes were detected, so this explorer does not estimate a seasonal peak.")))
    }
    pkk <- pulse_peak(pk, rv$obs)
    cl <- if (!is.null(SITE_CLIMATE)) SITE_CLIMATE[SITE_CLIMATE$site == rv$site, , drop = FALSE] else NULL
    reg <- precip_regime(cl); desert <- identical(biome_of(rv$site), "desert")
    head_txt <- sprintf("Activity %s around <b>week %d (%s)</b>, %s. ", if (isTRUE(pkk$years_total == 1)) "peaked" else "peaks",
      pkk$week, pkk$month_label, peak_support_text(pkk))
    yrs <- rv$meta$years %||% integer(0)
    era_txt <- paste0(
      if (length(yrs) && min(yrs) < 2018 && max(yrs) >= 2018) " Two trapping designs are pooled here: from 2018 each bout has one night instead of two." else "",
      if (length(yrs) && max(yrs) >= 2024) " From 2024 NEON baited the traps with CO₂ canisters instead of dry ice." else "",
      if (identical(rv$site, "PUUM") && max(yrs) >= 2022) " At PUUM canisters replaced dry ice in mid-2022." else "")
    body <- if (reg == "monsoon")
      "The activity peak overlaps this site's <b>summer-monsoon window</b>, a descriptive pattern consistent with rain-created habitat and emergence timing; it does not show that rain caused the peak."
    else if (reg == "summer_rain")
      "The activity peak overlaps the site's <b>warm-season rain and warmth</b>. This is descriptive and correlational; most precipitation here falls outside summer, so this is not a monsoon system."
    else if (desert)
      "This is a desert site, but <b>there is no supported NEON rain overlay here</b>, so the chart does not place activity against a local rain window."
    else
      "This cooler-site pattern is shown beside seasonal warmth, but the observational series does not establish a thermal cause."
    insight_banner("activity", tone="navy", HTML(paste0(head_txt, body, era_txt)))
  })
  # the signature weekly pulse, as a tidy CSV (one row per week of year, Sunday start)
  output$pulseCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_pulse_%s_%s.csv", rv$site %||% "site", format(Sys.Date(), "%Y%m%d")),
    content = function(file) {
      pk <- pulse_phenology(rv$obs, rv$effw)
      if (is.null(pk) || !nrow(pk)) { utils::write.csv(data.frame(note = "No weekly pulse for this site."), file, row.names = FALSE); return() }
      cl <- if (!is.null(SITE_CLIMATE)) SITE_CLIMATE[SITE_CLIMATE$site == rv$site, , drop = FALSE] else NULL
      mlo <- if (!is.null(cl) && nrow(cl)) cl$monsoon_month_min[1] else NA
      mhi <- if (!is.null(cl) && nrow(cl)) cl$monsoon_month_max[1] else NA
      out <- data.frame(site = rv$site %||% NA_character_, week = pk$week,
                        index_median = round(pk$index, 3), q25 = round(pk$q25, 3), q75 = round(pk$q75, 3),
                        n_years = pk$n_years, monsoon_month_min = mlo, monsoon_month_max = mhi)
      utils::write.csv(out, file, row.names = FALSE, na = "") },
    contentType = "text/csv")

  # ---- Community (on the Pulse tab) ----
  # mos_accum is the one non-trivial computation; cache it per-site so it runs ONCE
  # (not once per output, and not again on every dark-mode toggle that re-runs the
  # themed render expr). Keyed only on the data, so theme flips reuse it.
  accum <- reactive({ req(!is.null(rv$obs)); mos_accum(rv$obs, rv$effort) })
  output$accumPlot <- renderPlotly({
    ac <- accum(); if (is.null(ac)) return(note_plot("Not enough collection occasions for an accumulation curve"))
    plot_ly(ac, x=~occasions, y=~richness, type="scatter", mode="lines", line=list(color=DDL$violet, width=3),
      fill="tozeroy", fillcolor=if (is_dark()) "rgba(149,118,255,0.18)" else "rgba(124,82,224,0.08)",
      hovertemplate="%{x} sampled intervals<br>%{y:.0f} species<extra></extra>") %>%
      plotly_theme(legend=FALSE) %>% plotly::layout(xaxis=list(title="Collection occasions (sampled intervals)"), yaxis=list(title="Species found"))
  })
  output$accumInsight <- renderUI({
    ac <- accum(); req(!is.null(ac))
    if (!any(ac$richness > 0)) return(insight_banner("circle", tone="pine",
      HTML(sprintf("Across <b>%s sampled intervals</b>, no eligible mosquito species accumulated. Supported sampled zeros remain visible; this does not prove mosquitoes were absent outside the trap method.", fmt_int(nrow(ac))))))
    si <- site_incidence(rv$obs, rv$nocc)
    gain <- if (is.null(si)) NA_real_ else length(si$Y) - rarefy_incidence(si$Y, si$T, floor(0.9 * si$T))
    cov <- site_coverage(rv$obs, rv$nocc)
    rising <- is.finite(gain) && (gain >= 1 || (is.finite(cov) && cov < 0.95))
    insight_banner("graph-up", tone="pine", HTML(sprintf("By <b>%s</b> sampled intervals, <span class='ci-hero'>%.0f</span> species had turned up.%s",
      fmt_int(ac$occasions[nrow(ac)]), ac$richness[nrow(ac)],
      if (rising) sprintf(" The last tenth of trapping added about %.0f new species, so more trapping would likely find more.", gain)
      else " The last tenth of trapping added under one new species.")))
  })
  output$chaoBanner <- renderUI({
    ch <- chao2_collections(rv$obs, rv$nocc)
    if (is.null(ch)) return(insight_banner("circle", tone="gold",
      "Species-richness extrapolation is unavailable because no eligible species incidence was observed."))
    cov <- site_coverage(rv$obs, rv$nocc)
    ci_txt <- if (is.finite(ch$ci_lo) && is.finite(ch$ci_hi)) {
      if (round(ch$ci_lo) == round(ch$ci_hi)) sprintf("%.0f species", ch$ci_lo) else sprintf("%.0f to %.0f species", ch$ci_lo, ch$ci_hi)
    } else "wide"
    uncaught <- max(0, round(ch$chao2 - ch$S_obs))
    chao_pop <- info_pop("Chao2 estimate",
      if (uncaught == 0) p(tags$b("Chao2"), sprintf(" (Chao 1987) finds no sign of species the traps are missing: %s.",
        if (ch$Q1 == 0) "no species turned up in just one interval" else "just one species turned up in a single interval"))
      else p(tags$b("Chao2"), " estimates ", tags$b(sprintf("%.0f", ch$chao2)), " species use the site (95% CI ", tags$b(ci_txt), "; Chao 1987), so roughly ", tags$b(sprintf("%.0f", uncaught)), " remain uncaught."),
      if (ch$unstable) p(class="pop-caveat", bsicons::bs_icon("exclamation-triangle"),
        sprintf(" %s %s caught at exactly two occasions (Q2 = %d), so this point estimate is volatile. Read the range and the coverage, not the single number.",
          sub("^only", "Only", sub("^no", "No", q2_phrase(ch$Q2))), if (ch$Q2 == 1) "was" else "were", ch$Q2)))
    chao_box <- function(txt) div(class = "chart-insight ci-gold", bsicons::bs_icon("calculator"), div(class = "ci-text", HTML(txt)), chao_pop)
    if (ch$unstable && is.finite(cov))
      chao_box(sprintf("Caught <b>%d</b> species across %s sampled intervals. Sample coverage is <b>%.0f%%</b>: almost every trap record belongs to a species already found, so the ones still missing are rare in these traps. Chao2 puts the total at <b>%s</b>, a wide range because %s turned up exactly twice.", ch$S_obs, fmt_int(ch$m), round(100 * cov), ci_txt, q2_phrase(ch$Q2)))
    else if (uncaught == 0)
      chao_box(sprintf("Caught <b>%d</b> species across %s sampled intervals. <b>Chao2</b> finds no sign of species the traps are missing.",
        ch$S_obs, fmt_int(ch$m)))
    else
      chao_box(sprintf("Caught <b>%d</b> species across %s sampled intervals. <b>Chao2</b> estimates <span class='ci-hero'>%.0f</span> use the site (95%% CI %s). Roughly <b>%.0f</b> remain uncaught.",
        ch$S_obs, fmt_int(ch$m), ch$chao2, ci_txt, uncaught))
  })

  # ---- Swarm Board (flagship) ----
  output$swarmBoard <- renderPlotly({
    brd <- rv$board
    if (is.null(brd) || !nrow(brd)) return(note_plot("No species to place: valid sampled intervals had no eligible target catch", "○"))
    brd$reliable <- brd$n_occ_present >= 3
    brd$col <- genus_col(brd$genus); brd$col[!brd$reliable] <- "rgba(138,135,160,0.35)"
    brd$tip <- paste0("<span class='smt-pin-emoji'>\U0001F99F</span> <b><em>", htmltools::htmlEscape(brd$scientificName), "</em></b><br/>",
      "<em>genus ", htmltools::htmlEscape(brd$genus), "</em><br/>",
      "<span class='smt-pin-stats'>", fmt_index(brd$index), " / 24 trap-hours · on ", brd$ubiquity, "% of night intervals<br/>",
      ifelse(brd$female + brd$male > 0, paste0(share_lab(100 * brd$female / pmax(1e-9, brd$female + brd$male)), " female"), "sex not recorded"), " · ", fmt_int(brd$total), " caught</span>",
      ifelse(brd$reliable, "", "<br/><span class='smt-pin-rar' style='color:#ffd9a7'>⚠ few nights</span>"),
      "<br/><span class='smt-open' role='button' tabindex='0' data-tag='", htmltools::htmlEscape(brd$scientificName, attribute = TRUE), "'>\U0001F9EC Open species profile &rarr;</span>",
      "<br/><em class='smt-pin-hint'>Tap the dot to pin this card</em>")
    qcol <- if (is_dark()) "#a99fce" else "#7e72a8"; muted <- if (is_dark()) "#9b91c0" else "#6f6790"
    p <- plot_ly()
    for (g in unique(brd$genus)) { sub <- brd[brd$genus %in% g, ]
      p <- p %>% add_trace(data=sub, x=~ubiquity, y=~index, type="scatter", mode="markers", name=g %||% "other",
        customdata=~tip, marker=list(color=sub$col, size=12, opacity=0.82, line=list(color="#fff", width=0.5)),
        text=~scientificName, hovertemplate="<b>%{text}</b><br>%{x}% of night intervals · %{y:.2f}/24 trap-hours<extra></extra>") }
    mx <- stats::median(brd$ubiquity); my <- stats::median(brd$index[brd$reliable])
    xr <- range(brd$ubiquity); yr <- range(brd$index); px <- diff(xr)*0.02; py <- diff(yr)*0.02
    qlab <- function(x,y,t,xa,ya) list(text=t, x=x, y=y, xref="x", yref="y", showarrow=FALSE, xanchor=xa, yanchor=ya, font=list(color=qcol, size=10.5))
    # the four corner labels overlap on a phone, so they show only where there is room
    narrow <- is_narrow("swarmBoard")
    ann <- c(list(list(text=sprintf(if (narrow) "at <b>%s</b> · each dot is a species" else "at <b>%s</b> (this site) · each dot is a species · ubiquity × activity (not a population) · color = genus", rv$site %||% "this site"), x=0, y=1.07, xref="paper", yref="paper", showarrow=FALSE, xanchor="left", font=list(color=muted, size=11))),
      if (!narrow) list(
        qlab(xr[2]-px, yr[2]-py, "EVERYWHERE & BUSY \U0001F525", "right", "top"),
        qlab(xr[1]+px, yr[2]-py, "LOCALLY BUSY", "left", "top"),
        qlab(xr[2]-px, yr[1]+py, "THINLY EVERYWHERE", "right", "bottom"),
        qlab(xr[1]+px, yr[1]+py, "SELDOM CAUGHT", "left", "bottom")))
    if (!is.null(rv$sp)) { ir <- brd[brd$scientificName == rv$sp, ]
      if (nrow(ir)==1) p <- p %>% add_trace(x=ir$ubiquity, y=ir$index, type="scatter", mode="markers", name="★ viewing", customdata=ir$tip, showlegend=TRUE,
        marker=list(symbol="diamond", size=18, color="#e8920f", line=list(color="#fff", width=1.6)), hovertemplate=paste0("viewing ", ir$vernacular %||% ir$scientificName, "<extra></extra>")) }
    p %>% plotly_theme() %>% plotly::layout(xaxis=list(title=if (narrow) "% of night intervals" else "Ubiquity (% of night intervals with the species)"),
      yaxis=list(title=if (narrow) "per 24 trap-hours" else "Activity index (mosquitoes / 24 trap-hours)", rangemode="tozero"),
      shapes=list(list(type="line", xref="x", yref="paper", x0=mx, x1=mx, y0=0, y1=1, line=list(color=qcol, dash="dot", width=1)),
                  list(type="line", xref="paper", yref="y", x0=0, x1=1, y0=my, y1=my, line=list(color=qcol, dash="dot", width=1))),
      annotations=ann, hovermode="closest")
  })
  output$spCardSlot <- renderUI({
    if (is.null(rv$sp)) return(div(class="qc-empty", div(class="qc-empty-icon","\U0001F99F"), h4("Tap a species to see its card"),
      p("Tap a dot above and choose “Open species profile”, or use the species picker above the tabs.")))
    r <- rv$board[rv$board$scientificName == rv$sp,]; if (!nrow(r)) return(NULL)
    div(class="lab-sel", span(class="ls-emoji","\U0001F9EC"),
      div(class="ls-body", div(class="ls-id", tags$b(em(r$scientificName)), sprintf(" · %s / 24 trap-hours · %.1f%% of night intervals", fmt_index(r$index), r$ubiquity)),
        div(class="ls-dom", sprintf("genus %s", r$genus))),
      actionButton("goSpFromCard", tagList(bs_icon("arrows-fullscreen"), " Open full profile"), class="btn-outline-dark btn-sm"))
  })
  observeEvent(input$goSpFromCard, nav_select("tabs","species"))

  # ---- Species profile (downloadable card + QC flags) ----
  sp_years <- reactive({ req(rv$sp); catch_by_year(rv$obs, rv$sp, rv$effw, rv$effort) })
  # one tick per year when each gets 44 px or more (a phone card fits about six)
  year_dtick <- function(n) { w <- chart_width("yearPlot")
    if (is.null(w) || !is.finite(w) || w <= 0 || n < 2) 1 else max(1, ceiling(44 * n / w)) }
  # Stack mark labels in rows so none overlaps and none leaves the chart. A label
  # starts at its mark, or ends there when that needs less sliding, and slides
  # only as far as it must to stay inside the chart's full width (margins ml and
  # mr included). px per character is measured for 10 px text and errs wide, so
  # a drawn label sits inside its estimated box. Returns each label's row, its
  # anchor and its px shift from the mark: an unslid label is anchored at its
  # mark, a slid one by its left edge.
  stack_labels <- function(x, label, xr, width_px, ml = 52, mr = 8) {
    n <- length(x); if (!n) return(list(row = integer(0), anchor = character(0), shift = numeric(0)))
    px_per_x <- width_px / diff(xr); w <- 5.4 * nchar(label) + 8
    pos <- (x - xr[1]) * px_per_x
    lo <- 2 - ml; hi <- width_px + mr - 2
    fit <- function(a) pmax(pmin(a, hi - w), lo)
    a_start <- pos + 3; a_end <- pos - 3 - w
    use_start <- abs(fit(a_start) - a_start) <= abs(fit(a_end) - a_end)
    a <- ifelse(use_start, fit(a_start), fit(a_end)); b <- a + w
    slid <- abs(a - ifelse(use_start, a_start, a_end)) > 0.5
    row <- integer(n); ends <- numeric(0)
    for (i in order(a)) {
      r <- which(ends + 6 <= a[i])[1]
      if (is.na(r)) { ends <- c(ends, b[i]); r <- length(ends) } else ends[r] <- b[i]
      row[i] <- r - 1L
    }
    list(row = row, anchor = ifelse(!slid & !use_start, "right", "left"),
         shift = ifelse(slid, a - pos, ifelse(use_start, 3, -3)))
  }
  # Bars: field-season night catch per 24 trap-hours, comparable across the 2018
  # change. Diamonds: every interval pooled, the hero's unit. Grey: a thin year.
  # Marks come from SAMPLING_NOTES (sampling_marks): dashed lines for design and
  # method changes, light bands over thin or missing years inside a gap.
  output$yearPlot <- renderPlotly({
    sci <- rv$sp; req(sci); my <- sp_years(); if (is.null(my) || !nrow(my)) return(note_plot("No yearly data"))
    bar_col <- genus_col((rv$board$genus[rv$board$scientificName == sci])[1] %||% "other")
    if (isTRUE(my$raw[1])) return(plot_ly(my, x=~year, y=~mosquitoes, type="bar", marker=list(color=bar_col),
            hovertemplate="%{x}<br>%{y} caught (est., raw)<extra></extra>") %>%
      plotly_theme(legend=FALSE) %>% plotly::layout(xaxis=list(title="", dtick=1, tickformat="d"), yaxis=list(title="caught (raw)"), margin=list(l=46,r=10,t=10,b=28)))
    dark <- is_dark(); muted <- if (dark) "#9b91c0" else "#6f6790"; mark_col <- if (dark) "#a99fce" else "#8a87a0"
    thin_col <- if (dark) "rgba(155,145,192,0.35)" else "rgba(138,135,160,0.40)"
    my$col <- ifelse(my$thin, thin_col, bar_col)
    thin_txt <- ifelse(my$thin, paste0("<br>Thin year: ", my$thin_reason), "")
    pend_txt <- ifelse(my$pending_note, paste0("<br>", vapply(my$pending_positive, pending_note_text, character(1))), "")
    my$tip <- ifelse(is.finite(my$night_index),
      sprintf("<b>%d</b>: %s per 24 trap-hours at night, field season<br>%s caught over %s night units%s%s", my$year, fmt_index(my$night_index),
        fmt_int(my$night_catch), fmt_num1(my$night_hours / 24), thin_txt, pend_txt),
      sprintf("<b>%d</b>: no field-season night trapping%s", my$year, thin_txt))
    my$ptip <- sprintf("%d, all intervals pooled: %s per 24 trap-hours<br>%s caught over %s effort units in %d weeks", my$year,
      fmt_index(my$index), fmt_int(my$mosquitoes), fmt_num1(my$effort_days), my$weeks)
    xr <- c(min(my$year) - 0.6, max(my$year) + 0.6)
    w <- chart_width("yearPlot"); plot_w <- if (is.numeric(w) && length(w) == 1 && is.finite(w) && w > 0) w - 60 else 600
    mk <- sampling_marks(rv$site, my[, c("year", "thin")])
    shp <- list(); ann <- list()
    for (i in seq_len(nrow(mk$bands))) shp[[length(shp) + 1L]] <- list(type="rect", xref="x", yref="paper", x0=mk$bands$x0[i], x1=mk$bands$x1[i],
      y0=0, y1=1, fillcolor=if (dark) "rgba(169,159,206,0.14)" else "rgba(138,135,160,0.13)", line=list(width=0), layer="below")
    for (i in seq_len(nrow(mk$lines))) shp[[length(shp) + 1L]] <- list(type="line", xref="x", yref="paper", x0=mk$lines$x[i], x1=mk$lines$x[i],
      y0=0, y1=1, line=list(color=mark_col, dash="dash", width=1))
    # one label per mark: each line, and the first band of each gap
    first_band <- if (nrow(mk$bands)) !duplicated(mk$bands$label) else logical(0)
    lab <- data.frame(x = c(mk$lines$x, mk$bands$x0[first_band]), label = c(mk$lines$label, mk$bands$label[first_band]),
                      text = c(mk$lines$text, mk$bands$text[first_band]), stringsAsFactors = FALSE)
    st <- stack_labels(lab$x, lab$label, xr, plot_w)
    for (i in seq_len(nrow(lab))) ann[[length(ann) + 1L]] <- list(x = lab$x[i], y = 1, xref = "x", yref = "paper", text = htmltools::htmlEscape(lab$label[i]),
      showarrow = FALSE, xanchor = st$anchor[i], yanchor = "bottom", xshift = st$shift[i], yshift = 2 + 14 * st$row[i],
      font = list(color = muted, size = 10), hovertext = htmltools::htmlEscape(lab$text[i]))
    # the pending-identification note: an asterisk over the bar, the sentence on hover
    for (i in which(my$pending_note)) ann[[length(ann) + 1L]] <- list(x = my$year[i], y = max(my$night_index[i], my$index[i], 0, na.rm = TRUE),
      xref = "x", yref = "y", text = "*", showarrow = FALSE, yanchor = "bottom", font = list(color = muted, size = 14),
      hovertext = pending_note_text(my$pending_positive[i]))
    n_rows <- if (length(st$row)) max(st$row) + 1L else 0L
    plot_ly(my, x=~year) %>%
      add_bars(y=~night_index, marker=list(color=my$col), text=~tip, textposition="none", hovertemplate="%{text}<extra></extra>", name="night, field season") %>%
      add_markers(y=~index, customdata=~ptip, marker=list(symbol="diamond", size=7, color=ifelse(my$thin, thin_col, if (dark) "#e9e4fb" else "#221d36"),
        line=list(color=if (dark) "#1b1530" else "#ffffff", width=1)), hovertemplate="%{customdata}<extra></extra>", name="all intervals") %>%
      plotly_theme(legend=FALSE) %>% plotly::layout(showlegend=FALSE, shapes=shp, annotations=ann, bargap=0.25,
        xaxis=list(title="", dtick=year_dtick(nrow(my)), tickformat="d", tickangle=0, range=xr),
        yaxis=list(title=list(text="per 24 trap-hours", font=list(size=11)), rangemode="tozero"),
        margin=list(l=52, r=8, t=8 + 14 * n_rows, b=28))
  })
  output$sexPlot <- renderPlotly({
    sci <- rv$sp; req(sci); sx <- sex_split(rv$obs, sci); if (is.null(sx) || !sum(sx$count)) return(note_plot("No sex data"))
    sx$lab <- unname(sex_lab[sx$sex]); sx <- sx[sx$count > 0, ]
    sx$key <- sprintf("%s %s", sx$lab, share_lab(100 * sx$count / sum(sx$count)))
    plot_ly(sx, labels=~key, values=~count, type="pie", hole=0.55, sort=FALSE, direction="clockwise",
      domain=list(x=c(0, 0.42), y=c(0, 1)), marker=list(colors=sex_col(sx$sex)), textinfo="none", text=~lab,
      hovertemplate="%{text}<br>%{value:,.0f} caught<extra></extra>") %>%
      plotly_theme(legend=FALSE) %>% plotly::layout(showlegend=TRUE,
        legend=list(orientation="v", x=0.46, xanchor="left", y=0.5, yanchor="middle"), margin=list(l=10,r=10,t=10,b=10))
  })
  qc <- reactive({ req(rv$sp); mos_qc(rv$obs, rv$sp, rv$traps) })
  qc_icon <- function(level) switch(level, high = "exclamation-octagon-fill", warn = "exclamation-triangle-fill", info = "info-circle-fill", "check-circle-fill")

  output$speciesProfile <- renderUI({
    if (is.null(rv$sp)) return(div(class="qc-empty", div(class="qc-empty-icon","\U0001F99F"), h4("Pick a species to open its profile"),
      p("Use the Swarm Board (tap a dot, then “Open species profile”) or the species picker above the tabs.")))
    r <- rv$board[rv$board$scientificName == rv$sp,]; req(nrow(r)==1)
    tile <- function(v,l) div(class="qc-tile", div(class="qc-tile-v", v), div(class="qc-tile-l", l))
    qf <- qc()$flags
    my <- sp_years(); has_yrs <- !is.null(my) && nrow(my) && !isTRUE(my$raw[1])
    year_note <- if (has_yrs) effort_cap("Bars: field-season night catch per 24 trap-hours, comparable across years; diamonds: all intervals pooled; grey: a thin year.", rv$site %||% "")
    qc_block <- tagList(
      div(class="qc-section-h", bs_icon("clipboard-check"), " Data-quality review flags ",
        tags$span(class="qcf-sub","· verify, not errors")),
      if (length(qf)) tagList(
        div(class="qc-flags", lapply(qf, function(f) div(
          class = paste0("qc-flag qc-flag-", f$level, " qc-flag-click"), role = "button", tabindex = "0",
          onclick = sprintf("Shiny.setInputValue('mosQcInspect','%s',{priority:'event'})", f$key),
          bs_icon(qc_icon(f$level)),
          div(class="qcf-body",
            div(class="qcf-title", f$title, tags$span(class="qcf-n", f$n)),
            div(class="qcf-detail", f$detail)),
          tags$span(class="qcf-go", bs_icon("chevron-right"))))),
        div(class="qcf-hint", bs_icon("hand-index-thumb"), " tap a flag to list the exact records behind it"))
      else div(class="qc-flag qc-flag-ok", bs_icon("check-circle-fill"),
        div(class="qcf-body", div(class="qcf-title","No data-quality flags for this species"),
          div(class="qcf-detail","Trap effort, subsample weights, sex, and identification all look consistent, nothing to verify."))))
    body <- div(id="qcCardNode", class="qc-card", `data-short`=gsub("[^A-Za-z]","",substr(r$scientificName,1,20)),
      div(class="qc-head", span(class="qc-emoji","\U0001F9EC"),
        div(div(class="qc-id", em(r$scientificName)), div(class="qc-sci", sprintf("genus %s", r$genus))),
        div(class="qc-head-badges", glow_badge(local({ yrs <- suppressWarnings(range(as.integer(rv$obs$year), na.rm = TRUE))
          if (all(is.finite(yrs))) sprintf("%s caught, %d to %d", fmt_int(r$total), yrs[1], yrs[2]) else paste0(fmt_int(r$total), " caught") }), DDL$sky))),
      div(class="qc-tiles",
        tile(fmt_index(r$index), "per 24 trap-hours"), tile(sprintf("%.1f%%", r$ubiquity), "of night intervals"),
        tile(if (r$female + r$male > 0) share_lab(100 * r$female / (r$female + r$male)) else "n/a", "female"),
        tile(fmt_int(r$n_traps), "traps"), tile(fmt_int(r$detections), "records"), tile(r$genus, "genus")),
      div(class="qc-section-h", bs_icon("gender-female"), " Sex split (CO₂ traps select females)"),
      plotlyOutput("sexPlot", height="150px"),
      div(class="qc-section-h", bs_icon("calendar3"), " Catch per 24 trap-hours, by year"),
      plotlyOutput("yearPlot", height="210px"),
      year_note,
      qc_block,
      p(class="qc-cap-note", style="margin-top:8px", bs_icon("info-circle"),
        " Counts are an activity index (per 24 trap-hours), not a population, and eligible large catches are subsample-scaled estimates. CO₂ traps preferentially catch host-seeking females."))
    div(div(class="plot-profile-wrap", body), div(class="qc-toolbar",
      tags$button(class="smt-snap-btn", type="button", onclick="smtSaveQcCard()", bsicons::bs_icon("download"), " Save species card (PNG)"),
      downloadButton("spCsv", "Download records (CSV)", class="smt-clear-btn"),
      if (length(qf)) downloadButton("qcReportCsv", "Download QC report (CSV)", class="smt-clear-btn"),
      downloadButton("codebookCsv", "Download column codebook (CSV)", class="smt-clear-btn")),
      uiOutput("mosQcInspector"))
  })

  output$mosQcInspector <- renderUI({
    key <- input$mosQcInspect; q <- qc(); req(!is.null(key), key %in% names(q$sets))
    st <- q$sets[[key]]; req(!is.null(st), nrow(st))
    f <- Filter(function(x) x$key == key, q$flags)[[1]]
    show <- intersect(c("scientificName","sampleID","plotID","trapID","year","collectDate","sex","count","trapHours","targetTaxaPresent","sampleCondition","nightOrDay","expansionFactor","identificationQualifier"), names(st))
    head_n <- min(nrow(st), 200L); sv <- st[seq_len(head_n), show, drop=FALSE]
    div(class="qc-inspector",
      div(class="qci-head", bs_icon(qc_icon(f$level)), tags$b(sprintf(" %s · %d record%s", f$title, f$n, if (f$n==1) "" else "s")),
        downloadButton("qcSubsetCsv", "Download these", class="btn-outline-dark btn-sm qci-dl")),
      div(class="qc-cap-scroll", tags$table(class="inspect-tbl",
        tags$thead(tags$tr(lapply(show, tags$th))),
        tags$tbody(lapply(seq_len(nrow(sv)), function(i)
          tags$tr(lapply(show, function(cc) tags$td(format(sv[[cc]][i]))))) ))),
      if (nrow(st) > head_n) p(class="qc-cap-note", sprintf("Showing first %d of %d. Download for the full list.", head_n, nrow(st))))
  })
  output$qcSubsetCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_QC-%s_%s_%s_%s.csv", input$mosQcInspect %||% "flag",
      rv$site %||% "site", gsub("[^A-Za-z]","",substr(rv$sp %||% "species",1,20)), format(Sys.Date(),"%Y%m%d")),
    content = function(file){ q <- qc(); st <- q$sets[[input$mosQcInspect]]; req(!is.null(st))
      st <- cbind(site = rv$site %||% NA_character_, flag = input$mosQcInspect %||% NA_character_, st)
      utils::write.csv(st, file, row.names=FALSE, na="") }, contentType="text/csv")
  output$qcReportCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_QC-report_%s_%s_%s.csv", rv$site %||% "site", gsub("[^A-Za-z]","",substr(rv$sp %||% "species",1,20)), format(Sys.Date(),"%Y%m%d")),
    content = function(file){ rep <- mos_qc_report(rv$obs, rv$sp, rv$traps)
      if (is.null(rep)) rep <- data.frame(note="No data-quality flags for this species.")
      rep <- cbind(site = rv$site %||% NA_character_, rep)
      utils::write.csv(rep, file, row.names=FALSE, na="") }, contentType="text/csv")
  output$spCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_%s_%s_%s.csv", rv$site %||% "site", gsub("[^A-Za-z]","",substr(rv$sp %||% "species",1,24)), format(Sys.Date(),"%Y%m%d")),
    content = function(file){ sci <- rv$sp; req(sci); d <- species_detail(rv$obs, sci); req(!is.null(d))
      # include the provenance columns an analyst needs to RE-DERIVE count (the whole-
      # trap expansion) and replicate the QC filtering — the export must reproduce itself.
      if (!is.null(rv$effort) && all(c("effort_id", "season_phase") %in% names(rv$effort)) && "effort_id" %in% names(d))
        d$season_phase <- rv$effort$season_phase[match(d$effort_id, rv$effort$effort_id)]
      keep <- intersect(c("scientificName","genus","taxonRank","sampleID","plotID","trapID","year","collectDate","week","sex","count","is_target","nightOrDay","season_phase","trapHours","proportionIdentified","expansionFactor","targetTaxaPresent","sampleCondition","identificationQualifier","nativeStatusCode"), names(d))
      out <- cbind(site = rv$site %||% NA_character_, d[, keep, drop=FALSE])
      utils::write.csv(out, file, row.names=FALSE, na="") },
    contentType="text/csv")
  codebook_name <- function() sprintf("NEON-Mosquito_codebook_%s.csv", format(Sys.Date(),"%Y%m%d"))
  codebook_write <- function(file) utils::write.csv(mos_codebook(), file, row.names=FALSE, na="")
  output$codebookCsv <- downloadHandler(filename = codebook_name, content = codebook_write, contentType="text/csv")
  output$codebookCsvAbout <- downloadHandler(filename = codebook_name, content = codebook_write, contentType="text/csv")

  # ---- Map (trap grids) ----
  output$map <- leaflet::renderLeaflet({
    obs <- rv$obs; traps <- rv$traps; req(!is.null(obs), !is.null(traps))
    g <- point_summary(obs, traps); g <- g[is.finite(g$lat) & is.finite(g$lng), ]
    metric <- input$mapMetric %||% "richness"; val <- g[[metric]]; val[is.na(val)] <- 0
    dom <- if (diff(range(val,na.rm=TRUE))>0) range(val,na.rm=TRUE) else c(val[1]-1,val[1]+1)
    # visible violet ramp (never near-white) so low-metric markers still read on a light basemap
    pal <- leaflet::colorNumeric(c("#cdb6ff","#9d7bff","#7c52e0","#4226a0"), domain=dom)
    rr <- range(g$richness, na.rm=TRUE); g$radius <- if (diff(rr)>0) 9 + 13*(g$richness-rr[1])/diff(rr) else 12
    leaflet::leaflet(g) %>% add_suite_basemap(input$view %||% "Esri.WorldTopoMap") %>% leaflet_safe_remove() %>%
      leaflet::addCircleMarkers(lng=~lng, lat=~lat, radius=~radius, fillColor=pal(val), color="#2a2342", weight=1.5, fillOpacity=0.9,
        layerId=~plotID,
        label=~lapply(sprintf("<div style='font-family:system-ui,sans-serif'><b>%s</b> · %d species · %s / 24 trap-hours<br><span style='color:#7c52e0;font-weight:700'>\U0001F446 click for the species list</span></div>", short_point(plotID), richness, fmt_index(per_24h)), htmltools::HTML)) %>%
      leaflet::addLegend("bottomright", pal=pal, values=val, title=if (metric=="richness") "species" else "per 24 trap-hours", opacity=0.9)
  })
  observeEvent(input$map_marker_click, { id <- input$map_marker_click$id; if (!is.null(id)) rv$grid <- id })
  output$gridPanel <- renderUI({
    if (is.null(rv$obs)) return(NULL)
    if (is.null(rv$grid)) return(div(class="grid-empty", bs_icon("hand-index-thumb"),
      span(" Tap a grid marker above to list every mosquito species caught there, then download it.")))
    gs <- grid_species(rv$obs, rv$grid)
    if (is.null(gs) || !nrow(gs)) return(div(class="grid-empty", bs_icon("info-circle"), span(sprintf(" No mosquito records at grid %s.", short_point(rv$grid)))))
    rows <- lapply(seq_len(nrow(gs)), function(i) {
      lbl <- gs$vernacular[i]; if (is.na(lbl)) lbl <- gs$scientificName[i]
      tags$tr(
        tags$td(tags$b(lbl), tags$br(), tags$em(class="grid-sci", gs$scientificName[i])),
        tags$td(class="grid-num", gs$mosquitoes[i]), tags$td(class="grid-num", gs$detections[i]),
        tags$td(span(class="grid-method", style=sprintf("color:%s", genus_col(gs$genus[i])), gs$genus[i])))
    })
    div(class="grid-card",
      div(class="grid-head",
        div(tags$b(sprintf("Grid %s", short_point(rv$grid))), span(class="grid-sub", sprintf(" · %d species caught here", nrow(gs)))),
        downloadButton("gridSpeciesCsv", "Download species list (CSV)", class="smt-clear-btn")),
      div(class="grid-scroll", tags$table(class="inspect-tbl grid-tbl",
        tags$thead(tags$tr(tags$th("Species"), tags$th(class="grid-num","Caught"), tags$th(class="grid-num","Records"), tags$th("Genus"))),
        tags$tbody(rows))))
  })
  output$gridSpeciesCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_%s_grid-%s_%s.csv", rv$site %||% "site", gsub("[^A-Za-z0-9]","",short_point(rv$grid %||% "grid")), format(Sys.Date(),"%Y%m%d")),
    content = function(file){ req(rv$grid); gs <- grid_species(rv$obs, rv$grid, rv$traps); req(!is.null(gs))
      utils::write.csv(cbind(site = rv$site %||% NA_character_, plotID = rv$grid, gs), file, row.names=FALSE, na="") },
    contentType="text/csv")

  # ---- Splash: national site picker -----------------------------------------
  output$nationalPicker <- leaflet::renderLeaflet({
    d <- site_table
    if (is.null(d) || !nrow(d)) {
      # no bundles yet: show the network as muted dots (not a blank map) so it's
      # clear data hasn't been built; the no-data banner above explains how.
      nd <- neon_sites; nd$biome <- biome_of(nd$site); nd$bcol <- biome_col(nd$biome)
      return(leaflet::leaflet(nd) %>% add_suite_basemap("CartoDB.Positron") %>% leaflet::setView(-96, 41, 3) %>%
        leaflet::addCircleMarkers(lng = ~lng, lat = ~lat, radius = 6, fillColor = ~bcol, color = "#fff", weight = 1, fillOpacity = 0.35,
          label = ~lapply(sprintf("<b>%s</b> · %s<br><span style='color:#9a5f08'>data not built yet</span>", site, name), htmltools::HTML),
          popup = "<div style='font-family:system-ui,sans-serif'>No data is bundled yet.</div>"))
    }
    d$biome <- biome_of(d$site); d$bcol <- biome_col(d$biome); d$blab <- unname(BIOME_LAB[d$biome])
    d$taxa <- suppressWarnings(as.numeric(d$taxa)); d$taxa[is.na(d$taxa)] <- 0
    rr <- range(d$taxa, na.rm = TRUE); d$rad <- 9 + 10 * (d$taxa - rr[1]) / max(1, diff(rr))
    e <- function(x) htmltools::htmlEscape(x); ea <- function(x) htmltools::htmlEscape(x, attribute = TRUE)
    # Explore closes its popup first: an open popup stayed open behind the loaded
    # site and was still open when "change site" showed the picker again.
    js_load <- vapply(seq_len(nrow(d)), function(i) ea(sprintf(paste0(
      "try{var w=HTMLWidgets.find('#nationalPicker');if(w&&w.getMap)w.getMap().closePopup();}catch(e){};",
      "smtLoadStart(%s);Shiny.setInputValue('pickSite',%s,{priority:'event'});return false;"),
      js_str(paste0(d$name[i], " · loading…")), js_str(d$site[i]))), character(1))
    js_info <- vapply(d$site, function(x) ea(sprintf("Shiny.setInputValue('siteInfo',%s,{priority:'event'});return false;", js_str(x))), character(1))
    pop <- sprintf("<div style='font-family:system-ui,sans-serif;min-width:170px'><b>%s · %s</b><br><span style='color:#6f6790'>%s · %s</span><br><b>%s</b> species · <b>%s</b> / 24 trap-hours<br><a href='#' style='color:#7c52e0;font-weight:700' onclick=\"%s\">\U0001F99F Explore this site &rarr;</a><br><a href='#' style='color:#6f6790' onclick=\"%s\">About this site</a></div>",
                   e(d$site), e(d$name), e(d$blab), e(d$state), d$taxa, e(fmt_index(d$mos_per_24h %||% NA)), js_load, js_info)
    leaflet::leaflet(d) %>% add_suite_basemap("CartoDB.Positron") %>% leaflet::setView(-96, 41, 3) %>% leaflet_safe_remove() %>%
      leaflet::addCircleMarkers(lng = ~lng, lat = ~lat, radius = ~rad, fillColor = ~bcol, color = "#fff", weight = 1, fillOpacity = 0.85,
        label = ~lapply(sprintf("<b>%s</b> · %s<br>%s · %s species", htmltools::htmlEscape(site), htmltools::htmlEscape(name), blab, taxa), htmltools::HTML),
        popup = pop, popupOptions = leaflet::popupOptions(maxWidth = 300, minWidth = 230, autoPan = TRUE, keepInView = FALSE, closeOnClick = FALSE)) %>%
      leaflet::addLegend("bottomright", colors = unname(BIOME_COL), labels = unname(BIOME_LAB), title = "Biome", opacity = 0.9)
  })

  # ---- Across the continent: cross-site climate gradient (flagship) ---------
  output$climateGradient <- renderPlotly({
    g <- GRADIENT; if (is.null(g) || !nrow(g)) return(note_plot("Climate gradient unavailable. Run scripts/build_cross_site.R", "\U0001F30D"))
    n_supported <- nrow(g)
    unit <- input$tempUnit %||% "F"; xvar <- input$gradX %||% "temp"
    if (identical(xvar, "precip")) {
      g <- g[!is.na(g$monsoon_precip_mm) & (g$has_gauge %in% TRUE | is.na(g$has_gauge)), ]
      xcol <- "monsoon_precip_mm"; xlab <- "Warm-season precipitation (mm · NEON gauge)"; xsuf <- " mm"
    } else { xcol <- "warm_temp_c"; xlab <- sprintf("Warm-season air temperature (%s · NEON record)", temp_unit_lab(unit)); xsuf <- temp_unit_lab(unit) }
    tcom <- if ("t_used" %in% names(g)) g$t_used[1] else NA
    metric <- input$gradMetric %||% "rarefied"
    is_log <- identical(metric, "index")   # the activity index spans ~3,000x across sites — log it so the median band stays legible
    yc <- switch(metric,
      index    = list(col = "mos_per_24h", lab = "Activity index (mosquitoes / 24 trap-hours)"),
      rarefied = list(col = "S_rare",     lab = sprintf("Species richness (rarefied to %s sampled intervals)", ifelse(is.na(tcom), "equal", tcom))),
      observed = list(col = "taxa",       lab = "Species richness (observed, effort differs)"),
      culex    = list(col = "pct_culex",  lab = "Culex share (% of catch; descriptive only)"),
      hill1    = list(col = "hill_q1",    lab = "Common-species diversity (Hill q1)"),
      list(col = "mos_per_24h", lab = "Activity index (mosquitoes / 24 trap-hours)"))
    if (!yc$col %in% names(g)) yc <- list(col = "taxa", lab = "Species richness (observed)")
    if (is_log) yc$lab <- paste0(yc$lab, " · log scale")
    g$xx <- suppressWarnings(as.numeric(g[[xcol]])); g$yy <- suppressWarnings(as.numeric(g[[yc$col]]))
    if (identical(xvar, "temp")) g$xx <- temp_val(g$xx, unit)
    g$eff <- suppressWarnings(as.numeric(g$effort_days %||% g$collections)); g$eff[is.na(g$eff)] <- 1
    g <- g[is.finite(g$xx) & is.finite(g$yy) & (!is_log | g$yy > 0), ]; if (!nrow(g)) return(note_plot("No sites with this combination", "\U0001F30D"))
    g$tip <- paste0("<span class='smt-pin-emoji'>\U0001F99F</span> <b>", g$site, " · ", g$name, "</b><br/>",
      "<em>", g$biome_lab, " · ", g$state, "</em><br/>",
      "<span class='smt-pin-stats'>", temp_disp(g$warm_temp_c, unit), " warm-season · ",
      ifelse(is.na(g$monsoon_precip_mm), "no precip gauge", paste0(g$monsoon_precip_mm, " mm monsoon")), "<br/>",
      g$taxa, " species · ", fmt_index(g$mos_per_24h), " / 24 trap-hours<br/>",
      "top: <em>", g$top_taxon, "</em></span>",
      "<br/><span class='smt-open' role='button' tabindex='0' data-action='site' data-tag='", g$site, "'>\U0001F99F Open this site &rarr;</span>",
      "<br/><em class='smt-pin-hint'>Tap the dot to pin this card</em>")
    sref <- 2 * max(g$eff, na.rm = TRUE) / (26^2); muted <- if (is_dark()) "#9b91c0" else "#6f6790"
    p <- plot_ly()
    for (bm in unique(g$biome)) { sub <- g[g$biome == bm, ]
      p <- p %>% add_trace(data = sub, x = ~xx, y = ~yy, type = "scatter", mode = "markers", name = unname(BIOME_LAB[bm]),
        customdata = ~tip, text = ~paste0(site, " · ", name),
        marker = list(color = sub$biome_col[1], size = sub$eff, sizemode = "area", sizeref = sref, sizemin = 5,
                      opacity = 0.82, line = list(color = "#fff", width = 0.6)),
        hovertemplate = paste0("%{text}<br>%{x:.1f}", xsuf, " · %{y:.1f}<extra></extra>")) }
    if (!is.null(rv$site)) { ir <- g[g$site == rv$site, ]
      if (nrow(ir) == 1) p <- p %>% add_trace(x = ir$xx, y = ir$yy, type = "scatter", mode = "markers", name = "★ viewing", customdata = ir$tip,
        marker = list(symbol = "diamond", size = 18, color = "#e8920f", line = list(color = "#fff", width = 1.6)),
        hovertemplate = paste0("viewing ", ir$site, "<extra></extra>")) }
    rho <- suppressWarnings(stats::cor(g$xx, g$yy, method = "spearman")); n_sites <- nrow(g)
    ci_str <- ""
    if (is.finite(rho) && n_sites > 4 && abs(rho) < 1) {
      z <- atanh(rho); se <- 1.03 / sqrt(n_sites - 3); lo <- tanh(z - 1.96 * se); hi <- tanh(z + 1.96 * se)
      ci_str <- sprintf(", 95%% CI [%.2f, %.2f], n = %d", lo, hi, n_sites)
    } else if (is.finite(rho)) ci_str <- sprintf(", n = %d", n_sites)
    nshown <- if (nrow(g) < n_supported) sprintf("<b>%d of %d climate-supported sites</b>", nrow(g), n_supported) else sprintf("<b>each of %d climate-supported sites</b>", n_supported)
    ann <- list(
      list(text = sprintf("Every dot is %s · %s × %s · dot size = 24-hour effort", nshown, if (xvar == "precip") "warm-season precipitation" else "warm-season temperature", tolower(yc$lab)),
           x = 0, y = 1.15, xref = "paper", yref = "paper", showarrow = FALSE, xanchor = "left", font = list(color = muted, size = 11)),
      list(text = sprintf("Spearman ρ = %.2f%s · space-for-time (different places, not one site warming), correlational, confounded by biome &amp; latitude", ifelse(is.na(rho), 0, rho), ci_str),
           x = 0, y = 1.075, xref = "paper", yref = "paper", showarrow = FALSE, xanchor = "left", font = list(color = muted, size = 10.5)))
    p %>% plotly_theme() %>% plotly::layout(xaxis = list(title = list(text = xlab, standoff = 10)),
      yaxis = list(title = yc$lab, type = if (is_log) "log" else "linear", rangemode = if (is_log) "normal" else "tozero"),
      annotations = ann, hovermode = "closest", margin = list(l = 60, r = 30, t = 96, b = 52))
  })

  # cross-site table download — the most analysis-ready frame (one tidy row per
  # site: climate + effort + the documented derived community metrics).
  output$crossSiteCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_cross-site_%s.csv", format(Sys.Date(), "%Y%m%d")),
    content = function(file) {
      g <- GRADIENT
      if (is.null(g) || !nrow(g)) { utils::write.csv(data.frame(note = "Cross-site table unavailable; run scripts/build_cross_site.R."), file, row.names = FALSE); return() }
      keep <- intersect(c("site","name","state","biome_lab","warm_temp_c","mat_c","monsoon_precip_mm","precip_annual_mm","has_gauge",
                          "effort_days","collections","taxa","mos_per_24h","S_obs","S_rare","t_used","coverage","hill_q1","hill_q2","mean_ubiquity","pct_culex","top_taxon","top_genus"), names(g))
      out <- g[, keep, drop = FALSE]
      if (isTRUE(ANY_SYNTHETIC)) out$DATA_NOTE <- "SYNTHETIC PLACEHOLDER: not measurements"
      utils::write.csv(out, file, row.names = FALSE, na = "") },
    contentType = "text/csv")

  # ---- Site report (hero "report (PDF)" and "summary (CSV)") ----------------
  # The PDF is a one-page base-graphics report (R/mos_report_pdf.R); the CSV is a
  # tidy one-row-per-metric summary of the same headline numbers the hero band,
  # the insights and the Chao2 banner are built from.
  output$reportPdf <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_site-report_%s_%s.pdf", rv$site %||% "site", format(Sys.Date(), "%Y%m%d")),
    content = function(file) {
      req(!is.null(rv$obs))
      sv <- site_vectors(rv$obs, rv$nocc, rv$tn, rv$effw, if (!is.null(rv$traps)) nrow(rv$traps) else NA)
      pk <- pulse_peak(pulse_phenology(rv$obs, rv$effw), rv$obs)
      note <- if (is.finite(sv$top_share %||% NA) && sv$top_share >= 25) top_record_note(sv) else NULL
      build_mos_report_pdf(file, rv$label %||% rv$site, sv, rv$board, pk, rv$meta %||% list(),
                           coarse_share = sv$coarse_share, top_note = note,
                           notes = sampling_notes_for(rv$site %||% "", rv$meta$years))
    },
    contentType = "application/pdf")
  output$reportCsv <- downloadHandler(
    filename = function() sprintf("NEON-Mosquito_site-report_%s_%s.csv", rv$site %||% "site", format(Sys.Date(), "%Y%m%d")),
    content = function(file) {
      if (is.null(rv$obs)) { utils::write.csv(data.frame(note = "No site loaded."), file, row.names = FALSE); return() }
      sv <- site_vectors(rv$obs, rv$nocc, rv$tn, rv$effw, if (!is.null(rv$traps)) nrow(rv$traps) else NA)
      ch <- chao2_collections(rv$obs, rv$nocc)
      gs <- genus_share(rv$obs)
      yrs <- suppressWarnings(range(rv$obs$year, na.rm = TRUE))
      yr_lab <- if (all(is.finite(yrs))) { if (yrs[1] == yrs[2]) as.character(yrs[1]) else sprintf("%d to %d", yrs[1], yrs[2]) } else NA_character_
      pkk <- pulse_peak(pulse_phenology(rv$obs, rv$effw), rv$obs)
      mt <- rv$meta %||% list()
      m <- function(metric, value, note = "") data.frame(metric = metric, value = as.character(value), note = note, stringsAsFactors = FALSE)
      rows <- list(
        m("site", rv$site %||% NA, "NEON site code"),
        m("site_label", rv$label %||% NA, ""),
        m("years_sampled", yr_lab, ""),
        m("species_caught", if (!is.null(sv)) sv$n_taxa else NA, "distinct species in CO2-trap catch"),
        m("activity_index_per_24_trap_hours", if (!is.null(sv)) sv$index else NA, "within-site activity index, not a population"),
        m("pct_female", if (!is.null(sv)) sv$pct_female else NA, "share of sexed catch that was female (CO2 traps select females)"),
        m("culex_share_pct", if (!is.null(sv)) sv$culex_share else NA, "Culex share of catch, activity only, not infection or risk"),
        m("coarse_id_share_pct", if (!is.null(sv) && is.finite(sv$coarse_share)) round(100 * sv$coarse_share) else NA, "share of catch identified only to genus or family"),
        m("top_collection_share_pct", if (!is.null(sv)) sv$top_share else NA, "share of catch from the single largest collection record"),
        m("effort_days", if (!is.null(sv)) sv$effort_days else NA, "resolved effort (trapHours / 24) over intervals with a known catch; the index denominator"),
        m("sampled_effort_days", mt$valid_effort_days %||% NA, "all sampled effort, including intervals whose catch is pending or unknown"),
        m("collections", if (!is.null(sv)) sv$n_collections else NA, "sampled day/night intervals with a known catch"),
        m("intervals_catch_unknown", mt$n_unavailable_outcome %||% NA, "sampled intervals whose catch is pending, held or unknown; left out of rates"),
        m("most_active_species", if (!is.null(sv)) sv$top else NA, ""),
        m("peak_activity_week", pkk$week, "week of the year (Sunday start, R %U) of peak median activity, among weeks trapped in at least half as many years as the best-covered week (3 or more where possible)"),
        m("peak_activity_week_n_years", pkk$n_years, sprintf("years the peak week was trapped, of %s years with trapping at the site", pkk$years_total %||% NA)),
        m("release", mt$release %||% MOS_RELEASE$release, paste0("NEON ", MOS_RELEASE$product, ", doi:", MOS_RELEASE$doi, ", CC BY 4.0")),
        m("data_through", mt$data_through %||% NA, "last sampled collection date in the bundle"),
        m("top_genus", if (!is.null(gs) && nrow(gs)) sprintf("%s (%.0f%%)", gs$genus[1], gs$share[1]) else NA, ""),
        if (!is.null(ch)) m("chao2_estimated_richness", round(ch$chao2), sprintf("incidence-based minimum estimate (S_obs=%d)", ch$S_obs)) else NULL)
      sn <- sampling_notes_for(rv$site %||% "", rv$meta$years)
      notes <- lapply(seq_len(nrow(sn)), function(i) m("sampling_note", sn$label[i],
        sprintf("%s (%s). %s Source: %s, %s", sn$kind[i], note_when(sn$start[i], sn$end[i], sn$kind[i]), sn$text[i], sn$source_label[i], sn$source_url[i])))
      out <- do.call(rbind, c(Filter(Negate(is.null), rows), notes))
      if (isTRUE(ANY_SYNTHETIC)) out <- rbind(out, m("DATA_NOTE", "SYNTHETIC PLACEHOLDER", "preview build, not measurements"))
      utils::write.csv(out, file, row.names = FALSE, na = "") },
    contentType = "text/csv")

  # ---- About + help ---------------------------------------------------------
  output$aboutPanel <- renderUI({
    n_clim <- if (is.null(GRADIENT)) 0L else nrow(GRADIENT)
    no_clim <- if (is.null(GRADIENT)) character(0) else setdiff(site_table$site, GRADIENT$site)
    div(class="about-wrap",
      div(class="about-card", h4("\U0001F99F What this is"),
        p("An (unofficial) explorer for NEON's ", tags$b("Mosquitoes sampled from CO2 traps"), " (", tags$code("DP1.10043.001"), "). A CO₂ trap releases carbon dioxide, the gas animals breathe out, and host-seeking female mosquitoes fly toward it. NEON sorts, weighs, and identifies the catch.")),
      div(class="about-card", h4(bs_icon("activity"), " Activity index, not population"),
        p("A CO₂ trap measures host-seeking ", tags$b("activity"), ", not a headcount. Eligible subsampled catches are scaled by ", tags$b("1 / proportionIdentified"), " and divided by sampled effort in ", tags$b("24-hour units"), ". Intervals whose catch is still pending or unknown are left out of that effort rather than counted as zero, and invalid proportions are held. The result is a ", tags$b("within-site index"), ", never a population."),
        p("From 2018 each trapping bout has one night instead of two, so daytime rose from about 23% to 34% of trap-hours, and daytime traps catch about a quarter as many mosquitoes per hour. The yearly chart's bars therefore use field-season night intervals only, and ubiquity is the share of night intervals; the headline index pools every interval. The chart also marks the 2015 suspension, the 2020 to 2021 COVID-19 cuts and the switch to CO₂ canisters (2024; PUUM July 2022). ",
          tags$b("How this site was sampled"), ", under each chart, lists a site's effort by year and its dated notes."),
        p("Almost every mosquito in the catch is ", tags$b("female"), ", because host-seeking females respond to the CO₂ plume. Read the sex split as a method signature: a near-all-female catch is expected for this trap design.")),
      div(class="about-card", h4(bs_icon("calculator"), " How many species?"),
        p(tags$b("Chao2"), " (incidence-based) estimates how many species use the site beyond those caught. The sampling unit is a ", tags$b("collection occasion"), " (one sampled interval), so revisits aren't double-counted. CO₂ traps miss day-active and rare mosquitoes.")),
      div(class="about-card", h4(bs_icon("globe-americas"), " Across the continent"),
        p(sprintf("NEON's %s roster contains ", MOS_RELEASE$release), tags$b(sprintf("%d terrestrial sites", nrow(site_table))), ". The ", tags$b("Across the continent"), " tab places the sites with bundled climate data by warm-season conditions against their mosquito communities.",
          if (length(no_clim)) sprintf(" %s %s left off that chart because %s climate data %s not bundled yet; every other view includes %s.",
            paste(no_clim, collapse = ", "), if (length(no_clim) == 1) "is" else "are", if (length(no_clim) == 1) "its" else "their",
            "are", if (length(no_clim) == 1) "it" else "them")),
        p("Richness is ", tags$b("rarefied to a common number of sampled intervals"), " (Colwell et al. 2012). It is a ", tags$b("space-for-time"), sprintf(" comparison, %d places at once, not one place warming, so it is correlational, confounded by biome and latitude. Activity is a within-site index, so sites are compared by direction, never by who has the higher raw catch.", n_clim))),
      div(class="about-card", h4(bs_icon("shield-exclamation"), " The vector angle"),
        p("Some ", tags$b("Culex"), " species are important West Nile virus vectors, but this explorer uses the mosquito catch product only. It does ", tags$b("not"), " test for a virus or estimate transmission, exposure, or health risk.")),
      div(class="about-card", h4(bs_icon("award"), " Data attribution & license"),
        p(class="caveat",
          "Built with data from the National Ecological Observatory Network (NEON), a U.S. National Science Foundation program operated by Battelle. NEON data are provided under a Creative Commons Attribution 4.0 International (CC BY 4.0) license (",
          tags$a(href="https://creativecommons.org/licenses/by/4.0/", target="_blank", "creativecommons.org/licenses/by/4.0"),
          "). This app aggregates and derives summary metrics from the raw NEON data products; the underlying measurements are unaltered. It is an independent, unofficial tool and is not endorsed by NEON, Battelle, or the NSF.")),
      div(class="about-card", h4(bs_icon("book"), " Column codebook"),
        p("Every column in the CSV downloads, with units and how it was computed."),
        downloadButton("codebookCsvAbout", tagList(bs_icon("book"), " Column codebook (CSV)"), class = "smt-clear-btn")),
      div(class="about-card", h4(bs_icon("diagram-3"), " The NEON explorer suite"),
        p(sprintf("%s apps on NEON data, one per product, plus the ", number_word(sum(SUITE_APPS$key != "atlas"))), tags$a(href = ATLAS_COVER_URL, "NEON Cross-Product Response Atlas"), " that lines them up."),
        tags$ul(class = "suite-list", lapply(seq_len(nrow(SUITE_APPS)), function(i) {
          a <- SUITE_APPS[i, ]
          tags$li(if (a$key == "mosquito") tags$b(a$name, " (this app)") else tags$a(href = a$app_url, a$name),
            tags$span(class = "suite-dpid", sprintf(" · %s · ", a$dpid)), tags$a(href = a$cover_url, "cover"))
        }))),
      div(class="about-card", h4(bs_icon("envelope"), " Desert Data Labs"),
        p(bs_icon("envelope"), " ", tags$a(href="mailto:desertdatalabs@gmail.com","desertdatalabs@gmail.com"), " · ",
          tags$a(href="https://data.neonscience.org/data-products/DP1.10043.001", target="_blank", "NEON data product"))))
  })
  observeEvent(input$help, showModal(modalDialog(easyClose=TRUE, title=tagList(bs_icon("question-circle"), " How it works"),
    tags$ul(
      tags$li(HTML("Pick a <b>site</b>: tap a dot on the map, or pick one by name in the panel below the map.")),
      tags$li(HTML("<b>The Pulse</b> · the seasonal activity curve, with the summer-rain window where NEON has a rain gauge, plus a Chao2 estimate of how many species use the site.")),
      tags$li(HTML("<b>Swarm Board</b> · every species by ubiquity × activity; <b>tap one</b> to pin its card, then “Open species profile”.")),
      tags$li(HTML("<b>Species profile</b> · the sex split, yearly catch, data-quality flags, and downloads.")),
      tags$li(HTML("Counts are an <b>activity index</b> (per 24 trap-hours), not a population, and the catch is mostly host-seeking females."))),
    footer=modalButton("Got it"))))
}
