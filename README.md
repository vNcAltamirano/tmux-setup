# 🧠 TMUX UIO Setup v2.0 — Ubuntu Server / Headless

Instalador de **tmux + Dracula** para servidores Ubuntu y Debian administrados por **SSH**, con especial atención a **Windows Terminal / PowerShell**, compatibilidad del portapapeles mediante **OSC 52**, atajos estilo Vim y monitoreo de recursos.

Configuración desarrollada y adaptada por **Vinicio Altamirano**, a partir de las necesidades de administración remota de servidores Linux.

> **Versión 2.0:** incorpora las correcciones verificadas en Ubuntu 26.04.1 LTS con tmux 3.6 y una NVIDIA RTX 5070. El instalador exige **tmux 3.2 o superior**. La compatibilidad con otras versiones de Ubuntu/Debian debe validarse según la versión de tmux disponible en sus repositorios.

## ✨ Características

- 🎨 **Dracula** con barra de estado y colores Powerline.
- 🌈 **TrueColor** mediante `tmux-256color` (con alternativa `screen-256color` si no está disponible) y `terminal-features` para RGB.
- 🖱️ **Mouse desactivado inicialmente**; alternarlo con `Ctrl+B`, después `m`.
- 📋 **OSC 52** con `set-clipboard external` para copiar al terminal local compatible, incluyendo Windows Terminal.
- ⌨️ Splits, navegación y selección estilo Vim.
- 🧩 Indicadores de **CPU, RAM y hora**; con NVIDIA operativa, también **GPU, VRAM y potencia**.
- 🎮 Detección de NVIDIA mediante `nvidia-smi -L` y ajuste `@dracula-force-gpu "NVIDIA"` para equipos con gráfica integrada y dedicada.
- 🔧 **`escape-time 200`** para evitar los caracteres de respuesta del terminal observados al iniciar tmux en el entorno de pruebas.
- 💾 Respaldo de `~/.tmux.conf` antes de reemplazarlo.
- 🛡️ No modifica `~/.zshrc`, `~/.vimrc`, Oh My Zsh, controladores NVIDIA ni servicios del sistema.
- 🧪 Validación de opciones en un **servidor tmux aislado**, sin cerrar sesiones existentes.
- 🔁 Actualización de Dracula y recarga de tmux **solo si se solicitan**.

## 📋 Requisitos

- Ubuntu o Debian con `apt-get` y `sudo` para instalar paquetes faltantes.
- **tmux 3.2+** (el instalador verifica la versión después de instalar).
- Ejecutar como **usuario normal**, no como `root` ni con `sudo` delante del script.
- Conexión a Internet para instalar paquetes o clonar Dracula cuando sea necesario.
- Para las métricas NVIDIA: GPU y `nvidia-smi` funcionando. **No se instala ni actualiza el controlador de video**.
- Para copiar al portapapeles del equipo local: terminal que acepte OSC 52.

Paquetes gestionados cuando faltan: `tmux`, `git`, `bc`, `procps`, `ncurses-term`, `ca-certificates` y `python3`.

## 🚀 Instalación rápida

En el repositorio, publica el instalador v2 con el nombre **`install_tmux.sh`** para conservar el enlace histórico. Descárgalo, revísalo y ejecútalo:

```bash
curl -fL --output install_tmux.sh \
  https://raw.githubusercontent.com/vNcAltamirano/tmux-setup/main/install_tmux.sh

bash install_tmux.sh --dry-run
bash install_tmux.sh
```

**Importante:** los comandos anteriores funcionarán después de subir el instalador v2 a la ruta indicada. No ejecutes el antiguo `install_tmux.sh` si todavía contiene `escape-time 10` y `mouse on`.

### Si ya tienes tmux configurado

Por seguridad, ejecutar el instalador **sin argumentos** respeta `~/.tmux.conf` cuando ya existe. Para reemplazarlo explícitamente, con respaldo:

```bash
bash install_tmux.sh --dry-run
bash install_tmux.sh --apply
```

El instalador no recarga automáticamente sesiones tmux activas. Si también quieres recargarlas:

```bash
bash install_tmux.sh --apply --reload
```

> En un servidor de producción con una configuración ya estable, ejecuta primero `--dry-run` y revisa el resultado antes de utilizar `--apply`.

## ⚙️ Opciones del instalador

| Opción | Descripción |
|---|---|
| `--dry-run` | Muestra diagnóstico y plan sin modificar archivos ni instalar paquetes. |
| `--apply` | Autoriza reemplazar `~/.tmux.conf` existente con respaldo previo. |
| `--reload` | Recarga tmux si hay un servidor activo y se llega a la fase de aplicación. |
| `--update-theme` | Actualiza Dracula con `git pull --ff-only` cuando existe un clon Git. |
| `--help` o `-h` | Muestra la ayuda del instalador. |

## ⌨️ Atajos principales

El prefijo predeterminado sigue siendo **`Ctrl+B`**. Presiona el prefijo, suéltalo y después presiona la segunda tecla.

