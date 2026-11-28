#!/data/data/com.termux/files/usr/bin/bash
# SKYTOOL KIRIM FILE ADB v9.6.9
# Skrip terpisah, tidak dipanggil dari menu.sh. Dijalankan langsung dengan `source`.
# Mengirim satu file dari folder Download di HP ini ke HP penerima lewat kabel OTG dan ADB (adb push).
# HP penerima harus sudah mengaktifkan USB debugging. Dijalankan lewat `source`, jadi tidak memakai set -e, exit, atau trap permanen.
VERSI="v9.6.9"
ESC=$'\033'
RESET="${ESC}[0m"
TEBAL="${ESC}[1m"
PUTIH="${ESC}[38;2;255;255;255m"
ORANYE="${ESC}[38;2;255;105;0m"
ABU_TEKS="${ESC}[38;2;170;176;190m"
ABU_GELAP="${ESC}[38;2;122;128;144m"
MERAH="${ESC}[38;2;226;75;74m"
HIJAU_REDUP="${ESC}[38;2;111;176;124m"
KUNING_REDUP="${ESC}[38;2;201;169;68m"

# Folder sumber di HP ini, folder tujuan di HP penerima, dan log adb (tidak ditampilkan di layar)
KA_DL="$HOME/storage/shared/Download"
KA_TUJUAN="/sdcard/Download"
KA_LOG="$HOME/skytool_kirim_file_adb.log"
KA_PESAN=""
KA_LABEL=""
KA_FILE=""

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

t() {
    if [ "$BAHASA" = id ]; then printf '%s' "$1"; else printf '%s' "$2"; fi
}

cetak() {
    printf '%s\033[K\n' "$1"
}

cetak_logo() {
    cetak "${TEBAL}${PUTIH}░█▀▀░█░█░█░█${ORANYE}░▀█▀░█▀█░█▀█░█░░${RESET}"
    cetak "${TEBAL}${PUTIH}░▀▀█░█▀▄░░█░${ORANYE}░░█░░█░█░█░█░█░░${RESET}"
    cetak "${TEBAL}${PUTIH}░▀▀▀░▀░▀░░▀░${ORANYE}░░▀░░▀▀▀░▀▀▀░▀▀▀${RESET}"
}

ka_isi_judul() {
    cetak ""
    cetak_logo
    cetak ""
    cetak "${ABU_TEKS}${VERSI}${RESET}"
    cetak ""
    cetak "${TEBAL}${ORANYE}KIRIM FILE ADB${RESET}"
    cetak ""
}

ka_judul() {
    clear
    ka_isi_judul
}

ka_tombol() {
    if [ "$1" = 0 ]; then
        cetak "${ABU_GELAP}[  0  ] [ ${2} ]${RESET}"
    else
        cetak "${PUTIH}[  ${ORANYE}$1${PUTIH}  ] [ ${ORANYE}${2}${PUTIH} ]${RESET}"
    fi
}

# Cek HP penerima lewat "adb devices -l". Hanya membaca, tidak mengubah HP.
ka_cek_perangkat() {
    local keluaran baris model device
    if ! command -v adb >/dev/null 2>&1; then
        KA_PESAN="${MERAH}$(t "adb belum terpasang. Jalankan setup.sh dulu." "adb is not installed. Run setup.sh first.")${RESET}"
        return 1
    fi
    keluaran=$(timeout 10 adb devices -l 2>/dev/null)
    baris=$(printf '%s\n' "$keluaran" | awk '$2 == "device" || $2 == "unauthorized" { print; exit }')
    if [ -z "$baris" ]; then
        KA_PESAN="${MERAH}$(t "HP penerima belum terdeteksi. Pastikan USB debugging aktif dan kabel OTG terpasang." "Receiving phone not detected. Make sure USB debugging is on and the OTG cable is connected.")${RESET}"
        return 1
    fi
    if [ "$(printf '%s' "$baris" | awk '{ print $2 }')" = unauthorized ]; then
        KA_PESAN="${MERAH}$(t "Izinkan USB debugging di HP penerima, lalu cek lagi." "Allow USB debugging on the receiving phone, then check again.")${RESET}"
        return 1
    fi
    model=$(printf '%s' "$baris" | grep -o 'model:[^ ]*' | head -n 1 | cut -d: -f2 | tr '_' ' ')
    device=$(printf '%s' "$baris" | grep -o 'device:[^ ]*' | head -n 1 | cut -d: -f2)
    if [ -n "$model" ] && [ -n "$device" ]; then
        KA_LABEL="$model · $device"
    else
        KA_LABEL="${device:-perangkat}"
    fi
    KA_PESAN=""
    return 0
}

