#!/usr/bin/env bash
set -e

function main() {
  sudo -v

  install_packages
  install_fonts
  configure_sway
  configure_caffeinate
  configure_swaylock
  configure_keyremap
  configure_touchpad
  configure_dark_mode
  configure_quickshell
  configure_terminal
  configure_zed
  configure_file_manager
  configure_profile
  configure_applications
  configure_background
  configure_notification
  configure_power_management
  configure_sddm
  finish
}

function install_packages() {
  echo "==> Install packages."
  sudo pacman -S --noconfirm --needed \
    foot                   `# terminal emulator` \
    brightnessctl          `# brightness control` \
    batsignal              `# battery notifications` \
    upower                 `# critical battery protection` \
    power-profiles-daemon  `# battery performance profiles` \
    chromium               `# web browser` \
    grim                   `# screenshot tool` \
    mako                   `# notification daemon` \
    mpv                    `# media player` \
    slurp                  `# screen region selector` \
    sway                   `# Wayland compositor` \
    swaybg                 `# wallpaper utility` \
    swayidle               `# idle manager` \
    swaylock               `# screen locker` \
    touchegg               `# touchpad gestures` \
    quickshell             `# Wayland desktop shell` \
    wl-clipboard           `# clipboard tools` \
    xdg-desktop-portal-wlr `# Wayland desktop portal` \
    xdg-utils              `# desktop utilities` \
    xdg-user-dirs          `# user directory setup` \
    zathura                `# document viewer` \
    zathura-pdf-mupdf      `# Zathura PDF support` \
    luciole                `# file manager` \
    gvfs                   `# trash and remote folders` \
    gvfs-smb               `# SMB network shares` \
    breeze                 `# dark theme for KDE/Qt applications` \
    imv                    `# image viewer` \
    mpv-mpris              `# MPV media integration` \
    unicode-emoji          `# Unicode emoji catalogue` \
    libnotify              `# notification tools` \
    keyd                   `# key remap` \
    sddm                   `# graphical login manager` \
    qt6-svg                `# SDDM theme icons` \
    vulkan-intel           `# Intel Vulkan driver for Zed` \
    zed                    `# code editor` \
    pacman-contrib         `# checkupdates for the Update tab` \
  &> /dev/null
}

function install_fonts() {
  echo "==> Install fonts."
  sudo pacman -S --noconfirm --needed \
    adobe-source-code-pro-fonts \
    noto-fonts \
    noto-fonts-cjk \
    noto-fonts-emoji \
    noto-fonts-extra \
    ttf-dejavu \
    ttf-fira-code \
    ttf-hack \
    ttf-hack-nerd \
    ttf-jetbrains-mono \
    ttf-jetbrains-mono-nerd \
    ttf-liberation \
    ttf-roboto \
  &> /dev/null

  sudo fc-cache --force &> /dev/null
}

function configure_sway() {
  echo "==> Configure sway."

  mkdir -p "$HOME"/.config/sway/
  mkdir -p "$HOME"/.config/sway/scripts

  wget --quiet --output-document="$HOME/.config/sway/config" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/config"

}

function configure_caffeinate() {
  echo "==> Configure caffeinate."

  sudo wget --quiet --output-document="/etc/profile.d/caffeinate.sh" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/scripts/caffeinate.sh"
}

function configure_swaylock() {
  echo "==> Configure swaylock."

  mkdir -p "$HOME"/.config/swaylock/
  wget --quiet --output-document="$HOME/.config/swaylock/config" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/swaylock.conf"

  mkdir -p "$HOME"/.icons/arch-hidden/cursors
  wget --quiet --output-document="$HOME/.icons/arch-hidden/index.theme" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/cursor/index.theme"
  wget --quiet --output-document="$HOME/.icons/arch-hidden/cursors/default" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/cursor/default"
  ln -sf default "$HOME"/.icons/arch-hidden/cursors/left_ptr
}

function configure_keyremap() {
  echo "==> Configure key remap."

  if grep -q "^Apple" /sys/class/dmi/id/sys_vendor 2>/dev/null; then
    sudo mkdir -p /etc/keyd
    sudo wget --quiet --output-document="/etc/keyd/default.conf" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/keyd.conf"
    sudo systemctl enable --now keyd &> /dev/null
    sudo keyd reload &> /dev/null
  fi
}

function configure_touchpad() {
  echo "==> Configure touchpad."

  sudo mkdir -p /etc/sway/config.d
  sudo wget --quiet --output-document="/etc/sway/config.d/60-touchpad.conf" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/touchpad.conf"
}

