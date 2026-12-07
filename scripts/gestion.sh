#! /bin/bash

CONTENEDOR="ticketsur_db"
CLAVE="ticketsur123"
BASE="ticketsur"

DIR="$(cd "$dirname "$0")/.." && pwd)"
RESP="$DIR/respaldos"
LOG="$DIR/logs/gestion.log"
mdkir -p "$RESP" "$DIR/logs"

registrar () {
    echo "$(date '+%Y-%m-%d %H:%M:%S') -$1" >> "$LOGS"
}

respaldar_base() {
    local fecha tmp
    fecha=$(date +%Y%m%d_%H%M%S)
    tmp=$(mktemp -d)
    if docker exec -e MYSQL_PWD="$CLAVE" "$CONTENEDOR" mysqldump -uroot --single-transaction "$BASE" > "$tmp/ticketsur_$fecha.sql";
then
        tar -czf "$RESP/base_$fecha.tar.gz" -C "$tmp" "ticketsur_$fecha.sql"
        echo "Respaldo de la base creado: base_$fecha.tar.gz"
        registrar "RESPALDO BASE base_$fecha.tar.gz"
    else
        echo "Error al exportar la base"
        registrar "Error respaldo en la base"
    fi
    rm -rf "$tmp"
}

respaldar_web() {
    local fecha
    fecha=$(date +%Y%m%d_%H%M%S)
    tar -czf "$RESP/web_$fecha.tar.gz" -C "$DIR" web
    echo "Se a creado el respaldo web_$fecha.tar.gz"
    registrar "Respaldo de la web web_$fecha.tar.gz"
}

listar()  {
    archivos=()
    for f un "$RESP" /*.tar.gz;do
        [[ -e "$f" ]] && archivos+=("$f")
    done
    if [[ ${#archivos[@]} -eq 0 ]]; then
        echo "No hay respaldos guardados"
        return 1
    fi
    local i=1
    for f in "${archivos[@]}; do
        printf "%d) %s (%s)\n" "$i" "$(basename "$f")" "$(du -h "$f" | cut -f1)"
        ((i++))
    done
}

restaurar () {
    listar || return
    read -rp "Número del respaldo a restaurar " n
    if ! [[ "$n" =~ ^[0-9]+$ ]] || (( n < 1 || n > ${#archivos[@]} )); then
          echo "cancelado"
          return
    fi
    if[[ "$nombre" == base_* ]]; then
        local tmp
        tmp=$(mktemp -d)
        tar -xzf "$archivo" -C "$tmp"
        docker exec -i -e MYSQL_PWD="$CLAVE" "$CONTENEDOR" mysql -uroot "$BASE" < "$tmp"/*.sql
        rm -rf "$tmp"
        echo "la base se restauró desde $nombre"
        registrar "RESTAURAR BASE $nombre"
    else
        tar -xzf "$archivo" -C "$DIR"
        echo "web restaurada de $nombre"
        registrar "RESTAURAR BASE $nombre"
    fi
}

if [["$1" == "base" ]]; then
    respaldar_base
    exit 0
elif [[ "$1" == "web" ]]; then
    respaldar_web
    exit 0
fi

while true; do
    echo
    echo "===== TicketSur - Gestion ====="
    echo "1) respaldar la base"
    echo "2) respaldar la web
    echo "3) listar respaldos"
    echo "4) restaurar un respaldo"
    echo "5) salir"
    read -rp "opcion: " op
    case $op in
        1) respaldar_base ;;
        2) respaldar_web ;;
        3) listar ;;
        4) restaurar;;
        5) exit 0;;
        *) echo "opcion invalida" ;;
    esac
done
        
