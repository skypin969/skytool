#!/data/data/com.termux/files/usr/bin/bash
# SKYTOOL menu v9.6.9
# Menu utama SKYTOOL. Dijalankan setelah perintah `fastboot devices` berhasil.
# Setiap pilihan membuka skrip sendiri dari repo (misalnya pilihan 1 membuka flash_rom_fastboot.sh).
# Aman dijalankan lewat `source` di sesi Termux: tidak memakai set -e, tidak memakai exit,
# dan tidak memasang trap, supaya error tidak menutup Termux.

VERSI="v9.6.9"
ESC=$'\033'
RESET="${ESC}[0m"
TEBAL="${ESC}[1m"
# Warna sama dengan setup.sh (kode warna 24-bit)
PUTIH="${ESC}[38;2;255;255;255m"
ORANYE="${ESC}[38;2;255;105;0m"
ABU_TEKS="${ESC}[38;2;170;176;190m"
ABU_GELAP="${ESC}[38;2;122;128;144m"
MERAH="${ESC}[38;2;226;75;74m"

# Alamat repo tempat skrip pilihan diambil. Bisa diganti lewat SKYTOOL_BASE untuk uji coba.
SKYTOOL_BASE="${SKYTOOL_BASE:-https://raw.githubusercontent.com/skypin969/skytool/main}"
# Pesan singkat di bawah layar, misalnya kalau skrip belum ada
MENU_PESAN=""

# Bahasa tampilan mengikuti bahasa perangkat: Indonesia jika bahasanya Indonesia, selain itu Inggris.
# Untuk tes, bisa dipaksa dengan SKYTOOL_BAHASA=id atau SKYTOOL_BAHASA=en.
deteksi_bahasa() {
    local kode="${SKYTOOL_BAHASA:-}"
    if [ -z "$kode" ]; then
        kode=$(getprop persist.sys.locale 2>/dev/null || true)
        [ -z "$kode" ] && kode=$(getprop ro.product.locale 2>/dev/null || true)
        [ -z "$kode" ] && kode="${LANG:-en}"
    fi
    kode=$(printf '%s' "${kode%%[-_.@]*}" | tr 'A-Z' 'a-z')
    case "$kode" in
        id|in) printf 'id' ;;
        *) printf 'en' ;;
    esac
}
BAHASA=$(deteksi_bahasa)

# t "teks Indonesia" "teks Inggris": pilih sesuai BAHASA
t() {
    if [ "$BAHASA" = id ]; then printf '%s' "$1"; else printf '%s' "$2"; fi
}

cetak() {
    printf '%s\033[K\n' "$1"
}

# Logo SKYTOOL: SKY putih, TOOL oranye (huruf pagga, tiga baris)
cetak_logo() {
    cetak "${TEBAL}${PUTIH}░█▀▀░█░█░█░█${ORANYE}░▀█▀░█▀█░█▀█░█░░${RESET}"
    cetak "${TEBAL}${PUTIH}░▀▀█░█▀▄░░█░${ORANYE}░░█░░█░█░█░█░█░░${RESET}"
    cetak "${TEBAL}${PUTIH}░▀▀▀░▀░▀░░▀░${ORANYE}░░▀░░▀▀▀░▀▀▀░▀▀▀${RESET}"
}

# Satu baris menu: nomor dan nama dengan lebar tetap 27 karakter supaya kurung tutup sejajar
baris_menu() {
    printf '%s' "${PUTIH}[  ${ORANYE}$1${PUTIH}  ] [  ${ORANYE}$(printf '%-22s' "$2")${PUTIH}  ]${RESET}"
}

# Layar menu utama: tiga pilihan dan KELUAR
gambar_menu_utama() {
    clear
    cetak ""
    cetak_logo
    cetak ""
    cetak "${ABU_TEKS}${VERSI}${RESET}"
    cetak ""
    cetak "${TEBAL}${ORANYE}╭${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${ORANYE}╮${RESET}"
    cetak "${TEBAL}${ORANYE}  MENU TOOL${RESET}"
    cetak "${TEBAL}${ORANYE}╰${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${ORANYE}╯${RESET}"
    cetak ""
    cetak "$(baris_menu 1 "FLASH ROM FASTBOOT TGZ")"
    cetak "$(baris_menu 2 "FLASH FILE IMG")"
    cetak "$(baris_menu 3 "ADB SIDELOAD")"
    cetak "$(baris_menu 4 "KIRIM FILE ADB")"
    cetak ""
    cetak "${ABU_GELAP}[  0  ] [  $(t "KELUAR" "EXIT")  ]${RESET}"
    cetak ""
    if [ -n "$MENU_PESAN" ]; then
        cetak "$MENU_PESAN"
        cetak ""
    fi
    printf '\033[J'
}

# Mengambil skrip dari repo lalu menjalankannya. Argumen: nama file skrip (misalnya flash_rom_fastboot.sh).
# Kalau skrip belum ada di repo atau HP tidak terhubung internet, layar menu tetap jalan.
buka_skrip() {
    local kode
    # Parameter unik di belakang nama file agar cache jaringan tidak memberi skrip lama
    if ! kode=$(curl -fsS "$SKYTOOL_BASE/$1?v=$(date +%s)" 2>/dev/null); then
        MENU_PESAN="${ABU_TEKS}$(t "Menu ini belum dibuat, atau HP tidak terhubung internet." "This menu is not ready yet, or the phone is not connected to the internet.")${RESET}"
        return 1
    fi
    source <(printf '%s\n' "$kode")
}

# Layar menu utama: membaca pilihan sampai pengguna memilih 0 (KELUAR)
menu_utama() {
    local pilihan
    while true; do
        gambar_menu_utama
        printf '%s' "${PUTIH}$(t "Pilih nomor, lalu Enter: " "Choose a number, then Enter: ")${RESET}"
        read -r pilihan || return 0
        MENU_PESAN=""
        case "$pilihan" in
            "")
                ;;
            0)
                clear
                return 0
                ;;
            1)
                buka_skrip flash_rom_fastboot.sh
                [ -n "${SKYTOOL_SELESAI:-}" ] && return 0
                ;;
            2)
                buka_skrip flash_file_img.sh
                ;;
            3)
                buka_skrip adb_sideload.sh
                ;;
            4)
                buka_skrip kirim_file_adb.sh
                ;;
            *)
                MENU_PESAN="${MERAH}$(t "Nomor itu tidak ada di daftar." "That number is not in the list.")${RESET}"
                ;;
        esac
    done
}

# Tanda selesai dari flash hanya berlaku untuk satu kali jalan
unset SKYTOOL_SELESAI
menu_utama
