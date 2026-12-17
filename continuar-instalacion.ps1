<#
Ejecutar desde la cuenta de Windows que usara Ubuntu tras el reinicio.
-SoloVerificar comprueba la distro y el usuario, sin instalar ni abrir la IA.
#>
param(
    [string]$UbuntuAppx,
    [string]$UnixUser,
    [string]$Distro,
    [switch]$SoloVerificar,
    [string[]]$ArgumentosAgy = @()
)
$ErrorActionPreference = 'Stop'
$wsl = (Get-Command wsl.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
function Invoke-WslChecked([string[]]$Arguments) {
    & $wsl @Arguments
    if ($LASTEXITCODE -ne 0) { throw "wsl.exe devolvio $LASTEXITCODE durante $($Arguments[0])." }
}

# El registro conserva la version incluso cuando la distro esta apagada.
$installed = @(Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss' -ErrorAction SilentlyContinue |
    Get-ItemProperty | Where-Object { $_.DistributionName -match '^Ubuntu($|[.-])' })
if ($Distro) {
    $selected = $installed | Where-Object { $_.DistributionName -eq $Distro } | Select-Object -First 1
} else {
    $selected = $installed | Sort-Object @{Expression = {$_.DistributionName -ne 'Ubuntu-24.04'}}, DistributionName | Select-Object -First 1
}
if (!$selected) {
    if ($SoloVerificar) { throw 'No se encontro la distribucion Ubuntu solicitada para esta cuenta.' }
    if (!$Distro) { $Distro = 'Ubuntu-24.04' }
    if ($Distro -notmatch '^Ubuntu($|[.-][A-Za-z0-9.-]+$)') { throw 'Especifica el nombre de una distribucion Ubuntu.' }
    Invoke-WslChecked @('--set-default-version','2')
    if ($UbuntuAppx) {
        Add-AppxPackage -Path (Resolve-Path -LiteralPath $UbuntuAppx).Path
    } else {
        & $wsl --install -d $Distro --no-launch
        if ($LASTEXITCODE -notin @(0,3010)) { throw "Fallo al instalar $Distro (codigo $LASTEXITCODE)." }
    }
    Write-Host 'Si Windows solicita reiniciar, reinicia. Abre Ubuntu desde Inicio, crea tu usuario y vuelve a ejecutar este script.'
    return
}
$name = $selected.DistributionName
if ($selected.Version -ne 2) { throw "Convierte esta distribucion antes de continuar: wsl --set-version $name 2" }
$userName = (Invoke-WslChecked @('-d',$name,'--exec','id','-un')).Trim()
$uid = (Invoke-WslChecked @('-d',$name,'--exec','id','-u')).Trim()
if ($uid -eq '0' -or ($UnixUser -and $userName -ne $UnixUser)) {
    throw "Configura el usuario normal predeterminado de $name. Usuario actual: $userName."
}
Write-Host "WSL2 verificado: $name, usuario $userName."
if ($SoloVerificar) { return }

# La instalacion se realiza dentro de Ubuntu como usuario normal.
$setup = @'
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
if ! command -v agy >/dev/null; then
    curl -fsSL https://raw.githubusercontent.com/varelaia/antigravity-installer/main/scripts/install_antigravity.sh | bash
fi
agy --version
'@
# El programa remoto es ASCII. Base64 evita cambios de comillas y CRLF de PowerShell 5.1.
function Invoke-UbuntuScript([string]$Script) {
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Script.Replace("`r",'')))
    Invoke-WslChecked @('-d',$name,'--exec','bash','-c',"echo $encoded | base64 -d | bash")
}
Invoke-UbuntuScript $setup
$binary = (Invoke-UbuntuScript 'export PATH="$HOME/.local/bin:$PATH"; command -v agy').Trim()
if (!$binary.StartsWith('/')) { throw 'No se pudo localizar agy.' }
$launch = @('-d',$name,'--cd','~','--exec',$binary) + $ArgumentosAgy
Invoke-WslChecked $launch
