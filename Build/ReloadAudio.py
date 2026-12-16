"""Deterministic close stereo Foley. Original synthesis, no sampled recordings."""
import subprocess
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

RATE = 44100
random = np.random.default_rng(6602)
t = np.arange(int(RATE*.515))/RATE

def noise(low, high):
    sos = butter(2,[low,high],btype="bandpass",output="sos",fs=RATE)
    x = sosfilt(sos,random.standard_normal(len(t)))
    return x / np.std(x)

def rub(start, duration, amp, bright):
    phase = np.clip((t-start)/duration,0,1)
    # Broad movement under the surface friction. Fluctuating high end
    # gives the leather a separate texture from the bright metal layer.
    env = np.sin(np.pi*phase)**1.45
    texture = .7+.28*np.sin(phase*42+8*phase**2)+.23*noise(23,130)
    body = noise(170,910)*.69+noise(820,2600)*.28
    return amp*env*(body+bright*texture*(noise(2450,7110)+.4*noise(6800,14400)))

def clack(start, amp, freq, bright):
    u = np.maximum(0,t-start)
    env = np.minimum(1,7000*u)
    x = noise(720,14500)*np.exp(-390*u)*bright*1.7
    x += noise(480,3380)*np.exp(-130*u)*.75
    x += noise(135,480)*np.exp(-61*u)*.61
    x += np.sin(2*np.pi*(113*u+.39*(1-np.exp(-150*u))))*.57*np.exp(-48*u)
    for mode, decay, weight in [(1.,91.,.61),(1.53,124.,.42),(2.93,66.,.43),
            (4.06,59.,.28),(6.27,39.,.19),(8.5,63.,.105),(11.31,121.,.09)]:
        drift = random.uniform(.981,1.019)
        x += weight*np.sin(2*np.pi*freq*mode*drift*u)*np.exp(-u*decay)*bright
    return amp*env*x

def mix(name, beats, friction, peak, side):
    direct = sum(rub(*f) for f in friction)+sum(clack(*b) for b in beats)
    # Irregular light ticks trail the strongest impulse.
    peak_at = max(beats,key=lambda b:b[1])[0]
    for i in range(6):
        direct += clack(peak_at+.048+.024*i+random.uniform(-.01,.01),
                        .081*np.exp(-.38*i),random.uniform(450,1270),1.23)
    direct = np.tanh(direct*2.65/max(abs(direct)))
    channels=[]
    for sign in [-1,1]:
        # Short diffuse early reflections differ between ears. Keep the
        # direct wave phase coherent for positional and mono playback.
        ir=noise(310,5800)*np.exp(-t*32)*.0049
        ir[t<.008]=0.
        for delay,level in [(.009,.078),(.026,.054),(.039,.023)]:
            ir[int(RATE*(delay+random.uniform(-.0018,.0018)))]+=level
        ear=direct*(1+sign*side)+fftconvolve(direct,ir)[:len(t)]
        channels.append(ear)
    stereo=np.stack(channels,axis=1)
    stereo*=peak/np.max(np.abs(stereo))
    stereo[-1024:]*=np.linspace(1,0,1024)[:,None]
    subprocess.run(["ffmpeg","-loglevel","error","-y","-f","f32le","-ar",str(RATE),
        "-ac","2","-i","-","-c:a","libvorbis","-q:a","8","Audio/"+name+".ogg"],
        input=stereo.astype('<f4').tobytes(),check=True)

def render():
    Path('Audio').mkdir(exist_ok=True)
    mix("Cloth",[(.08,.16,280,.27),(.174,.09,601,.8),(.207,.063,414,.76)],
        [(0,.185,.123,.25),(.12,.16,.067,.42)],.39,-.13)
    mix("Release",[(.018,.46,370,.66),(.042,.94,931,1.3),(.052,.54,637,.8),(.087,.237,447,.9)],
        [(0,.124,.211,.67)],.79,-.04)
    mix("Out",[(.011,.84,530,1.11),(.027,.52,939,1.),(.074,.35,341,1.),
        (.104,.89,290,.84),(.127,.24,652,1.25),(.218,.155,767,.78)],
        [(0,.131,.32,1.05),(.107,.207,.18,.34)],.88,-.16)
    mix("In",[(.023,.421,393,.91),(.047,.25,1162,1.28),(.085,.42,536,1.16),
        (.099,1.,234,.92),(.108,.734,644,1.27),(.14,.29,802,.96)],
        [(0,.112,.205,.81),(.081,.092,.18,1.25)],.91,-.045)
    mix("Settle",[(.018,.41,424,.56),(.057,.304,607,.68),(.092,.2,754,.91)],
        [(0,.188,.21,.38),(.15,.082,.054,.29)],.64,-.09)
    mix("Drawback",[(.022,.48,776,1.17),(.041,.33,613,.88),(.099,.18,1255,1.24),
        (.153,.713,373,.95),(.169,.461,874,1.31),(.195,.26,699,.9)],
        [(.014,.156,.193,1.39),(.078,.105,.081,1.24)],.834,.14)
    mix("Return",[(.029,.43,667,1.29),(.045,1.,331,1.26),(.052,.78,975,1.31),
        (.063,.437,717,.91),(.094,.24,531,.88),(.139,.1,880,1.12)],
        [(0,.061,.26,1.2),(.071,.157,.14,.36)],.944,.079)

if __name__=='__main__':
    render()
