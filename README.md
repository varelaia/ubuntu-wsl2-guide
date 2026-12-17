# Instalar Ubuntu en Windows con WSL2

Guía paso a paso para instalar **Ubuntu** dentro de Windows 10/11 usando **WSL2** (Windows Subsystem for Linux 2), sin tocar particiones ni arranque dual.

> Ventajas de WSL2 frente a dual boot:
> - No necesitas particionar el disco
> - Ubuntu corre junto a Windows sin reiniciar
> - Integración con archivos de Windows
> - Arranque en ~2 segundos
> - Consumo mínimo de recursos

---

## Requisitos previos

- Windows 10 versión **2004+ (Build 19041+)** o Windows 11
- Arquitectura **x64**
- **Virtualización habilitada en la BIOS/UEFI** (Intel VT-x / AMD-V)
- Cuenta con **permisos de administrador**
- Al menos **4 GB de RAM** (recomendado 8 GB+)

Verifica tu versión de Windows:
```powershell
winver
# o
(Get-CimInstance Win32_OperatingSystem).BuildNumber
```

---

## Paso 1 — Habilitar los componentes de Windows

Abre **PowerShell como Administrador** y ejecuta:

```powershell
dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
```

Verifica que queden habilitados:

```powershell
Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux | Select FeatureName,State
Get-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform | Select FeatureName,State
```

Ambos deben mostrar `State = Enabled`.

---

## Paso 2 — Reiniciar el equipo

**Obligatorio.** Los cambios de componentes de Windows no entran en vigor hasta reiniciar.

```powershell
Restart-Computer
```

---

## Paso 3 — Descargar e instalar el kernel de WSL2

Descarga el paquete MSI del kernel de WSL2 desde Microsoft:

https://wslstorestorage.blob.core.windows.net/wslblob/wsl_update_x64.msi

Ejecútalo (doble clic → Next → Finish), o desde PowerShell (admin):

```powershell
msiexec.exe /i "C:\ruta\donde\lo\descargaste\wsl_update_x64.msi" /quiet
```

---

## Paso 4 — Establecer WSL2 como versión por defecto

```powershell
wsl --set-default-version 2
```

Salida esperada:
```
La operación se completó correctamente.
```

---

## Paso 5 — Instalar Ubuntu

### Opción A — Desde la Microsoft Store (más sencillo)

1. Abre **Microsoft Store**
2. Busca **"Ubuntu"** (o variantes como `Ubuntu 22.04 LTS`, `Ubuntu 24.04 LTS`)
3. Click en **Obtener / Instalar**
4. Al abrir por primera vez, pedirá crear:
   - **Usuario UNIX** (el que tú quieras, ej. `miusuario`)
   - **Contraseña UNIX** (no se muestra al escribir, es normal)

### Opción B — Desde línea de comandos

```powershell
wsl --install -d Ubuntu
```

Lista las distribuciones disponibles con:
```powershell
wsl --list --online
```

---

## Paso 6 — Verificar la instalación

Desde Ubuntu (dentro de WSL):

```bash
# Versión de Ubuntu
cat /etc/os-release

# Kernel de Linux que usa WSL
uname -a

# Comprobar que es WSL2
powershell.exe "wsl -l -v"
```

El campo `VERSION` en la salida del último comando debe ser `2`.

---

## Paso 7 — Buenas prácticas post-instalación

Actualizar paquetes:
```bash
sudo apt update && sudo apt upgrade -y
```

Acceder a archivos de Windows desde Ubuntu:
```bash
cd /mnt/c/Users/TuUsuario
```

Acceder a archivos de Ubuntu desde Windows (Explorer):
```
\\wsl$\Ubuntu\home\tu_usuario
# o en Windows 11:
\\wsl.localhost\Ubuntu\home\tu_usuario
```

Instalar herramientas útiles:
```bash
sudo apt install -y git curl wget build-essential python3 python3-pip
```

---

## Solución de problemas

