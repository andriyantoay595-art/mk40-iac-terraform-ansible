cat > README.md <<'EOF'
# Laporan Praktikum Modul 5 (Pertemuan 11): Lab 6 Infrastructure as Code

## 1. IDENTITAS PRAKTIKAN & ARSITEKTUR IaC

- Nama Lengkap & NIM Praktikan : Arefcy Theneven Saban, 42430002
- Tautan Repositori GitHub IaC : https://github.com/andriyantoay595-art/mk40-iac-terraform-ansible
- Provider yang Digunakan : Opsi 3 (Alternatif Lokal), Terraform Docker Provider (kreuzwerker/docker) dengan server target berupa kontainer Ubuntu 24.04 di Docker Desktop (WSL2)
- Total Waktu Re-Provisioning (Destroy → Live) : 2 menit 31 detik (terraform apply + ansible-playbook, termasuk jeda tunggu 15 detik)

Catatan: Opsi 1 (OCI) membutuhkan kartu kredit/debit untuk verifikasi akun, dan kredit DigitalOcean lewat GitHub Student Pack sudah berakhir pada 2026. Karena itu dipakai Opsi 3 yang gratis dan berjalan offline di laptop.

Arsitektur: Terraform membuat 6 resource (jaringan Docker, image server, 2 volume, kontainer server, dan berkas inventory Ansible). Server hanya membuka port SSH (2222 ke 22) dan aplikasi (8080) pada 127.0.0.1. Ansible lalu masuk lewat SSH untuk membuat user non-root, mengaktifkan UFW, memasang Docker Engine, menjalankan kontainer campus-helpdesk-api (Go, multi-stage build), dan melakukan SSH hardening.

## 2. ANALISIS KONSEPTUAL INFRASTRUCTURE AS CODE

### 2.1 Pemisahan Tanggung Jawab Terraform vs. Ansible

Terraform bertugas pada lapisan infrastruktur (Day-0): membuat jaringan, server, dan aturan akses melalui API penyedia, lalu mencatat hasilnya dalam state. Ansible bertugas pada lapisan konfigurasi (Day-1): mengatur isi sistem operasi di dalam server tersebut seperti paket, user, firewall, dan layanan, melalui SSH tanpa agen.

Keduanya dipakai bersama karena masing-masing dirancang untuk satu jenis masalah. Terraform tahu apa yang sudah ada, apa yang harus ditambah, diubah, atau dihapus, termasuk urutan dependensinya. Skrip Bash bersifat imperatif: setiap langkah dieksekusi berurutan tanpa memeriksa kondisi saat ini, sehingga dijalankan ulang bisa gagal atau membuat sumber daya ganda. Skrip juga tidak punya state, tidak ada pratinjau perubahan (plan), dan tidak bisa menghapus semua resource dengan rapi. Alur Terraform menghasilkan IP atau alamat server yang langsung dipakai Ansible lewat inventory yang dibangkitkan otomatis, sehingga seluruh proses dari server kosong sampai aplikasi hidup bisa diulang tanpa langkah manual.

### 2.2 Mekanisme State Management (terraform.tfstate)

Berkas terraform.tfstate memetakan resource yang ditulis di berkas .tf ke objek nyata (ID kontainer, jaringan, volume). Saat terraform plan, Terraform membandingkan kode, state, dan kondisi nyata untuk menentukan perubahan yang diperlukan.

Jika state hilang, Terraform menganggap belum ada resource yang dikelola. Akibatnya apply dapat membuat resource duplikat atau bentrok (misalnya nama kontainer atau port yang sudah dipakai), dan destroy tidak dapat menghapus resource lama sehingga tertinggal tanpa pengelolaan. Pemulihannya harus lewat terraform import atau penghapusan manual. Jika state diedit manual, petanya bisa tidak sesuai kenyataan sehingga plan menjadi salah, resource dapat terhapus atau dibuat ulang tanpa disengaja, dan berkas bisa rusak. Selain itu state dapat memuat data sensitif, sehingga tidak boleh diunggah ke GitHub (sudah dikecualikan lewat .gitignore). Pada tim, state sebaiknya disimpan di backend jarak jauh dengan penguncian.

