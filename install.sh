#!/bin/bash
# MoonWare v2 installer for Arch Linux. Made for trying the desktop in a VM.
#   curl -fsSL https://raw.githubusercontent.com/CyberWritesCode/MoonWare-v2/main/install.sh | bash
# Options (after "bash -s --"): --yes  no questions   --no-login  leave the login screen alone
#                               --uninstall  remove MoonWare again
#   --themes all | kabuki,shizuka   which themes to install, instead of the menu
#   --theme kabuki                  the one to start with
# MOONWARE_SRC=/path/to/checkout installs from a local copy.
set -euo pipefail

REPO=https://github.com/CyberWritesCode/MoonWare-v2/archive/refs/heads/main.tar.gz
PKGS=(hyprland hyprlock hypridle hyprsunset hyprpicker hyprshutdown hyprpolkitagent quickshell awww waybar swaync rofi kitty fish
 grim slurp wl-clipboard cliphist wf-recorder ffmpeg brightnessctl playerctl python python-gobject gtk3 gtk-layer-shell
 ttf-jetbrains-mono-nerd noto-fonts power-profiles-daemon upower pipewire pipewire-audio pipewire-pulse wireplumber pavucontrol
 libnotify xdg-user-dirs xdg-desktop-portal-hyprland xdg-desktop-portal-gtk xorg-xrandr qt6-svg qt6ct lua curl
 dolphin firefox fastfetch mesa)
CONFIGS=(bar deck power rain relic reveal)
BINS=(moonware-fx relic relic-notify)

say()  { printf '\e[1;36m◢\e[0m %s\n' "$*"; }
warn() { printf '\e[1;33m!\e[0m %s\n' "$*"; }
die()  { printf '\e[1;31m✕\e[0m %s\n' "$*" >&2; exit 1; }
ask()  { # question; default is no
    (( yes )) && return 0
    # Piped from curl, stdin is this script, so questions go to the terminal.
    [[ -r /dev/tty ]] && { printf '\e[1;33m?\e[0m %s [y/N] ' "$1" > /dev/tty; read -r reply < /dev/tty; } 2>/dev/null || die 'No terminal to ask on. Add --yes to skip questions.'
    [[ $reply == [yY]* ]]
}

order=(night-city pacifica kabuki dogtown watson westbrook city-center heywood santo-domingo badlands shizuka)
about=('red sun, cyan' 'cold blue' 'pink neon' 'green, test zone for experiments' 'teal and rust' 'violet pagoda' 'white and gold'
 'sunset orange' 'industrial yellow' 'desert dusk' 'calm teahouse, very early development')
has() { local x=$1 y; shift; for y in "$@"; do [[ $x != "$y" ]] || return 0; done; return 1; }
tty_read() { printf '\e[1;33m?\e[0m %s ' "$1" > /dev/tty; read -r reply < /dev/tty || die 'No answer. Nothing was installed.'; }

