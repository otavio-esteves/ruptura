"""Artwork invariants, separate from the approved gait's bone tests."""
import math,sys,unittest
from pathlib import Path
from PIL import Image
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'run_cycle'))
from rig import sample,add,sub,mul,norm
from art import leg_layer,arm_layer,torso_layer,stamp,arm_binding,ARM_UPPER_LENGTH,ARM_FORE_LENGTH

class ArtBinding(unittest.TestCase):
 def test_source_parts_cannot_be_stretched(self):
  image=Image.new('RGBA',(128,128));source=Image.new('RGBA',(128,128))
  with self.assertRaisesRegex(ValueError,'rigid'):
   stamp(image,source,(10,10),(20,10),(30,30),(50,30))
 def test_rigid_quarter_turn_preserves_area(self):
  image=Image.new('RGBA',(128,128));source=Image.new('RGBA',(128,128))
  for x in range(11,16):
   for y in range(11,14):source.putpixel((x,y),(255,0,0,255))
  stamp(image,source,(10,10),(20,10),(50,50),(50,60))
  self.assertEqual(sum(image.getchannel('A').get_flattened_data()),15*255)
  box=image.getbbox();self.assertEqual((box[2]-box[0],box[3]-box[1]),(3,5))
 def test_continuous_garment_coverage(self):
  # Every bone has a covered centreline through its joint. Check the art
  # layers directly, so a foreground piece cannot hide a gap in another limb.
  for i in range(160):
   p=sample(math.tau*i/160)
   for name in ['right','left']:
    q=p[name]
    for image,segments,points in [(leg_layer(q,name=='right'),[('hip','knee'),('knee','ankle')],q),(arm_layer(q,name=='right')[0],[('shoulder','elbow'),('elbow','hand')],arm_binding(q))]:
     for a,b in segments:
      for j in range(21):
       x,y=add(points[a],mul(sub(points[b],points[a]),j/20))
       # Rasterised centre can land between four native pixels.
       self.assertTrue(any(image.getpixel((xx,yy))[3] for xx in [int(x),math.ceil(x)] for yy in [int(y),math.ceil(y)]),(i,name,a,b,j))
 def test_visible_arm_lengths_and_identity_stay_fixed(self):
  for i in range(160):
   p=sample(math.tau*i/160)
   for name in ['left','right']:
    q=arm_binding(p[name]);self.assertEqual(q['id'],name)
    self.assertAlmostEqual(norm(sub(q['shoulder'],q['elbow'])),ARM_UPPER_LENGTH,places=8)
    self.assertAlmostEqual(norm(sub(q['elbow'],q['hand'])),ARM_FORE_LENGTH,places=8)
    self.assertEqual(q['phase'],p[name]['phase'])
 def test_source_shoulders_overlap_the_jacket(self):
  for i in range(32):
   p=sample(math.tau*i/32);torso=torso_layer(p)
   for name in ['left','right']:
    arm=arm_layer(p[name],name=='right')[0];x,y=map(round,arm_binding(p[name])['shoulder'])
    covered=sum(torso.getpixel((xx,yy))[3]>0 and arm.getpixel((xx,yy))[3]>0 for xx in range(x-6,x+7) for yy in range(y-6,y+7))
    self.assertGreaterEqual(covered,12,(i,name,covered))
 def test_torso_uses_approved_shoulders_and_hips(self):
  for i in range(32):
   p=sample(math.tau*i/32);im=torso_layer(p)
   for point in [p['shoulder'],p['pelvis']]:
    x,y=map(round,point);self.assertGreater(im.getpixel((x,y))[3],0)
if __name__=='__main__':unittest.main()
