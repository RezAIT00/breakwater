"""Deterministic stereo sample player for the original trailer edit."""
from pathlib import Path
from functools import lru_cache
from fractions import Fraction
import numpy as np
from scipy import signal
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
BANK, ASSETS, OUT = ROOT/'samples', ROOT/'assets', ROOT/'review'
OUT.mkdir(exist_ok=True)
RATE = 48000
LEN = 26
N = RATE*LEN
timeline = np.arange(N)/RATE
rng = np.random.default_rng(9261)

def timebase(length): return np.arange(round(length*RATE))/RATE
def clean(x): return x / max(np.max(np.abs(x)),1e-8)
def db(level): return 10.**(level/20)
def filt(x,lo=0,hi=0,order=2):
    if lo: x=signal.sosfilt(signal.butter(order,lo,'highpass',fs=RATE,output='sos'),x,axis=0)
    if hi: x=signal.sosfilt(signal.butter(order,hi,'lowpass',fs=RATE,output='sos'),x,axis=0)
    return x

def fade(x,attack=.003,release=.08):
    x=x.copy()
    for length,b in ((attack,x),(release,x[::-1])):
        n=min(len(x),round(length*RATE))
        if n:
            gains=np.sin(np.linspace(0,np.pi/2,n))**2
            b[:n]*=gains if x.ndim==1 else gains[:,None]
    return x

@lru_cache(maxsize=120)
def source(name):
    y,s=sf.read(BANK/(name+'.wav'),always_2d=True)
    # Compensate the leading room noise of acoustic samples.
    j=max(0,np.argmax(np.amax(abs(y),axis=1)>.05*np.max(abs(y)))-int(s*.005))
    return y[j:],s

def samp(name,seconds,semi=0,offset=0,rev=False):
    x,s=source(name)
    speed = 2**(semi/12)
    start=round(s*offset)
    x=x[start:start+round((seconds+.01)*s*speed)]
    f=Fraction(RATE/(s*speed)).limit_denominator(500)
    x=signal.resample_poly(x,f.numerator,f.denominator,axis=0)[:round(seconds*RATE)]
    if rev: x=x[::-1]
    if x.shape[1]==1: x=np.repeat(x,2,axis=1)
    return x

class Bus:
    def __init__(self):
        self.track = np.zeros((N,2))
    def put(self,at,x,level,pan=0,attack=.002,release=.1,lo=25,hi=0,drive=0,shape=None):
        if x.size==0: raise ValueError(at)
        x=filt(x,lo,hi)
        if x.ndim==1: x=np.column_stack((x,x))
        # Pan with mild crossfeed and equal power.
        x=clean(x)
        if drive: x=np.tanh(x*drive)/np.tanh(drive)
        x=fade(x,attack,release)
        if shape:
            x*=np.interp(np.arange(len(x))/RATE,*zip(*shape))[:,None]
        if isinstance(pan,tuple):
            p=np.linspace(*pan,len(x))
            x*=np.sqrt(np.column_stack((1-p,1+p)))
        else: x*=np.sqrt(np.array([1-pan,1+pan]))
        start=round(at*RATE)
        i=max(-start,0)
        j=min(N-start,len(x))
        if j>i: self.track[start+i:start+j]+=x[i:j]*db(level)
    def play(self,n,at,dur,level,semi=0,pan=0,attack=.002,release=.12,offset=0,rev=False,**kwargs):
        x=samp(n,dur,semi,offset,rev)
        self.put(at,x,level,pan,attack,release,**kwargs)
    def gain(self,points):
        self.track *= np.interp(timeline,*zip(*points))[:,None]
    def room(self,mix,length=2,delay=.023,lo=120,hi=4900):
        # Diffuse tail and a series of distinct concrete-wall early reflections.
        t=timebase(length)
        for ch in (0,1):
            ir=filt(rng.normal(size=len(t)),lo,hi)*np.exp(-6.8*t/length)
            ir[:round(delay*RATE)]=0
            ir/=np.sqrt(ir@ir)
            for j,off in enumerate([.001,.027,.076,.145,.31]):
                i=round((off+delay+rng.uniform(0,.012))*RATE)
                if i<len(ir): ir[i]+=.57*(-.72)**j
            wet=signal.oaconvolve(self.track[:,ch],ir)[:N]
            self.track[:,ch]+=mix*wet
    def write(self,path):
        sf.write(path,self.track,RATE,subtype='FLOAT')
def stats(bus):
    tr=bus.track
    print('peak',np.round(20*np.log10(np.max(abs(tr))+.00001),2),'rms by s',np.round(10*np.log10(np.mean(tr.reshape(LEN,-1)**2,axis=1)+1e-8),1))
