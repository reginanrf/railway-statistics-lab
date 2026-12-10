# ==== mod_analisis.R ================================================
# Halaman Analisis (fitur inti): Statistik Deskriptif, Distribusi,
# Perbandingan Deskriptif. Visualisasi menyatu dengan hasil.
# Alur: pilih analisis -> filter/parameter -> Jalankan -> tabel + grafik + interpretasi.
# Penanggung jawab: Anggota Analisis

mod_analisis_ui <- function(id) {
  ns <- NS(id)
  kond <- function(nilai) sprintf("input['%s'] == '%s'", ns("jenis"), nilai)
  kondisi_banding_acara <- paste(kond("cmp"), "&&", sprintf("input['%s'] == 'acara'", ns("kelompok")))
  tagList(
    page_header("Analisis", sub = "Statistik Deskriptif, Distribusi, Perbandingan Deskriptif",
                lencana = uiOutput(ns("lencana"), inline = TRUE)),
    # Satu wadah putih: tab jenis analisis + (pengaturan | hasil)
    page_body(div(class = "an-wrap",
                  div(class = "utabs",
                      radioButtons(ns("jenis"), NULL, inline = TRUE,
                                   choices = c("Statistik Deskriptif" = "desc", "Distribusi" = "dist", "Perbandingan Deskriptif" = "cmp"))),
                  div(class = "split",
                      div(class = "card cfg", h3("Pengaturan analisis"),
                          mod_filter_ui(ns("filter"), layout = "stacked", kondisi_acara = paste0("!(", kondisi_banding_acara, ")")),
                          div(class = "fb",
                              conditionalPanel(kond("desc"), selectInput(ns("variabel"), "Variabel", choices = "jumlah_penumpang")),
                              conditionalPanel(kond("dist"),
                                               selectInput(ns("dist"), "Jenis distribusi", c("Menurut jam" = "jam", "Menurut jenis hari" = "jenis", "Tabulasi silang" = "silang")),
                                               selectInput(ns("agregasi"), "Agregasi", c("Rata-rata" = "mean", "Total" = "total", "Persentase" = "persen"))),
                              conditionalPanel(kond("cmp"),
                                               selectInput(ns("kelompok"), "Kelompok", c("Hari kerja vs akhir pekan" = "kerja_akhir_pekan",
                                                                                         "Hari kerja vs hari libur" = "kerja_libur",
                                                                                         "Jam sibuk (06–09 & 16–19) vs lainnya" = "jam_sibuk",
                                                                                         "Hari acara vs tanpa penanda acara" = "acara")),
                                               conditionalPanel(kondisi_banding_acara,
                                                                selectInput(ns("kategori_banding"), "Kategori yang dibandingkan", c("Semua kategori" = "")),
                                                                selectInput(ns("kejadian"), "Acara dan tanggal", c("Semua kejadian" = ""))),
                                               selectInput(ns("ukuran"), "Ukuran grafik", c("Rata-rata", "Total", "Median", "Minimum", "Maksimum", "Std. deviasi"))),
                              actionButton(ns("jalankan"), "Jalankan Analisis", class = "btn")),
                          uiOutput(ns("n_sesuai"))),
                      div(class = "res", uiOutput(ns("ui_hasil"))))))
  )
}

