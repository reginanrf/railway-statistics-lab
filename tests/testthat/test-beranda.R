source(testthat::test_path("../../R/fct_statistik.R"))
source(testthat::test_path("../../R/fct_beranda.R"))

data_beranda <- tibble::tibble(
  tanggal = as.Date(c("2026-10-04", "2026-10-04", "2026-10-04", "2026-10-06", "2026-10-12")),
  stasiun = c("Gambir", "Gambir", "Bandung", "Gambir", ""),
  jumlah_penumpang = c(5, 11, 8, 0, 12)
)

test_that("cakupan Beranda menyaring tanggal dan stasiun bersama", {
  periode <- as.Date(c("2026-10-04", "2026-10-06"))
  expect_equal(filter_beranda(data_beranda, periode, "Gambir")$jumlah_penumpang, c(5, 11, 0))
  expect_equal(nrow(filter_beranda(data_beranda, periode)), 4)
  expect_equal(nrow(filter_beranda(data_beranda, periode, "Bogor")), 0)
})

test_that("tren menjaga periode kosong, nol yang tercatat, dan penyebut rata-rata", {
  periode <- as.Date(c("2026-10-04", "2026-10-06"))
  df <- filter_beranda(data_beranda, periode, "Gambir")
  harian <- tren_beranda(df, periode, "day")
  expect_equal(harian$total, c(16, NA, 0))
  expect_equal(harian$rata_rata, c(8, NA, 0))
  expect_equal(harian$pengamatan, c(2L, NA_integer_, 1L))
  mingguan <- tren_beranda(df, periode, "week")
  expect_equal(mingguan$periode, as.Date(c("2026-09-28", "2026-10-05")))
  expect_equal(mingguan$total, c(16, 0))
  bulanan <- tren_beranda(df, periode, "month")
  expect_equal(bulanan$periode, as.Date("2026-10-01"))
  expect_equal(bulanan$rata_rata, 16 / 3)
  expect_equal(bulanan$hari_diamati, 2L)
})

test_that("peringkat melewati nama stasiun kosong dan mencatat cakupan", {
  tab <- peringkat_stasiun(data_beranda)
  expect_equal(tab$stasiun, c("Gambir", "Bandung"))
  expect_equal(tab$total, c(16, 8))
  expect_equal(tab$hari_diamati, c(2L, 1L))
})

test_that("angka kualitas dihitung dari seluruh hasil impor", {
  expect_equal(kualitas_beranda(list(n_baris = 10L, valid = 7L)),
               c(diperiksa = 10L, valid = 7L, dikeluarkan = 3L))
})
