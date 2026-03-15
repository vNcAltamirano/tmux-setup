#!/usr/bin/env bash
set -euo pipefail

# ====== Config ======
DRACULA_REPO="https://github.com/dracula/tmux"
DRACULA_DIR="${HOME}/.tmux/dracula"
TMUX_CONF="${HOME}/.tmux.conf"
UPTIME_SCRIPT="${HOME}/.tmux-uptime"

# ====== Helpers ======
backup_if_exists() {
  local f="$1"
  if [[ -e "$f" ]]; then
    local ts
    ts="$(date +%Y%m%d-%H%M%S)"
    cp -a "$f" "${f}.bak-${ts}"
    echo "Backup creado: ${f}.bak-${ts}"
  fi
}

need_cmd() { command -v "$1" >/dev/null 2>&1; }

# ====== 1) Paquetes base ======
echo "[1/6] Instalando paquetes base..."
if need_cmd sudo; then SUDO="sudo"; else SUDO=""; fi
$SUDO apt-get update -y
$SUDO apt-get install -y --no-install-recommends \
  tmux git curl ca-certificates ncurses-bin

# ====== 2) Tema Dracula ======
echo "[2/6] Instalando tema Dracula para tmux..."
mkdir -p "${HOME}/.tmux"
if [[ -d "${DRACULA_DIR}/.git" ]]; then
  git -C "${DRACULA_DIR}" pull --ff-only
else
  rm -rf "${DRACULA_DIR}" || true
  git clone --depth=1 "${DRACULA_REPO}" "${DRACULA_DIR}"
fi

# ====== 3) terminfo tmux-256color (TrueColor) ======
echo "[3/6] Verificando terminfo tmux-256color..."
if ! infocmp -x tmux-256color >/dev/null 2>&1; then
  echo "  No existe tmux-256color. Compilando terminfo local..."
  cat > /tmp/tmux-256color.terminfo <<'EOF'
tmux-256color|tmux with 256 colors and truecolor,
  use=screen-256color,
  Tc,
EOF
  tic -x -o "${HOME}/.terminfo" /tmp/tmux-256color.terminfo
  echo "  terminfo instalado en ~/.terminfo"
else
  echo "  terminfo tmux-256color OK."
fi

# ====== 4) Script ~/.tmux-uptime ======
echo "[4/6] Creando script ~/.tmux-uptime..."
backup_if_exists "${UPTIME_SCRIPT}"
cat > "${UPTIME_SCRIPT}" <<'EOF'
#!/bin/bash
uptime | awk -F'( |,|:)+' '
{
    for (i=1; i<=NF; i++) {
        if ($i == "up") {
            if ($(i+2) == "min" || $(i+2) == "mins")
                up="up: " $(i+1) "m |";
            else if ($(i+2) == "days")
                up="up:" $(i+1) "d," $(i+3) "H," $(i+4) "m |";
            else
                up="up:" $(i+1) "H," $(i+2) "m |";
        }
        if ($i == "user" || $i == "users")
            users="usr:" $(i-1);
    }
    print up, users;
}'
EOF
chmod +x "${UPTIME_SCRIPT}"

# ====== 5) tmux.conf (tu configuración final) ======
echo "[5/6] Escribiendo ~/.tmux.conf..."
backup_if_exists "${TMUX_CONF}"
cat > "${TMUX_CONF}" <<'EOF'
##### Básicos last update(15/03/2026)
set -g mouse on
set -g history-limit 100000
set -g escape-time 10              # menos lag con <Esc> en Vim
setw -g aggressive-resize on
set -sg repeat-time 300
set -g focus-events on
set -g renumber-windows on
set -g display-time 1500
#set -g bell-action none          # <- silencia bell
#set -g visual-bell off           # <- sin parpadeo

##### Colores (TrueColor) y TERM
# Opción universal y segura:
set -g default-terminal "screen-256color"
set -ga terminal-overrides ',xterm-256color:Tc,screen-256color:Tc'
# Opción moderna (si tienes terminfo para tmux-256color):
# set -g default-terminal "tmux-256color"
# set -ga terminal-overrides ',*:Tc'

##### Portapapeles / OSC52 (tmux ≥ 3.2)
set -g set-clipboard on

