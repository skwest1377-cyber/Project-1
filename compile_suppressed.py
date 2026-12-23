"""Render six short, muted game effects using the original in-game audio. Python + numpy."""
from pathlib import Path
import numpy as np
import wave
root = Path(__file__).resolve().parent / "game/audio"

def lp(x, hz):
    n = np.arange(150)
    k = np.exp(-2 * np.pi * hz / 48000 * n)
    return np.convolve(x, k / k.sum())[:len(x)]

def render(kind, variant):
    side = kind == 'pistol'
    stem = kind+'_'
    with wave.open(str(root / (stem+'shoot'+variant+'.wav')),'rb') as f:
        assert (f.getsampwidth(),f.getframerate(),f.getnchannels())==(2,48000,1)
        raw = np.frombuffer(f.readframes(f.getnframes()),'<i2')/32768.
    n = 13200 if side else 17400
    s = raw[:n]
    r = np.random.default_rng((301 if side else 193)+int(variant or 1))
    t = np.arange(n) / 48000
    # Damped body, short air release and two bright mechanical transients.
    noise=r.normal(size=n)
    f0=(175 if side else 112)*r.uniform(.95,1.05)
    pulse=np.sin(2*np.pi*f0*(t+.019*(1-np.exp(-t*82))))
    body=.33*pulse*np.exp(-t*(55 if side else 39))
    puff=(lp(noise,2300)-lp(noise,210))*np.exp(-t*70)*.62
    grain=(lp(s,2000 if side else 1450)-lp(s,80))
    fx=(grain*np.exp(-t*14)*1.5+body+puff)*(1-np.exp(-t*5300))
    snap=lp(noise,8800)-lp(noise,2800)
    for sec,amp in [(0.002,.45),(.033 if side else .050,.25),(.060 if side else .074,.15)]:
        dt=t-sec*r.uniform(.93,1.06)
        fx+=amp*snap*np.exp(-np.maximum(dt,0)*233)*(dt>=0)
    # Retain some of the original room colour at lower level.
    fx += lp(s,1300)*.16*np.exp(-t*9)
    fx=np.tanh(fx*1.9)
    fx*=np.minimum(1,(n-1-np.arange(n))/1152)
    ref=np.sum(raw**2)
    fx*=min(.62/np.max(abs(fx)), np.sqrt(ref/np.sum(fx**2))*.34)
    fx=np.round(fx*32767).astype('<i2')
    with wave.open(str(root / (stem+'quiet'+variant+'.wav')),'wb') as f:
        f.setparams((1,2,48000,0,'NONE','not compressed'))
        f.writeframes(fx.tobytes())
    print(kind,variant or '1',round(10*np.log10(np.sum((fx/32768.)**2)/ref),2),'dB per event')
if __name__=="__main__":
    for name in ('rifle','pistol'):
        for variant in ('','2','3'): render(name, variant)
