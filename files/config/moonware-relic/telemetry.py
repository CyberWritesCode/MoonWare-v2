#!/usr/bin/env python3
"""Read system counters locally. Never query a sleeping discrete GPU."""
from pathlib import Path
import json,shutil,subprocess,sys,time,signal
signal.signal(signal.SIGPIPE,signal.SIG_DFL)
def read(p,default=''):
    try:return Path(p).read_text().strip()
    except OSError:return default
def num(p,scale=1):
    try:return round(float(read(p))/scale)
    except ValueError:return None
def temps():
    return {read(p/'name'):num(p/'temp1_input',1000) for p in Path('/sys/class/hwmon').glob('hwmon*') if read(p/'name') in ('amdgpu','k10temp','nvme')}
cards={read(p/'vendor'):p for p in Path('/sys/class/drm').glob('card[0-9]*/device') if p.parent.name[4:].isdigit()}
nv=cards.get('0x10de'); amd=cards.get('0x1002')
bat=next(Path('/sys/class/power_supply').glob('BAT*'),Path('/nonexistent'))
def counters():
    c=list(map(int,read('/proc/stat').splitlines()[0].split()[1:9]))
    return sum(c),c[3]+c[4]
def network():
    routes=[l.split() for l in read('/proc/net/route').splitlines()[1:] if len(l.split())>7 and l.split()[1]=='00000000']
    nic=min(routes,key=lambda l:int(l[6]))[0] if routes else ''
    if not nic:
        nic=next((p.name for p in Path('/sys/class/net').glob('*') if p.name!='lo' and (p/'device').exists() and read(p/'operstate')=='up'),'')
    n=Path('/sys/class/net')/nic/'statistics'
    return nic,num(n/'rx_bytes'),num(n/'tx_bytes')
def disk(path):
    d=shutil.disk_usage(path)
    return dict(pct=round(100*d.used/d.total),free=round(d.free/2**30,1),total=round(d.total/2**30,1))
def nvidia(details):
    state=read(nv/'power/runtime_status') if nv else ''
    result=dict(state=state or 'unavailable',load=None,temp=None,vram=None,total=None)
    if details and state=='active':
        try:
            row=subprocess.check_output(['nvidia-smi','--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total','--format=csv,noheader,nounits'],timeout=1,stderr=subprocess.DEVNULL,text=True).splitlines()[0]
            vals=[round(float(v.strip())) if v.strip().replace('.', '', 1).isdigit() else None for v in row.split(',')]
            result.update(zip(['load','temp','vram','total'],vals))
        except (OSError,subprocess.SubprocessError,IndexError):pass
    return result
def sample(detail):
    global prev,prior,then
    now=time.monotonic();c=counters();net=network()
    cpu=round(100*(1-(c[1]-prev[1])/max(1,c[0]-prev[0])))
    def rate(i):
        if not net[0] or net[0]!=prior[0] or None in (net[i],prior[i]):return None
        return round(max(0,(net[i]-prior[i])/(now-then))/1024,1)
    down,up=rate(1),rate(2)
    prev,prior,then=c,net,now
    mem={l.split(':')[0]:int(l.split()[1]) for l in read('/proc/meminfo').splitlines() if l.startswith(('MemTotal:','MemAvailable:'))}
    used=mem['MemTotal']-mem['MemAvailable'];t=temps()
    return dict(cpu=max(0,min(cpu,100)),ram=round(100*used/mem['MemTotal']),used=round(used/2**20,1),total=round(mem['MemTotal']/2**20,1),gpu=num(amd/'gpu_busy_percent') if amd else None,ct=t.get('k10temp'),gt=t.get('amdgpu'),dt=t.get('nvme'),battery=num(bat/'capacity'),charging=read(bat/'status','Unavailable'),power=num(bat/'power_now',1e6),cycles=num(bat/'cycle_count'),nic=net[0],rx=down,tx=up,root=disk('/'),home=disk(Path.home()),nv=nvidia(detail),uptime=int(float(read('/proc/uptime').split()[0])))
if __name__=='__main__':
    if '--nvidia' in sys.argv:
        print(json.dumps(nvidia(True)));sys.exit()
    prev,prior,then=counters(),network(),time.monotonic()
    time.sleep(.2)
    while True:
        detail='--detail' in sys.argv
        print(json.dumps(sample(detail)),flush=True)
        if '--once' in sys.argv:break
        time.sleep(2)
