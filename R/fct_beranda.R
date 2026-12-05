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
