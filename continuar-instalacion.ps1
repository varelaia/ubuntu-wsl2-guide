<#
.SYNOPSIS
    Script para continuar la instalación de Ubuntu en WSL2 DESPUÉS del reinicio.
.DESCRIPTION
    Este script:
      1. Verifica que WSL esté operativo
      2. Instala Ubuntu desde el appx descargado (si no se instaló ya)
      3. Configura WSL2 como versión por defecto para Ubuntu
      4. Instala Python y el easter egg antigravity
      5. Deja todo listo para usarse
.NOTES
    Ejecutar DESPUÉS de haber reiniciado el equipo.
    Se necesita abrir PowerShell como Administrador.
#>

param(
    [string]$UbuntuAppx = "W:\wsl2-install\Ubuntu.appx",
    [string]$UnixUser   = "gerardo"
)

$ErrorActionPreference = "Stop"
Write-Host "=== Continuación instalación WSL2 + Ubuntu ===" -ForegroundColor Cyan

# --- Paso 1: Verificar que WSL ya está operativo ---
Write-Host "`n[1/5] Verificando WSL..." -ForegroundColor Yellow
try {
    $wslCheck = wsl --status 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "WSL todavía no responde. Saliendo." -ForegroundColor Red
        Write-Host "Salida: $wslCheck"
        exit 1
    }
    Write-Host "OK: WSL responde correctamente." -ForegroundColor Green
    Write-Host $wslCheck
} catch {
    Write-Host "Error verificando WSL: $_" -ForegroundColor Red
    exit 1
}

# --- Paso 2: Asegurar WSL2 como versión por defecto ---
Write-Host "`n[2/5] Configurando WSL2 como versión por defecto..." -ForegroundColor Yellow
wsl --set-default-version 2
Write-Host "OK." -ForegroundColor Green

# --- Paso 3: Instalar Ubuntu desde appx si hace falta ---
Write-Host "`n[3/5] Verificando si Ubuntu ya está instalado..." -ForegroundColor Yellow
$installed = wsl -l -q 2>&1 | Out-String
if ($installed -match "Ubuntu") {
    Write-Host "Ubuntu ya está instalado. Saltando instalación del appx." -ForegroundColor Green
} else {
    if (Test-Path $UbuntuAppx) {
        Write-Host "Instalando Ubuntu desde $UbuntuAppx ..." -ForegroundColor Yellow
        Add-AppxPackage -Path $UbuntuAppx -ErrorAction Stop
        Write-Host "Ubuntu instalado." -ForegroundColor Green
    } else {
        Write-Host "No se encontró $UbuntuAppx. Instalando desde Microsoft..." -ForegroundColor Yellow
        wsl --install -d Ubuntu --no-launch
    }
}

# --- Paso 4: Inicializar Ubuntu (crear usuario UNIX) ---
Write-Host "`n[4/5] IMPORTANTE:" -ForegroundColor Yellow
Write-Host "    Ahora se va a lanzar Ubuntu por primera vez." -ForegroundColor White
Write-Host "    Te pedirá crear un usuario UNIX y una contraseña." -ForegroundColor White
Write-Host "    La contraseña NO se muestra al escribirla (es normal en Linux)." -ForegroundColor White
Write-Host "    Anótala bien.`n" -ForegroundColor White

$launch = Read-Host "¿Lanzar Ubuntu ahora para configurar el usuario? (s/N)"
if ($launch -match "^[sS]$") {
    wsl -d Ubuntu --cd /root -- bash -c "echo 'Configura tu usuario UNIX cuando se abra Ubuntu'; sleep 2"
    Start-Process "wsl" -ArgumentList "-d","Ubuntu"
    Write-Host "`nEsperando a que termines de configurar Ubuntu..." -ForegroundColor Yellow
    Read-Host "Presiona Enter cuando hayas terminado la configuración inicial en Ubuntu"
}

# --- Paso 5: Instalar Python + antigravity dentro de Ubuntu ---
Write-Host "`n[5/5] Instalando Python y antigravity dentro de Ubuntu..." -ForegroundColor Yellow
wsl -d Ubuntu -- bash -c @"
    set -e
    echo '--- Actualizando paquetes ---'
    sudo apt update -y
    sudo apt upgrade -y
    echo '--- Instalando python3 + pip ---'
    sudo apt install -y python3 python3-pip
    echo '--- Versión instalada ---'
    python3 --version
    echo '--- Probando antigravity (esto abre el cómic xkcd #353) ---'
    python3 -c 'import antigravity'
    echo '--- DONE ---'
"@

Write-Host "`n=== Instalación completada ===" -ForegroundColor Cyan
Write-Host "Para entrar a Ubuntu en el futuro, ejecuta:  wsl -d Ubuntu" -ForegroundColor White
Write-Host "Para probar antigravity:                     python3 -c 'import antigravity'" -ForegroundColor White
