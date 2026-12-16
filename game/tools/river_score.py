"""Three original chamber loops for 珠落山河 · 灯游记.

Sample-free and self-contained. numpy + scipy. Run from any directory.
Degrees go up a five-note gong scale, with 0 the middle tonic and 5 its octave.
Pulse is an eighth in the rain cue; a quarter in the other two.
All three scores use the same family of instruments as a unifying signature.
"""
from pathlib import Path
import wave
import numpy as np
from scipy.signal import lfilter, butter, sosfilt

DEST=Path(__file__).resolve().parents[1]/'art'
R=32000
TAU=2*np.pi
GONG=(0,2,4,7,9)
def midi(n):return 440*2**((n-69)/12)
def tone(root,degree):return midi(root+12*(degree//5)+GONG[degree%5])
def soft(t):return np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))

def struck(hz,seconds,kind,gen,slide=0.):
    # Slightly stiff strings. The bridge/body dampens the upper courses first.
    voice={
        'qin':([1,.49,.17,.09,.098,.04,.025],.000065,3.8,.015),
        'pa':([1,.39,.29,.24,.108,.038,.05,.019,.011],.00014,4.65,.0045),
        'harm':([1,.12,.075,.019,.027],.000035,4.3,.011),
        'drop':([1,.16,.074,.099],.0,6,.013),
        'lo':([.92,.64,.32,.19,.09,.035],.000035,3.15,.034),
        'chime':([1,.18,.14,.052,.031],.0,4.3,.008),
    }[kind]
    partials,stiff,decay,attack=voice
    t=np.arange(round(R*seconds))/R
    result=np.zeros_like(t)
    limit=R*.43
    ph=TAU*hz*(t+.000105*(1.-np.exp(-t*19.)))
    # A small left-hand slide or a gently rising water drop.
    if kind=='drop':ph+=TAU*hz*(t*.037-.006*(1.-np.exp(-t*12.)))
    if slide:ph-=TAU*hz*slide*.066*(1.-np.exp(-t/.066))
    for k,a in enumerate(partials,1):
        ratio=k*(1+stiff*k*k)**.5
        if kind=='chime':ratio=(1,2.39,3.05,4.32,5.89)[k-1]
        if kind=='drop':ratio=(1,2,2.74,4.2)[k-1]
        if ratio*hz>limit:continue
        damp=np.exp(-t*(decay+(k-1)*1.45)/seconds)
        result+=a*np.sin(ratio*ph+gen.uniform(-.28,.28))*damp
    if kind in ('pa','qin'):
        # Light string/finger noise, not a gameplay click.
        result+=lfilter([.1],[1,-.66],gen.normal(0,.32,t.size))*np.exp(-t*54.)
    return result*soft(t/attack)*soft((seconds-t)/.108)

def wind(hz,seconds,gen,dizi,slide):
    # Rise and fall with the breath; air is band-limited near the embouchure.
    t=np.arange(round(R*seconds))/R
    s=max(.069,min(seconds*.25,.136))
    env=soft(t/s)*soft((seconds-t)/min(.255,seconds*.31))
    vib=TAU*gen.uniform(4.0,4.86)*t+gen.random()*TAU
    f=hz*(1.-(.014+slide)*np.exp(-t/.063)+.0035*np.sin(vib)*soft((t-.18)/.3)-.008*soft((t-seconds+.177)/.16))
    ph=TAU*np.cumsum(f)/R
    color=(1,.112,.064,.027,.017,.011) if dizi else (1,.082,.026,.014,.007)
    result=np.zeros_like(t)
    for k,a in enumerate(color,1):
        result+=a*np.sin(k*ph+.05*k)*np.exp(-t*(k-1)*.128)
    air=sosfilt(butter(2,[650,3700],fs=R,btype='bandpass',output='sos'),gen.normal(size=len(t)))
    windband=sosfilt(butter(2,[hz*1.18,hz*2.95],fs=R,btype='bandpass',output='sos'),gen.normal(size=len(t)))
    breath=(.065*air+.18*windband)*(1.14*np.exp(-t*8.)+.92)
    return env*(result*(.944+.044*np.sin(vib)+.06*np.sin(t*9.4))+breath)*.92

def drum(gen,kind):
    t=np.arange(int(R*.52))/R
    if kind=='gu':
        a=np.sin(TAU*99*(t+.0037*(1-np.exp(-t*50.))))*np.exp(-t*10)
        a+=.49*np.sin(TAU*144*t)*np.exp(-t*16)
        a+=lfilter([.2],[1,-.78],gen.normal(0,.5,len(t)))*np.exp(-t*57.)
    else:
        a=(np.sin(TAU*720*t)+.42*np.sin(TAU*1221*t))*np.exp(-t*44.)
        a+=gen.normal(0,.22,len(t))*np.exp(-t*95.)
    return a*soft(t/.0025)*soft((.52-t)/.061)

