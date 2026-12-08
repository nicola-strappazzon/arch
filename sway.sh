#!/usr/bin/env bash

function main() {
  install_packages
  install_fonts
  configure_sway
  configure_dark_mode
  configure_quickshell || return 1
  configure_terminal
  configure_applications
  configure_background
  configure_notification
  configure_calendar
  finish
}

function install_packages() {
  echo "==> Install packages."
  sudo pacman -S --noconfirm --needed \
    foot                   `# terminal emulator` \
    brightnessctl          `# brightness control` \
    chromium               `# web browser` \
    grim                   `# screenshot tool` \
    lxqt-policykit         `# authentication agent` \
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
    nautilus               `# file manager` \
    nautilus-python        `# Nautilus Python extensions` \
    breeze                 `# dark theme for KDE/Qt applications` \
    imv                    `# image viewer` \
    mpv-mpris              `# MPV media integration` \
    unicode-emoji          `# Unicode emoji catalogue` \
    libnotify              `# notification tools` \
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

  cat > "$HOME"/.config/sway/config << 'EOF'
font pango:JetBrains Mono 12

#
# Logo key. Use Mod1 for Alt.
set $mod Mod4
# Home row direction keys, like vim
set $left h
set $down j
set $up k
set $right l
# Your preferred terminal emulator
set $term foot
# Your preferred application launcher
set $menu qs ipc call launcher toggle

### Idle configuration
exec swayidle -w \
  timeout 120 'swaylock -f -c 002b36' \
  timeout 300 'swaymsg "output * power off"' \
  resume 'swaymsg "output * power on"' \
  before-sleep 'swaylock -f -c 002b36'

### Key bindings
#
# Basics:
#
    # Start a terminal
    bindsym $mod+Return exec $term

    # Kill focused window
    bindsym $mod+Shift+q kill

    # Start your launcher
    bindsym $mod+space exec $menu

    # Show keyboard shortcuts and command help
    bindsym F1 exec qs ipc call help toggle

    # Search and copy an emoji to the clipboard
    bindsym $mod+period exec qs ipc call emojis toggle

    # Drag floating windows by holding down $mod and left mouse button.
    # Resize them with right mouse button + $mod.
    # Despite the name, also works for non-floating windows.
    # Change normal to inverse to use left mouse button for resizing and right
    # mouse button for dragging.
    floating_modifier $mod normal

    # Reload the configuration file
    bindsym $mod+Shift+c reload

    # Exit sway (logs you out of your Wayland session)
    bindsym $mod+Shift+e exec qs ipc call power toggle

    # Screenshot
    bindsym $mod+Shift+p exec grim

    # screenshot region
    bindsym $mod+Shift+o exec slurp
#
# Moving around:
#
    # Move your focus around
    bindsym $mod+$left focus left
    bindsym $mod+$down focus down
    bindsym $mod+$up focus up
    bindsym $mod+$right focus right
    # Or use $mod+[up|down|left|right]
    bindsym $mod+Left focus left
    bindsym $mod+Down focus down
    bindsym $mod+Up focus up
    bindsym $mod+Right focus right

    # Move the focused window with the same, but add Shift
    bindsym $mod+Shift+$left move left
    bindsym $mod+Shift+$down move down
    bindsym $mod+Shift+$up move up
    bindsym $mod+Shift+$right move right
    # Ditto, with arrow keys
    bindsym $mod+Shift+Left move left
    bindsym $mod+Shift+Down move down
    bindsym $mod+Shift+Up move up
    bindsym $mod+Shift+Right move right
#
# Workspaces:
#
    # Switch to workspace
    bindsym $mod+1 workspace number 1
    bindsym $mod+2 workspace number 2
    bindsym $mod+3 workspace number 3
    bindsym $mod+4 workspace number 4
    bindsym $mod+5 workspace number 5
    bindsym $mod+6 workspace number 6
    bindsym $mod+7 workspace number 7
    bindsym $mod+8 workspace number 8
    bindsym $mod+9 workspace number 9
    bindsym $mod+0 workspace number 10
    # Move focused container to workspace
    bindsym $mod+Shift+1 move container to workspace number 1
    bindsym $mod+Shift+2 move container to workspace number 2
    bindsym $mod+Shift+3 move container to workspace number 3
    bindsym $mod+Shift+4 move container to workspace number 4
    bindsym $mod+Shift+5 move container to workspace number 5
    bindsym $mod+Shift+6 move container to workspace number 6
    bindsym $mod+Shift+7 move container to workspace number 7
    bindsym $mod+Shift+8 move container to workspace number 8
    bindsym $mod+Shift+9 move container to workspace number 9
    bindsym $mod+Shift+0 move container to workspace number 10
    # Note: workspaces can have any name you want, not just numbers.
    # We just use 1-10 as the default.
#
# Layout stuff:
#
    # You can "split" the current object of your focus with
    # $mod+b or $mod+v, for horizontal and vertical splits
    # respectively.
    bindsym $mod+b splith
    bindsym $mod+Shift+v splitv

    # Switch the current container between different layout styles
    bindsym $mod+Shift+s layout stacking
    bindsym $mod+Shift+w layout tabbed
    bindsym $mod+e layout toggle split

    # Make the current focus fullscreen
    bindsym $mod+Shift+f fullscreen

    # Toggle the current focus between tiling and floating mode
    bindsym $mod+Shift+space floating toggle

    # Move focus to the parent container
    bindsym $mod+Shift+a focus parent
#
# Scratchpad:
#
    # Sway has a "scratchpad", which is a bag of holding for windows.
    # You can send windows there and get them back later.

    # Move the currently focused window to the scratchpad
    bindsym $mod+Shift+minus move scratchpad

    # Show the next scratchpad window or hide the focused scratchpad window.
    # If there are multiple scratchpad windows, this command cycles through them.
    bindsym $mod+minus scratchpad show
#
# Resizing containers:
#
mode "resize" {
    # left will shrink the containers width
    # right will grow the containers width
    # up will shrink the containers height
    # down will grow the containers height
    bindsym $left resize shrink width 10px
    bindsym $down resize grow height 10px
    bindsym $up resize shrink height 10px
    bindsym $right resize grow width 10px

    # Ditto, with arrow keys
    bindsym Left resize shrink width 10px
    bindsym Down resize grow height 10px
    bindsym Up resize shrink height 10px
    bindsym Right resize grow width 10px

    # Return to default mode
    bindsym Return mode "default"
    bindsym Escape mode "default"
}

bindsym $mod+Shift+r mode "resize"

# brightness
bindsym --locked XF86MonBrightnessDown exec brightnessctl set 5%-
bindsym --locked XF86MonBrightnessUp exec brightnessctl set 5%+

# screenshot
bindsym Print exec grim

# backlight keyboard
bindsym XF86KbdBrightnessUp exec brightnessctl -d smc::kbd_backlight set +20%
bindsym XF86KbdBrightnessDown exec brightnessctl -d smc::kbd_backlight set 20%-

# volumen
bindsym XF86AudioRaiseVolume exec pamixer -i 5
bindsym XF86AudioLowerVolume exec pamixer -d 5
bindsym XF86AudioMute exec pamixer -t
bindsym XF86AudioMicMute exec wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle

bindsym Shift+XF86AudioMute exec wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
bindsym Shift+XF86AudioLowerVolume exec wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%-
bindsym Shift+XF86AudioRaiseVolume exec wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SOURCE@ 5%+

# multimedia
bindsym XF86AudioPlay exec playerctl play-pause
bindsym XF86AudioNext exec playerctl next
bindsym XF86AudioPrev exec playerctl previous

# launcher
bindsym XF86LaunchA exec qs ipc call launcher toggle # F3
bindsym XF86LaunchB exec qs ipc call launcher toggle # F4

# Solarized Dark window theme
#                       border  background text    indicator child_border
client.focused          #268bd2 #268bd2    #002b36 #268bd2   #268bd2
client.unfocused        #073642 #073642    #839496 #073642   #073642
client.focused_inactive #586e75 #586e75    #839496 #586e75   #586e75
client.urgent           #dc322f #dc322f    #002b36 #dc322f   #dc322f

# disable title on windows
default_border pixel 2
default_floating_border pixel 2

# windows gap
gaps inner 4
gaps outer 4
smart_gaps on
smart_borders on

# wallpaper
output * bg ~/Pictures/wallpaper.jpg fill

# bar
exec_always ~/.config/sway/scripts/quickshell.sh

# notification
exec_always ~/.config/sway/scripts/mako.sh

# mute microphone on session startup
exec ~/.config/sway/scripts/mic-mute.sh

include /etc/sway/config.d/*
EOF

  if grep -q "^Apple" /sys/class/dmi/id/sys_vendor 2>/dev/null; then
    sudo rm -f /etc/sway/config.d/70-apple-keyboard.conf
    sudo pacman -S --noconfirm --needed keyd &> /dev/null
    sudo mkdir -p /etc/keyd
    cat << EOF | sudo tee /etc/keyd/default.conf &> /dev/null
[ids]
*

[meta]
a = C-a
c = C-c
f = C-f
n = C-n
q = C-q
r = C-r
s = C-s
t = C-t
v = C-v
w = C-w
x = C-x
z = C-z

[meta+shift]
a = M-S-a
c = M-S-c
f = M-S-f
q = M-S-q
r = M-S-r
s = M-S-s
v = M-S-v
w = M-S-w
EOF
    sudo systemctl enable --now keyd &> /dev/null
    sudo keyd reload &> /dev/null
  fi

  cat << EOF | sudo tee /etc/sway/config.d/60-touchpad.conf &> /dev/null
input "type:touchpad" {
  accel_profile adaptive
  click_method clickfinger
  drag enabled
  drag_lock enabled
  dwt enabled
  middle_emulation enabled
  natural_scroll enabled
  pointer_accel 0.3
  tap enabled
}
EOF



}

function configure_dark_mode() {
  echo "==> Configure dark mode."

  if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
    gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
  else
    dbus-run-session -- gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
    dbus-run-session -- gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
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
  cat > "$HOME"/.config/foot/foot.ini  << 'EOF'
font=JetBrainsMono Nerd Font:size=10
pad=1x1
term=xterm-256color
selection-target=both

# Solarized Dark
[colors-dark]
background=002b36
foreground=839496
selection-background=073642
selection-foreground=93a1a1
regular0=073642
regular1=dc322f
regular2=859900
regular3=b58900
regular4=268bd2
regular5=d33682
regular6=2aa198
regular7=eee8d5
bright0=002b36
bright1=cb4b16
bright2=586e75
bright3=657b83
bright4=839496
bright5=6c71c4
bright6=93a1a1
bright7=fdf6e3

[scrollback]
lines=10000

[cursor]
style=block
blink=yes

[key-bindings]
clipboard-paste=Control+v Control+Shift+v XF86Paste
EOF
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
  rename_application org.gnome.Nautilus.desktop "File Broser"
  rename_application foot.desktop "Terminal"
  rename_application mpv.desktop "Video Player"

  rm -f "$target_dir/mimeinfo.cache"

  env -u BROWSER xdg-settings set default-web-browser chromium.desktop

  xdg-mime default org.pwmt.zathura-pdf-mupdf.desktop application/pdf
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
    emoji-picker.qml
    battery.qml
    network.qml
    calendar.qml
    help-overlay.qml
    power-menu.qml
  )
  local scripts=(
    network.sh
    battery.sh
    quickshell.sh
    mic-mute.sh
    mako.sh
  )

  mkdir -p "$HOME"/.config/quickshell "$HOME"/.config/sway/scripts

  for file in "${qml[@]}"; do
    wget --quiet --output-document="$HOME/.config/quickshell/$file" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/quickshell/$file"
  done

  for file in "${scripts[@]}"; do
    wget --quiet --output-document="$HOME/.config/sway/scripts/$file" "https://raw.githubusercontent.com/nicola-strappazzon/arch/main/sway/scripts/$file"
    chmod +x "$HOME/.config/sway/scripts/$file"
  done
}

function configure_notification() {
  echo "==> Configure notification."

  mkdir -p "$HOME"/.config/mako/
  cat > "$HOME"/.config/mako/config << 'EOF'
font=JetBrains Mono 10
format=<b>%s</b>\n%b
background-color=#002b36
text-color=#839496
border-color=#268bd2
border-size=2
border-radius=8
padding=10
margin=10
default-timeout=5000
anchor=top-right
width=350
height=120

[urgency=low]
border-color=#586e75

[urgency=normal]
border-color=#268bd2

[urgency=critical]
border-color=#dc322f
default-timeout=0
layer=overlay
EOF
}

function configure_calendar() {
  echo "==> Configure calendar."

  mkdir -p "$HOME"/.config/terminal-colors.d/
  cat > "$HOME"/.config/terminal-colors.d/cal.conf << 'EOF'
weekend 35
today 1;41
header yellow
EOF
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
