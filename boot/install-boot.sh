#!/usr/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
sudo install -Dm644 Logo.qml /etc/fabi-orbit/Logo.qml
sudo install -Dm644 fabi-orbit /etc/initcpio/install/fabi-orbit
sudo install -Dm644 zz-fabi-orbit.conf /etc/mkinitcpio.conf.d/zz-fabi-orbit.conf
sudo /usr/share/omarchy/bin/omarchy-update-boot-splash
