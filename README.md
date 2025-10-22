# 🧠 Tmux Setup Automático (Ubuntu Server 22.04+)

Este repositorio contiene un **script de instalación automática** para configurar `tmux` con el tema **Dracula** y una serie de optimizaciones creadas por **Vinicio Altamirano**.

Incluye:

- 🎨 Tema [Dracula](https://github.com/dracula/tmux)
- ⚡ Soporte **TrueColor** (`tmux-256color`)
- 🖱️ Ratón habilitado
- 🪟 Splits y navegación tipo Vim
- 🧩 Barra de estado avanzada con CPU, RAM, GPU, uptime y hora
- 🧾 Script personalizado `~/.tmux-uptime`
- 💾 Backups automáticos de configuraciones previas

---

## 🚀 Instalación rápida

Ejecuta este comando en tu servidor Ubuntu 22.04+:

```bash
curl -fsSL https://raw.githubusercontent.com/vNcAltamirano/tmux-setup/main/install_tmux.sh | bash
