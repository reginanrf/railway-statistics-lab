# ==== mod_data.R ====================================================
# Halaman Data: unggah, ringkasan, validasi, filter, preview, unduh.
# Penanggung jawab: Anggota Data

mod_data_ui <- function(id) {
  ns <- NS(id)
  tagList(
    page_header("Data", sub = "Unggah, periksa, filter, dan unduh dataset."),
    page_body(div(class = "g rsl-data-grid",
                  div(
                    div(class = "card", h3("Unggah dataset"), fileInput(ns("berkas"), NULL, accept = c(".csv", ".xlsx", ".xls"), buttonLabel = "Pilih file CSV / Excel", placeholder = "Belum ada file"),
                        div(class = "data-action-buttons", actionButton(ns("jabodetabek"), "Muat dataset 2025", class = "btn"), actionButton(ns("contoh"), "Muat contoh (simulasi)", class = "btn s")),
                        p(class = "mu mt-2", "Kolom wajib: tanggal, jam_keberangkatan, jumlah_penumpang. Opsional: jenis_hari, stasiun, kategori_acara, nama_acara. Satu baris = jumlah penumpang pada satu tanggal, satu jam, dan satu stasiun (jika ada)."),
                        uiOutput(ns("status"))
                    ),
                    uiOutput(ns("isu")),
                    uiOutput(ns("ui_ringkasan")),
                    uiOutput(ns("ui_acara"))),
                  div(
                    uiOutput(ns("ui_kosong")),
                    conditionalPanel("output.ada_data", ns = ns,
                                     div(class = "card",
                                         h3("Filter dataset"),
                                         mod_filter_ui(
                                           ns("filter"),
                                           downloadButton(
                                             ns("unduh"),
                                             "Unduh data terfilter (CSV)",
                                             class = "btn s btn-sm",
                                             width = "100%"
                                           ),
                                           layout = "grid"
                                         )
                                     ),
                                     div(class = "card", h3("Data preview"), DT::DTOutput(ns("preview")))))))
  )
}

