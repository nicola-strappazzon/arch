#!/usr/bin/env bash

declare HOSTNAME;
declare PASSWORD_USER;
declare PASSWORD_VOLUMEN;
declare VOLUMEN;
declare VOLUMEN_ID;

function main() {
    USERCOMMENT="Nicola Strappazzon C."
    USERNAME="nicola"
    HOSTNAME="strappazzon"

    user_password
    volumen_password
    configure_basic
    partitioning
    install_base
    install_microcode
    install_wifi_driver
    configure_input
    configure_locale
    configure_environment
    configure_profile
    configure_network
    configure_user
    configure_getty
    configure_encrypt_hook
    configure_bootloader
    configure_sysctl
    configure_udev
    configure_ntp
    configure_ssh
    packages
    configure_audio
    services
    finish
}

function user_password() {
    local confirm
    echo "==> Set password for root and the user account."
    while true; do
        IFS="" read -r -s -p "--> Enter your password: " PASSWORD_USER </dev/tty
        echo
        IFS="" read -r -s -p "--> Confirm your password: " confirm </dev/tty
        echo

        if [ -z "$PASSWORD_USER" ]; then
            echo "==> Password cannot be empty."
            continue
        fi

        if [ "$PASSWORD_USER" = "$confirm" ]; then
            break
        fi

        echo "==> Passwords do not match. Please try again."
    done
}

function volumen_password() {
    local confirm
    echo "==> Set password for the encrypted disk."
    while true; do
        IFS="" read -r -s -p "--> Enter your password: " PASSWORD_VOLUMEN </dev/tty
        echo
        IFS="" read -r -s -p "--> Confirm your password: " confirm </dev/tty
        echo

        if [ -z "$PASSWORD_VOLUMEN" ]; then
            echo "==> Password cannot be empty."
            continue
        fi

        if [ "$PASSWORD_VOLUMEN" = "$confirm" ]; then
            break
        fi

        echo "==> Passwords do not match. Please try again."
    done
}

function configure_basic() {
    echo "==> Basic configure before install."

    # Configure time zone and NTP:
    timedatectl set-timezone Europe/Madrid
    timedatectl set-ntp true
    hwclock --systohc

    # Configure mirrorlist:
    cp /etc/pacman.d/mirrorlist /etc/pacman.d/mirrorlist.backup
    reflector \
      --protocol https \
      --latest 20 \
      --number 10 \
      --sort score \
      --download-timeout 10 \
      --save /etc/pacman.d/mirrorlist

    # Synchronize database:
    pacman -Sy &> /dev/null

    # Configure keyboard layaout:
    loadkeys us
}

