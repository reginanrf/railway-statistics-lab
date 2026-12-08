# Beranda: dataset, cakupan pilihan, ringkasan penumpang, dan navigasi analisis.

# Pintasan fitur saat belum ada dataset
pintasan_beranda <- list(
  list(
    id = "sc_data",
    t = "Data",
    d = "Unggah CSV/Excel, validasi, tinjauan, dan filter dataset.",
    ic = "Data",
    g = c("#F28A2E", "#F2A93B")
  ),
  list(
    id = "sc_desc",
    t = "Statistik Deskriptif",
    d = "Mean, median, modus, varians, kuartil, persentil, dan histogram.",
    ic = "Stat",
    g = c("#3B7BFF", "#5B4BE8")
  ),
  list(
    id = "sc_dist",
    t = "Distribusi",
    d = "Menurut jam, jenis hari, dan tabulasi silang.",
    ic = "Dist",
    g = c("#8A3FD8", "#D9468A")
  ),
  list(
    id = "sc_cmp",
    t = "Perbandingan",
    d = "Hari kerja vs akhir pekan dan perbandingan antarperiode.",
    ic = "Cmp",
    g = c("#17A86B", "#3B9BE8")
  ),
  list(
    id = "sc_tentang",
    t = "Tentang",
    d = "Metode, rumus, batasan, dan sumber data.",
    ic = "Tentang",
    g = c("#6A6B8A", "#8A3FD8")
  )
)

kartu_indikator_beranda <- function(label, nilai, keterangan, simbol) {
  jalur <- switch(
    simbol,
    penumpang = "M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2 M21 21v-2a4 4 0 0 0-3-3.87 M12 7a3 3 0 1 1-6 0 3 3 0 0 1 6 0 M16 4.13a3 3 0 0 1 0 5.74",
    rata_rata = "M4 19h16 M7 15v-3 M12 15V7 M17 15v-5",
    kalender = "M5 5h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7a2 2 0 0 1 2-2 M7 3v4 M17 3v4 M3 10h18 M8 15l2 2 5-5",
    pengamatan = "M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2 M3 9h18 M3 14h18 M9 9v11"
  )
  div(
    class = "card home-kpi-card",
    div(
      class = "home-kpi-heading",
      span(class = "home-kpi-label", label),
      span(class = "home-kpi-icon",
           tags$svg(viewBox = "0 0 24 24", fill = "none", stroke = "currentColor",
                    `stroke-width` = 1.7, `stroke-linecap` = "round", `stroke-linejoin` = "round",
                    `aria-hidden` = "true", focusable = "false", tags$path(d = jalur)))
    ),
    tags$b(class = "home-kpi-value", nilai),
    span(class = "home-kpi-note", keterangan)
  )
}

kartu_sorotan_beranda <- function(label, kelompok, rata_rata) {
  div(class = "home-highlight",
      div(class = "home-highlight-copy",
          h4(label),
          strong(paste(kelompok, collapse = ", "))),
      div(class = "home-highlight-metric",
          tags$b(fmt_id(rata_rata)),
          span("penumpang per pengamatan")))
}