# Layar 1: petunjuk untuk HP penerima dan tombol cek
ka_layar_awal() {
    ka_judul
    cetak "${KUNING_REDUP}$(t "Sebelum tekan 1, di HP penerima:" "Before pressing 1, on the receiving phone:")${RESET}"
    cetak "${PUTIH}   1. $(t "Aktifkan USB debugging (Opsi pengembang)" "Turn on USB debugging (Developer options)")${RESET}"
    cetak "${PUTIH}   2. $(t "Sambungkan kabel OTG (kabel data) dari HP penerima ke HP ini" "Connect the OTG cable (data cable) from the receiving phone to this phone")${RESET}"
    cetak ""
    ka_tombol 1 "$(t "Cek HP Penerima" "Check Receiving Phone")"
    ka_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    cetak "${KUNING_REDUP}$(t "Jika muncul popup izin USB, ketuk Izinkan." "If a USB permission popup appears, tap Allow.")${RESET}"
    cetak ""
    if [ -n "$KA_PESAN" ]; then
        cetak "$KA_PESAN"
        cetak ""
    fi
    printf '%s' "${PUTIH}$(t "Pilih nomor, lalu Enter: " "Choose a number, then Enter: ")${RESET}"
}

# Layar 2: daftar file di folder Download beserta ukurannya
ka_layar_pilih() {
    local f ukuran
    local -a daftar=()
    ka_judul
    cetak "${ORANYE}[ $(t "Penerima" "Receiver") ] ${PUTIH}: ${KA_LABEL}${RESET}"
    cetak "${HIJAU_REDUP}$(t "HP penerima siap. Pilih file, lalu ketik namanya." "Receiving phone ready. Choose a file, then type its name.")${RESET}"
    cetak ""
    cetak "${ORANYE}[ $(t "Folder" "Folder") ] ${PUTIH}: Download${RESET}"
    cetak ""
    if [ ! -d "$KA_DL" ]; then
        cetak "${MERAH}$(t "Folder Download belum bisa dibaca. Jalankan termux-setup-storage dulu." "Download folder cannot be read yet. Run termux-setup-storage first.")${RESET}"
    else
        while IFS= read -r f; do
            daftar+=("$f")
        done < <( ( shopt -s nullglob dotglob; for f in "$KA_DL"/*; do [ -f "$f" ] && basename "$f"; done ) | sort )
        if [ "${#daftar[@]}" -eq 0 ]; then
            cetak "${ABU_GELAP}$(t "(tidak ada file di folder Download)" "(no file in Download folder)")${RESET}"
        else
            cetak "${ORANYE}[ $(t "File yang ada" "Available files") ] ${PUTIH}:${RESET}"
            for f in "${daftar[@]}"; do
                ukuran=$(stat -c %s "$KA_DL/$f" 2>/dev/null || echo 0)
                cetak "${KUNING_REDUP}  $f ${ABU_GELAP}($(awk -v b="$ukuran" 'BEGIN { printf "%.1f MB", b / 1048576 }'))${RESET}"
            done
        fi
    fi
    cetak ""
    ka_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    if [ -n "$KA_PESAN" ]; then
        cetak "$KA_PESAN"
        cetak ""
    fi
    printf '%s' "${PUTIH}$(t "Ketik nama file, lalu Enter: " "Type the file name, then Enter: ")${RESET}"
}

# Isi satu gambar layar kirim. Argumen: nomor gambar (0-19) untuk menggeser titik yang menyala.
ka_isi_kirim() {
    local langkah="$1" i fase lampu=""
    ka_isi_judul
    cetak "${ORANYE}[ $(t "File Dipilih" "File Selected") ] ${PUTIH}: ${KA_FILE}${RESET}"
    cetak ""
    for ((i = 0; i < 10; i++)); do
        fase=$(( (langkah - i + 20) % 20 ))
        if [ "$fase" -lt 4 ]; then
            lampu+="${ORANYE}•"
        else
            lampu+="${ABU_GELAP}•"
        fi
    done
    cetak "${ABU_TEKS}$(t "Mengirim" "Sending")  [${lampu}${ABU_TEKS}]${RESET}"
    cetak ""
    cetak "${ABU_TEKS}$(t "mengirim file ke HP penerima... jangan cabut kabel OTG." "sending the file to the receiving phone... do not unplug the OTG cable.")${RESET}"
}

# Mengirim file lewat adb push. Animasi berjalan selama adb bekerja dan berhenti saat adb selesai.
ka_kirim() {
    local pid langkah=0 rc
    : >"$KA_LOG"
    printf '\033[?1049h\033[2J'
    adb push "$KA_DL/$KA_FILE" "$KA_TUJUAN/" >>"$KA_LOG" 2>&1 &
    pid=$!
    trap 'kill "$pid" 2>/dev/null; printf "\033[?1049l"' INT
    while kill -0 "$pid" 2>/dev/null; do
        printf '\033[H%s\033[J' "$(ka_isi_kirim "$langkah")"
        langkah=$(( (langkah + 1) % 20 ))
        sleep 0.11
    done
    wait "$pid"
    rc=$?
    trap - INT
    printf '\033[?1049l'
    return "$rc"
}

ka_pesan_gagal() {
    local isi
    isi=$(tail -n 20 "$KA_LOG" 2>/dev/null | tr 'A-Z' 'a-z')
    case "$isi" in
        *"no devices"*|*offline*)
            KA_PESAN="${MERAH}$(t "Sambungan ke HP penerima putus. Cek kabel OTG, lalu coba lagi." "Connection to the receiving phone was lost. Check the OTG cable, then try again.")${RESET}" ;;
        *unauthorized*)
            KA_PESAN="${MERAH}$(t "Izinkan USB debugging di HP penerima, lalu coba lagi." "Allow USB debugging on the receiving phone, then try again.")${RESET}" ;;
        *"no space"*|*"not enough"*)
            KA_PESAN="${MERAH}$(t "Ruang penyimpanan di HP penerima tidak cukup." "Not enough storage space on the receiving phone.")${RESET}" ;;
        *)
            KA_PESAN="${MERAH}$(t "Pengiriman gagal. Cek kabel OTG dan HP penerima, lalu coba lagi." "Sending failed. Check the OTG cable and the receiving phone, then try again.")${RESET}" ;;
    esac
}

# Layar 3: hasil kirim dan lokasi file di HP penerima
ka_layar_selesai() {
    ka_judul
    cetak "${ORANYE}[ $(t "File Dipilih" "File Selected") ] ${PUTIH}: ${KA_FILE}${RESET}"
    cetak ""
    cetak "${HIJAU_REDUP}[ OK ] $(t "File terkirim" "File sent")${RESET}"
    cetak ""
    cetak "${KUNING_REDUP}$(t "Catatan" "Notes")${RESET}"
    cetak "${PUTIH}$(t "Lokasi di HP penerima: ${KA_TUJUAN}/${KA_FILE}" "Location on the receiving phone: ${KA_TUJUAN}/${KA_FILE}")${RESET}"
    cetak ""
    ka_tombol 1 "$(t "Kirim file berikutnya" "Send next file")"
    ka_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    printf '%s' "${PUTIH}$(t "Pilih nomor, lalu Enter: " "Choose a number, then Enter: ")${RESET}"
}

ka_utama() {
    local layar="awal" pilihan nama
    while true; do
        case "$layar" in
            awal)
                ka_layar_awal
                read -r pilihan || return 0
                KA_PESAN=""
                case "$pilihan" in
                    "") ;;
                    0)
                        clear
                        return 0
                        ;;
                    1)
                        if ka_cek_perangkat; then
                            layar="pilih"
                        fi
                        ;;
                    *)
                        KA_PESAN="${MERAH}$(t "Nomor itu tidak ada di daftar." "That number is not in the list.")${RESET}"
                        ;;
                esac
                ;;
            pilih)
                ka_layar_pilih
                read -r nama || return 0
                KA_PESAN=""
                case "$nama" in
                    ""|0)
                        layar="awal"
                        ;;
                    */*)
                        KA_PESAN="${MERAH}$(t "Ketik nama file saja, tanpa folder." "Type the file name only, without a folder.")${RESET}"
                        ;;
                    *)
                        if [ ! -f "$KA_DL/$nama" ]; then
                            KA_PESAN="${MERAH}$(t "File itu tidak ada di folder Download." "That file is not in the Download folder.")${RESET}"
                        elif ! ka_cek_perangkat; then
                            layar="awal"
                        else
                            KA_FILE="$nama"
                            if ka_kirim; then
                                layar="selesai"
                            else
                                ka_pesan_gagal
                            fi
                        fi
                        ;;
                esac
                ;;
            selesai)
                ka_layar_selesai
                read -r pilihan || return 0
                KA_PESAN=""
                case "$pilihan" in
                    1) layar="pilih" ;;
                    0)
                        clear
                        return 0
                        ;;
                esac
                ;;
        esac
    done
}

ka_utama