function partitioning() {
    readarray -t VOLUMES_LIST < <(lsblk --list --nodeps --ascii --noheadings --output=NAME --filter 'TYPE=="disk" && SIZE > 0' | sort)

    echo "==> Available volumes:"
    for VOLUMEN_INDEX in "${!VOLUMES_LIST[@]}"; do
        name="${VOLUMES_LIST[$VOLUMEN_INDEX]}"
        size=$(lsblk --nodeps --noheadings --output=SIZE "/dev/${name}")
        model=$(lsblk --nodeps --noheadings --output=MODEL "/dev/${name}")
        printf "    %d) %s: %s %s\n" "$((VOLUMEN_INDEX+1))" "${name}" "$(ltrim "${size}")" "${model}"
    done

    VOLUMENS_COUNT=${#VOLUMES_LIST[@]}

    until [[ $VOLUMEN_ID =~ ^[1-9][0-9]*$ ]] && (( VOLUMEN_ID <= VOLUMENS_COUNT )); do
        IFS="" read -r -p "--> Choice volume number: " VOLUMEN_ID </dev/tty
    done

    VOLUMEN="/dev/${VOLUMES_LIST[$((VOLUMEN_ID-1))]}"

    echo "--> Has chosen this volume: ${VOLUMEN}"

    echo "==> Partitioning and format volume."
    # Umount partitions:
    umount --quiet --recursive /mnt/boot/efi 2>/dev/null || true
    umount --quiet --recursive /mnt 2>/dev/null || true
    swapoff --all 2>/dev/null || true
    cryptsetup close cryptswap 2>/dev/null || true
    cryptsetup close cryptroot 2>/dev/null || true
    udevadm settle

    # Delete all partitions:
    wipefs --all --force --quiet "${VOLUMEN}"
    sgdisk --zap-all "${VOLUMEN}" &>/dev/null || true

    # Create new partitions:
    parted --script "${VOLUMEN}" mklabel gpt
    parted --script "${VOLUMEN}" mkpart efi fat32 1MiB 1024MiB
    parted --script "${VOLUMEN}" set 1 esp on
    parted --script "${VOLUMEN}" mkpart swap linux-swap 1GiB 32GiB
    parted --script "${VOLUMEN}" mkpart root ext4 32GiB 100%

    # Verify partitions:
    partprobe "${VOLUMEN}"
    udevadm settle

    DISK=$(basename "${VOLUMEN}")
    UEFI=$(lsblk --ascii --noheadings --output=PATH --filter "PARTLABEL=='efi'  && PKNAME=='${DISK}'")
    SWAP=$(lsblk --ascii --noheadings --output=PATH --filter "PARTLABEL=='swap' && PKNAME=='${DISK}'")
    ROOT=$(lsblk --ascii --noheadings --output=PATH --filter "PARTLABEL=='root' && PKNAME=='${DISK}'")
    OPTS="noatime,compress=zstd,ssd,space_cache=v2"

    if [[ -z "${UEFI}" || -z "${SWAP}" || -z "${ROOT}" ]]; then
        echo "ERROR: Partition detection failed"
        lsblk -o NAME,PARTLABEL,SIZE
        exit 1
    fi

    # Format partitions:
    mkfs.fat -F32 -n UEFI "${UEFI}" &> /dev/null

    # Encrypt disk
    printf "%s" "${PASSWORD_VOLUMEN}" | cryptsetup luksFormat --type luks2 --batch-mode --key-file - "${ROOT}"
    printf "%s" "${PASSWORD_VOLUMEN}" | cryptsetup open --key-file - "${ROOT}" cryptroot
    udevadm settle
    mkfs.btrfs -L ROOT "/dev/mapper/cryptroot" &> /dev/null
    mount "/dev/mapper/cryptroot" /mnt

    printf "%s" "${PASSWORD_VOLUMEN}" | cryptsetup luksFormat --type luks2 --batch-mode --key-file - "${SWAP}"
    printf "%s" "${PASSWORD_VOLUMEN}" | cryptsetup open --key-file - "${SWAP}" cryptswap
    udevadm settle
    mkswap -L SWAP "/dev/mapper/cryptswap" &> /dev/null

    # Mount the swap:
    swapon "/dev/mapper/cryptswap"

    # Create subvolumes:
    btrfs subvolume create /mnt/@          &> /dev/null
    btrfs subvolume create /mnt/@home      &> /dev/null
    btrfs subvolume create /mnt/@log       &> /dev/null
    btrfs subvolume create /mnt/@pkg       &> /dev/null
    btrfs subvolume create /mnt/@snapshots &> /dev/null

    # Unmount the root mount point:
    umount /mnt

    # Mount all subvolumes in their correct locations:
    mount -o ${OPTS},subvol=@           "/dev/mapper/cryptroot" /mnt
    mkdir -p /mnt/{home,var/log,var/cache/pacman/pkg,.snapshots,boot}
    mount -o ${OPTS},subvol=@home       "/dev/mapper/cryptroot" /mnt/home
    mount -o ${OPTS},subvol=@log        "/dev/mapper/cryptroot" /mnt/var/log
    mount -o ${OPTS},subvol=@pkg        "/dev/mapper/cryptroot" /mnt/var/cache/pacman/pkg
    mount -o ${OPTS},subvol=@snapshots  "/dev/mapper/cryptroot" /mnt/.snapshots
    mount "${UEFI}" /mnt/boot/

    # Remove default directories lost+found:
    rm -rf /mnt/boot/lost+found
    rm -rf /mnt/lost+found

    # Generate fstab:
    mkdir -p /mnt/etc/
    genfstab -pU /mnt >> /mnt/etc/fstab
}

function install_base() {
    echo "==> Installing essential packages."
    pacstrap /mnt \
        base \
        base-devel \
        btrfs-progs \
        efibootmgr \
        linux \
        linux-firmware \
        linux-headers \
        limine \
        man-db \
        networkmanager \
        networkmanager-openvpn \
        openvpn \
        openssh \
    &> /dev/null
}

function install_microcode() {
    echo "==> Installing CPU microcode."

    if grep -q AuthenticAMD /proc/cpuinfo; then
        pacstrap /mnt amd-ucode &> /dev/null
    elif grep -q GenuineIntel /proc/cpuinfo; then
        pacstrap /mnt intel-ucode &> /dev/null
    fi
}

function install_wifi_driver() {
    if lspci -d 14e4: 2>/dev/null | grep -q "Network controller"; then
        echo "==> Installing Broadcom Wi-Fi driver."
        pacstrap /mnt broadcom-wl-dkms &> /dev/null
    fi
}

function configure_input() {
    sed -i 's/#set bell-style none/set bell-style none/g' /mnt/etc/inputrc
}

function configure_locale() {
    echo "en_US.UTF-8 UTF-8" > /mnt/etc/locale.gen
    echo "LANG=en_US.UTF-8" > /mnt/etc/locale.conf
    echo "LANGUAGE=en_US" >> /mnt/etc/locale.conf
    arch-chroot /mnt locale-gen &> /dev/null
}

function configure_environment() {
    cat > /mnt/etc/environment << 'EOF'
EDITOR=hx
TERM=xterm
COLORTERM=truecolor
EOF
}

function configure_profile() {
    cat > /mnt/etc/skel/.bashrc << 'EOF'
[[ $- != *i* ]] && return

append_path () {
  case ":$PATH:" in
    *:"$1":*)
      ;;
    *)
      PATH="${PATH:+$PATH:}$1"
  esac
}

