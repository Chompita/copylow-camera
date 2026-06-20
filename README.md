# 📷 CopyLow Camera

**Aplicación de escritorio para ver y copiar archivos entre una memoria (SD, microSD, USB, CompactFlash…) y tu PC**, incluso cuando Windows reconoce la memoria pero **no la deja abrir** desde el Explorador (típico error *"Ubicación no disponible"* en tarjetas de videocámara **AVCHD** con índices dañados, como la carpeta `AVF_INFO`).

No usa el Explorador de Windows: accede directo a los archivos, así que **esquiva ese error** y te deja ver y rescatar tus videos y fotos.

## ✨ Características

- 💾 **Reconoce todo tipo de memorias extraíbles**: tarjetas SD/microSD/SDHC/SDXC, CompactFlash, pendrives USB y lectores de tarjetas. Un menú desplegable lista todas las memorias conectadas.
- 🔌 **Asignación automática de letra**: si la memoria no aparece en "Este equipo" porque le falta letra de unidad, la app se la asigna sola*.
- 🖼️ **Vista de iconos grandes**, con icono según el tipo (video, imagen, carpeta, archivo).
- ↔️ **Copia en ambos sentidos**: de la memoria al PC y del PC a la memoria.
- 🔁 Copia con **reintentos automáticos** (usa `robocopy`), útil con tarjetas intermitentes.
- 🚫 **No formatea nada** ni modifica el formato: tu cámara la sigue usando igual.
- 🪶 Sin instalación pesada: es un único script de PowerShell + un icono.

> *La asignación de letra requiere permisos de administrador. Si la memoria no tiene letra, abre la app con clic derecho → **Ejecutar como administrador**.

## 📥 Instalación

1. Descarga el proyecto:
   - **Opción A (ZIP):** botón verde **Code → Download ZIP**, y descomprime la carpeta donde quieras.
   - **Opción B (git):**
     ```bash
     git clone https://github.com/Chompita/copylow-camera.git
     ```
2. (Opcional) Doble clic en **`Instalar.bat`** para crear un acceso directo "CopyLow Camera" en tu Escritorio con el icono de cámara.
3. ¡Listo!

> La primera vez, Windows SmartScreen puede advertir por ser un archivo descargado de internet. Elige **Más información → Ejecutar de todas formas** (el código es abierto y puedes revisarlo).

## ▶️ Cómo usarla

1. Abre **`CopyLow Camera.bat`** (o el acceso directo del Escritorio).
2. Arriba a la derecha, en **Memoria**, elige la tarjeta/USB que quieres abrir (botón **Actualizar** si la acabas de conectar).
3. La memoria aparece en el panel izquierdo y tu PC en el derecho.
   - **Doble clic** en una carpeta para entrar; en un archivo para abrirlo.
   - Selecciona elementos y usa **`Copiar →`** (memoria → PC) o **`← Copiar`** (PC → memoria).
   - Botón **`Subir`** para volver a la carpeta anterior.

## 💻 Requisitos

- Windows 10 o superior.
- Windows PowerShell 5.1 y .NET Framework 4.x (ambos vienen incluidos en Windows).
- `robocopy` (incluido en Windows). No requiere instalar nada más.

## 🛠️ Archivos del proyecto

| Archivo | Descripción |
|---|---|
| `CopyLowCamera.ps1` | La aplicación (interfaz y lógica). |
| `CopyLow Camera.bat` | Lanzador (doble clic). |
| `Instalar.bat` / `Instalar.ps1` | Crea el acceso directo en el Escritorio. |
| `build-icon.ps1` | Genera `camara.ico` (icono de cámara antigua). |
| `camara.ico` | Icono de la aplicación. |

## 📝 Licencia

[MIT](LICENSE). Úsalo y modifícalo libremente.
