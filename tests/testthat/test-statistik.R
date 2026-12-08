# Perhitungan harus sama dengan perhitungan pembanding (manual / Excel).
source(testthat::test_path("../../R/fct_data.R"))
source(testthat::test_path("../../R/fct_statistik.R"))

test_that("statistik deskriptif sesuai pembanding", {
  x <- c(2, 4, 4, 4, 5, 5, 7, 9)   # mean 5, median 4.5, modus 4, var sampel 32/7
  t <- hitung_deskriptif(x)
  nilai <- function(u) t$Nilai[t$Ukuran == u]
  expect_equal(nilai("Mean"), "5")
  expect_equal(nilai("Median"), "4,5")
  expect_equal(nilai("Modus"), "4")
  expect_equal(nilai("Range"), "7")
  expect_equal(nilai("Varians"), "4,57")
})

test_that("validasi dataset mengeluarkan baris bermasalah", {
  raw <- data.frame(
    tanggal = c("2026-11-02", "2026-11-02", "07/11/2026", "2026-11-03", "2026-11-04"),
    jam_keberangkatan = c("07:00", "07:00", "07:00", "08:00", "09:00"),
    jumlah_penumpang = c("150", "150", "90", "-5", ""))
  h <- proses_dataset(raw)
  expect_equal(h$info$kosong, 1)
  expect_equal(h$info$duplikat, 1)
  expect_equal(h$info$valid, 2)
  expect_equal(h$status, "warn")
  expect_equal(h$data$jenis_hari[h$data$tanggal == as.Date("2026-11-07")], "Akhir pekan")
})

test_that("dataset tanpa jumlah_penumpang ditolak", {
  h <- proses_dataset(data.frame(tanggal = "2026-11-02", jam_keberangkatan = "07:00", stasiun = "Bandung"))
  expect_equal(h$status, "bad")
  expect_null(h$data)
})

test_that("kategori acara opsional dan tidak mengubah jenis hari", {
  raw <- data.frame(tanggal = c("2026-10-10", "2026-10-11", "2026-10-12"),
                    jam_keberangkatan = "18:00", jumlah_penumpang = 100)
  expect_false(any(ada_acara(proses_dataset(raw)$data)))
  raw$kategori_acara <- c(" konser ", NA, "")
  raw$nama_acara <- c("", "Acara komunitas", "")
  d <- proses_dataset(raw)$data
  expect_equal(d$kategori_acara, c("Konser", "Lainnya", ""))
  expect_equal(ada_acara(d), c(TRUE, TRUE, FALSE))
  expect_equal(d$jenis_hari, c("Akhir pekan", "Akhir pekan", "Hari kerja"))
})

test_that("penandaan berlaku pada tanggal dan stasiun yang dipilih", {
  raw <- data.frame(tanggal = c(rep("2026-10-10", 3), "2026-10-17"),
                    jam_keberangkatan = c("18:00", "18:00", "19:00", "18:00"),
                    jumlah_penumpang = 100, stasiun = c("Bandung", "Gambir", "Gambir", "Gambir"))
  d <- proses_dataset(raw)$data
  tgl <- as.Date("2026-10-10")
  d <- tandai_acara(d, tgl, "Gambir", "Konser", "Konser A")
  expect_equal(ada_acara(d), c(FALSE, TRUE, TRUE, FALSE))
  expect_equal(tandai_acara(d, tgl, "", "", "")$kategori_acara, rep("", 4))
  expect_null(tandai_acara(d, tgl, "Bogor", "Konser", ""))

  ekspor <- dplyr::rename(d, jam_keberangkatan = jam)
  hasil <- proses_dataset(ekspor)$data
  expect_equal(hasil[c("kategori_acara", "nama_acara")], d[c("kategori_acara", "nama_acara")])
})

test_that("perbandingan acara hanya memakai hari, jam, dan stasiun yang sepadan", {
  raw <- data.frame(tanggal = c("2026-10-10", "2026-10-17", "2026-10-24", "2026-10-11",
                               "2026-10-31", "2026-10-17", "2026-10-10"),
                    jam_keberangkatan = c(rep("18:00", 5), "18:00", "19:00"),
                    jumlah_penumpang = c(200, 100, 300, 900, 800, 700, 600),
                    stasiun = c(rep("Gambir", 5), "Bandung", "Gambir"),
                    jenis_hari = c(rep("Akhir pekan", 4), "Hari libur", "Akhir pekan", "Akhir pekan"),
                    kategori_acara = c("Konser", "", "Festival", "", "", "", "Konser"))
  d <- proses_dataset(raw)$data
  cocok <- siapkan_kelompok(d, "acara", "Konser")
  expect_equal(cocok$jumlah_penumpang, c(200, 100))
  expect_equal(cocok$kelompok, c("Hari acara", "Tanpa penanda acara"))
  expect_null(bandingkan(siapkan_kelompok(d, "acara", "Pameran")))
  expect_match(interpretasi_perbandingan(bandingkan(cocok), "Std. deviasi"), "belum tersedia")
})
