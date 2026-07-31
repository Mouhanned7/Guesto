"use client";

import { useMemo, useState, type ReactNode } from "react";
import { GameSessionProvider } from "./GameSessionContext";
import BackButton from "@/components/navigation/BackButton";
import Icon from "@/components/ui/Icon";
import StatusBar from "@/components/device/StatusBar";
import { colors } from "@/lib/theme";
import { useToast } from "@/components/ui/Toast";
import { claimGameReward, type GameKey, type ClaimResult } from "@/lib/game-actions";
import SpinWheel from "./SpinWheel";
import FoodQuiz from "./FoodQuiz";
import LuckyScratch from "./LuckyScratch";
import MemoryMatch from "./MemoryMatch";
import SlidePuzzle from "./SlidePuzzle";
import TowerStack from "./TowerStack";
import SimonChef from "./SimonChef";
import Anagram from "./Anagram";
import KidsQuiz from "./KidsQuiz";
import KidsCount from "./KidsCount";
import KidsAbc from "./KidsAbc";
import TicTacToe from "./TicTacToe";
import QuizBattle from "./QuizBattle";
import Ludo from "./Ludo";

type Level = "Facile" | "Moyen" | "Difficile";
type Category = "Solo" | "Enfants" | "Multijoueur";
export type GameMeta = {
  id: string;
  key?: GameKey; // seulement pour les jeux jouables (crédit de points)
  name: string;
  reward: string;
  level: Level;
  cat: Category;
  accent: string; // couleur d'accent du jeu (pastille d'icône)
  isNew?: boolean;
  soon?: boolean; // « bientôt disponible »
};

/**
 * Design professionnel : cartes HORIZONTALES pleine largeur (plus d'espace
 * par jeu), icônes vectorielles fines dans une pastille teintée à l'accent du
 * jeu, sections par catégorie, CTA discret. Ni émojis ni dégradés criards.
 */
const GAMES: GameMeta[] = [
  // Solo — crédit de points quotidien
  { id: "spin", key: "spin", name: "Roue de la chance", reward: "Jusqu'à 500 pts", level: "Facile", cat: "Solo", accent: "#F4682E" },
  { id: "scratch", key: "scratch", name: "Carte à gratter", reward: "Jusqu'à 150 pts", level: "Facile", cat: "Solo", accent: "#D9822B" },
  { id: "quiz", key: "quiz", name: "Quiz gourmand", reward: "Jusqu'à 200 pts", level: "Moyen", cat: "Solo", accent: "#1F8A5B" },
  { id: "memory", key: "memory", name: "Jeu de mémoire", reward: "Jusqu'à 300 pts", level: "Moyen", cat: "Solo", accent: "#2A6FDB" },
  { id: "anagram", key: "anagram", name: "Anagramme culinaire", reward: "Jusqu'à 300 pts", level: "Moyen", cat: "Solo", accent: "#C2593C", isNew: true },
  { id: "taquin", key: "taquin", name: "Taquin culinaire", reward: "Jusqu'à 400 pts", level: "Difficile", cat: "Solo", accent: "#8A4FBE" },
  { id: "simon", key: "simon", name: "Séquence du chef", reward: "Jusqu'à 450 pts", level: "Difficile", cat: "Solo", accent: "#E24C6E" },
  { id: "tower", key: "tower", name: "Empilage", reward: "Jusqu'à 500 pts", level: "Difficile", cat: "Solo", accent: "#1F8A7E" },

  // Enfants — jeux éducatifs (crédit de points quotidien)
  { id: "kidsquiz", key: "kidsquiz", name: "Quiz des petits", reward: "Jusqu'à 180 pts · fruits & légumes", level: "Facile", cat: "Enfants", accent: "#E8590C", isNew: true },
  { id: "kidsmath", key: "kidsmath", name: "Compte les ingrédients", reward: "Jusqu'à 180 pts · calcul", level: "Facile", cat: "Enfants", accent: "#2F9E44" },
  { id: "kidsabc", key: "kidsabc", name: "Abécédaire gourmand", reward: "Jusqu'à 180 pts · lettres", level: "Facile", cat: "Enfants", accent: "#1C7ED6" },

  // Multijoueur — en local, à la même table
  { id: "ludo", key: "ludo", name: "Ludo", reward: "Jusqu'à 200 pts · 2-4 joueurs", level: "Moyen", cat: "Multijoueur", accent: "#C4392B", isNew: true },
  { id: "tictactoe", key: "tictactoe", name: "Morpion en duo", reward: "Jusqu'à 180 pts · 2 joueurs / IA", level: "Facile", cat: "Multijoueur", accent: "#7048E8" },
  { id: "quizbattle", key: "quizbattle", name: "Quiz Battle", reward: "Jusqu'à 200 pts · duel", level: "Moyen", cat: "Multijoueur", accent: "#1098AD" },
];

