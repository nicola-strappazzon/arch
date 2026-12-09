# My Arch Linux setup

The repository contains a personal distribution based on Arch Linux.
> [!Warning]
> - The following steps will erase the entire disk to install the base operating system. Make sure to have a backup outside the computer and check that nothing is missing before proceeding.
> - The author of these scripts is not responsible for any inconveniences.
> - By default, the username and hostname are set to my first and last name, and is part of code.

## Flash OS images to USB drives

Download the [Arch Linux ISO](https://archlinux.org/download) and use [Etcher](https://etcher.balena.io) to flash it to a USB drive.

## Install

During the computer's boot process, select the USB as the boot device (F12). Once Arch Linux Live has started, enter the following commands:

```bash
curl -s strappazzon.me | sh -s base
```

Once the previous step is completed without errors and you have restarted the computer, run the following command to install and configure sway:

```bash
curl -s strappazzon.me | sh -s sway
```

Enjoy!

## Quickshell configuration

The QML components are stored in `sway/quickshell/` and the helper scripts in `sway/scripts/`. The Sway installer downloads them from this repository's `main` branch using `wget` and installs them in `~/.config/quickshell/` and `~/.config/sway/scripts/`, respectively. Publish changes to these files before running the remote installer.

## Login screen

The installer installs SDDM and the Login Solarized Dark theme from `sway/sddm/`, then enables SDDM for the next boot. The theme starts the Sway session and requires a username and password. To preview it on Arch without starting the login service, run:

```bash
sddm-greeter-qt6 --test-mode --theme ./sway/sddm
```

## Battery management

`sway/power/` contains battery notifications at 20% and 10%, UPower protection at 5% (hybrid sleep, with hibernation or power-off as supported by UPower), and the lid policy. Closing the lid suspends the laptop, except when docked or using an external display. The lid policy takes effect after reboot. Sway locks before sleep and powers the displays on after resume.
