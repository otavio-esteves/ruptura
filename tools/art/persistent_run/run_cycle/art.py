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
GUN=cut([(69,53),(98,51),(101,54),(108,55),(109,60),(97,61),(96,73),(90,75),(89,61),(72,61)])
# The forward supporting palm in the reference is not part of the weapon.
for y in range(GUN.height):
    for x in range(GUN.width):
        r,g,b,a=GUN.getpixel((x,y))
        if r>80 and r>g*1.25: GUN.putpixel((x,y),(0,0,0,0))
# Reconstruct the solid magazine hidden by the source supporting palm.
# Removing that palm must not leave a hollow or dangling weapon fragment.
gd=ImageDraw.Draw(GUN)
gd.polygon([(90,59),(95,59),(95,71),(93,73),(90,72)],fill='#1d191d')
gd.polygon([(92,61),(94,61),(94,70),(92,71)],fill='#393036')
gd.line([(91,61),(91,68)],fill='#514047',width=1)
BOOT=cut([(77,102),(87,102),(89,106),(98,107),(100,110),(100,113),(79,114),(76,111)])

def stamp(dst,src,sa,sb,ta,tb,shade=1):
    """Rigid nearest mapping only: no image part may be stretched along a bone."""
    s=sub(sb,sa); t=sub(tb,ta); sl=norm(s);tl=norm(t)
    if not math.isclose(sl,tl,abs_tol=1e-8):
        raise ValueError("Artwork must be rigid; construct garment contours from the joints instead")
    sx,sy=mul(s,1/sl);tx,ty=mul(t,1/tl);scale=1.0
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

def unit(v):
    return mul(v,1/norm(v))

def garment(a,b,c,widths,base,shadow,light):
    layer=Image.new('RGBA',(128,128));d=ImageDraw.Draw(layer)
    # Union the two links before shading. A single concave polygon can
    # self-intersect when the approved gait folds its knee deeply.
    segment(d,a,b,widths[0],widths[1],INK)
    segment(d,b,c,widths[1],widths[2],INK)
    segment(d,a,b,widths[0]-1,widths[1]-1,base)
    segment(d,b,c,widths[1]-1,widths[2]-1,base)
    # Surface shading is clipped to the single silhouette; there is no joint outline inside it.
    surface=Image.new('RGBA',layer.size);sd=ImageDraw.Draw(surface)
    for p,q,w0,w1 in [(a,b,widths[0],widths[1]),(b,c,widths[1],widths[2])]:
        axis=unit(sub(q,p));n=(-axis[1],axis[0])
        sd.polygon([add(p,mul(n,w0-1)),add(q,mul(n,w1-1)),add(q,mul(n,max(0,w1-3))),add(p,mul(n,max(0,w0-3)))],fill=shadow)
        sd.line([add(p,mul(n,-max(0,w0-2))),add(q,mul(n,-max(0,w1-2)))],fill=light,width=1)
    mask=Image.new('L',layer.size);md=ImageDraw.Draw(mask)
    segment(md,a,b,widths[0]-1,widths[1]-1,255)
    segment(md,b,c,widths[1]-1,widths[2]-1,255)
    surface.putalpha(Image.composite(surface.getchannel('A'),Image.new('L',layer.size),mask))
    layer.alpha_composite(surface)
    return layer

def local_polygon(d,points,origin,axis,color):
    normal=(-axis[1],axis[0])
    d.polygon([add(origin,add(mul(axis,x),mul(normal,y))) for x,y in points],fill=color)

