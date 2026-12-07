#!/usr/bin/env bash
set -e

function main() {
    local selection option
    local groups=()
    local dev=false latex=false electronics=false docker=false

    if ! { exec 3<> /dev/tty; } 2>/dev/null; then
        echo "ERROR: An interactive terminal is required to select package groups." >&2
        return 1
    fi

    while true; do
        cat >&3 <<'MENU'
Select package groups to install (separate numbers with spaces):
  1) Dev tools (mise tools and Percona Toolkit)
  2) LaTeX (Texmaker and TeX Live)
  3) Electronics (AVR tools, minicom and tio)
  4) Docker (engine, Buildx and Compose)
  a) All groups
  q) Quit
MENU
        printf '> ' >&3
        if ! IFS= read -r selection <&3; then
            exec 3>&-
            return 1
        fi
        case "$selection" in
            q|Q) exec 3>&-; return 0 ;;
            a|A) groups=(1 2 3 4); break ;;
        esac

        # Read into an array without expanding shell patterns in user input.
        IFS=' ' read -r -a groups <<< "$selection"
        if [ "${#groups[@]}" -eq 0 ]; then
            echo "Choose at least one group." >&3
            continue
        fi
        for option in "${groups[@]}"; do
            case "$option" in
                1|2|3|4) ;;
                *) break ;;
            esac
        done
        case "$option" in
            1|2|3|4) break ;;
            *) echo "Invalid selection. Use 1, 2, 3, 4, a or q." >&3 ;;
        esac
    done
    exec 3>&-

    for option in "${groups[@]}"; do
        case "$option" in
            1) dev=true ;;
            2) latex=true ;;
            3) electronics=true ;;
            4) docker=true ;;
        esac
    done

    if "$dev"; then
        install_dev_tools
        install_mise
    fi
    if "$latex"; then install_latex; fi
    if "$electronics"; then
        install_electronics
        install_yay
    fi
    if "$docker"; then install_docker; fi
}

function install_dev_tools() {
    echo "--> Install development tools."
    sudo pacman -S --noconfirm --needed percona-toolkit
}

function install_latex() {
    echo "--> Install LaTeX."
    sudo pacman -S --noconfirm --needed \
        texmaker \
        texlive-latexextra \
        texlive-fontsextra \
        texlive-bibtexextra \
        texlive-humanities \
        texlive-langspanish \
        texlive-mathscience \
        texlive-pictures \
        texlive-publishers
}

function install_electronics() {
    echo "--> Install electronics tools."
    sudo pacman -S --noconfirm --needed \
        avr-binutils \
        avr-gcc \
        avr-gdb \
        avr-libc \
        avrdude \
        dfu-programmer \
        minicom \
        kicad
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
        yazi
}

function install_yay() (
    local tmp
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

    yay -S --noconfirm --needed tio
)

function install_docker() {
    echo "--> Install docker."
    sudo pacman -S --noconfirm --needed \
        docker \
        docker-buildx \
        docker-compose

    sudo usermod -aG docker "$USER" &> /dev/null
    sudo systemctl enable --now docker.socket &> /dev/null
}

main "$@"
