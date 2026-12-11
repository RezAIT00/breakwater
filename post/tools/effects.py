"""Spot effects. Cues are in source seconds, with optional stereo placement and gain."""
from mixer import *
import json

amb,near,distance,machine=Bus(),Bus(),Bus(),Bus()

def field(file,t,offset,dur,level,pan,semi,lo,hi,release):
    data,rate=sf.read(BANK/file,start=0,always_2d=True)
    speed = 2**(semi/12)
    frac = Fraction(RATE/(speed*rate)).limit_denominator(250)
    y=data[round(offset*rate):round((offset+dur*speed)*rate)]
    y=signal.resample_poly(y,frac.numerator,frac.denominator,axis=0)[:round(dur*RATE)]
    amb.put(t,y,level,pan,.06,release,lo,hi)
field('amb_rain_loop_1.ogg',0,8,25.91,-14,0,0,130,14000,1.7)
field('storm_3_siren.ogg',0,13,25,-16,0,-3,34,6100,2.4)
field('wave_01_cc0-18363__jasinski__alkaibeach.flac',-.55,0,5.7,-12,(-.27,.3),-7,42,7100,1.2)
field('wave_02_cc0-18363__jasinski__alkaibeach.flac',2.34,0,4,-18,(.53,-.21),-10,68,6000,.73)
field('wave_01_cc0-18363__jasinski__alkaibeach.flac',21.93,0,3.98,-16,(.43,-.45),-4,67,6100,1.4)
amb.gain([(0,.55),(.4,1.1),(3.95,.98),(4.16,.66),(7,.91),(10.88,.82),(11,.38),(14.99,.32),(15.17,.14),(17.89,.27),(18,.52),(21.49,.43),(21.66,.08),(22,.32),(23.44,.62),(25.81,0)])

def jet(t,dur,level,pan):
    u=timebase(dur)
    v=u/dur
    rpm=79-26*np.tanh((v-.53)*7)+1.3*np.sin(28*u)
    phase=np.cumsum(rpm)*2*np.pi/RATE
    turbine=sum((1/k**.7)*np.sin(phase*k+.8*np.sin(phase*.31)) for k in (1,2,4,7,9,14,23))
    g=np.exp(-10*(v-.52)**2)
    rough=filt(rng.normal(size=len(v)),36,450)
    air=filt(rng.normal(size=len(v)),930,5600)
    machine.put(t,turbine*g,level,pan,.09,.18,lo=45,hi=3400,drive=1.1)
    machine.put(t,(rough+air*.083)*(.73+.24*np.sin(phase*1.5))*g,level+1,pan,.07,.35)
    machine.play('alien1_ff',t+.09,dur-.14,level-6,-11,pan,.22,.41,hi=3800)
    machine.play('susp_FX_scrape_1',t+.11,dur*.64,level-8,-17,pan,.4,.15,rev=True)
def sonar(t,gain,p):
    machine.play('brake_mf_1',t,1.48,gain,-3.1,p,.003,1.18,hi=3900)
    distance.play('brake_mf_1',t+.325,1.54,gain-6,-3.1,-p,.006,1.13,hi=2100)
    distance.play('brake_mf_1',t+.65,1.4,gain-10,-3.1,p,.006,1.05,hi=1700)
def step(t,i):
    p=.143*(-1)**i
    near.play('brick_scrape2',t-.022,.21,-19-i%3,1+i%4,p,.02,.09,lo=125,hi=3700)
    near.play('metal_hit5',t,.19,-18-i%3,-8+i%2,-p,.004,.13,lo=55,hi=1800)
    near.play('chain_grind',t+.048,.187,-23-i%3,-8+.5*(i%3),p,.008,.119,hi=8200)
    near.play('bdrum_muted_fff_1',t,.23,-19-i%2,2.8-i%3,p,.002,.19,lo=81,hi=640)
def pulse(t,p,gain=0):
    # A fictional electromagnetic discharge. Mechanical contact, ion snap and decay.
    q=rng.uniform(-.66,.66)
    near.play('snare3_rimshot_ff_1',t,.21,gain-8,q-3,p,.0005,.09,drive=2.3,lo=98)
    near.play('metal_hit14',t-.007,.27,gain-12,q+.9,p,.0008,.19,lo=110,hi=7000,drive=1.52)
    near.play('zap1',t,.33,gain-13,q-12,p,.0009,.23,lo=270,hi=7200)
    u=timebase(.29)
    thud=np.sin(2*np.pi*(71*u+3.8*(1-np.exp(-95*u))))*np.exp(-u*18)
    near.put(t,thud,gain-9,p,.0008,.11,drive=2.22)
    spark=filt(rng.normal(size=len(u)),330,11000)*np.exp(-55*u)
    near.put(t,spark,gain-9.4,p,.0003,.15,drive=2.33)
    distance.play('timpsnare_tenor_fff',t+.064,.65,gain-14,q-9,-p,.003,.46,hi=4000)
