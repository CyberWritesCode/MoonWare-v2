# MoonWare v2

A Cyberpunk-style Hyprland desktop for Arch Linux: four district wallpapers that recolour everything, a control center, RELIC system diagnostics, a volume OSD, a Spotify player card, a lock screen with level bars and a matching login screen.

This is one person's setup, shared so friends can try it. Use a virtual machine.

## Try it

1. Create a VM with 4 GB of RAM and 20 GB of disk. Use the `virtio` display adapter, with 3D acceleration if your VM software has it. Boot the Arch ISO and run `archinstall`: pick the "minimal" profile, create a user with sudo rights, and choose NetworkManager for the network. Then reboot into the installed system. The MoonWare command does not work from the live image.
2. Log in as your normal user and run:

```sh
curl -fsSL https://raw.githubusercontent.com/CyberWritesCode/MoonWare-v2/main/install.sh | bash
```

3. Reboot and choose **MoonWare v2**.

It downloads about 700 MB. If that crawls, put a mirror near you at the top of `/etc/pacman.d/mirrorlist` and run it again.

You can read [install.sh](install.sh) first. It updates the system, installs packages from the official Arch repos, copies MoonWare into your home folder, adds a session and sets up the SDDM login screen. If you already use another login manager, it is left alone.

## Keys

| Keys | Action |
| --- | --- |
| Super + / | All keybinds |
| Super + Space | App launcher |
| Super + Enter | Terminal |
| Super + Ctrl + C | Control center |
| Super + Ctrl + Shift + W | Next wallpaper |
| Super + R | RELIC diagnostics |
| Super + L | Lock |

If your VM software catches the Super key, turn on its "grab keyboard" option.

Dogtown is the test zone. Experiments such as the skyline visualizer and the CRT effect only run on that wallpaper.

## Remove it

Log out, open a text console with Ctrl + Alt + F3, and run:

```sh
curl -fsSL https://raw.githubusercontent.com/CyberWritesCode/MoonWare-v2/main/install.sh | bash -s -- --uninstall
```

The login theme is based on SDDM's example theme by Abdurrahman AVCI, see [its license](files/sddm/LICENSE).
