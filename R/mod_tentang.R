# ==== mod_tentang.R =================================================
# Halaman Tentang. Isi nama & NIM anggota dan sumber dataset sebelum presentasi.

mod_tentang_ui <- function(id) {
  tagList(
    page_header("Tentang", sub = "Tujuan aplikasi, metode, rumus, dan batasan analisis."),
    page_body(
      div(class = "card", h3("Railway Statistics Lab · v0.1"),
          p("Aplikasi untuk mengelola dataset dan menganalisis secara deskriptif pola jumlah penumpang kereta api menurut jam keberangkatan dan jenis hari. Bukan sistem pemesanan tiket, pelacakan langsung, atau sistem operasional KAI."),
          p(strong("Tim Pengambang"), tags$br(),
            "· Aziza Putri Amelia (2407784)", tags$br(),
            "· Regina Nur Fadhilah (2406043)", tags$br(),
            "· Siti Amalia Putri (2406274)"),
          p(strong("Dosen Pembimbing"), tags$br(),
            "· Dr. Muh. Asriadi AM, S.Pd., M.Pd."),
          p(strong("Sumber dataset: "), "BPS dan PT KAI (jumlah penumpang), serta jadwal Commuter Line Jabodetabek dan Bandung Raya. Data contoh lainnya bersifat simulasi."),
          p(strong("Materi statistik: "), "ukuran pemusatan, penyebaran, posisi, distribusi frekuensi, tabulasi silang, perbandingan deskriptif.")),

      div(class = "card", h3("Dataset 2025: Jabodetabek dan Bandung"),
          p("Dibuat dengan menggabungkan data jumlah penumpang dan jadwal keberangkatan pada template tanggal 1 Januari–31 Desember 2025. Sebaran penumpang per tanggal, jam, dan stasiun merupakan estimasi berdasarkan proporsi jadwal keberangkatan, bukan pencatatan aktual."),

          tags$ul(class = "ip",
                  tags$li(strong("Jabodetabek: "), "total penumpang bulanan dari ",
                          tags$a(href = "https://www.bps.go.id/id/statistics-table/2/NzIjMg==/jumlah-penumpang-kereta-api",
                                 target = "_blank", "BPS"),
                          ", jadwal keberangkatan dari ",
                          tags$a(href = "https://github.com/dedewanta/scraping-krl-jabodetabek/blob/master/commuter_line_schedule.csv",
                                 target = "_blank", "GitHub dedewanta"),
                          ". Mencakup 81 stasiun; lintas Bandara tidak diikutkan."),

                  tags$li(strong("Bandung: "), "total tahunan 18.727.224 pengguna Area II Bandung dari ",
                          tags$a(href = "https://www.kci.id/informasi-publik/berita/tumbuh-7-08-persen-kai-commuter-layani-400-juta-pengguna-di-2025-setahun-reaktivasi-stasiun-pondok-rajeg-dorong-ekonomi-masyarakat-lokal",
                                 target = "_blank", "KAI Commuter"),
                          ", rasio hari dari ",
                          tags$a(href = "https://beritabandungraya.com/hadapi-lonjakan-penumpang-nataru-kai-commuter-bandung-optimalkan-layanan-jelang-tahun-baru-2026/",
                                 target = "_blank", "KAI Commuter"),
                          ", jadwal Bandung Raya dari ",
                          tags$a(href = "https://www.commuterline.id/files/download/documents/Commuter%20Line%20Wilayah%202%20Bandung%20-%20Mulai%201%20Februari%202025.pdf",
                                 target = "_blank", "KAI Commuter"),
                          ". Dataset menggunakan 13 stasiun Bandung Raya"),
                  tags$li(strong("Pengolahan: "), "total penumpang dibagi ke setiap tanggal berdasarkan asumsi rasio akhir pekan dan libur terhadap hari kerja (77,5% di Jabodetabek dan 149% di Bandung), dengan hari libur mengacu pada SKB 3 Menteri 2025. Selanjutnya, jumlah penumpang dialokasikan ke jam dan stasiun berdasarkan proporsi keberangkatan pada jadwal.")
          )
      ),
      div(class = "card", h3("Rumus dan metode"),
          tags$ul(class = "ip",
                  tags$li("Mean = Σx / n; Median = nilai tengah terurut; Modus = nilai paling sering."),
                  tags$li("Varians sampel = Σ(x − x̄)² / (n − 1); Standar deviasi = √varians; Range = maks − min."),
                  tags$li("Kuartil/persentil: interpolasi linear (quantile type 7)."),
                  tags$li("Rata-rata kelompok = rata-rata jumlah penumpang per baris pengamatan; persentase = nilai kelompok / total × 100."),
                  tags$li("Jenis hari turunan: Sabtu–Minggu = Akhir pekan, lainnya = Hari kerja. Hari libur hanya jika ada di kolom jenis_hari."),
                  tags$li("Penanda acara melengkapi jenis hari. Pembanding hari acara memakai pengamatan tanpa penanda pada hari dalam pekan, jenis hari, jam, dan stasiun yang sama."),
                  tags$li("Jam sibuk (perbandingan): 06.00–09.59 dan 16.00–19.59; % beda = (A − B) / B × 100."))),
      div(class = "card", h3("Batasan"),
          tags$ul(class = "ip",
                  tags$li("Analisis bersifat deskriptif: ukuran pemusatan, penyebaran, distribusi, dan perbandingan. Tidak ada uji signifikansi, klaim sebab-akibat, maupun prediksi."),
                  tags$li("Dataset yang dianalisis harus memuat jumlah penumpang; data yang hanya berisi jadwal tidak dapat dianalisis."),
                  tags$li("Dataset 2025 adalah hasil pengolahan total penumpang dan jadwal, sehingga hasil analisisnya menggambarkan data tersebut."),
                  tags$li("Pemrosesan berjalan lokal; baris kosong, tidak valid, negatif, dan duplikat dikeluarkan."))))
  )
}

mod_tentang_server <- function(id) moduleServer(id, function(input, output, session) {})
