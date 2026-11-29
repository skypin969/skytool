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
HIJAU_TERANG="${ESC}[38;2;127;211;138m"
KUNING_REDUP="${ESC}[38;2;201;169;68m"

# Folder sumber di HP ini, folder tujuan di HP penerima, dan log adb (tidak ditampilkan di layar)
KA_DL="$HOME/storage/shared/Download"
KA_TUJUAN="/sdcard/Download"
KA_LOG="$HOME/skytool_kirim_file_adb.log"
KA_PESAN=""
KA_FILE=""
KA_DETIK=0
KA_RATA="-- MB/s"
KA_UKURAN="-"

# Lebar layar dan lebar kotak. Kotak dibuat sedikit lebih sempit dari layar.
KA_KOLOM=$({ stty size </dev/tty; } 2>/dev/null | awk '{ print $2 }')
if [ -z "$KA_KOLOM" ] || [ "$KA_KOLOM" = 0 ]; then
    KA_KOLOM=$(tput cols 2>/dev/null || echo 40)
fi
[ "$KA_KOLOM" -lt 32 ] && KA_KOLOM=32
KA_KOTAK=$(( KA_KOLOM - 1 ))
[ "$KA_KOTAK" -gt 50 ] && KA_KOTAK=50
KA_DALAM=$(( KA_KOTAK - 4 ))