### 2.3 Pembuktian Idempotency (changed=0)

Modul Ansible bersifat deklaratif: setiap modul memeriksa kondisi saat ini terhadap kondisi yang diminta dan hanya bertindak jika berbeda.

- apt: memeriksa apakah paket sudah terpasang pada status yang diminta. Jika sudah, hasilnya ok.
- user: membandingkan atribut akun (nama, shell, grup) dengan yang ada, dan hanya mengubah bagian yang berbeda.
- ufw: memeriksa aturan dan status firewall yang aktif sebelum menambah aturan atau mengaktifkannya.
- lineinfile: mencari baris yang cocok dengan pola. Jika baris sudah bernilai sesuai, berkas tidak ditulis ulang, sehingga handler Restart SSH Service tidak dipanggil.

Pada tugas yang memakai command (pembuatan swap pada versi cloud) dipakai argumen seperti creates atau when agar tidak dijalankan ulang. Pada eksekusi pertama hasilnya ok=22 changed=18 failed=0, sedangkan eksekusi kedua ok=21 changed=0 failed=0. Selisih satu pada ok disebabkan handler restart SSH yang hanya berjalan ketika konfigurasi berubah. Catatan keamanan: port yang dipublikasikan oleh Docker melewati aturan UFW, sehingga pembatasan akses dari luar pada lab ini bergantung pada pemetaan port di Terraform (hanya 127.0.0.1).

## 3. BUKTI SCREENSHOT & LOGBOOK PENGUJIAN (SC-01 s.d. SC-06)

SC-01: terraform apply

![SC-01](docs/screenshots/sc01-tahap1-terraform-plan-apply.png)

SC-02: state Terraform dan kontainer server di Docker Desktop

![SC-02](docs/screenshots/sc02-tahap2-cloud-vm-state.png)

SC-03: uji idempotency Ansible (eksekusi ke-1 dan ke-2)

![SC-03](docs/screenshots/sc03-tahap4-ansible-idempotency.png)

SC-04: verifikasi server, user non-root, Docker, dan UFW

![SC-04](docs/screenshots/sc04-tahap4-verify-server-nonroot.png)

SC-05: terraform destroy dan re-provisioning

![SC-05](docs/screenshots/sc05-tahap5-destroy-reprovision.png)

SC-06: latihan mandiri, API kustom dan SSH hardening

![SC-06](docs/screenshots/sc06-tahap6-mandiri-ssh-hardening.png)

### Tabel Logbook Verifikasi Pengujian IaC

| Kode Uji | Skenario Pengujian | Bukti Screenshot | Indikator Verifikasi | Status |
|---|---|---|---|---|
| IAC-01 | Provisi server, jaringan, dan akses via terraform apply | sc01-tahap1-terraform-plan-apply.png | 6 resource tercipta otomatis lewat CLI | PASS |
| IAC-02 | Validasi state Terraform dan status server aktif | sc02-tahap2-cloud-vm-state.png | terraform state list valid dan kontainer server berjalan | PASS |
| IAC-03 | Uji idempotency Ansible (eksekusi ke-1 vs ke-2) | sc03-tahap4-ansible-idempotency.png | Eksekusi ke-2 changed=0, failed=0 | PASS |
| IAC-04 | Konfigurasi user non-root, Docker Engine, dan UFW | sc04-tahap4-verify-server-nonroot.png | devops_ops dalam grup docker, UFW aktif port 22 dan 8080 | PASS |
| IAC-05 | Uji siklus terraform destroy dan re-provisioning | sc05-tahap5-destroy-reprovision.png | Infrastruktur bersih saat destroy dan terbangun identik saat apply (2 menit 31 detik) | PASS |
| IAC-06 | Studi kasus mandiri: custom API dan SSH hardening handler | sc06-tahap6-mandiri-ssh-hardening.png | PermitRootLogin no, PasswordAuthentication no, endpoint /api/incidents merespons 200, changed=0 | PASS |
EOF