"""Offline Snake soundtrack synthesis and licensed field-recording edits.

Development only: Python 3.13, NumPy, SoundFile/libsndfile (Vorbis encoder).
Run from repository: .tools/python/python.exe tools/generate_audio.py
The game uses the checked-in OGG/WAV files and never imports Python.
Music/most SFX are original synthesis. Apple/register edits use bundled CC0
recordings; see tools/audio_sources/README.md. Never downloads at game runtime.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "godot/assets/audio"
SOURCES = ROOT / "tools/audio_sources"
PROVENANCE = "Music and most SFX: original Codex synthesis. Apple/Gold and Purchase/Upgrade: edited CC0 recordings by Anthousai and Tompalompa; see tools/audio_sources/README.md."
RATE = 22050
TAU = 2 * np.pi

# Each composition has its own key, tempo, motif and arrangement. A/B/bridge/
# finale use different instrumentation, rhythm density and melodic variants.
TRACKS = {
    "cyber": dict(title="Neon Circuit", bpm=112, bars=32, root=45, scale=[0,2,3,5,7,8,10], chords=[0,5,3,6], motif=[0,4,2,6,4,1,3,2], lead="synth", bass="saw", pad="pad", drum="electro"),
    "jungle": dict(title="Canopy After Rain", bpm=108, bars=32, root=50, scale=[0,2,3,5,7,9,10], chords=[0,3,1,4], motif=[0,2,4,6,5,2,1,4], lead="flute", bass="round", pad="air", drum="organic"),
    "space": dict(title="Orbit of Glass", bpm=84, bars=24, root=48, scale=[0,2,4,5,7,9,11], chords=[0,5,3,4], motif=[0,4,6,8,7,4,2,1], lead="bell", bass="round", pad="air", drum="ambient"),
    "retro": dict(title="Pocket Constellation", bpm=128, bars=36, root=48, scale=[0,2,4,5,7,9,11], chords=[0,4,5,3], motif=[0,2,4,7,6,4,5,2], lead="pulse", bass="triangle", pad="chip", drum="chip"),
    "volcano": dict(title="Obsidian Engine", bpm=132, bars=36, root=40, scale=[0,2,3,5,7,8,10], chords=[0,5,1,6], motif=[0,1,4,3,6,4,1,0], lead="brass", bass="saw", pad="dark", drum="heavy"),
    "underwater": dict(title="Luminous Current", bpm=96, bars=32, root=53, scale=[0,2,4,5,7,9,11], chords=[0,3,5,4], motif=[0,3,4,6,5,2,4,1], lead="soft_bell", bass="round", pad="water", drum="water"),
    "menu": dict(title="One More Spiral", bpm=112, bars=32, root=48, scale=[0,2,4,5,7,9,11], chords=[0,5,3,4], motif=[0,2,4,2,5,4,1,2], lead="soft_synth", bass="round", pad="pad", drum="electro"),
    "shop": dict(title="Quiet Exchange", bpm=104, bars=32, root=50, scale=[0,2,3,5,7,9,10], chords=[0,3,5,4], motif=[4,2,0,3,1,5,4,2], lead="marimba", bass="round", pad="water", drum="water"),
    "boss10": dict(title="Teeth of the Machine", bpm=140, bars=36, root=38, scale=[0,1,3,5,7,8,10], chords=[0,1,5,4], motif=[0,1,0,4,3,1,5,4], lead="metal", bass="saw", pad="dark", drum="industrial"),
    "boss20": dict(title="Three Crowns of Chaos", bpm=156, bars=40, root=43, scale=[0,2,3,5,7,8,11], chords=[0,5,3,4], motif=[0,4,6,7,5,4,2,6], lead="epic", bass="saw", pad="choir", drum="epic"),
}

SFX = ["apple", "apple_gold", "purchase", "upgrade", "shop_open", "reroll",
       "round_complete", "round_start", "death", "enemy_destroyed", "boss_spawn",
       "boss_destroyed", "shield", "portal", "sprint", "frost", "slow", "shock",
       "rewind", "phoenix", "predator", "double", "burrow", "apple_breeder",
       "fire_tail", "snake_king", "cosmic", "unstoppable", "black_hole",
       "ui_select", "ui_confirm", "luck", "magnet", "static_field", "time_thief"]


def midi(note: float) -> float:
    return 440 * 2 ** ((note-69)/12)


def env(n: int, attack=.008, release=.1, decay=.13, sustain=.65):
    t = np.arange(n, dtype=np.float64) / RATE
    a = np.minimum(t/max(.001, attack), 1)
    d = sustain + (1-sustain) * np.exp(-np.maximum(t-attack, 0)/max(.001, decay))
    r = np.minimum(np.maximum((n/RATE-t)/max(.001, release), 0), 1)
    return a*d*r*r


def tone(note: float, seconds: float, kind: str, velocity=1.0):
    n = max(8, round(seconds*RATE)); t = np.arange(n)/RATE; f = midi(note)
    phase = TAU*f*t
    if kind in ("pad", "water", "air", "dark", "choir"):
        x = np.sin(phase) + .25*np.sin(phase*1.002) + .20*np.sin(2*phase+.1)
        if kind == "choir": x += .15*np.sin(3*phase)*(.6+.4*np.sin(TAU*1.2*t))
        if kind == "dark": x += .1*np.sin(phase*.5)
        x *= env(n, .16, min(.5,seconds*.25), .4,.8)
    elif kind in ("bell", "soft_bell", "metal"):
        ratio = 2.76 if kind == "metal" else 2.01
        mod = (1.6 if kind == "metal" else .8)*np.exp(-t*5)
        x = np.sin(phase + mod*np.sin(phase*ratio)) * np.exp(-t*(3 if kind == "soft_bell" else 4))
        x *= env(n,.003,.1,.1,.7)
    elif kind == "flute":
        x = np.sin(phase+.009*np.sin(TAU*5*t)) + .12*np.sin(phase*2)
        x *= env(n,.04,.10,.18,.75)
    elif kind == "marimba":
        x = (np.sin(phase)+.28*np.sin(phase*3)*np.exp(-t*15))*np.exp(-t*6)
        x *= env(n,.003,.07,.1,.7)
    elif kind in ("pulse", "chip"):
        x = sum(np.sin(phase*h)/h for h in (1,3,5,7))*.7
        x *= env(n,.003,.035,.07,.6)
    elif kind == "triangle":
        x = np.arcsin(np.sin(phase))*.65*env(n,.006,.04,.08,.75)
    elif kind == "round":
        x = (np.sin(phase)+.18*np.sin(phase*2))*env(n,.008,.06,.15,.7)
    else:
        harmonics = 6 if kind in ("saw", "brass", "epic") else 3
        x = sum(np.sin(h*phase + .006*h*np.sin(TAU*5.1*t)) * np.exp(-t*h*1.1)/(h**1.25) for h in range(1,harmonics+1))
        if kind == "epic": x += .16*np.sin(phase*1.003)
        x *= env(n,.012,.075,.13,.65)
    return (x*velocity).astype(np.float32)


def add(buf, wave, seconds: float, gain=.1, pan=0.0):
    # Circular writes include the previous loop's reverb/instrument tails.
    index = round(seconds*RATE) % len(buf)
    left = math.sqrt((1-pan)/2)*gain; right = math.sqrt((1+pan)/2)*gain
    wave = wave[:len(buf)]
    end = min(len(wave),len(buf)-index)
    buf[index:index+end,0] += wave[:end]*left
    buf[index:index+end,1] += wave[:end]*right
    if end < len(wave):
        buf[:len(wave)-end,0] += wave[end:]*left
        buf[:len(wave)-end,1] += wave[end:]*right


def drum(kind: str, rng, strength=1.0):
    seconds = {"kick":.30,"snare":.20,"hat":.07,"tom":.23,"wood":.11,"metal":.25,"bubble":.16}[kind]
    n=round(seconds*RATE);t=np.arange(n)/RATE;noise=rng.uniform(-1,1,n)
    if kind == "kick":
        x=np.sin(TAU*(48*t+65*.025*(1-np.exp(-t/.025))))*np.exp(-t*18)
    elif kind == "snare":
        smooth=np.convolve(noise,np.ones(4)/4,mode="same")
        x=(.8*(noise-smooth)+.35*np.sin(TAU*185*t))*np.exp(-t*23)
    elif kind == "hat":
        x=(noise-np.roll(noise,1))*.35*np.exp(-t*55)
    elif kind == "tom": x=np.sin(TAU*(95*t+6*(1-np.exp(-t*20))))*np.exp(-t*18)
    elif kind == "wood": x=(np.sin(TAU*580*t)+.3*np.sin(TAU*843*t))*np.exp(-t*55)
    elif kind == "bubble": x=np.sin(TAU*(480*t+150*t*t))*np.exp(-t*28)
    else: x=(np.sin(TAU*1281*t)+np.sin(TAU*1733*t)+.4*noise)*np.exp(-t*22)*.4
    x *= np.minimum(t/.002,1)
    return (x*strength).astype(np.float32)


def degree(config, index):
    return config["root"] + config["scale"][index%7] + 12*(index//7)


def compose(name, config):
    seed=1000+list(TRACKS).index(name)*137
    rng=np.random.default_rng(seed)
    beat=60/config["bpm"]; bars=config["bars"];seconds=bars*4*beat
    buf=np.zeros((round(seconds*RATE),2),np.float32)
    style=config["drum"]
    for bar in range(bars):
        start=bar*4*beat
        section=min(3,bar*4//bars)
        bridge=section==2
        chord=config["chords"][(bar//2+ (1 if section==3 else 0))%4]
        # Four-note sustained harmony, evolving inversions and stereo voicing.
        for j,d in enumerate([0,2,4,6]):
            register=12 if j==0 else 24
            if style in ("heavy","industrial","epic"):register-=12
            add(buf,tone(degree(config,chord+d)+register,4.6*beat,config["pad"]),start,.035 if not bridge else .055,(j-1.5)*.35)
        # Nonidentical bass rhythms: syncopated verse, sustained bridge, driving finale.
        bass_steps=[0,1.5,2.5,3.5] if not bridge else [0,2.5]
        if style in ("heavy","industrial","epic"):bass_steps=[0,.5,1,1.5,2,2.75,3.5]
        for i,at in enumerate(bass_steps):
            n=degree(config,chord)+(12 if i==len(bass_steps)-1 and bar%4==3 else 0)
            add(buf,tone(n,.48*beat if len(bass_steps)>4 else .8*beat,config["bass"]),start+at*beat,.14,0)
        # Distinct melodic motifs; call/response and up/down answers every phrase.
        slots=[0,.75,1.5,2,2.75,3.5] if style not in ("ambient","water") else [0,1.5,2.5]
        if bridge:slots=[.5,2.5]
        for i,at in enumerate(slots):
            motif_index=(bar*3+i+(4 if section==1 else 0))%len(config["motif"])
            d=config["motif"][motif_index]
            if bar%4==3 and i==len(slots)-1:d=chord+2
            if section==3 and i%2:d+=2
            note=degree(config,d)+24+(12 if section==3 and bar%4==2 else 0)
            duration=(1.5 if style in ("ambient","water") else .55)*beat
            add(buf,tone(note,duration,config["lead"]),start+at*beat,.085 if not bridge else .065,.2*math.sin(bar+i))
        # An answering arpeggio enters after the first phrase; rests preserve space.
        if section in (1,3) or style=="ambient":
            for i in range(8):
                if (bar+i)%5==0:continue
                n=degree(config,chord+[0,2,4,6,4,2,0,2][i])+24
                add(buf,tone(n,.38*beat,"soft_bell" if style!="chip" else "pulse"),start+i*.5*beat,.027,(-1 if i%2 else 1)*.55)
        if style=="ambient":
            if bar%2==0:add(buf,drum("bubble",rng),start,.035,-.45)
            continue
        if style in ("organic","water"):
            for i,at in enumerate([0,.75,1.5,2,2.75,3.5]):
                add(buf,drum("tom" if i%3==0 else ("wood" if style=="organic" else "bubble"),rng),start+at*beat,.095 if not bridge else .045,(-.45 if i%2 else .45))
            if style=="organic" and bar%4==3:
                for at in [3,3.25,3.5,3.75]:add(buf,drum("wood",rng),start+at*beat,.07,.35)
        else:
            kicks=[0,2] if style not in ("heavy","industrial","epic") else [0,.75,2,2.5]
            if bridge:kicks=[0]
            for at in kicks:add(buf,drum("kick",rng),start+at*beat,.30)
            for at in ([1,3] if not bridge else [3]):add(buf,drum("snare",rng),start+at*beat,.105)
            for i in range(8):
                if bridge and i%2:continue
                add(buf,drum("hat",rng),start+(i*.5+.25)*beat,.045 if i%2 else .033,(-.4 if i%2 else .4))
            if style in ("industrial","epic"):
                for at in [.5,2.75]:add(buf,drum("metal",rng),start+at*beat,.065,.55)
            if bar%4==3 and not bridge:
                for i,at in enumerate([3,3.25,3.5,3.75]):add(buf,drum("tom",rng),start+at*beat,.10,i*.25-.4)
        # Procedural environmental colours, never downloaded field recordings.
        if style=="organic" and bar%4==0:
            chirp=tone(degree(config,11)+24,.22,"flute")
            add(buf,chirp,start+3.2*beat,.035,-.65)
    dry=buf.copy()
    for delay,gain in [(.375*beat,.13),(.75*beat,.08),(1.5*beat,.045)]:
        buf+=np.roll(dry,round(delay*RATE),axis=0)[:,::-1]*gain
    # Gentle saturation, then fixed headroom (SFX occupy the foreground).
    buf=np.tanh(buf*1.2)
    buf*=.58/max(float(np.max(np.abs(buf))),1e-6)
    # Join endpoints without silence or changing the musical bar length. The
    # tiny 8ms correction also removes residual non-periodic oscillator phases.
    seam=round(.008*RATE);boundary=(buf[0]+buf[-1])*.5
    weight=(.5+.5*np.cos(np.linspace(0,np.pi,seam)))[:,None]
    buf[:seam]+=(boundary-buf[0])*weight
    buf[-seam:]+=(boundary-buf[-1])*weight[::-1]
    return buf,dict(seed=seed,bpm=config["bpm"],bars=bars,beats_per_bar=4,
                    title=config["title"],sections="A / B / bridge / finale",loop=True)


def sweep(start,end,seconds,kind="sine",seed=1):
    n=round(seconds*RATE);t=np.arange(n)/RATE
    freq=np.geomspace(max(start,10),max(end,10),n)
    phase=TAU*np.cumsum(freq)/RATE
    x=np.sin(phase)
    if kind=="fm":x=np.sin(phase+2*np.sin(phase*2.14)*np.exp(-t*5))
    if kind=="noise":
        noise=np.random.default_rng(seed).uniform(-1,1,n)
        x=.5*x+.5*np.convolve(noise,np.ones(5)/5,mode="same")
    return (x*env(n,.003,min(.2,seconds*.4),.15,.5)).astype(np.float32)


def recorded_slice(filename, start, seconds, low_cut=120):
    """Crop actual recorded material, remove rumble and resample offline."""
    data, sr = sf.read(SOURCES/filename, dtype="float32", always_2d=True)
    clip = data[round(start*sr):round((start+seconds)*sr)]
    assert len(clip) == round(seconds*sr)
    clip -= clip.mean(axis=0)
    # Smooth frequency-domain high-pass; no generated noise is mixed in.
    size = 1 << (len(clip)*2-1).bit_length()
    frequencies = np.fft.rfftfreq(size,1/sr)
    curve = 1/np.sqrt(1+(low_cut/np.maximum(frequencies,1))**4)
    curve[0] = 0
    clip = np.fft.irfft(np.fft.rfft(clip,n=size,axis=0)*curve[:,None],n=size,axis=0)[:len(clip)]
    # Windowed-sinc antialias filtering before reducing to the game's rate.
    indices = np.arange(129)-64
    cutoff = min(RATE*.42,sr*.42)/sr
    kernel = 2*cutoff*np.sinc(2*cutoff*indices)*np.blackman(129)
    kernel /= kernel.sum()
    clip = np.column_stack([np.convolve(clip[:,c],kernel,mode="same") for c in range(2)])
    positions = np.arange(round(seconds*RATE))*sr/RATE
    clip = np.column_stack([np.interp(positions,np.arange(len(clip)),clip[:,c]) for c in range(2)])
    attack = round(.001*RATE); release = round(.012*RATE)
    clip[:attack] *= np.linspace(0,1,attack)[:,None]
    clip[-release:] *= np.linspace(1,0,release)[:,None]
    return clip.astype(np.float32)


def apple_crunch(golden=False):
    # Actual bite, including the initial dry fracture and short juicy tail.
    bite = recorded_slice("anthousai_398756_apple_bite.mp3",1.215,.24,150)
    bite *= .62/max(float(np.max(np.abs(bite))),1e-6)
    if not golden: return bite
    buf = np.zeros((round(.27*RATE),2),np.float32)
    buf[:len(bite)] = bite
    shimmer = tone(88,.14,"soft_bell")
    at=round(.09*RATE); count=min(len(shimmer),len(buf)-at)
    buf[at:at+count] += shimmer[:count,None]*.022
    return buf


def cash_register():
    # Actual vintage bell/crank followed by a separately cropped mechanism hit.
    bell = recorded_slice("tompalompa_475915_vintage_register.mp3",3.94,.46,100)
    clack = recorded_slice("tompalompa_475915_vintage_register.mp3",2.51,.20,100)
    bell *= .62/max(float(np.max(np.abs(bell))),1e-6)
    clack *= .57/max(float(np.max(np.abs(clack))),1e-6)
    buf = np.zeros((round(.68*RATE),2),np.float32)
    buf[:len(bell)] += bell
    at=round(.46*RATE); buf[at:at+len(clack)] += clack
    return buf


def recorded_metadata(name):
    if name in ("apple","apple_gold"):
        return {"source_author":"Anthousai","source_url":"https://freesound.org/people/Anthousai/sounds/398756/","license":"CC0-1.0","source_file":"tools/audio_sources/anthousai_398756_apple_bite.mp3","edit":"1.215s crop; 0.24s bite; 150Hz highpass; resample; gain/fades; gold adds quiet original shimmer"}
    if name in ("purchase","upgrade"):
        return {"source_author":"Tompalompa","source_url":"https://freesound.org/people/Tompalompa/sounds/475915/","license":"CC0-1.0","source_file":"tools/audio_sources/tompalompa_475915_vintage_register.mp3","edit":"3.94s bell 0.46s; 2.51s mechanism 0.20s placed at0.46s; highpass/resample/gain/fades"}
    return {}


def game_over_sound():
    duration=1.62; n=round(duration*RATE); t=np.arange(n)/RATE
    rng=np.random.default_rng(77131)
    freq=640*np.exp(-t*3.9)+36
    phase=TAU*np.cumsum(freq)/RATE
    falling=(np.sin(phase)+.32*np.sin(2*phase)+.13*np.sin(3*phase))
    falling+=.30*np.sin(phase*.840896)  # Dark arcade interval, descending too.
    falling *= (1-np.exp(-t/.008))*np.exp(-t*2.7)
    hit_time=np.maximum(0,t-.78)
    impact_phase=TAU*(36*hit_time+38*.075*(1-np.exp(-hit_time/.075)))
    impact=np.sin(impact_phase)*np.exp(-hit_time*4.5)*(t>=.78)
    impact *= np.minimum(hit_time/.005,1)
    grit=np.convolve(rng.normal(0,1,n),np.ones(8)/8,mode="same")
    grit*=np.exp(-t*30)*.12
    mono=np.tanh(falling*.65+impact*1.15+grit)
    return finish_effect(np.column_stack([mono,mono]).astype(np.float32))


def finish_effect(buf):
    buf*=.72/max(float(np.max(np.abs(buf))),1e-6)
    fade=min(220,len(buf)//4)
    # Very short front ramp preserves a bite's sharp attack without a click.
    attack=min(round(.001*RATE),fade)
    buf[:attack]*=np.linspace(0,1,attack)[:,None]
    buf[-fade:]*=np.linspace(1,0,fade)[:,None]
    return buf


def effect(name,index):
    if name in ("apple","apple_gold"): return apple_crunch(name=="apple_gold")
    if name in ("purchase","upgrade"): return cash_register()
    if name=="death": return game_over_sound()
    rng=np.random.default_rng(9000+index)
    duration=.65
    parts=[]
    if name=="ui_select":
        duration=.06
        parts=[(0,sweep(1050,310,duration),.6,0)]
    elif name in ("round_complete","ui_confirm","luck","apple_breeder","snake_king","phoenix"):
        notes={"round_complete":[67,72,76,79],"ui_confirm":[72,79],"luck":[74,78,81,86],"apple_breeder":[64,69,73],"snake_king":[55,62,67,74],"phoenix":[48,55,60,67,72,79]}[name]
        spacing=.045 if name!="phoenix" else .085
        duration=.35+spacing*len(notes)
        for i,n in enumerate(notes):parts.append((i*spacing,tone(n,.34,"soft_bell" if name!="upgrade" else "synth"),.4,(i/max(1,len(notes)-1)-.5)*.6))
    elif name in ("enemy_destroyed","boss_destroyed","burrow","fire_tail","predator"):
        duration={"enemy_destroyed":.28,"boss_destroyed":1.3,"burrow":.28,"fire_tail":.22,"predator":.55}[name]
        parts=[(0,sweep(220,22,duration,"noise",index),.75,0)]
        if name=="boss_destroyed":
            for at in [.08,.24,.47]:parts.append((at,drum("metal",rng),.3,at-.3))
    elif name in ("cosmic","black_hole","unstoppable","boss_spawn"):
        duration=.95 if name!="boss_spawn" else 1.1
        start,end={"cosmic":(140,820),"black_hole":(190,28),"unstoppable":(55,280),"boss_spawn":(70,48)}[name]
        parts=[(0,sweep(start,end,duration,"fm",index),.65,-.15),(0,tone(36 if name!="cosmic" else 60,duration,"dark"),.3,.15)]
    elif name=="reroll":
        duration=.56
        for i in range(7):parts.append((i*.055,drum("wood",rng),.25+i*.04,math.sin(i)*.5))
        parts.append((.15,sweep(300,1150,.4,"fm"),.32,0))
    elif name in ("shield","shock","static_field","frost"):
        duration={"shield":.35,"shock":.5,"static_field":.28,"frost":.65}[name]
        parts=[(0,sweep(1300 if name=="frost" else 620,240,duration,"noise",index),.55,0)]
        if name=="frost":parts.extend((i*.06,tone(91+i*2,.22,"bell"),.16,i*.2-.3) for i in range(4))
    else:
        # Portal, sprint, time and summon sounds each have distinct gestures.
        start,end,duration={"shop_open":(240,800,.55),"round_start":(220,660,.28),"portal":(180,1800,.44),"sprint":(120,900,.25),"slow":(950,130,.7),"rewind":(160,950,.65),"double":(700,360,.7),"magnet":(220,730,.4),"time_thief":(880,110,.5)}[name]
        parts=[(0,sweep(start,end,duration,"fm",index),.6,0)]
        if name=="rewind":parts=[(0,parts[0][1][::-1].copy(),.6,0)]
    buf=np.zeros((round(duration*RATE),2),np.float32)
    for at,wave,gain,pan in parts:
        # Unlike looping music, effects trim tails rather than wrap around.
        pos=round(at*RATE);wave=wave[:len(buf)-pos]
        if len(wave):
            buf[pos:pos+len(wave),0]+=wave*gain*math.sqrt((1-pan)/2)
            buf[pos:pos+len(wave),1]+=wave*gain*math.sqrt((1+pan)/2)
    buf*=.72/max(float(np.max(np.abs(buf))),1e-6)
    fade=min(220,len(buf)//4);buf[:fade]*=np.linspace(0,1,fade)[:,None];buf[-fade:]*=np.linspace(1,0,fade)[:,None]
    return buf


def describe(path,data,extra):
    decoded,sr=sf.read(path,dtype="float32",always_2d=True)
    return dict(file=path.relative_to(OUT).as_posix(),format=sf.info(path).format,
                sample_rate=sr,channels=decoded.shape[1],frames=len(decoded),
                seconds=round(len(decoded)/sr,6),bytes=path.stat().st_size,
                peak=round(float(np.max(np.abs(decoded))),6),
                rms=round(float(np.sqrt(np.mean(decoded**2))),6),
                loop_boundary_step=round(float(np.max(np.abs(decoded[0]-decoded[-1]))),6),
                sha256=hashlib.sha256(path.read_bytes()).hexdigest(),**extra)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify",action="store_true",help="Verify existing assets without rewriting them")
    parser.add_argument("--sfx-only",nargs="+",choices=SFX,help="Replace selected effects and their manifest entries only")
    args=parser.parse_args()
    if args.verify:
        manifest=json.loads((OUT/"manifest.json").read_text(encoding="utf8"))
        for item in manifest["assets"]:
            path=OUT/item["file"];data,sr=sf.read(path,always_2d=True)
            assert hashlib.sha256(path.read_bytes()).hexdigest()==item["sha256"],path
            assert sr==RATE and data.shape[1]==2 and np.all(np.isfinite(data)),path
            assert float(np.max(np.abs(data)))<.95 and float(np.sqrt(np.mean(data**2)))>.005,path
            if item["type"]=="music":assert len(data)/sr>=60 and item["loop"],path
        print(f"AUDIO VERIFY PASS: {len(manifest['assets'])} real stereo assets; 10 tracks >=60s; finite non-silent samples and headroom.")
        return
    if args.sfx_only:
        manifest=json.loads((OUT/"manifest.json").read_text(encoding="utf8"))
        for name in args.sfx_only:
            data=effect(name,SFX.index(name));path=OUT/"sfx"/(name+".wav")
            sf.write(path,data,RATE,subtype="PCM_16")
            item=describe(path,data,dict(id=name,type="sfx",loop=False,**recorded_metadata(name)))
            index=next(i for i,a in enumerate(manifest["assets"]) if a["file"]==item["file"])
            manifest["assets"][index]=item
            print(name,item["seconds"],flush=True)
        manifest["provenance"]=PROVENANCE
        (OUT/"manifest.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+"\n",encoding="utf8")
        return
    (OUT/"music").mkdir(parents=True,exist_ok=True);(OUT/"sfx").mkdir(exist_ok=True)
    assets=[]
    for name,config in TRACKS.items():
        data,extra=compose(name,config);path=OUT/"music"/(name+".ogg")
        # Small encoder writes avoid libsndfile/Vorbis stack exhaustion on
        # Windows when one multi-minute float buffer is submitted at once.
        with sf.SoundFile(path,"w",RATE,channels=2,format="OGG",subtype="VORBIS") as stream:
            for offset in range(0,len(data),4096):stream.write(data[offset:offset+4096])
        assets.append(describe(path,data,dict(id=name,type="music",**extra)))
        print(name,assets[-1]["seconds"],path.stat().st_size,flush=True)
    for index,name in enumerate(SFX):
        data=effect(name,index);path=OUT/"sfx"/(name+".wav")
        sf.write(path,data,RATE,subtype="PCM_16")
        assets.append(describe(path,data,dict(id=name,type="sfx",loop=False,**recorded_metadata(name))))
    manifest=dict(version=1,generator="tools/generate_audio.py",sample_rate=RATE,
                  provenance=PROVENANCE,
                  assets=assets)
    (OUT/"manifest.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+"\n",encoding="utf8")
    print(f"Generated {len(assets)} assets, {sum(a['bytes'] for a in assets)/1024/1024:.2f} MiB.")


if __name__=="__main__":main()
