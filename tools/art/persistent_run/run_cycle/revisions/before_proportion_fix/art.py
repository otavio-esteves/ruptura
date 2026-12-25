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
    layer=garment(h,k,a,(6.5,5,3.5),CLOTH if near else '#262329','#201c23','#493c43' if near else '#393139')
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

def arm_layer(q,near,gun=False):
    s,e,h=q['shoulder'],q['elbow'],q['hand']
    layer=garment(s,e,h,(4.5,3.5,3),CLOTH if near else '#262329','#1d1920','#4b3b43' if near else '#393039')
    d=ImageDraw.Draw(layer);upper=unit(sub(e,s));fore=unit(sub(h,e))
    # Forearm skin, rolled white cuff, and glove have fixed widths and lengths.
    segment(d,add(e,mul(fore,1)),add(h,mul(fore,-3)),2,2,'#c77e59' if near else '#a9684e')
    d.line([add(e,mul(fore,2)),add(h,mul(fore,-4))],fill='#efb080' if near else '#d38e66',width=2)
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
        angle=.55+.12*math.cos(q['phase']*math.tau)
        pivot=add(h,(-1,-1))
        stamp(layer,GUN,(77,63),(87,63),pivot,add(pivot,rot((10,0),angle)))
        muzzle=add(pivot,rot((31,-6),angle))
    return layer,muzzle,angle

def torso_layer(p):
    """A single torso surface attached to the exact shoulder and pelvis of the rig."""
    layer=Image.new('RGBA',(128,128));d=ImageDraw.Draw(layer)
    pelvis=p['pelvis'];chest=p['shoulder'];axis=unit(sub(pelvis,chest));right=(axis[1],-axis[0])
    def point(x,y):return add(chest,add(mul(right,x),mul(axis,y)))
    def poly(points,color):d.polygon([point(x,y) for x,y in points],fill=color)
    # Neck and collar are filled underneath the head and shoulder caps.
    poly([(1,-4),(7,-4),(8,4),(1,6)],'#c57d55')
    poly([(3,-4),(7,-4),(7,1),(3,3)],'#efb080')
    poly([(-7,-2),(1,-1),(7,1),(10,9),(9,24),(8,32),(-9,34),(-12,29),(-11,12)],INK)
    poly([(-6,-1),(0,0),(6,2),(9,10),(8,24),(7,31),(-8,32),(-11,28),(-10,12)],CLOTH)
    # Charcoal jacket volume: broader over the ribs, tapered at the waist.
    poly([(-7,2),(-3,4),(-5,16),(-5,27),(-8,30),(-10,27),(-9,13)],'#46373e')
    poly([(-8,6),(-7,14),(-8,24),(-6,30),(-10,28),(-10,13)],'#211c23')
    poly([(1,2),(6,3),(7,10),(6,25),(2,30),(-1,27),(0,14)],'#d8cec0')
    poly([(3,4),(6,5),(6,13),(4,26),(1,28),(2,16)],'#eee2cb')
    # Lapels and collar: closed neck, no unrelated torso/head pivots.
    poly([(-3,0),(1,2),(3,5),(-1,12),(-4,8),(-2,7),(-5,4)],'#181519')
    poly([(-2,1),(1,3),(1,6),(-1,9),(-2,7),(-1,5)],'#5b4449')
    poly([(2,0),(6,1),(8,4),(5,7),(3,4),(1,5)],'#f0e3d0')
    poly([(3,5),(5,6),(4,9),(2,9)],'#961c26')
    poly([(2,9),(4,9),(3,22),(0,28),(-2,26),(0,20)],'#a51b27')
    poly([(3,10),(3,19),(0,25),(-1,25),(1,18)],'#c12a2f')
    # Jacket hem and short coat tails stay attached to the waist, not free-floating.
    poly([(-9,22),(-12,26),(-15,24),(-14,29),(-17,28),(-14,33),(-9,34),(-4,28)],INK)
    poly([(-10,25),(-13,27),(-12,29),(-14,29),(-12,31),(-9,32),(-6,28)],'#4a2731')
    poly([(-11,27),(-13,28),(-11,29),(-12,30),(-9,30),(-8,28)],'#8d1c27')
    poly([(-8,29),(7,28),(8,31),(-8,33)],'#19171c')
    poly([(-6,30),(5,29),(5,30),(-6,31)],'#52413f')
    return layer


def render(p):
    body=Image.new('RGBA',(128,128))
    body.alpha_composite(arm_layer(p['left'],False)[0])
    body.alpha_composite(leg_layer(p['left'],False))
    body.alpha_composite(leg_layer(p['right'],True))
    d=ImageDraw.Draw(body);pelvis=p['pelvis']
    d.polygon([add(pelvis,v) for v in [(-8,-4),(8,-4),(9,5),(3,8),(-4,8),(-9,4)]],fill=CLOTH)
    body.alpha_composite(torso_layer(p))
    neck=add(p['shoulder'],(4,-1-(pelvis[1]-78)*.45))
    stamp(body,HEAD,(65,49),(65,29),neck,add(neck,rot((0,-20),p['torso_angle']*.2)))
    d=ImageDraw.Draw(body)
    # One pouch attached to the RIGHT thigh; buckle follows the common belt.
    hip=p['right']['hip'];thigh=unit(sub(p['right']['knee'],hip));pouch=add(hip,mul(thigh,3))
    local_polygon(d,[(-3,-4),(3,-4),(5,-2),(4,2),(-3,3)],pouch,thigh,INK)
    local_polygon(d,[(-2,-3),(2,-3),(3,-1),(3,1),(-2,2)],pouch,thigh,'#563931')
    local_polygon(d,[(-2,-3),(2,-3),(2,-1),(-2,0)],pouch,thigh,'#6e4b3d')
    x,y=add(pelvis,(5,-1));d.rectangle((x-2,y-1,x+1,y+2),outline='#bcb7a8');d.point((x-1,y),fill='#514444')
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
    return full,body,arms,{'pivot':list(p['right']['shoulder']),'muzzle':list(muzzle),'angle':angle}