if [ -x /etc/profile.d ]; then
  for i in /etc/profile.d/*.sh; do
    if [ -f "$i" ]; then
      . "$i"
    fi
  done
fi

unset -f append_path
EOF

    cat > /mnt/etc/profile.d/lsd.sh << 'EOF'
# Make the listing aliases available in interactive shells when lsd is installed.
case $- in
    *i*)
        if command -v lsd >/dev/null 2>&1; then
            alias ll='lsd -laS --color=auto'
            alias l='lsd -lhS --color=auto'
        fi
        ;;
esac
EOF

    cat > /mnt/etc/profile.d/default.sh << 'EOF'
alias c="reset;clear"
alias d="diff --color=auto"
alias x="spf"
alias f="fzf -i --print0 | xclip -selection clipboard"
alias g="grep --color"
alias h="history"
alias e="hx"
alias m="glow --line-numbers --pager"
alias r="source ~/.bashrc"
alias t="btop"
alias i="ip a"
EOF

    cat > /mnt/etc/profile.d/fzf.sh << 'EOF'
# Enable key bindings and fuzzy completion once per interactive Bash shell.
if [ -n "${BASH_VERSION:-}" ]; then
    case $- in
        *i*)
            if [ "${_ARCH_FZF_INITIALIZED:-}" != 1 ] && command -v fzf >/dev/null 2>&1; then
                eval "$(fzf --bash)"
                _ARCH_FZF_INITIALIZED=1
            fi
            ;;
    esac
fi
EOF

    cat > /mnt/etc/profile.d/mise.sh << 'EOF'
# Resolve mise tools separately for each user, including before the first prompt.
mise_shims="${MISE_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/mise}/shims"
case ":$PATH:" in
    *":$mise_shims:"*) ;;
    *) PATH="$mise_shims${PATH:+:$PATH}" ;;
esac
export PATH
unset mise_shims

# Login shells and the default .bashrc both load /etc/profile.d.
# Install the Bash hooks only once per interactive shell.
if [ -n "${BASH_VERSION:-}" ]; then
    case $- in
        *i*)
            if [ "${_ARCH_MISE_ACTIVATED:-}" != 1 ] && command -v mise >/dev/null 2>&1; then
                eval "$(mise activate bash)"
                _ARCH_MISE_ACTIVATED=1
            fi
            ;;
    esac
fi
EOF

    cat > /mnt/etc/profile.d/custom.sh << 'EOF'
#!/bin/sh

if [ -x ~/.bashrc.d ]; then
  for i in ~/.bashrc.d/*.sh; do
    if [ -f "$i" ]; then
      . "$i"
    fi
  done
fi
EOF

    cat > /mnt/etc/profile.d/ps.sh << 'EOF'
#!/bin/sh

if [[ ${EUID} == 0 ]] ; then
    PS1='\[\033[01;31m\][\h\[\033[01;36m\] \W\[\033[01;31m\]]\$\[\033[00m\] '
else
    PS1='\[\033[01;32m\][\u@\h\[\033[01;37m\] \W\[\033[01;32m\]]\$\[\033[00m\] '
fi
EOF

    rm -f /mnt/etc/profile.d/perlbin.*
}

function configure_network() {
    echo "==> Network configuration."
    echo $HOSTNAME > /mnt/etc/hostname

    cat << EOF > /mnt/etc/hosts
::1         localhost
127.0.1.1   localhost ${HOSTNAME}.local ${HOSTNAME}.localdomain $HOSTNAME
EOF
}

function configure_user() {
    echo "==> Create user."
    arch-chroot /mnt useradd --create-home --shell=/bin/bash --gid=users --groups=wheel,uucp,video --comment="$USERCOMMENT" "$USERNAME"
    printf "%s:%s\n" "$USERNAME" "$PASSWORD_USER" | arch-chroot /mnt chpasswd
    arch-chroot /mnt sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

    cp /mnt/etc/skel/.bashrc /mnt/root/.bashrc
    chmod 0600 /mnt/root/.bashrc
    arch-chroot /mnt usermod --shell /bin/bash root
    printf "root:%s\n" "$PASSWORD_USER" | arch-chroot /mnt chpasswd
}

function configure_getty() {
    echo "==> Customize the console login prompt."

    mkdir -p /mnt/usr/local/bin
    cat > /mnt/usr/local/bin/console-login << 'EOF'
#!/bin/sh

user=""
while [ -z "${user}" ]; do
    printf "Login: "
    IFS= read -r user || exit 1
done

exec /usr/bin/login -- "${user}"
EOF
    chmod 755 /mnt/usr/local/bin/console-login

    mkdir -p /mnt/etc/systemd/system/getty@.service.d
    cat > /mnt/etc/systemd/system/getty@.service.d/override.conf << 'EOF'
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty --noreset --noclear --noissue --skip-login --login-program /usr/local/bin/console-login - ${TERM}
EOF
}

function configure_encrypt_hook() {
    echo "==> Customize the disk unlock prompt."

    mkdir -p /mnt/etc/initcpio/hooks
    cat > /mnt/etc/initcpio/hooks/encrypt << 'EOF'
#!/usr/bin/ash

run_hook() {
    local cryptdev cryptname resolved pass swapdev swapname swapresolved

    modprobe -a -q dm-crypt >/dev/null 2>&1

    cryptdev="${cryptdevice%%:*}"
    cryptname="${cryptdevice#*:}"
    cryptname="${cryptname%%:*}"

    if [ -z "${cryptdevice}" ] || [ -z "${cryptname}" ]; then
        err "Missing cryptdevice= on the kernel command line."
        return 1
    fi

    if [ -b "/dev/mapper/${cryptname}" ]; then
        return 0
    fi

    if ! resolved=$(resolve_device "${cryptdev}" "$(getarg rootdelay)"); then
        err "Encrypted device ${cryptdev} not found."
        return 1
    fi

    echo ""
    while true; do
        printf "%s" "Enter passphrase to unlock: "
        IFS= read -r -s pass
        echo ""

        if printf "%s" "${pass}" | cryptsetup open --type luks --key-file - "${resolved}" "${cryptname}" 2>/dev/null; then
            break
        fi

        echo "Wrong passphrase, try again."
        sleep 2
    done

    if [ -n "${cryptswap}" ]; then
        swapdev="${cryptswap%%:*}"
        swapname="${cryptswap#*:}"
        swapname="${swapname%%:*}"

        if [ ! -b "/dev/mapper/${swapname}" ]; then
            if ! swapresolved=$(resolve_device "${swapdev}" "$(getarg rootdelay)") ||
               ! printf "%s" "${pass}" | cryptsetup open --type luks --key-file - "${swapresolved}" "${swapname}" 2>/dev/null; then
                echo "Could not unlock the swap, a hibernated session cannot be restored."
            fi
        fi

        for dm in /sys/block/dm-*; do
            if [ "$(cat "${dm}/dm/name" 2>/dev/null)" = "${swapname}" ]; then
                cat "${dm}/dev" > /sys/power/resume 2>/dev/null
            fi
        done
    fi
    unset pass

    if [ ! -e "/dev/mapper/${cryptname}" ]; then
        err "Passphrase accepted, but ${cryptname} could not be created."
        return 1
    fi
}
EOF
}

function configure_bootloader() {
    echo "==> Install and configure bootloader."

    ROOT_UUID=$(blkid -s UUID -o value "$ROOT")
    SWAP_UUID=$(blkid -s UUID -o value "$SWAP")

    if grep -q AuthenticAMD /proc/cpuinfo; then
        MICROCODE="amd-ucode.img"
    elif grep -q GenuineIntel /proc/cpuinfo; then
        MICROCODE="intel-ucode.img"
    fi

    arch-chroot /mnt mkdir -p /boot/EFI/BOOT
    arch-chroot /mnt cp /usr/share/limine/BOOTX64.EFI /boot/EFI/BOOT/BOOTX64.EFI

    arch-chroot /mnt efibootmgr --create \
        --disk "${VOLUMEN}" --part 1 \
        --loader '\EFI\BOOT\BOOTX64.EFI' \
        --label "Arch Linux Limine" --unicode &> /dev/null

    cat << EOF | tee /mnt/boot/limine.conf &> /dev/null
timeout: 0
default_entry: 1
editor_enabled: no

/Arch Linux
    protocol: linux
    kernel_path: boot():/vmlinuz-linux
    module_path: boot():/${MICROCODE}
    module_path: boot():/initramfs-linux.img
    cmdline: cryptdevice=UUID=${ROOT_UUID}:cryptroot cryptswap=UUID=${SWAP_UUID}:cryptswap resume=/dev/mapper/cryptswap root=/dev/mapper/cryptroot rootflags=subvol=@ rw quiet loglevel=3
EOF

    sed -i 's/^MODULES=.*/MODULES=(btrfs)/' /mnt/etc/mkinitcpio.conf
    sed -i 's/^HOOKS=.*/HOOKS=(base udev autodetect keyboard keymap consolefont modconf block encrypt filesystems)/' /mnt/etc/mkinitcpio.conf

    arch-chroot /mnt mkinitcpio -P &> /dev/null
}

