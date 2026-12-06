<?php
$host = "db";
$user = "root";
$pass = "ticketsur123";
$db = "ticketsur";

$conexion = new mysqli($host, $user, $pass, $db);
if ($conexion->connect_error){
  die("Error de conexión: " . $conexion->connect_error);
}

$resultado = $conexion->query("SELECT id, cliente, problema, estado, fecha FROM tickets where estado = 'abierto' ORDER BY fecha DESC");
?>

<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <title>Tickets abiertos - Ticketsur</title>
  <style>
    table { border-collapse: collapse; width: 100%; }
           th, td {border: 1px solid #999; padding: 8px 12px; text-align: left; }
           th { background-color: #222; color: #fff; }
  </style>
</head>
<body>
    <h1>Ticketsur - Tickets abiertos</h1>
    <table>
      <tr><th>ID</th><th>Cliente</th><th>Problema</th><th>Estado</th><th>Fecha</th></tr>
      <?php while ($fila = $resultado->fetch_assoc()): ?>
      <tr>
          <td><?= $fila['id']?></td>
          <td><?= htmlspecialchars($fila['cliente']) ?></td>
          <td><?= htmlspecialchars($fila['problema']) ?></td>
          <td><?= htmlspecialchars($fila['estado']) ?></td>
          <td><?= $fila['fecha']?></td>
      </tr>
      <?php endwhile; ?>
    </table>
</body>
</html>
