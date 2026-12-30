# dotfiles
My Dotfile Collection

## Restore the Orbit desktop

Start with an installed Omarchy desktop (captured on 4.6.3 with Lua Hyprland).
Run these from the clone as your normal user. Keep the clone in place.

```bash
./interactive-setup.sh
```

Select **alacritty, bash, fish, foot, hypr, omarchy and starship** with the
arrow keys and Space, then press Enter. Each package is independent. Select
both hypr and omarchy for the Orbit shortcuts. The Arch installers use pacman.
Packages that depend on Omarchy only appear when /usr/share/omarchy exists.

If Stow reports conflicts, select the affected packages on the second screen
to back up conflicting files under ~/dotfiles-backup.* and retry. This includes
~/.bashrc. Unrelated files stay in place. Check the printed backup path.

To link individual packages manually with dependencies already installed,
run these commands from the repository. Omit any packages you do not want.

```bash
stow --no-folding -t "$HOME" hypr omarchy
stow --no-folding -t "$HOME" alacritty bash fish foot
stow --no-folding --ignore='[.]DS_Store$' -t "$HOME" starship
```

Log out and back in, then run these in the new session.

```bash
omarchy theme set Ethereal
omarchy theme bg set "$HOME/.config/omarchy/themes/wallhaven-nelkrl/backgrounds/wallhaven-nelkrl.jpg"
```

Run the commands from this repository. Super+Alt+O opens the overview and
Super+Alt+C opens the control center. Monitor scale is 1.25. The desktop
GPU and brightness readings expect Intel devices. The spectrum uses parec
to read speaker output. The Bash shortcut for JBang requires JBang separately.

## Omarchy configuration

Stow links individual files. This includes the six Aether themes, branding,
menu extension, font size, Codex and Voxtype preferences, and the OWE hook.
The hook only runs its refresh command when the OWE daemon socket exists.
Install Codex and OWE separately if needed. Samples, backups, lock files
and third-party plugin directories stay local.

After linking, run either optional command as your normal user. Lacquer is
installed without enabling it. Voxtype setup can download a model and start
its user service.

```bash
./scripts/omarchy-extras.sh lacquer
./scripts/omarchy-extras.sh voxtype
```

## omaFace lock screen

Run from an unlocked Omarchy session as your normal user with Stow installed.
Select **omaface** in the checklist or run the existing installer directly.

```bash
./scripts/omaface-arch.sh
```

This installs [omaFace](https://github.com/L0adn9/omaface) from the reference
revision if missing, prompts for local enrollment if needed, enables face
authentication for lock, sudo and polkit, and disables it for login. It
switches from fabi.lock to omaFace, restarts the shell and checks both
password and face support. If the switch fails it requests the stock lock
and polkit plugins. Run `./scripts/omaface-arch.sh --check` to check the
session without changing it and `omaface test` to test actual recognition.

Stow links the editable source at ~/.config/omaface/LockView.qml.
Omarchy rejects symlinks inside plugin directories, so the helper validates
a temporary plugin and installs a regular copy. Run `./scripts/omaface-arch.sh --view-only`
after editing the source or rebuilding omaFace. It stops on unfamiliar layouts.
Backups are in ~/.local/state/omaface-view/. Unstowing removes the source link
only. Use `omaface sync` to regenerate the vendor plugin. Enrollment, camera
settings and PAM stay local.

To unlink one package, run `stow --no-folding -D -t "$HOME" hypr`, replacing
hypr with the package name. Restore its original files from the backup directory.

## Optional boot animation

Preview with `/usr/lib/qt6/bin/qml boot/Preview.qml`. On an Omarchy system
using mkinitcpio and omarchy-splash, `bash boot/install-boot.sh` installs the
logo and hook under /etc and rebuilds the splash with sudo. To revert, move
/etc/mkinitcpio.conf.d/zz-fabi-orbit.conf outside the config directory and run
`sudo /usr/share/omarchy/bin/omarchy-update-boot-splash`. Verify the rebuild
succeeds before rebooting.

## Wireless Display and AirPlay

Select **omarchy** in the Arch setup to install
[Wireless Display](https://github.com/alchemy/omarchy-wireless-display)
and Doubletake. The bar widget starts casting. The user service
`airplay-audio.service` routes desktop playback to a virtual AirPlay
output at 50% volume while Doubletake captures audio. The last disconnect
restores the previous output unless you selected another one.

To keep local speaker playback during mirroring, run
`systemctl --user disable --now airplay-audio.service`.
To restore automatic routing, run
`systemctl --user enable --now airplay-audio.service`.
