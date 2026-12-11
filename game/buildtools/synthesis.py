"""Original synthesis & utility textures. Run from buildtools."""
import numpy as np, scipy.ndimage as nd, scipy.signal as dsp, wave
from PIL import Image,ImageDraw
from pathlib import Path
import os
os.chdir(Path(__file__).resolve().parent.parent/'assets')
rng=np.random.default_rng(88425)
N=1024
def fbm(n,m=512,d=.66):
    field=sum(nd.zoom(rng.normal(size=(s,s)),N/s,order=3,mode='grid-wrap')*d**i for i,s in enumerate(2**np.arange(int(np.log2(n)),int(np.log2(m))+1)))
    return (field-field.mean())/field.std()
def save(name,data):
    Image.fromarray(np.uint8(np.clip(data*255,0,255))).save(name+'.png')
save('noise',np.stack([fbm(4)*.18+.5,fbm(8,d=.83)*.18+.5,fbm(128,d=.9)*.18+.5],axis=-1))
y,x=np.mgrid[-1:1:complex(N),-1:1:complex(N)]
r=np.hypot(x,y)
p=fbm(4,d=.64);q=fbm(8,d=.66)
alpha=np.clip((1-r*1.29+p*.108+q*.035)*3,0,1)*np.clip((1-r)*8,0,1)
save('plume',np.stack([.47+p*.13+q*.07,.53-r*.33+p*.12-q*.1,.5+fbm(8)*.17,alpha],axis=-1))
save('glint',np.exp(-r*5.5)*np.clip((1-r)*6,0,1))
# Tiny rain and spray displacement on the outer lens.
h=np.zeros((N,N))
for i in range(425):
    a,b=rng.integers(24,N-24,size=2)
    rad=rng.uniform(1,10 if i%12==0 else 4)
    yy,xx=np.ogrid[-22:22,-22:22]
    h[a-22:a+22,b-22:b+22]+=np.sqrt(np.maximum(0,1-(xx/rad)**2-(yy/(rad*rng.uniform(1,1.65)))**2))*rad
gy,gx=np.gradient(nd.gaussian_filter(h,1.45))
save('spray',np.stack([gx*.33+.5,gy*.33+.5,np.clip(nd.gaussian_filter(h,1.2),0,1)],-1))
# Short original stereo effects and seamless ocean bed
rate=44100
def low(a,f):return dsp.sosfilt(dsp.butter(3,f,fs=rate,output='sos'),a)
def bank(a,f,g):return low(a,g)-low(a,f)
def sine(t,f):return np.sin(2*np.pi*f*t)
def make(name,dur,fn,pan=.012,vol=.86,loop=False):
    n=int(dur*rate)
    t=np.arange(n)/rate
    track=fn(t,rng.normal(size=n))
    right=(track*.75+np.roll(track,int(rate*pan))*.45)
    lr=np.stack([track,right],axis=-1)
    if loop:
        k=int(rate*.35); u=np.linspace(0,1,k)[:,None]
        lr[:k]=lr[:k]*u+lr[-k:]*(1-u)
        lr=lr[:-k]
    else:
        lr*=np.minimum(1,(dur-t)*12)[:,None]*np.minimum(1,t*3100)[:,None]
    w=wave.open(name+'.wav','wb')
    w.setparams((2,2,rate,0,'NONE','NONE'))
    w.writeframes(np.int16(lr*32767*vol/np.max(abs(lr))).tobytes());w.close()
def pulse(t,w):
    tau=np.exp
    a=(np.tanh(4*bank(w,150,6500))*tau(-t*38)+.47*sine(1-tau(-t*28),8)*tau(-t*16)+.82*sine(t,53)*tau(-t*15)+.3*sine(1-tau(-t*15),75)*tau(-t*23)+.18*sine(1-tau(-t*7),325)*tau(-t*14))
    return np.tanh(a*1.6)+bank(w,80,1700)*tau(-t*5)*.52+np.roll(a,4580)*.18+np.roll(a,8540)*.09
make('pulse',1,pulse,.0011)
make('impact',.52,lambda t,w: np.exp(-t*19)*(bank(w,1500,9400)+.5*sine(t,246)+.3*sine(t,1594))+.11*sine(t,2776)*np.exp(-t*8))
make('blast',2.85,lambda t,w:np.tanh(5*bank(w,20,360)+.27*sine(t,34+t*4)+bank(w,420,6300)*np.exp(-t*7)+.5*sine(1-np.exp(-t*20),7)*np.exp(-t*13))*np.exp(-t*2.4)+low(np.roll(w,10500),150)*np.exp(-t*.96)*1.9)
make('hostile',1,lambda t,w:np.exp(-t*6)*(np.tanh(2.5*sine(1-np.exp(-t*10),51))*.36+bank(w,55,2300)+sine(t,86)*.5))
make('alarm',.34,lambda t,w:np.minimum(t*14,1)*np.exp(-t*5)*(.65*sine(t,826)+.3*sine(t,1240)+.1*sine(t,2480)))
make('tick',.22,lambda t,w:np.exp(-t*25)*(.58*sine(t,1640)+.37*sine(t,2430)+bank(w,2400,13000)))
make('hurt',.78,lambda t,w:np.exp(-t*8)*(np.tanh(4*low(w,920))+sine(t,69)*.6)+.18*sine(t,2860)*np.exp(-t*2))
make('step',.32,lambda t,w:np.exp(-t*22)*(low(w,610)*2.5+bank(w,1500,4500)*.29)+.23*bank(w,80,2600)*np.exp(-np.abs(t-.095)*27))
make('weather',16.35,lambda t,w:(.35*low(w,90)+.066*bank(w,500,8000)+.16*low(w,1200))*(1+.24*sine(t,.17)+.11*sine(t,.45))+.014*sine(t,47)+.005*sine(t,95)+.04*sine(t,97.96)*np.exp(-np.abs(t-10)*1.9),.52,.72,True)
make('tone',2.9,lambda t,w:sum(sine(t,f)*np.minimum(t*12,1)*np.exp(-t*1.4) for f in [329.63,493.88,587.33,739.99]))

def turbines(t,w):
    phase=111*t+1.8*np.sin(t*1.86)+.77*np.sin(t*4.72)
    return (.37*sine(phase,1.)+.24*sine(phase,2.)+.13*sine(phase,4.017)+.087*sine(phase,7.024)+.097*sine(phase,10.015)+.11*sine(phase,1.029)+.43*bank(w,120,1330))*(.86+.11*np.sin(4.43*t))
make('hover',5.35,turbines,.0,.78,True)
