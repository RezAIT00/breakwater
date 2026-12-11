"""Fetch individually selected CC0 acoustic recordings for the BREAKWATER sampler."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json, subprocess, urllib.parse
D = Path(__file__).resolve().parents[1] / 'samples'
D.mkdir(exist_ok=True)
REPO = 'https://raw.githubusercontent.com/sgossner/VSCO-2-CE/master/'

def get(url,path):
    if not path.exists():
        subprocess.run(['curl.exe','-fsSL','--retry','3',url,'-o',str(path)],check=True)

get('https://api.github.com/repos/sgossner/VSCO-2-CE/git/trees/master?recursive=1',D/'vsco.json')
get(REPO+'LICENSE',D/'LICENSE')
get(REPO+'README.md',D/'VSCO-README.md')
files = json.loads((D / 'vsco.json').read_text())['tree']
bank = {
    'Brass/Tuba/sus': 'Tuba3_sus_A#0_v3_rr1_Mid Tuba3_sus_D#1_v3_rr1_Mid Tuba3_sus_F1_v3_rr1_Mid',
    'Brass/Tenor Trombone/sus': 'tenortbn_sus_D#1_v3_1 tenortbn_sus_D2_v3_1 tenortbn_sus_A#1_v3_1',
    'Brass/F Horn/sus': 'MOHorn_sus_A2_v3_1 MOHorn_sus_D2_v4_1 MOHorn_sus_F2_v3_1 MOHorn_sus_C3_v3_1',
    'Strings/Cello Section/spic': ' '.join('spic_'+k+'_v2_RR'+str(i) for k in ('C1','E1','G1','B1','D2','A2','C3') for i in (1,2)),
    'Strings/Cello Section/susvib': 'susvib_A2_v3_1 susvib_C1_v3_1 susvib_E1_v3_1 susvib_D2_v3_1',
    'Strings/Cello Section/trem':'trem_D2_v2_1 trem_G1_v2_1',
    'Strings/Solo Contrabass/SusNV':'BKCtbss_SusNV_E0_v3_rr1 BKCtbss_SusNV_D1_v3_rr1',
    'Strings/Violin Section/Trem': 'VlnEns_Trem_D3_v2 VlnEns_Trem_A3_v2 VlnEns_Trem_G4_v2',
    'Strings/Violin Section/susVib': 'VlnEns_susVib_A3_v2 VlnEns_susVib_D3_v2 VlnEns_susVib_C4_v2',
    'VSCO 1 Percussion/drums/bass':'bdrum3_fff_1 bdrum_fff_1 bdrum_fff_2 bdrum_muted_fff_1 bdrum_roll1',
    'VSCO 1 Percussion/drums/other/ethnic/giant/mallet':'EthnicLargeMallet_hit_ff_1 EthnicLargeMallet_hit_ff_2',
    'VSCO 1 Percussion/drums/snare/drum3_marching': 'snare3_fff_1 snare3_rimshot_ff_1 snare3_click_1',
    'VSCO 1 Percussion/drums/tenor/tenor_lower':'tenor_fff_1 tenor_fff_2 tenor_fff_3',
    'VSCO 1 Percussion/varMetal/Cymbals/susp':'susp_FX_scrape_1 susp_hit_softmall_ff susp_hit_metal_2_fff susp_hit_softmall_roll2_cresc',
    'VSCO 1 Percussion/varMetal/Gong':'gong_hit_ff gong_scrape_2 gong_smack_low_1',
    'VSCO 1 Percussion/varMetal/various':'brake_fff brake_mf_1 bell_tree_metalscrape1',
    'Miscellania Raw/Misc 1':'alien1_ff brick_scrape2 chain_grind glass_break2 glass_break5 metal_hit1 metal_hit5 metal_hit10 metal_hit14 timpsnare_tenor_fff vibraring3 zap1 zap8 cymbgong_weird',
}
def grab(item):
    cat,name=item
    path=cat+'/'+name+'.wav'
    rec=next((f for f in files if f['path']==path),None)
    if not rec:
        print('Missing',path)
        return
    out = D/(name+'.wav')
    get(REPO + urllib.parse.quote(path),out)
    assert out.stat().st_size == rec['size'],path
with ThreadPoolExecutor(8) as pool:
    list(pool.map(grab, [(cat,n) for cat,ns in bank.items() for n in ns.split()]))
print(len(list(D.glob('*.wav'))),'acoustic samples in',D)
for field in ('storm_3_siren.ogg','amb_rain_loop_1.ogg',
              'wave_01_cc0-18363__jasinski__alkaibeach.flac',
              'wave_02_cc0-18363__jasinski__alkaibeach.flac'):
    get('https://opengameart.org/sites/default/files/'+field, D/field)
