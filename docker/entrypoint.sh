#!/bin/sh
set -e

P_NAME="${P_NAME:-fast-note-sync}"
P_BIN="${P_BIN:-fast-note-sync-service}"

cd "/${P_NAME}"

# Pastikan direktori penyimpanan dan konfigurasi tersedia
mkdir -p storage/logs storage/database storage/temp storage/uploads config

# Eksekusi binary dengan penanganan sinyal (exec menggantikan shell PID 1)
if [ "$#" -eq 0 ]; then
    exec "/${P_NAME}/${P_BIN}" run
fi

case "$1" in
    -*)
        exec "/${P_NAME}/${P_BIN}" run "$@"
        ;;
    run|reset-password|upgrade|version)
        exec "/${P_NAME}/${P_BIN}" "$@"
        ;;
    *)
        exec "$@"
        ;;
esac