function configure_dark_mode() {
  echo "==> Configure dark mode."

  # Without a session bus (run from a TTY or over SSH) a temporary one is started;
  # its daemon logs every service it activates, so keep it quiet.
  if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' &> /dev/null
    gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' &> /dev/null
  else
    dbus-run-session -- gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' &> /dev/null
    dbus-run-session -- gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' &> /dev/null
  fi

  mkdir -p "$HOME"/.config
  cat > "$HOME"/.config/kdeglobals << 'EOF'
[General]
ColorScheme=BreezeDark
widgetStyle=Breeze

[Icons]
Theme=breeze-dark
EOF

  mkdir -p "$HOME"/.config/environment.d
  cat > "$HOME"/.config/environment.d/qt.conf << 'EOF'
QT_QPA_PLATFORMTHEME=xdgdesktopportal
EOF
}

function configure_terminal() {
  mkdir -p "$HOME"/.config/foot/
  wget --quiet --output-document="$HOME/.config/foot/foot.ini" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/foot.ini"
}

function configure_zed() {
  echo "==> Configure Zed."

  mkdir -p "$HOME"/.config/zed
  wget --quiet --output-document="$HOME/.config/zed/settings.json" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/zed/settings.json"
}

function configure_file_manager() {
  echo "==> Configure Luciole."

  mkdir -p "$HOME"/.config/luciole "$HOME"/.local/share/dbus-1/services
  wget --quiet --output-document="$HOME/.config/luciole/config.toml" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/luciole/config.toml"
  wget --quiet --output-document="$HOME/.config/luciole/colors.toml" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/luciole/colors.toml"
  wget --quiet --output-document="$HOME/.local/share/dbus-1/services/org.freedesktop.FileManager1.service" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/luciole/org.freedesktop.FileManager1.service"
}

function configure_profile() {
  echo "==> Configure shell profile."

  cat << 'EOF' | sudo tee /etc/profile.d/sway.sh > /dev/null
o() { luciole "${1:-.}" &> /dev/null & disown; }
alias copy='wl-copy'
alias update-os="$HOME/.config/sway/scripts/update-os.sh"
EOF

  # Lets the launcher's Update tab ask for the password once per update.
  sudo wget --quiet --output-document="/etc/polkit-1/rules.d/50-pacman.rules" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/polkit/50-pacman.rules"
}

function rename_application() {
  local source="/usr/share/applications/$1"
  local target="$HOME/.local/share/applications/$1"

  [ -f "$source" ] || return 0
  sed "/^\[Desktop Entry\]$/,/^\[Desktop Action/{ s/^Name=.*/Name=$2/; /^Name\[/d; }" \
    "$source" > "$target"
}

function configure_applications() {
  echo "==> Configure application entries."

  local source_dir="/usr/share/applications"
  local target_dir="$HOME/.local/share/applications"
  local application
  local applications=(
    avahi-discover.desktop
    bssh.desktop
    bvnc.desktop
    com.google.Chrome.desktop
    footclient.desktop
    foot-server.desktop
    google-chrome.desktop
    imv-dir.desktop
    links.desktop
    lstopo.desktop
    nautilus-autorun-software.desktop
    org.gnome.Nautilus.desktop
    org.gnupg.pinentry-qt.desktop
    org.pulseaudio.pavucontrol.desktop
    org.pwmt.zathura.desktop
    org.pwmt.zathura-pdf-mupdf.desktop
    qv4l2.desktop
    qvidcap.desktop
    user-dirs-update-gtk.desktop
    xdg-desktop-portal-gtk.desktop
    xgps.desktop
    xgpsspeed.desktop
  )

  mkdir -p "$target_dir"

  for application in "${applications[@]}"; do
    [ -f "$source_dir/$application" ] || continue
    sed '/^NoDisplay=/d; /^\[Desktop Entry\]$/a NoDisplay=true' \
      "$source_dir/$application" > "$target_dir/$application"
  done

  rename_application chromium.desktop "Web Browser"
  rename_application dev.noctalia.luciole.desktop "File Browser"
  rename_application foot.desktop "Terminal"
  rename_application mpv.desktop "Video Player"

  rm -f "$target_dir/mimeinfo.cache"

  env -u BROWSER xdg-settings set default-web-browser chromium.desktop

  xdg-mime default org.pwmt.zathura-pdf-mupdf.desktop application/pdf
  xdg-mime default dev.noctalia.luciole.desktop inode/directory
  local image_types
  IFS=';' read -ra image_types < <(sed -n 's/^MimeType=//p' /usr/share/applications/imv.desktop)
  xdg-mime default imv.desktop "${image_types[@]}"
}

