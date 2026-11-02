# Simulador de dificultad de los enemigos de Nv 16-30 (Archivo, Barrios, Ciudadela)
import math
DEF=60.0
def net(raw,d): return max(1, raw*DEF/(DEF+d))
GEAR={1:(4,3,0),4:(8,5,0),6:(8,9,20),8:(12,13,35),10:(12,16,45),11:(17,24,70),12:(17,29,95),15:(24,33,125),16:(24,41,160),21:(30,60,220),25:(32,62,230)}
def gear(L):
    g=GEAR[1]
    for k in sorted(GEAR):
        if L>=k: g=GEAR[k]
    return g
def player(L, kind):
    pts=3*(L-1); w,ad,hpb=gear(L)
    if kind=="guerrero": S,M,A=10+pts*2//3,10,10+pts//3
    if kind=="mago": S,M,A=10+pts//6,10+pts*2//3,10+pts//6
    if kind=="asesino": S,M,A=10+pts//3,10,10+pts*2//3
    hp=50+S*10+hpb; d=int(S*.5+A*.5)+ad
    stat={"guerrero":S,"mago":M,"asesino":A}[kind]
    return dict(hp=hp,d=d,stat=stat,w=w,eva=A*.5)
def fight(L,kind,e):
    p=player(L,kind); lv,hp,atk,d,eva=e[:5]
    dd = d*0.5 if kind=="mago" else d
    basic=net(10+p['stat']*1.5+p['w'],dd); skill=net((35+p['stat']*1.5)*1.25+p['w'],dd)
    hit=(basic+skill)/2*(1-eva/100)
    turns=math.ceil(hp/hit); taken=net(atk,p['d'])*(1-p['eva']/100)
    return turns, taken/p['hp']*100, taken*(turns-1)/p['hp']*100
def show(E):
    for name,e in E.items():
        lv=e[0]; m=e[5] if len(e)>5 else 1
        for L in (lv-2,lv,lv+1):
            rows=[]
            for k in ("guerrero","mago","asesino"):
                t,pt,tot=fight(L,k,e)
                rows.append(f"{k[:4]}: {t:2d}t {pt*m:4.1f}%/t tot {tot*m:4.0f}%")
            print(f"{name:12s} Nv{L:2d}", " | ".join(rows))
E={
 "libro":(16,200,118,14,20), "armadura":(18,280,128,40,0), "espectro":(19,230,136,18,30), "archivista":(20,980,150,24,8),
 "ladron":(21,260,150,20,30), "perro":(22,300,84,22,10,2), "alquimista":(24,320,165,24,8), "selene":(25,1000,110,28,20,2),
 "caballero":(26,330,205,44,5), "mago_puro":(27,300,215,30,10), "quimera":(29,380,130,30,10,2), "varek":(30,1350,250,34,10),
}
if __name__=="__main__":
    show(E)
