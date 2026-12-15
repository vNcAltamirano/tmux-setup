#!/usr/bin/env bash
# Instalador tmux UIO v2 - Ubuntu headless / SSH / Windows Terminal
# Configura tmux + Dracula; NO modifica Zsh, Vim, controladores ni servicios.
set -Eeuo pipefail

DRACULA_REPO='https://github.com/dracula/tmux.git'
DRACULA_DIR="$HOME/.tmux/dracula"
TMUX_CONF="$HOME/.tmux.conf"
DRY_RUN=0
RELOAD=0
UPDATE_THEME=0
FORCE_REPLACE=0

usage() {
  cat <<'HELP'
Uso: bash instalar_tmux_uio_v2.sh [opciones]
  --dry-run          Mostrar plan y diagnostico, sin instalar/modificar nada.
  --apply            Permitir reemplazar ~/.tmux.conf existente (con respaldo).
  --reload           Recargar sesiones tmux existentes tras aplicar; opcional.
  --update-theme     Actualizar Dracula via git pull --ff-only (opt-in).
  -h, --help         Mostrar esta ayuda.

Sin --apply, si ya existe ~/.tmux.conf, se conserva SIN CAMBIOS y el instalador
explica como aplicar la nueva configuracion. En una instalacion nueva, aplica
automaticamente. Nunca toca ~/.zshrc, ~/.vimrc ni drivers NVIDIA.
HELP
}

while (($#)); do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --apply) FORCE_REPLACE=1 ;;
    --reload) RELOAD=1 ;;
    --update-theme) UPDATE_THEME=1 ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Opcion no reconocida: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