# Teks biasa dipotong per kata sesuai lebar layar (tidak terpotong di tengah kata), lalu dicetak dengan warna.
ka_cetak_rapi() {
    local warna="$1" awalan="$2" teks="$3" lanjut="${4:-$2}" lebar bagian pertama=1
    lebar=$(( KA_KOLOM - 2 - ${#lanjut} ))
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

# Pesan merah (KA_PESAN): warna dibuang dulu, lalu dipotong rapi
ka_cetak_pesan() {
    local polos
    polos=$(printf '%s' "$KA_PESAN" | sed $'s/\x1b\\[[0-9;]*m//g')
    ka_cetak_rapi "$MERAH" "" "$polos"
}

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
    cetak "${TEBAL}${ORANYE}╭${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}╮${RESET}"
    cetak "${TEBAL}${ORANYE}  KIRIM FILE ADB${RESET}"
    cetak "${TEBAL}${ORANYE}╰${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}╯${RESET}"
    cetak ""
}

ka_judul() {
    clear
    ka_isi_judul
}

# Judul untuk layar daftar file: tanpa baris kosong setelah "KIRIM FILE ADB"
ka_judul_rapat() {
    clear
    cetak ""
    cetak_logo
    cetak ""
    cetak "${ABU_TEKS}${VERSI}${RESET}"
    cetak ""
    cetak "${TEBAL}${ORANYE}╭${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}╮${RESET}"
    cetak "${TEBAL}${ORANYE}  KIRIM FILE ADB${RESET}"
    cetak "${TEBAL}${ORANYE}╰${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}┄${PUTIH}┄${ORANYE}╯${RESET}"
}

ka_tombol() {
    if [ "$1" = 0 ]; then
        cetak "${ABU_GELAP}[  0  ] [ ${2} ]${RESET}"
    else
        cetak "${PUTIH}[  ${ORANYE}$1${PUTIH}  ] [ ${ORANYE}${2}${PUTIH} ]${RESET}"
    fi
}

# Baris info dengan label lebar tetap, supaya tanda ":" selalu sejajar.
# Argumen: label, nilai, warna nilai. Nilai ditampilkan utuh; kalau lebih lebar dari layar, Termux yang membungkusnya.
ka_baris_info() {
    local lbl bagian pertama=1 lebar pecahan
    # Kurung tutup "]" dibuat sejajar untuk semua label (lebar 16 kolom)
    local dalam="${1%]}"
    dalam="${dalam%"${dalam##*[! ]}"}"
    dalam="${dalam#\[ }"
    printf -v lbl '%-12s' "$dalam"
    # Nilai yang panjang dipotong per kata; baris lanjutannya menjorok sejajar nilai (19 kolom)
    local kol_nama=$KA_KOLOM
    [ "$kol_nama" -gt 50 ] && kol_nama=50
    lebar=$(( kol_nama - 2 - 19 ))
    [ "$lebar" -lt 12 ] && lebar=12
    # Nama berkas dipecah di "_" atau "." (tidak di tengah kata); nilai lain dipecah per kata
    if [[ "$1" == *"File Dipilih"* ]]; then
        pecahan=$(ka_pecah_nama "$2" "$lebar")
    else
        pecahan=$(printf '%s\n' "$2" | fold -s -w "$lebar")
    fi
    while IFS= read -r bagian; do
        if [ "$pertama" = 1 ]; then
            printf '%s[ %s%s%s ] : %s%s%s\033[K\n' "$PUTIH" "$ORANYE" "$lbl" "$PUTIH" "$3" "$bagian" "$RESET"
            pertama=0
        else
            printf '%19s%s%s%s\033[K\n' "" "$3" "$bagian" "$RESET"
        fi
    done <<< "$pecahan"
}

# Garis atas dan bawah kotak
ka_garis() {
    local i
    printf '%s%s' "$ABU_GELAP" "$1"
    for ((i = 0; i < KA_KOTAK - 2; i++)); do printf '─'; done
    printf '%s%s\033[K\n' "$2" "$RESET"
}

# Satu baris di dalam kotak. Argumen: warna, teks polos.
ka_kotak_baris() {
    local warna="$1" teks="$2" pad
    pad=$(( KA_DALAM - ${#teks} ))
    [ "$pad" -lt 0 ] && pad=0
    printf '%s│ %s%s%s%*s %s│%s\033[K\n' "$ABU_GELAP" "$warna" "$teks" "$RESET" "$pad" "" "$ABU_GELAP" "$RESET"
}

# Baris status di dalam kotak, misalnya [ OK ] atau [ !! ]. Kurung dan teks memakai warna hasil.
# Argumen: warna, kode, teks polos.
ka_kotak_status() {
    local vis="[ $2 ] $3" pad
    pad=$(( KA_DALAM - ${#vis} ))
    [ "$pad" -lt 0 ] && pad=0
    printf '%s│ %s[ %s%s%s ] %s%s%s%*s %s│%s\033[K\n' "$ABU_GELAP" "$1" "$1" "$2" "$1" "$1" "$3" "$RESET" "$pad" "" "$ABU_GELAP" "$RESET"
}

# Deretan titik di dalam kotak. Gelombang 5 titik menyala berjalan dari kiri ke kanan.
ka_kotak_titik() {
    local langkah="$1" i fase lampu="" n pad p
    n=$(( (KA_DALAM + 1) / 2 ))
    # Satu putaran = n titik + 4 langkah, supaya sorotan keluar di ujung lalu langsung masuk lagi dari kiri tanpa jeda gelap
    p=$(( n + 4 ))
    for ((i = 0; i < n; i++)); do
        fase=$(( (langkah - i + p) % p ))
        if [ "$fase" -lt 5 ]; then
            lampu+="${ORANYE}●"
        else
            lampu+="${ABU_GELAP}●"
        fi
        [ "$i" -lt $(( n - 1 )) ] && lampu+=" "
    done
    pad=$(( KA_DALAM - (2 * n - 1) ))
    [ "$pad" -lt 0 ] && pad=0
    printf '%s│ %s%s%*s %s│%s\033[K\n' "$ABU_GELAP" "$lampu" "$RESET" "$pad" "" "$ABU_GELAP" "$RESET"
}

# Ukuran file dalam GB atau MB. Argumen: ukuran dalam byte.
ka_format_ukuran() {
    awk -v b="$1" 'BEGIN { if (b >= 1073741824) printf "%.1f GB", b / 1073741824; else printf "%.1f MB", b / 1048576 }'
}

# Memecah nama berkas per baris tepat sesuai lebar kotak, supaya setiap baris terisi penuh.
# Tidak ada karakter yang dibuang. Argumen: nama, lebar.
# Memecah nama berkas dalam lebar tertentu. Dipecah hanya setelah "_" atau ".",
# kecuali bagian yang memang lebih panjang dari lebar (baru dipotong paksa).
ka_pecah_nama() {
    local sisa="$1" lebar="$2" potongan cur="" bagian
    local -a bagian_nama=() baris=()
    while [[ "$sisa" =~ ^([^_.]*[_.])(.*)$ ]]; do
        bagian_nama+=("${BASH_REMATCH[1]}")
        sisa="${BASH_REMATCH[2]}"
    done
    [ -n "$sisa" ] && bagian_nama+=("$sisa")
    for potongan in "${bagian_nama[@]}"; do
        while [ "${#potongan}" -gt "$lebar" ]; do
            [ -n "$cur" ] && { baris+=("$cur"); cur=""; }
            baris+=("${potongan:0:lebar}")
            potongan="${potongan:lebar}"
        done
        if [ -n "$cur" ] && [ $(( ${#cur} + ${#potongan} )) -gt "$lebar" ]; then
            baris+=("$cur"); cur="$potongan"
        else
            cur+="$potongan"
        fi
    done
    [ -n "$cur" ] && baris+=("$cur")
    printf '%s\n' "${baris[@]}"
}

ka_pecah() {
    printf '%s\n' "$1" | fold -w "$2"
}

# Format detik menjadi mm:ss
ka_format_waktu() {
    local wkt
    printf -v wkt '%02d:%02d' $(( $1 / 60 )) $(( $1 % 60 ))
    printf '%s' "$wkt"
}

# Isi satu gambar layar kirim. Argumen: langkah animasi, detik berjalan, kecepatan saat ini.
ka_isi_kirim() {
    local langkah="$1" detik="$2" kec="$3"
    ka_isi_judul
    ka_baris_info "[ File Dipilih ]" "$KA_FILE" "$PUTIH"
    cetak ""
    ka_baris_info "[ Waktu ]" "$(ka_format_waktu "$detik")" "$HIJAU_REDUP"
    ka_baris_info "[ Ukuran ]" "$KA_UKURAN" "$HIJAU_REDUP"
    ka_baris_info "[ Kecepatan ]" "$kec" "$HIJAU_REDUP"
    cetak ""
    ka_garis "┌" "┐"
    ka_kotak_baris "$ORANYE" "Mengirim"
    ka_kotak_titik "$langkah"
    ka_garis "└" "┘"
    cetak ""
    ka_cetak_rapi "$KUNING_REDUP" "" "$(t "Jangan cabut kabel OTG sampai layar ini selesai." "Do not unplug the OTG cable until this screen finishes.")"
}

# Meminta izin USB ke Android lewat termux-usb. Terpisah dari "adb devices".
# Memunculkan popup izin USB pada perangkat yang pertama kali terdeteksi. Kalau termux-usb belum ada, dilewati.
ka_izin_usb() {
    local dev
    if ! command -v termux-usb >/dev/null 2>&1; then
        return 0
    fi
    # Semua perangkat USB yang terbaca diminta izinnya, satu per satu
    while IFS= read -r dev; do
        [ -n "$dev" ] && timeout 30 termux-usb -r "$dev" >/dev/null 2>&1
    done < <(timeout 10 termux-usb -l 2>/dev/null | grep -o '/dev/bus/usb/[0-9/]*')
    return 0
}

# Cek HP penerima lewat "adb devices". Hanya membaca, tidak mengubah HP.
ka_cek_perangkat() {
    local keluaran baris
    if ! command -v adb >/dev/null 2>&1; then
        KA_PESAN="${MERAH}$(t "adb belum terpasang. Jalankan setup.sh dulu." "adb is not installed. Run setup.sh first.")${RESET}"
        return 1
    fi
    # Setelah tombol 1: cek semua perangkat USB (izin), lalu baca daftar adb
    ka_izin_usb
    keluaran=$(timeout 10 adb devices 2>/dev/null)
    baris=$(printf '%s\n' "$keluaran" | awk '$2 == "device" || $2 == "unauthorized" { print; exit }')
    if [ -z "$baris" ]; then
        KA_PESAN="${MERAH}$(t "HP penerima belum terdeteksi. Jika belum terdeteksi, balik kabel OTG sampai HP penerima mengisi daya, lalu tekan 1 lagi." "Receiving phone not detected. If it is still not detected, turn the OTG cable around until the receiving phone charges, then press 1 again.")${RESET}"
        return 1
    fi
    if [ "$(printf '%s' "$baris" | awk '{ print $2 }')" = unauthorized ]; then
        KA_PESAN="${MERAH}$(t "Izinkan USB debugging di HP penerima, lalu cek lagi." "Allow USB debugging on the receiving phone, then check again.")${RESET}"
        return 1
    fi
    KA_PESAN=""
    return 0
}

# Layar 1: petunjuk untuk HP penerima dan tombol cek
ka_layar_awal() {
    ka_judul
    ka_cetak_rapi "$KUNING_REDUP" "" "$(t "Sebelum tekan 1, di HP penerima:" "Before pressing 1, on the receiving phone:")"
    cetak ""
    ka_cetak_rapi "$PUTIH" "" "1. $(t "Aktifkan USB debugging (Opsi pengembang)" "Turn on USB debugging (Developer options)")" "   "
    ka_cetak_rapi "$PUTIH" "" "2. $(t "Sambungkan kabel OTG (kabel data) dari HP penerima ke HP ini" "Connect the OTG cable (data cable) from the receiving phone to this phone")" "   "
    ka_cetak_rapi "$PUTIH" "" "3. $(t "Setelah tekan 1, di HP penerima jika muncul popup \"Izinkan debugging USB\" pilih Oke." "After pressing 1, on the receiving phone, if the \"Allow USB debugging\" popup appears, tap OK.")" "   "
    cetak ""
    ka_tombol 1 "$(t "Cek HP Penerima" "Check Receiving Phone")"
    cetak ""
    ka_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    ka_cetak_rapi "$KUNING_REDUP" "" "$(t "Jika muncul popup izin USB, ketuk Izinkan." "If a USB permission popup appears, tap Allow.")"
    cetak ""
    if [ -n "$KA_PESAN" ]; then
        ka_cetak_pesan
        cetak ""
    fi
    printf '%s' "${PUTIH}$(t "Pilih nomor, lalu Enter: " "Choose a number, then Enter: ")${RESET}"
}

# Satu file di daftar: nomor di awal, nama dipotong rapi (sambungan baris menjorok), ukuran di baris bawah. Tanpa kotak.
ka_tampil_item() {
    local no="$1" nama="$2" ukuran="$3" bagian pertama=1 awalan lebar
    # Nomor ditampilkan seperti tombol menu: [  1  ]
    awalan="[  ${no}  ] "
    local kol_nama=$KA_KOLOM
    [ "$kol_nama" -gt 50 ] && kol_nama=50
    lebar=$(( kol_nama - 2 - ${#awalan} ))
    [ "$lebar" -lt 12 ] && lebar=12
    while IFS= read -r bagian; do
        if [ "$pertama" = 1 ]; then
            cetak "${PUTIH}[  ${ORANYE}${no}${PUTIH}  ] ${ORANYE}${bagian}${RESET}"
            pertama=0
        else
            cetak "$(printf '%*s' "${#awalan}" '')${ORANYE}${bagian}${RESET}"
        fi
    done < <(ka_pecah_nama "$nama" "$lebar")
    cetak "$(printf '%*s' "${#awalan}" '')${ABU_GELAP}$(ka_format_ukuran "$ukuran")${RESET}"
}

# Layar 2: daftar file di folder Download beserta ukurannya
ka_layar_pilih() {
    local f ukuran i
    KA_DAFTAR=()
    ka_judul_rapat
    cetak ""
    cetak "${HIJAU_REDUP}$(t "HP PENERIMA SIAP" "RECEIVING PHONE READY")${RESET}"
    cetak ""
    cetak "${PUTIH}[ ${ORANYE}$(t "Folder" "Folder")${PUTIH} ] : ${PUTIH}Download${RESET}"
    cetak ""
    if [ ! -d "$KA_DL" ]; then
        cetak "${MERAH}$(t "Folder Download belum bisa dibaca. Jalankan termux-setup-storage dulu." "Download folder cannot be read yet. Run termux-setup-storage first.")${RESET}"
    else
        while IFS= read -r f; do
            KA_DAFTAR+=("$f")
        done < <( ( shopt -s nullglob dotglob; for f in "$KA_DL"/*; do [ -f "$f" ] && basename "$f"; done ) | sort )
        if [ "${#KA_DAFTAR[@]}" -eq 0 ]; then
            cetak "${ABU_GELAP}$(t "(tidak ada file di folder Download)" "(no file in Download folder)")${RESET}"
        else
            cetak "${PUTIH}[ ${ORANYE}$(t "File yang ada" "Available files")${PUTIH} ] :${RESET}"
            cetak ""
            for i in "${!KA_DAFTAR[@]}"; do
                f="${KA_DAFTAR[$i]}"
                ukuran=$(stat -c %s "$KA_DL/$f" 2>/dev/null || echo 0)
                ka_tampil_item "$((i + 1))" "$f" "$ukuran"
            done
        fi
    fi
    cetak ""
    ka_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    if [ -n "$KA_PESAN" ]; then
        ka_cetak_pesan
        cetak ""
    fi
    printf '%s' "${PUTIH}$(t "Ketik nomor file, lalu Enter: " "Type the file number, then Enter: ")${RESET}"
}

# Mengirim file lewat adb push. Layar diperbarui tiap sekitar 0,1 detik sampai adb selesai.
# Kecepatan dihitung dari jumlah byte yang sudah dibaca proses adb (/proc/PID/io).
ka_kirim() {
    local pid langkah=0 mulai now detik=0 kec="-- MB/s" bytes="" bytes_lalu=0 t_lalu rc
    : >"$KA_LOG"
    KA_UKURAN=$(ka_format_ukuran "$(stat -c %s "$KA_DL/$KA_FILE" 2>/dev/null || echo 0)")
    mulai=$(date +%s)
    t_lalu=$mulai
    printf '\033[?1049h\033[2J\033[?25l'
    adb push -Z "$KA_DL/$KA_FILE" "$KA_TUJUAN/" >>"$KA_LOG" 2>&1 &
    pid=$!
    trap 'kill "$pid" 2>/dev/null; printf "\033[?25h\033[?1049l"' INT
    while kill -0 "$pid" 2>/dev/null; do
        now=$(date +%s)
        if [ "$now" -gt "$t_lalu" ]; then
            bytes=$(awk '/^rchar:/ { print $2 }' "/proc/$pid/io" 2>/dev/null)
            if [ -n "$bytes" ]; then
                kec=$(awk -v d=$(( bytes - bytes_lalu )) -v dt=$(( now - t_lalu )) 'BEGIN { printf "%.1f MB/s", d / 1048576 / dt }')
                bytes_lalu=$bytes
            fi
            t_lalu=$now
        fi
        detik=$(( now - mulai ))
        printf '\033[H%s\033[J' "$(ka_isi_kirim "$langkah" "$detik" "$kec")"
        langkah=$(( langkah + 1 ))
        sleep 0.11
    done
    wait "$pid"
    rc=$?
    KA_DETIK=$(( $(date +%s) - mulai ))
    KA_RATA=$(grep -o '[0-9.]* MB/s' "$KA_LOG" | tail -n 1)
    [ -z "$KA_RATA" ] && KA_RATA="-- MB/s"
    trap - INT
    printf '\033[?25h\033[?1049l'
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

# Layar 3: hasil kirim, kotak OK dengan nama file, lokasi, dan tombol lanjut
# Layar selesai untuk lebih dari satu file: daftar hasil per file
ka_layar_selesai_banyak() {
    local entri status nama jumlah_ok=0 total="${#KA_HASIL[@]}" baris lebar_isi
    for entri in "${KA_HASIL[@]}"; do
        [ "${entri%%|*}" = 1 ] && jumlah_ok=$(( jumlah_ok + 1 ))
    done
    lebar_isi=$(( KA_DALAM - 7 ))
    ka_judul
    ka_garis "┌" "┐"
    while IFS= read -r baris; do
        ka_kotak_baris "$HIJAU_TERANG" "$baris"
    done < <(ka_pecah "$(t "Selesai: ${jumlah_ok} dari ${total} file berhasil dikirim." "Done: ${jumlah_ok} of ${total} files sent.")" "$KA_DALAM")
    for entri in "${KA_HASIL[@]}"; do
        status="${entri%%|*}"
        nama="${entri#*|}"
        if [ "$status" = 1 ]; then
            warna="$HIJAU_TERANG"
            kode="OK"
        else
            warna="$MERAH"
            kode="!!"
        fi
        i=0
        while IFS= read -r baris; do
            if [ "$i" = 0 ]; then
                ka_kotak_status "$warna" "$kode" "$baris"
            else
                ka_kotak_baris "$warna" "       ${baris}"
            fi
            i=$(( i + 1 ))
        done < <(ka_pecah_nama "$nama" "$lebar_isi")
    done
    ka_garis "└" "┘"
    cetak ""
    ka_cetak_rapi "$PUTIH" "" "$(t "Lokasi di HP penerima: ${KA_TUJUAN}/" "Location on the receiving phone: ${KA_TUJUAN}/")"
    cetak ""
    ka_tombol 1 "$(t "Kirim file berikutnya" "Send next file")"
    cetak ""
    ka_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    printf '%s' "${PUTIH}$(t "Pilih nomor, lalu Enter: " "Choose a number, then Enter: ")${RESET}"
}

ka_layar_selesai() {
    if [ "${#KA_HASIL[@]}" -gt 1 ]; then
        ka_layar_selesai_banyak
        return
    fi
    ka_judul
    ka_baris_info "[ File Dipilih ]" "$KA_FILE" "$PUTIH"
    cetak ""
    ka_baris_info "[ Waktu ]" "$(ka_format_waktu "$KA_DETIK")" "$HIJAU_REDUP"
    ka_baris_info "[ Ukuran ]" "$KA_UKURAN" "$HIJAU_REDUP"
    ka_baris_info "[ Kecepatan ]" "$KA_RATA rata-rata" "$HIJAU_REDUP"
    cetak ""
    ka_garis "┌" "┐"
    ka_kotak_status "$HIJAU_TERANG" "OK" "File berhasil dikirim"
    ka_garis "└" "┘"
    cetak ""
    ka_cetak_rapi "$PUTIH" "" "$(t "Lokasi di HP penerima: ${KA_TUJUAN}/" "Location on the receiving phone: ${KA_TUJUAN}/")"
    cetak ""
    ka_tombol 1 "$(t "Kirim file berikutnya" "Send next file")"
    cetak ""
    ka_tombol 0 "$(t "Kembali" "Back")"
    cetak ""
    printf '%s' "${PUTIH}$(t "Pilih nomor, lalu Enter: " "Choose a number, then Enter: ")${RESET}"
}

# Mengubah daftar nomor (misalnya "1,3" atau "1 3") jadi daftar nama file di KA_PILIH.
# Kalau ada nomor di luar daftar, KA_PILIH dikosongkan dan pesan merah ditampilkan.
ka_ambil_pilihan() {
    local no f salah=0
    KA_PILIH=()
    while IFS= read -r no; do
        [ -z "$no" ] && continue
        if [ "$no" -ge 1 ] && [ "$no" -le "${#KA_DAFTAR[@]}" ]; then
            f="${KA_DAFTAR[$((no - 1))]}"
            case " ${KA_PILIH[*]} " in
                *" $f "*) ;;
                *) KA_PILIH+=("$f") ;;
            esac
        else
            salah=1
        fi
    done < <(printf '%s\n' "$1" | tr ', ' '\n\n')
    if [ "$salah" = 1 ]; then
        KA_PILIH=()
        KA_PESAN="${MERAH}$(t "Nomor itu tidak ada di daftar." "That number is not in the list.")${RESET}"
    fi
}

# Mengirim semua file yang dipilih, satu per satu. Kalau satu gagal, lanjut ke file berikutnya.
# Hasil disimpan di KA_HASIL: "1|nama" berhasil, "0|nama" gagal.
ka_kirim_banyak() {
    local f
    KA_HASIL=()
    for f in "${KA_PILIH[@]}"; do
        KA_FILE="$f"
        if ka_kirim; then
            KA_HASIL+=("1|$f")
        else
            ka_pesan_gagal
            KA_HASIL+=("0|$f")
        fi
    done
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
                # Nama hasil tempel sering ikut spasi atau tanda enter di ujung: buang dulu
                nama="${nama%$'\r'}"
                nama="${nama#"${nama%%[![:space:]]*}"}"
                nama="${nama%"${nama##*[![:space:]]}"}"
                KA_PESAN=""
                KA_PILIH=()
                if [ -z "$nama" ] || [ "$nama" = 0 ]; then
                    layar="awal"
                elif [[ "$nama" =~ ^[0-9]+([\ ,]+[0-9]+)*$ ]]; then
                    # Nomor bisa lebih dari satu, dipisah koma atau spasi: 1,3 atau 1 3
                    ka_ambil_pilihan "$nama"
                elif [[ "$nama" == */* ]]; then
                    KA_PESAN="${MERAH}$(t "Ketik nama file saja, tanpa folder." "Type the file name only, without a folder.")${RESET}"
                elif [ ! -f "$KA_DL/$nama" ]; then
                    KA_PESAN="${MERAH}$(t "File itu tidak ada di folder Download." "That file is not in the Download folder.")${RESET}"
                else
                    KA_PILIH=("$nama")
                fi
                if [ "${#KA_PILIH[@]}" -gt 0 ]; then
                    if ! ka_cek_perangkat; then
                        layar="awal"
                    else
                        ka_kirim_banyak
                        if [ "${#KA_PILIH[@]}" -eq 1 ] && [ "${KA_HASIL[0]%%|*}" = 0 ]; then
                            layar="pilih"
                        else
                            layar="selesai"
                        fi
                    fi
                fi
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