const LEVEL_COLOR: Record<Level, string> = {
  Facile: "#1F8A5B",
  Moyen: "#C88A2A",
  Difficile: "#C4392B",
};

const FILTERS: ("Tous" | Category)[] = ["Tous", "Solo", "Enfants", "Multijoueur"];

/** Sections de la liste (titre + sous-titre) par catégorie. */
const SECTIONS: { cat: Category; title: string; caption: string }[] = [
  { cat: "Solo", title: "Défis solo", caption: "Un crédit de points par jour et par jeu" },
  { cat: "Enfants", title: "Coin des enfants", caption: "Jeux éducatifs autour de la cuisine" },
  { cat: "Multijoueur", title: "À plusieurs", caption: "Défiez vos convives à la même table" },
];

/** Icônes vectorielles fines (trait 1.7) — remplaçant les émojis. */
const GAME_ICONS: Record<string, ReactNode> = {
  spin: (
    <>
      <circle cx="12" cy="12" r="8.5" />
      <circle cx="12" cy="12" r="2.4" />
      <path d="M12 3.5v6M12 14.5v6M4.6 7.7l5.3 3M14.1 13.3l5.3 3M4.6 16.3l5.3-3M14.1 10.7l5.3-3" />
    </>
  ),
  scratch: (
    <>
      <rect x="4" y="9" width="16" height="11" rx="2" />
      <path d="M4 13.4h16M12 9v11" />
      <path d="M12 9C10.8 6.2 6.5 6 6.5 8.3 6.5 10 9.5 9.7 12 9zm0 0c1.2-2.8 5.5-3 5.5-.7 0 1.7-3 1.4-5.5.7z" />
    </>
  ),
  quiz: (
    <>
      <circle cx="12" cy="12" r="8.5" />
      <path d="M9.6 9.5a2.4 2.4 0 113.6 2.1c-.8.5-1.2 1-1.2 1.9v.4" />
      <path d="M12 16.6h.01" />
    </>
  ),
  memory: (
    <>
      <rect x="3.5" y="4.5" width="10" height="13" rx="2" />
      <rect x="10.5" y="6.5" width="10" height="13" rx="2" />
    </>
  ),
  anagram: (
    <>
      <rect x="3" y="9" width="5.4" height="5.4" rx="1.2" />
      <rect x="9.3" y="9" width="5.4" height="5.4" rx="1.2" />
      <rect x="15.6" y="9" width="5.4" height="5.4" rx="1.2" />
      <path d="M5.5 17.5h13" />
    </>
  ),
  taquin: (
    <>
      <rect x="4" y="4" width="16" height="16" rx="2.5" />
      <path d="M4 9.3h16M4 14.6h16M9.3 4v16M14.6 4v10.6" />
    </>
  ),
  simon: (
    <>
      <rect x="4" y="4" width="7" height="7" rx="2" />
      <rect x="13" y="4" width="7" height="7" rx="2" />
      <rect x="4" y="13" width="7" height="7" rx="2" />
      <rect x="13" y="13" width="7" height="7" rx="2" />
    </>
  ),
  tower: (
    <>
      <rect x="7" y="4" width="10" height="4.6" rx="1.4" />
      <rect x="5.5" y="9.8" width="13" height="4.6" rx="1.4" />
      <rect x="4" y="15.6" width="16" height="4.6" rx="1.4" />
    </>
  ),
  kidsquiz: (
    <>
      <path d="M12 7.8c2-2 5.4-1.6 6.9.9 1.8 3-.3 8.4-3.3 10.4-1.2.8-2.3.4-3.6.4s-2.4.4-3.6-.4C5.4 17.1 3.3 11.7 5.1 8.7c1.5-2.5 4.9-2.9 6.9-.9z" />
      <path d="M12 7.8V5.6c0-1.3 1-2.3 2.3-2.3" />
    </>
  ),
  kidsmath: (
    <>
      <rect x="5" y="3.5" width="14" height="17" rx="2.5" />
      <path d="M5 8.5h14" />
      <path d="M8.6 12.2h.01M12 12.2h.01M15.4 12.2h.01M8.6 16h.01M12 16h.01M15.4 16h.01" />
    </>
  ),
  kidsabc: (
    <>
      <path d="M12 6C10 4.2 6.5 4 4 5v13.5c2.5-1 6-.8 8 1 2-1.8 5.5-2 8-1V5c-2.5-1-6-.8-8 1z" />
      <path d="M12 6v13.5" />
    </>
  ),
  ludo: (
    <>
      <rect x="4.5" y="4.5" width="15" height="15" rx="3.5" />
      <path d="M8.5 8.5h.01M15.5 8.5h.01M12 12h.01M8.5 15.5h.01M15.5 15.5h.01" />
    </>
  ),
  tictactoe: (
    <>
      <path d="M4 9.3h16M4 14.6h16M9.3 4v16M14.6 4v16" />
      <circle cx="6.6" cy="6.6" r="1.5" />
      <path d="M16.3 16.3l2.6 2.6M18.9 16.3l-2.6 2.6" />
    </>
  ),
  quizbattle: <path d="M13 2.5L5 13.4h5.8L9.7 21.5l8.4-11.2h-5.9L13 2.5z" />,
};

