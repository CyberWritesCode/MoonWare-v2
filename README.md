# MoonWare v2

A Cyberpunk-style Hyprland desktop for Arch Linux: four district wallpapers that recolour everything, a control center, RELIC system diagnostics, a volume OSD, a Spotify player card, a lock screen with level bars and a matching login screen.

This is one person's setup, shared so friends can try it. Use a virtual machine.

## Try it

1. Create a VM with 4 GB of RAM (8 is better), 4 CPUs, 25 GB of disk, EFI on and Secure Boot off. Turn on 3D acceleration if your VM software has it. In VirtualBox it is **required**: open Settings, switch from Basic to Expert, then Display, VMSVGA, Enable 3D Acceleration. Boot the normal Arch ISO and run `archinstall`. It can take a minute to open. Set these and leave the rest alone:

   | Menu | Choose |
   | --- | --- |
   | Mirrors and repositories | Select regions, then your country: `/` searches, Space ticks, Enter confirms. **Do not skip this**, the default server can be 50 times slower. |
   | Disk configuration | Partitioning, best-effort default layout, the disk, `ext4` |
   | Authentication | User account, Add a user, sudo **Yes**, then Confirm and exit |
   | Profile | Type, Minimal |
   | Network configuration | Use Network Manager (default backend) |
   | Timezone | Yours. The night light follows it. |

   Leave submenus with **← Back**. Choose Install, then **Yes** (it starts on No). When it is done, exit, run `poweroff`, remove the ISO from the VM and start it again. The MoonWare command does not work from the live image.
2. Log in as your normal user and run:

```sh
curl -fsSL https://raw.githubusercontent.com/CyberWritesCode/MoonWare-v2/main/install.sh | bash
```

3. Reboot and choose **MoonWare v2**.

It downloads about 600 MB. If that crawls, put a mirror near you at the top of `/etc/pacman.d/mirrorlist` and run it again.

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

## Discord

If you use Vesktop or Vencord, a theme called MoonWare Terminal is added to its theme list. Turn it on under Settings, Themes. Its colours follow the wallpaper. If you install Discord later, change the wallpaper once and the theme appears.

## Remove it

Log out, open a text console with Ctrl + Alt + F3, and run:

```sh
curl -fsSL https://raw.githubusercontent.com/CyberWritesCode/MoonWare-v2/main/install.sh | bash -s -- --uninstall
```

The login theme is based on SDDM's example theme by Abdurrahman AVCI, see [its license](files/sddm/LICENSE).
