## Sons provisórios do Scary Boys, sintetizados (sem nada baixado da internet).
import numpy as np, subprocess, os, sys
SR=44100
out=sys.argv[1]; os.makedirs(out+'/sons',exist_ok=True); os.makedirs(out+'/musica',exist_ok=True)
rng=np.random.default_rng(3)
def t(d): return np.arange(int(SR*d))/SR
def env(n,a=0.005,r=None,curve=3.0):
    x=np.linspace(0,1,n); e=np.minimum(1,x*len(x)/SR/max(a,1e-4))
    return e*(1-x)**curve
def noise(d): return rng.uniform(-1,1,int(SR*d))
def lp(x,k):  # passa-baixa simples
    y=np.copy(x)
    for i in range(1,len(y)): y[i]=y[i-1]+k*(x[i]-y[i-1])
    return y
def lpf(x,cut):
    # passa-baixa rápido via FFT
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); X[f>cut]*=0; return np.fft.irfft(X,len(x))
def hpf(x,cut):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); X[f<cut]*=0; return np.fft.irfft(X,len(x))
def sweep(f0,f1,d,shape='sin'):
    tt=t(d); f=np.geomspace(f0,f1,len(tt)); ph=2*np.pi*np.cumsum(f)/SR
    return np.sin(ph) if shape=='sin' else np.sign(np.sin(ph))*0.6
def tone(f,d,shape='sin'):
    tt=t(d)
    if shape=='sq': return np.sign(np.sin(2*np.pi*f*tt))*0.5
    if shape=='tri': return 2*np.abs(2*((f*tt)%1)-1)-1
    return np.sin(2*np.pi*f*tt)
def mix(*xs):
    n=max(len(x) for x in xs); y=np.zeros(n)
    for x in xs: y[:len(x)]+=x
    return y
def at(x,delay):
    return np.concatenate([np.zeros(int(SR*delay)),x])
def save(name,x,folder='sons',vol=0.8):
    x=x/ (np.max(np.abs(x))+1e-9)*vol
    raw=(x*32767).astype(np.int16).tobytes()
    path=f'{out}/{folder}/{name}.ogg'
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','4',path],input=raw,check=True)

