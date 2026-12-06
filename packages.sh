#!/usr/bin/env bash
# set -eu

function main() {
    install_packages
    install_mise
    install_yay
    install_docker
}

function install_packages() {
    echo "--> Install aditional packages."
    sudo pacman -S --noconfirm --needed \
        percona-toolkit \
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
        avr-binutils \
        avr-gcc \
        avr-gdb \
        avr-libc \
        avrdude \
        dfu-programmer \
        minicom \
    &> /dev/null
}

function install_mise() {
    echo "--> Install mise."
    mise use -g \
        aws-cli \
        aws-sso \
        bat \
        btop \
        claude \
        cliamp \
        codex \
        fd \
        fzf \
        gh \
        glow \
        go \
        helix \
        helm \
        herdr \
        kubectl \
        lazydocker \
        mongosh \
        mysql-client \
        postgres \
        task \
        terraform \
        yazi \
    &> /dev/null

}

function install_yay() {
    echo "--> Install yay."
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

    yay -Sy --noconfirm --needed \
        tio \
    &> /dev/null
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

main "$@"
