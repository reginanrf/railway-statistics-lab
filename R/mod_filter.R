# ==== mod_filter.R ==================================================
# Modul filter dataset (periode, jenis hari, jam, stasiun).
# Dipakai di menu Data dan Analisis. Mengembalikan reactive data terfilter.


mod_filter_ui <- function(id, extra_ui = NULL, kondisi_acara = "true",
                          layout = c("stacked", "grid")) {
  ns <- NS(id)
  layout <- match.arg(layout)

  div(
    class = paste("filter-bar", paste0("filter-layout-", layout)),

    div(
      class = "filter-row filter-row-1",
      div(class = "filter-cell filter-periode",
          dateRangeInput(
            ns("periode"), "Periode tanggal",
            start = NULL, end = NULL,
            language = "id", format = "dd/mm/yyyy",
            width = "100%"
          )
      ),
      div(class = "filter-cell filter-jenis",
          selectInput(
            ns("jenis"), "Jenis hari",
            choices = c("Semua" = "semua"),
            width = "100%"
          )
      ),
      div(class = "filter-cell filter-jam",
          selectInput(
            ns("jam"), "Jam keberangkatan",
            choices = c("Semua" = "semua"),
            width = "100%"
          )
      )
    ),

    div(
      class = "filter-row filter-row-2",
      div(class = "filter-cell filter-stasiun",
          uiOutput(ns("ui_stasiun"))
      ),
      div(class = "filter-cell filter-acara",
          conditionalPanel(
            kondisi_acara,
            selectInput(
              ns("acara"), "Hari khusus / acara",
              choices = c("Semua" = "semua"),
              width = "100%"
            )
          )
      )
    ),

    div(
      class = "filter-row filter-row-3",
      div(class = "filter-cell filter-reset",
          actionButton(
            ns("reset"), "Reset filter",
            class = "btn-sm btn-outline-primary",
            width = "100%"
          )
      ),
      div(class = "filter-cell filter-unduh", extra_ui)
    )
  )
}

mod_filter_server <- function(id, data, dataset_diimpor = data, pakai_filter_acara = reactive(TRUE)) {
  moduleServer(id, function(input, output, session) {
    isi_ulang <- function() {
      d <- dataset_diimpor(); req(d)
      jam <- sort(unique(d$jam))
      updateDateRangeInput(session, "periode", start = min(d$tanggal), end = max(d$tanggal), min = min(d$tanggal), max = max(d$tanggal))
      updateSelectInput(session, "jenis", choices = c("Semua" = "semua", sort(unique(d$jenis_hari))), selected = "semua")
      updateSelectInput(session, "jam", choices = c("Semua" = "semua", stats::setNames(jam, sprintf("%02d:00", jam))), selected = "semua")
      updateSelectInput(session, "stasiun", selected = "semua")
      updateSelectInput(session, "acara", selected = "semua")
    }
    observeEvent(dataset_diimpor(), isi_ulang(), ignoreNULL = TRUE, priority = -1)
    observeEvent(data(), {
      d <- data()
      kategori <- sort(unique(d$kategori_acara[nzchar(d$kategori_acara)]))
      pilihan <- c("Semua" = "semua", "Hari acara" = "acara", "Tanpa penanda acara" = "tanpa",
                   stats::setNames(paste0("kategori:", kategori, recycle0 = TRUE), kategori))
      terpilih <- atau(input$acara, "semua")
      updateSelectInput(session, "acara", choices = pilihan,
                        selected = if (terpilih %in% pilihan) terpilih else "semua")
    })
    observeEvent(input$reset, isi_ulang())

    output$ui_stasiun <- renderUI({
      d <- dataset_diimpor(); req(d)
      st <- sort(unique(d$stasiun[d$stasiun != ""]))
      if (length(st) == 0) return(NULL)
      selectInput(session$ns("stasiun"), "Stasiun", choices = c("Semua" = "semua", st))
    })

    reactive({
      d <- data(); req(d)
      p <- input$periode
      if (!is.null(p) && !anyNA(p)) d <- d[d$tanggal >= p[1] & d$tanggal <= p[2], ]
      if (atau(input$jenis, "semua") != "semua") d <- d[d$jenis_hari == input$jenis, ]
      if (atau(input$jam, "semua") != "semua") d <- d[d$jam == as.integer(input$jam), ]
      if (atau(input$stasiun, "semua") != "semua") d <- d[d$stasiun == input$stasiun, ]
      acara <- atau(input$acara, "semua")
      if (isTRUE(pakai_filter_acara()) && acara != "semua") {
        baris <- switch(acara, acara = ada_acara(d), tanpa = !ada_acara(d),
                        d$kategori_acara == sub("^kategori:", "", acara))
        d <- d[baris, ]
      }
      d
    })
  })
}
