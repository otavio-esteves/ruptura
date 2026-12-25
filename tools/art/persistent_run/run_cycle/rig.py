"""Continuous anatomical model. Coordinates: right/down, anatomical right near camera.
No identity derives from x ordering; reflection is exclusively a render operation.
"""
import json
import math
from pathlib import Path
CONFIG = json.loads(Path(__file__).with_name('config.json').read_text())
TAU = math.tau

def add(a,b): return (a[0]+b[0],a[1]+b[1])
def sub(a,b): return (a[0]-b[0],a[1]-b[1])
def mul(a,s): return (a[0]*s,a[1]*s)
def norm(a): return math.hypot(*a)
def rot(a,t): return (a[0]*math.cos(t)-a[1]*math.sin(t),a[0]*math.sin(t)+a[1]*math.cos(t))
def hermite(a,b,va,vb,t,dt):
    return (2*t**3-3*t*t+1)*a+(t**3-2*t*t+t)*dt*va+(-2*t**3+3*t*t)*b+(t**3-t*t)*dt*vb

def track(u,keys):
    for (a,x,v),(b,y,w) in zip(keys,keys[1:]):
        if u <= b:
            return hermite(x,y,v,w,(u-a)/(b-a),b-a)
    return keys[-1][1]

def ik(root,target,a,b,sign=1):
    delta=sub(target,root); d=norm(delta)
    if not abs(a-b)+1e-5 < d < a+b-1e-5:
        raise ValueError(f'Unreachable IK target {d}: {root} -> {target}')
    axis=mul(delta,1/d); along=(a*a-b*b+d*d)/(2*d)
    height=math.sqrt(max(0,a*a-along*along))
    return add(root,add(mul(axis,along),mul((axis[1],-axis[0]),height*sign)))

def leg(phase,hip,c=CONFIG):
    u=(phase/TAU)%1; d=c['duty']; span=c['stride_pixels']*d; half=span/2
    # C1 landing/takeoff: stance has exactly -stride_pixels velocity per cycle.
    # Recovery first folds the heel behind, then drives the knee and extends.
    if u <= d:
        x=half-c['stride_pixels']*u; lift=0.0
    else:
        x=track(u,[(d,-half,-c['stride_pixels']),(.44,-half-5,0),(.68,3,105),(.87,half+4,0),(1,half,-c['stride_pixels'])])
        lift=track(u,[(d,0,0),(.48,20,0),(.68,16,-35),(.87,7,-70),(1,0,0)])
    ankle=(64+x,108-lift)
    knee=ik(hip,ankle,c['thigh'],c['shin'],1)
    # Rigid boot origin, ankle y=108 yields flat sole y=112 in stance.
    pitch=track(u,[(0,0,0),(d,0,0),(.48,.85,0),(.72,.25,-2),(1,0,0)])
    return dict(hip=hip,knee=knee,ankle=ankle,foot=add(ankle,rot((6,4),pitch)),pitch=pitch,support=u<d,phase=u)

def sample(phase,c=CONFIG):
    phase=phase%TAU; u=phase/TAU
    bob=c['bob']*math.sin(2*phase-.6)
    pelvis=(64,112-c['pelvis_height']+bob)
    torso_angle=.08+.012*math.sin(2*phase)
    shoulder=add(pelvis,rot((1,-31),torso_angle))
    head=add(shoulder,(3,-13-bob*.45))
    result={'phase':u,'pelvis':pelvis,'shoulder':shoulder,'head':head,'torso_angle':torso_angle}
    for name,offset,depth in [('right',0,1),('left',math.pi,-1)]:
        hip=add(pelvis,(depth*1.2,1))
        limb=leg(phase+offset,hip,c)
        # Arm forward when ipsilateral leg recovers backwards, elbow stays bent.
        swing=.55*math.cos(phase+offset)+.06*math.sin(2*phase+.3)
        arm_root=add(shoulder,(depth*1.8,0))
        elbow=add(arm_root,rot((0,c['upper_arm']),swing))
        hand=add(elbow,rot((c['forearm'],0),swing+.5))
        limb.update(shoulder=arm_root,elbow=elbow,hand=hand,id=name,depth=depth)
        result[name]=limb
    return result