class Stage:
    def __init__(self,root,pulse,measure,nbars,seed):
        self.key=root; self.pulse=pulse; self.m=measure
        self.rng=np.random.default_rng(seed)
        self.n=round(R*pulse*measure*nbars)
        self.music=np.zeros((self.n,2))
    def mix(self,a,when,level,pan):
        # Fold releases into bar 1 rather than crossfading unrelated rhythms.
        start=round(when*R)%self.n
        w=a[:,None]*np.array([np.cos(pan*np.pi*.5),np.sin(pan*np.pi*.5)])*level
        count=min(len(w),self.n-start)
        self.music[start:start+count]+=w[:count]
        if count<len(w):self.music[:len(w)-count]+=w[count:]
    def play(self,bar,t,degree,kind,level,duration,pan=.5,slide=0.):
        hz=tone(self.key,degree)*2**(self.rng.uniform(-2.,2.)/1200.)
        when=(self.m*bar+t)*self.pulse+self.rng.uniform(-.0085,.0085)
        level*=self.rng.uniform(.94,1.03)
        if kind in ('xiao','di'):
            a=wind(hz*2,duration,self.rng,kind=='di',slide)
        elif kind in ('gu','ban'):
            a=drum(self.rng,kind)
        else:
            a=struck(hz,duration,kind,self.rng,slide)
        self.mix(a,when,level,pan)
    def phrase(self,b,pattern,kind,level,pan=.5,transpose=0):
        for number,event in enumerate(pattern):
            at,n,sustain=event[:3]
            amp=event[3] if len(event)>3 else 1.
            slide=event[4] if len(event)>4 else 0.
            dur=sustain*self.pulse+(.032 if kind in ('di','xiao') else .72)
            self.play(b,at,n+transpose,kind,level*amp,dur,pan,slide)
    def write(self,name,trim=1.):
        # Early reflections and a low-pass stereo tail. roll() makes every
        # reflection circular, even when all instruments decay before bar 1.
        dry=self.music
        wet=np.zeros_like(dry)
        for t,a in [(.037,.113),(.051,.09),(.077,.075),(.125,.064),(.228,.083),(.312,.061),(.51,.031)]:
            wet+=np.roll(dry[:,::-1],round(t*R),axis=0)*a
        for _ in range(20):
            wet+=np.roll(dry if _%2 else dry[:,::-1],round(self.rng.uniform(.078,.77)*R),axis=0)*self.rng.uniform(.01,.033)
        x=dry+.91*wet
        def circular(sos,s):
            return sosfilt(sos,np.concatenate([s[-R:],s]),axis=0)[R:]
        x=circular(butter(2,6800,'lowpass',fs=R,output='sos'),x)
        x=circular(butter(2,62,'highpass',fs=R,output='sos'),x)
        x*=.091/(np.mean(x*x)**.5)
        x=.70*np.tanh(x/.70)
        x*=trim
        x+=self.rng.triangular(-1,0,1,x.shape)/32768
        assert np.max(abs(x))<.92
        with wave.open(str(DEST/(name+'.wav')),'wb') as f:
            f.setparams((2,2,R,len(x),'NONE',''))
            f.writeframes(np.rint(x*32767).astype('<i2').tobytes())
        print(name,round(len(x)/R,3),'sec','peak',round(np.max(abs(x)),4),'rms',round(np.mean(x*x)**.5,4),'seam',np.max(abs(x[-1]-x[0])))

