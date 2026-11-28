# zineproject

> Sistem tata letak dan pra-cetak minimalis untuk zine sastra eksperimental berbasis Markdown, Pandoc, dan XeLaTeX.

---

## 1. Tentang Proyek Ini

Repositori ini adalah sistem produksi cetak independen untuk proyek zine sastra fisik berbasis arsip tulisan pribadi **Musnotes**.

Proyek ini adalah sebuah proyek kurasi editorial dan rekayasa tata letak cetak (*print layout*).

### Filosofi Desain

* **Ekonomis & Taktil**: Dioptimalkan untuk cetak hitam-putih (*black & white*) pada kertas *bookpaper* ~57 gsm, format B6 portrait (125 × 176 mm), dengan jilid *perfect binding*.
* **Markdown Murni**: Naskah ditulis menggunakan Markdown standar (kompatibel dengan Zettlr) tanpa polusi kode LaTeX rumit atau *shortcode* web.

---

## 2. Arsitektur Teknis

Alur kerja dirancang agar reproduktif (*reproducible*) dari berkas teks mentah hingga PDF siap cetak:

```text
[ Naskah Markdown ] (Zettlr / Text Editor)
        │
        ▼
   [ Pandoc ] ───► [ Lua Filter: mus-divider.lua ]
        │                       │
        │               (Ubah '---' -> \musdivider)
        ▼                       ▼
  [ XeLaTeX ] ◄─── [ Template B6: templates/zine.tex ]
        │                       │
        │             (Sematkan mus-symbol.pdf)
        ▼
[ PDF Siap Cetak (B6) ] & [ DOCX untuk Editorial Review ]
```

### Mekanisme Pemisah Vektor (`mus-symbol`)
Di situs web Hugoku, simbol pemisah dipanggil via *shortcode* `{{< mus-divider >}}`. Untuk edisi cetak:
1. Naskah tetap menggunakan Markdown standar: `---`.
2. Filter Pandoc Lua (`filters/mus-divider.lua`) mencegat `---` secara otomatis:
   * **Target PDF**: Mengubahnya menjadi pemanggilan makro LaTeX `\musdivider`.
   * **Target DOCX**: Membiarkannya sebagai garis horizontal standar Microsoft Word.
3. Berkas SVG asli (`assets/mus-symbol.svg`) dikonversi sekali saja menjadi PDF vektor murni (`assets/mus-symbol.pdf`) tanpa pikselasi, dengan warna `currentColor` yang dipetakan presisi ke hitam cetak murni.

---

## 3. Struktur Direktori

```text
zineproject/
├── manuscripts/          # Naskah Markdown kurasi siap rilis
│   └── test_divider.md
├── assets/               # Aset visual
│   ├── mus-symbol.svg    # Simbol asli (source of truth)
│   └── mus-symbol.pdf    # Vektor PDF hasil konversi untuk XeLaTeX
├── filters/              # Filter Pandoc
│   └── mus-divider.lua   # Transformasi elemen AST Markdown
├── templates/            # Template tata letak
│   └── zine.tex          # Template B6 XeLaTeX
├── output/               # Hasil kompilasi (PDF & DOCX)
├── sebelum_13_00.md      # Contoh naskah mentah asli
├── build.ps1             # Skrip otomatisasi build satu perintah (PowerShell)
└── README.md
```

---

## 4. Prasyarat & Instalasi

Untuk menjalankan alur kerja ini di lingkungan **Windows**:

### Menggunakan Chocolatey (Rekomendasi):
Buka PowerShell (Run as Administrator):
```powershell
choco install pandoc miktex rsvg-convert -y
```

### Menggunakan Windows Package Manager (`winget`):
```powershell
winget install --id JohnMacFarlane.Pandoc -e
winget install --id ChristianSchenkWitte.MiKTeX -e
```

*(Di Linux/macOS, instalasi setara dapat menggunakan `pandoc`, `texlive-xetex`, dan `librsvg` / `rsvg-convert`).*

---

## 5. Cara Penggunaan

### Membangun Dokumen dengan Skrip Otomatis (`build.ps1`)

Cukup jalankan skrip build di PowerShell:

```powershell
# 1. Bangun naskah bawaan (menghasilkan PDF dan DOCX):
.\build.ps1

# 2. Bangun naskah spesifik menjadi PDF cetak:
.\build.ps1 -Manuscript manuscripts/test_divider.md -Format pdf

# 3. Bangun versi DOCX untuk tinjauan editorial di Microsoft Word:
.\build.ps1 -Manuscript manuscripts/test_divider.md -Format docx
```

