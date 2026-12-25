import math, sys, unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'run_cycle'))
from rig import CONFIG as C, sample, sub, norm
class Anatomy(unittest.TestCase):
 def test_fixed_lengths_ids_and_knees(self):
  for i in range(2000):
   p=sample(math.tau*i/2000)
   for name in ['right','left']:
    q=p[name]; self.assertEqual(q['id'],name)
    for a,b,l in [('hip','knee',C['thigh']),('knee','ankle',C['shin']),('shoulder','elbow',C['upper_arm']),('elbow','hand',C['forearm'])]:
     self.assertAlmostEqual(norm(sub(q[a],q[b])),l,places=8)
    axis=sub(q['ankle'],q['hip']); bend=sub(q['knee'],q['hip'])
    self.assertGreater(bend[0]*axis[1]-bend[1]*axis[0],0)
    # Included angles avoid full extension and folding onto the thigh.
    a=sub(q['hip'],q['knee']);b=sub(q['ankle'],q['knee'])
    angle=math.degrees(math.acos(max(-1,min(1,sum(x*y for x,y in zip(a,b))/norm(a)/norm(b)))))
    self.assertTrue(25<angle<178,angle)
    a=sub(q['shoulder'],q['elbow']);b=sub(q['hand'],q['elbow'])
    elbow=math.degrees(math.acos(max(-1,min(1,sum(x*y for x,y in zip(a,b))/norm(a)/norm(b)))))
    self.assertTrue(85<elbow<135,elbow)
 def test_periodic_and_continuous_velocity(self):
  eps=1e-6
  for t in [0,C['duty'],.44,.48,.68,.72,.87,1]:
   for offset in [0,.5]:
    p=sample((t+offset-eps)*math.tau);q=sample((t+offset)*math.tau);r=sample((t+offset+eps)*math.tau)
    for name in ['right','left']:
     for k in ['hip','knee','ankle','shoulder','elbow','hand']:
      self.assertLess(norm(sub(p[name][k],r[name][k])),.005)
      v1=mul_delta(q[name][k],p[name][k],eps);v2=mul_delta(r[name][k],q[name][k],eps)
      self.assertLess(norm(sub(v1,v2)),.1,(name,k,t,v1,v2))
  self.assertEqual(sample(0),sample(math.tau))
 def test_stance_world_contact(self):
  for t in [.01,C['duty']*.33,C['duty']*.66,C['duty']*.95]:
   a=sample(t*math.tau)['right']['ankle'];b=sample((t+.0001)*math.tau)['right']['ankle']
   self.assertAlmostEqual(b[0]-a[0]+C['stride_pixels']*.0001,0,places=9)
   self.assertEqual(a[1]+4,C['origin'][1])
 def test_contralateral(self):
  p=sample(0)
  self.assertGreater(p['right']['ankle'][0],p['left']['ankle'][0])
  self.assertLess(p['right']['hand'][0],p['left']['hand'][0])
 def test_near_temporal_symmetry(self):
  for i in range(160):
   a=sample(math.tau*i/160)['right'];b=sample(math.tau*(i/160+.5))['left']
   for key in ['ankle','knee','hand']:
    self.assertLess(norm(sub(a[key],b[key])),5.0)
def mul_delta(a,b,s):return tuple((x-y)/s for x,y in zip(a,b))
if __name__=='__main__':unittest.main()