function GameIcon({ id }: { id: string }) {
  return (
    <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
      {GAME_ICONS[id]}
    </svg>
  );
}

export default function GamesBoard({
  initialBalance,
  initialPlayed,
}: {
  initialBalance: number;
  initialPlayed: GameKey[];
}) {
  const toast = useToast();
  const [balance, setBalance] = useState(initialBalance);
  const [played, setPlayed] = useState<Set<GameKey>>(new Set(initialPlayed));
  const [active, setActive] = useState<GameKey | null>(null);
  const [filter, setFilter] = useState<(typeof FILTERS)[number]>("Tous");
  // Compteur de parties : sert de `key` au jeu affiché. L'incrémenter remonte
  // le composant à neuf — c'est le « Rejouer », sans avoir à écrire une remise
  // à zéro dans chacun des 14 jeux.
  const [round, setRound] = useState(0);

  const session = useMemo(
    () => ({
      replay: () => setRound((r) => r + 1),
      exit: () => setActive(null),
    }),
    [],
  );

  const handleWin = async (key: GameKey, score?: number): Promise<ClaimResult> => {
    const res = await claimGameReward(key, score);
    if (!res.error) {
      if (typeof res.balance === "number") setBalance(res.balance);
      setPlayed((prev) => new Set(prev).add(key));
    }
    return res;
  };

  const activeMeta = GAMES.find((g) => g.key === active) ?? null;
  const visible = filter === "Tous" ? GAMES : GAMES.filter((g) => g.cat === filter);

  return (
    <div style={{ position: "absolute", inset: 0, background: "#F6F5F4" }}>
      <div className="noscroll" style={{ position: "absolute", inset: 0, overflowY: "auto", paddingBottom: 30 }}>
        <StatusBar />

        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
          <BackButton size={40} />
          <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Jouer &amp; Gagner</span>
          <div style={{ display: "flex", alignItems: "center", gap: 5, height: 34, padding: "0 12px", borderRadius: 18, background: "#fff", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
            <Icon name="star" size={14} color={colors.star} />
            <span style={{ font: "700 12px var(--font)", color: colors.ink }}>{balance.toLocaleString("fr-FR")}</span>
          </div>
        </div>

        {/* héros sobre : carte sombre + anneau discret → lance la roue */}
        <button
          onClick={() => setActive("spin")}
          style={{ display: "block", textAlign: "left", width: "calc(100% - 48px)", margin: "18px 24px 0", background: "#17131C", borderRadius: 20, padding: "22px 20px", color: "#fff", position: "relative", overflow: "hidden", boxShadow: "0 14px 30px rgba(23,19,28,.25)", border: "none", cursor: "pointer" }}
        >
          {/* anneau graphique en retenue : segments neutres + un seul accent */}
          <div
            aria-hidden
            style={{
              position: "absolute",
              right: -34,
              top: "50%",
              transform: "translateY(-50%)",
              width: 148,
              height: 148,
              borderRadius: "50%",
              background:
                "conic-gradient(rgba(255,255,255,.14) 0 60deg, rgba(255,255,255,.05) 60deg 120deg, rgba(255,255,255,.10) 120deg 180deg, rgba(255,255,255,.04) 180deg 240deg, rgba(255,255,255,.08) 240deg 300deg, #F4682E 300deg 360deg)",
            }}
          />
          <div aria-hidden style={{ position: "absolute", right: -6, top: "50%", transform: "translateY(-50%)", width: 92, height: 92, borderRadius: "50%", background: "#17131C" }} />

          <div style={{ position: "relative", maxWidth: 210 }}>
            <div style={{ font: "600 11px var(--font)", letterSpacing: ".08em", color: "rgba(255,255,255,.55)" }}>JEU DU JOUR</div>
            <div style={{ font: "700 21px var(--font)", marginTop: 5 }}>Roue de la chance</div>
            <div style={{ font: "400 12.5px/1.5 var(--font)", color: "rgba(255,255,255,.65)", marginTop: 5 }}>
              Un tour offert chaque jour · jusqu&apos;à 500 pts
            </div>
            <span style={{ display: "inline-block", marginTop: 15, height: 40, lineHeight: "40px", padding: "0 22px", borderRadius: 12, background: colors.brand, color: "#fff", font: "700 13px var(--font)" }}>
              {played.has("spin") ? "Revenez demain" : "Jouer"}
            </span>
          </div>
        </button>

        {/* filtres par catégorie — chips neutres, état actif encre */}
        <div className="noscroll" style={{ display: "flex", gap: 10, padding: "20px 24px 0", overflowX: "auto" }}>
          {FILTERS.map((f) => {
            const on = f === filter;
            return (
              <button
                key={f}
                onClick={() => setFilter(f)}
                style={{
                  flex: "none",
                  height: 34,
                  padding: "0 16px",
                  borderRadius: 12,
                  border: on ? "1px solid #17131C" : "1px solid #E7E3DE",
                  cursor: "pointer",
                  background: on ? "#17131C" : "#fff",
                  color: on ? "#fff" : "#6b6570",
                  font: "600 13px var(--font)",
                }}
              >
                {f}
              </button>
            );
          })}
        </div>

        {/* liste horizontale par sections — chaque jeu occupe toute la largeur */}
        {SECTIONS.filter((s) => visible.some((g) => g.cat === s.cat)).map((section) => (
          <div key={section.cat}>
            <div style={{ padding: "22px 24px 0" }}>
              <div style={{ font: "700 16px var(--font)", color: colors.ink }}>{section.title}</div>
              <div style={{ font: "500 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>{section.caption}</div>
            </div>

            <div style={{ display: "flex", flexDirection: "column", gap: 10, padding: "12px 24px 0" }}>
              {visible
                .filter((g) => g.cat === section.cat)
                .map((g) => {
                  const done = g.key ? played.has(g.key) : false;
                  const muted = done || g.soon;
                  return (
                    <button
                      key={g.id}
                      onClick={() => {
                        if (g.soon || !g.key) {
                          toast(`« ${g.name} » arrive bientôt`);
                          return;
                        }
                        setActive(g.key);
                      }}
                      style={{
                        display: "flex",
                        alignItems: "center",
                        gap: 13,
                        textAlign: "left",
                        background: "#fff",
                        borderRadius: 16,
                        border: "1px solid #EFEBE7",
                        boxShadow: "0 6px 16px rgba(23,19,28,.04)",
                        padding: "12px 14px",
                        cursor: "pointer",
                        width: "100%",
                      }}
                    >
                      {/* pastille d'icône à l'accent du jeu */}
                      <div
                        style={{
                          width: 46,
                          height: 46,
                          borderRadius: 14,
                          background: muted ? "#F5F3F1" : `color-mix(in srgb, ${g.accent} 12%, #fff)`,
                          color: muted ? "#B0A8AE" : g.accent,
                          display: "flex",
                          alignItems: "center",
                          justifyContent: "center",
                          flex: "none",
                        }}
                      >
                        <GameIcon id={g.id} />
                      </div>

                      {/* nom + gain + difficulté */}
                      <div style={{ flex: 1, minWidth: 0 }}>
                        <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                          <span style={{ font: "600 14.5px var(--font)", color: muted ? "#9A9299" : colors.ink, whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>
                            {g.name}
                          </span>
                          {g.isNew && !done && !g.soon && (
                            <span style={{ flex: "none", background: `color-mix(in srgb, ${g.accent} 12%, #fff)`, color: g.accent, font: "700 9.5px var(--font)", padding: "3px 8px", borderRadius: 8 }}>
                              Nouveau
                            </span>
                          )}
                        </div>
                        <div style={{ font: "500 12px var(--font)", color: colors.inkMute, marginTop: 3, whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>
                          {g.reward}
                        </div>
                        <div style={{ display: "flex", alignItems: "center", gap: 6, marginTop: 5 }}>
                          <span style={{ width: 6, height: 6, borderRadius: "50%", background: LEVEL_COLOR[g.level], opacity: muted ? 0.45 : 1 }} />
                          <span style={{ font: "600 10.5px var(--font)", color: "#9A9299" }}>{g.level}</span>
                        </div>
                      </div>

                      {/* CTA : jouer / joué / bientôt */}
                      {g.soon ? (
                        <span style={{ flex: "none", background: "#F5F3F1", color: "#9A9299", font: "700 11px var(--font)", padding: "7px 12px", borderRadius: 11 }}>Bientôt</span>
                      ) : done ? (
                        <span style={{ flex: "none", background: "#E7F6EC", color: "#1F8A5B", font: "700 11px var(--font)", padding: "7px 12px", borderRadius: 11 }}>Joué ✓</span>
                      ) : (
                        <span
                          aria-hidden
                          style={{ flex: "none", width: 36, height: 36, borderRadius: 12, background: `color-mix(in srgb, ${g.accent} 12%, #fff)`, color: g.accent, display: "flex", alignItems: "center", justifyContent: "center" }}
                        >
                          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
                            <path d="M9 5l7 7-7 7" />
                          </svg>
                        </span>
                      )}
                    </button>
                  );
                })}
            </div>
          </div>
        ))}
      </div>

      {/* overlay plein écran du jeu sélectionné */}
      {activeMeta && (
        <div style={{ position: "absolute", inset: 0, background: "#15100c", zIndex: 30, display: "flex", flexDirection: "column" }}>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "16px 20px 8px" }}>
            <span style={{ font: "700 17px var(--font)", color: "#fff" }}>{activeMeta.name}</span>
            <button
              onClick={() => setActive(null)}
              aria-label="Fermer"
              style={{ width: 38, height: 38, borderRadius: "50%", background: "rgba(255,255,255,.12)", border: "none", color: "#fff", font: "600 18px var(--font)" }}
            >
              ✕
            </button>
          </div>
          {/* `key={round}` : « Rejouer » incrémente le compteur, ce qui
              remonte le jeu à neuf. `session` fournit les deux actions de fin
              de partie à <GameOutcome>, sans modifier les jeux eux-mêmes. */}
          <GameSessionProvider value={session}>
          <div key={round} style={{ flex: 1, minHeight: 0, position: "relative" }}>
            {active === "spin" && <SpinWheel alreadyPlayed={played.has("spin")} onWin={() => handleWin("spin")} />}
            {active === "quiz" && <FoodQuiz alreadyPlayed={played.has("quiz")} onWin={(score) => handleWin("quiz", score)} />}
            {active === "scratch" && <LuckyScratch alreadyPlayed={played.has("scratch")} onWin={() => handleWin("scratch")} />}
            {active === "memory" && <MemoryMatch alreadyPlayed={played.has("memory")} onWin={(score) => handleWin("memory", score)} />}
            {active === "taquin" && <SlidePuzzle alreadyPlayed={played.has("taquin")} onWin={(score) => handleWin("taquin", score)} />}
            {active === "tower" && <TowerStack alreadyPlayed={played.has("tower")} onWin={(score) => handleWin("tower", score)} />}
            {active === "simon" && <SimonChef alreadyPlayed={played.has("simon")} onWin={(score) => handleWin("simon", score)} />}
            {active === "anagram" && <Anagram alreadyPlayed={played.has("anagram")} onWin={(score) => handleWin("anagram", score)} />}
            {active === "kidsquiz" && <KidsQuiz alreadyPlayed={played.has("kidsquiz")} onWin={(score) => handleWin("kidsquiz", score)} />}
            {active === "kidsmath" && <KidsCount alreadyPlayed={played.has("kidsmath")} onWin={(score) => handleWin("kidsmath", score)} />}
            {active === "kidsabc" && <KidsAbc alreadyPlayed={played.has("kidsabc")} onWin={(score) => handleWin("kidsabc", score)} />}
            {active === "tictactoe" && <TicTacToe alreadyPlayed={played.has("tictactoe")} onWin={(score) => handleWin("tictactoe", score)} />}
            {active === "quizbattle" && <QuizBattle alreadyPlayed={played.has("quizbattle")} onWin={(score) => handleWin("quizbattle", score)} />}
            {active === "ludo" && <Ludo alreadyPlayed={played.has("ludo")} onWin={(score) => handleWin("ludo", score)} />}
          </div>
          </GameSessionProvider>
        </div>
      )}
    </div>
  );
}
