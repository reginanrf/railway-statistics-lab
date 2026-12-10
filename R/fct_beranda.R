# Ringkasan untuk cakupan data yang dipilih di Beranda.
filter_beranda <- function(df, periode, stasiun = "") {
  baris <- df$tanggal >= periode[1] & df$tanggal <= periode[2]
  if (nzchar(stasiun)) baris <- baris & df$stasiun == stasiun
  df[baris, , drop = FALSE]
}

tren_beranda <- function(df, periode, satuan) {
  awal <- lubridate::floor_date(periode, satuan, week_start = 1)
  kalender <- tibble::tibble(periode = seq(awal[1], awal[2], by = satuan))
  ringkasan <- df |>
    dplyr::mutate(periode = lubridate::floor_date(tanggal, satuan, week_start = 1)) |>
    agregasi("periode", "total") |>
    dplyr::select(periode, total, rata_rata, pengamatan, hari_diamati)

  # Periode yang kosong tetap NA agar grafik memiliki celah.
  dplyr::left_join(kalender, ringkasan, by = "periode")
}

peringkat_stasiun <- function(df) {
  df[nzchar(df$stasiun), , drop = FALSE] |>
    agregasi("stasiun", "total") |>
    dplyr::arrange(dplyr::desc(total), stasiun) |>
    utils::head(5)
}

kalender_beranda <- function(df, bulan, periode) {
  akhir <- seq(bulan, by = "month", length.out = 2)[2] - 1
  harian <- tren_beranda(df, c(bulan, akhir), "day")
  harian$dalam_cakupan <- harian$periode >= periode[1] & harian$periode <= periode[2]
  puncak <- max(c(0, harian$total[harian$dalam_cakupan]), na.rm = TRUE)
  harian$tingkat <- integer(nrow(harian))
  positif <- harian$dalam_cakupan & !is.na(harian$total) & harian$total > 0
  if (puncak > 0) harian$tingkat[positif] <- ceiling(4 * harian$total[positif] / puncak)
  harian
}

kualitas_beranda <- function(info) {
  c(diperiksa = info$n_baris, valid = info$valid, dikeluarkan = info$n_baris - info$valid)
}