function configure_sysctl() {
    echo "==> Harden kernel settings."
    cat > /mnt/etc/sysctl.d/90-hardening.conf << 'EOF'
kernel.kptr_restrict = 2
kernel.kexec_load_disabled = 1
net.core.bpf_jit_harden = 2
fs.protected_fifos = 2
fs.protected_regular = 2
fs.suid_dumpable = 0
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0
net.ipv6.conf.all.accept_source_route = 0
EOF
}

function configure_udev() {
    echo "==> Configure udev rules."

    cat > /mnt/etc/udev/rules.d/50-embedded_devices.rules << 'EOF'
SUBSYSTEMS=="usb", ATTRS{product}== "Arduino Uno", GROUP="users", MODE="0666"
SUBSYSTEMS=="usb", ATTRS{product}== "FT232R USB UART", GROUP="users", MODE="0666"
SUBSYSTEMS=="usb", ATTRS{product}== "USBtiny", GROUP="users", MODE="0666"
SUBSYSTEMS=="usb", ATTRS{product}== "USBtinyISP", GROUP="users", MODE="0666"
SUBSYSTEMS=="usb", ATTRS{product}== "QinHeng Electronics CH340 serial converter", GROUP="users", MODE="0666"
EOF
}

function configure_ntp() {
    echo "==> Configure time zone and NTP."
    arch-chroot /mnt ln -sf /usr/share/zoneinfo/Europe/Madrid /etc/localtime
    arch-chroot /mnt hwclock --systohc
}