### `WSL_E_WSL_OPTIONAL_COMPONENT_REQUIRED`
Los componentes están habilitados pero falta reiniciar. `Restart-Computer` y vuelve a probar.

### "Ubuntu ya está instalado" pero WSL2 sigue sin funcionar
Algunos equipos traen Ubuntu preinstalado (o quedó de un intento anterior) mucho antes de
que WSL2 esté realmente activo. Verlo en `Get-AppxPackage *ubuntu*` **no** significa que
puedas usarlo ya: si los componentes `Microsoft-Windows-Subsystem-Linux` y
`VirtualMachinePlatform` se acaban de habilitar (Paso 1) pero **no has reiniciado** (Paso 2),
Ubuntu seguirá fallando al abrir aunque el paquete esté ahí. Antes de volver a descargar
nada, confirma con `Get-WindowsOptionalFeature` que ambos digan `Enabled` y reinicia — evita
volver a bajar el `.appx` (~1 GB) y el kernel MSI si ya los tienes.

### `WslRegisterDistribution failed with error: 0x80370102`
La virtualización no está habilitada en la BIOS. Reinicia, entra a BIOS/UEFI y activa:
- **Intel**: `Intel Virtualization Technology (VT-x)` y `Intel VT-d`
- **AMD**: `SVM Mode`

Verifica desde Windows:
```powershell
Get-ComputerInfo -Property "HyperV*"
systeminfo | findstr /i "Hyper-V"
```

### `Error: 0x800701bc` (kernel no actualizado)
Falta instalar el paquete MSI del kernel de WSL2. Vuelve al **Paso 3**.

### Quiero desinstalar una distribución
```powershell
wsl --unregister Ubuntu
```
> Esto borra todos los datos de esa distro.

### Cambiar la versión de una distro existente
```powershell
wsl --set-version Ubuntu 2   # pasar a WSL2
wsl --set-version Ubuntu 1   # bajar a WSL1
```

---

## Comandos WSL más útiles

| Comando | Acción |
|---|---|
| `wsl` | Abre la distro por defecto |
| `wsl -d Ubuntu` | Abre una distro específica |
| `wsl --list --verbose` | Lista distros con su versión (1/2) y estado |
| `wsl --shutdown` | Detiene todas las distros (libera RAM) |
| `wsl --update` | Actualiza el kernel de WSL |
| `wsl --status` | Estado de la configuración global |

---

## Abrir la terminal de IA después del reinicio

Ejecuta `.\continuar-instalacion.ps1` desde la cuenta de Windows que usará Ubuntu. Detecta la distribución registrada, comprueba WSL2 y el usuario predeterminado, instala Google Antigravity si hace falta y abre `agy`. Inicia sesión con tu propia cuenta. Si Windows acaba de instalar Ubuntu, abre la distribución desde Inicio para crear el usuario y repite el comando.

Con varias distribuciones puedes elegir una y comprobarla sin instalar software:

```powershell
.\continuar-instalacion.ps1 -Distro Ubuntu-24.04 -SoloVerificar
.\continuar-instalacion.ps1 -ArgumentosAgy @('--version')
```

## Bonus — Easter egg de Python: `antigravity`

Python incluye un módulo oculto que abre el cómic [xkcd #353](https://xkcd.com/353/) en el navegador.

```bash
python3 -c "import antigravity"
```

Para el cómic "full experience":
```bash
python3 -c "import antigravity; antigravity.geohash(37.421542, -122.085589, b'2005-05-26-10458.68')"
```

---

## Referencias oficiales

- [Microsoft Docs — WSL](https://learn.microsoft.com/windows/wsl/)
- [Manual de instalación WSL2](https://learn.microsoft.com/windows/wsl/install)
- [Comparativa WSL1 vs WSL2](https://learn.microsoft.com/windows/wsl/compare-versions)

---

## Licencia

MIT — libre uso y modificación. Si esta guía te sirvió, déjale una estrella al repo. ⭐