def mist():
    # 《檐下听雨》. F gong, 6/8. A drop answers a breathy, almost vocal flute.
    r=Stage(65,.393,6,32,61216)
    roots=[-6,-5,-7,-6, -6,-3,-7,-6, -5,-4,-3,-6, -5,-7,-8,-6,
           -3,-6,-7,-5, -8,-7,-5,-6, -6,-5,-7,-6, -8,-7,-6,-6]
    for i,a in enumerate(roots):
        r.play(i,0,a,'lo',.225,2.85,.45)
        r.play(i,1.05,a+3,'qin',.112,1.92,.29)
        if i not in (3,7,15,23,31):r.play(i,3.09,a+5,'qin',.128,1.6,.35)
        if i%4 in (1,2):
            r.play(i,4.87,a+8,'harm',.068,1.72,.35)
        if i%4!=3:
            r.play(i,2.58 if i%2 else 4.14,[5,4,3,1][i%4],'drop',.037,.57,.83 if i%2 else .19)
        if i in [4,10,18,24,29]:r.play(i,5.21,7,'drop',.024,.47,.21)
    p=[
     [(1.8,-1,2.4),(3.1,1,2.1,.8),(4.1,2,1.7,.77),(6,3,3.1),(9.06,1,2.1,.85),(11,0,1.3,.67)],
     [(0,-1,3.4),(3,1,1.9),(4,0,1.7,.76),(6,-1,3.5)],
     [(.9,-1,1.7,.71),(3,1,1),(4,2,1,.79),(5,3,.78,.74),(6,4,3.,.96,.045),(9,3,1),(10,2,1.45,.82)],
     [(0,1,2.6),(3,0,1.3,.76),(4.5,-2,1.36,.67),(6,-1,3.85,.88)],
     [(0,0,2.52),(3,1,.89,.72),(4,3,1.89),(6,5,2.7,.89,.039),(9,4,1.85,.78)],
     [(0,3,2),(2,2,.92,.76),(3,1,1.84),(6,-1,3.86,.84)],
     [(1,0,1.75,.77),(3,2,.86,.81),(4,3,1.78),(6,1,2.65),(9,0,.97,.73),(10,-2,1.5,.79)],
     [(0,-1,3.85), (4,1,1.52,.67),(6,-1,3.52,.84)],
     [(1,3,1.69),(3,4,1.5,.82),(4.5,5,1.33,.74),(6,4,3.3,.95,.062),(10,3,1.25,.69)],
     [(0,1,2.43),(3,0,1.83,.83),(6,2,2.4),(9,3,1.4,.76),(10.5,2,1.17,.78)],
     [(0,0,2.4),(3,-2,2.2,.86),(6,1,2.48),(9,2,1.68,.86)],
     [(0,3,3.28),(4,1,1.55,.73),(6,-1,4.26,.9)],
     [(1.06,-1,1.82,.74),(3,1,.88),(4,2,.85,.82),(5,3,.72,.68),(6,4,2.85,.98,.061),(9,3,1.89,.8)],
     [(0,1,2.48),(3,0,1.55,.79),(4.7,-2,1.12,.71),(6,-1,4.14,.87)],
     [(1,-3,1.75,.67),(3,-2,1.67,.85),(6,1,2.51),(9,0,1.62,.75)],
     [(0,-1,2.6),(3,-2,1.76,.72),(6,-1,4.02,.81)]]
    for k,notes in enumerate(p):
        kind='xiao' if k in (2,3,4,5,10,11,12,13) else 'qin'
        r.phrase(k*2,notes,kind,.159 if kind=='xiao' else .244,.56 if kind=='xiao' else .62)
        if k in (1,3,5,7,11,13):
            r.phrase(k*2,[(9.2,4,1.4),(10.1,2,1.44),(11.23,1,1.32)],'harm',.082,.31)
    r.write('mist',.975)

def fair():
    # 《花灯过巷》. D gong, 4/4. Pipa dances with a flute; drum answers on
    # sentence endings, not on every accented beat, so there's room to shoot.
    r=Stage(62,.536,4,40,61217)
    roots=[-5,-2,-6,-2, -5,-6,-7,-5, -5,-3,-6,-2, -5,-7,-2,-5,
           -6,-7,-5,-2, -6,-3,-2,-5, -5,-2,-6,-2, -5,-3,-2,-5,
           -6,-7,-5,-2, -5,-6,-2,-5]
    for i,n in enumerate(roots):
        r.play(i,.02,n,'lo',.21,1.88,.44)
        if i%8!=7:
            r.play(i,1.5,n+5,'pa',.103,1.03,.29)
            r.play(i,2.06,n+3,'qin',.14,1.7,.37)
            r.play(i,3.5,n+5,'pa',.085,.91,.33)
        if i not in (0,1,16,17,18,19):
            r.play(i,0,0,'gu',.114,.52)
            if i%4==3:r.play(i,2,0,'gu',.073,.52)
        if i in (3,7,11,15,23,27,31,35):r.play(i,3.82,0,'ban',.047,.39,.69)
        if i in (7,23,31):
            for j,d in enumerate([0,1,2,3]):r.play(i,2.52+j*.23,d,'harm',.085,.87,.64)
    a=[(.02,0,1.16),(1,2,.58,.88),(1.48,3,.74,.79),(2,4,.84),(3,3,.81,.92),(4,2,1.14),(5.5,1,.67,.76),(6,3,1.27)]
    b=[(.0,4,1.36),(1.52,3,.56,.71),(2,2,.69,.86),(2.5,1,.59,.76),(3,0,.77),(4,-2,1.25),(5.5,-1,.64,.73),(6,0,1.3)]
    c=[(.5,0,.4,.83),(1,1,.45),(1.5,2,.4,.85),(2,3,.76),(3,1,.82,.83),(4,0,1.29),(5.5,2,.45,.84),(6,3,1.14)]
    d=[(.0,1,.66),(1,0,.47,.77),(1.5,-1,.45,.76),(2,-2,1.23,.93),(3.51,-1,.43,.86),(4,0,1.5)]
    e=[(0,3,1.26,.87),(1.52,4,.44,.68),(2,5,1.56,.95,.043),(4,4,.71,.82),(5,3,.95),(6,2,1.37,.82)]
    f=[(.0,1,1.19),(1.5,2,.43,.81),(2,3,.96),(3,1,.94,.76),(4,-1,1.33,.96),(5.5,1,.42,.73),(6,0,1.5,.93)]
    g=[(.0,-1,1.39),(1.52,1,.44,.87),(2,3,1.47),(4,2,.74,.96),(5.02,0,1.26),(6.5,1,.41,.72),(7,2,.5,.84)]
    h=[(.02,3,1.31),(1.52,2,.46,.72),(2,1,.76),(3,-2,.76,.83),(4,0,1.68)]
    v=[(0.,5,.79),(1,4,.84,.86),(2.,3,.84),(3.,1,.78,.73),(4,2,1.31),(5.5,3,.57,.81),(6,4,.93)]
    j=[(.0,3,.81),(1,2,.93,.87),(2,1,.88),(3,-2,.87,.76),(4,0,1.8)]
    score=[a,b,c,d,e,f,c,h,g,h,e,d,a,v,c,d,g,f,v,j]
    for k,pattern in enumerate(score):
        voice='di' if k in (4,5,6,7,10,11,14,15,16,17) else 'pa'
        r.phrase(2*k,pattern,voice,.146 if voice=='di' else .235,.56 if voice=='di' else .61)
        if voice=='di' and k%2==0:
            r.phrase(2*k,[(.12,0,.92),(2.63,2,.85),(3.44,1,.59),(5.18,-2,.91)],'pa',.101,.28)
        if k in [3,7,9,11,15,19]:
            r.phrase(2*k,[(4.08,5,1.5),(4.31,7,1.49,.63)],'chime',.046,.73)
        if k in (1,13,18):
            for q in range(4):r.play(k*2,.1+q*.147,pattern[0][1],'pa',.066,.48,.65)
    r.write('fair')