mod_analisis_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    banding_acara <- reactive(identical(input$jenis, "cmp") && identical(input$kelompok, "acara"))
    dataset_diimpor <- eventReactive(state$dimuat, state$data)
    data_f <- mod_filter_server("filter", reactive(state$data), dataset_diimpor = dataset_diimpor,
                                pakai_filter_acara = reactive(!banding_acara()))
    observeEvent(state$data, {
      kategori <- sort(unique(state$data$kategori_acara[nzchar(state$data$kategori_acara)]))
      terpilih <- atau(input$kategori_banding, "")
      if (!terpilih %in% kategori) terpilih <- ""
      updateSelectInput(session, "kategori_banding", choices = c("Semua kategori" = "", kategori), selected = terpilih)
    })

    observe({
      d <- req(state$data)
      kategori <- atau(input$kategori_banding, "")
      d <- d[ada_acara(d) & (kategori == "" | d$kategori_acara == kategori), ]
      pilihan <- sort(unique(id_kejadian(unique(d[c("tanggal", "kategori_acara", "nama_acara")]))))
      lama <- atau(isolate(input$kejadian), "")
      updateSelectInput(session, "kejadian", choices = c("Semua kejadian" = "", pilihan),
                        selected = if (lama %in% pilihan) lama else "")
    })

    pengaturan <- reactive(switch(input$jenis,
      desc = "desc",
      dist = c("dist", input$dist, input$agregasi),
      cmp = c("cmp", input$kelompok, input$ukuran, if (banding_acara()) c(input$kategori_banding, input$kejadian))
    ))

    output$lencana <- renderUI({
      req(state$data)
      switch(jenis_sumber(state$file),
             simulasi = span(class = "badge wr", "Data Simulasi"),
             alokasi  = span(class = "badge wr", "Data Alokasi"),
             span(class = "badge ok", "Data Aktual"))
    })
    output$n_sesuai <- renderUI({
      req(state$data)
      span(class = "mu", sprintf("%s pengamatan sesuai filter.", fmt_id(nrow(data_f()), 0)),
           if (identical(input$jenis, "cmp") && identical(input$kelompok, "jam_sibuk"))
             " Aturan jam sibuk (ditetapkan eksplisit): 06.00–09.59 dan 16.00–19.59.")
    })

    hasil_dihitung <- eventReactive(input$jalankan, {
      validate(need(!is.null(state$data), "Unggah dataset di menu Data terlebih dahulu."))
      df <- data_f()
      validate(need(nrow(df) > 0, "Tidak ada data pada filter yang dipilih."))
      withProgress(message = "Menghitung analisis…", value = 0.5, {
        out <- switch(input$jenis,
                      desc = hitung_analisis_desc(df),
                      dist = hitung_analisis_dist(df, input$dist, input$agregasi),
                      cmp  = hitung_analisis_cmp(df, input$kelompok, input$ukuran, atau(input$kategori_banding, ""), atau(input$kejadian, "")))
        if (is.null(out$n_obs)) out$n_obs <- nrow(df)
        if (is.null(out$n_hari)) out$n_hari <- dplyr::n_distinct(df$tanggal)
        out$jenis <- input$jenis
        out$dimuat <- state$dimuat
        out$data_filter <- df
        out$pengaturan <- pengaturan()
        out
      })
    })

    hasil <- reactive({
      h <- hasil_dihitung()
      validate(need(identical(h$dimuat, state$dimuat) && identical(h$data_filter, data_f()) &&
                      identical(h$pengaturan, pengaturan()),
                    "Data atau pengaturan berubah. Tekan Jalankan Analisis untuk memperbarui hasil."))
      h
    })

    output$ui_hasil <- renderUI({
      if (is.null(state$data)) return(kartu_kosong())
      if (input$jalankan == 0) return(div(class = "card empty", "Atur analisis lalu tekan ", strong("Jalankan Analisis"), "."))
      h <- hasil()
      judul <- c(desc = "Statistik Deskriptif", dist = "Distribusi", cmp = "Perbandingan Deskriptif")[[h$jenis]]
      nilai <- function(u) h$tabel$Nilai[h$tabel$Ukuran == u]
      tagList(
        div(class = "card", h3("Interpretasi otomatis"),
            tags$ul(class = "ip", lapply(h$interpretasi, tags$li)),
            div(class = "mu", sprintf("Deskripsi hasil pada data yang dianalisis, bukan klaim sebab-akibat. Data: %s pengamatan, %s hari.",
                                      fmt_id(h$n_obs, 0), h$n_hari))),
        if (!is.null(h$rincian)) div(class = "card", h3("Volume per stasiun dan jam"),
            p(class = "mu", "Volume adalah total penumpang pada satu jam di stasiun tersebut, dirata-ratakan per tanggal. Urutan awal menunjukkan kenaikan terbesar. Jumlah keberangkatan yang tercatat dapat memengaruhi volume."),
            DT::DTOutput(ns("rincian_acara"))),
        if (h$jenis == "desc") div(class = "g g4",
                                   kartu_stat("N", nilai("N")), kartu_stat("Mean", nilai("Mean")),
                                   kartu_stat("Median", nilai("Median")), kartu_stat("Std. deviasi", nilai("Standar deviasi"))),
        div(class = "card hasil",
            div(class = "fb", h3(style = "margin:0", paste("Hasil:", judul)),
                downloadButton(ns("unduh_hasil"), "Unduh Excel", class = "btn s btn-sm")),
            if (h$jenis == "cmp") {
              div(class = "tw", tabindex = "0", role = "region",
                  `aria-label` = "Tabel perbandingan deskriptif",
                  DT::DTOutput(ns("tabel")))
            } else {
              DT::DTOutput(ns("tabel"))
            },
            plotly::plotlyOutput(ns("plot1")),
            if (!is.null(h$plot2)) plotly::plotlyOutput(ns("plot2")),
            if (!is.null(h$catatan)) div(class = "msg wr", h$catatan)))
    })
    output$rincian_acara <- DT::renderDT({
      DT::datatable(req(hasil()$rincian), rownames = FALSE,
                    options = list(pageLength = 8, scrollX = TRUE, order = list()))
    })
    output$tabel <- DT::renderDT({
      tb <- hasil()$tabel
      DT::datatable(tb, rownames = FALSE, selection = "none",
                    options = list(columnDefs = list(list(className = "dt-right", targets = seq_len(ncol(tb) - 1))),
                                   pageLength = 15, dom = "tip", paging = nrow(tb) > 15))
    }, server = FALSE)
    output$plot1 <- plotly::renderPlotly(hasil()$plot1)
    output$plot2 <- plotly::renderPlotly(hasil()$plot2)
    output$unduh_hasil <- downloadHandler(
      filename = function() "hasil_analisis.xlsx",
      content = function(file) {
        writexl::write_xlsx(hasil()$tabel, path = file)
      }
    )
  })
}

# ---- Fungsi pembantu per jenis analisis (mengembalikan list) -------------

