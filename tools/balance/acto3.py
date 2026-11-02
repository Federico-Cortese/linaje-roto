# Uso: python3 acto3.py -> nivel esperado al llegar a la Archivista, Selene y Varek (sin grindeo)
import itertools, importlib.util
import os
spec=importlib.util.spec_from_file_location("a2",os.path.join(os.path.dirname(os.path.abspath(__file__)),"acto2.py")); a2=importlib.util.module_from_spec(spec); spec.loader.exec_module(a2)
run=a2.run; fl=a2.fl
A=["libro","armadura","espectro"]; B=["ladron","perro","alquimista"]; C=["caballero","mago_puro","quimera"]
def plans():
    f1,d1=a2.plans(0,0)
    full=f1+[fl(A,12),("q","paginas_fen"),("q","armaduras_ozias"),("q","espectros_fen"),("m",),("f",["archivista"]),("q","archivista_fen"),
        fl(B,12),("q","frascos_mora"),("q","perros_pip"),("q","bolsas_alba"),("m",),("f",["selene"]),("q","selene_nilo"),
        fl(C,10),("m",),("f",["varek"]),("m",)]
    direct=d1+[fl(A,8),("m",),("f",["archivista"]),fl(B,8),("m",),("f",["selene"]),fl(C,8),("m",),("f",["varek"]),("m",)]
    return full,direct
def evaluate(xa,xb,xc,ba,bb,qf):
    E=dict(a2.E); E.update({"libro":(16,round(xa*.9)),"armadura":(18,xa),"espectro":(19,round(xa*1.1)),"archivista":(20,ba),
        "ladron":(21,round(xb*.9)),"perro":(22,xb),"alquimista":(24,round(xb*1.1)),"selene":(25,bb),
        "caballero":(26,round(xc*.9)),"mago_puro":(27,xc),"quimera":(29,round(xc*1.1)),"varek":(30,1)})
    Q=dict(a2.Q); Q.update({k:round(v*qf) for k,v in {"paginas_fen":800,"armaduras_ozias":900,"espectros_fen":1000,"archivista_fen":1600,
        "frascos_mora":1100,"perros_pip":1200,"bolsas_alba":1300,"selene_nilo":2000}.items()})
    full,direct=plans()
    return run(E,Q,full)[-4:], run(E,Q,direct)[-4:],E,Q
# Valores actuales (migración 010)
ACTUAL=(400,650,1100,2000,4000,0.5)

if __name__=="__main__":
    f,d,_,_=evaluate(*ACTUAL)
    print("Nivel al llegar a [Archivista Nv20, Selene Nv25, Varek Nv30]")
    print("  directo: ", d[:3])
    print("  completo:", f[:3])
