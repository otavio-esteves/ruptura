"""Deterministic pixel renderer: one bind, masked textures, continuous cloth joins."""
from PIL import Image, ImageDraw, ImageEnhance
from pathlib import Path
import math
from rig import add, sub, mul, norm, rot
ROOT=Path(__file__).parent
INK='#181519'; CLOTH='#302b30'

def clean(im):
    """Binary alpha and one 64-colour bind palette, no dithering or random noise."""
    a=im.getchannel('A').point(lambda v:255 if v>=128 else 0)
    rgb=im.convert('RGB').quantize(colors=64,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGB')
    rgb.putalpha(a);return rgb
SOURCE=clean(Image.open(ROOT/'source/reference_v4.png').convert('RGBA').crop((0,0,362,362)).resize((121,121),Image.Resampling.NEAREST))

def cut(points):
    mask=Image.new('L',SOURCE.size);ImageDraw.Draw(mask).polygon(points,fill=255)
    out=SOURCE.copy();out.putalpha(Image.composite(SOURCE.getchannel('A'),Image.new('L',SOURCE.size),mask));return out

HEAD=cut([(49,39),(50,31),(64,17),(90,18),(96,31),(87,43),(82,50),(67,51),(60,45)])
UPPER=cut([(35,41),(44,42),(48,48),(45,56),(39,60),(31,55),(30,49)])
FORE=cut([(44,58),(52,58),(68,59),(75,61),(75,67),(68,69),(47,68),(43,65)])
GUN=cut([(69,53),(98,51),(101,54),(108,55),(109,60),(97,61),(96,73),(90,75),(89,61),(72,61)])
# The forward supporting palm in the reference is not part of the weapon.
for y in range(GUN.height):
    for x in range(GUN.width):
        r,g,b,a=GUN.getpixel((x,y))
        if r>80 and r>g*1.25: GUN.putpixel((x,y),(0,0,0,0))
BOOT=cut([(77,102),(87,102),(89,106),(98,107),(100,110),(100,113),(79,114),(76,111)])
THIGH_R=cut([(55,76),(63,76),(77,83),(80,92),(73,96),(64,90)])
SHIN_R=cut([(68,92),(79,92),(84,103),(82,106),(74,105)])
THIGH_L=cut([(43,77),(56,78),(55,88),(40,96),(28,97),(28,89)])
SHIN_L=cut([(24,93),(34,95),(24,103),(20,108),(14,105),(16,98)])
TORSO=cut([(43,43),(57,44),(66,49),(69,56),(62,58),(58,69),(69,70),(66,76),(57,80),(43,78),(34,72),(35,65),(40,56)])
# The reference has arms covering the shirt and jacket: reconstruct that occlusion once.
d=ImageDraw.Draw(TORSO)
d.polygon([(42,53),(62,53),(70,70),(67,77),(56,80),(42,77),(34,71),(36,63)],fill=CLOTH)
d.polygon([(55,52),(61,54),(62,69),(58,74),(51,73),(53,59)],fill='#e7dfd2')
d.polygon([(51,51),(55,54),(51,67),(46,72),(42,72),(47,62)],fill='#4b3c40')
d.polygon([(58,55),(61,56),(59,69),(55,76),(52,74),(57,64)],fill='#a91920')
d.line([(45,55),(42,65),(39,69)],fill='#181519',width=2)
# Preserve the torn coat tail and shoulder motif as source texture.
TAIL=cut([(24,56),(33,57),(39,62),(38,72),(31,73),(28,68),(24,68),(25,64)])


def stamp(dst,src,sa,sb,ta,tb,shade=1):
    """Inverse nearest mapping; texture length changes never change the rig."""
    s=sub(sb,sa); t=sub(tb,ta); sl=norm(s);tl=norm(t)
    sx,sy=mul(s,1/sl);tx,ty=mul(t,1/tl);scale=sl/tl
    # local dest -> source basis
    aa=sx*tx*scale+sy*ty; bb=sx*ty*scale-sy*tx
    dd=sy*tx*scale-sx*ty; ee=sy*ty*scale+sx*tx
    cc=sa[0]-aa*ta[0]-bb*ta[1];ff=sa[1]-dd*ta[0]-ee*ta[1]
    mapped=src.transform(dst.size,Image.Transform.AFFINE,(aa,bb,cc,dd,ee,ff),resample=Image.Resampling.NEAREST)
    if shade!=1:
        a=mapped.getchannel('A');mapped=ImageEnhance.Brightness(mapped).enhance(shade);mapped.putalpha(a)
    dst.alpha_composite(mapped)

def segment(d,a,b,wa,wb,color):
    v=sub(b,a); n=mul((-v[1],v[0]),1/norm(v))
    d.polygon([add(a,mul(n,wa)),add(b,mul(n,wb)),add(b,mul(n,-wb)),add(a,mul(n,-wa))],fill=color)
    d.ellipse((b[0]-wb,b[1]-wb,b[0]+wb,b[1]+wb),fill=color)

def leg_layer(q,near):
    layer=Image.new('RGBA',(128,128));d=ImageDraw.Draw(layer)
    h,k,a=q['hip'],q['knee'],q['ankle']; w=6 if near else 5.5
    segment(d,h,k,w,4,INK);segment(d,k,a,4,3,INK)
    segment(d,h,k,w-1,3,CLOTH if near else '#262329');segment(d,k,a,3,2,CLOTH if near else '#262329')
    if near:
        stamp(layer,THIGH_R,(59,80),(73,91),h,k)
        stamp(layer,SHIN_R,(73,94),(80,104),k,a)
    else:
        stamp(layer,THIGH_L,(49,81),(34,93),h,k)
        stamp(layer,SHIN_L,(29,95),(19,103),k,a)
    # Clip texture to continuous cloth silhouette; source scraps cannot detach.
    mask=Image.new('RGBA',(128,128));md=ImageDraw.Draw(mask)
    segment(md,h,k,w,4,'white');segment(md,k,a,4,3,'white')
    layer.putalpha(Image.composite(layer.getchannel('A'),Image.new('L',(128,128)),mask.getchannel('A')))
    stamp(layer,BOOT,(82,111),(96,111),a,add(a,rot((10,0),q['pitch'])),1 if near else .83)
    return layer

def arm_layer(q,near,gun=False):
    layer=Image.new('RGBA',(128,128));d=ImageDraw.Draw(layer)
    s,e,h=q['shoulder'],q['elbow'],q['hand']
    segment(d,s,e,4,3,INK);segment(d,e,h,3,3,INK)
    segment(d,s,e,3,2,CLOTH if near else '#262329')
    segment(d,e,h,2,2,'#e2b18a' if near else '#ad7354')
    stamp(layer,UPPER,(39,45),(39,57),s,e,1 if near else .82)
    stamp(layer,FORE,(47,63),(71,63),e,h,1 if near else .82)
    d=ImageDraw.Draw(layer);d.ellipse((h[0]-3,h[1]-2,h[0]+3,h[1]+2),fill='#29242a')
    muzzle=None;angle=None
    if gun:
        angle=.55+.12*math.cos(q['phase']*math.tau)
        pivot=add(h,(-1,-1))
        stamp(layer,GUN,(77,63),(87,63),pivot,add(pivot,rot((10,0),angle)))
        muzzle=add(pivot,rot((31,-6),angle))
    return layer,muzzle,angle

def render(p):
    body=Image.new('RGBA',(128,128));body.alpha_composite(arm_layer(p['left'],False)[0])
    body.alpha_composite(leg_layer(p['left'],False));body.alpha_composite(leg_layer(p['right'],True))
    pelvis=p['pelvis'];d=ImageDraw.Draw(body)
    d.polygon([add(pelvis,v) for v in [(-7,-3),(7,-3),(8,4),(0,8),(-7,4)]],fill=INK)
    d.polygon([add(pelvis,v) for v in [(-6,-3),(6,-3),(6,3),(0,6),(-6,3)]],fill=CLOTH)
    for src in [TAIL,TORSO]:
        stamp(body,src,(56,78),(56,48),pelvis,add(pelvis,rot((0,-30),p['torso_angle'])))
    # Head counteracts most pitch and half the pelvis bob, preserving silhouette.
    neck=add(p['shoulder'],(4,-1-(pelvis[1]-78)*.45))
    stamp(body,HEAD,(65,49),(65,29),neck,add(neck,rot((0,-20),p['torso_angle']*.2)))
    # Buckle and pouch remain bound to anatomical RIGHT hip throughout crossings.
    d=ImageDraw.Draw(body);x,y=add(p['right']['hip'],(-4,0))
    d.rounded_rectangle((x-4,y-1,x+2,y+8),radius=2,fill='#191519',outline='#1b1619')
    d.rectangle((x-3,y,x+1,y+6),fill='#503631');d.line((x-2,y+1,x,y+1),fill='#705047')
    x,y=add(pelvis,(3,-1));d.rectangle((x-2,y-1,x+1,y+2),outline='#c3bdb0')
    arms,muzzle,angle=arm_layer(p['right'],True,True)
    full=body.copy();full.alpha_composite(arms)
    # Remove tiny rasterisation islands from all matching layers, never joints.
    pixels={(x,y) for y in range(128) for x in range(128) if full.getpixel((x,y))[3]}
    while pixels:
        seed=pixels.pop();pending=[seed];component=[seed]
        while pending:
            x,y=pending.pop()
            for dx,dy in [(-1,0),(1,0),(0,-1),(0,1),(-1,-1),(1,1),(-1,1),(1,-1)]:
                at=(x+dx,y+dy)
                if at in pixels:pixels.remove(at);pending.append(at);component.append(at)
        if len(component)<=2:
            for at in component:
                for layer in [full,body,arms]:layer.putpixel(at,(0,0,0,0))
    return full,body,arms,{'pivot':list(p['right']['shoulder']),'muzzle':list(muzzle),'angle':angle}