function configure_background() {
  echo "==> Configure background."

  mkdir -p "${HOME}/Pictures/"
  wget --quiet --output-document="${HOME}/Pictures/wallpaper.jpg" "https://raw.githubusercontent.com/nicola-strappazzon/arch/refs/heads/main/sway/wallpaper/apple-grass-blades.jpg"
}

function configure_quickshell() {
  echo "==> Configure quickshell."

  local file
  local qml=(
    shell.qml
    bar.qml
    launcher.qml
    Applications.qml
    Session.qml
    Help.qml
    emoji-picker.qml
    LevelTooltip.qml
    network.qml
    calendar.qml
    polkit.qml
    Update.qml
    Updater.qml
    screensaver.qml
  )
  local calculator=(
    shell.qml
    Engine.qml
    logic.js
    Theme.qml
    Display.qml
    Key.qml
  )
  local scripts=(
    network.sh
    battery.sh
    quickshell.sh
    mic-mute.sh
    mako.sh
    window-cycle.sh
    lock.sh
    update-os.sh
  )

  mkdir -p "$HOME"/.config/quickshell/calculator "$HOME"/.config/sway/scripts "$HOME"/.local/share/applications

  for file in "${qml[@]}"; do
    wget --quiet --output-document="$HOME/.config/quickshell/$file" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/quickshell/$file"
  done

  for file in "${scripts[@]}"; do
    wget --quiet --output-document="$HOME/.config/sway/scripts/$file" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/scripts/$file"
    chmod +x "$HOME/.config/sway/scripts/$file"
  done

  for file in "${calculator[@]}"; do
    wget --quiet --output-document="$HOME/.config/quickshell/calculator/$file" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/quickshell/calculator/$file"
  done

  cat > "$HOME/.local/share/applications/calculator.desktop" << EOF
[Desktop Entry]
Type=Application
Name=Calculator
Comment=Basic calculator
Icon=accessories-calculator
Exec=quickshell --no-duplicate --path $HOME/.config/quickshell/calculator
Categories=Utility;Calculator;
EOF
}

function configure_notification() {
  echo "==> Configure notification."

  mkdir -p "$HOME"/.config/mako/
  wget --quiet --output-document="$HOME/.config/mako/config" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/mako.conf"
}

function configure_power_management() {
  echo "==> Configure power management."

  mkdir -p "$HOME"/.config
  wget --quiet --output-document="$HOME/.config/batsignal" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/power/batsignal.conf"

  sudo mkdir -p /etc/UPower /etc/systemd/logind.conf.d
  sudo wget --quiet --output-document="/etc/UPower/UPower.conf" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/power/UPower.conf"
  sudo wget --quiet --output-document="/etc/systemd/logind.conf.d/60-battery.conf" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/power/logind.conf"
  sudo systemctl enable upower.service &> /dev/null
  sudo systemctl restart upower.service
  sudo systemctl enable --now power-profiles-daemon.service &> /dev/null
  # logind reads the lid policy on the next boot.
}

function configure_sddm() {
  echo "==> Configure SDDM."

  local file
  local files=(
    Main.qml
    theme.conf
    metadata.desktop
    login.svg
    power.svg
    reboot.svg
    sleep.svg
  )

  sudo mkdir -p /usr/share/sddm/themes/login /etc/sddm.conf.d

  for file in "${files[@]}"; do
    sudo wget --quiet --output-document="/usr/share/sddm/themes/login/$file" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/sddm/$file"
  done

  # The same wallpaper as the desktop. SDDM cannot read the home folder, so it lives in the theme.
  sudo wget --quiet --output-document="/usr/share/sddm/themes/login/background.jpg" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/wallpaper/apple-grass-blades.jpg"
  sudo wget --quiet --output-document="/etc/sddm.conf.d/10-login.conf" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/sddm/sddm.conf"
  sudo systemctl enable sddm.service &> /dev/null
}

function finish() {
  xdg-user-dirs-update

  if [ -n "$SWAYSOCK" ]; then
    swaymsg reload 2>/dev/null || true
    makoctl reload 2>/dev/null || true
  fi

  sudo -k

  echo "Installation complete."
}

main
