# MoonWare v2

A Cyberpunk-style Hyprland desktop for Arch Linux: ten district wallpapers that recolour everything, a control center, RELIC system diagnostics, a volume OSD, a Spotify player card, a lock screen with level bars and a matching login screen.

This is one person's setup, shared so friends can try it. Use a virtual machine.

![Kabuki with the control center](pics/kabuki.jpg)

| Westbrook, terminal | Dogtown, RELIC diagnostics |
| --- | --- |
| ![Terminal on Westbrook](pics/westbrook.jpg) | ![RELIC on Dogtown](pics/dogtown.jpg) |

![The ten districts](pics/districts.jpg)

## Shizuka

> **Very early development, and heavily opinionated.** This is one person's idea of a quiet place. Things will change or break, and most of them are not settings.

![Shizuka with the heavy bar](pics/shizuka.jpg)

Shizuka is the calm one: a teahouse by the water, for music and a breather. **Super + Z** takes you there, on an empty workspace, and back again.

- No glitches. Petals fall instead of rain.
- Going there resumes Spotify if it is open. The moon's reflection moves with the song. Other players are not supported yet.
- It is made for the heavy bar (below), where it gets its own small, quiet top bar.
- Petals and reflection need **Live rain** on (control center, Display), a charger and an empty workspace. The installer turns Live rain off in VMs.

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

   It asks which themes you want. Press Enter for all of them, or type numbers. To skip the menu:

```sh
curl -fsSL https://raw.githubusercontent.com/CyberWritesCode/MoonWare-v2/main/install.sh | bash -s -- --themes kabuki,westbrook --theme kabuki
```

   `--themes all` installs everything. Run the same command again to update: the theme you use and your own themes are kept.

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
| Super + Z | Shizuka and back |
| Super + Ctrl + B | Pin or hide the heavy bar |
| Super + R | RELIC diagnostics |
| Super + L | Lock |

If your VM software catches the Super key, turn on its "grab keyboard" option.

## Themes: hide, remove, make your own

```sh
moonware-theme list
moonware-theme hide dogtown             # out of the picker and the cycle, still installed
moonware-theme show dogtown             # back again
moonware-theme remove dogtown           # off the desktop
moonware-theme new sunset ~/photo.jpg   # your own, colours picked from the photo
```

You are not stuck with my ideas: [THEMES.md](THEMES.md) explains how to make your own. What changed and when is in [CHANGELOG.md](CHANGELOG.md).

## Two bars

The default bar is Waybar: light and steady. **Heavy bar** in the control center, under Display, switches to an animated one made with Quickshell. It hides on empty workspaces until the mouse is at the edge, shows cover art and level bars for Spotify, and has a dock that grows under the mouse. It needs about 250 MB of memory. If it crashes, Waybar comes back by itself. Known issue: right-click menus on tray icons may not open.

## Effects

Every theme has something of its own moving on the empty desktop.

| Theme | Effect |
| --- | --- |
| Night City | Neon rain |
| Pacifica | Fog drifting in from the sea, light on the water |
| Kabuki | Steam rising from the street, and the signs flicker more |
| Dogtown | Rain, and searchlights from the top of the pyramid |
| Watson | Welding sparks falling from the cranes |
| Westbrook | Paper lanterns floating up |
| City Center | Flying cars that pass behind the towers |
| Heywood | Slow confetti and fireflies |
| Santo Domingo | Smoke from the chimneys, embers in the air |
| Badlands | Wind, sand, and a tumbleweed now and then |
| Shizuka | Falling petals, and a moon reflection that follows the music |

They only run on a charger and on empty workspaces. **Live rain** in the control center, under Display, turns them all off. Your own themes can use any of them: see [THEMES.md](THEMES.md).

## Glitches

Windows tear for a moment when they open or close, the wallpaper flickers now and then, and changing it sets off a storm. Turn off **Live rain** to stop all of that. The lock screen glitch only runs on a charger. Shizuka has none of it.

Dogtown is the test zone. Experiments such as the skyline visualizer and the CRT effect only run on that wallpaper.

## Discord

If you use Vesktop or Vencord, a theme called MoonWare Terminal is added to its theme list. Turn it on under Settings, Themes. Its colours follow the wallpaper. If you install Discord later, change the wallpaper once and the theme appears.

## Known issue: HDMI screen stays black after sleep

On laptops where the HDMI port is wired to an NVIDIA card, an external screen may not come back after the screens have been off for a while. This was seen once and the cause is not confirmed. The likely one is the card's own power saving.

To bring it back without a restart, open a terminal on the laptop screen and run:

```sh
echo detect | sudo tee /sys/class/drm/card*-HDMI*/status
hyprctl reload
~/MoonWare-v2/session/wall
```

The first line makes the port look for the screen again, the second lets Hyprland pick it up, and the third puts the wallpaper back. If that does not help, unplug the cable, plug it back in, or restart.

## Remove it

Log out, open a text console with Ctrl + Alt + F3, and run:

```sh
curl -fsSL https://raw.githubusercontent.com/CyberWritesCode/MoonWare-v2/main/install.sh | bash -s -- --uninstall
```

The login theme is based on SDDM's example theme by Abdurrahman AVCI, see [its license](files/sddm/LICENSE).
