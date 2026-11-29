#!/data/data/com.termux/files/usr/bin/bash
# SKYTOOL ADB SIDELOAD v9.6.9
# Dibuka dari menu.sh (pilihan 3). Mengirim satu file .zip dari folder Download ke HP target
# yang sudah masuk recovery dan memilih Apply update → Apply from ADB.
# Dijalankan lewat `source`, jadi tidak memakai set -e, exit, atau trap permanen.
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

# Folder tempat file .zip dicari, dan log dari adb (tidak ditampilkan di layar)
AS_DL="$HOME/storage/shared/Download"
AS_LOG="$HOME/skytool_adb_sideload.log"
# Pesan singkat di bawah layar
AS_PESAN=""
# Nama perangkat untuk layar pilih zip, misalnya "Poco X7 5G · malachite"
AS_LABEL=""
# Kode perangkat untuk teks menunggu, misalnya "malachite"
AS_KODE=""
# Nama file zip yang sedang dikirim
AS_FILE=""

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

# Header layar tanpa clear, dipakai juga untuk setiap gambar animasi
as_isi_judul() {
    cetak ""
    cetak_logo
    cetak ""
    cetak "${ABU_TEKS}${VERSI}${RESET}"
    cetak ""
    cetak "${TEBAL}${ORANYE}╭${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}╮${RESET}"
    cetak "${TEBAL}${ORANYE}  ADB SIDELOAD${RESET}"
    cetak "${TEBAL}${ORANYE}╰${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}╯${RESET}"
    cetak ""
}

as_judul() {
    clear
    as_isi_judul
}

# Lebar layar 32 sampai 50 kolom, sama dengan kotak log FLASH ROM FASTBOOT
AS_KOLOM=$(stty size </dev/tty 2>/dev/null | cut -d' ' -f2)
[ -z "$AS_KOLOM" ] && AS_KOLOM=$(tput cols </dev/tty 2>/dev/null)
[ -z "$AS_KOLOM" ] && AS_KOLOM=50
[ "$AS_KOLOM" -lt 32 ] && AS_KOLOM=32
[ "$AS_KOLOM" -gt 50 ] && AS_KOLOM=50

# Kotak abu-abu untuk langkah. Garis solid, lebar sama dengan kotak log FLASH ROM FASTBOOT.
# Setiap langkah dibungkus di dalam kotak, baris lanjutan diberi indentasi 3 spasi.
as_kotak_langkah() {
    local iw=$(( AS_KOLOM - 4 )) garis="" q nomor=0 teks baris
    for ((q = 0; q < AS_KOLOM - 2; q++)); do garis+="─"; done
    cetak "${ABU_GELAP}┌${garis}┐${RESET}"
    while IFS= read -r baris; do
        # Spasi pengisi dihitung dari jumlah karakter (${#}), bukan byte, supaya tanda → tidak menggeser garis kanan
        cetak "${ABU_GELAP}│ ${KUNING_REDUP}${baris}$(printf '%*s' $(( iw - ${#baris} )) '')${ABU_GELAP} │${RESET}"
    done < <(
        while IFS= read -r teks; do
            nomor=$(( nomor + 1 ))
            printf '%s\n' "$teks" | fold -s -w $(( iw - 3 )) | awk -v n="$nomor" 'NR == 1 { print n ". " $0; next } { print "   " $0 }'
        done
    )
    cetak "${ABU_GELAP}└${garis}┘${RESET}"
}