mod_beranda_ui <- function(id) {
  ns <- NS(id)
  page_body(
    div(class = "rsl-home",
        uiOutput(ns("dataset")),
        conditionalPanel("output.ada_dataset", ns = ns,
          conditionalPanel("output.ada_hasil", ns = ns, uiOutput(ns("indikator"))),
          tags$details(class = "home-filter-details",
              tags$summary(class = "home-filter-summary",
                           span(class = "home-scope mu", role = "status", textOutput(ns("cakupan"), inline = TRUE)),
                           span(class = "home-filter-toggle",
                                span(class = "home-filter-expand", "Ubah filter"),
                                span(class = "home-filter-collapse", "Tutup filter"))),
              div(class = "card home-filter-card", uiOutput(ns("filter")))),
          uiOutput(ns("kosong")),
          conditionalPanel("output.ada_hasil", ns = ns,
            div(class = "g home-trend-calendar",
              div(class = "card home-trend",
                div(class = "home-section-head",
                    div(h3("Tren penumpang"), p(class = "mu", "Volume penumpang menurut periode.")),
                    div(class = "home-trend-options",
                        selectInput(ns("interval"), "Interval", c("Harian" = "day", "Mingguan" = "week", "Bulanan" = "month"),
                                    selectize = FALSE),
                        selectInput(ns("metrik"), "Ukuran", c("Total penumpang" = "total", "Rata-rata per pengamatan" = "rata_rata"),
                                    selectize = FALSE))),
                plotly::plotlyOutput(ns("tren"), height = "330px"),
                p(class = "mu home-caption", "Klik titik untuk melihat tanggal atau periode terkait di kalender. Celah menandakan tidak ada pengamatan.")),
              div(class = "card home-calendar",
                  h3("Kalender volume harian"),
                  selectInput(ns("bulan_kalender"), "Bulan", choices = character(0), selectize = FALSE),
                  div(class = "home-calendar-detail", role = "status", uiOutput(ns("kalender_detail"))),
                  uiOutput(ns("kalender")),
                  div(class = "home-calendar-key mu",
                      span(class = "home-calendar-day is-missing", `aria-hidden` = "true"), span("Tanpa data"),
                      span(class = "home-calendar-day level-0", `aria-hidden` = "true"), span("0"),
                      span(class = "home-calendar-day level-1", `aria-hidden` = "true"),
                      span(class = "home-calendar-day level-4", `aria-hidden` = "true"), span("Volume rendah–tinggi")),
                  p(class = "mu home-caption", "Warna dibandingkan dalam bulan terpilih."))),
            div(class = "g home-two",
                div(class = "card", h3("Pola menurut jam"),
                    plotly::plotlyOutput(ns("g_jam"), height = "255px")),
                div(class = "card", h3("Pola menurut jenis hari"),
                    plotly::plotlyOutput(ns("g_jenis"), height = "255px"))),
            div(class = "g home-two",
                div(class = "card", h3("Ringkasan stasiun"), uiOutput(ns("stasiun_ringkas"))),
                div(class = "card home-highlight-card", h3("Sorotan"),
                    p(class = "mu home-highlight-intro", "Rata-rata tertinggi pada cakupan data yang dipilih."),
                    uiOutput(ns("sorotan")),
                    actionButton(ns("ke_distribusi"), "Buka analisis distribusi", class = "btn btn-sm home-action home-highlight-link")))),
          uiOutput(ns("kualitas")))),
    top = TRUE
  )
}

