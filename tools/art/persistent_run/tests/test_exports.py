import unittest,sys,json,math,hashlib
from pathlib import Path
from PIL import Image,ImageChops
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'run_cycle'))
from rig import CONFIG, sample
from art import render, leg_layer
OUT=ROOT/'run_cycle/output'
class Exports(unittest.TestCase):
 def test_grid_origin_layers_and_unique_frames(self):
  atlas=Image.open(OUT/'run.png');self.assertEqual(atlas.size,(512,512));self.assertEqual(atlas.mode,'RGBA')
  hashes=set();union=set()
  for i in range(16):
   full=Image.open(OUT/f'run_frames/{i:02}.png');body=Image.open(OUT/f'run-body_frames/{i:02}.png');arms=Image.open(OUT/f'run-arms_frames/{i:02}.png')
   body.alpha_composite(arms);self.assertEqual(body.tobytes(),full.tobytes())
   self.assertEqual(atlas.crop((i%4*128,i//4*128,i%4*128+128,i//4*128+128)).tobytes(),full.tobytes())
   self.assertEqual(set(full.getchannel('A').get_flattened_data()),{0,255})
   b=full.getbbox();self.assertTrue(2<=b[0]<b[2]<=126);self.assertLessEqual(b[3],112)
   hashes.add(hashlib.sha256(full.tobytes()).hexdigest());union.update(full.get_flattened_data())
  self.assertEqual(len(hashes),16);self.assertLess(len(union),256)
 def test_gif_timing_loop_and_alpha(self):
  im=Image.open(OUT/'run.gif');self.assertEqual(im.n_frames,16);self.assertEqual(im.info['loop'],0)
  durations=[]
  for i in range(16):
   im.seek(i);durations.append(im.info['duration']);frame=im.convert('RGBA')
   original=Image.open(OUT/f'run_frames/{i:02}.png')
   self.assertEqual(frame.getchannel('A').tobytes(),original.getchannel('A').tobytes())
  im.close();self.assertEqual(sum(durations),840);self.assertLessEqual(max(durations)-min(durations),10)
 def test_raster_floor_and_reproducibility(self):
  for i in range(240):
   p=sample(math.tau*i/240)
   for name in ['right','left']:
    image=leg_layer(p[name],name=='right');bottom=image.getbbox()[3]
    self.assertLessEqual(bottom,113) # maximum nearest-pixel error one pixel
    if p[name]['support']:self.assertEqual(bottom,112)
  for i in [0,7,15]:
   generated=render(sample(math.tau*i/16))[0]
   self.assertEqual(generated.tobytes(),Image.open(OUT/f'run_frames/{i:02}.png').tobytes())
 def test_no_disconnected_pixels(self):
  for i in range(16):
   im=Image.open(OUT/f'run_frames/{i:02}.png');pixels={(x,y) for y in range(128) for x in range(128) if im.getpixel((x,y))[3]};stack=[pixels.pop()]
   while stack:
    x,y=stack.pop()
    for dx in [-1,0,1]:
     for dy in [-1,0,1]:
      p=x+dx,y+dy
      if p in pixels:pixels.remove(p);stack.append(p)
   self.assertFalse(pixels,f'Floating pixels: frame {i}')
 def test_thirty_actual_samples(self):
  im=Image.open(OUT/'run_30.png');self.assertEqual(im.size,(768,640))
  self.assertEqual(len({im.crop((i%6*128,i//6*128,i%6*128+128,i//6*128+128)).tobytes() for i in range(30)}),30)
  for i in range(30):
   b=im.crop((i%6*128,i//6*128,i%6*128+128,i//6*128+128)).getbbox()
   self.assertTrue(2<=b[0]<b[2]<=126 and b[3]<=112)
if __name__=='__main__':unittest.main()
