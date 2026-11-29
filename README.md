<div align="center">

<img src="assets/logo.svg" width="240" alt="SkyTool">

A tool for Termux. This repo is still in its early stage.

![Version](https://img.shields.io/badge/Version-v9.6.9-4c1) ![Platform](https://img.shields.io/badge/Platform-Termux-2a6fb0) [![Telegram](https://img.shields.io/badge/Telegram-%40Skypin969-2aabee?logo=telegram&logoColor=white)](https://t.me/Skypin969)

</div>

---

## First step

1. Install the **Termux** and **Termux:API** apps on your phone from **F-Droid** or from the GitHub releases page: [termux-app](https://github.com/termux/termux-app/releases) and [termux-api](https://github.com/termux/termux-api/releases). Use the same source for both apps. Do not use the Play Store versions.
2. Open Termux and run this one command:

```
source <(curl -sS "https://raw.githubusercontent.com/skypin969/skytool/main/setup.sh")
```

The `setup.sh` script will:
- ask for storage permission at the start (tap Allow on the phone screen),
- check the phone architecture (must be aarch64 or arm),
- check that the Termux:API app is installed,
- install the python, git, termux-api and libusb packages,
- install adb and fastboot from termux-adb.

---

## Check the fastboot device

After `setup.sh` finishes:

1. Put the phone you want to check into fastboot mode.
2. Connect that phone to the Termux phone with an OTG cable.
3. Run this command in Termux:

```
fastboot devices
```

If a USB permission prompt appears on the phone screen, tap Allow, then run the command again.

---

## Tool menu

Once `fastboot devices` shows the phone, run this command in Termux to open the menu:

```
source <(curl -sS "https://raw.githubusercontent.com/skypin969/skytool/main/menu.sh")
```

The main menu `menu.sh` opens other scripts from the repo based on the number you choose:
- `1` FLASH ROM FASTBOOT TGZ opens `flash_rom_fastboot.sh`. See the section below.
- `2` FLASH FILE IMG opens `flash_file_img.sh`. It flashes one `.img` file to one partition. See the section below.
- `3` ADB SIDELOAD opens `adb_sideload.sh`. See the section below.
- `4` KIRIM FILE ADB opens `kirim_file_adb.sh`. See the section below.

---

## FLASH ROM FASTBOOT TGZ

Pilih `1` di menu utama. Layar daftar menampilkan dua bagian:

- `[ROM FASTBOOT BELUM DI EKSTRAK]`: file `.tgz`. Pilih nomornya untuk mengekstrak.
- `[ROM FASTBOOT SUDAH DI EKSTRAK]`: folder ROM yang siap di-flash.

1. Pilih ROM dengan nomor, lalu Enter.
2. `Pilih cara flash:` berisi `[ 1 ] [ Flash all ]`, `[ 2 ] [ Flash all + lock bootloader ]`, atau `[ 3 ] [ Flash tanpa hapus data ]`. Pilihan yang tersedia tergantung isi folder ROM.
3. Proses menampilkan `[HAPUS DATA]`, `[FLASH IMAGE]`, dan `[SELESAI]`, dengan log di `~/skytool_flash.log`.
4. `[ 0 ] [ Kembali ]`: kembali ke menu utama.

---

## FLASH FILE IMG

Pilih `2` di menu utama.

1. `[ 1 ] [ Cek fastboot ]`: tekan `1` setelah HP masuk mode fastboot.
2. `[ 1 ] [ boot ]` ... `[ 5 ] [ lainnya ]`: pilih partisi. Tambah `a` atau `b` untuk slot, misalnya `1b`, atau ketik `5super` untuk partisi lain.
3. `[ Partisi Dipilih ]`, `[ Folder ] : Download`, dan `[ File img yang ada ]`: file ditampilkan bernomor (`[ 1 ] [ nama file ]`, `[ 2 ] [ nama file ]`, dan seterusnya). Ketik nomor file, lalu Enter. Ketik `0` untuk kembali.
4. Hasil muncul dengan `[ OK ]` atau `[ !! ]`, lalu log di `~/skytool_flash_img.log`.
5. `[ 1 ] [ Reboot perangkat ]` atau `[ 2 ] [ Reboot recovery ]`, lalu `[ 0 ] [ Kembali ]`.

---

## ADB SIDELOAD

Pilih `3` di menu utama.

1. Di HP target: masuk recovery, lalu pilih `Apply update` → `Apply from ADB`. Sambungkan kabel OTG dari HP target ke HP ini.
2. `[ 1 ] [ Cek ADB Sideload ]`: tekan `1`. Jika muncul popup izin USB, ketuk Izinkan.
3. `[ Perangkat ]` dan `[ File zip yang ada ]` muncul. Ketik nama file zip dari folder Download, lalu Enter.
4. `Mengirim [••••••••••]` bergerak selama pengiriman. Tidak ada persentase.
5. Hasil muncul dengan `[ OK ] Zip terkirim`, lalu catatan untuk HP target.
6. `[ 1 ] [ Kirim zip berikutnya ]` atau `[ 0 ] [ Kembali ]`.

Log adb disimpan di `~/skytool_adb_sideload.log`.

---

## KIRIM FILE ADB

Pilih `4` di menu utama. Dipakai untuk mengirim file dari folder Download HP ini ke HP penerima lewat kabel OTG dengan `adb push`.

1. Di HP penerima: aktifkan USB debugging. Sambungkan kabel OTG dari HP penerima ke HP ini.
2. Tekan `1` lalu Enter untuk mencari HP penerima. Jika HP penerima belum terdeteksi, bolak-balik kabel OTG sampai HP penerima mengisi daya, lalu tekan `1` lagi.
3. Layar daftar menampilkan `HP PENERIMA SIAP`, `[ Folder ] : Download`, dan `[ File yang ada ]`. Setiap file diberi nomor dan ukurannya tampil di baris bawah.
   Hanya berkas yang ada langsung di folder Download yang tampil. Folder di dalam Download, beserta isinya, tidak tampil dan tidak bisa dikirim. Pindahkan berkasnya ke folder Download langsung jika ingin mengirimnya.
4. Ketik nomor file, lalu Enter. Untuk mengirim lebih dari satu file, pisahkan nomornya dengan koma atau spasi, misalnya `1,3`. File dikirim satu per satu; jika satu file gagal, pengiriman lanjut ke file berikutnya.
5. Info `File Dipilih`, `Waktu`, `Ukuran`, dan `Kecepatan` tampil selama pengiriman, dengan `Mengirim` dan titik-titik yang berjalan. Jangan cabut kabel OTG sampai layar ini selesai.
6. Hasil muncul dengan `[ OK ] File berhasil dikirim`, lokasi di `/sdcard/Download/` pada HP penerima, lalu `[ 1 ] [ Kirim file berikutnya ]` atau `[ 0 ] [ Kembali ]`. Jika memilih beberapa file, layar hasil menampilkan `[ OK ]` atau `[ !! ]` untuk setiap file.

Log disimpan di `~/skytool_kirim_file_adb.log`.