| Acción | Atajo |
|---|---|
| Activar/desactivar mouse | `Ctrl+B` → `m` |
| Dividir panel lado a lado | `Ctrl+B` → `\|` |
| Dividir panel arriba/abajo | `Ctrl+B` → `-` |
| Moverse entre paneles | `Ctrl+B` → `h`, `j`, `k`, `l` |
| Redimensionar panel | `Ctrl+B` → `Alt+Flecha` |
| Entrar en modo copia | `Ctrl+B` → `y` o `[` |
| Iniciar selección en modo copia | `v` |
| Copiar selección | `y` |
| Pegar el buffer de tmux | `Ctrl+B` → `]` |
| Sincronizar escritura entre paneles | `Ctrl+B` → `e` |
| Recargar configuración | `Ctrl+B` → `r` |
| Desconectarse sin cerrar sesión | `Ctrl+B` → `d` |

Los atajos estándar de tmux para crear ventanas (`Ctrl+B` → `c`) y cambiar de ventana continúan disponibles.

## 📋 Copiar y pegar entre tmux y Windows Terminal

**Con el mouse desactivado:** selecciona texto con el mouse de Windows Terminal y utiliza `Ctrl+Shift+C`. Para pegar desde Windows, utiliza `Ctrl+Shift+V`.

**Con el mouse activado:** puedes manejar paneles con el mouse; para seleccionar texto directamente en Windows Terminal, generalmente puedes mantener `Shift` mientras arrastras.

**Con teclado dentro de tmux:** `Ctrl+B` → `y`, mueve el cursor, presiona `v`, selecciona y presiona `y`. Eso copia al buffer interno; la actualización del portapapeles local depende de OSC 52 y del terminal cliente.

Prueba directa del portapapeles desde **dentro de tmux**:

```bash
printf 'PRUEBA_PORTAPAPELES_TMUX\n' | tmux load-buffer -w -
```

Después pega con `Ctrl+V` en el Bloc de notas de Windows. Esta prueba se verificó con Windows Terminal y SSH en el entorno de referencia.

## 🖥️ Sesiones persistentes

```bash
# Crear una sesión
tmux new -s administracion

# Listar sesiones
tmux ls

# Reconectarse
tmux attach -t administracion
```

Para dejar una sesión activa y volver al shell, presiona `Ctrl+B` → `d`.

## 🧪 Validación tras instalar

Inicia una sesión y comprueba:

```bash
tmux new -s prueba

tmux -V
tmux show -sv escape-time
tmux show -gv mouse
tmux show -sv set-clipboard
tmux info | grep 'Ms:'
```

Valores esperados en una instalación compatible:

```text
escape-time: 200
mouse: off
set-clipboard: external
Ms: (string) ...
```

Los nombres de las opciones no necesariamente aparecen en las salidas: los comandos `show -v` normalmente muestran **solo el valor**. Si `Ms` aparece como `[missing]`, comprueba el terminal SSH y su soporte de OSC 52.

En equipos NVIDIA:

```bash
nvidia-smi -L
tmux show-options -gv @dracula-force-gpu
```

El valor esperado de la opción de Dracula es `NVIDIA`. La barra puede redondear la VRAM a GB.

## 🛡️ Seguridad y comportamiento

- El script **no cambia Zsh ni Vim** y no requiere instalar un entorno gráfico.
- Si existe `~/.tmux.conf`, se mantiene intacto salvo que utilices `--apply`.
- Antes de reemplazarlo, se genera un respaldo `~/.tmux.conf.backup-uio-AAAAMMDD-HHMMSS`.
- Si Dracula ya existe, se conserva; solo se actualiza con `--update-theme`.
- Si el directorio de Dracula existe pero está incompleto, el script se detiene **sin borrarlo**.
- La validación utiliza un socket tmux independiente y no ejecuta `kill-server` contra tu sesión habitual.
- La recarga de la sesión habitual es opcional mediante `--reload`.
- El instalador no garantiza compatibilidad automática de OSC 52 con todos los clientes SSH: requiere una prueba real de copiado.

## 🔍 Solución de problemas

| Síntoma | Comprobación / solución |
|---|---|
| Aparecen caracteres `^[[?...c` al iniciar tmux | Verificar `tmux show -sv escape-time`; esta versión establece `200`. |
| El mouse interfiere al copiar | Dejar `mouse off` o alternar mediante `Ctrl+B` → `m`. |
| El texto no llega a Windows | Comprobar `tmux info \| grep 'Ms:'` y ejecutar la prueba `load-buffer -w`. |
| Dracula indica `GPU unknown` | Verificar `nvidia-smi -L` y `@dracula-force-gpu`; el instalador selecciona NVIDIA cuando está disponible. |
| Zsh muestra `(anon): character not in range` | Revisar `locale -a` y que `LANG`/`LC_CTYPE` correspondan a un locale instalado; el instalador no altera `.zshrc`. |
| `tmux source-file` dice `no server running` | No hay sesión tmux activa; iniciar una con `tmux new -s administracion`. |

## 🔗 Referencias

- [tmux — repositorio oficial](https://github.com/tmux/tmux)
- [Dracula para tmux](https://github.com/dracula/tmux)
- [Windows Terminal](https://github.com/microsoft/terminal)

## 👨‍💻 Autor

**Vinicio Altamirano**  
Configuración y automatización para administración de servidores Linux, entornos Headless y herramientas de infraestructura audiovisual.

---

**TMUX UIO Setup v2.0** — Tema Dracula, sesiones persistentes, monitoreo NVIDIA y portapapeles SSH integrado.