# --- golpes ---
n=noise(0.18); save('golpe', hpf(n,900)*env(len(n),0.03,curve=2)*np.linspace(0.3,1,len(n)), vol=0.5)
n=noise(0.12); save('acerto', mix(lpf(n,1800)*env(len(n),0.001,curve=4), tone(110,0.12)*env(int(SR*0.12),0.001,curve=5)*0.8), vol=0.7)
save('dano_jogador', mix(sweep(300,120,0.22)*env(int(SR*.22),0.002,curve=2), lpf(noise(0.15),900)*env(int(SR*.15),0.001,curve=3)*0.6), vol=0.7)
n=noise(0.35); save('monstro_morte', mix(lpf(n,1200)*env(len(n),0.002,curve=3), sweep(220,60,0.35)*env(int(SR*.35),0.001,curve=2)*0.7), vol=0.7)
n=noise(0.25); save('rolar', hpf(lpf(n,3000),500)*np.sin(np.linspace(0,np.pi,len(n)))**2, vol=0.4)
# --- comida e itens ---
c=mix(*[at(lpf(noise(0.05),2500)*env(int(SR*.05),0.001,curve=2),k*0.09) for k in range(3)]); save('comida',c,vol=0.6)
save('cura', mix(*[at(tone(f,0.25)*env(int(SR*.25),0.005,curve=2),i*0.07) for i,f in enumerate([523,659,784,1046])]), vol=0.5)
save('subir_nivel', mix(*[at((tone(f,0.3,'tri')*0.6+tone(f*2,0.3)*0.3)*env(int(SR*.3),0.005,curve=1.5),i*0.1) for i,f in enumerate([392,523,659,784,1046])]), vol=0.6)
save('item', mix(*[at(tone(f,0.18)*env(int(SR*.18),0.002,curve=2),i*0.05) for i,f in enumerate([1318,1568,2093,2637])]), vol=0.45)
save('bau_abrir', mix(lpf(noise(0.2),700)*env(int(SR*.2),0.01,curve=2)*0.8, at(mix(*[at(tone(f,0.3)*env(int(SR*.3),0.004,curve=2),i*0.06) for i,f in enumerate([784,988,1175,1568])]),0.15)), vol=0.55)
# --- poderes ---
save('barrigada', mix(lpf(noise(0.3),600)*np.sin(np.linspace(0,np.pi,int(SR*.3))), at(tone(70,0.2)*env(int(SR*.2),0.001,curve=3),0.25)), vol=0.7)
boom=mix(lpf(noise(0.9),300)*env(int(SR*.9),0.002,curve=2.5), sweep(90,35,0.9)*env(int(SR*.9),0.001,curve=2)*1.2)
save('rodizio_tremor', boom, vol=0.9)
save('tatame_queda', mix(lpf(noise(0.4),450)*env(int(SR*.4),0.002,curve=3), sweep(120,45,0.4)*env(int(SR*.4),0.001,curve=2)), vol=0.8)
save('tatame_raspagem', mix(hpf(noise(0.12),1200)*env(int(SR*.12),0.01,curve=2)*0.6, at(tone(160,0.1)*env(int(SR*.1),0.001,curve=4),0.08)), vol=0.6)
save('tatame_finalizacao', mix(tone(95,0.2)*env(int(SR*.2),0.001,curve=4), lpf(noise(0.15),900)*env(int(SR*.15),0.001,curve=4)*0.5), vol=0.6)
pock=lambda f: mix(tone(f,0.08)*env(int(SR*.08),0.0005,curve=6), hpf(noise(0.03),2000)*env(int(SR*.03),0.0005,curve=6)*0.4)
save('bola', pock(620), vol=0.55); save('bola_impacto', pock(480), vol=0.55)
save('raquete_saque', mix(pock(700), at(hpf(noise(0.25),1500)*env(int(SR*.25),0.005,curve=2)*0.5,0.03)), vol=0.75)
save('raquete_rally', mix(*[at(pock(500+k*120),k*0.07) for k in range(5)]), vol=0.6)
save('de_perfil_fumaca', hpf(lpf(noise(0.4),2500),300)*env(int(SR*.4),0.05,curve=2), vol=0.45)
save('manicure_corte', hpf(noise(0.14),2500)*env(int(SR*.14),0.003,curve=3)*np.linspace(1,0.3,int(SR*.14)), vol=0.55)
save('garras_abrir', mix(sweep(1500,3500,0.15)*env(int(SR*.15),0.002,curve=2)*0.5, hpf(noise(0.1),3000)*env(int(SR*.1),0.001,curve=3)*0.4), vol=0.45)
# --- monstros e chefes ---
twang=mix(tone(220,0.25,'tri')*env(int(SR*.25),0.001,curve=4), hpf(noise(0.06),2000)*env(int(SR*.06),0.001,curve=4)*0.5)
save('flecha', twang, vol=0.45)
save('chefe_aviso', mix(sweep(60,90,0.9,'sq')*0.4, lpf(noise(0.9),200)*0.6)*np.linspace(0.2,1,int(SR*.9)), vol=0.6)
roar=mix(lpf(noise(1.2),700)*env(int(SR*1.2),0.1,curve=1.5), sweep(140,70,1.2,'sq')*env(int(SR*1.2),0.05,curve=1.5)*0.5)
save('chefe_furia', roar, vol=0.85)
save('chefe_rajada', mix(*[at(twang*0.6,k*0.03) for k in range(6)]), vol=0.6)
expl=mix(lpf(noise(0.7),800)*env(int(SR*.7),0.002,curve=2.5), sweep(150,40,0.7)*env(int(SR*.7),0.001,curve=3)*0.8)
save('explosao', expl, vol=0.8)
save('fogo', hpf(lpf(noise(1.1),1800),200)*np.linspace(0.2,1,int(SR*1.1)), vol=0.45)
save('teleporte', mix(sweep(300,2000,0.3)*env(int(SR*.3),0.01,curve=1.5)*0.6, sweep(2000,300,0.3)*env(int(SR*.3),0.01,curve=1.5)*0.3), vol=0.5)
save('gelo', mix(hpf(noise(0.25),3500)*env(int(SR*.25),0.001,curve=4), *[at(tone(f,0.15)*env(int(SR*.15),0.001,curve=4)*0.4,k*0.03) for k,f in enumerate([2400,3100,2700])]), vol=0.55)
save('vento', lpf(hpf(noise(1.3),300),1500)*np.sin(np.linspace(0,np.pi,int(SR*1.3))), vol=0.55)
save('raio', mix(tone(70,1.0,'sq')*0.5, hpf(noise(1.0),2500)*0.2, tone(140,1.0)*0.4)*np.sin(np.linspace(0,np.pi,int(SR*1.0)))**0.3, vol=0.5)
save('ninho_cria', mix(lpf(noise(0.2),1500)*env(int(SR*.2),0.01,curve=2), sweep(800,400,0.2)*env(int(SR*.2),0.001,curve=3)*0.3), vol=0.4)
# --- interface ---
save('clique', mix(tone(1200,0.04)*env(int(SR*.04),0.0005,curve=6), tone(600,0.04)*env(int(SR*.04),0.0005,curve=6)*0.5), vol=0.4)
save('vitoria', mix(*[at((tone(f,0.45,'tri')*0.7+tone(f/2,0.45)*0.3)*env(int(SR*.45),0.005,curve=1.2),i*0.16) for i,f in enumerate([523,659,784,1046,784,1046])]), vol=0.6)
save('derrota', mix(*[at(tone(f,0.6,'tri')*env(int(SR*.6),0.01,curve=1.5),i*0.28) for i,f in enumerate([392,349,311,262])]), vol=0.55)

