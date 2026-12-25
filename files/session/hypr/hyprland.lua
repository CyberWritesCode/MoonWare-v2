hl.monitor({output="",mode="preferred",position="auto",scale=1})
-- Border colours follow the wallpaper (session/tint).
local accent, hot = "54e6f4", "ff465e"
local tintFile = io.open(os.getenv("HOME").."/MoonWare-v2/session/accent/border","r")
if tintFile then
    local a, b = tintFile:read("*l"), tintFile:read("*l")
    if a and a:match("^%x%x%x%x%x%x$") then accent = a end
    if b and b:match("^%x%x%x%x%x%x$") then hot = b end
    tintFile:close()
end
hl.config({
 general={gaps_in=5,gaps_out=10,border_size=2,col={active_border={colors={"rgb("..accent..")","rgb(415075)","rgb("..hot..")"},angle=25},inactive_border="rgb(263441)"}},
 misc={disable_hyprland_logo=true,disable_splash_rendering=true,background_color="rgb(0b1019)"},
 input={kb_layout="us",numlock_by_default=true,touchpad={natural_scroll=true}},
 decoration={rounding=6,blur={enabled=false},shadow={enabled=false}},
 animations={enabled=true}
})
hl.animation({leaf="global",enabled=true,speed=2,bezier="default"})
hl.env("QT_QPA_PLATFORMTHEME","qt6ct")
-- MoonWare cinematics: skyline reveal from the greeter art plus the login cue.
hl.layer_rule({ match = { namespace = "moonware-reveal" }, no_anim = true })
hl.layer_rule({ match = { namespace = "moonware-power" }, no_anim = true })
hl.on("hyprland.start",function()
 hl.exec_cmd("timeout 3s qs -n -p ~/.config/moonware-reveal")
 hl.exec_cmd("pw-play ~/.local/share/sounds/MoonWare/stereo/desktop-login.oga")
 hl.exec_cmd("~/MoonWare-v2/session/devices")
 hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE; systemctl --user reset-failed hyprpolkitagent.service; systemctl --user restart hyprpolkitagent.service")
 hl.exec_cmd("~/MoonWare-v2/recover save")
 hl.exec_cmd("~/MoonWare-v2/session/wall restore")
 hl.exec_cmd("~/MoonWare-v2/session/power.py")
 hl.exec_cmd("~/MoonWare-v2/session/night daemon")
 hl.exec_cmd("~/MoonWare-v2/session/rain start")
 for _,cmd in ipairs({"~/MoonWare-v2/session/bar start","swaync -s ~/MoonWare-v2/session/notifications/style.css -c ~/MoonWare-v2/session/notifications/config.json","~/MoonWare-v2/session/clips watch","hypridle -c ~/MoonWare-v2/session/hypr/hypridle.conf"}) do hl.exec_cmd(cmd) end
end)
local d=hl.dsp
local function bind(key,action,opts) hl.bind("SUPER + "..key,action,opts) end
for key,cmd in pairs({RETURN="kitty -c ~/MoonWare-v2/session/kitty/kitty.conf",B="firefox",E="dolphin",L="~/MoonWare-v2/session/lock",SPACE="rofi -config ~/MoonWare-v2/session/rofi/config.rasi -show drun",["CTRL + RETURN"]="rofi -config ~/MoonWare-v2/session/rofi/config.rasi -show drun",["CTRL + P"]="bash ~/MoonWare-v2/session/hypr/session.sh",N="swaync-client -t"}) do bind(key,d.exec_cmd(cmd)) end
bind("Q",d.window.close())
bind("T",d.window.float({action="toggle"}))
bind("F",d.window.fullscreen({mode="fullscreen",action="toggle"}))
bind("M",d.window.fullscreen({mode="maximized",action="toggle"}))
bind("J",d.layout("togglesplit"))
bind("mouse:272",d.window.drag(),{mouse=true})
bind("mouse:273",d.window.resize(),{mouse=true})
for i=1,10 do
 bind(tostring(i%10),d.focus({workspace=i}))
 bind("SHIFT + "..(i%10),d.window.move({workspace=i}))
end
for _,dir in ipairs({"left","right","up","down"}) do
 bind(dir,d.focus({direction=dir}))
 bind("ALT + "..dir,d.window.swap({direction=dir:sub(1,1)}))
