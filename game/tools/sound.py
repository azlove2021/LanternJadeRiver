from pathlib import Path
import math,wave
import numpy as np
A=Path(__file__).resolve().parent.parent/'art'; R=np.random.default_rng(132)
RATE=24000
def compose(name,parts,volume):
 total=np.zeros(int(max(t+d for t,_,d,_,_,_ in parts)*RATE)+4)
 for t,f,d,k,amp,noise in parts:
  p=np.arange(int(d*RATE))/RATE
  m=2*math.pi*f*p
  raw=np.sin(m)+np.sin(m*k)*.27+R.normal(0.,noise,len(p))
  raw*=np.exp(-p*5.4/d)*np.minimum(1,p*1240)*amp
  i=int(t*RATE); total[i:i+len(raw)]+=raw
 total*=volume/(.0001+max(abs(total)))
 with wave.open(str(A/(name+'.wav')),'wb') as w:
  w.setparams((1,2,RATE,len(total),'NONE',''))
  w.writeframes((total*32760).astype('<i2').tobytes())
parts={
 'flick': ([(0,401,.073,1.6,.6,.75),(.006,238,.12,1.37,1,.64)],.64),
 'clack': ([(0,832,.068,2.30,1,.55),(.001,2384,.103,1.49,.61,.14),(.004,2975,.067,2.01,.29,.2)],.86),
 'stone': ([(0,261,.112,2.11,1,.7),(.005,96,.15,2.4,.68,.17)],.59),
 'wall': ([(0,354,.077,2.03,1,.33),(.006,166,.168,1.5,.56,.4)],.67),
 'dock': ([(0,524,.165,2.3,.94,.39),(.021,981,.25,2.11,.71,.15),(.038,1479,.29,2.7,.59,.06)],.67),
 'water': ([(0,296,.12,1.96,.98,1.8),(.043,181,.24,1.47,.57,.77),(.071,743,.17,1.63,.31,.12)],.55),
 'bridge': ([(0,132,.14,2.41,1,.55),(.048,174,.14,2.48,.68,.75),(.16,330,.22,2.41,.27,.34)],.52),
 'quiet': ([(0,553,.14,2.15,.57,.06),(.041,783,.16,1.66,.42,.014)],.34),
 'seal': ([(i*.10,n,.54,2.24,.75/(i+1)**.43,.025) for i,n in enumerate([392,523,659,784,1046])],.46),
}
for name,(chords,vol) in parts.items():compose(name,chords,vol)