# --- músicas (loops simples e escuros) ---
def music(name, bpm, root, scale, bars, drums=True, bright=0.3, tense=False):
    beat=60/bpm; L=bars*4*beat; n=int(SR*L); y=np.zeros(n); tt=np.arange(n)/SR
    # drone grave
    y+=np.sin(2*np.pi*root/2*tt)*0.25+np.sin(2*np.pi*root*tt+0.3*np.sin(2*np.pi*0.1*tt))*0.12
    prog=[0,0,5,3] if not tense else [0,1,0,6]
    step=beat/2
    for b in range(bars):
        chord=prog[b%len(prog)]
        for k in range(8):
            i=int(SR*(b*4*beat+k*step)); d=step*0.95
            deg=[0,2,4,7,4,2,0,4][k]
            semis=scale[(deg+chord)%len(scale)]+12*((deg+chord)//len(scale))
            f=root*2*2**(semis/12)
            nt=(tone(f,d,'tri')*0.6+tone(f*2,d)*bright*0.4)*env(int(SR*d),0.005,curve=2.5)
            y[i:i+len(nt)]+=nt[:n-i]*0.22
        if drums:
            for k in range(4):
                i=int(SR*(b*4*beat+k*beat))
                kick=sweep(110,40,0.18)*env(int(SR*.18),0.001,curve=3)
                y[i:i+len(kick)]+=kick[:n-i]*(0.6 if k%2==0 else 0.25)
                if k%2==1:
                    sn=hpf(noise(0.12),1500)*env(int(SR*.12),0.001,curve=4)
                    y[i:i+len(sn)]+=sn[:n-i]*(0.18 if not tense else 0.3)
            if tense:
                for k in range(8):
                    i=int(SR*(b*4*beat+k*step))
                    hh=hpf(noise(0.04),6000)*env(int(SR*.04),0.001,curve=5)
                    y[i:i+len(hh)]+=hh[:n-i]*0.1
    # crossfade nas pontas pro loop não estalar
    f=int(SR*0.05); y[:f]*=np.linspace(0,1,f); y[-f:]*=np.linspace(1,0,f)
    save(name,y,'musica',vol=0.6)
minor=[0,2,3,5,7,8,10]; phryg=[0,1,3,5,7,8,10]
music('menu',72,110,minor,8,drums=False,bright=0.5)
music('masmorra',90,98,minor,8,drums=True,bright=0.2)
music('chefe',138,82,phryg,8,drums=True,bright=0.35,tense=True)

# =================== v7: personagens novos, monstros novos e clima sombrio ===================
def bandnoise(d, lo, hi): return hpf(lpf(noise(d), hi), lo)
def am(x, f, depth=1.0): return x*(1-depth+depth*(0.5+0.5*np.sin(2*np.pi*f*np.arange(len(x))/SR)))
def vib(f, d, rate=5.0, depth=0.02, shape='sin'):
    tt=t(d); ff=f*(1+depth*np.sin(2*np.pi*rate*tt)); ph=2*np.pi*np.cumsum(ff)/SR
    return np.sin(ph) if shape=='sin' else np.sign(np.sin(ph))*0.6
def echo(x, delay=0.18, fb=0.45, n=4):
    y=np.copy(x)
    for k in range(1,n+1): y=mix(y, at(x*(fb**k), delay*k))
    return y
metal=lambda d,f: mix(*[tone(f*r,d)*env(int(SR*d),0.001,curve=c)*a for r,c,a in [(1,3,1),(2.76,4,0.6),(5.4,5,0.4),(8.9,6,0.25)]])
# apoio e desenhos
save('buff', mix(*[at(tone(f,0.3,'tri')*env(int(SR*.3),0.01,curve=2),i*0.05) for i,f in enumerate([660,880,1320])], bandnoise(0.35,3000,9000)*env(int(SR*.35),0.05,curve=2)*0.3), vol=0.45)
save('desenho_tapa', bandnoise(0.07,800,4000)*env(int(SR*.07),0.001,curve=4), vol=0.5)
save('prompt_desenho', mix(*[at(bandnoise(0.05,2000,7000)*env(int(SR*.05),0.003,curve=2),k*0.06+np.random.default_rng(k).uniform(0,0.02)) for k in range(7)]), vol=0.5)
save('desenho_some', mix(*[at(bandnoise(0.04,1500,6000)*env(int(SR*.04),0.001,curve=3)*(1-k/10),k*0.035) for k in range(9)]), vol=0.45)
save('prompt_referencia', mix(tone(1600,0.06)*env(int(SR*.06),0.001,curve=4), at(tone(2100,0.08)*env(int(SR*.08),0.001,curve=4),0.06)), vol=0.35)
save('bloqueio', mix(metal(0.5,420), bandnoise(0.05,2000,8000)*env(int(SR*.05),0.0005,curve=4)), vol=0.6)
# Eclipse
save('eclipse_passo', mix(lpf(noise(0.35),900)*np.linspace(0,1,int(SR*.35))**2, at(sweep(400,80,0.25)*env(int(SR*.25),0.002,curve=2)*0.6,0.3)), vol=0.55)
save('eclipse_sombra_explode', mix(lpf(noise(0.5),500)*env(int(SR*.5),0.002,curve=3), sweep(200,40,0.5)*env(int(SR*.5),0.001,curve=2)*0.8), vol=0.65)
save('eclipse_costas', mix(hpf(noise(0.1),3000)*env(int(SR*.1),0.002,curve=3), at(tone(180,0.12)*env(int(SR*.12),0.001,curve=5),0.03)), vol=0.55)
choir=mix(*[vib(f,2.2,4.5,0.01)*env(int(SR*2.2),0.4,curve=1.2)*0.3 for f in [110,130.8,164.8,196]])
save('eclipse_apagao', mix(sweep(120,30,1.5)*env(int(SR*1.5),0.002,curve=2), lpf(noise(1.2),300)*env(int(SR*1.2),0.01,curve=2)*0.6, at(choir,0.2)), vol=0.75)
# Joelho
boing=vib(220,0.5,14,0.25)*env(int(SR*.5),0.002,curve=2)
save('joelho_mola', boing, vol=0.5)
save('joelho_voadora', mix(boing*0.5, at(mix(lpf(noise(0.15),900)*env(int(SR*.15),0.001,curve=4), metal(0.25,300)*0.5),0.05)), vol=0.65)
save('joelho_arranque', mix(bandnoise(0.35,300,3000)*np.sin(np.linspace(0,np.pi,int(SR*.35))), metal(0.3,520)*0.4), vol=0.6)
save('joelho_alvo', mix(sweep(300,1400,0.8)*env(int(SR*.8),0.3,curve=0.6)*0.4, bandnoise(0.8,1500,6000)*np.linspace(0,1,int(SR*.8))*0.4), vol=0.5)
big=mix(lpf(noise(1.3),250)*env(int(SR*1.3),0.002,curve=2.2), sweep(80,25,1.3)*env(int(SR*1.3),0.001,curve=1.8)*1.4, metal(0.8,180)*0.4)
save('joelho_cratera', big, vol=0.95)
# Elimar
shaker=mix(*[at(bandnoise(0.05,3000,9000)*env(int(SR*.05),0.002,curve=2),k*0.07) for k in range(6)])
save('elimar_shake', shaker, vol=0.5)
glass=mix(*[at(tone(f,0.25)*env(int(SR*.25),0.0005,curve=5)*0.4,k*0.012) for k,f in enumerate([2800,3700,4600,3100,5200])], bandnoise(0.3,3000,10000)*env(int(SR*.3),0.0005,curve=3))
splash=bandnoise(0.35,400,4000)*env(int(SR*.35),0.005,curve=2.5)
save('vidro', mix(glass, splash*0.7), vol=0.6)
save('elimar_openbar', mix(*[at(mix(glass*0.4, tone(f,0.4,'tri')*env(int(SR*.4),0.004,curve=2)*0.5),i*0.09) for i,f in enumerate([784,988,1175,1568])]), vol=0.6)
# Mister
save('mister_placa', mix(lpf(noise(0.12),900)*env(int(SR*.12),0.001,curve=4), at(mix(*[at(tone(f,0.15,'sq')*env(int(SR*.15),0.003,curve=2)*0.5,i*0.08) for i,f in enumerate([523,659,784])]),0.1)), vol=0.5)
kaching=mix(metal(0.6,1800)*0.6, at(mix(*[at(tone(f,0.3)*env(int(SR*.3),0.001,curve=3),k*0.03) for k,f in enumerate([2637,3136,3951])]),0.08))
save('mister_promocao', mix(kaching, lpf(noise(0.4),700)*env(int(SR*.4),0.002,curve=3)*0.7), vol=0.65)
coins=mix(*[at(metal(0.2,2000+300*(k%4))*0.4,k*0.05) for k in range(12)])
save('mister_arrasta', mix(sweep(150,900,0.7)*env(int(SR*.7),0.3,curve=0.8)*0.5, bandnoise(0.7,500,4000)*np.linspace(0.2,1,int(SR*.7))*0.5, at(coins,0.4)), vol=0.65)
# monstros novos
save('rosnado', am(mix(vib(70,0.7,7,0.08,'sq')*0.6, lpf(noise(0.7),600)), 18, 0.6)*env(int(SR*.7),0.08,curve=1.5), vol=0.55)
save('guincho', mix(*[at(sweep(3500,5500,0.06)*env(int(SR*.06),0.002,curve=2),k*0.07) for k in range(3)]), vol=0.35)
wail=vib(600,1.2,6,0.03)*np.interp(np.linspace(0,1,int(SR*1.2)),[0,0.2,0.6,1],[0.3,1,1,0])
save('grito_lamentadora', mix(wail*0.6, vib(900,1.2,6.5,0.03)*0.25*np.interp(np.linspace(0,1,int(SR*1.2)),[0,0.3,1],[0,1,0]), bandnoise(1.2,1500,6000)*0.25*np.linspace(1,0,int(SR*1.2))), vol=0.55)
save('lamentadora_grito', mix(wail, bandnoise(1.2,800,7000)*0.5*np.interp(np.linspace(0,1,int(SR*1.2)),[0,0.1,1],[0,1,0])), vol=0.7)
save('rastejante_surge', mix(lpf(noise(0.45),700)*env(int(SR*.45),0.02,curve=2), *[at(lpf(noise(0.06),1500)*env(int(SR*.06),0.001,curve=3)*0.6,0.1+k*0.07) for k in range(4)]), vol=0.6)
save('inchado_explosao', mix(lpf(noise(0.8),600)*env(int(SR*.8),0.002,curve=2.5), sweep(110,35,0.6)*env(int(SR*.6),0.001,curve=2)*0.9, at(bandnoise(0.5,300,2500)*env(int(SR*.5),0.01,curve=2)*0.7,0.05)), vol=0.85)
save('inchado_estoura', mix(bandnoise(0.35,200,2000)*env(int(SR*.35),0.002,curve=3), sweep(160,60,0.3)*env(int(SR*.3),0.001,curve=3)*0.5), vol=0.6)
save('inchado_inchar', vib(90,0.9,9,0.15)*np.linspace(0.2,1,int(SR*.9))*0.7+bandnoise(0.9,200,1200)*np.linspace(0,0.6,int(SR*.9)), vol=0.5)
save('olho_carga', sweep(200,1200,1.0)*np.linspace(0.1,1,int(SR*1.0))*0.6, vol=0.45)
save('coveiro_cava', mix(*[at(mix(bandnoise(0.18,300,3000)*env(int(SR*.18),0.01,curve=2), metal(0.1,700)*0.3),k*0.25) for k in range(3)]), vol=0.6)
save('coveiro_maos', mix(lpf(noise(0.5),800)*env(int(SR*.5),0.005,curve=2.5), *[at(bandnoise(0.03,2000,6000)*env(int(SR*.03),0.0005,curve=4)*0.7,0.05+k*0.04) for k in range(6)]), vol=0.7)
save('coveiro_lanterna', mix(glass*0.8, at(hpf(lpf(noise(0.8),1800),200)*env(int(SR*.8),0.05,curve=1.5),0.05)), vol=0.65)
save('emboscada', mix(*[tone(f,1.0,'sq')*env(int(SR*1.0),0.002,curve=2.5)*0.35 for f in [110,116.5,155.6]], lpf(noise(1.0),300)*env(int(SR*1.0),0.002,curve=2)), vol=0.75)
save('escuridao', mix(sweep(200,40,2.0)*env(int(SR*2.0),0.01,curve=1.5)*0.7, lpf(hpf(noise(2.0),200),900)*np.sin(np.linspace(0,np.pi,int(SR*2.0)))*0.6), vol=0.7)
# barulhos da masmorra
whis=np.zeros(int(SR*1.4))
for k in range(5):
    seg=bandnoise(0.22,1800+400*(k%3),5500)*np.sin(np.linspace(0,np.pi,int(SR*.22)))**2
    whis=mix(whis, at(seg, k*0.24+0.05))
save('sussurro', am(whis, 7, 0.5), vol=0.35)
drop=mix(sweep(900,1900,0.05)*env(int(SR*.05),0.001,curve=3), at(sweep(1200,2400,0.04)*env(int(SR*.04),0.001,curve=4)*0.3,0.02))
save('gotejar', echo(drop,0.21,0.4,4), vol=0.4)
creak=np.zeros(int(SR*1.0)); tt=t(1.0)
creak=np.sign(np.sin(2*np.pi*(95+25*np.sin(2*np.pi*1.3*tt))*tt))*0.3*np.sin(np.linspace(0,np.pi,len(tt)))*(0.5+0.5*rng.uniform(0,1,len(tt))>0.4)
save('rangido', lpf(creak,2500), vol=0.35)
save('gemido', mix(vib(140,1.6,4,0.05)*np.interp(np.linspace(0,1,int(SR*1.6)),[0,0.3,0.7,1],[0,1,0.8,0]), vib(210,1.6,4.3,0.05)*0.3*np.interp(np.linspace(0,1,int(SR*1.6)),[0,0.4,1],[0,1,0]), bandnoise(1.6,300,1200)*0.15), vol=0.35)
save('coracao', mix(tone(55,0.12)*env(int(SR*.12),0.002,curve=4), at(tone(48,0.14)*env(int(SR*.14),0.002,curve=4)*0.8,0.22)), vol=0.8)

# --- clima: ambiente em loop e música do cemitério ---
def ambience(name, d=40.0):
    n=int(SR*d); y=np.zeros(n); tt=np.arange(n)/SR
    y+=np.sin(2*np.pi*41*tt+0.5*np.sin(2*np.pi*0.05*tt))*0.18+np.sin(2*np.pi*61.7*tt)*0.07
    wind=lpf(hpf(rng.uniform(-1,1,n),120),700)*(0.35+0.25*np.sin(2*np.pi*0.031*tt)+0.15*np.sin(2*np.pi*0.11*tt))
    y+=wind*0.5
    for k in range(int(d/3)):
        i=int(rng.uniform(0,d-1)*SR); dd=echo(drop,0.21,0.35,3)*0.12
        y[i:i+len(dd)]+=dd[:n-i]
    f=int(SR*0.5); y[:f]*=np.linspace(0,1,f); y[-f:]*=np.linspace(1,0,f)
    save(name,y,'musica',vol=0.45)
ambience('ambiente')
def musicbox(name, bpm=58, bars=8):
    beat=60/bpm; L=bars*4*beat; n=int(SR*L); y=np.zeros(n); tt=np.arange(n)/SR
    y+=np.sin(2*np.pi*55*tt)*0.12+lpf(rng.uniform(-1,1,n),200)*0.15
    mel=[0,3,7,8,7,3,2,3, 0,3,7,12,11,7,8,7, 5,8,12,8,7,3,2,-1, 0,3,7,3,2,-1,0,0]
    for k,semi in enumerate(mel):
        i=int(SR*k*beat); f=440*2**(semi/12)
        nt=mix(tone(f,1.2)*env(int(SR*1.2),0.002,curve=4), tone(f*2.01,1.2)*env(int(SR*1.2),0.002,curve=6)*0.35, tone(f*3.98,0.5)*env(int(SR*.5),0.001,curve=8)*0.15)
        nt=nt*(0.9+0.2*rng.uniform())
        y[i:i+len(nt)]+=nt[:n-i]*0.22
        if k%4==0:
            b=tone(110*2**(semi/12),beat*3.5,'tri')*env(int(SR*beat*3.5),0.05,curve=1.5)*0.18
            y[i:i+len(b)]+=b[:n-i]
    y=echo(y,0.33,0.3,3)[:n]
    f=int(SR*0.05); y[:f]*=np.linspace(0,1,f); y[-f:]*=np.linspace(1,0,f)
    save(name,y,'musica',vol=0.55)
musicbox('cemiterio')

# =================== Ilha da Fome (monstros do ChatGPT) ===================
ceramic=mix(*[at(tone(f,0.35)*env(int(SR*.35),0.0005,curve=6)*0.35,k*0.008) for k,f in enumerate([1900,2650,3400,4300])], bandnoise(0.3,1500,9000)*env(int(SR*.3),0.0005,curve=3.5))
save('prato_quebra', mix(ceramic, at(ceramic*0.5,0.05)), vol=0.6)
save('prato_voa', sweep(900,1500,0.25)*env(int(SR*.25),0.02,curve=1.5)*0.3+bandnoise(0.25,2000,6000)*0.15, vol=0.35)
save('cozinheiro_chuva', mix(*[at(metal(0.3,1200+150*k)*0.4,k*0.09) for k in range(4)]), vol=0.55)
save('pao_explosao', mix(lpf(noise(0.45),700)*env(int(SR*.45),0.002,curve=2.5), sweep(140,50,0.35)*env(int(SR*.35),0.001,curve=2)*0.8, bandnoise(0.3,300,2500)*env(int(SR*.3),0.01,curve=2)*0.4), vol=0.7)
munch=mix(*[at(bandnoise(0.07,500,3000)*env(int(SR*.07),0.002,curve=2.5)*(0.9-0.1*k),k*0.13) for k in range(4)])
save('faminto_come', mix(munch, at(vib(110,0.5,9,0.1,'sq')*env(int(SR*.5),0.05,curve=1.5)*0.4,0.45)), vol=0.6)
save('catador_pega', mix(bandnoise(0.2,600,3000)*env(int(SR*.2),0.005,curve=2), at(sweep(500,900,0.15)*env(int(SR*.15),0.005,curve=2)*0.3,0.05)), vol=0.5)
save('ladrao_rouba', mix(sweep(300,1600,0.2)*env(int(SR*.2),0.01,curve=1.5)*0.3, bandnoise(0.25,1000,7000)*np.sin(np.linspace(0,np.pi,int(SR*.25)))*0.5, at(coins*0.5,0.12)), vol=0.6)
save('guarda_quebra', mix(metal(0.7,260), lpf(noise(0.3),1500)*env(int(SR*.3),0.0005,curve=3)*0.8, at(metal(0.4,180)*0.6,0.06)), vol=0.75)
creak2=lpf(np.sign(np.sin(2*np.pi*(70+60*np.linspace(0,1,int(SR*.45)))*t(0.45)))*0.3*np.sin(np.linspace(0,np.pi,int(SR*.45))),2000)
save('mimico_revela', mix(creak2, at(mix(lpf(noise(0.12),1200)*env(int(SR*.12),0.001,curve=4), metal(0.2,500)*0.4),0.4), at(vib(90,0.5,11,0.2,'sq')*env(int(SR*.5),0.02,curve=1.5)*0.4,0.45)), vol=0.7)
save('armadilha_aviso', mix(*[at(bandnoise(0.04,2000,7000)*env(int(SR*.04),0.001,curve=3)*0.5,k*0.1) for k in range(3)]), vol=0.4)
save('armadilha_dispara', mix(metal(0.25,800), lpf(noise(0.15),2500)*env(int(SR*.15),0.0005,curve=4), at(bandnoise(0.2,400,3000)*env(int(SR*.2),0.002,curve=3)*0.6,0.02)), vol=0.7)
horn=mix(*[vib(f,0.9,5,0.01,'sq')*np.interp(np.linspace(0,1,int(SR*.9)),[0,0.1,0.8,1],[0,1,0.8,0])*a for f,a in [(220,0.4),(330,0.25),(440,0.15)]])
save('desafio_inicio', lpf(horn,3000), vol=0.55)
save('desafio_marca', tone(880,0.15,'tri')*env(int(SR*.15),0.002,curve=3), vol=0.3)
crowd=np.zeros(int(SR*1.2))
for k in range(14):
    f=rng.uniform(180,420); d=rng.uniform(0.5,1.0); st=rng.uniform(0,0.25)
    v=vib(f,d,rng.uniform(4,7),0.04)*np.interp(np.linspace(0,1,int(SR*d)),[0,0.2,0.7,1],[0,1,0.8,0])*0.12
    crowd=mix(crowd, at(v,st))
save('apoiador_incentivo', mix(lpf(crowd,2500), bandnoise(1.2,500,3000)*np.interp(np.linspace(0,1,int(SR*1.2)),[0,0.2,1],[0,0.4,0])), vol=0.6)
swish=lambda d: bandnoise(d,800,6000)*np.sin(np.linspace(0,np.pi,int(SR*d)))**2
save('campeao_supremo', mix(*[at(swish(0.18)*0.8,k*0.12) for k in range(4)], at(metal(0.4,600)*0.4,0.45)), vol=0.75)
save('campeao_supremo_aviso', mix(sweep(200,700,0.9)*np.linspace(0.1,1,int(SR*.9))*0.4, swish(0.9)*0.3), vol=0.5)
save('comida_falsa', mix(bandnoise(0.3,300,1500)*env(int(SR*.3),0.005,curve=2), at(vib(160,0.4,12,0.2,'sq')*env(int(SR*.4),0.02,curve=2)*0.3,0.05)), vol=0.55)
save('gladiador_golpe', mix(sweep(150,500,0.6)*np.linspace(0.1,1,int(SR*.6))*0.35, swish(0.6)*0.25), vol=0.5)

def island_music(name, bpm=96, bars=16):
    beat=60/bpm; L=bars*4*beat; n=int(SR*L); y=np.zeros(n)
    kick=sweep(120,45,0.25)*env(int(SR*.25),0.001,curve=3)
    tom=sweep(220,150,0.18)*env(int(SR*.18),0.001,curve=3)
    shk=bandnoise(0.05,4000,10000)*env(int(SR*.05),0.001,curve=3)
    for b in range(bars*4):
        i=int(SR*b*beat)
        for snd,off,g in [(kick,0,0.6),(shk,0.5,0.15),(shk,0.75,0.1)]+([(tom,0.5,0.35),(tom,0.75,0.25)] if b%4==3 else []):
            j=i+int(SR*off*beat); s2=snd*g; y[j:j+len(s2)]+=s2[:max(0,n-j)]
    scale=[0,3,5,7,10,12]
    rs=np.random.default_rng(42)
    for b in range(bars*2):
        if rs.uniform()<0.75:
            semi=scale[rs.integers(len(scale))]
            f=220*2**(semi/12); i=int(SR*b*2*beat+SR*beat*rs.choice([0,0.5,1]))
            nt=mix(tone(f,0.5)*env(int(SR*.5),0.002,curve=5), tone(f*4,0.3)*env(int(SR*.3),0.001,curve=7)*0.2)*0.25
            y[i:i+len(nt)]+=nt[:max(0,n-i)]
    for bar in range(bars):
        root=[0,0,-2,-4][bar%4]
        f=110*2**(root/12); i=int(SR*bar*4*beat)
        pad=mix(tone(f,4*beat,'tri'),tone(f*1.5,4*beat,'tri')*0.5)*np.interp(np.linspace(0,1,int(SR*4*beat)),[0,0.2,0.8,1],[0,1,1,0])*0.12
        y[i:i+len(pad)]+=pad[:max(0,n-i)]
    y=y+lpf(rng.uniform(-1,1,n),300)*0.04
    f=int(SR*0.03); y[:f]*=np.linspace(0,1,f); y[-f:]*=np.linspace(1,0,f)
    save(name,y,'musica',vol=0.55)
island_music('ilha')

# =================== Golpe de cada personagem (v9: cada um com o seu som) ===================
def golpe(name, a, b):
    save(name + '_a', a, vol=0.62)
    save(name + '_b', b, vol=0.62)
def thump(f0, d, g=1.0): return sweep(f0, f0*0.45, d)*env(int(SR*d), 0.002, curve=3.5)*g
def burst(d, lo, hi, g=1.0, curve=3.0): return bandnoise(d, lo, hi)*env(int(SR*d), 0.001, curve=curve)*g
def whoosh(d, lo, hi, g=1.0): return bandnoise(d, lo, hi)*np.sin(np.linspace(0, np.pi, int(SR*d)))**2*g
# Devorador: soco de barriga grave, pesado
golpe('golpe_devorador',
      mix(thump(110, 0.28, 1.0), lpf(burst(0.12, 80, 900, 0.7), 900), at(thump(70, 0.2, 0.5), 0.03)),
      mix(thump(95, 0.32, 1.0), lpf(burst(0.15, 60, 700, 0.8), 700), at(vib(90, 0.18, 14, 0.15, 'sq')*env(int(SR*.18), 0.01, curve=2)*0.2, 0.04)))
# Palito: chicotada fina + arranhão de unha
golpe('golpe_palito',
      mix(whoosh(0.14, 2500, 9000, 0.6), at(burst(0.07, 4000, 11000, 0.5, 4.5), 0.08)),
      mix(whoosh(0.12, 3000, 10000, 0.6), at(mix(burst(0.05, 5000, 12000, 0.45, 5), at(burst(0.05, 4500, 11000, 0.35, 5), 0.04)), 0.07)))
# Mestre do Tatame: estalo do kimono + tapa seco
golpe('golpe_tatame',
      mix(whoosh(0.16, 400, 2500, 0.55), at(burst(0.05, 900, 6000, 0.9, 5), 0.12), at(thump(160, 0.12, 0.4), 0.12)),
      mix(whoosh(0.13, 500, 3000, 0.5), at(burst(0.04, 1200, 7000, 0.9, 6), 0.1), at(thump(140, 0.14, 0.5), 0.1)))
# Eclipse: lâmina sombria (shhing metálico com fundo grave)
ring = lambda f, d: mix(tone(f, d)*0.4, tone(f*1.48, d)*0.25, tone(f*2.3, d)*0.12)*env(int(SR*d), 0.002, curve=4.5)
golpe('golpe_eclipse',
      mix(whoosh(0.12, 1500, 7000, 0.45), at(ring(2400, 0.35), 0.08), at(sweep(160, 60, 0.3)*env(int(SR*.3), 0.01, curve=2)*0.35, 0.06)),
      mix(whoosh(0.1, 1800, 8000, 0.45), at(ring(2900, 0.32), 0.07), at(sweep(140, 55, 0.3)*env(int(SR*.3), 0.01, curve=2)*0.35, 0.05)))
# Joelho de Titânio: pancada de metal + motorzinho
golpe('golpe_joelho',
      mix(at(sweep(500, 1100, 0.12)*env(int(SR*.12), 0.01, curve=1.2)*0.18, 0), at(metal(0.3, 520), 0.1), at(thump(130, 0.16, 0.6), 0.1)),
      mix(at(sweep(600, 1300, 0.1)*env(int(SR*.1), 0.01, curve=1.2)*0.18, 0), at(metal(0.3, 610), 0.09), at(thump(120, 0.16, 0.6), 0.09)))
# Prompt Supremo: rabisco de lápis + tapa de papel
golpe('golpe_prompt',
      mix(am(bandnoise(0.16, 2500, 7000), 38, 0.9)*np.sin(np.linspace(0, np.pi, int(SR*.16)))*0.5, at(burst(0.05, 600, 4000, 0.7, 4), 0.15)),
      mix(am(bandnoise(0.13, 3000, 8000), 46, 0.9)*np.sin(np.linspace(0, np.pi, int(SR*.13)))*0.5, at(burst(0.06, 500, 3500, 0.7, 4), 0.12)))
# Elimar: garrafa tilintando + líquido
clink = lambda f: mix(tone(f, 0.25)*0.35, tone(f*2.7, 0.2)*0.15)*env(int(SR*.25), 0.0005, curve=6)
slosh = lambda d: lpf(am(noise(d), 9, 0.8), 900)*np.sin(np.linspace(0, np.pi, int(SR*d)))*0.45
golpe('golpe_elimar',
      mix(whoosh(0.12, 600, 3000, 0.35), at(clink(2300), 0.1), at(slosh(0.25), 0.08)),
      mix(whoosh(0.11, 700, 3500, 0.35), at(clink(2700), 0.09), at(clink(3400)*0.6, 0.13), at(slosh(0.22), 0.07)))
# Mister: palmas + um "uau" de metal
clap = lambda: mix(burst(0.03, 800, 5000, 0.8, 5), at(burst(0.04, 700, 4500, 0.7, 5), 0.012), at(burst(0.05, 600, 4000, 0.5, 4), 0.025))
wah = lambda f: lpf(mix(tone(f, 0.3, 'saw') if False else vib(f, 0.3, 6, 0.03, 'sq'))*np.interp(np.linspace(0, 1, int(SR*.3)), [0, 0.2, 1], [0, 1, 0])*0.18, 1800)
golpe('golpe_mister',
      mix(whoosh(0.1, 800, 4000, 0.35), at(clap(), 0.08), at(wah(233), 0.1)),
      mix(whoosh(0.1, 900, 4500, 0.35), at(clap(), 0.07), at(wah(262), 0.09)))
# CEO das Apostas: pancada de maleta + fichas tilintando
golpe('golpe_ceo',
      mix(whoosh(0.1, 600, 3000, 0.35), at(thump(150, 0.16, 0.7), 0.08), at(metal(0.22, 2100)*0.45, 0.1), at(metal(0.18, 2500)*0.3, 0.15)),
      mix(whoosh(0.1, 700, 3500, 0.35), at(thump(135, 0.16, 0.7), 0.07), at(metal(0.22, 2350)*0.45, 0.09), at(metal(0.18, 2800)*0.3, 0.14)))
print('ok')