def nocturne():
    # 《枕月泊舟》. A-flat gong, 3/4. Low breath, drifting harmonics;
    # the second response is delayed until after a silent bar.
    r=Stage(56,.91,3,32,61218)
    roots=[-5,-2,-1,-5,-4,-2,-5,-5, -1,-2,-5,-3,-4,-2,-5,-5,
           -3,-1,-2,-5,-1,-3,-2,-2, -5,-2,-1,-5,-4,-2,-5,-5]
    for i,n in enumerate(roots):
        r.play(i,0,n,'lo',.212,3.83,.46)
        if i%4!=3:r.play(i,1.06,n+3,'qin',.139,2.37,.29)
        if i%4 in (0,2):r.play(i,2.07,n+5,'harm',.101,2.62,.78)
        if i in [2,7,10,15,21,27,30]:r.play(i,1.89,8 if i%2 else 7,'chime',.046,2.82,.73)
    score=[
     [(.0,3,1.73),(2.06,5,1.12,.71),(3.84,6,1.41,.68)],
     [(.0,4,1.42),(1.56,3,1.21,.83),(3,2,1.72,.79)],
     [(.14,1,1.66,.85),(2.05,3,.87,.78),(3.04,1,1.66)],
     [(0,0,2.62,.97,.083)],
     [(0,4,1.76,.94,.061),(2.06,3,.79,.77),(3,1,1.62)],
     [(0,0,1.51),(1.73,2,.83,.7),(3,3,1.97,.83)],
     [(.94,6,1.1),(2,5,.8,.77),(3,3,1.59)],
     [(.0,2,1.54,.9),(2.07,1,.82,.65),(3.06,0,1.79,.84)],
     [(0.,2,1.2),(1.52,3,1.19,.81),(3,4,1.66,.93,.089)],
     [(0,3,1.86),(2,1,.87,.77),(3,0,1.53,.88)],
     [(0,-1,1.24,.81),(1.53,0,1.14,.73),(3,2,1.78,.98,.05)],
     [(0,3,2.3,.88)],
     [(.0,3,1.53),(2.02,5,.85,.81),(3.59,6,1.46,.92)],
     [(.0,4,1.32),(1.48,3,1.23,.75),(3,2,1.79,.85)],
     [(.1,1,1.64),(2,3,.82,.75),(3.07,1,1.67,.95)],
     [(0,0,2.53,.84)]]
    for k,notes in enumerate(score):
        kind='xiao' if k in (2,3,4,5,8,9,10,11,14,15) else 'qin'
        r.phrase(2*k,notes,kind,.164 if kind=='xiao' else .235,.59)
        if k in (2,5,8,11,14):
            r.phrase(k*2,[(3.63,8,1.1),(4.33,7,1.13,.79),(5.04,5,1.28,.86)],'harm',.074,.33)
    r.write('nocturne',.972)

if __name__=='__main__':
    mist();fair();nocturne()
