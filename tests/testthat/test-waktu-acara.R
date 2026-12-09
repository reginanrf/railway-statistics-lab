source(testthat::test_path("../../R/fct_data.R"))
source(testthat::test_path("../../R/fct_statistik.R"))

test_that("konser hanya mengubah penanda pada stasiun dan jam terpilih", {
  d <- expand.grid(tanggal = as.Date("2025-01-04") + c(0, 7, 14, 21),
                   jam = 18:20, stasiun = c("A", "B"), stringsAsFactors = FALSE)
  d$hari <- "Sabtu"
  d$jenis_hari <- "Akhir pekan"
  d$kategori_acara <- d$nama_acara <- ""
  d$jumlah_penumpang <- 100
  malam <- as.Date("2025-01-11")
  d <- tandai_acara(d, malam, "A", "Konser", "Musik", 19:20)
  expect_equal(sum(ada_acara(d)), 2)
  d$jumlah_penumpang[ada_acara(d) & d$jam == 20] <- 160
  d <- tandai_acara(d, malam + 7, "A", "Festival", "Seni", 20)
  pilih <- id_kejadian(d[d$nama_acara == "Musik", ])[1]
  hasil <- siapkan_kelompok_acara(d, "Konser", pilih)
  tab <- rincian_volume_acara(hasil)
  expect_equal(tab$Jam, c("20:00", "19:00"))
  expect_equal(tab$Stasiun, c("A", "A"))
  expect_equal(tab$Selisih, c(60, 0))
  expect_equal(tab$`Hari pembanding`, c(2L, 3L))
  expect_equal(tab$`Beda (%)`, c(60, 0))
  expect_equal(sum(ada_acara(tandai_acara(d, malam, "A", "", "", 20))), 2)
  expect_null(tandai_acara(d, malam, "A", "Konser", "", 5))
  expect_equal(nrow(siapkan_kelompok_acara(d[d$tanggal == malam, ])), 0)
})
