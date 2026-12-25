"""Decode and assess graphical captures made by record_persistent_run.gd."""
import argparse,csv,json,math
from pathlib import Path
from PIL import Image,ImageDraw
from debug import gif
from rig import CONFIG
ROOT=Path(__file__).parent

def main():
 parser=argparse.ArgumentParser();parser.add_argument('--project',required=True,type=Path);args=parser.parse_args()
 evidence=ROOT/'evidence';evidence.mkdir(exist_ok=True);summary={}
 for mode,fps in [('jog',60),('left',30),('sprint',60)]:
  folder=args.project/f'reports/persistent-run/{mode}-{fps}'
  rows=list(csv.DictReader((folder/'controller.csv').open()))
  files=sorted(folder.glob('frame_*.png'))
  assert len(files)==round(fps*2.4)==len(rows),(mode,len(files),len(rows))
  max_error=0;checked=0
  for a,b in zip(rows,rows[1:]):
   if a['state']==b['state']=='run':
    expected=abs(float(b['x'])-float(a['x']))/(CONFIG['stride_pixels']*CONFIG['runtime_scale'])
    actual=(float(b['cycle'])-float(a['cycle']))%1
    error=abs(actual-expected);max_error=max(max_error,error);checked+=1
    assert error<.00004,(mode,a,b,error)
  assert abs(float(rows[-1]['vx']))<.1
  frames=[Image.open(p).convert('RGB') for p in files]
  # One palette across recording; RGB game capture intentionally contains its scenery.
  palette_sheet=Image.new('RGB',(160*len(frames),90))
  for i,im in enumerate(frames):palette_sheet.paste(im.resize((160,90)),(i*160,0))
  palette=palette_sheet.quantize(colors=256,dither=Image.Dither.NONE)
  indexed=[im.quantize(palette=palette,dither=Image.Dither.NONE) for im in frames]
  gif(indexed,evidence/f'game_{mode}_{fps}.gif',len(frames)/fps)
  contact=Image.new('RGB',(1280,1080),'#151f2b')
  samples=[round(fps*t) for t in [.15,.3,.55,.8,1.95,2.3]]
  for j,i in enumerate(samples):
   contact.paste(frames[i],(j%2*640,j//2*360));ImageDraw.Draw(contact).text((j%2*640+4,j//2*360+40),f'{mode} frame{i} / {rows[i]["state"]}',fill='white')
  contact.save(evidence/f'game_{mode}_{fps}.png')
  summary[mode]={'frames':len(files),'render_fps':fps,'checked_phase_steps':checked,'max_phase_error':max_error,'final_velocity':float(rows[-1]['vx']),'distance':float(rows[-1]['x'])-float(rows[0]['x'])}
  (evidence/f'{mode}-{fps}.csv').write_text((folder/'controller.csv').read_text())
 (evidence/'controller_checks.json').write_text(json.dumps(summary,indent=2)+'\n');print(json.dumps(summary,indent=2))
if __name__=='__main__':main()
