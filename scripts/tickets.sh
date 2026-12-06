
CONTENEDOR="ticketsur_db"
CLAVE="ticketsur123"
BASE="ticketsur"

DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG="$DIR/logs/tickets.log"
mkdir -p "$DIR/logs"
registrar() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG"
}
sql() {
    docker exec -e MYSQL_PWD="$CLAVE" "$CONTENEDOR" mysql -uroot "$BASE" -N -s -e "$1"
}

sql_tabla() {
    docker exec -e MYSQL_PWD="$CLAVE" "$CONTENEDOR" mysql -uroot "$BASE" -t -e "$1"
}

registrar() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG"
}

vacio() {
    [[ -z "${1// /}" ]]
}

limpiar() {
    local s="${1//\\/\\\\}"
    echo "${s//\'/\'\'}"
}

pedir_id() {
    read -rp "ID del ticket: " ID
    if vacio "$ID" || ! [[ "$ID" =~ ^[0-9]+$ ]]; then
        echo "Error: el ID tiene que ser un número."
        return 1
    fi
    if [[ "$(sql "SELECT COUNT(*) FROM tickets WHERE id=$ID;")" != "1" ]]; then
        echo "Error: no existe el ticket $ID."
        return 1
    fi
}

alta() {
    read -rp "Cliente: " cliente
    read -rp "Problema: " problema
    if vacio "$cliente" || vacio "$problema"; then
        echo "Error: no se pueden dejar campos vacíos."
        registrar "ALTA rechazada: campos vacíos"
        return
    fi
    sql "INSERT INTO tickets (cliente, problema) VALUES ('$(limpiar "$cliente")', '$(limpiar "$problema")');"
    echo "Ticket creado."
    registrar "ALTA cliente='$cliente'"
}

baja() {
    pedir_id || return
    read -rp "¿Seguro que querés borrar el ticket $ID? (s/N): " resp
    if [[ "$resp" == "s" || "$resp" == "S" ]]; then
        sql "DELETE FROM tickets WHERE id=$ID;"
        echo "Ticket borrado."
        registrar "BAJA id=$ID"
    else
        echo "Cancelado."
        registrar "BAJA cancelada id=$ID"
    fi
}

modificacion() {
    pedir_id || return
    read -rp "Nuevo problema: " problema
    echo "Nuevo estado: 1) abierto  2) en proceso  3) cerrado"
    read -rp "Opción: " e
    case $e in
        1) estado="abierto" ;;
        2) estado="en proceso" ;;
        3) estado="cerrado" ;;
        *) echo "Error: estado inválido."; return ;;
    esac
    if vacio "$problema"; then
        echo "Error: no se pueden dejar campos vacíos."
        registrar "MODIFICACION rechazada id=$ID: campo vacío"
        return
    fi
    sql "UPDATE tickets SET problema='$(limpiar "$problema")', estado='$estado' WHERE id=$ID;"
    echo "Ticket modificado."
    registrar "MODIFICACION id=$ID estado='$estado'"
}

listado() {
    sql_tabla "SELECT id, cliente, problema, estado, fecha FROM tickets ORDER BY id;"
    registrar "LISTADO"
}

# --- Menú principal ---
while true; do
    echo
    echo "===== TicketSur - Tickets ====="
    echo "1) Alta"
    echo "2) Baja"
    echo "3) Modificación"
    echo "4) Listado"
    echo "5) Salir"
    read -rp "Opción: " op
    case $op in
        1) alta ;;
        2) baja ;;
        3) modificacion ;;
        4) listado ;;
        5) registrar "SALIDA"; echo "Chau"; exit 0 ;;
        *) echo "Opción inválida." ;;
    esac
done
