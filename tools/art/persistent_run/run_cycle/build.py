from pathlib import Path
from PIL import Image, ImageDraw
import argparse, json, math, hashlib
from rig import CONFIG, sample
from debug import main as debug, gif, OUT
from art import render, SOURCE

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--install',type=Path,help='Godot project root (explicit)');args=parser.parse_args()
    debug();n=CONFIG['frames'];frames=[];layers=[[],[],[]];metadata=[]
    for i in range(n):
        full,body,arms,data=render(sample(math.tau*i/n));metadata.append(data)
        for collection,im in zip(layers,[full,body,arms]):collection.append(im)
    for images,name in zip(layers,['run','run-body','run-arms']):
        sheet=Image.new('RGBA',(512,512))
        folder=OUT/(name+'_frames');folder.mkdir(exist_ok=True)
        for i,im in enumerate(images):sheet.paste(im,(i%4*128,i//4*128));im.save(folder/f'{i:02}.png')
        sheet.save(OUT/(name+'.png'))
    # Shared GIF palette prevents temporal quantisation flicker. Index 0 is transparent.
    contact=Image.new('RGB',(512,512),'#73808d')
    for i,im in enumerate(layers[0]):contact.paste(im,(i%4*128,i//4*128),im)
    palette=contact.quantize(colors=255,dither=Image.Dither.NONE).getpalette()[:765]
    preview=[]
    for im in layers[0]:
        pal=Image.new('P',(1,1));pal.putpalette(palette+[0,0,0])
        q=im.convert('RGB').quantize(palette=pal,dither=Image.Dither.NONE)
        q=q.point([*range(255),min(range(255),key=lambda i:sum(v*v for v in palette[i*3:i*3+3]))])
        # Index255 reserved for transparency, quantizer only gets 255 colours.
        q.paste(255,mask=im.getchannel('A').point(lambda a:255-a));q.info['transparency']=255;preview.append(q)
    gif(preview,OUT/'run.gif',CONFIG['duration'])
    contact.resize((1024,1024),Image.Resampling.NEAREST).save(OUT/'contact_sheet.png')
    # Optional real 30 samples, sampled continuously, rather than duplicate frames.
    interpolated=[render(sample(math.tau*i/30))[0] for i in range(30)]
    sheet=Image.new('RGBA',(128*6,128*5))
    for i,im in enumerate(interpolated):sheet.paste(im,(i%6*128,i//6*128))
    sheet.save(OUT/'run_30.png')
    # Visual overlay and comparison, all at fixed baseline, no per-frame recentering.
    overlay=Image.new('RGBA',(128,128))
    for im in layers[0]:
        ghost=im.copy();ghost.putalpha(ghost.getchannel('A').point(lambda a:a//n));overlay.alpha_composite(ghost)
    overlay.resize((512,512),Image.Resampling.NEAREST).save(OUT/'overlay.png')
    compare=Image.new('RGBA',(128*5,160),'#73808d');d=ImageDraw.Draw(compare)
    source=SOURCE.copy();compare.alpha_composite(source,(0,25))
    d.text((4,4),'FONTE / v4 pose 1',fill='white')
    for j,i in enumerate([0,4,8,12],1):
        compare.alpha_composite(layers[0][i],(128*j,25));d.text((128*j+4,4),f'RIG / {i:02}',fill='white')
    compare.resize((1280,320),Image.Resampling.NEAREST).save(OUT/'comparison.png')
    for revision,comparison_name in [("before_body_fix","body_fix_comparison.png"),("before_proportion_fix","proportion_fix_comparison.png")]:
        previous=Path(__file__).parent/'revisions'/revision/'contact_sheet.png'
        if previous.exists():
            old=Image.open(previous).convert('RGB')
            comparison=Image.new('RGB',(1024,560),'#73808d');labels=ImageDraw.Draw(comparison)
            for j,index in enumerate([0,4,8,12]):
                x=j%2*512;y=j//2*280
                comparison.paste(old.crop((index%4*256,index//4*256,index%4*256+256,index//4*256+256)),(x,y+24))
                corrected=Image.new('RGBA',(128,128),'#73808d');corrected.alpha_composite(layers[0][index])
                comparison.paste(corrected.resize((256,256),Image.Resampling.NEAREST).convert('RGB'),(x+256,y+24))
                labels.text((x+8,y+6),f'ANTES / {index:02}',fill='white')
                labels.text((x+264,y+6),f'ATUAL / {index:02}',fill='white')
            comparison.save(OUT/comparison_name)
    manifest={'frames':n,'columns':4,'rows':4,'cell':[128,128],'origin':CONFIG['origin'],'duration':CONFIG['duration'],
      'stride_pixels':CONFIG['stride_pixels'],'runtime_stride':CONFIG['stride_pixels']*CONFIG['runtime_scale'],
      'source_sha256':hashlib.sha256((Path(__file__).parent/'source/reference_v4.png').read_bytes()).hexdigest(),
      'frames_data':metadata,'anatomical_near':'right','depth_order':['left_arm','left_leg','right_leg','torso','head','right_arm','weapon']}
    (OUT/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    if args.install:
        dest=args.install/'assets/art/persistent_run';dest.mkdir(exist_ok=True)
        # Preserve runtime 256px grid and common floor224 contract.
        for images,suffix in zip(layers,['','-body','-arms']):
            sheet=Image.new('RGBA',(1024,1024))
            for i,im in enumerate(images):sheet.paste(im.resize((256,256),Image.Resampling.NEAREST),(i%4*256,i//4*256))
            sheet.save(dest/('hero-run'+suffix+'.png'))
        data={'frames':[{k:([v[0]*2,v[1]*2] if k in ['pivot','muzzle'] else v) for k,v in frame.items()} for frame in metadata]}
        (dest/'hero-run.json').write_text(json.dumps(data,indent=2)+'\n')
        (dest/'hero-run-config.gd').write_text('extends RefCounted\n# Generated by persistent_run/build.py; do not tune by hand.\n'+f'const FRAMES: int = {n}\nconst COLUMNS: int = 4\nconst ROWS: int = 4\nconst DURATION: float = {CONFIG["duration"]}\nconst STRIDE: float = {CONFIG["stride_pixels"]*CONFIG["runtime_scale"]}\n')
    print('BUILT 16 unique poses + 30 continuous samples, structural debug, RGBA atlases, GIF and metadata')
if __name__=='__main__':main()