mod_data_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    dataset_diimpor <- eventReactive(state$dimuat, state$data)
    data_f <- mod_filter_server("filter", reactive(state$data), dataset_diimpor = dataset_diimpor)

    observeEvent(input$berkas, {
      f <- input$berkas
      hasil <- withProgress(message = "Membaca dataset…", {
        tryCatch(proses_dataset(baca_berkas(f$datapath, f$name)),
                 error = function(e) list(data = NULL, status = "bad", info = NULL,
                                          issues = list(buat_isu("error", paste("Gagal membaca file:", conditionMessage(e))))))
      })
      muat_ke_state(state, hasil, f$name)
    })
    observeEvent(input$contoh, {
      muat_ke_state(state, proses_dataset(baca_berkas("data/contoh_simulasi.csv", "contoh_simulasi.csv")), "contoh_simulasi.csv")
    })
    observeEvent(input$jabodetabek, {
      withProgress(message = "Memuat dataset 2025 (±675 ribu baris)…", value = 0.5, {
        muat_berkas_bawaan(state, "data/dataset_2025.csv")
      })
    })

    output$ui_acara <- renderUI({
      d <- dataset_diimpor()
      req(d)
      stasiun <- sort(unique(d$stasiun[nzchar(d$stasiun)]))
      pilihan_jam <- setNames(0:23, sprintf("%02d:00", 0:23))
      div(class = "card form-acara",
          h3("Tandai waktu acara"),
          dateInput(ns("tanggal_acara"), "Tanggal acara", value = min(d$tanggal),
                    min = min(d$tanggal), max = max(d$tanggal), language = "id", format = "dd/mm/yyyy"),
          selectInput(ns("stasiun_acara"), "Stasiun terdampak", c("Semua stasiun" = "", stasiun), selectize = FALSE),
          div(class = "rentang-jam",
              selectInput(ns("jam_mulai"), "Mulai dari jam", pilihan_jam, selected = 0, selectize = FALSE),
              span(class = "rentang-jam__sampai", "sampai"),
              selectInput(ns("jam_akhir"), "Jam selesai", pilihan_jam, selected = 23, selectize = FALSE)),
          selectInput(ns("kategori_acara"), "Kategori acara", c("Pilih kategori" = "", KATEGORI_ACARA), selectize = FALSE),
          textInput(ns("nama_acara"), "Nama acara (opsional)"),
          p(class = "mu", "Jam mulai dan jam selesai sama-sama ikut ditandai. Untuk acara melewati tengah malam, tandai tiap tanggal secara terpisah. Simpan mengganti penanda sebelumnya. Unduh data terfilter untuk menyimpan penandaan."),
          div(class = "data-action-buttons",
              actionButton(ns("simpan_acara"), "Simpan penanda", class = "btn"),
              actionButton(ns("hapus_acara"), "Hapus penanda", class = "btn s")))
    })

    ubah_acara <- function(kategori, nama) {
      d <- state$data
      req(d, input$tanggal_acara)
      stasiun <- atau(input$stasiun_acara, "")
      req(input$jam_mulai, input$jam_akhir)
      mulai <- as.integer(input$jam_mulai)
      akhir <- as.integer(input$jam_akhir)
      if (akhir < mulai) {
        showNotification("Jam selesai harus sama dengan atau setelah jam mulai.", type = "warning")
        return(invisible(NULL))
      }
      hasil <- tandai_acara(d, input$tanggal_acara, stasiun, kategori, nama, seq.int(mulai, akhir))
      if (is.null(hasil)) {
        showNotification("Tidak ada pengamatan untuk tanggal, jam, dan stasiun tersebut.", type = "warning")
        return(invisible(NULL))
      }
      state$data <- hasil
      if (nzchar(kategori)) {
        # Kirim null agar datepicker membersihkan nilai sekaligus tampilan tanggal.
        session$sendInputMessage("tanggal_acara", list(value = NULL))
        updateSelectInput(session, "stasiun_acara", selected = "")
        updateSelectInput(session, "jam_mulai", selected = 0)
        updateSelectInput(session, "jam_akhir", selected = 23)
        updateSelectInput(session, "kategori_acara", selected = "")
        updateTextInput(session, "nama_acara", value = "")
      }
      showNotification(
        if (nzchar(kategori)) "Penanda acara disimpan." else "Penanda acara dihapus.",
        type = "default"
      )
    }

    observeEvent(input$simpan_acara, {
      req(input$kategori_acara)
      ubah_acara(input$kategori_acara, teks_acara(atau(input$nama_acara, "")))
    })
    observeEvent(input$hapus_acara, ubah_acara("", ""))

    output$status <- renderUI(div("File: ", strong(state$file %||% "–"), " ", badge_status(state$status)))
    output$isu <- renderUI({
      sumber <- jenis_sumber(state$file)
      tagList(if (sumber == "simulasi") div(class = "msg wr", "Data contoh ini SIMULASI untuk demo alur aplikasi, bukan data penumpang aktual."),
              if (sumber == "alokasi") div(class = "msg wr", "Dataset Jabodetabek dan Bandung 2025 membagi total penumpang dari sumber data ke tanggal, jam, dan stasiun berdasarkan asumsi serta jadwal keberangkatan. Rincian pengolahan ada di menu Tentang."),
              kotak_isu(state$issues))
    })
    output$ui_ringkasan <- renderUI({
      req(state$info)
      div(class = "card", h3("Ringkasan dataset"), tableOutput(ns("ringkasan")))
    })
    output$ringkasan <- renderTable({
      req(state$info); i <- state$info
      data.frame(Keterangan = c("Jumlah baris (asli)", "Jumlah kolom", "Baris dengan nilai kosong", "Baris duplikat", "Baris valid dipakai"),
                 Nilai = c(i$n_baris, i$n_kolom, i$kosong, i$duplikat, i$valid))
    }, colnames = FALSE, align = "lr")

    # Filter & preview dibuat statis (agar modul filter terisi saat data masuk), hanya ditampilkan bila ada data
    output$ada_data <- reactive(!is.null(state$data))
    outputOptions(output, "ada_data", suspendWhenHidden = FALSE)
    output$ui_kosong <- renderUI(if (is.null(state$data) && identical(state$status, "none")) kartu_kosong())
    # Header tabel menampilkan tipe kolom (tanggal / waktu / numerik / kategori)
    output$preview <- DT::renderDT({
      req(state$data)
      d <- data_f()
      tipe <- vapply(names(d), function(n) {
        x <- d[[n]]
        if (inherits(x, c("Date", "POSIXct"))) "tanggal" else if (n == "jam") "waktu" else if (is.numeric(x)) "numerik" else "kategori"
      }, "")
      DT::datatable(d, rownames = FALSE, escape = TRUE, selection = "none",
                    colnames = paste0(names(d), " · ", tipe),
                    options = list(
                      pageLength = 15,
                      dom = "ftip",
                      scrollX = TRUE,
                      autoWidth = TRUE,
                      language = list(
                        search = "Cari:",
                        info = "_TOTAL_ baris",
                        paginate = list(previous = "‹", `next` = "›")
                      )
                    ))
    })
    output$unduh <- downloadHandler(
      filename = function() "dataset_aktif.csv",
      content = function(file) {
        d <- dplyr::rename(data_f(), jam_keberangkatan = jam)
        utils::write.csv(d, file, row.names = FALSE)
      })
  })
}
