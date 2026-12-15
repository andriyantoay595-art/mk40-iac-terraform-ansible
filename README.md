# Laporan Praktikum Lab 6 - IaC dengan Terraform dan Ansible

## 1. Identitas Praktikan
- Nama & NIM: [isi]
- Repositori: https://github.com/<username>/mk40-iac-terraform-ansible
- Provider: Opsi 3, Terraform Docker (lokal)
- Total waktu re-provisioning (destroy -> live): [isi hasil pengukuran]

## 2. Analisis Konseptual
### 2.1 Pemisahan tanggung jawab Terraform vs Ansible
Terraform mengelola siklus hidup infrastruktur (jaringan, image, volume, kontainer server) dan mencatatnya di state,
sehingga tahu apa yang harus dibuat, diubah, atau dihapus. Ansible mengatur isi sistem operasi
(paket, user, layanan) lewat SSH tanpa agen. Skrip Bash bersifat imperatif: kita harus menulis sendiri
pengecekan kondisi, penanganan urutan, dan pembersihan resource.

### 2.2 State management
terraform.tfstate memetakan resource di kode ke ID nyata di cloud. Jika hilang, Terraform tidak lagi
mengenali resource yang ada: apply bisa membuat duplikat atau gagal, destroy tidak menghapus apa pun,
dan pemulihan harus lewat `terraform import`. Jika diedit manual, pemetaan bisa rusak atau tidak sinkron.
State juga dapat berisi data sensitif, sehingga tidak boleh di-commit.

### 2.3 Idempotency
Modul Ansible memeriksa kondisi saat ini sebelum bertindak: `apt` mengecek paket terpasang, `user`
membandingkan atribut akun, `ufw` mengecek aturan yang ada, `lineinfile` mengecek apakah baris sudah
sesuai. Jika sudah sesuai, hasilnya `ok`, bukan `changed`, dan handler tidak dipanggil. Untuk `command`,
dipakai `creates`, `when`, atau `changed_when` agar tetap idempoten.

Catatan keamanan: port yang dipublikasikan Docker melewati aturan UFW, sehingga pembatasan dari luar
pada lab ini bergantung pada pemetaan port di Terraform (hanya 127.0.0.1).

## 3. Bukti Screenshot
![SC-01](docs/screenshots/sc01-tahap1-terraform-plan-apply.png)
![SC-02](docs/screenshots/sc02-tahap2-cloud-vm-state.png)
![SC-03](docs/screenshots/sc03-tahap4-ansible-idempotency.png)
![SC-04](docs/screenshots/sc04-tahap4-verify-server-nonroot.png)
![SC-05](docs/screenshots/sc05-tahap5-destroy-reprovision.png)
![SC-06](docs/screenshots/sc06-tahap6-mandiri-ssh-hardening.png)

## 4. Logbook Verifikasi
| Kode | Skenario | Indikator | Status |
|---|---|---|---|
| IAC-01 | Provisi via terraform apply | Resource tercipta tanpa UI | [PASS/FAIL] |
| IAC-02 | State dan status VM | state list valid, IP aktif | [PASS/FAIL] |
| IAC-03 | Idempotency | Run ke-2 changed=0, failed=0 | [PASS/FAIL] |
| IAC-04 | Non-root, Docker, UFW | devops_ops di grup docker, UFW 22 & 8080 | [PASS/FAIL] |
| IAC-05 | Destroy dan re-provision | Bersih lalu terbangun identik | [PASS/FAIL] |
| IAC-06 | Custom API dan SSH hardening | PermitRootLogin no, /api/incidents 200 | [PASS/FAIL] |