##### Barra de estado (placeholder simple; el tema la sobrescribe)
set -g status on
set -g status-interval 5
set -g status-left-length 40
set -g status-right-length 100
set -g status-left  "#[bold]#S "
set -g status-right "%Y-%m-%d %H:%M "
setw -g window-status-current-format "#[bold]*#I:#W*"
setw -g window-status-format         " #I:#W "

##### Splits rápidos
bind | split-window -h
bind - split-window -v
unbind '"'
unbind %

##### Navegación de panes (coexiste con vim-tmux-navigator)
bind -r h select-pane -L
bind -r j select-pane -D
bind -r k select-pane -U
bind -r l select-pane -R
bind -r C-h select-pane -L
bind -r C-j select-pane -D
bind -r C-k select-pane -U
bind -r C-l select-pane -R

##### Redimensionar panes con Alt+Flechas
bind -r M-Left  resize-pane -L 5
bind -r M-Right resize-pane -R 5
bind -r M-Up    resize-pane -U 2
bind -r M-Down  resize-pane -D 2

##### Modo copia estilo vi
setw -g mode-keys vi
bind -T copy-mode-vi v  send -X begin-selection
bind -T copy-mode-vi C-v send -X rectangle-toggle
bind -T copy-mode-vi y  send -X copy-selection-and-cancel

##### Sincronizar Paneles
bind e set-window-option synchronize-panes
##### Cambiar color de paneles a rojo cuando la sincronización está activa
set-option -gw window-status-current-format '#{?pane_synchronized,#[bg=red],}#I:#W'

##### Bracketed paste / passthrough
# ¡OJO! Esto puede causar el eco de secuencias en algunos prompts/temas.
# set -g allow-passthrough on      # <- mejor off salvo que lo necesites
if-shell 'test $(echo "$(tmux -V | cut -d" " -f2 | tr -d "a-z") >= 3.3" | bc) -eq 1' \
  "set -g allow-passthrough on"

##### ----- Config del tema Dracula -----
#set -g @dracula-show-flags true
#set -g @dracula-show-battery false
#set -g @dracula-show-powerline true
#set -g @dracula-show-left-icon session
#set -g @dracula-refresh-rate 5
#set -g @dracula-border-contrast false
#set -g @dracula-show-empty-plugins true #default true
# Uso de los plugings de tmux
# default en videoserver:
#este necesita los script instalados en "~/.tmux/dracula/scripts/{uptime.sh,attached_clients.sh}" 
#set -g @dracula-show-left-icon "#H | #(~/.tmux/dracula/scripts/uptime.sh) | #(~/.tmux/dracula/scripts/attached_clients.sh) "
#set -g @dracula-plugins "gpu-power-draw gpu-usage gpu-ram-usage cpu-usage ram-usage time"
#set -g @dracula-time-format "%D %r"
#set -g @dracula-uptime-colors "yellow  dark_gray"
#set -g @dracula-attached-clients-colors "light_purple  dark_gray"

# mínimo para pantallas pequeñas
set -g @dracula-show-flags true
set -g @dracula-refresh-rate 5
set -g @dracula-border-contrast true
set -g @dracula-show-battery true
# powerline
set -g @dracula-show-powerline true
# Left Icon
set -g @dracula-show-left-icon "#(~/.tmux/dracula/scripts/cwd.sh)  #S"
# Plugings
set -g @dracula-plugins "synchronize-panes battery"
set -g @dracula-synchronize-panes-label "Sync"

# Cargar el tema (solo si existe la carpeta)
if-shell '[ -f ~/.tmux/dracula/dracula.tmux ]' \
  'run-shell ~/.tmux/dracula/dracula.tmux'


EOF

# ====== 6) Recargar tmux si está corriendo ======
echo "[6/6] Recargando configuración de tmux..."
if tmux start-server >/dev/null 2>&1; then
  tmux source-file "${TMUX_CONF}" || true
fi

echo
echo "✅ Instalación completada."
echo "   - Config: ${TMUX_CONF}"
echo "   - Uptime: ${UPTIME_SCRIPT}"
echo "   - Tema:   ${DRACULA_DIR}"
echo
echo "Tips:"
echo "  • Si estabas dentro de tmux, la config ya se recargó."
echo "  • Si no, abre tmux y listo:  tmux"
echo "  • Para verificar TrueColor:  echo \$TERM ; infocmp -x tmux-256color >/dev/null && echo OK"
echo "  • Plugins GPU pueden mostrar N/A si no hay NVIDIA (normal en servidores headless)."
