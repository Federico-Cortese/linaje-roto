# Uso: python3 acto2.py -> nivel esperado en cada punto del Acto I y II (sin grindeo)
import itertools
def xp_next(L): return round(40*L**1.3)
def mult(L,e):
    d=L-e
    return max(0.05,0.75**d) if d>0 else min(2.5,1+0.25*-d)
def run(E,Q,plan):
    L,xp=1,0; marks=[]
    def gain(a):
        nonlocal L,xp
        xp+=a
        while xp>=xp_next(L): xp-=xp_next(L); L+=1
    for st in plan:
        if st[0]=="f":
            for e in st[1]: gain(max(1,round(E[e][1]*mult(L,E[e][0]))))
        elif st[0]=="q": gain(Q[st[1]])
        else: marks.append(round(L+xp/xp_next(L),2))
    return marks
def fl(pool,n): return ("f",[pool[i%3] for i in range(n)])
F=["slime","hongo","lobo"]; S=["rana","mosquito","espantapajaros"]; M=["murcielago","golem","guardia"]
E={"slime":(1,28),"hongo":(2,40),"lobo":(3,55),"rey":(5,320),"rana":(5,60),"mosquito":(6,72),"espantapajaros":(7,88),"bruja":(9,550)}
Q={"plaga_slimes":35,"sopa_gelatina":30,"esporas_fen":50,"colmillos_forja":55,"rey_gelatina":90,"alas_nilo":70,"ranas_ilse":95,"paja_ilse":120,"bruja_ilse":240}
def plans(mf,md):
    full=[fl(F,12)]+[("q",q) for q in ["plaga_slimes","sopa_gelatina","esporas_fen","colmillos_forja"]]+[("f",["rey"]),("q","rey_gelatina"),fl(S,12)]+[("q",q) for q in ["alas_nilo","ranas_ilse","paja_ilse"]]+[("f",["bruja"]),("q","bruja_ilse"),("m",),fl(M,12)]+[("q",q) for q in ["murcielagos_tora","nucleos_brida","insignias_lina"]]+[("m",),("f",["brunn"]),("q","nieto_tadeo"),("m",)]
    direct=[fl(F,7),("f",["rey"]),fl(S,8),("f",["bruja"]),("m",),fl(M,8),("m",),("f",["brunn"]),("m",)]
    return full,direct
# Valores actuales del Acto II (migración 009)
E.update({"murcielago":(10,260),"golem":(12,300),"guardia":(13,340),"brunn":(15,1300)})
Q.update({"murcielagos_tora":150,"nucleos_brida":200,"insignias_lina":220,"nieto_tadeo":450})

if __name__=="__main__":
    full,direct=plans(0,0)
    print("Nivel [tras la Bruja, al llegar a Brunn, tras Brunn]")
    print("  directo: ", run(E,Q,direct))
    print("  completo:", run(E,Q,full))