say() { printf '%s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1; }

[[ "${EUID}" -ne 0 ]] || die 'Ejecutalo como tu usuario normal (no con sudo).'
need apt-get || die 'Requiere Ubuntu/Debian con apt-get.'
[[ -r /etc/os-release ]] && . /etc/os-release
[[ "${ID:-}" == 'ubuntu' || "${ID_LIKE:-}" == *ubuntu* || "${ID:-}" == 'debian' ]] || die 'Sistema no compatible: requiere Ubuntu/Debian.'

say '=== TMUX UIO v2 / PLAN ==='
say "Usuario: $USER | HOME: $HOME"
say "Configuracion: $TMUX_CONF"
say "Dracula: $DRACULA_DIR"
say 'Conserva: ~/.zshrc, ~/.vimrc, drivers, servicios, sesiones tmux.'

packages=(tmux git bc procps ncurses-term ca-certificates python3)
missing=()
for p in "${packages[@]}"; do
  if ! dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed'; then
    missing+=("$p")
  fi
done
if ((${#missing[@]})); then
  say "Paquetes faltantes: ${missing[*]}"
else
  say 'Paquetes base: ya instalados.'
fi
if [[ -e "$TMUX_CONF" && "$FORCE_REPLACE" -eq 0 ]]; then
  say 'AVISO: Ya existe ~/.tmux.conf; se respetara salvo que uses --apply.'
fi
if [[ "$DRY_RUN" -eq 1 ]]; then
  if need tmux; then tmux -V; fi
  if need nvidia-smi && nvidia-smi -L >/dev/null 2>&1; then
    say 'GPU: NVIDIA disponible; se utilizara @dracula-force-gpu.'
  else
    say 'GPU: NVIDIA no disponible; Dracula mostrara CPU/RAM/hora.'
  fi
  say 'DRY_RUN: sin cambios.'
  exit 0
fi

if ((${#missing[@]})); then
  if need sudo; then SUDO=(sudo); else die 'Se necesita sudo para instalar paquetes.'; fi
  say 'Instalando paquetes faltantes...'
  "${SUDO[@]}" apt-get update
  "${SUDO[@]}" apt-get install -y --no-install-recommends "${missing[@]}"
fi
need tmux || die 'tmux no disponible despues de instalar.'
need git || die 'git no disponible despues de instalar.'

# Requiere tmux 3.2+ para terminal-features con clipboard/RGB.
version="$(tmux -V | awk '{print $2}')"
if ! awk -v v="$version" 'BEGIN { split(v,a,"."); exit !((a[1]+0)>3 || ((a[1]+0)==3 && (a[2]+0)>=2)) }'; then
  die "tmux $version es demasiado antiguo; se requiere tmux 3.2+."
fi

mkdir -p "$HOME/.tmux"
if [[ -f "$DRACULA_DIR/dracula.tmux" ]]; then
  say 'Dracula: encontrado, conservando instalacion existente.'
  if [[ "$UPDATE_THEME" -eq 1 ]]; then
    [[ -d "$DRACULA_DIR/.git" ]] || die 'Dracula existe sin .git; actualizacion cancelada.'
    git -C "$DRACULA_DIR" pull --ff-only
  fi
elif [[ -e "$DRACULA_DIR" ]]; then
  die "Existe $DRACULA_DIR pero falta dracula.tmux. No se borro; revisa manualmente."
else
  say 'Clonando tema Dracula...'
  git clone --depth=1 "$DRACULA_REPO" "$DRACULA_DIR"
fi

TERM_INSIDE='tmux-256color'
if ! infocmp tmux-256color >/dev/null 2>&1; then
  say 'Aviso: tmux-256color no disponible; usando screen-256color.'
  TERM_INSIDE='screen-256color'
fi

NVIDIA=0
if need nvidia-smi && nvidia-smi -L >/dev/null 2>&1; then
  NVIDIA=1
  say 'NVIDIA detectada: activando indicadores de GPU, VRAM y potencia.'
else
  say 'Sin NVIDIA operativa: configurando CPU, RAM y hora.'
fi

stage="$(mktemp "${TMPDIR:-/tmp}/tmux-uio.XXXXXX")"
validation="$(mktemp "${TMPDIR:-/tmp}/tmux-uio-check.XXXXXX")"
socket="uio-check-$$"
cleanup() {
  tmux -L "$socket" kill-server >/dev/null 2>&1 || true
  rm -f "$stage" "$validation"
}
trap cleanup EXIT

# Configuracion completa y autocontenida: NO requiere archivos en .zshrc.
cat > "$stage" <<EOF
# TMUX UIO v2 - Ubuntu Headless / Windows Terminal / SSH
# Config validada: escape-time=200, mouse=off, OSC52=external.
set -sg escape-time 200
set -sg repeat-time 300
set -g mouse off
set -g history-limit 100000
set -g focus-events on
set -g renumber-windows on
set -g display-time 1500
set -g status on
set -g status-interval 5
set -g status-left-length 80
set -g status-right-length 180
set -g default-terminal "$TERM_INSIDE"
set -as terminal-features ',xterm*:RGB:clipboard'
set -s set-clipboard external
set -g allow-passthrough off
setw -g mode-keys vi

# Mouse: prefijo Ctrl+B, luego m.
bind-key m set-option -g mouse \\; display-message "Mouse: #{?mouse,ON,OFF}"

# Splits, heredan el directorio actual.
bind-key '|' split-window -h -c "#{pane_current_path}"
bind-key '-' split-window -v -c "#{pane_current_path}"
unbind-key '"'
unbind-key '%'

# Navegacion estilo Vim.
bind-key -r h select-pane -L
bind-key -r j select-pane -D
bind-key -r k select-pane -U
bind-key -r l select-pane -R
bind-key -r C-h select-pane -L
bind-key -r C-j select-pane -D
bind-key -r C-k select-pane -U
bind-key -r C-l select-pane -R

# Redimensionamiento.
bind-key -r M-Left resize-pane -L 5
bind-key -r M-Right resize-pane -R 5
bind-key -r M-Up resize-pane -U 2
bind-key -r M-Down resize-pane -D 2

# Modo copia: Ctrl+B y; v selecciona; y copia; Ctrl+B ] pega.
bind-key y copy-mode
bind-key '[' copy-mode
bind-key ']' paste-buffer
bind-key -T copy-mode-vi v send-keys -X begin-selection
bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel

# Sincronizar paneles con Ctrl+B e.
bind-key e set-window-option synchronize-panes

# Estilos basicos, Dracula los completa.
set -g status-style 'bg=#282a36,fg=#f8f8f2'
set -g pane-border-style 'fg=#44475a'
set -g pane-active-border-style 'fg=#bd93f9'
set -g message-style 'bg=#44475a,fg=#f8f8f2'
set -g status-left '#[bold]#S '
set -g status-right '%Y-%m-%d %H:%M '
setw -g window-status-format ' #I:#W '

# Dracula
set -g @dracula-show-powerline true
set -g @dracula-show-flags true
set -g @dracula-refresh-rate 5
set -g @dracula-show-empty-plugins true
set -g @dracula-time-format '%D %r'
EOF

if [[ "$NVIDIA" -eq 1 ]]; then
  cat >> "$stage" <<'EOF'
set -g @dracula-force-gpu "NVIDIA"
set -g @dracula-plugins "gpu-power-draw gpu-usage gpu-ram-usage cpu-usage ram-usage time"
EOF
else
  cat >> "$stage" <<'EOF'
set -g @dracula-plugins "cpu-usage ram-usage time"
EOF
fi

cat >> "$stage" <<'EOF'
if-shell '[ -f ~/.tmux/dracula/dracula.tmux ]' \
  'run-shell ~/.tmux/dracula/dracula.tmux'

# Indicador de sincronizacion despues de Dracula.
setw -g window-status-current-format '#{?pane_synchronized,#[bg=#ff5555]#[fg=#282a36] SYNC ,}#[fg=#282a36,bg=#50fa7b,bold] #I:#W #[default]'

# Recarga manual: Ctrl+B r.
bind-key r source-file ~/.tmux.conf \; display-message "TMUX CONFIG RELOADED"
EOF

# Preflight aislado SIN cargar Dracula: evita que sus scripts toquen
# accidentalmente el socket por defecto durante la validacion.
python3 - "$stage" "$validation" <<'PY'
from pathlib import Path
import sys
src=Path(sys.argv[1]).read_text().splitlines()
out=[]
skip=False
for line in src:
    if line.startswith("if-shell '[ -f ~/.tmux/dracula/dracula.tmux ]'"):
        skip=True
        continue
    if skip:
        skip=False
        continue
    out.append(line)
Path(sys.argv[2]).write_text('\n'.join(out)+'\n')
PY

say 'Validando opciones en servidor tmux aislado...'
tmux -L "$socket" -f "$validation" new-session -d -s test
[[ "$(tmux -L "$socket" show -sv escape-time)" == '200' ]] || die 'escape-time no valido.'
[[ "$(tmux -L "$socket" show -gv mouse)" == 'off' ]] || die 'mouse no valido.'
[[ "$(tmux -L "$socket" show -sv set-clipboard)" == 'external' ]] || die 'clipboard no valido.'
tmux -L "$socket" kill-server
say 'VALIDACION PASS: escape-time=200, mouse=off, clipboard=external.'

if [[ -e "$TMUX_CONF" && "$FORCE_REPLACE" -eq 0 ]]; then
  if cmp -s "$stage" "$TMUX_CONF"; then
    say 'CONFIG PASS: ~/.tmux.conf ya coincide. No se modifica.'
  else
    say 'CONFIG CONSERVADA: ~/.tmux.conf ya existe.'
    say "Para reemplazarla con respaldo: bash $0 --apply"
    exit 0
  fi
elif [[ -e "$TMUX_CONF" ]] && cmp -s "$stage" "$TMUX_CONF"; then
  say 'CONFIG PASS: ~/.tmux.conf ya coincide. No se modifica.'
else
  if [[ -e "$TMUX_CONF" ]]; then
    stamp="$(date +%Y%m%d-%H%M%S)"
    backup="$TMUX_CONF.backup-uio-$stamp"
    cp -a "$TMUX_CONF" "$backup"
    say "RESPALDO: $backup"
  fi
  chmod 600 "$stage"
  cp "$stage" "$TMUX_CONF"
  say "INSTALADA: $TMUX_CONF"
fi

if [[ "$RELOAD" -eq 1 ]]; then
  if tmux list-sessions >/dev/null 2>&1; then
    tmux source-file "$TMUX_CONF"
    say 'Recarga solicitada y ejecutada sobre la instancia tmux por defecto.'
  else
    say 'Sin servidor tmux activo; los cambios se aplicaran al crear sesion.'
  fi
else
  say 'No se recargaron sesiones tmux existentes (usar --reload si se desea).'
fi
say 'RESULT: TMUX_UIO_V2_OK'
say 'Verificar dentro de tmux: tmux show -sv escape-time; tmux show -gv mouse; tmux show -sv set-clipboard'