# Teks panjang dibungkus rapi. Baris lanjutan diberi indentasi yang sama dengan awalannya.
as_cetak_rapi() {
    local warna="$1" awalan="$2" teks="$3" lanjut="${4:-$2}" lebar bagian pertama=1
    lebar=$(( AS_KOLOM - 2 - ${#lanjut} ))
    [ "$lebar" -lt 20 ] && lebar=20
    while IFS= read -r bagian; do
        if [ "$pertama" = 1 ]; then
            cetak "${warna}${awalan}${bagian}${RESET}"
            pertama=0
        else
            cetak "${warna}${lanjut}${bagian}${RESET}"
        fi
    done < <(printf '%s\n' "$teks" | fold -s -w "$lebar")
}

# Satu tombol: nomor oranye, nama oranye. Nomor 0 (Kembali) dibuat abu-abu.
as_tombol() {
    if [ "$1" = 0 ]; then
        cetak "${ABU_GELAP}[  0  ] [ ${2} ]${RESET}"
    else
        cetak "${PUTIH}[  ${ORANYE}$1${PUTIH}  ] [ ${ORANYE}${2}${PUTIH} ]${RESET}"
    fi
}

# Cek perangkat lewat "adb devices -l". Hanya membaca, tidak mengubah HP.
as_cek_perangkat() {
    local keluaran baris model device
    if ! command -v adb >/dev/null 2>&1; then
        AS_PESAN="${MERAH}$(t "adb belum terpasang. Jalankan setup.sh dulu." "adb is not installed. Run setup.sh first.")${RESET}"
        return 1
    fi
    keluaran=$(timeout 10 adb devices -l 2>/dev/null)
    baris=$(printf '%s\n' "$keluaran" | awk '$2 == "sideload" || $2 == "unauthorized" { print; exit }')
    if [ -z "$baris" ]; then
        AS_PESAN="${MERAH}$(t "Perangkat ADB belum terdeteksi. Pastikan HP target sudah memilih Apply from ADB." "No ADB device yet. Make sure the target phone has chosen Apply from ADB.")${RESET}"
        return 1
    fi
    if [ "$(printf '%s' "$baris" | awk '{ print $2 }')" = unauthorized ]; then
        AS_PESAN="${MERAH}$(t "Perangkat meminta otorisasi ADB. Sideload tidak bisa dilanjutkan." "The device asks for ADB authorization. Sideload cannot continue.")${RESET}"
        return 1
    fi
    model=$(printf '%s' "$baris" | grep -o 'model:[^ ]*' | head -n 1 | cut -d: -f2 | tr '_' ' ')
    device=$(printf '%s' "$baris" | grep -o 'device:[^ ]*' | head -n 1 | cut -d: -f2)
    AS_KODE="${device:-perangkat}"
    if [ -n "$model" ] && [ -n "$device" ]; then
        AS_LABEL="$model · $device"
    else
        AS_LABEL="$AS_KODE"
    fi
    AS_PESAN=""
    return 0
}

# Layar 1: petunjuk untuk HP target, dan tombol Cek ADB Sideload
as_layar_awal() {
    as_judul
    as_cetak_rapi "$KUNING_REDUP" "" "$(t "Sebelum tekan 1, baca langkah di bawah ini." "Before pressing 1, read the steps below.")"
    cetak ""
    as_kotak_langkah < <(printf '%s\n' \
        "$(t "Di recovery pilih: Factory reset, lalu konfirmasi (hanya untuk pemasangan rom pertama)" "In recovery choose: Factory reset, then confirm (only for the first ROM install)")" \
        "$(t "Selanjutnya pasang kabel OTG, di HP ini ketuk notifikasi \"Mengisi daya perangkat ini\", lalu pilih: \"pengisian daya terbalik\"." "Next, connect the OTG cable, on this phone tap the \"Charging this device\" notification, then choose: \"reverse charging\".")" \
        "$(t "Lalu pilih: Apply update → Apply from ADB" "Then choose: Apply update → Apply from ADB")" \
        "$(t "Kembali ke sini, tekan 1. Jika popup USB muncul, pilih Oke." "Come back here, press 1. If the USB popup appears, tap OK.")")
    cetak ""
    as_tombol 1 "$(t "Cek ADB Sideload" "Check ADB Sideload")"
    cetak ""
    as_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    if [ -n "$AS_PESAN" ]; then
        cetak "$AS_PESAN"
        cetak ""
    fi
    printf '%s' "${PUTIH}$(t "Pilih nomor, lalu Enter: " "Choose a number, then Enter: ")${RESET}"
}

# Layar 2: nama perangkat, daftar file zip di folder Download, dan kolom ketik nama file
as_layar_pilih() {
    local f
    local -a daftar=()
    as_judul
    cetak "${ORANYE}[ $(t "Perangkat" "Device") ] ${PUTIH}: ${AS_LABEL}${RESET}"
    cetak "${HIJAU_REDUP}$(t "Perangkat ADB siap. Pilih zip, lalu ketik namanya." "ADB device ready. Choose a zip, then type its name.")${RESET}"
    cetak ""
    cetak "${ORANYE}[ $(t "Folder" "Folder") ] ${PUTIH}: Download${RESET}"
    cetak ""
    if [ ! -d "$AS_DL" ]; then
        cetak "${MERAH}$(t "Folder Download belum bisa dibaca. Jalankan termux-setup-storage dulu." "Download folder cannot be read yet. Run termux-setup-storage first.")${RESET}"
    else
        while IFS= read -r f; do
            daftar+=("$f")
        done < <( ( shopt -s nullglob nocaseglob; for f in "$AS_DL"/*.zip; do basename "$f"; done ) | sort )
        if [ "${#daftar[@]}" -eq 0 ]; then
            cetak "${ABU_GELAP}$(t "(tidak ada file .zip di folder Download)" "(no .zip file in Download folder)")${RESET}"
        else
            cetak "${ORANYE}[ $(t "File zip yang ada" "Available zip files") ] ${PUTIH}:${RESET}"
            for f in "${daftar[@]}"; do
                cetak "${KUNING_REDUP}  $f${RESET}"
            done
        fi
    fi
    cetak ""
    as_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    if [ -n "$AS_PESAN" ]; then
        cetak "$AS_PESAN"
        cetak ""
    fi
    printf '%s' "${PUTIH}$(t "Ketik nama file zip, lalu Enter: " "Type the zip file name, then Enter: ")${RESET}"
}

# Isi satu gambar layar kirim. Argumen: nomor gambar (0-19), dipakai untuk menggeser titik yang menyala.
as_isi_kirim() {
    local langkah="$1" i fase lampu="" pesan_tunggu
    as_isi_judul
    cetak "${ORANYE}[ $(t "File Dipilih" "File Selected") ] ${PUTIH}: ${AS_FILE}${RESET}"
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
    case "${AS_FILE,,}" in
        *mindthegapps*)
            pesan_tunggu="$(t "menunggu ${AS_KODE} memproses file... Jika di layar ${AS_KODE} muncul \"Install anyway?\", pilih Yes." "waiting for ${AS_KODE} to process the file... If ${AS_KODE} shows \"Install anyway?\", choose Yes.")"
            ;;
        *)
            pesan_tunggu="$(t "menunggu ${AS_KODE} memproses file... Jika di layar ${AS_KODE} muncul pilihan Yes atau No, pilih No." "waiting for ${AS_KODE} to process the file... If ${AS_KODE} shows a Yes or No choice, choose No.")"
            ;;
    esac
    cetak "${ABU_TEKS}${pesan_tunggu}${RESET}"
}

# Mengirim file lewat adb sideload. Animasi jalan selama adb masih bekerja dan berhenti saat adb selesai.
# Mengembalikan kode keluar dari adb (0 = berhasil).
as_kirim() {
    local pid langkah=0 rc
    : >"$AS_LOG"
    printf '\033[?1049h\033[2J'
    adb sideload "$AS_DL/$AS_FILE" >>"$AS_LOG" 2>&1 &
    pid=$!
    trap 'kill "$pid" 2>/dev/null; printf "\033[?1049l"' INT
    while kill -0 "$pid" 2>/dev/null; do
        printf '\033[H%s\033[J' "$(as_isi_kirim "$langkah")"
        langkah=$(( (langkah + 1) % 20 ))
        sleep 0.11
    done
    wait "$pid"
    rc=$?
    trap - INT
    printf '\033[?1049l'
    return "$rc"
}

# Pesan gagal dibuat dari isi log adb (log tidak ditampilkan)
as_pesan_gagal() {
    local isi
    isi=$(tail -n 20 "$AS_LOG" 2>/dev/null | tr 'A-Z' 'a-z')
    case "$isi" in
        *cancel*)
            AS_PESAN="${MERAH}$(t "Recovery membatalkan sideload." "Recovery cancelled the sideload.")${RESET}" ;;
        *refus*|*"no sideload"*)
            AS_PESAN="${MERAH}$(t "Recovery menolak sideload. Pastikan HP target ada di recovery dan sudah memilih Apply from ADB." "Recovery refused sideload. Make sure the target is in recovery and Apply from ADB is selected.")${RESET}" ;;
        *unauthorized*)
            AS_PESAN="${MERAH}$(t "Perangkat meminta otorisasi ADB. Sideload tidak bisa dilanjutkan." "The device asks for ADB authorization. Sideload cannot continue.")${RESET}" ;;
        *)
            AS_PESAN="${MERAH}$(t "Pengiriman gagal. Pastikan HP target masih di Apply from ADB, lalu coba lagi." "Sending failed. Make sure the target is still on Apply from ADB, then try again.")${RESET}" ;;
    esac
}

# Layar 3: hasil kirim, catatan untuk HP target, dan tombol lanjut
as_layar_selesai() {
    as_judul
    cetak "${ORANYE}[ $(t "File Dipilih" "File Selected") ] ${PUTIH}: ${AS_FILE}${RESET}"
    cetak ""
    cetak "${HIJAU_REDUP}[ OK ] $(t "Zip terkirim" "Zip sent")${RESET}"
    cetak ""
    cetak "${KUNING_REDUP}$(t "Catatan" "Notes")${RESET}"
    cetak "${PUTIH}$(t "Di HP target: pilih Reboot system now." "On the target phone: choose Reboot system now.")${RESET}"
    cetak "${PUTIH}$(t "Jika ingin pasang MindTheGapps? Di HP target: Advanced → Reboot to recovery, lalu Apply update → Apply from ADB." "To install MindTheGapps? On the target phone: Advanced → Reboot to recovery, then Apply update → Apply from ADB.")${RESET}"
    cetak ""
    as_tombol 1 "$(t "Kirim zip berikutnya" "Send next zip")"
    as_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    printf '%s' "${PUTIH}$(t "Pilih nomor, lalu Enter: " "Choose a number, then Enter: ")${RESET}"
}

# Layar ADB SIDELOAD: berpindah antara awal, pilih zip, dan selesai
as_utama() {
    local layar="awal" pilihan nama
    while true; do
        case "$layar" in
            awal)
                as_layar_awal
                read -r pilihan || return 0
                AS_PESAN=""
                case "$pilihan" in
                    "")
                        ;;
                    0)
                        clear
                        return 0
                        ;;
                    1)
                        if as_cek_perangkat; then
                            layar="pilih"
                        fi
                        ;;
                    *)
                        AS_PESAN="${MERAH}$(t "Nomor itu tidak ada di daftar." "That number is not in the list.")${RESET}"
                        ;;
                esac
                ;;
            pilih)
                as_layar_pilih
                read -r nama || return 0
                AS_PESAN=""
                case "$nama" in
                    ""|0)
                        layar="awal"
                        ;;
                    */*)
                        AS_PESAN="${MERAH}$(t "Ketik nama file zip saja, tanpa folder." "Type the zip file name only, without a folder.")${RESET}"
                        ;;
                    *)
                        if [ ! -f "$AS_DL/$nama" ] || [[ "${nama,,}" != *.zip ]]; then
                            AS_PESAN="${MERAH}$(t "File itu tidak ada di folder Download." "That file is not in the Download folder.")${RESET}"
                        else
                            AS_FILE="$nama"
                            if as_kirim; then
                                layar="selesai"
                            else
                                as_pesan_gagal
                            fi
                        fi
                        ;;
                esac
                ;;
            selesai)
                as_layar_selesai
                read -r pilihan || return 0
                AS_PESAN=""
                case "$pilihan" in
                    1)
                        layar="pilih"
                        ;;
                    0)
                        clear
                        return 0
                        ;;
                esac
                ;;
        esac
    done
}

as_utama
