"""Procedural tabletop Foley for 珠落山河. No borrowed samples.
A glass couple clacks; a bronze stud pings, a timber rail ticks, a latch falls.
The water pattern is inhaling air under a splash; the lamp lights with a two-tone wick.
Run separately after sound.py to rebuild these replacement assets.
"""
from pathlib import Path
import numpy as np, wave
from scipy.signal import butter,sosfilt
ROOT=Path(__file__).resolve().parents[1]/'art'
R=32000
rng=np.random.default_rng(67128)
tau=2*np.pi
class Sound:
 def __init__(self,s):
  self.t=np.arange(round(s*R))/R
  self.x=np.zeros_like(self.t)
 def mode(self,when,frequency,decay,amp,atk=.00065,droop=.005,sweep=.009,phase=0):
  t=np.maximum(self.t-when,0)
  angle=t+droop*sweep*(1-np.exp(-t/sweep))
  self.x+=amp*np.sin(tau*frequency*angle+phase)*(1.-np.exp(-t/atk))*np.exp(-t/decay)
 def air(self,when,lo,hi,decay,amp,atk=.0007):
  t=np.maximum(self.t-when,0)
  x=sosfilt(butter(2,[lo,hi],'bandpass',fs=R,output='sos'),rng.normal(size=t.size))
  self.x+=x*(amp/np.std(x))*(1.-np.exp(-t/atk))*np.exp(-t/decay)
 def wooden(self,when,root,a=1,decay=1):
  for j,(k,m,rate) in enumerate([(1,.87,.025),(1.77,.62,.019),(2.91,.43,.013),(5.1,.33,.0082),(7.6,.12,.012)]):
   self.mode(when+j*.00013,k*root,rate*decay,m*a,droop=.12,sweep=.006)
  self.air(when,740,4130,.0044,.24*a)
 def ceramic(self,when,hz,a=1.,d=1.):
  for j,(h,g,td) in enumerate([(1,1,.017),(1.46,.51,.023),(2.57,.32,.010),(3.54,.37,.008),(4.33,.17,.007)]):
   self.mode(when+j*.00011,h*hz,td*d,g*a,.00034)
  self.air(when,1800,5100,.0022,.27*a)
 def coin(self,when,hz,a=1.,d=1.):
  for j,(h,g,td) in enumerate([(1,.49,.061),(1.03,.128,.052),(1.61,.43,.021),(2.87,.22,.041),(4.22,.12,.020),(5.56,.08,.016)]):
   self.mode(when+.0001*j,hz*h,td*d,g*a,.00046)
 def bloom(self,when,hz,a=1.,d=1.):
  for j,(h,g,td) in enumerate([(1,1,.145),(2.009,.38,.087),(2.58,.19,.052),(4.07,.09,.035)]):
   self.mode(when+.00047*j,h*hz,td*d,g*a,.008,droop=-.02,sweep=.008)
 def write(self,name,energy,cap):
  x=self.x.copy()
  for t,g in [(.0088,.075),(.023,.049),(.037,.036),(.083,.019),(.122,.019),(.171,.011)]:
   n=round(R*t)
   x[n:]+=self.x[:-n]*g
  x=sosfilt(butter(2,83,'highpass',fs=R,output='sos'),x)
  x=sosfilt(butter(2,8500,'lowpass',fs=R,output='sos'),x)
  x*=np.minimum(1,(len(x)/R-self.t)/.029)
  # Bound the transient, then match the previous effect's energy rather than
  # normalizing by length; the added resonant tails are quieter than the clicks.
  x*=np.sqrt(energy/(np.sum(x*x)/R))
  x=cap*np.tanh(x/cap)
  x*=min(np.sqrt(energy/(np.sum(x*x)/R)),cap/max(abs(x)))
  print(name,round(len(x)/R,3),'peak',round(max(abs(x)),4),'energy',round(np.sum(x*x)/R,6))
  with wave.open(str(ROOT/(name+'.wav')),'wb') as f:
   f.setparams((1,2,R,len(x),'NONE',''))
   f.writeframes(np.rint(32767*x).astype('<i2').tobytes())
