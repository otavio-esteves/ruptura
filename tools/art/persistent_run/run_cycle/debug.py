from PIL import Image, ImageDraw
from pathlib import Path
import json, math
from rig import CONFIG, sample
OUT=Path(__file__).with_name('output'); OUT.mkdir(exist_ok=True)

def draw_debug(p,size=384):
    im=Image.new('RGB',(size,size),'#151f2b'); d=ImageDraw.Draw(im); s=size/128
    def pt(v):return tuple(round(x*s) for x in v)
    d.line([(0,112*s),(size,112*s)],fill='#657180')
    d.line([pt(p['pelvis']),pt(p['shoulder']),pt(p['head'])],fill='#a4acb7',width=5)
    for name,color in [('left','#f39a45'),('right','#54a8ff')]:
        q=p[name]
        for keys in [('hip','knee','ankle','foot'),('shoulder','elbow','hand')]:
            d.line([pt(q[k]) for k in keys],fill=color,width=4)
            for k in keys:
                x,y=pt(q[k]);d.ellipse((x-3,y-3,x+3,y+3),fill=color,outline='white')
        d.text(pt((q['ankle'][0]-3,q['ankle'][1]-8)),name[0].upper(),fill=color)
    return im

def gif(images,path,duration):
    # GIF centiseconds: distribute rounding over cycle, no duplicated drawings.
    n=len(images); durations=[10*(round((i+1)*duration*100/n)-round(i*duration*100/n)) for i in range(n)]
    images[0].save(path,save_all=True,append_images=images[1:],duration=durations,loop=0,disposal=2)

def main():
    n=CONFIG['frames']; poses=[sample(math.tau*i/n) for i in range(n)]
    (OUT/'skeleton_frames').mkdir(exist_ok=True)
    images=[]; sheet=Image.new('RGB',(384*4,384*4),'#151f2b')
    for i,p in enumerate(poses):
        im=draw_debug(p);im.save(OUT/f'skeleton_frames/{i:02}.png');images.append(im);sheet.paste(im,(i%4*384,i//4*384))
    gif(images,OUT/'skeleton.gif',CONFIG['duration']);sheet.save(OUT/'skeleton_sheet.png')
    overlay=Image.new('RGB',(512,512),'#151f2b');d=ImageDraw.Draw(overlay)
    for name,color in [('left','#f39a45'),('right','#54a8ff')]:
        for key in ['ankle','knee','hand']:
            points=[tuple(v*4 for v in sample(math.tau*i/240)[name][key]) for i in range(241)]
            d.line(points,fill=color,width=1)
    overlay.save(OUT/'trajectories.png')
    (OUT/'joints.json').write_text(json.dumps(poses,indent=2)+'\n')
if __name__=='__main__':main()