function configure_ssh() {
    echo "==> Configure SSH"
    cat > /mnt/etc/ssh/sshd_config.d/10-hardening.conf << EOF
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitEmptyPasswords no
PubkeyAuthentication yes
AuthenticationMethods publickey
PubkeyAcceptedAlgorithms ssh-ed25519
AllowUsers ${USERNAME}
MaxAuthTries 3
LoginGraceTime 20
MaxStartups 3:50:10
X11Forwarding no
AllowAgentForwarding no
ClientAliveInterval 300
ClientAliveCountMax 2
AuthorizedKeysCommand none
EOF

    # Authorized keys from GitHub, so SSH works after the first boot:
    mkdir -p /mnt/home/${USERNAME}/.ssh
    curl -fsSL https://github.com/nicola-strappazzon.keys > /mnt/home/${USERNAME}/.ssh/authorized_keys
    chmod 700 /mnt/home/${USERNAME}/.ssh
    chmod 600 /mnt/home/${USERNAME}/.ssh/authorized_keys
    arch-chroot /mnt chown -R ${USERNAME}:users /home/${USERNAME}/.ssh
}

function packages() {
    echo "==> Install packages."

    local packages=(
        alsa-ucm-conf
        alsa-utils
        bash-completion
        bind
        bluetui
        bluez
        bluez-utils
        btop
        ca-certificates
        curl
        dosfstools
        fastfetch
        fzf
        git
        glow
        helix
        htop
        jq
        less
        libusb
        links
        lsd
        mise
        net-tools
        nmap
        pamixer
        pavucontrol
        pipewire
        pipewire-alsa
        pipewire-audio
        pipewire-pulse
        playerctl
        rsync
        sof-firmware
        superfile
        testdisk
        tmux
        traceroute
        ufw
        unrar
        unzip
        usbutils
        vim
        wget
        wireguard-tools
        wireplumber
        xclip
    )

    if ! arch-chroot /mnt pacman --sync --noconfirm --needed "${packages[@]}" &> /dev/null; then
        echo "ERROR: Failed to install packages."
        exit 1
    fi

    # Arch ships Helix as "helix"; EDITOR and the aliases expect "hx".
    mkdir -p /mnt/usr/local/bin
    ln -sf /usr/bin/helix /mnt/usr/local/bin/hx
}

function configure_audio() {
    echo "==> Configure audio."

    arch-chroot /mnt systemctl --global enable \
        pipewire.socket \
        pipewire-pulse.socket \
        wireplumber.service \
        &> /dev/null
}

function services() {
    echo "==> Enable services."
    arch-chroot /mnt systemctl enable bluetooth &> /dev/null
    arch-chroot /mnt systemctl enable NetworkManager &> /dev/null
    arch-chroot /mnt systemctl enable sshd &> /dev/null
    arch-chroot /mnt systemctl enable systemd-timesyncd &> /dev/null
}

function finish() {
    echo "==> Install process is finished."
    echo
    read -n 1 -s -r -p "Please remove the installation medium and press any KEY to reboot or press Ctrl+C to cancel" </dev/tty

    (umount --all-targets --quiet --recursive /mnt/) || true
    (swapoff --all) || true
    clear
    reboot
}

function ltrim() {
    local s="$*"
    printf "%s" "${s#"${s%%[![:space:]]*}"}"
}

main "$@"
