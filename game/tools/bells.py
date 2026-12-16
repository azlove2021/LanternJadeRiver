"""Original sound design. No external samples. D major pentatonic over a soft guqin-like bed."""
from pathlib import Path
import numpy as np, math, wave
P=Path(__file__).resolve().parents[1]/'art'
sr=32000
rng=np.random.default_rng(1401)
def save(name,a,peak=.75,loop=False):
 if loop:
  # Last beat is folded onto the opening for a seamless loop.
  n=sr*3
  a[:n]+=a[-n:]; a=a[:-n]
 a*=peak/max(.001,np.max(np.abs(a)))
 with wave.open(str(P/(name+'.wav')),'wb') as w:
  w.setparams((1 if a.ndim==1 else 2,2,sr,len(a),'NONE',''))
  w.writeframes((a*32760).astype('<i2').tobytes())
def note(f,d,k='string'):
 t=np.arange(int(d*sr))/sr
 attack=1-np.exp(-t*(680 if k=='glass' else 340))
 a=np.zeros_like(t)
 for j,amp in enumerate([1,.50,.24,.13,.11,.07]):
  harmonic=[1,2.71,3.48,4.32,5.41,6.17][j] if k=='glass' else (j+1)*math.sqrt(1+(j+1)**2*.00019)
  a+=amp*np.sin(2*math.pi*harmonic*f*t+np.sin(t*25)*.061)*np.exp(-t*(4.9+1.12*j)/d)
 a+=rng.normal(0,.12,len(t))*np.exp(-t*134)
 a*=attack*np.clip((d-t)*42,0,1)
 return a
save('touch',note(512,.18,'glass'),.38)
save('pluck',note(330,.35),.41)
save('click',note(745,.10,'glass'),.49)
save('clear',note(880,1.37,'glass'),.61)
# 64 beats in eight two-bar phrases. Space between melodies leaves room for impacts.
beats=.71
a=np.zeros((int((64*beats+3)*sr),2))
def add(when,f,d,amp,pan=.5,kind='string'):
 w=note(f,d,kind)*amp
 idx=round(when*beats*sr)
 a[idx:idx+len(w)]+=w[:,None]*np.array([1-pan,pan])
for i,b in enumerate([146.83,110.,123.47,98.,146.83,123.47,98.,110.]):
 for t,f,m in [(0,b,.38),(.55,2*b,.17),(3,1.5*b,.19),(5,b*2,.16)]:add(8*i+t,f,2.8,m,.48)
notes=[293.66,329.63,369.99,440.,493.88,587.33,659.25,739.99,880.]
for measure,pattern in enumerate([[1,2,4,5,3],[2,3,1,0],[4,5,6,5,3],[2,1,0],[3,4,5,7,6],[5,4,3,1],[2,3,5,6,5],[4,3,1,0]]):
 for i,n in enumerate(pattern):
  t=measure*8+[.98,1.48,2.46,4.03,5.02][i]
  add(t,notes[n],1.6,.29 if i in [0,3] else .19,.35 if measure%2 else .68)
  if i==3:add(t+.03,notes[n]*2,1.2,.043,.30,'glass')
for n,d in [(.113,.14),(.215,.08),(.427,.054)]:
 k=int(n*sr); a[k:]+=a[:-k,::-1]*d
save('lantern',a,.59,True)