def leg_layer(q,near):
    h,k,a=q['hip'],q['knee'],q['ankle']
    layer=garment(h,k,a,(7.5,6,3.5),CLOTH if near else '#262329','#201c23','#493c43' if near else '#393139')
    d=ImageDraw.Draw(layer);thigh=unit(sub(k,h));shin=unit(sub(a,k))
    # Fixed-size clusters belong to their anatomical thigh, never stretched textures.
    wound=add(h,mul(thigh,15 if near else 12))
    local_polygon(d,[(-4,-3),(-1,-4),(1,-2),(4,-3),(3,0),(4,3),(0,2),(-2,4),(-3,1)],wound,thigh,'#171419')
    local_polygon(d,[(-3,-2),(-1,-3),(1,-1),(3,-2),(2,0),(3,2),(0,1),(-1,3),(-2,0)],wound,thigh,'#c57d55' if near else '#a75c45')
    local_polygon(d,[(-2,-2),(0,-2),(0,0),(2,0),(0,1),(-1,1)],wound,thigh,'#efb07b' if near else '#d98a61')
    # Cloth folds follow the leg without outlining the knee as a separate object.
    local_polygon(d,[(-1,-3),(0,2),(1,3),(1,-2)],add(k,mul(shin,5)),shin,'#4b3b42' if near else '#393039')
    local_polygon(d,[(0,-2),(1,2),(2,2),(1,-2)],add(k,mul(shin,11)),shin,'#211d23')
    # A shoe is rigid in both axes. The previous cutout was compressed along one axis.
    stamp(layer,BOOT,(82,111),(92,111),a,add(a,rot((10,0),q['pitch'])),1 if near else .83)
    return layer

# Rest-binding values are constant for all phases. The motion rig stays intact;
# visible arm lengths match the source character instead of its debug glyph.
ARM_UPPER_LENGTH=17.0
ARM_FORE_LENGTH=21.0
ARM_SHOULDER_OFFSET=(-15.0,0.0)

def arm_binding(q):
    mapped=dict(q)
    mapped['shoulder']=add(q['shoulder'],ARM_SHOULDER_OFFSET)
    mapped['elbow']=add(mapped['shoulder'],mul(unit(sub(q['elbow'],q['shoulder'])),ARM_UPPER_LENGTH))
    mapped['hand']=add(mapped['elbow'],mul(unit(sub(q['hand'],q['elbow'])),ARM_FORE_LENGTH))
    return mapped

def arm_layer(q,near,gun=False):
    q=arm_binding(q)
    s,e,h=q['shoulder'],q['elbow'],q['hand']
    layer=garment(s,e,h,(6,4.5,3.5),CLOTH if near else '#262329','#1d1920','#4b3b43' if near else '#393039')
    d=ImageDraw.Draw(layer);upper=unit(sub(e,s));fore=unit(sub(h,e))
    # Forearm skin, rolled white cuff, and glove have fixed widths and lengths.
    segment(d,add(e,mul(fore,1)),add(h,mul(fore,-3)),3,3,'#c77e59' if near else '#a9684e')
    d.line([add(e,mul(fore,2)),add(h,mul(fore,-4))],fill='#efb080' if near else '#d38e66',width=3)
    local_polygon(d,[(-2,-3),(1,-3),(2,-2),(2,2),(1,3),(-2,3)],e,fore,'#e8ded1' if near else '#b5a89c')
    local_polygon(d,[(-1,-2),(0,-2),(1,2),(-1,2)],e,fore,'#fff0d8' if near else '#d2c6b8')
    local_polygon(d,[(-3,-3),(2,-3),(3,-1),(2,3),(-3,3)],h,fore,'#211c22')
    local_polygon(d,[(-2,-2),(0,-2),(1,1),(-2,1)],h,fore,'#493941' if near else '#332a31')
    # Torn shoulder/sleeve marks, anchored to the upper arm and sized in pixels.
    local_polygon(d,[(-1,-2),(2,-3),(4,-2),(3,0),(0,1),(-1,0)],add(s,mul(upper,2)),upper,'#db976b' if near else '#a9684e')
    local_polygon(d,[(0,-3),(2,-2),(4,-3),(3,0),(0,1),(-1,0)],add(s,mul(upper,7)),upper,'#9c1b26')
    local_polygon(d,[(0,-2),(1,-3),(2,-1),(4,-1),(3,1),(1,1),(0,2),(-1,0)],add(s,mul(upper,9)),upper,'#ddd2c2' if near else '#b8a899')
    muzzle=None;angle=None
    if gun:
        angle=-.10+.04*math.cos(q['phase']*math.tau)
        pivot=add(h,(-1,-1))
        stamp(layer,GUN,(77,63),(87,63),pivot,add(pivot,rot((10,0),angle)))
        muzzle=add(pivot,rot((31,-6),angle))
    return layer,muzzle,angle

# A single canonical jacket recovered from the original pose. Its silhouette,
# coat tail, collar and belt are reused rather than redrawn independently.
CORE=cut([(24,57),(32,56),(38,54),(43,44),(55,43),(64,47),(69,53),
          (70,72),(65,78),(57,81),(44,79),(36,73),(29,73),(25,68),(24,64)])