### Membangun Manual Menggunakan Baris Perintah Pandoc

Jika ingin menjalankan Pandoc secara langsung:

```powershell
# Ekspor ke PDF B6:
pandoc manuscripts/test_divider.md `
  -o output/buku.pdf `
  --template=templates/zine.tex `
  --lua-filter=filters/mus-divider.lua `
  --pdf-engine=xelatex

# Ekspor ke DOCX:
pandoc manuscripts/test_divider.md `
  -o output/buku.docx `
  --lua-filter=filters/mus-divider.lua
```

---

## 6. Panduan Eksplorasi Tipografi

Salah satu kekuatan utama **XeLaTeX** melalui paket `fontspec` adalah kemampuannya memuat font sistem maupun font lokal dalam folder proyek tanpa memerlukan instalasi global.

### Arah Tipografi Proyek Ini
* **Body Text**: Direkomendasikan *Literata* (dirancang khusus untuk keterbacaan teks panjang yang nyaman) atau *Garamond*.
* **Judul & Elemen Display**: *Cormorant Garamond* (klasik, elegan).

### Cara Menggunakan Font di Mesin Cetak

#### Opsi 1: Menggunakan Font yang Sudah Terpasang di Sistem Windows
Cukup cantumkan parameter `-V mainfont="..."` saat kompilasi:
```powershell
pandoc manuscripts/test_divider.md `
  -o output/test.pdf `
  --template=templates/zine.tex `
  --lua-filter=filters/mus-divider.lua `
  --pdf-engine=xelatex `
  -V mainfont="Garamond"
```

#### Opsi 2: Font Lokal Portabel (Sangat Disarankan untuk Repositori Git)
Agar siapa pun yang mengkloning repositori ini mendapatkan hasil cetak identik tanpa perlu memasang font ke Windows:
1. Buat folder `fonts/` di dalam proyek.
2. Unduh berkas font OpenType/TrueType (misalnya dari Google Fonts: `Literata-Regular.ttf`, `Literata-Italic.ttf`, `CormorantGaramond-Bold.ttf`).
3. Pada [templates/zine.tex](templates/zine.tex), konfigurasikan pemanggilan font lokal:
   ```latex
   \usepackage{fontspec}
   \setmainfont{Literata}[
     Path = fonts/,
     Extension = .ttf,
     UprightFont = *-Regular,
     ItalicFont = *-Italic,
     BoldFont = *-Bold,
     BoldItalicFont = *-BoldItalic
   ]
   ```

### Menyesuaikan Ritme & Skala Simbol Pemisah
Di dalam [templates/zine.tex](templates/zine.tex), Anda dapat mengatur proporsi simbol Mus sesuai selera tata letak:

```latex
\setlength{\musdividertop}{1.6\baselineskip}    % Ruang kosong di atas simbol
\setlength{\musdividerbottom}{1.6\baselineskip} % Ruang kosong di bawah simbol
\setlength{\musdividerheight}{0.42cm}           % Ukuran fisik tinggi simbol pada kertas A5
```

---

## 7. Format Penulisan Naskah

Setiap naskah di dalam direktori `manuscripts/` mengikuti konvensi berikut:

```markdown
---
title: "Sebelum 13.00"
subtitle: "Fragmen Waktu"
---

> _"Sekarang jam berapa?"_

> "Berdasarkan mood dan pencahayaan, sekarang masih pagi."

---

> _"Apakah pemisahnya berada tepat di tengah?"_

> "Tepat di tengah, dengan ruang nafas yang tenang."
```

* **Front matter YAML**: Gunakan pembatas `---` standar.
* **Dialog Bersuara Dua**: Gunakan format kutipan berbalas (`> "..."` dan `> _"..."_`).
* **Pemisah Babak/Adegan**: Cukup ketik `---`.

---

## 8. Lisensi & Hak Cipta

* Naskah sastra dan simbol visual Mus adalah karya berhak cipta milik penulis (**Musnotes**).
* Konfigurasi template (`templates/zine.tex`), filter Lua (`filters/mus-divider.lua`), dan skrip otomatisasi build (`build.ps1`) bebas digunakan dan diadaptasi oleh siapa pun untuk proyek penerbitan zine independen mereka.
