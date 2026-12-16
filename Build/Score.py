"""After the Sirens. Original 80 s loop and stereo sound design. Run from the project root."""
import numpy as np, scipy.signal as sig, subprocess, pathlib
from numpy import sin,cos,pi,exp
rng=np.random.default_rng(1476)
sr=32000
T=80.
N=int(T*sr)
def grid(s):return np.arange(round(sr*s))/sr
def noise(t,lo=40,hi=9000):
    return sig.sosfilt(sig.butter(2,[lo,hi],btype='bandpass',fs=sr,output='sos'),rng.normal(size=t.size))
def put(buf,x,start,pan=0):
    idx=round(sr*start)%len(buf)
    chunk=x[:,None]*np.sqrt([1.-pan,1.+pan])
    k=min(len(chunk),len(buf)-idx)
    buf[idx:idx+k]+=chunk[:k]
    if k<len(chunk):buf[:len(chunk)-k]+=chunk[k:]
def hz(m):return 440*2**((m-69)/12)
def verb(x,duration,decay):
    t=grid(duration)
    out=np.zeros_like(x)
    for i in range(2):
        a=(noise(t,140,2300)+.22*noise(t,390,6500))*np.exp(-t*decay)
        a*=np.clip((t-.025)/.18,0,1)
        a/=np.linalg.norm(a)
        out[:,i]=sig.fftconvolve(x[:,i],a)[:len(x)]
        extra=sig.fftconvolve(x[-len(a):,i],a)[len(a):]
        out[:len(extra),i]+=extra
    return out
def save(name,mix,quality=4):
    y=mix/max(.00001,np.percentile(abs(mix),99.997))*.79
    y=np.tanh(y)*1.01
    print(name,len(y)/sr,np.mean(y*y)**.5)
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(sr),'-ac',str(y.shape[1]),'-i','-','-c:a','libvorbis','-q:a',str(quality),f'Audio/{name}.ogg'],input=y.astype('<f4').tobytes(),check=True)
def keys(m,dur=6.):
    t=grid(dur)
    s=0
    for i,amp in enumerate([1,.44,.28,.14,.052,.036,.029,.02],1):
        ph=2*pi*hz(m)*i*t*(1+.00014*i*i)
        s+=amp*(sin(ph)+.72*sin(ph*1.0014))*exp(-t*(.7+.24*i))
    return (s+.41*noise(t,80,1400)*exp(-t*57))*(1-exp(-t*260))
def bow(m,dur):
    t=grid(dur)
    wobble=(.04+.22*sin(t*.93)**2)*sin(t*31+rng.random()*5)+.5*sin(t*1.72+rng.random()*4)
    ph=2*pi*hz(m)*t+wobble
    env=np.sin(pi*t/dur)**1.3
    a=0
    for i in range(1,10):
        a+=sin(ph*i+rng.random()*5)*i**-1.23*(.62+.38*sin(t*.95+i*.67))
    return (a+.027*noise(t,300,3100))*env
def impact(size):
    t=grid(3.8)
    return (sin(2*pi*(40*t+2.6*(1-exp(-t*22))))*exp(-t*2.7)+noise(t,42,172)*2.7*exp(-t*3.6)+size*noise(t,240,4000)*exp(-t*19))*(1-exp(-t*380))
