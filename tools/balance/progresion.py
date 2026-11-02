# Uso: python3 progresion.py acto1.json  -> nivel con el que llegás a cada jefe
# Simula el recorrido sin grindeo: peleas naturales + misiones, con el multiplicador por nivel.
import sys, json
def xp_next(L): return round(40 * L**1.3)
def mult(L, e):
    d = L - e
    return max(0.05, 0.75**d) if d > 0 else min(2.5, 1 + 0.25 * -d)
def run(enemies, quests, plan, verbose=True):
    L, xp = 1, 0
    def gain(amount):
        nonlocal L, xp
        xp += amount
        while xp >= xp_next(L):
            xp -= xp_next(L); L += 1
    for step in plan:
        kind = step[0]
        if kind == "fight":
            for eid in step[1]:
                lv, base = enemies[eid]
                gain(max(1, round(base * mult(L, lv))))
        elif kind == "quest":
            gain(quests[step[1]])
        elif kind == "mark" and verbose:
            print(f"  {step[1]:35s} Nv {L} ({xp}/{xp_next(L)})")
    return L
F = ["slime", "hongo", "lobo"]; S = ["rana", "mosquito", "espantapajaros"]
def fights(pool, n): return ("fight", [pool[i % 3] for i in range(n)])
def plans(fn, fs, sn, fq, sq):
    full = [fights(F, fn)] + [("quest", q) for q in fq] + [("mark", "llega al Rey Gelatino"), ("fight", ["rey"]), ("quest", "rey_gelatina"), ("mark", "después del Rey"),
            fights(S, sn)] + [("quest", q) for q in sq] + [("mark", "llega a la Bruja"), ("fight", ["bruja"]), ("quest", "bruja_ilse"), ("mark", "después de la Bruja")]
    return full
if __name__ == "__main__":
    cfg = json.load(open(sys.argv[1]))
    E = {k: tuple(v) for k, v in cfg["enemies"].items()}; Q = cfg["quests"]
    print("== Completo (todas las misiones):")
    run(E, Q, plans(None, 0, 0, [], []) if False else
        [fights(F, cfg["forest_full"])] + [("quest", q) for q in ["plaga_slimes", "sopa_gelatina", "esporas_fen", "colmillos_forja"]] +
        [("mark", "llega al Rey Gelatino (Nv5)"), ("fight", ["rey"]), ("quest", "rey_gelatina"), ("mark", "después del Rey"),
         fights(S, cfg["swamp_full"])] + [("quest", q) for q in ["alas_nilo", "ranas_ilse", "paja_ilse"]] +
        [("mark", "llega a la Bruja (Nv9)"), ("fight", ["bruja"]), ("quest", "bruja_ilse"), ("mark", "después de la Bruja")])
    print("== Directo (sin misiones secundarias):")
    run(E, Q, [fights(F, cfg["forest_main"]), ("mark", "llega al Rey Gelatino (Nv5)"), ("fight", ["rey"]), ("mark", "después del Rey"),
               fights(S, cfg["swamp_main"]), ("mark", "llega a la Bruja (Nv9)"), ("fight", ["bruja"]), ("mark", "después de la Bruja")])
