"""0.8 Foley and event mix. No recorded weapon samples. Run from project root."""
from pathlib import Path
import subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
rate=48000
rng=np.random.default_rng(811)
def band(x,lo,hi):
    return sosfilt(butter(2,[lo,hi],fs=rate,output='sos',btype='band'),x)
def noise(t,lo,hi):
    n=band(rng.normal(size=len(t)),lo,hi)
    return n/(np.std(n)+1e-8)
def output(key,s,vol=.89):
    s=s/np.max(abs(s))*vol
    s[-530:]*=np.linspace(1,0,530).reshape(-1,*([1]*(s.ndim-1)))
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(rate),'-ac',str(s.ndim),'-i','-','-c:a','libvorbis','-q:a','7','Audio/'+key+'.ogg'],input=s.astype('<f4').tobytes(),check=True)
def slap(x,dt):
    k=round(dt*rate)
    return np.pad(x,(k,0))[:len(x)]
def shots():
    t=np.arange(round(rate*1.08))/rate
    for i in range(6):
        # Crisp transient, broad chest resonance, a short dry mechanical doublet,
        # and separate early and late reflections for the listener's two ears.
        tone=133+9*i
        impulse=noise(t,1000,16700)*1.6*np.exp(-t*334)+noise(t,418,4870)*1.08*np.exp(-t*94)
        impulse+=noise(t,130,734)*.77*np.exp(-t*54)
        impulse+=np.sin(2*np.pi*(t*tone*.54+1.32*(1-np.exp(-t*166))))*1.15*np.exp(-t*39)
        impulse*=np.minimum(t*18000,1)
        for j,a in [(.023,.226),(.046,.195),(.056,.09)]:
            impulse+=slap(a*(noise(t,1350,8700)+.78*noise(t,327,990))*np.exp(-t*162),j+rng.uniform(-.003,.003))
        impulse=np.tanh(.82*impulse)
        ears=[]
        for ear in [-1,1]:
            x=slap(impulse,.0002+.00009*ear)*(1+.063*ear)
            for when,amplitude,cut in [(.012,.18,9410),(.032,.2,6560),(.074,.254,3800),(.125,.17,3200),(.179,.14,2240),(.269,.106,1740),(.391,.068,1340),(.467,.044,980)]:
                x+=slap(band(impulse,110,cut)*amplitude,when*(1+rng.uniform(-.18,.18)))
            ir=(noise(t,132,1950)+.43*noise(t,60,450))*.015*np.minimum(t*24,1)*np.exp(-t*6.83)
            ears.append(x+fftconvolve(impulse,ir)[:len(t)])
        stereo=np.array(ears).T
        output('Close%d'%i,np.tanh(stereo*1.07),.933)
        if i<3:
            far=band(stereo.mean(axis=1),80,6900)
            output('Impact%d'%i,np.tanh(far*1.37),.86)
    # A short fabric sweep and tonal motif for menu transitions and promotion.
    for key,n in [('Page',1),('Rank',4)]:
        t=np.arange(round(rate*(.36 if n==1 else 1.47)))/rate
        mix=noise(t,70,565)*np.exp(-abs(t-.07)*35)*.16*np.minimum(t*48,1)
        for k in range(n):
            h=[196,293.66,392,587.33][k]
            a=(.48*np.sin(2*np.pi*t*h)+.18*np.sin(2*np.pi*t*h*2.02)+.15*noise(t,1530,5130)*np.exp(-t*91))*np.exp(-t*(6 if n>1 else 18))*np.minimum(t*280,1)
            mix+=slap(a,.021+.127*k)
        output(key,np.stack([mix,slap(mix,.0017)*.92],axis=1),.53)
def radio(path):
    # AI cast performances supplied separately. Times are editorial cut marks.
    clips={'preview_url':[('Start',0,3.24),('Lost',10.693,12.32),('Tied',12.33,14.01)],
           'marshal':[('Ahead',0,1.2),('Behind',1.21,1.99),('Even',2.02,3.14),('Ten',3.15,4.15),('Thirty',4.156,5.63),('Won',6.10,8.36)],
           'squad':[('Back',0,.94),('Switch',.95,2.21),('Assist',2.23,3.17),('Moving',3.18,3.93),('Veil',3.94,4.83),('Echo',4.85,5.97),('Rally',5.98,6.98),('Return',7.12,7.86),('Close',7.87,9.19)]}
    for src,rows in clips.items():
        raw=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(path/(src+'.mp3')),'-f','f32le','-ar',str(rate),'-ac','1','-']),'<f4')
        for name,start,end in rows:
            x=raw[int(start*rate):int(end*rate)].astype(float)
            x[:170]*=np.linspace(0,1,170)
            x[-520:]*=np.linspace(1,0,520)
            x=np.pad(x,(int(.038*rate),int(.086*rate)))
            t=np.arange(len(x))/rate
            voice=band(x,106,8000)+.38*band(x,730,3220)
            voice=np.tanh(.19*voice/(np.std(voice)+1e-7))
            y=voice+.082*slap(voice,.025)
            y+=.0043*noise(t,700,7900)+.044*noise(t,220,4900)*(np.exp(-abs(t-.014)*167)+np.exp(-abs(t-t[-1]+.071)*115))
            output('Radio'+name,y,.81)
if __name__=='__main__':
    shots()
    if len(sys.argv)>1: radio(Path(sys.argv[1]))
