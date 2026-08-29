"use client";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { searchAdmin, type SearchResults } from "@/lib/search-actions";

/**
 * Recherche globale de la barre du haut : input débouncé (~250 ms) + dropdown de
 * résultats groupés (produits, catégories, tables, commandes). Chaque résultat
 * renvoie vers l'écran concerné via les mêmes paramètres d'URL que les pages
 * (?produit=, ?cat=, ?table=, ?commande=). La server action `searchAdmin` fait
 * le filtrage RLS par restaurant côté serveur.
 */
export default function AdminSearch() {
  const [q, setQ] = useState("");
  const [results, setResults] = useState<SearchResults | null>(null);
  const [loading, setLoading] = useState(false);
  const [open, setOpen] = useState(false);
  const rootRef = useRef<HTMLDivElement>(null);
  // Évite d'afficher le résultat d'une requête périmée si une plus récente arrive.
  const reqIdRef = useRef(0);

  // Débounce : on interroge le serveur 250 ms après la dernière frappe.
  useEffect(() => {
    const term = q.trim();
    if (!term) {
      setResults(null);
      setLoading(false);
      return;
    }
    setLoading(true);
    const myReq = ++reqIdRef.current;
    const t = setTimeout(async () => {
      try {
        const r = await searchAdmin(term);
        if (reqIdRef.current === myReq) setResults(r);
      } finally {
        if (reqIdRef.current === myReq) setLoading(false);
      }
    }, 250);
    return () => clearTimeout(t);
  }, [q]);

  // Fermeture au clic extérieur / touche Échap.
  useEffect(() => {
    if (!open) return;
    const onDown = (e: MouseEvent) => {
      if (rootRef.current && !rootRef.current.contains(e.target as Node)) setOpen(false);
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") setOpen(false);
    };
    document.addEventListener("mousedown", onDown);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("mousedown", onDown);
      document.removeEventListener("keydown", onKey);
    };
  }, [open]);

  // Petit écran : le champ est remplacé par une LOUPE, et ne s'ouvre en pleine
  // largeur qu'au moment où l'on cherche. Un champ de 260 px ne tient pas dans
  // l'en-tête d'un téléphone à côté du logo et des notifications — c'est pour
  // cela qu'il avait été masqué en dessous de 1024 px, TABLETTE COMPRISE, et
  // la recherche devenait tout bonnement inaccessible en salle.
  const [deplie, setDeplie] = useState(false);
  const champRef = useRef<HTMLInputElement>(null);

  const close = () => {
    setOpen(false);
    setQ("");
    setResults(null);
    setDeplie(false);
  };

  const showPanel = open && q.trim().length > 0;

  // Le champ vient d'apparaître : on y met le curseur, sinon il faut viser une
  // seconde fois.
  useEffect(() => {
    if (deplie) champRef.current?.focus();
  }, [deplie]);

  return (
    <>
      {/* Bouton loupe — visible UNIQUEMENT sous 1024 px (cf. globals.css). */}
      <button
        type="button"
        className="admin-search-btn"
        onClick={() => {
          setDeplie(true);
          setOpen(true);
        }}
        aria-label="Rechercher un produit, une table, une commande"
        style={{ width: 42, height: 42, borderRadius: 12, border: "none", background: "#F5F3F1", cursor: "pointer", alignItems: "center", justifyContent: "center", flex: "none" }}
      >
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2">
          <circle cx="11" cy="11" r="7" />
          <path d="M21 21l-4-4" />
        </svg>
      </button>

      {/* Voile : il rend le reste du panel inerte et donne un endroit où taper
          pour refermer, le champ occupant alors toute la largeur. */}
      {deplie && (
        <div
          onClick={close}
          style={{ position: "fixed", inset: 0, background: "rgba(23,19,28,.28)", zIndex: 88 }}
        />
      )}

      <div
        ref={rootRef}
        className={deplie ? "admin-search admin-search-deplie" : "admin-search"}
        style={{ position: "relative", width: 260, flex: "none" }}
      >
      <div
        style={{
          width: "100%",
          height: 42,
          background: "#F5F3F1",
          borderRadius: 12,
          display: "flex",
          alignItems: "center",
          gap: 10,
          padding: "0 14px",
          border: showPanel ? `1.5px solid ${colors.brand}` : "1.5px solid transparent",
        }}
      >
        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#B0A8AE" strokeWidth="1.9">
          <circle cx="11" cy="11" r="7" />
          <path d="M21 21l-4-4" />
        </svg>
        <input
          ref={champRef}
          value={q}
          onChange={(e) => setQ(e.target.value)}
          onFocus={() => setOpen(true)}
          placeholder="Rechercher…"
          aria-label="Rechercher un produit, une table, une commande"
          style={{
            flex: 1,
            minWidth: 0,
            border: "none",
            outline: "none",
            background: "transparent",
            font: "500 13px var(--font)",
            color: "#1A1520",
          }}
        />
        {q && (
          <button
            type="button"
            onClick={close}
            aria-label="Effacer la recherche"
            style={{ border: "none", background: "transparent", cursor: "pointer", padding: 0, display: "flex", color: "#B0A8AE" }}
          >
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2">
              <path d="M6 6l12 12M18 6L6 18" />
            </svg>
          </button>
        )}
      </div>

      {showPanel && (
        <div
          className="admin-search-panel"
          style={{
            position: "absolute",
            top: "calc(100% + 8px)",
            right: 0,
            width: 380,
            maxHeight: 460,
            overflowY: "auto",
            background: "#fff",
            borderRadius: 16,
            border: "1px solid #ECE8E4",
            boxShadow: "0 22px 45px rgba(23,19,28,.16)",
            zIndex: 90,
            padding: 8,
            fontFamily: "var(--font)",
          }}
        >
          {loading && !results && (
            <div style={{ padding: "18px 12px", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
              Recherche…
            </div>
          )}

          {results && results.total === 0 && !loading && (
            <div style={{ padding: "22px 12px", textAlign: "center" }}>
              <div style={{ font: "600 13px var(--font)", color: "#5C5560" }}>Aucun résultat</div>
              <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 4 }}>
                Essayez un nom de produit, un numéro de table ou de commande.
              </div>
            </div>
          )}

          {results && results.products.length > 0 && (
            <Group label="Produits">
              {results.products.map((p) => (
                <Row key={p.id} href={p.href} onClick={close}>
                  <Thumb src={p.image} fallback="🍽️" />
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={ellipsis}>{p.name}</div>
                    <div style={{ font: "500 11px var(--font)", color: colors.brand }}>{price(p.price)}</div>
                  </div>
                  <span style={tag}>Produit</span>
                </Row>
              ))}
            </Group>
          )}

          {results && results.categories.length > 0 && (
            <Group label="Catégories">
              {results.categories.map((c) => (
                <Row key={c.id} href={c.href} onClick={close}>
                  <span style={{ width: 34, height: 34, borderRadius: 9, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center", flex: "none", fontSize: 16 }}>
                    {c.emoji || "🗂️"}
                  </span>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={ellipsis}>{c.name}</div>
                    <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>
                      {c.count} produit{c.count > 1 ? "s" : ""}
                    </div>
                  </div>
                  <span style={tag}>Catégorie</span>
                </Row>
              ))}
            </Group>
          )}

          {results && results.tables.length > 0 && (
            <Group label="Tables">
              {results.tables.map((t) => (
                <Row key={t.id} href={t.href} onClick={close}>
                  <span style={{ width: 34, height: 34, borderRadius: 9, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center", flex: "none", font: "800 13px var(--font)", color: "#1A1520" }}>
                    {t.label}
                  </span>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={ellipsis}>Table {t.label}</div>
                    <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>Voir l&apos;historique</div>
                  </div>
                  <span style={tag}>Table</span>
                </Row>
              ))}
            </Group>
          )}

          {results && results.orders.length > 0 && (
            <Group label="Commandes">
              {results.orders.map((o) => (
                <Row key={o.id} href={o.href} onClick={close}>
                  <span style={{ width: 34, height: 34, borderRadius: 9, background: "#FCEAE2", display: "flex", alignItems: "center", justifyContent: "center", flex: "none", font: "700 12px var(--font)", color: colors.brand }}>
                    #{o.number || "—"}
                  </span>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={ellipsis}>Commande #{o.number || "—"}</div>
                    <div style={{ font: "500 11px var(--font)", color: "#9A9299", textTransform: "capitalize" }}>
                      {o.table} · {o.status}
                    </div>
                  </div>
                  <span style={tag}>Commande</span>
                </Row>
              ))}
            </Group>
          )}
        </div>
      )}
      </div>
    </>
  );
}

const ellipsis: React.CSSProperties = {
  font: "600 13px var(--font)",
  color: "#1A1520",
  overflow: "hidden",
  textOverflow: "ellipsis",
  whiteSpace: "nowrap",
};

const tag: React.CSSProperties = {
  font: "600 10px var(--font)",
  color: "#9A9299",
  background: "#F5F3F1",
  padding: "3px 8px",
  borderRadius: 8,
  flex: "none",
};

function Group({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div style={{ marginBottom: 4 }}>
      <div style={{ font: "700 10px var(--font)", color: "#B0A8AE", letterSpacing: ".06em", padding: "8px 10px 4px" }}>
        {label.toUpperCase()}
      </div>
      {children}
    </div>
  );
}

function Row({ href, onClick, children }: { href: string; onClick: () => void; children: React.ReactNode }) {
  return (
    <Link
      href={href}
      onClick={onClick}
      style={{
        display: "flex",
        alignItems: "center",
        gap: 11,
        padding: "8px 10px",
        borderRadius: 11,
        textDecoration: "none",
      }}
    >
      {children}
    </Link>
  );
}

function Thumb({ src, fallback }: { src: string; fallback: string }) {
  if (!src)
    return (
      <span style={{ width: 34, height: 34, borderRadius: 9, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center", flex: "none", fontSize: 15 }}>
        {fallback}
      </span>
    );
  return (
    // eslint-disable-next-line @next/next/no-img-element
    <img src={src} alt="" loading="lazy" style={{ width: 34, height: 34, borderRadius: 9, objectFit: "cover", flex: "none" }} />
  );
}
