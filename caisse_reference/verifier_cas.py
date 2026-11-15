#!/usr/bin/env python3
"""Vérifie la section `calculs` de cas-de-test.json avec un modèle Python.

Ce modèle réécrit à la main la sémantique des fonctions SQL pures (arrondi de
Postgres compris : numeric round() = demi vers l'EXTÉRIEUR du zéro). Il sert à
s'assurer que les valeurs attendues du fichier sont cohérentes AVANT de les
reprendre dans les tests Dart. Il ne prouve pas que le SQL de production donne
ces valeurs : pour cela, rejouez les cas sur un Supabase de test.

Usage :  python3 -I verifier_cas.py
"""
import json
import sys
from datetime import datetime
from decimal import Decimal, ROUND_HALF_UP, getcontext
from pathlib import Path
from zoneinfo import ZoneInfo

getcontext().prec = 40
D = Decimal


def rnd(x):
    """round(x, 0) de Postgres sur des millimes : demi vers l'extérieur."""
    return int(D(x).quantize(D(1), rounding=ROUND_HALF_UP)) if D(x) >= 0 else -int(
        (-D(x)).quantize(D(1), rounding=ROUND_HALF_UP)
    )


def montant_ligne(l):
    if l.get("offert"):
        return 0
    return max(l["pu"] * l["qty"] - l.get("remise", 0), 0)


def actives(lignes):
    return [l for l in lignes if not l.get("rejete")]


def total(e):
    s = sum(montant_ligne(l) for l in actives(e["lignes"]))
    return {"total": max(s - e.get("remise_commande", 0), 0) + e.get("frais", 0)}