mod_beranda_server <- function(id, state, ke_halaman) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    impor <- eventReactive(state$dimuat, state$data, ignoreNULL = FALSE)
    observeEvent(input$ke_data, ke_halaman("data"))
    observeEvent(input$ke_analisis, ke_halaman("analisis"))
    observeEvent(input$ke_distribusi, ke_halaman("analisis", "dist"))
    observeEvent(input$ke_kualitas, ke_halaman("data"))

    # Navigasi kartu pintasan saat belum ada dataset
    observeEvent(input$sc_data, ke_halaman("data"))
    observeEvent(input$sc_desc, ke_halaman("analisis", "desc"))
    observeEvent(input$sc_dist, ke_halaman("analisis", "dist"))
    observeEvent(input$sc_cmp, ke_halaman("analisis", "cmp"))
    observeEvent(input$sc_tentang, ke_halaman("tentang"))

    observeEvent(input$contoh, {
      muat_berkas_bawaan(state, "data/contoh_simulasi.csv")
    })
    periode <- reactive({
      req(state$data)
      p <- input$periode
      if (length(p) != 2 || anyNA(p)) range(state$data$tanggal) else p
    })
    daftar_stasiun <- reactive({
      d <- req(impor())
      sort(unique(d$stasiun[nzchar(d$stasiun)]))
    })
    stasiun <- reactive({
      pilihan <- atau(input$stasiun, "")
      if (pilihan %in% daftar_stasiun()) pilihan else ""
    })
    data_f <- reactive({
      req(state$data)
      filter_beranda(state$data, periode(), stasiun())
    })
    per_jam <- reactive(agregasi(data_f(), "jam", "mean"))
    per_jenis <- reactive(agregasi(data_f(), "jenis_hari", "mean"))

    interval_tren <- reactive(input$interval %||% "day")
    cakupan_fokus <- reactive(list(state$dimuat, periode(), stasiun()))
    fokus <- reactiveVal(NULL)
    fokus_aktif <- reactive({
      pilih <- fokus()
      if (is.null(pilih) || !identical(pilih$cakupan, cakupan_fokus())) return(NULL)
      if (pilih$dari_tren && pilih$satuan != interval_tren()) return(NULL)
      pilih
    })

    observeEvent(input$kalender_tanggal, {
      tanggal <- as.Date(input$kalender_tanggal, format = "%Y-%m-%d")
      req(any(hari_kalender()$periode == tanggal & hari_kalender()$dalam_cakupan &
                !is.na(hari_kalender()$total), na.rm = TRUE))
      fokus(list(awal = tanggal, akhir = tanggal, tanggal = tanggal, dari_tren = FALSE,
                  satuan = "day", cakupan = cakupan_fokus()))
    })

    observeEvent(input$titik_tren, {
      titik <- strsplit(input$titik_tren, "|", fixed = TRUE)[[1]]
      satuan <- interval_tren()
      req(length(titik) == 2L, identical(titik[2], satuan))
      mulai <- as.Date(titik[1], format = "%Y-%m-%d")
      req(!is.na(mulai))
      akhir <- seq(mulai, by = satuan, length.out = 2)[2] - 1
      awal <- max(mulai, periode()[1])
      akhir <- min(akhir, periode()[2])
      tanggal <- data_f()$tanggal
      tanggal <- tanggal[tanggal >= awal & tanggal <= akhir]
      req(length(tanggal) > 0)
      fokus(list(awal = awal, akhir = akhir, tanggal = min(tanggal), dari_tren = TRUE,
                  satuan = satuan, cakupan = cakupan_fokus()))
      updateSelectInput(session, "bulan_kalender", selected = format(min(tanggal), "%Y-%m-01"))
    })

    bulan_kalender <- reactive({
      batas <- lubridate::floor_date(periode(), "month")
      seq(batas[1], batas[2], by = "month")
    })
    bulan_aktif <- reactive({
      pilihan <- input$bulan_kalender
      daftar <- bulan_kalender()
      if (length(pilihan) && pilihan %in% as.character(daftar)) as.Date(pilihan) else tail(daftar, 1)
    })
    pilihan_bulan_terpasang <- reactiveVal(character(0))
    observeEvent(bulan_kalender(), {
      bulan <- bulan_kalender()
      pilihan <- as.character(bulan)
      if (identical(pilihan, pilihan_bulan_terpasang())) return()
      pilihan_bulan_terpasang(pilihan)
      updateSelectInput(session, "bulan_kalender",
                        choices = stats::setNames(pilihan, format(bulan, "%m/%Y")),
                        selected = as.character(bulan_aktif()))
    })
    hari_kalender <- reactive({
      bulan <- bulan_aktif()
      akhir <- seq(bulan, by = "month", length.out = 2)[2] - 1
      d <- data_f()
      d <- d[d$tanggal >= bulan & d$tanggal <= akhir, , drop = FALSE]
      kalender_beranda(d, bulan, periode())
    })

    output$kalender <- renderUI({
      harian <- hari_kalender()
      pilih <- fokus_aktif()
      nama_hari <- c("Sen", "Sel", "Rab", "Kam", "Jum", "Sab", "Min")
      jarak <- as.integer(format(harian$periode[1], "%u")) - 1L
      sel <- lapply(seq_len(nrow(harian)), function(i) {
        tanggal <- harian$periode[i]
        angka <- format(tanggal, "%d")
        if (!harian$dalam_cakupan[i]) {
          return(span(class = "home-calendar-day is-outside", `aria-hidden` = "true", angka))
        }
        if (is.na(harian$total[i])) {
          label <- paste(format(tanggal, "%d/%m/%Y"), "· Tanpa data")
          return(span(class = "home-calendar-day is-missing", title = label, `aria-label` = label, angka))
        }
        label <- paste(format(tanggal, "%d/%m/%Y"), "·", fmt_id(harian$total[i]), "penumpang")
        terpilih <- !is.null(pilih) && tanggal >= pilih$awal && tanggal <= pilih$akhir
        tags$button(type = "button", class = paste("home-calendar-day", paste0("level-", harian$tingkat[i])),
                    title = label, `aria-label` = label, `aria-pressed` = if (terpilih) "true" else "false",
                    onclick = sprintf("Shiny.setInputValue('%s', '%s', {priority:'event'})",
                                      ns("kalender_tanggal"), format(tanggal, "%Y-%m-%d")), angka)
      })
      div(class = "home-calendar-grid",
          lapply(nama_hari, function(h) span(class = "home-calendar-weekday", h)),
          rep(list(span(`aria-hidden` = "true")), jarak), sel)
    })

    output$kalender_detail <- renderUI({
      pilih <- fokus_aktif()
      if (is.null(pilih)) {
        pesan <- if (all(is.na(hari_kalender()$total))) "Tidak ada pengamatan pada bulan ini." else
          "Pilih tanggal di kalender atau klik titik pada grafik."
        return(p(class = "mu home-calendar-hint", pesan))
      }
      d <- data_f()
      d <- d[d$tanggal >= pilih$awal & d$tanggal <= pilih$akhir, , drop = FALSE]
      judul <- switch(pilih$satuan, day = "Tanggal terpilih", week = "Minggu terpilih", month = "Bulan terpilih")
      periode_detail <- format(pilih$awal, "%d/%m/%Y")
      if (pilih$akhir != pilih$awal) periode_detail <- paste(periode_detail, "–", format(pilih$akhir, "%d/%m/%Y"))
      div(class = "home-calendar-selection",
          span(class = "mu", judul), strong(periode_detail),
          tags$dl(class = "home-calendar-values",
                  div(tags$dt("Penumpang"), tags$dd(fmt_id(sum(d$jumlah_penumpang)))),
                  div(tags$dt("Pengamatan"), tags$dd(fmt_id(nrow(d), 0)))))
    })

    output$ada_dataset <- reactive(!is.null(impor()))
    output$ada_hasil <- reactive(!is.null(state$data) && nrow(data_f()) > 0)
    outputOptions(output, "ada_dataset", suspendWhenHidden = FALSE)
    outputOptions(output, "ada_hasil", suspendWhenHidden = FALSE)


    output$dataset <- renderUI({
      d <- impor()

      # ==========================================================
      # KONDISI 1: BELUM ADA DATASET
      # Tampilan perkenalan dari branch main
      # ==========================================================
      if (is.null(d)) {

        hero <- div(
          class = "hero",
          h2("Railway Statistics Lab"),
          p(
            "Aplikasi analisis statistik deskriptif pola jumlah penumpang kereta api berdasarkan jam keberangkatan dan jenis hari."
          ),
          actionButton(
            ns("ke_data"),
            "Buka Data",
            class = "btn"
          ),
          actionButton(
            ns("ke_analisis"),
            "Mulai Analisis",
            class = "btn s"
          ),
          div(class = "rail")
        )

        info <- div(
          class = "card infobar",
          div(
            strong("Dataset Aktif:"),
            " ",
            span(
              class = "mu",
              state$file %||% "Belum ada dataset"
            )
          ),
          badge_status(state$status)
        )

        # Jika dataset gagal dimuat, tampilkan informasi kesalahan
        if (identical(state$status, "bad")) {
          return(
            tagList(
              hero,
              info,
              kotak_isu(state$issues),
              div(
                class = "card empty",
                h3("Dataset belum dapat dipakai"),
                "Periksa kolom wajib (tanggal, jam_keberangkatan, jumlah_penumpang) lalu unggah ulang file di menu Data."
              )
            )
          )
        }

        # Membuat lima kartu pintasan
        kartu <- lapply(pintasan_beranda, function(p) {
          tags$button(
            id = ns(p$id),
            type = "button",
            class = "sct action-button",
            span(
              class = "sic",
              style = sprintf(
                "background:linear-gradient(135deg,%s,%s)",
                p$g[1],
                p$g[2]
              ),
              ikon(p$ic)
            ),
            tags$b(p$t),
            tags$p(p$d)
          )
        })

        return(
          tagList(
            hero,
            info,
            div(class = "g sc3", kartu)
          )
        )
      }

      # ==========================================================
      # KONDISI 2: DATASET SUDAH DIMUAT
      # Tetap menggunakan dashboard interaktif branch aziza
      # ==========================================================

      sumber <- switch(
        jenis_sumber(state$file),
        simulasi = span(class = "badge wr", "Simulasi"),
        alokasi = span(class = "badge wr", "Hasil alokasi"),
        span(class = "badge mu", "Sumber belum diverifikasi")
      )

      div(
        class = "band home-dataset",
        div(
          class = "home-dataset-name",
          tags$small("Dataset aktif"),
          h2(state$file),
          div(
            class = "home-dataset-badges",
            sumber,
            badge_status(state$status)
          ),
          if (identical(jenis_sumber(state$file), "alokasi")) {
            p(
              "Rincian per tanggal, jam, dan stasiun berasal dari alokasi total bulanan."
            )
          }
        ),
        div(
          class = "home-actions",
          actionButton(
            ns("ke_data"),
            "Kelola data",
            class = "btn s"
          ),
          actionButton(
            ns("ke_analisis"),
            "Buka analisis",
            class = "btn"
          )
        )
      )
    })

    output$filter <- renderUI({
      d <- impor()
      req(d)
      batas <- range(d$tanggal)
      daftar <- daftar_stasiun()
      div(class = "filter-bar home-filter",
          dateRangeInput(ns("periode"), "Rentang tanggal", start = batas[1], end = batas[2],
                         min = batas[1], max = batas[2], format = "dd/mm/yyyy", language = "id"),
          if (length(daftar)) selectInput(ns("stasiun"), "Stasiun", c("Semua stasiun" = "", daftar)),
          actionButton(ns("reset"), "Reset filter", class = "btn btn-outline-primary"))
    })

    observeEvent(input$reset, {
      d <- req(state$data)
      batas <- range(d$tanggal)
      updateDateRangeInput(session, "periode", start = batas[1], end = batas[2])
      updateSelectInput(session, "stasiun", selected = "")
    })

    output$cakupan <- renderText({
      p <- format(periode(), "%d/%m/%Y")
      lokasi <- if (!length(daftar_stasiun())) "Tanpa rincian stasiun" else if (nzchar(stasiun())) stasiun() else "Semua stasiun"
      sprintf("%s – %s · %s · %s pengamatan", p[1], p[2],
              lokasi, fmt_id(nrow(data_f()), 0))
    })

    output$kosong <- renderUI({
      if (nrow(data_f()) == 0) {
        div(class = "card empty", role = "status",
            h3("Tidak ada pengamatan pada cakupan ini"),
            p("Ubah rentang tanggal atau pilih Reset filter untuk melihat cakupan awal."))
      }
    })

    output$indikator <- renderUI({
      d <- data_f()
      req(nrow(d) > 0)
      div(class = "g home-kpi",
          kartu_indikator_beranda("Total penumpang", fmt_id(sum(d$jumlah_penumpang)),
                                 "Pada cakupan terpilih", "penumpang"),
          kartu_indikator_beranda("Rata-rata penumpang", fmt_id(mean(d$jumlah_penumpang)),
                                 "Per pengamatan", "rata_rata"),
          kartu_indikator_beranda("Hari tercakup", fmt_id(dplyr::n_distinct(d$tanggal), 0),
                                 "Tanggal dengan pengamatan", "kalender"),
          kartu_indikator_beranda("Jumlah pengamatan", fmt_id(nrow(d), 0),
                                 "Baris valid dalam cakupan", "pengamatan"))
    })

    output$tren <- plotly::renderPlotly({
      d <- data_f()
      req(nrow(d) > 0)
      satuan <- interval_tren()
      ukuran <- input$metrik %||% "total"
      t <- tren_beranda(d, periode(), satuan)
      t$nilai <- t[[ukuran]]
      t$klik <- paste(format(t$periode, "%Y-%m-%d"), satuan, sep = "|")
      pilih <- fokus_aktif()
      terpilih <- if (is.null(pilih)) rep(FALSE, nrow(t)) else
        t$periode == lubridate::floor_date(pilih$tanggal, satuan, week_start = 1)
      label <- if (ukuran == "total") "Total penumpang" else "Rata-rata per pengamatan"
      titik_sumbu <- unique(round(seq(1, nrow(t), length.out = min(5, nrow(t)))))
      t$tooltip <- paste0(
        if (satuan == "day") "Tanggal " else "Periode mulai ", format(t$periode, "%d/%m/%Y"),
        "<br>", label, ": ", fmt_id(t$nilai),
        "<br>Pengamatan: ", fmt_id(t$pengamatan, 0), " · Hari tercakup: ", fmt_id(t$hari_diamati, 0)
      )

      plotly::plot_ly(t, x = ~periode, y = ~nilai, text = ~tooltip, hoverinfo = "text", customdata = ~klik,
                      type = "scatter", mode = "lines+markers", connectgaps = FALSE,
                      line = list(color = WARNA_UTAMA, width = 2.5),
                      marker = list(color = ifelse(terpilih, "#e66a19", WARNA_UTAMA),
                                    size = ifelse(terpilih, 14, 6))) |>
        plotly::layout(xaxis = list(title = "", type = "date", tickmode = "array",
                                   tickvals = t$periode[titik_sumbu],
                                   tickformat = if (satuan == "month") "%m/%Y" else "%d/%m"),
                       yaxis = list(title = label, rangemode = "tozero"),
                       uirevision = paste(state$dimuat, paste(periode(), collapse = ":"), stasiun(), satuan, ukuran),
                       margin = list(l = 80, r = 14, t = 16, b = 46)) |>
        rapikan_plotly() |>
        htmlwidgets::onRender(
          "function(el, x, id) {
            if (el.railwayTrendClick) el.removeListener('plotly_click', el.railwayTrendClick);
            el.railwayTrendClick = function(event) {
              var point = event.points[0];
              if (point && point.customdata) Shiny.setInputValue(id, point.customdata, {priority:'event'});
            };
            el.on('plotly_click', el.railwayTrendClick);
          }",
          data = ns("titik_tren")
        )
    })

    output$g_jam <- plotly::renderPlotly({
      tab <- per_jam()
      req(nrow(tab) > 0)
      tab$jam_lbl <- sprintf("%02d:00", tab$jam)
      plot <- grafik_bar(tab, "jam_lbl", NULL, "Jam keberangkatan", "Rata-rata per pengamatan", info_cakupan = TRUE)
      plotly::layout(plot, xaxis = list(tickangle = -40))
    })

    output$g_jenis <- plotly::renderPlotly({
      tab <- per_jenis()
      req(nrow(tab) > 0)
      grafik_bar(tab, "jenis_hari", NULL, NULL, "Rata-rata per pengamatan", info_cakupan = TRUE)
    })

    output$stasiun_ringkas <- renderUI({
      d <- data_f()
      req(nrow(d) > 0)
      if (!any(nzchar(d$stasiun))) {
        return(p(class = "mu", "Cakupan ini tidak memiliki pengamatan dengan nama stasiun."))
      }
      if (nzchar(stasiun())) {
        return(tags$dl(class = "home-facts",
                       tags$dt("Stasiun"), tags$dd(stasiun()),
                       tags$dt("Total penumpang"), tags$dd(fmt_id(sum(d$jumlah_penumpang))),
                       tags$dt("Hari tercakup"), tags$dd(fmt_id(dplyr::n_distinct(d$tanggal), 0))))
      }
      tab <- peringkat_stasiun(d)
      div(class = "tw",
          tags$table(
            tags$caption(class = "visually-hidden", "Lima stasiun dengan total penumpang tertinggi"),
            tags$thead(tags$tr(tags$th("Stasiun", scope = "col"),
                               tags$th("Total", scope = "col", class = "home-num"),
                               tags$th("Hari", scope = "col", class = "home-num"))),
            tags$tbody(lapply(seq_len(nrow(tab)), function(i) {
              tags$tr(tags$td(tab$stasiun[i]), tags$td(class = "home-num", fmt_id(tab$total[i])),
                      tags$td(class = "home-num", fmt_id(tab$hari_diamati[i], 0)))
            }))))
    })

    output$sorotan <- renderUI({
      jam <- per_jam()
      jenis <- per_jenis()
      req(nrow(jam) > 0, nrow(jenis) > 0)
      jam <- jam[jam$nilai == max(jam$nilai), ]
      jenis <- jenis[jenis$nilai == max(jenis$nilai), ]
      div(class = "home-highlights",
          kartu_sorotan_beranda("Jam keberangkatan", sprintf("%02d:00", jam$jam), jam$nilai[1]),
          kartu_sorotan_beranda("Jenis hari", jenis$jenis_hari, jenis$nilai[1]))
    })

    output$kualitas <- renderUI({
      req(state$info)
      nilai <- kualitas_beranda(state$info)
      div(class = "card home-quality",
          div(class = "home-section-head",
              div(h3("Kualitas data"), p(class = "mu", "Hasil pemeriksaan file saat dimuat.")),
              actionButton(ns("ke_kualitas"), "Lihat detail data", class = "btn btn-sm home-action")),
          tags$dl(class = "home-quality-counts",
                  tags$div(tags$dt("Baris diperiksa"), tags$dd(fmt_id(nilai[["diperiksa"]], 0))),
                  tags$div(tags$dt("Baris valid"), tags$dd(fmt_id(nilai[["valid"]], 0))),
                  tags$div(tags$dt("Baris dikeluarkan"), tags$dd(fmt_id(nilai[["dikeluarkan"]], 0)))),
          if (length(state$issues)) kotak_isu(state$issues))
    })
  })
}