def main():
 # Fingertip brushing off the edge of the blue marble, then sliding on cloth.
 a=Sound(.161)
 a.wooden(0,417,.54,.68)
 a.ceramic(.0026,1210,.33,.71)
 a.air(.003,236,1292,.031,.137,.009)
 a.mode(.009,233,.02,.29,.005,droop=.33,sweep=.015)
 a.write('flick',.00081,.68)
 # Two small glass spheres have high brittle knock and a shorter second bounce.
 a=Sound(.143)
 a.ceramic(0,1173,.83,1)
 a.ceramic(.0017,1834,.47,.66)
 a.mode(.002,687,.015,.44)
 a.coin(.003,2395,.17,.59)
 a.mode(.005,296,.011,.33,droop=.18,sweep=.012)
 a.write('clack',.00146,.81)
 # A gilded coin bumper sounds quite different from a wooden fence.
 a=Sound(.225)
 a.wooden(0,337,.66)
 a.coin(.001,1568,.63,.92)
 a.ceramic(.0018,972,.17,.85)
 a.write('stone',.00138,.68)
 a=Sound(.16)
 a.wooden(0,319,1.07,1.18)
 a.mode(.002,156,.019,.53,droop=.141,sweep=.011)
 a.air(.0008,174,755,.021,.113,.001)
 a.write('wall',.00103,.63)
 # The marble bumps two edges, rolls down the socket, wakes an ascending fifth.
 a=Sound(.47)
 a.wooden(0,494,.64,.96)
 a.ceramic(.017,1091,.32,.96)
 a.mode(.008,254,.036,.36,.008,.437,.024)
 a.bloom(.025,587.33,.53,.77)
 a.bloom(.092,880.,.56,.72)
 a.air(.038,1240,3920,.038,.022,.006)
 a.write('dock',.00418,.61)
 # Drop sound: resonant frequency increases as the bubble shrinks. The hiss is
 # low-passed spray, not white noise on the same pitch as a rail.
 a=Sound(.418)
 a.air(0,296,2837,.041,.196,.0017)
 a.air(.008,171,714,.087,.206,.021)
 a.air(.033,1093,4359,.067,.091,.009)
 for t,f,v,d in [(0.,294,.54,.022),(.012,390,.48,.037),(.039,535,.32,.021),(.057,927,.18,.024),(.104,698,.33,.029),(.184,1197,.17,.03),(.246,916,.096,.019)]:
  a.mode(t,f,d,v,.0027,-.61,.027)
 for i in range(33):
  t=rng.uniform(.014,.29)
  a.mode(t,rng.uniform(710,3800),rng.uniform(.004,.016),.086*np.exp(-t*6),.0018,-.47,.011)
 a.write('water',.00198,.575)
 # Latch pressure, pivot, then a pair of board endings settling into place.
 a=Sound(.51)
 a.coin(0,1479,.31,.88)
 a.wooden(.003,517,.58,.76)
 a.air(.034,314,2176,.095,.107,.032)
 a.mode(.02,199,.081,.162,.021,.49,.041)
 a.mode(.032,415,.077,.089,.021,.27,.049)
 a.wooden(.156,247,.61,1.11)
 a.wooden(.226,177,.94,1.57)
 a.mode(.226,108,.049,.46,.001,.12,.021)
 a.wooden(.257,301,.33,.86)
 a.write('bridge',.00247,.57)
 # Three pitches of the central musical motif; a short rolled chord resolves it.
 a=Sound(1.21)
 for t,n,g,d in [(0,440,.36,.80),(.076,587.33,.45,.85),(.154,659.26,.32,.82),(.237,880,.47,1.2),(.421,587.33,.36,1.31),(.446,739.99,.21,1.02),(.493,1174.66,.31,.96)]:
  a.bloom(t,n,g,d)
 a.wooden(.002,279,.125,.95)
 a.mode(.42,293.66,.148,.196,.009)
 a.air(.391,1000,5700,.107,.012,.03)
 a.write('seal',.00902,.475)
if __name__=='__main__':main()