def tva(e):
    par_taux = {}
    for l in actives(e["lignes"]):
        par_taux[l["taux"]] = par_taux.get(l["taux"], 0) + montant_ligne(l)
    s = sum(par_taux.values())
    r = e.get("remise_commande", 0)
    # rang : ttc décroissant, puis taux croissant (avant prorata, comme le SQL)
    ordre = sorted(par_taux.items(), key=lambda kv: (-kv[1], kv[0]))
    rang = {taux: i + 1 for i, (taux, _) in enumerate(ordre)}
    prorata = {
        t: (rnd(D(v) - D(r) * D(v) / D(s)) if s > 0 else 0) for t, v in par_taux.items()
    }
    du = max(s - r, 0)
    reste = du - sum(prorata.values())
    final = {t: prorata[t] + (reste if rang[t] == 1 else 0) for t in par_taux}
    frais = e.get("frais", 0)
    if frais > 0:
        final[1900 // 100] = final.get(19, 0) + frais
    sortie = []
    for t in sorted(final):
        ttc = final[t]
        if ttc <= 0:
            continue
        base = rnd(D(ttc) / (1 + D(t) / 100))
        sortie.append({"taux": t, "base_ht": base, "tva": ttc - base, "ttc": ttc})
    return sortie


def plus_fort_reste(total, poids):
    S = sum(poids)
    if S <= 0:
        return [total] + [0] * (len(poids) - 1)
    parts = [total * w // S for w in poids]
    restes = [total * w % S for w in poids]
    reste = total - sum(parts)
    for i in sorted(range(len(poids)), key=lambda i: (-restes[i], i)):
        if reste <= 0:
            break
        parts[i] += 1
        reste -= 1
    return parts


def repartition(e):
    par = {}
    for l in actives(e["lignes"]):
        par[l["convive"]] = par.get(l["convive"], 0) + montant_ligne(l)
    s = sum(par.values())
    r = e.get("remise_commande", 0)
    total = max(s - r, 0) + e.get("frais", 0)
    regle = {}
    for p in e.get("paiements", []):
        regle[p["convive"]] = regle.get(p["convive"], 0) + p["montant"]
    cles = sorted(par, key=lambda c: (c is None, c or ""))
    dus = plus_fort_reste(total, [par[c] for c in cles])
    sortie = []
    for c, du in zip(cles, dus):
        rg = regle.get(c, 0)
        sortie.append({"convive": c if c is not None else "Sans convive", "du": du,
                       "regle": rg, "restant": max(du - rg, 0)})
    return sortie


def parts(e):
    return {"parts": plus_fort_reste(e["total"], [1] * e["n"])}


def remise_qte(e):
    return {"remise": rnd(D(e["remise"]) * e["nouvelle"] / e["ancienne"])}


def remboursement_tva(e):
    note = tva({"lignes": [dict(l, qty=l["qty"]) for l in e["note"]], "remise_commande": 0})
    parts_ = plus_fort_reste(e["montant"], [v["ttc"] for v in note])
    sortie = []
    for v, p in zip(note, parts_):
        if p > 0:
            base = rnd(D(p) * 10000 / (10000 + int(v["taux"] * 100)))
            sortie.append({"taux": v["taux"], "base_ht": base, "tva": p - base, "ttc": p})
    return sortie


def droits(e):
    role, pct = e["role"], e["pourcent"]
    if role == "serveur":
        return {"autorisation_requise": True}
    if role in ("manager", "owner"):
        return {"autorisation_requise": False}
    return {"autorisation_requise": pct > 1000}


def rapport(e):
    attendues = e["fond"] + e["especes"] + e["pb_especes"] + e["entrees"] - e["sorties"]
    return {
        "especes_attendues": attendues,
        "ecart": None if e["comptees"] is None else e["comptees"] - attendues,
        "pourboires_total": e["pb_especes"] + e["pb_autres"],
    }


def prix(e):
    p = D(e["prix"])
    promo = e.get("promo")
    apres_offre = D(promo) if promo is not None and promo > 0 and promo < p else p
    hh = D(e["hh"])
    return {"prix": rnd(min(apres_offre, p * (1 - hh / 100)))}


def heure(s):
    h, m = s.split(":")
    return int(h) * 3600 + int(m) * 60


def remise_hh(e):
    maintenant = datetime.fromisoformat(e["instant_utc"].replace("Z", "+00:00")).astimezone(
        ZoneInfo(e["fuseau"])
    )
    secondes = (maintenant.hour * 3600 + maintenant.minute * 60 + maintenant.second
                + maintenant.microsecond / 1_000_000)
    dow_courant = maintenant.isoweekday() % 7  # 0 = dimanche, comme extract(dow ...)
    dow_veille = (dow_courant + 6) % 7
    meilleure = 0
    for p in e["plages"]:
        if not p.get("actif", True):
            continue
        if p["categories"] and e["categorie"] not in p["categories"]:
            continue
        d, f = heure(p["debut"]), heure(p["fin"])
        franchit = d > f
        dow = dow_veille if franchit and secondes <= f else dow_courant
        if p["jours"] and dow not in p["jours"]:
            continue
        dedans = (d <= secondes <= f) if not franchit else (secondes >= d or secondes <= f)
        if dedans:
            meilleure = max(meilleure, p["pct"])
    return {"remise": meilleure}


FONCTIONS = {"total": total, "tva": tva, "repartition": repartition, "rapport": rapport,
             "prix": prix, "remise_hh": remise_hh, "parts": parts, "remise_qte": remise_qte,
             "remboursement_tva": remboursement_tva, "droits": droits}


def main():
    chemin = Path(__file__).with_name("cas-de-test.json")
    cas = json.loads(chemin.read_text(encoding="utf-8"))
    echecs = 0
    for c in cas["calculs"]:
        obtenu = FONCTIONS[c["fn"]](c["entree"])
        ok = obtenu == c["attendu"]
        if not ok:
            echecs += 1
        print(f"{'OK ' if ok else 'ÉCHEC'} {c['id']}" + ("  (divergence documentée)" if c.get("divergence") else ""))
        if not ok:
            print("   attendu :", c["attendu"])
            print("   obtenu  :", obtenu)
    # Contrôles croisés : la ventilation et la répartition somment EXACTEMENT le total.
    for c in cas["calculs"]:
        if "total_commande_pour_comparaison" in c:
            ref = c["total_commande_pour_comparaison"]
            if c["fn"] == "tva":
                t = sum(x["ttc"] for x in FONCTIONS["tva"](c["entree"]))
            else:
                t = sum(x["du"] for x in FONCTIONS["repartition"](c["entree"]))
            print(f"    {c['id']} : somme {t} contre total de commande {ref}")
            assert t == ref, f"{c['id']} : la somme ({t}) doit valoir le total ({ref})"
    n = len(cas["calculs"])
    print(f"\n{n - echecs}/{n} cas de calcul cohérents ; {len(cas['scenarios'])} scénarios non vérifiés (à traduire en tests Dart).")
    sys.exit(1 if echecs else 0)


if __name__ == "__main__":
    main()
