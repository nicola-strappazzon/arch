#!/usr/bin/env bash
# set -eu

function main() {
    install_packages
    install_mise_tools
    install_yay
    install_docker
    install_electronics
    install_latex
}

function install_packages() {
    echo "--> Install aditional packages."
    sudo pacman -S --noconfirm --needed \
        percona-toolkit \
    &> /dev/null
}

function install_mise_tools() {
    echo "--> Install mise tools."
    mise use -g \
        aws-cli \
        aws-sso \
        bat \
        btop \
        cliamp \
        fd \
        glow \
        go \
        helix \
        helm \
        jq \
        kubectl \
        lsd \
        mongosh \
        mysql-client \
        postgres \
        yazi \
    &> /dev/null

}

function install_yay() {
    echo "--> Install yay tool."
    if ! type "git" > /dev/null; then
        echo "Could not find: git"
        exit 1
    fi

    if ! type "makepkg" > /dev/null; then
        echo "Could not find: makepkg"
        exit 1
    fi

    if ! type "yay" &> /dev/null; then
        tmp="$(mktemp -d)"

        mkdir -p "$tmp"

        if [[ ! "${tmp}" || ! -d "${tmp}" ]]; then
            echo "Could not find ${tmp} dir"
            exit 1
        fi

        cd "$tmp" || return
        git clone https://aur.archlinux.org/yay-bin.git &> /dev/null
        cd yay-bin || return
        makepkg -sif --noconfirm &> /dev/null
    fi
}

function install_docker() {
    echo "--> Install docker."
    sudo pacman -S --noconfirm --needed \
        docker \
        docker-buildx \
        docker-compose \
    &> /dev/null

    sudo usermod -aG docker "$USER" &> /dev/null
    sudo systemctl enable --now docker.socket &> /dev/null
}

function install_electronics() {
    echo "--> Install packages for electronics."
    sudo pacman -S --noconfirm --needed \
        arduino-cli \
        avr-binutils \
        avr-gcc \
        avr-gdb \
        avr-libc \
        avrdude \
        dfu-programmer \
        minicom \
        kicad \
    &> /dev/null

    yay -Sy --noconfirm --needed \
        tio \
    &> /dev/null

    # Install Arduino IDE 1.x:
    tmp="$(mktemp -d)"

    mkdir -p "$tmp"

    if [[ ! "${tmp}" || ! -d "${tmp}" ]]; then
        echo "Could not find ${tmp} dir"
        exit 1
    fi

    cd "$tmp" || return

    wget --quiet https://downloads.arduino.cc/arduino-1.8.19-linux64.tar.xz
    tar -xf arduino-1.8.19-linux64.tar.xz > /dev/null 2>&1
    cd arduino-1.8.19/ || return
    sudo ./install.sh > /dev/null 2>&1

    rm "$HOME"/Desktop/arduino-arduinoide.desktop
}

function install_latex() {
    echo "--> Install packages for latex."
    sudo pacman -S --noconfirm --needed \
      texmaker \
      texlive-latexextra \
      texlive-fontsextra \
      texlive-bibtexextra \
      texlive-humanities \
      texlive-langspanish \
      texlive-latexextra \
      texlive-mathscience \
      texlive-pictures \
      texlive-publishers \
    &> /dev/null
}

main "$@"