end
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("~/MoonWare-v2/session/osd volume-up"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("~/MoonWare-v2/session/osd volume-down"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("~/MoonWare-v2/session/osd mute"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("~/MoonWare-v2/session/osd mic-mute"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("~/MoonWare-v2/session/osd light-up"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("~/MoonWare-v2/session/osd light-down"),                  { locked = true, repeating = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("SUPER" .. " + SHIFT + right", hl.dsp.window.resize({ x = 100, y = 0, relative = true }), { repeating = true, description = "Increase window width with keyboard" })
hl.bind("SUPER" .. " + SHIFT + left", hl.dsp.window.resize({ x = -100, y = 0, relative = true }), { repeating = true, description = "Reduce window width with keyboard" })
hl.bind("SUPER" .. " + SHIFT + down", hl.dsp.window.resize({ x = 0, y = 100, relative = true }), { repeating = true, description = "Increase window height with keyboard" })
hl.bind("SUPER" .. " + SHIFT + up", hl.dsp.window.resize({ x = 0, y = -100, relative = true }), { repeating = true, description = "Reduce window height with keyboard" })
-- MoonWare deck: volume/brightness OSD and keybind sheet, started on first use.
hl.layer_rule({ match = { namespace = "moonware-osd" }, no_anim = true })
hl.layer_rule({ match = { namespace = "moonware-player" }, no_anim = true })
hl.layer_rule({ match = { namespace = "moonware-rain" }, no_anim = true })
hl.layer_rule({ match = { namespace = "moonware-bar" }, no_anim = true })
hl.layer_rule({ match = { namespace = "moonware-dock" }, no_anim = true })
hl.layer_rule({ match = { namespace = "moonware-keys" }, no_anim = true })
hl.layer_rule({ match = { namespace = "moonware-colour" }, no_anim = true })
hl.layer_rule({ match = { namespace = "moonware-glitch" }, no_anim = true })
hl.bind("SUPER + SHIFT + P",hl.dsp.exec_cmd("~/MoonWare-v2/session/pick"),{ description = "Pick a colour" })
hl.bind("SUPER + slash",hl.dsp.exec_cmd("~/MoonWare-v2/session/osd keys"),{ description = "Show keybinds" })
hl.bind("SUPER + CTRL + SHIFT + C",hl.dsp.exec_cmd("~/MoonWare-v2/session/crt toggle"),{ description = "Toggle CRT effect (Dogtown)" })
-- Project RELIC, started on first use. Rofi stays on Super+Space.
hl.env("RELIC_HUD","0")
hl.layer_rule({ match = { namespace = "moonware-hud" }, no_anim = true })
hl.bind("SUPER + R",hl.dsp.exec_cmd("~/.local/bin/relic toggle"),{ description = "Toggle RELIC diagnostics" })
hl.bind("SUPER + H",hl.dsp.exec_cmd("~/.local/bin/relic hud"),{ description = "Toggle RELIC desktop HUD" })

hl.on("config.reloaded", function() hl.exec_cmd("~/MoonWare-v2/session/crt sync") end)



bind("CTRL + SHIFT + W",d.exec_cmd("~/MoonWare-v2/session/wall next"))
bind("CTRL + B",d.exec_cmd("~/MoonWare-v2/session/bar pin"),{description="Pin or hide the heavy bar"})
bind("Z",d.exec_cmd("~/MoonWare-v2/session/wall calm"),{description="Quiet place, and back"})

bind("CTRL + C",d.exec_cmd("~/MoonWare-v2/session/center"))

-- Capture and session-local text history
bind("V",d.exec_cmd("~/MoonWare-v2/session/clips open"))
bind("PRINT",d.exec_cmd("~/MoonWare-v2/session/capture menu"))
bind("ALT + S",d.exec_cmd("~/MoonWare-v2/session/capture area"))
bind("SHIFT + ALT + S",d.exec_cmd("~/MoonWare-v2/session/capture copy"))
bind("ALT + F",d.exec_cmd("~/MoonWare-v2/session/capture screen"))
bind("SHIFT + R",d.exec_cmd("~/MoonWare-v2/session/capture record"))

bind("CTRL + SHIFT + D",d.exec_cmd("~/MoonWare-v2/session/displays wake"),{locked=true,description="Wake displays"})
