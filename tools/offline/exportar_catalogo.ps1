# Regenera data/*.json (el catálogo de la versión sin internet) desde la base local de Docker.
# Uso, con Docker abierto, desde la carpeta del proyecto:   .\tools\offline\exportar_catalogo.ps1
$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$sql = Join-Path $PSScriptRoot "catalogo.sql"

docker cp $sql postgres-game:/tmp/catalogo.sql
if ($LASTEXITCODE -ne 0) { throw "No se pudo copiar catalogo.sql al contenedor (¿está abierto Docker?)" }
$salida = docker exec -e PGCLIENTENCODING=UTF8 postgres-game psql -U Federico -d juego -X -q -v ON_ERROR_STOP=1 -f /tmp/catalogo.sql
if ($LASTEXITCODE -ne 0) { throw "Falló la consulta (mirá el error de arriba)" }

$lineas = @($salida | Where-Object { $_.Trim() -ne "" })
$nombres = "items", "skills", "classes", "enemies", "shops", "quests"
if ($lineas.Count -ne $nombres.Count) { throw "Se esperaban $($nombres.Count) catálogos y llegaron $($lineas.Count)" }
$utf8 = New-Object System.Text.UTF8Encoding $false
for ($i = 0; $i -lt $nombres.Count; $i++) {
  $ruta = Join-Path $raiz ("data\" + $nombres[$i] + ".json")
  [System.IO.File]::WriteAllText($ruta, $lineas[$i], $utf8)
  Write-Host ("{0}: {1}" -f $nombres[$i], $ruta)
}
Write-Host "Listo: catálogo actualizado"