buat_laporan_beranda_pdf <- function(
    path, data, nama_dataset, periode, stasiun,
    interval, metrik, bulan, info, issues
) {
  # ==========================================================
  # PENGATURAN DASAR
  # ==========================================================

  grDevices::pdf(
    file = path,
    width = 11.7,
    height = 8.3,
    onefile = TRUE,
    useDingbats = FALSE
  )

  on.exit(grDevices::dev.off(), add = TRUE)

  warna <- list(
    utama = "#5B4BE8",
    utama_muda = "#EEEAFE",
    aksen = "#F28A2E",
    latar = "#F5F6FC",
    putih = "#FFFFFF",
    teks = "#24243D",
    abu = "#77788F",
    garis = "#E8E8F0",
    hijau = "#159B72",
    merah = "#D94B63"
  )

  # ==========================================================
  # KOMPONEN TAMPILAN
  # ==========================================================

  teks <- function(x, y, label, ukuran = 10,
                   warna_teks = warna$teks,
                   tebal = FALSE, just = "left",
                   rotasi = 0) {
    grid::grid.text(
      label,
      x = x, y = y,
      just = just,
      rot = rotasi,
      gp = grid::gpar(
        fontsize = ukuran,
        col = warna_teks,
        fontface = if (tebal) "bold" else "plain",
        fontfamily = "sans"
      )
    )
  }

  kartu <- function(x, y, w, h,
                    isi = warna$putih,
                    garis = NA) {
    grid::grid.roundrect(
      x = x, y = y,
      width = w, height = h,
      r = grid::unit(0.12, "in"),
      gp = grid::gpar(
        fill = isi,
        col = garis,
        lwd = 0.8
      )
    )
  }

  halaman <- function(judul, subjudul, nomor) {
    grid::grid.newpage()

    grid::grid.rect(
      gp = grid::gpar(fill = warna$latar, col = NA)
    )

    teks(
      0.055, 0.95,
      "RAILWAY STATISTICS LAB",
      9, warna$utama, TRUE
    )

    teks(
      0.945, 0.95,
      paste("LAPORAN ANALISIS  /  2026"),
      8, warna$abu, FALSE, "right"
    )

    grid::grid.lines(
      x = grid::unit(c(0.055, 0.945), "npc"),
      y = grid::unit(c(0.915, 0.915), "npc"),
      gp = grid::gpar(col = warna$garis, lwd = 1)
    )

    teks(0.055, 0.865, judul, 20, warna$teks, TRUE)
    teks(0.055, 0.815, subjudul, 9, warna$abu)

    grid::grid.lines(
      x = grid::unit(c(0.055, 0.945), "npc"),
      y = grid::unit(c(0.055, 0.055), "npc"),
      gp = grid::gpar(col = warna$garis, lwd = 1)
    )

    teks(
      0.055, 0.032,
      "Railway Statistics Lab | Laporan Beranda",
      7.5, warna$abu
    )

    teks(
      0.945, 0.032,
      paste("Halaman", nomor, "dari 5"),
      7.5, warna$abu, FALSE, "right"
    )
  }

  format_periode <- paste(
    format(periode[1], "%d/%m/%Y"),
    "–",
    format(periode[2], "%d/%m/%Y")
  )

  bulan_id <- function(tanggal) {
    nama <- c(
      "Januari", "Februari", "Maret", "April",
      "Mei", "Juni", "Juli", "Agustus",
      "September", "Oktober", "November", "Desember"
    )

    paste(
      nama[as.integer(format(tanggal, "%m"))],
      format(tanggal, "%Y")
    )
  }

  lokasi <- if (nzchar(stasiun)) stasiun else "Semua stasiun"

  total <- sum(data$jumlah_penumpang, na.rm = TRUE)
  rata <- mean(data$jumlah_penumpang, na.rm = TRUE)
  jumlah_hari <- dplyr::n_distinct(data$tanggal)
  jumlah_pengamatan <- nrow(data)

  tab_jam <- agregasi(data, "jam", "mean")
  tab_jenis <- agregasi(data, "jenis_hari", "mean")

  # Grafik batang sederhana menggunakan grid
  grafik_batang <- function(x, y, w, h, nilai, label,
                            judul, warna_batang = NULL) {
    kartu(x + w / 2, y + h / 2, w, h)

    teks(x + 0.025, y + h - 0.045, judul,
         10, warna$teks, TRUE)

    if (length(nilai) == 0 || all(!is.finite(nilai))) {
      teks(x + w / 2, y + h / 2,
           "Tidak ada data untuk ditampilkan",
           9, warna$abu, FALSE, "center")
      return(invisible(NULL))
    }

    nilai[!is.finite(nilai)] <- 0
    maksimum <- max(nilai, 0)

    if (is.null(warna_batang)) {
      warna_batang <- rep(warna$utama, length(nilai))
    }

    kiri <- x + 0.055
    kanan <- x + w - 0.025
    bawah <- y + 0.105
    atas <- y + h - 0.105

    tinggi <- atas - bawah
    lebar <- kanan - kiri

    grid::grid.lines(
      x = grid::unit(c(kiri, kanan), "npc"),
      y = grid::unit(c(bawah, bawah), "npc"),
      gp = grid::gpar(col = warna$garis)
    )

    if (maksimum <= 0) {
      teks(x + w / 2, y + h / 2,
           "Nilai belum tersedia",
           9, warna$abu, FALSE, "center")
      return(invisible(NULL))
    }

    jarak <- lebar / length(nilai)
    lebar_batang <- min(0.055, jarak * 0.62)

    for (i in seq_along(nilai)) {
      tinggi_batang <- (nilai[i] / maksimum) * tinggi * 0.88
      posisi_x <- kiri + (i - 0.5) * jarak

      grid::grid.roundrect(
        x = grid::unit(posisi_x, "npc"),
        y = grid::unit(bawah + tinggi_batang / 2, "npc"),
        width = grid::unit(lebar_batang, "npc"),
        height = grid::unit(max(tinggi_batang, 0.002), "npc"),
        r = grid::unit(0.035, "in"),
        gp = grid::gpar(
          fill = warna_batang[i],
          col = NA
        )
      )

      if (length(nilai) <= 12 || i %% 2 == 1) {
        teks(
          posisi_x, bawah - 0.035,
          as.character(label[i]),
          7, warna$abu, FALSE, "center"
        )
      }
    }
  }

  # ==========================================================
  # HALAMAN 1: RINGKASAN LAPORAN
  # ==========================================================

  halaman(
    "Ringkasan laporan",
    paste("Dataset:", nama_dataset),
    1
  )

  # Kartu informasi dataset
  kartu(0.28, 0.675, 0.45, 0.20)
  teks(0.075, 0.735, "CAKUPAN LAPORAN",
       8, warna$abu, TRUE)
  teks(0.075, 0.685, format_periode,
       13, warna$teks, TRUE)
  teks(0.075, 0.635,
       paste(lokasi, "|", fmt_id(jumlah_pengamatan, 0),
             "pengamatan"),
       8.5, warna$abu)

  # Kartu sorotan
  kartu(0.75, 0.675, 0.45, 0.20)
  teks(0.535, 0.735, "SOROTAN DATA",
       8, warna$abu, TRUE)

  if (nrow(tab_jam) > 0) {
    jam_tertinggi <- tab_jam[
      tab_jam$nilai == max(tab_jam$nilai, na.rm = TRUE), ,
      drop = FALSE
    ]

    teks(
      0.535, 0.690,
      paste(
        "Jam tersibuk:",
        paste(sprintf("%02d:00", jam_tertinggi$jam),
              collapse = ", ")
      ),
      9, warna$teks, TRUE
    )

    teks(
      0.535, 0.650,
      paste("Rata-rata:", fmt_id(jam_tertinggi$nilai[1])),
      8, warna$abu
    )
  }

  if (nrow(tab_jenis) > 0) {
    jenis_tertinggi <- tab_jenis[
      tab_jenis$nilai == max(tab_jenis$nilai, na.rm = TRUE), ,
      drop = FALSE
    ]

    teks(
      0.535, 0.610,
      paste(
        "Jenis hari tertinggi:",
        paste(jenis_tertinggi$jenis_hari, collapse = ", ")
      ),
      8.5, warna$teks, TRUE
    )
  }


  # ==========================================================
  # EMPAT INDIKATOR
  # ==========================================================

  teks(0.055, 0.505, "Indikator utama",
       12, warna$teks, TRUE)

  nilai_kpi <- list(
    list("TOTAL PENUMPANG", fmt_id(total), warna$utama),
    list("RATA-RATA PENGAMATAN", fmt_id(rata), warna$aksen),
    list("HARI TERCAKUP", fmt_id(jumlah_hari, 0), warna$hijau),
    list("JUMLAH PENGAMATAN", fmt_id(jumlah_pengamatan, 0), warna$utama)
  )

  posisi_kpi <- c(0.17, 0.39, 0.61, 0.83)

  for (i in seq_along(nilai_kpi)) {
    x <- posisi_kpi[i]

    # Kartu indikator
    kartu(x, 0.345, 0.19, 0.23)

    # Aksen horizontal di bagian atas kartu
    grid::grid.roundrect(
      x = grid::unit(x - 0.055, "npc"),
      y = grid::unit(0.435, "npc"),
      width = grid::unit(0.075, "npc"),
      height = grid::unit(0.007, "npc"),
      r = grid::unit(0.03, "in"),
      gp = grid::gpar(
        fill = nilai_kpi[[i]][[3]],
        col = NA
      )
    )

    # Label indikator
    teks(
      x - 0.07, 0.385,
      nilai_kpi[[i]][[1]],
      7, warna$abu, TRUE
    )

    # Nilai indikator
    teks(
      x - 0.07, 0.325,
      nilai_kpi[[i]][[2]],
      15, warna$teks, TRUE
    )
  }

  # ==========================================================
  # HALAMAN 2: POLA PENUMPANG
  # ==========================================================

  halaman(
    "Pola jumlah penumpang",
    "Perbandingan rata-rata jumlah penumpang berdasarkan jam dan jenis hari.",
    2
  )

  if (nrow(tab_jam) > 0) {
    warna_jam <- ifelse(
      tab_jam$nilai == max(tab_jam$nilai, na.rm = TRUE),
      warna$aksen, warna$utama
    )
  } else {
    warna_jam <- NULL
  }

  if (nrow(tab_jenis) > 0) {
    warna_jenis <- ifelse(
      tab_jenis$nilai == max(tab_jenis$nilai, na.rm = TRUE),
      warna$aksen, warna$utama
    )
  } else {
    warna_jenis <- NULL
  }

  grafik_batang(
    0.055, 0.20, 0.43, 0.54,
    tab_jam$nilai,
    sprintf("%02d:00", tab_jam$jam),
    "Rata-rata menurut jam",
    warna_jam
  )

  grafik_batang(
    0.515, 0.20, 0.43, 0.54,
    tab_jenis$nilai,
    tab_jenis$jenis_hari,
    "Rata-rata menurut jenis hari",
    warna_jenis
  )

  # Keterangan
  kartu(0.50, 0.115, 0.89, 0.09)
  teks(
    0.085, 0.12,
    "Warna oranye menandai kategori dengan rata-rata penumpang tertinggi.",
    8, warna$abu
  )

  # ==========================================================
  # HALAMAN 3: TREN PENUMPANG
  # ==========================================================

  satuan_label <- switch(
    interval,
    day = "Harian",
    week = "Mingguan",
    month = "Bulanan",
    "Harian"
  )

  metrik_label <- if (metrik == "total") {
    "Total penumpang"
  } else {
    "Rata-rata per pengamatan"
  }

  halaman(
    "Tren penumpang",
    paste("Interval:", satuan_label, "| Ukuran:", metrik_label),
    3
  )

  tren <- tren_beranda(data, periode, interval)
  tren$nilai <- tren[[metrik]]

  kartu(0.50, 0.47, 0.89, 0.59)

  nilai_valid <- tren$nilai[is.finite(tren$nilai)]

  if (length(nilai_valid) > 0) {
    teks(0.085, 0.715, "PERUBAHAN MENURUT PERIODE",
         9, warna$teks, TRUE)

    x_nilai <- as.numeric(tren$periode)
    y_nilai <- tren$nilai

    valid <- is.finite(x_nilai) & is.finite(y_nilai)
    x_nilai <- x_nilai[valid]
    y_nilai <- y_nilai[valid]

    if (length(y_nilai) > 0) {
      x_min <- min(x_nilai)
      x_max <- max(x_nilai)
      y_min <- min(0, y_nilai)
      y_max <- max(y_nilai) * 1.15

      if (x_min == x_max) x_max <- x_min + 1
      if (y_max <= y_min) y_max <- y_min + 1

      x_plot <- 0.11
      x_akhir <- 0.91
      y_plot <- 0.27
      y_akhir <- 0.64

      # Garis horizontal
      for (i in 0:4) {
        yy <- y_plot + (y_akhir - y_plot) * i / 4

        grid::grid.lines(
          x = grid::unit(c(x_plot, x_akhir), "npc"),
          y = grid::unit(c(yy, yy), "npc"),
          gp = grid::gpar(col = warna$garis, lty = 1)
        )

        teks(
          0.09, yy,
          fmt_id(y_min + (y_max - y_min) * i / 4, 0),
          7, warna$abu, FALSE, "right"
        )
      }

      px <- x_plot +
        (x_nilai - x_min) / (x_max - x_min) *
        (x_akhir - x_plot)

      py <- y_plot +
        (y_nilai - y_min) / (y_max - y_min) *
        (y_akhir - y_plot)

      if (length(px) > 1) {
        grid::grid.lines(
          x = grid::unit(px, "npc"),
          y = grid::unit(py, "npc"),
          gp = grid::gpar(
            col = warna$utama,
            lwd = 2.5,
            lineend = "round"
          )
        )
      }

      grid::grid.points(
        x = grid::unit(px, "npc"),
        y = grid::unit(py, "npc"),
        pch = 21,
        size = grid::unit(0.10, "in"),
        gp = grid::gpar(
          col = warna$putih,
          fill = warna$utama,
          lwd = 1.5
        )
      )

      posisi <- unique(round(seq(
        1, length(px),
        length.out = min(7, length(px))
      )))

      for (i in posisi) {
        teks(
          px[i], 0.225,
          format(tren$periode[valid][i], "%d/%m/%y"),
          6.5, warna$abu, FALSE, "center"
        )
      }
    }
  } else {
    teks(0.50, 0.47, "Tidak ada data tren untuk ditampilkan",
         10, warna$abu, FALSE, "center")
  }

  if (length(nilai_valid) > 0) {
    kartu(0.28, 0.135, 0.43, 0.105)
    kartu(0.73, 0.135, 0.43, 0.105)

    teks(0.085, 0.155, "NILAI TERTINGGI",
         7, warna$abu, TRUE)
    teks(0.085, 0.115, fmt_id(max(nilai_valid)),
         12, warna$utama, TRUE)

    teks(0.535, 0.155, "NILAI TERENDAH",
         7, warna$abu, TRUE)
    teks(0.535, 0.115, fmt_id(min(nilai_valid)),
         12, warna$teks, TRUE)
  }

  # ==========================================================
  # HALAMAN 4: KALENDER VOLUME HARIAN
  # ==========================================================

  halaman(
    "Kalender volume harian",
    paste("Distribusi volume penumpang pada", bulan_id(bulan)),
    4
  )

  akhir_bulan <- seq(
    bulan, by = "month", length.out = 2
  )[2] - 1

  data_bulan <- data[
    data$tanggal >= bulan &
      data$tanggal <= akhir_bulan,
    , drop = FALSE
  ]

  kalender <- kalender_beranda(data_bulan, bulan, periode)

  nama_hari <- c(
    "Senin", "Selasa", "Rabu", "Kamis",
    "Jumat", "Sabtu", "Minggu"
  )

  kartu(0.50, 0.46, 0.66, 0.63)

  x_awal <- 0.225
  y_awal <- 0.705
  jarak_x <- 0.092
  jarak_y <- 0.082

  for (j in seq_along(nama_hari)) {
    teks(
      x_awal + (j - 1) * jarak_x,
      y_awal,
      nama_hari[j],
      7.5, warna$abu, TRUE, "center"
    )
  }

  warna_tingkat <- c(
    "#EEEAFE", "#D9D3FF", "#B9AEFF",
    "#9181F5", warna$utama
  )

  tanggal_awal <- as.integer(format(bulan, "%u"))

  for (i in seq_len(nrow(kalender))) {
    tanggal <- kalender$periode[i]
    hari <- as.integer(format(tanggal, "%u"))
    angka <- as.integer(format(tanggal, "%d"))

    minggu <- floor((angka + tanggal_awal - 2) / 7) + 1

    x <- x_awal + (hari - 1) * jarak_x
    y <- y_awal - 0.075 - (minggu - 1) * jarak_y

    if (!kalender$dalam_cakupan[i]) {
      warna_sel <- "#F0F0F4"
      warna_angka <- "#B7B7C5"
    } else if (is.na(kalender$total[i])) {
      warna_sel <- "#E8E9EF"
      warna_angka <- warna$abu
    } else {
      warna_sel <- warna_tingkat[
        max(1, min(5, kalender$tingkat[i] + 1))
      ]
      warna_angka <- if (kalender$tingkat[i] >= 3) {
        warna$putih
      } else {
        warna$teks
      }
    }

    grid::grid.roundrect(
      x = grid::unit(x, "npc"),
      y = grid::unit(y, "npc"),
      width = grid::unit(0.068, "npc"),
      height = grid::unit(0.062, "npc"),
      r = grid::unit(0.06, "in"),
      gp = grid::gpar(fill = warna_sel, col = NA)
    )

    teks(x, y, sprintf("%02d", angka),
         8, warna_angka, TRUE, "center")
  }

  # Legenda kalender
  teks(0.20, 0.135, "Tingkat volume:",
       8, warna$teks, TRUE)

  label_legenda <- c("Rendah", "Sedang", "Tinggi")

  warna_legenda <- c(
    warna_tingkat[2],
    warna_tingkat[3],
    warna_tingkat[5]
  )

  for (i in seq_along(label_legenda)) {
    x <- 0.37 + (i - 1) * 0.20

    grid::grid.roundrect(
      x = grid::unit(x, "npc"),
      y = grid::unit(0.135, "npc"),
      width = grid::unit(0.025, "npc"),
      height = grid::unit(0.025, "npc"),
      r = grid::unit(0.03, "in"),
      gp = grid::gpar(fill = warna_legenda[i], col = NA)
    )

    teks(x + 0.025, 0.135, label_legenda[i],
         7.5, warna$abu)
  }

  teks(
    0.20, 0.095,
    "Hari di luar cakupan ditampilkan dengan warna abu-abu.",
    7.5, warna$abu
  )

  # ==========================================================
  # HALAMAN 5: STASIUN DAN KUALITAS DATA
  # ==========================================================

  halaman(
    "Ringkasan stasiun dan kualitas data",
    "Informasi berdasarkan dataset dan cakupan laporan.",
    5
  )

  # Panel kiri: stasiun
  kartu(0.28, 0.47, 0.45, 0.59)

  teks(0.075, 0.715, "RINGKASAN STASIUN",
       10, warna$teks, TRUE)

  if (!any(nzchar(data$stasiun))) {
    teks(0.075, 0.60,
         "Tidak ada informasi nama stasiun.",
         9, warna$abu)
  } else if (nzchar(stasiun)) {
    teks(0.075, 0.64, "Stasiun terpilih",
         8, warna$abu)
    teks(0.075, 0.59, stasiun,
         13, warna$utama, TRUE)

    teks(0.075, 0.49, "Total penumpang",
         8, warna$abu)
    teks(0.075, 0.44, fmt_id(total),
         12, warna$teks, TRUE)

    teks(0.075, 0.34, "Hari tercakup",
         8, warna$abu)
    teks(0.075, 0.29, fmt_id(jumlah_hari, 0),
         12, warna$teks, TRUE)
  } else {
    tab_stasiun <- peringkat_stasiun(data)

    teks(0.075, 0.665,
         "Lima stasiun dengan total tertinggi",
         8, warna$abu)

    teks(0.075, 0.59, "Stasiun",
         7.5, warna$abu, TRUE)
    teks(0.36, 0.59, "Total penumpang",
         7.5, warna$abu, TRUE)
    teks(0.46, 0.59, "Hari",
         7.5, warna$abu, TRUE)

    if (nrow(tab_stasiun) > 0) {
      for (i in seq_len(nrow(tab_stasiun))) {
        y <- 0.52 - (i - 1) * 0.065

        if (i %% 2 == 0) {
          grid::grid.roundrect(
            x = grid::unit(0.28, "npc"),
            y = grid::unit(y, "npc"),
            width = grid::unit(0.39, "npc"),
            height = grid::unit(0.052, "npc"),
            r = grid::unit(0.03, "in"),
            gp = grid::gpar(fill = "#F7F7FC", col = NA)
          )
        }

        teks(0.075, y, tab_stasiun$stasiun[i],
             7.5, warna$teks)
        teks(0.36, y, fmt_id(tab_stasiun$total[i]),
             7.5, warna$teks)
        teks(0.46, y, fmt_id(tab_stasiun$hari_diamati[i], 0),
             7.5, warna$teks)
      }
    }
  }

  # Panel kanan: kualitas data
  kartu(0.75, 0.47, 0.45, 0.59)

  teks(0.535, 0.715, "KUALITAS DATA",
       10, warna$teks, TRUE)

  if (!is.null(info)) {
    nilai_kualitas <- kualitas_beranda(info)

    label_kualitas <- c(
      "Baris diperiksa",
      "Baris valid",
      "Baris dikeluarkan"
    )

    nama_kualitas <- c(
      "diperiksa", "valid", "dikeluarkan"
    )

    warna_kualitas <- c(
      warna$utama, warna$hijau, warna$aksen
    )

    for (i in seq_along(nama_kualitas)) {
      y <- 0.62 - (i - 1) * 0.12

      grid::grid.roundrect(
        x = grid::unit(0.56, "npc"),
        y = grid::unit(y, "npc"),
        width = grid::unit(0.025, "npc"),
        height = grid::unit(0.065, "npc"),
        r = grid::unit(0.03, "in"),
        gp = grid::gpar(fill = warna_kualitas[i], col = NA)
      )

      teks(0.59, y, label_kualitas[i],
           8, warna$abu)

      teks(
        0.92, y,
        fmt_id(nilai_kualitas[[nama_kualitas[i]]], 0),
        9, warna$teks, TRUE, "right"
      )
    }
  }

  # Catatan pemeriksaan
  pesan_isu <- character(0)

  if (length(issues) > 0) {
    pesan_isu <- vapply(
      issues,
      function(x) {
        if (is.list(x) && !is.null(x$pesan)) {
          as.character(x$pesan)[1]
        } else if (is.character(x)) {
          as.character(x)[1]
        } else {
          ""
        }
      },
      character(1)
    )

    pesan_isu <- pesan_isu[nzchar(pesan_isu)]
  }

  if (length(pesan_isu) > 0) {
    teks(0.535, 0.34, "CATATAN PEMERIKSAAN",
         8, warna$teks, TRUE)

    for (i in seq_len(min(4, length(pesan_isu)))) {
      teks(
        0.55, 0.285 - (i - 1) * 0.045,
        paste0("• ", pesan_isu[i]),
        7, warna$abu
      )
    }
  } else {
    teks(0.535, 0.34, "CATATAN PEMERIKSAAN",
         8, warna$teks, TRUE)

    teks(0.535, 0.285,
         "Tidak ada catatan pemeriksaan.",
         8, warna$hijau)
  }

  invisible(NULL)
}
