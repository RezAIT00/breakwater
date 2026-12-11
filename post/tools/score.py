"""BREAKWATER • Undertow. 120 bpm, D pedal, written for the 780-frame cut."""
from mixer import *

orch=Bus()
perc=Bus()
air=Bus()
def note(name, t, length, dbs, pitch, pan=0, a=.09, r=.3, start=0, **kw):
    orch.play(name,t,length,dbs,pitch,pan,a,r,offset=start,**kw)

def call(t,shift,duration,gain,weight=1):
    # Low brass in two octaves, with the bell and mouth noise kept on the sides.
    for name,move,pan,delta,q in [
         ('Tuba3_sus_D#1_v3_rr1_Mid',-1, .13,0,0),
         ('Tuba3_sus_A#0_v3_rr1_Mid',-8.03,-.06,-1,.007),
         ('tenortbn_sus_D#1_v3_1',-1.06,-.49,-5,.021),
         ('tenortbn_sus_D2_v3_1',.02,.48,-7,.032),
         ('MOHorn_sus_D2_v4_1',.04,-.22,-7,.009)]:
        note(name,t+q,duration,gain+delta,move+shift,pan,.032,min(duration*.54,.66),.16,drive=weight,hi=3900)
    perc.play('bdrum3_fff_1',t,2.2,gain+1,-1,0,release=1.1,drive=1.5)
def drum(t,gain,big=False,n=0):
    perc.play('EthnicLargeMallet_hit_ff_'+str(1+n%2),t,.77,gain,-7+.23*(n%3),-.13,release=.25,drive=1.8)
    perc.play('tenor_fff_'+str(1+n%3),t+.009,.73,gain-3.2,-5.2,.31,release=.32,drive=1.8)
    if big:
        perc.play('bdrum_fff_'+str(1+n%2),t-.005,1.25,gain-.1,.5,0,release=.63,drive=1.6)
        perc.play('snare3_fff_1',t+.014,.95,gain-3,-8,-.29,release=.4,drive=1.4)
    else:
        perc.play('bdrum_muted_fff_1',t,.63,gain-2,-9,0,release=.28)
def swell(end,dur,gain,pan):
    air.play('susp_hit_softmall_ff',end-dur,dur,gain,-7,pan,.35,.05,rev=True,lo=350,hi=9200,shape=[(0,.03),(.67*dur,.38),(dur,1)])
    air.play('bdrum3_fff_1',end-dur,dur,gain+4,0,0,.22,.019,rev=True)
    air.play('chain_grind',end-.49,.48,gain-8,-5,-pan,.2,.04,rev=True)

# The station. A one-note bass, a distant minor-second rub, then a foghorn answering it.
note('BKCtbss_SusNV_E0_v3_rr1',0,6.89,-15,-2,0,.24,.84,1.0,drive=1.4)
note('susvib_D2_v3_1',0,4.41,-25,-.04,.3,.7,1.2,.65)
note('VlnEns_Trem_A3_v2',.3,3.7,-30,0,-.44,1.7,.54)
note('VlnEns_Trem_G4_v2',1.15,2.87,-33,-.93,.38,2.15,.19)
perc.play('gong_hit_ff',0,6,-18,-11,.22,release=2)
perc.play('metal_hit10',.02,2.4,-19,-4,-.35,release=.9)
call(.47,0,2.58,-15,.84)
swell(4,1.58,-21,.45)

# Reveal. Turning the machine's two metal sounds into a measured ostinato.
call(4,1,1.64,-13,1.65)
note('trem_D2_v2_1',4,3,-22,1,.24,.16,.58)
note('VlnEns_susVib_A3_v2',4,2.9,-24,1,-.33,.24,.45)
for i in range(6):
    t=4+.5*i
    perc.play('snare3_click_1',t,.25,-23+.82*i,(-6 if i%2 else -13),.31*(-1)**i,release=.1)
    if i%2==0:
        drum(t,-15+i*.46,False,i)
        air.play('brake_mf_1',t,1,-24,-15.3,.62,release=.68)
    if i>2: drum(t+.25,-23+i*.6,False,i)
swell(7,1.3,-18,-.34)