cd=ImageDraw.Draw(CORE)
# The original horizontal arms occlude this band; author the hidden fabric once.
cd.polygon([(42,55),(60,55),(67,57),(69,71),(63,77),(45,77),(35,70),(37,63)],fill='#2a252c')
cd.polygon([(42,55),(48,56),(45,64),(43,72),(47,76),(39,74),(35,70),(38,63)],fill='#19171d')
cd.polygon([(48,55),(54,56),(52,65),(49,73),(53,76),(46,76),(44,72)],fill='#41343b')
cd.polygon([(58,53),(64,54),(66,61),(64,71),(60,76),(54,75),(58,66)],fill='#d8ccba')
cd.polygon([(61,55),(64,56),(64,64),(61,72),(58,74),(59,66)],fill='#ede0c8')
cd.polygon([(53,51),(58,53),(60,57),(55,63),(52,62),(54,58),(51,55)],fill='#17151b')
cd.polygon([(54,52),(57,54),(58,57),(55,60),(54,58),(55,56)],fill='#59424a')
cd.polygon([(61,54),(64,55),(64,58),(61,59)],fill='#981c25')
cd.polygon([(61,59),(64,59),(63,70),(58,77),(55,75),(59,67)],fill='#a51b25')
cd.polygon([(62,60),(62,68),(58,74),(57,74),(60,66)],fill='#c52b30')
# Small fixed clusters describe the jacket fabric without stretching a source crop.
for polygon,color in [([(39,67),(41,65),(41,69),(39,71)],'#4a3840'),
                       ([(45,69),(47,67),(47,71),(45,73)],'#514049'),
                       ([(49,61),(50,60),(50,64),(48,66)],'#514049'),
                       ([(38,72),(40,73),(40,75),(37,74)],'#6c1d28')]:
    cd.polygon(polygon,fill=color)
# Belt is one rigid shared feature, covered by the thigh pouch when necessary.
cd.polygon([(45,75),(63,74),(65,77),(46,80),(43,78)],fill='#17151a')
cd.line([(47,76),(61,75)],fill='#69504a',width=1)
cd.rectangle((54,75,58,79),outline='#c5bca9');cd.point((56,77),fill='#706359')
POUCH=cut([(44,74),(49,75),(52,79),(50,85),(43,87),(41,84),(42,78)])


def torso_layer(p):
    """Rigid canonical torso, attached at the source pelvis, including its own collar."""
    layer=Image.new('RGBA',(128,128));pelvis=p['pelvis'];angle=p['torso_angle']
    stamp(layer,CORE,(56,78),(56,48),pelvis,add(pelvis,rot((0,-30),angle)))
    return layer


def render(p):
    body=Image.new('RGBA',(128,128))
    body.alpha_composite(arm_layer(p['left'],False)[0])
    body.alpha_composite(leg_layer(p['left'],False))
    body.alpha_composite(leg_layer(p['right'],True))
    d=ImageDraw.Draw(body);pelvis=p['pelvis']
    d.polygon([add(pelvis,v) for v in [(-8,-4),(8,-4),(9,5),(3,8),(-4,8),(-9,4)]],fill=CLOTH)
    body.alpha_composite(torso_layer(p))
    neck=add(pelvis,rot((9,-29),p['torso_angle']))
    neck=add(neck,(0,-(pelvis[1]-78)*.45))
    stamp(body,HEAD,(65,49),(65,29),neck,add(neck,rot((0,-20),p['torso_angle']*.2)))
    d=ImageDraw.Draw(body)
    # Source pouch is rigid and stays on the same anatomical thigh.
    hip=p['right']['hip'];thigh=unit(sub(p['right']['knee'],hip));normal=(-thigh[1],thigh[0])
    pouch=add(add(hip,mul(thigh,3)),mul(normal,5))
    stamp(body,POUCH,(46,80),(46,90),pouch,add(pouch,mul(thigh,10)))
    arms,muzzle,angle=arm_layer(p['right'],True,True)
    full=body.copy();full.alpha_composite(arms)
    # Preserve layer equality while removing at most two isolated raster pixels.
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
    return full,body,arms,{'pivot':list(arm_binding(p['right'])['shoulder']),'muzzle':list(muzzle),'angle':angle}