hitung_analisis_desc <- function(df) {
  x <- df$jumlah_penumpang
  list(tabel = hitung_deskriptif(x), interpretasi = interpretasi_deskriptif(x),
       plot1 = grafik_histogram(df, "Histogram jumlah penumpang"),
       plot2 = if (dplyr::n_distinct(df$tanggal) > 1) grafik_garis(df, "Rata-rata jumlah penumpang per pengamatan") else NULL)
}

hitung_analisis_dist <- function(df, jenis, ukuran) {
  satuan <- c(total = "total penumpang", mean = "rata-rata per pengamatan", persen = "% dari total")[[ukuran]]
  catatan <- if (ukuran == "total") "Total dipengaruhi jumlah hari/pengamatan tiap kelompok (lihat kolom pengamatan dan hari_diamati). Untuk membandingkan kelompok, gunakan rata-rata." else NULL
  bulat <- function(t) dplyr::mutate(t, dplyr::across(where(is.numeric), ~ round(.x, 2)))
  if (jenis == "silang") {
    tab <- agregasi(df, c("jam", "jenis_hari"), ukuran)
    i <- which.max(tab$nilai)
    wide <- tidyr::pivot_wider(bulat(tab[c("jam", "jenis_hari", "nilai")]), names_from = jenis_hari, values_from = nilai)
    return(list(tabel = wide, catatan = catatan,
                interpretasi = sprintf("Kombinasi tertinggi (%s) adalah pukul %02d:00 pada %s (%s).", satuan, tab$jam[i], tolower(tab$jenis_hari[i]), fmt_id(tab$nilai[i])),
                plot1 = grafik_heatmap(tab, paste("Heatmap jam × jenis hari:", satuan), satuan), plot2 = NULL))
  }
  if (jenis == "jam") {
    tab <- agregasi(df, "jam", ukuran); tab$jam_lbl <- sprintf("%02d:00", tab$jam)
    return(list(tabel = bulat(tab[c("jam_lbl", "nilai", "pengamatan", "hari_diamati")]), catatan = catatan,
                interpretasi = interpretasi_agregasi(tab, "jam_lbl", ukuran, "pukul "),
                plot1 = grafik_bar(tab, "jam_lbl", paste("Distribusi menurut jam:", satuan), "Jam keberangkatan", satuan, ukuran == "persen"), plot2 = NULL))
  }
  tab <- agregasi(df, "jenis_hari", ukuran)
  list(tabel = bulat(tab[c("jenis_hari", "nilai", "pengamatan", "hari_diamati")]), catatan = catatan,
       interpretasi = interpretasi_agregasi(tab, "jenis_hari", ukuran, "kelompok "),
       plot1 = grafik_bar(tab, "jenis_hari", paste("Distribusi menurut jenis hari:", satuan), "Jenis hari", satuan, ukuran == "persen"), plot2 = NULL)
}

hitung_analisis_cmp <- function(df, kelompok, ukuran, kategori_acara = "", kejadian = "") {
  df2 <- siapkan_kelompok(df, kelompok, kategori_acara, kejadian)
  cmp <- bandingkan(df2)
  acara <- kelompok == "acara"
  pesan_kosong <- if (acara) {
    "Diperlukan pengamatan hari acara dan pengamatan tanpa penanda pada hari dalam pekan, jenis hari, jam, dan stasiun yang sama. Coba perluas periode atau ubah filter."
  } else {
    "Salah satu kelompok tidak memiliki data pada filter ini (mis. kategori 'Hari libur' tidak ada di dataset)."
  }
  validate(need(!is.null(cmp), pesan_kosong))
  g <- cmp$kelompok; r <- cmp$tabel[cmp$tabel$Ukuran == ukuran, ]
  tab_plot <- tibble::tibble(kelompok = g, nilai = c(r[[g[1]]], r[[g[2]]]))
  catatan <- if (acara) {
    jumlah_hari <- vapply(g, function(k) dplyr::n_distinct(df2$tanggal[df2$kelompok == k]), integer(1))
    sprintf("%s. %s: %s hari. %s: %s hari. Pencocokan menurut hari dalam pekan, jenis hari, jam, dan stasiun. Total dipengaruhi cakupan pengamatan. Selisih bersifat deskriptif.",
            if (nzchar(kategori_acara)) paste("Kategori:", kategori_acara) else "Semua kategori",
            g[1], jumlah_hari[1], g[2], jumlah_hari[2])
  } else {
    "Perbandingan ini bersifat deskriptif, bukan uji signifikansi statistik."
  }
  list(tabel = dplyr::mutate(cmp$tabel, dplyr::across(where(is.numeric), ~ round(.x, 2))),
       rincian = if (acara) rincian_volume_acara(df2),
       n_obs = if (acara) nrow(df2),
       n_hari = if (acara) dplyr::n_distinct(df2$tanggal),
       catatan = catatan,
       interpretasi = interpretasi_perbandingan(cmp, ukuran),
       plot1 = grafik_bar(tab_plot, "kelompok", paste("Perbandingan:", ukuran), "Kelompok", ukuran),
       plot2 = grafik_boxplot(df2, "Sebaran jumlah penumpang per kelompok"))
}
