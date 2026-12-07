#!/bin/bash

CONTENEDOR="ticketsur_db"
CLAVE="ticketsur123"
BASE="ticketsur"

DIR="$(cd "$(dirname "$0")/.." && pwd)"
RESP="$DIR/respaldos"
LOG="$DIR/logs/gestion.log"
mkdir -p "$RESP" "$DIR/logs"

registrar() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG"
}

respaldar_base() {
    local fecha tmp
    fecha=$(date +%Y%m%d_%H%M%S)
    tmp=$(mktemp -d)
    if docker exec -e MYSQL_PWD="$CLAVE" "$CONTENEDOR" mysqldump -uroot --single-transaction "$BASE" > "$tmp/ticketsur_$fecha.sql"; then
        tar -czf "$RESP/base_$fecha.tar.gz" -C "$tmp" "ticketsur_$fecha.sql"
        echo "Respaldo de la base creado: base_$fecha.tar.gz"
        registrar "RESPALDO BASE base_$fecha.tar.gz"
    else
        echo "Error: no se pudo exportar la base."
        registrar "ERROR respaldo de la base"
    fi
    rm -rf "$tmp"
}

respaldar_web() {
    local fecha
    fecha=$(date +%Y%m%d_%H%M%S)
    tar -czf "$RESP/web_$fecha.tar.gz" -C "$DIR" web
    echo "Respaldo de la web creado: web_$fecha.tar.gz"
    registrar "RESPALDO WEB web_$fecha.tar.gz"
}

listar() {
    archivos=()
    for f in "$RESP"/*.tar.gz; do
        [[ -e "$f" ]] && archivos+=("$f")
    done
    if [[ ${#archivos[@]} -eq 0 ]]; then
        echo "No hay respaldos guardados."
        return 1
    fi
    local i=1
    for f in "${archivos[@]}"; do
        printf "%d) %s  (%s)\n" "$i" "$(basename "$f")" "$(du -h "$f" | cut -f1)"
        ((i++))
    done
}

restaurar() {
    listar || return
    read -rp "Número del respaldo a restaurar: " n
    if ! [[ "$n" =~ ^[0-9]+$ ]] || (( n < 1 || n > ${#archivos[@]} )); then
        echo "Error: opción inválida."
        return
    fi
    local archivo="${archivos[$((n-1))]}"
    local nombre
    nombre=$(basename "$archivo")
    read -rp "Esto reemplaza los datos actuales. ¿Continuar? (s/N): " resp
    if [[ "$resp" != "s" && "$resp" != "S" ]]; then
        echo "Cancelado."
        return
    fi
    if [[ "$nombre" == base_* ]]; then
        local tmp
        tmp=$(mktemp -d)
        tar -xzf "$archivo" -C "$tmp"
        docker exec -i -e MYSQL_PWD="$CLAVE" "$CONTENEDOR" mysql -uroot "$BASE" < "$tmp"/*.sql
        rm -rf "$tmp"
        echo "Base restaurada desde $nombre"
        registrar "RESTAURAR BASE $nombre"
    else
        tar -xzf "$archivo" -C "$DIR"
        echo "Web restaurada desde $nombre"
        registrar "RESTAURAR WEB $nombre"
    fi
}

if [[ "$1" == "base" ]]; then
    respaldar_base
    exit 0
elif [[ "$1" == "web" ]]; then
    respaldar_web
    exit 0
fi

while true; do
    echo
    echo "===== TicketSur - Gestión ====="
    echo "1) Respaldar la base"
    echo "2) Respaldar la web"
    echo "3) Listar respaldos"
    echo "4) Restaurar un respaldo"
    echo "5) Salir"
    read -rp "Opción: " op
    case $op in
        1) respaldar_base ;;
        2) respaldar_web ;;
        3) listar ;;
        4) restaurar ;;
        5) exit 0 ;;
        *) echo "Opción inválida." ;;
    esac
done
