"""Measured rig diagnostics; independent of visual approval."""
import math,json
from pathlib import Path
from rig import sample,CONFIG as C,sub,norm

def main():
 angles=[];length_error=0.;neighbour=0.;seam=0.
 for i in range(4000):
  p=sample(math.tau*i/4000)
  for name in ['right','left']:
   q=p[name]
   for a,b,l in [('hip','knee',C['thigh']),('knee','ankle',C['shin']),('shoulder','elbow',C['upper_arm']),('elbow','hand',C['forearm'])]:length_error=max(length_error,abs(norm(sub(q[a],q[b]))-l))
   a=sub(q['hip'],q['knee']);b=sub(q['ankle'],q['knee']);angles.append(math.degrees(math.acos(max(-1,min(1,sum(x*y for x,y in zip(a,b))/norm(a)/norm(b))))))
 for i in range(C['frames']):
  a=sample(math.tau*i/C['frames']);b=sample(math.tau*(i+1)/C['frames'])
  for name in ['right','left']:
   for key in ['hip','knee','ankle','shoulder','elbow','hand']:
    distance=norm(sub(a[name][key],b[name][key]));neighbour=max(neighbour,distance)
    if i==C['frames']-1:seam=max(seam,distance)
 data={'dense_samples':4000,'max_bone_length_error_pixels':length_error,'knee_included_angle_degrees':[min(angles),max(angles)],'max_adjacent_joint_motion_pixels':neighbour,'last_to_first_max_joint_motion_pixels':seam,'exact_periodic_closure':sample(0)==sample(math.tau),'runtime_stride_world_units':C['stride_pixels']*C['runtime_scale'],'cycle_seconds_at_150':C['stride_pixels']*C['runtime_scale']/150,'cycle_seconds_at_220':C['stride_pixels']*C['runtime_scale']/220,'preview_seconds':C['duration']}
 assert length_error<1e-10 and neighbour<16 and data['exact_periodic_closure']
 (Path(__file__).parent/'output/diagnostics.json').write_text(json.dumps(data,indent=2)+'\n');print(json.dumps(data,indent=2))
if __name__=='__main__':main()
