"""Original mono Foley layers and impulse tails for 3D playback. Python, NumPy, SciPy, ffmpeg."""
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import butter,sosfilt
sr=44100
rng=np.random.default_rng(65011)
def band(t,lo,hi):
    q=sosfilt(butter(2,[lo,hi],fs=sr,btype='bandpass',output='sos'),rng.normal(size=len(t)))
    return q/(np.std(q)+1e-8)
def write(key,x,peak=.84):
    x=sosfilt(butter(2,44,fs=sr,btype='high',output='sos'),x)
    x=np.tanh(x/np.max(abs(x))*1.68)*peak
    x[-560:]*=np.linspace(1,0,560)
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6','Audio/'+key+'.ogg'],input=x.astype('<f4').tobytes(),check=True)
def snap(t,at,weight,tone,damp):
    z=np.maximum(0,t-at)
    n=band(t,360,9800)*.58+band(t,149,1100)*.57
    for f,k in [(1,.69),(2.43,.28),(4.13,.18),(6.59,.09)]:
        n+=k*np.sin(2*np.pi*tone*f*z)*np.exp(-damp*.16*f*z)
    return n*weight*np.exp(-damp*z)*np.minimum(z*5000,1.)
def foley():
    # Micro impacts, fabric movement and asymmetrical resonance.
    cues={
    "Release":[(0,1,753,115),(.018,.61,446,92),(.061,.29,821,114)],
    "Out":[(0,.9,405,66),(.038,.55,277,56),(.103,.21,790,112)],
    "In":[(0,.65,333,87),(.019,1,188,38),(.046,.76,741,74),(.089,.31,520,101)],
    "Settle":[(0,.43,222,54),(.048,.86,478,60),(.057,.44,885,86),(.087,.21,365,77)],
    "Select":[(0,.59,435,120),(.022,1,687,86),(.046,.25,947,92)],
    "Debris":[(0,.87,585,78),(.047,.42,1235,87),(.091,.31,790,133),(.173,.16,526,83)]}
    t=np.arange(int(sr*.34))/sr
    for name,seq in cues.items():
        x=sum(snap(t,*row) for row in seq)
        if name in ('In','Out'):x+=band(t,630,4640)*.21*np.exp(-abs(t-.032)*23)*np.minimum(t*300,1)
        write(name,x,.86 if name=='In' else .64)
    x=band(t,165,1450)*.56+band(t,3400,11500)*.09
    write('Cloth',x*(np.exp(-abs(t-.083)*27)+np.exp(-abs(t-.18)*21)*.51)*np.minimum(t*44,1),.43)
    t=np.arange(int(sr*.63))/sr
    x=band(t,67,133)*1.4*np.exp(-t*15)+band(t,178,796)*np.exp(-t*29)+band(t,604,5200)*np.exp(-t*60)
    x+=.45*band(t,56,97)*np.exp(-abs(t-.227)*20)
    write("Shock",x*np.minimum(1800*t,1))
def reports():
    t=np.arange(int(sr*1.1))/sr
    for variant in range(3):
        x=band(t,1200,13800)*1.32*np.exp(-t*186)+band(t,380,2300)*.9*np.exp(-t*61)
        x+=band(t,90,505)*.79*np.exp(-t*34)+np.sin(2*np.pi*((80+variant*4)*t+2.*(1.-np.exp(-27*t))))*1.24*np.exp(-29*t)
        x+=snap(t,.036,.41,579,89)+snap(t,.074,.14,820,132)
        for offset,amp,h in [(.036,.18,6800),(.091,.175,3460),(.155,.11,1760),(.284,.06,870)]:
            delay=int(sr*(offset+rng.uniform(-.006,.006)))
            x[delay:]+=amp*sosfilt(butter(2,h,fs=sr,output='sos'),x[:-delay])
        x+=band(t,135,1560)*.18*np.exp(-t*6.12)
        write("Impact"+str(variant),x*np.minimum(t*10800,1),.93)
if __name__=='__main__':
    Path('Audio').mkdir(exist_ok=True)
    reports()
    foley()
    import ReloadAudio
    ReloadAudio.render()