def main():
    mix=np.zeros((N,2))
    room=mix.copy()
    # Ten bars of changing low harmonies, strings staggered across the sound stage.
    progression=[[26,33,50,53,64],[26,33,48,55,65],[22,34,45,53,60],[25,33,49,52,58],[26,38,45,53,64],[29,36,48,57,64],[22,29,46,53,57],[27,34,48,55,65],[25,33,45,52,58],[26,38,50,53,64]]
    for n,chord in enumerate(progression):
        at=n*8
        for i,m in enumerate(chord):
            v=[.57,.36,.23,.19,.075][i]*(1.2 if 4<=n<=7 else .9)
            for s in [-1,1]:
                put(room,bow(m+s*.045,11.5)*v,at-1.8+rng.random()*.44,s*.65)
        if n in [0,2,4,6,8]:
            put(mix,impact(.2)*.77,at)
            t=grid(5.8)
            put(room,(noise(t,33,112)*5+noise(t,280,2800)*.22)*sin(pi*t/5.8)**2*.38,at-3.8,.3)
        for step in range(8):
            if n in [1,2,3,4,5,6,7,8] and step%2==0:
                put(mix,impact(.035)*(.48 if n>=4 else .33),at+step)
                put(mix,impact(.025)*.14,at+step+.37)
            if n in [3,4,5,6,7] and step not in (0,4):
                t=grid(.8)
                put(room,(noise(t,600,4900)*.28+sin(t*2651)*.071)*exp(-t*19),at+step+.48,rng.uniform(-.7,.7))
        if n in [4,5,6,7]:
            for j in range(16):
                m=chord[[1,1,2,1,3,1,2,1][j%8]]
                t=grid(.68)
                ph=2*pi*t*hz(m)
                s=(sin(ph)+.45*sin(2*ph)+.23*sin(3*ph))*(1-exp(-31*t))*exp(-6*t)
                put(room,s*(.3 if j%4==0 else .17),at+j*.5,(j%2-.5)*.7)
    for i,(a,m) in enumerate([(1,62),(2.54,65),(4,64),(7.5,45),(11,57),(12.48,58),(15,53),(17,62),(18.5,65),(20,69),(23,64),(25,61),(27.5,57),(31,52),(33,50),(34.5,53),(36,52),(41,65),(42.5,69),(44,72),(47,69),(49,74),(50.5,77),(52,76),(54,69),(57,63),(58.5,67),(60,65),(63,60),(67,61),(69,57),(73,62),(74.5,65),(76,64)]):
        p=.28*sin(i*7.)
        v=rng.uniform(.23,.34)
        put(room,keys(m)*v,a,p)
        put(room,keys(m)*v*.3,a+.755,-p)
        if m>=60:put(room,keys(m-12)*v*.37,a+.015,-p)
    mix+=room*.85+verb(room,5.6,1.1)*.44
    mix=sig.sosfilt(sig.butter(2,28,fs=sr,btype="highpass",output="sos"),mix,axis=0)
    save("AfterTheSirens",mix,3)
def effects():
    for k in range(3):
        t=grid(1.31)
        s=noise(t,1100,12000)*.84*exp(-t*151)+noise(t,85,670)*1.36*exp(-t*31)
        s+=sin(2*pi*(94*t+1.3*(1-exp(-t*51))))*.52*exp(-t*21)
        s+=noise(t,1900,6100)*.21*exp(-abs(t-.042)*144)
        s+=noise(t,260,2600)*.13*exp(-t*5.7)
        for d in [.079,.135,.237,.346]:
            s+=np.roll(s,int(sr*(d+rng.uniform(-.007,.007))))*.11
        s*=np.minimum(t*9900,1)*(1-np.clip((t-1.17)*7.3,0,1))
        save("Impact"+str(k),s[:,None],6)
    t=grid(19.)
    wind=np.zeros((len(t),2))
    for channel in range(2):
        s=(noise(t,100,480)*.86+noise(t,1800,10500)*.088+noise(t,34,99)*1.8)
        wind[:,channel]=s*(.7+.2*sin(t*2*pi/19+channel))
    for i in range(290):
        t0=grid(.12)
        p=sin(2*pi*(t0* rng.uniform(440,1300)+t0**2*1200))*exp(-68*t0)
        put(wind,p*rng.uniform(.03,.32),rng.uniform(0,19),rng.uniform(-1,1))
    save("Eaves",wind,2)
    for j,id in enumerate(["Stone","Grass","Wood","Water"]):
        t=grid(.42)
        s=(noise(t,64,196)*1.8+noise(t,200,540)*.33)*exp(-abs(t-.034)*42)
        s+=noise(t,410,4900)*[.12,.24,.074,.18][j]*exp(-abs(t-.089)*[31,18,35,25][j])
        if j==2:s+=.15*sin(t*853)*exp(-19*t)
        if j==3:s+=noise(t,1300,8900)*.075*exp(-abs(t-.137)*18)
        if j==1:s+=noise(t,790,8100)*.35*exp(-abs(t-.06)*22)
        save(id,(s*np.minimum(t*180,1))[:,None])
if __name__=='__main__':
    pathlib.Path('Audio').mkdir(exist_ok=True)
    effects()
    main()
