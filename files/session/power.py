#!/usr/bin/python3
"""MoonWare v2 power policy. Lifetime follows this compositor's IPC socket."""
import fcntl, json, os, re, signal, socket, subprocess, sys
from pathlib import Path
from gi.repository import Gio, GLib, GLibUnix

PP = 'org.freedesktop.UPower.PowerProfiles'
UP = 'org.freedesktop.UPower'
GAME = re.compile(r'steam_app_\d+|silksong(?:\.exe)?|hollow[ _]knight(?:\.exe)?|hydroneer(?:\.exe)?|haste(?:\.exe)?|warframe\.x64\.exe|charlie murder|cyberpunk2077\.exe', re.I)
MC = re.compile(r"^(?:OneClient.*? - )?Minecraft(?:[ *]+1\.\d+|[ *]+2[6-9]\.|$)", re.I)

def game(w):
    cls = w.get('class','')
    if cls.lower() in ('minecraft-launcher','steam'): return False
    if GAME.fullmatch(cls) or MC.match(cls) or cls.startswith('OneClient - Minecraft'): return True
    if cls and not re.search('java|glfw|lwjgl|minecraft|oneclient|mojang|^net\\.',cls,re.I): return False
    return any(MC.match(w.get(k,'')) for k in ('initialTitle','title'))

def policy(battery, gaming):
    if battery: return 'power-saver'
    return 'performance' if gaming else 'balanced'

def proxy(name):
    return Gio.DBusProxy.new_for_bus_sync(Gio.BusType.SYSTEM,Gio.DBusProxyFlags.NONE,None,
        name,'/'+name.replace('.','/'),name,None)

def low_level(on_battery, percent, prior):
    if not on_battery or percent > 22: return 0
    if percent <= 10: return 2
    if percent <= 20: return max(1,prior)
    return prior

def main():
    if os.getenv('MOONWARE_SESSION')!='v2': sys.exit('Requires MoonWare v2')
    folder=Path(os.environ['XDG_RUNTIME_DIR'])/'hypr'/os.environ['HYPRLAND_INSTANCE_SIGNATURE']
    lock=open(folder/'mw-power.lock','a')
    try: fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
    except BlockingIOError: return
    ipc=socket.socket(socket.AF_UNIX)
    ipc.connect(str(folder/'.socket2.sock'))
    loop=GLib.MainLoop()
    pp,up=proxy(PP),proxy(UP)
    def read(obj,key): return obj.get_cached_property(key).unpack()
    initial=read(pp,'ActiveProfile')
    restore=not read(pp,'ActiveProfileHolds')
    cookie=None
    last=None
    pending=0
    buf=b''
    def unheld_profile():
        props=pp.get_connection().call_sync(PP,pp.get_object_path(),'org.freedesktop.DBus.Properties','GetAll',
            GLib.Variant('(s)',(PP,)),None,Gio.DBusCallFlags.NONE,4000,None).unpack()[0]
        return None if props['ActiveProfileHolds'] else props['ActiveProfile']
    def set_base(value):
        pp.get_connection().call_sync(PP,pp.get_object_path(),'org.freedesktop.DBus.Properties','Set',
            GLib.Variant('(ssv)',(PP,'ActiveProfile',GLib.Variant('s',value))),None,
            Gio.DBusCallFlags.NONE,4000,None)
    def release():
        nonlocal cookie
        if cookie is not None:
            old,cookie=cookie,None
            try: pp.ReleaseProfile('(u)',old)
            except GLib.Error as err: print(err,file=sys.stderr)
    def update():
        nonlocal pending,last,cookie
        pending=0
        try:
            clients=json.loads(subprocess.check_output(['hyprctl','clients','-j'],timeout=3))
            target=policy(read(up,'OnBattery'),any(game(c) for c in clients if c.get('mapped',True)))
            if target==last: return False
            release()
            if target!='balanced':
                cookie=pp.HoldProfile('(sss)',target,'Battery operation' if target=='power-saver' else 'Game on AC','MoonWare.v2')
            elif unheld_profile() in ('performance','power-saver'):
                set_base('balanced')
            last=target
            print('Policy',target,flush=True)
        except Exception as err:
            print(err,file=sys.stderr,flush=True)
        return False
    def queue(*args):
        nonlocal pending
        if not pending: pending=GLib.timeout_add(350,update)
    battery=Gio.DBusProxy.new_for_bus_sync(Gio.BusType.SYSTEM,Gio.DBusProxyFlags.NONE,None,
        UP,'/org/freedesktop/UPower/devices/DisplayDevice',UP+'.Device',None)
    level=0
    def battery_check(*args):
        nonlocal level
        prop=battery.get_cached_property('Percentage')
        if prop is None or not battery.get_name_owner(): return
        percent=prop.unpack()
        next_level=low_level(read(up,'OnBattery'),percent,level)
        if next_level>level:
            subprocess.Popen(['notify-send','-a','MoonWare','-u','critical' if next_level==2 else 'normal',
                f'Battery at {percent:.0f}%', 'Save your work and plug in now.' if next_level==2 else 'Power saver is recommended. Connect the charger soon.'])
        level=next_level
    def changed(obj,attrs,invalidated):
        if 'OnBattery' in attrs.unpack():
            queue()
            battery_check()
    def sleep_event(conn,sender,path,iface,signal_name,params):
        if not params.unpack()[0]:
            subprocess.Popen([str(Path(__file__).with_name('displays')),'wake'])
            queue()
            battery_check()
    pp.get_connection().signal_subscribe('org.freedesktop.login1','org.freedesktop.login1.Manager',
        'PrepareForSleep','/org/freedesktop/login1',None,Gio.DBusSignalFlags.NONE,sleep_event)
    battery.connect('g-properties-changed',battery_check)
    def event(sock,cond):
        nonlocal buf
        data=ipc.recv(65536)
        if not data:
            loop.quit()
            return False
        lines= (buf+data).split(b'\n')
        buf=lines.pop()
        for line in lines:
            if line.startswith((b'openwindow>>',b'closewindow>>',b'configreloaded>>')) or (
                line.startswith(b'windowtitlev2>>') and b'minecraft' in line.lower()):
                queue()
                break
        return True
    GLib.io_add_watch(ipc,GLib.PRIORITY_DEFAULT,GLib.IO_IN|GLib.IO_HUP,event)
    up.connect('g-properties-changed',changed)
    for sig in (signal.SIGTERM,signal.SIGINT,signal.SIGHUP):
        GLibUnix.signal_add(GLib.PRIORITY_DEFAULT,sig,lambda *_: loop.quit())
    try:
        if restore and initial!='balanced': set_base('balanced')
        update()
        battery_check()
        loop.run()
    finally:
        release()
        if restore and initial!='balanced' and unheld_profile()=='balanced':
            set_base(initial)
if __name__=='__main__': main()