def burst(t,p,gain=0,slow=False):
    k=1.7 if slow else 1
    shift=-8 if slow else 0
    distance.play('bdrum3_fff_1',t,1.85,gain-7,-.5,.12*p,.001,1.05,drive=1.72)
    near.play('metal_hit10',t,1.48*k,gain-8,shift,p,.002,1.16,drive=2)
    near.play('glass_break2',t+.023,.66*k,gain-11,-6+shift,p,.001,.39,lo=130,hi=8600)
    distance.play('snare3_fff_1',t+.013,1.3*k,gain-7,-14+shift,p,.003,.8,drive=1.63)
    u=timebase(1.8*k)
    for j,(l,h,d,a) in enumerate([(36,182,3,-7),(125,1500,5,-7),(860,11400,10,-9)]):
        x=filt(rng.normal(size=len(u)),l,h)*np.exp(-u*d/k)
        near.put(t+.009*j,x,gain+a,p,.0011,.38,drive=2.3)
    for j in range(5):
        distance.play(rng.choice(['glass_break5','metal_hit1','snare3_click_1']),t+.09+j*.095*k,.43*k,gain-17-j,shift+rng.uniform(-8,3),rng.uniform(-.9,.9),.002,.23,lo=320)
def spark(t,p,gain=0):
    near.play('metal_hit1',t,.35,gain-14,4,p,.002,.18,lo=300,hi=8300)
    distance.play('glass_break5',t+.04,.55,gain-16,-4,p,.001,.37)
def lock(t):
    near.play('chain_grind',t,.41,-16,-6,-.18,.021,.12)
    near.play('metal_hit14',t+.166,.37,-14,-4,.27,.001,.26)
    near.play('snare3_click_1',t+.24,.23,-13,-4,-.09,.001,.12)
    near.play('zap8',t+.27,.81,-21,-11,.19,.012,.46)

sonar(.71,-19,-.32)
sonar(2.73,-18,.37)
jet(3.23,4.01,-11,(-.82,.78))
lock(6.84)
jet(9.16,2.44,-17,(.71,-.53))
jet(13.26,1.92,-19,(-.42,.36))
jet(15.01,2.89,-19,(.61,-.74))
machine.play('vibraring3',15.05,2.71,-21,-7,.2,.17,.43)
jet(19.01,2.2,-15,(-.73,.67))
sonar(23.53,-19,.14)

cuesfile=ROOT/'cues.json'
cues=json.loads(cuesfile.read_text(encoding='utf-8-sig'))
def world_sound(name,at,length,level,pan=0,rate=1,room=False):
    wave,fs=sf.read(ROOT.parent/'game'/'assets'/(name+'.wav'),always_2d=True)
    f=Fraction(RATE/(fs*rate)).limit_denominator(500)
    wave=signal.resample_poly(wave,f.numerator,f.denominator,axis=0)[:round(length*RATE)]
    if wave.shape[1]==1: wave=np.repeat(wave,2,axis=1)
    (distance if room else near).put(at,wave,level,pan,.001,min(.26,length*.34))

# Use the in-game warning sounds and the exact frame clock for events.
for e in cues.get('events',[]):
    t=e['frame']/30
    if e['type']=='lightning':
        distance.play('bdrum3_fff_1',t+.07,2.0,-14,-2.3,-.37,release=1.21)
        distance.play('timpsnare_tenor_fff',t+.104,1.52,-18,-19,.32,release=1.2,hi=2200)
        world_sound('blast',t+.16,1.7,-16 if t<20 else -21,.22,.53,True)
    elif e['type']=='hostile':
        side=.41 if e['frame']%2 else -.39
        world_sound('hostile',t,.73,-14,(side,-side),.71 if 15<t<18 else .93,True)
    elif e['type']=='shield':
        world_sound('hurt',t,.73,-13,0,.8)
        world_sound('impact',t,.36,-15,.21,.9,True)
    elif e['type']=='explosion':
        world_sound('blast',t,1.35,-10 if t>21 else -15,.12,.65 if 15<t<18 else .96,True)
for i,t in enumerate(cues['steps']): step(t,i)
for t,p,g in cues['fire']:
    pulse(t,p,g)
    world_sound('pulse',t,.45,g-15,p,.62 if 15<t<18 else 1.)
for t,p,g in cues['sparks']: spark(t,p,g)
for t,p,g in cues['bursts']: burst(t,p,g,15<=t<18)
near.room(.19,.75,.021,150,6800)
distance.room(.51,2.34,.055,95,5500)
machine.room(.3,1.62,.022,165,5300)
fx=Bus()
fx.track=near.track+distance.track+machine.track+amb.track
fx.gain([(0,.53),(.11,1),(14.99,1),(15.29,.78),(17.74,.71),(18,1),(21.77,1),(21.98,.6),(22,.88),(24.4,.86),(25.95,0)])
fx.track=filt(fx.track,28,17400)
stats(fx)
fx.write(OUT/'effects.wav')