choose_themes() { # sets picked and start
    local i n bad list ok
    if [[ -n $themes ]]; then
        if [[ $themes == all ]]; then picked=("${order[@]}"); else read -ra picked <<< "${themes//,/ }"; fi
    elif (( yes )); then picked=("${order[@]}"); [[ -z $start ]] || has "$start" "${order[@]}" || die "Unknown theme $start"
    else
        say 'Themes'
        for i in "${!order[@]}"; do printf '  %2d  %-15s %s\n' $((i + 1)) "${order[i]}" "${about[i]}"; done
        while :; do
            tty_read 'Which ones? Numbers or names, like "1 3 11". Enter installs all:'
            read -ra list <<< "${reply//,/ }"; picked=() bad=
            [[ ${#list[@]} -gt 0 && ${list[0]} != all ]] || { picked=("${order[@]}"); break; }
            for n in "${list[@]}"; do
                if [[ $n =~ ^[0-9]{1,2}$ ]] && (( 10#$n >= 1 && 10#$n <= ${#order[@]} )); then n=${order[10#$n - 1]}; fi
                if ! has "$n" "${order[@]}"; then bad=$n; elif ! has "$n" "${picked[@]}"; then picked+=("$n"); fi
            done
            [[ -n $bad ]] || break
            warn "I don't know \"$bad\"."
        done
    fi
    (( ${#picked[@]} )) || die 'No theme chosen.'
    for n in "${picked[@]}"; do has "$n" "${order[@]}" || die "Unknown theme $n. There are: ${order[*]}"; done
    if [[ -n $start ]]; then has "$start" "${picked[@]}" || die "$start is not among the themes to install."; return; fi
    # Keep the one in use when updating, your own ones too.
    start=${picked[0]} n=$(cat "$HOME/.cache/moonware-v2/current" 2>/dev/null || true)
    if [[ -n $n ]] && { has "$n" "${picked[@]}" || [[ -f $HOME/.config/moonware-themes/$n/theme.json ]]; }; then start=$n; fi
    if (( ! yes )) && [[ -z $themes ]] && (( ${#picked[@]} > 1 )); then
        while :; do
            tty_read "Start with which one? Enter for $start:"
            n=${reply// /}; [[ -n $n ]] || break
            if [[ $n =~ ^[0-9]{1,2}$ ]] && (( 10#$n >= 1 && 10#$n <= ${#order[@]} )); then n=${order[10#$n - 1]}; fi
            if has "$n" "${picked[@]}"; then start=$n; break; fi
            warn "\"$n\" is not one of the themes you picked."
        done
    fi
}

uninstall() {
    ask 'Remove MoonWare v2 and its settings? Installed packages stay.' || exit 0
    [[ ${MOONWARE_SESSION:-} != v2 ]] || die 'Log out of MoonWare first, then run this from another session or a text console.'
    if cmp -s "$HOME/MoonWare-v2/session/shell/fastfetch.jsonc" "$HOME/.config/fastfetch/config.jsonc"; then rm -f "$HOME/.config/fastfetch/config.jsonc"; fi
    rm -rf "$HOME/MoonWare-v2" "$HOME/.cache/moonware-v2" "$HOME/.local/share/sounds/MoonWare"
    for c in "${CONFIGS[@]}"; do rm -rf "$HOME/.config/moonware-$c"; done
    for b in "${BINS[@]}"; do rm -f "$HOME/.local/bin/$b"; done
    rm -f "$HOME/.config/fish/conf.d/moonware.fish" "$HOME/.local/bin/moonware-theme"
    if grep -qs '^include ~/MoonWare-v2/' "$HOME/.config/kitty/kitty.conf"; then rm -f "$HOME/.config/kitty/kitty.conf"; fi
    if grep -qs LIBGL_ALWAYS_SOFTWARE "$HOME/.local/bin/kitty"; then rm -f "$HOME/.local/bin/kitty"; fi
    sudo rm -f /usr/local/bin/moonware-v2-session /usr/share/wayland-sessions/moonware-v2.desktop /etc/sddm.conf.d/99-moonware.conf
    sudo rm -rf /usr/share/sddm/themes/moonware /var/lib/moonware-greeter
    [[ ! -d $HOME/.config/moonware-themes ]] || say 'Your own themes are still in ~/.config/moonware-themes'
    say 'MoonWare removed. SDDM itself is still installed if you use it.'
}

main() {
    yes=0 login=1 action=install themes='' start=''
    while (( $# )); do a=$1; shift; case $a in
        --themes|--theme) [[ -n ${1:-} ]] || die "$a needs a name"; if [[ $a == --themes ]]; then themes=$1; else start=$1; fi; shift ;;
        --yes) yes=1 ;; --no-login) login=0 ;; --uninstall) action=uninstall ;;
        *) die "Unknown option $a" ;;
    esac; done
    [[ ! -d /run/archiso ]] || die 'This is the Arch live image. Run archinstall first, reboot into the installed system, then run this again.'
    [[ $EUID -ne 0 ]] || die 'Run this as your normal user, not root. It asks for sudo when needed.'
    [[ -r /etc/arch-release && $(uname -m) == x86_64 ]] || die 'MoonWare needs 64-bit Arch Linux.'
    command -v sudo >/dev/null || die 'sudo is missing. Install it and add yourself to the wheel group.'
    [[ $action == install ]] || { uninstall; exit; }

    vm=$(systemd-detect-virt --vm || true)
    say "MoonWare v2  ·  user $USER  ·  $([[ $vm == none ]] && echo 'real hardware' || echo "VM: $vm")"
    echo '  This will update the system, install about 50 packages from the official Arch repos,'
    echo '  and add the MoonWare desktop as a new session. Existing desktops are not removed.'
    [[ $vm != none ]] || warn 'This is not a VM. MoonWare is a personal setup, so make a backup first.'
    ask 'Continue?' || exit 0

    if (( login )); then
        # readlink -f prints a path even when the link is missing, so check for it first.
        dm=/etc/systemd/system/display-manager.service current=
        [[ ! -L $dm ]] || current=$(basename "$(readlink "$dm")")
        if [[ -n $current && $current != sddm.service ]]; then
            warn "Keeping your login manager (${current%.service}). Pick MoonWare v2 in its session list."
            login=0
        fi
    fi
    (( login )) && PKGS+=(sddm)

    work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
    if [[ -n ${MOONWARE_SRC:-} ]]; then src=$MOONWARE_SRC
    else
        say 'Downloading MoonWare'
        curl -fsSL "$REPO" | tar -xz -C "$work" --strip-components=1
        src=$work
    fi
    [[ -r $src/files/session/hypr/hyprland.lua ]] || die 'The download looks incomplete.'

    choose_themes
    say "Themes: ${picked[*]}  ·  starting with $start"

    say 'Installing packages (sudo)'
    sudo pacman -Syu --needed --noconfirm "${PKGS[@]}"

    say 'Copying the desktop'
    old=$HOME/moonware-backup-$(date +%F_%H%M%S)
    keep() { if [[ -e $1 ]]; then mkdir -p "$old"; mv "$1" "$old/"; fi; }
    keep "$HOME/MoonWare-v2"
    for c in "${CONFIGS[@]}"; do keep "$HOME/.config/moonware-$c"; done
    mkdir -p "$HOME/MoonWare-v2" "$HOME/.config" "$HOME/.local/bin" "$HOME/.local/share/sounds/MoonWare" "$HOME/.cache/moonware-v2"
    cp -r "$src/files/session" "$HOME/MoonWare-v2/session"
    for n in "${order[@]}"; do has "$n" "${picked[@]}" || rm -f "$HOME/MoonWare-v2/session/walls/$n.png"; done
    ln -sfn "$HOME/MoonWare-v2/session/theme" "$HOME/.local/bin/moonware-theme"
    install -m 755 "$src/files/recover" "$HOME/MoonWare-v2/recover"
    cp -r "$src/files/config/." "$HOME/.config/"
    cp -r "$src/files/sounds/." "$HOME/.local/share/sounds/MoonWare/"
    for b in "${BINS[@]}"; do install -m 755 "$src/files/bin/$b" "$HOME/.local/bin/$b"; done
    sed -i "s#@HOME@#$HOME#" "$HOME/MoonWare-v2/session/notifications/config.json"
    [[ $vm == none ]] || touch "$HOME/.cache/moonware-v2/rain-off"   # no GPU in most VMs
    # Terminal look, also for kitty started from the launcher. Existing kitty settings are kept.
    install -D -m 644 "$src/files/session/shell/moonware.fish" "$HOME/.config/fish/conf.d/moonware.fish"
    if [[ ! -e $HOME/.config/kitty/kitty.conf ]]; then
        mkdir -p "$HOME/.config/kitty"
        echo 'include ~/MoonWare-v2/session/kitty/kitty.conf' > "$HOME/.config/kitty/kitty.conf"
    fi
    if [[ ! -e $HOME/.config/fastfetch/config.jsonc ]]; then
        install -D -m 644 "$src/files/session/shell/fastfetch.jsonc" "$HOME/.config/fastfetch/config.jsonc"
    fi
    # kitty crashes on VirtualBox's 3D driver, so only kitty draws in software there.
    if [[ $vm == oracle && ! -e $HOME/.local/bin/kitty ]]; then
        printf '%s\n' '#!/bin/sh' 'LIBGL_ALWAYS_SOFTWARE=1 exec /usr/bin/kitty "$@"' > "$HOME/.local/bin/kitty"
        chmod 755 "$HOME/.local/bin/kitty"
    fi
    xdg-user-dirs-update || true

    say 'Adding the session (sudo)'
    sudo install -m 755 "$src/files/system/moonware-v2-session" /usr/local/bin/moonware-v2-session
    sudo install -D -m 644 "$src/files/system/moonware-v2.desktop" /usr/share/wayland-sessions/moonware-v2.desktop
    sudo systemctl enable --now power-profiles-daemon.service upower.service >/dev/null 2>&1 || warn 'Power profiles are unavailable here.'
    if (( login )); then
        t=/usr/share/sddm/themes/moonware
        sudo install -d -m 755 $t /etc/sddm.conf.d
        sudo install -m 644 "$src"/files/sddm/* "$src"/files/session/walls/*.png $t/
        sudo install -d -o "$USER" -m 755 /var/lib/moonware-greeter
        printf '[Theme]\nCurrent=moonware\n' | sudo tee /etc/sddm.conf.d/99-moonware.conf >/dev/null
        sudo systemctl enable sddm.service >/dev/null 2>&1
        sudo systemctl set-default graphical.target >/dev/null 2>&1
    fi
    "$HOME/MoonWare-v2/session/theme" link
    [[ -f $HOME/MoonWare-v2/session/walls/$start.png ]] || start=${picked[0]}
    # Picked by hand means you want to see it, even if it was hidden before.
    if [[ -n $themes && $themes != all ]]; then "$HOME/MoonWare-v2/session/theme" show "${picked[@]}" >/dev/null; fi
    echo "$start" > "$HOME/.cache/moonware-v2/current"
    "$HOME/MoonWare-v2/session/tint" "$start" --files
    Hyprland --verify-config -c "$HOME/MoonWare-v2/session/hypr/hyprland.lua" 2>&1 | grep -q 'config ok' || die 'The Hyprland config did not pass its check. Nothing was started.'

    say 'Done. Reboot and choose "MoonWare v2".'
    echo '  Super + /                  all keybinds'
    echo '  Super + Space              app launcher'
    echo '  Super + Ctrl + Shift + W   next wallpaper'
    echo '  moonware-theme help        hide, remove or make themes'
    [[ $vm == none ]] || echo '  Live rain is off in VMs. Turn it on in the control center under Display.'
    [[ $vm != oracle ]] || warn 'VirtualBox: 3D Acceleration must be on (Settings, Expert, Display), or login returns to the login screen.'
    [[ ! -d $old ]] || echo "  Your previous MoonWare files are in $old"
}

main "$@"