# First person. Divisi celli play a 3-3-2 rhythmic cell over moving bass.
for bar,root in enumerate([0,-2,-4,-5,0,1]):
    t=[7,9,11,13,18,20][bar]
    note('BKCtbss_SusNV_E0_v3_rr1',t,2.07,-14,-2+root,0,.07,.21,.31,drive=1.64)
    note('susvib_C1_v3_1',t,2,-18,root+2,-.18,.14,.22,.14)
    if bar>=2:
        call(t,root,1.39,-16 if bar<4 else -14,1.48)
    melody=[0,0,7,12,0,7,12,13 if bar%2 else 12]
    if bar==5: melody=[0,7,12,0,7,12,0,0]
    for j,v in enumerate(melody):
        if bar==5 and j>=6: continue
        pos=t+.25*j
        acc=j in [0,3,6]
        off=root+v
        p,nm=min([(0,'C1'),(4,'E1'),(7,'G1'),(11,'B1'),(14,'D2'),(21,'A2'),(24,'C3')],key=lambda x: abs(x[0]-(off+2)))
        label='spic_'+nm+'_v2_RR'+str(1+((bar+j)%2))
        note(label,pos-.018,.51,-15.5 if acc else -20,(off+2)-p,-.27,.005,.25,drive=1.17)
        note(label,pos-.009,.45,-21 if acc else -25,(off+2)-p+.045,.56,.008,.21,.009)
        if acc or j==4 or (bar>1 and j==7):
            drum(pos,(-14 if acc else -18.8)+(1 if bar>1 else 0),j==0 or (j==4 and bar>1),j+bar)
        if bar>=2:
            perc.play('snare3_rimshot_ff_1',pos+.126,.21,-23+(3 if acc else 0),-7+j%3,-.36+.13*j,release=.103)
    if bar in (0,2,4): air.play('susp_hit_softmall_ff',t,2,-19,-6,-.4,release=1.2)
for t,p in [(7,0),(9,-2),(11,-4),(13,-5),(18,0),(20,1)]:
    note('VlnEns_Trem_D3_v2',t,1.95,-24 if t<11 else -21,p,.47,.32,.33,.14)
    note('MOHorn_sus_A2_v3_1',t,1.79,-20 if t<11 else -16,p,-.4,.13,.54,.2)
    note('VlnEns_susVib_A3_v2',t,1.91,-26 if t<11 else -22,p,-.24,.22,.3,.46)
for end in [11,15]: swell(end,1.24,-19,.33)

# Suspended time. The percussion falls away. Strings hold D5 against Eb5.
air.play('gong_smack_low_1',15,2.4,-17,-13.5,-.19,release=1.1)
note('VlnEns_susVib_C4_v2',15,2.86,-24,2,-.54,.2,.46,1.13)
note('VlnEns_Trem_G4_v2',15.11,2.79,-25,-4,.54,1.55,.19)
note('BKCtbss_SusNV_D1_v3_rr1',15,2.67,-18,-12,0,.34,.36,.7)
air.play('gong_scrape_2',15.32,2.57,-23,-8,(.6,-.43),.77,.26,rev=True)
swell(18,1.9,-15,-.2)
for i in range(6): drum(17+.125*i,-25+i*1.75,False,i)

# Climax, a brief vacuum, then the final D power chord.
for i in range(11):
    t=20+.125*i
    perc.play('timpsnare_tenor_fff',t,.48,-24+i*.71,-10+i*.46,(-1)**i*.35,release=.28)
note('VlnEns_Trem_G4_v2',18.08,3.45,-22,2,.31,1.36,.32)
air.play('susp_hit_softmall_roll2_cresc',18.1,3.55,-20,-3,-.46,1.46,.12,.87)
for b in [orch,perc,air]: b.gain([(0,1),(14.99,1),(15.18,.82),(17.4,1),(21.46,1),(21.66,.03),(21.98,.03),(22,1)])
swell(22,.5,-20,.27)
call(22,0,2.7,-11,1.7)
drum(22,-10,True)
note('susvib_A2_v3_1',22,3.25,-18,-.02,.16,.1,1.4)
note('VlnEns_susVib_D3_v2',22,3.43,-21,0,-.44,.1,1.72)
note('VlnEns_susVib_A3_v2',22,3.65,-25,0,.44,.17,2.1)
air.play('gong_hit_ff',22,3.92,-14,-7,.23,release=2.4)
air.play('metal_hit14',22,2.3,-14,-7,-.31,release=1.34,drive=1.82)
air.play('susp_hit_metal_2_fff',22,3.9,-19,-6,-.61,release=2.5)
orch.room(.3,2.63)
perc.room(.21,1.8,.018)
air.room(.28,3,.027)
mix=Bus()
mix.track=orch.track+perc.track+air.track
mix.gain([(0,.8),(.09,1),(21.86,1),(21.99,.85),(22.37,.92),(24.8,.88),(25.95,0)])
mix.track=filt(mix.track,27,16800)
stats(mix)
mix.write(OUT/'score.wav')
