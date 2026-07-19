"use client";

import { useState } from "react";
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
  grad: string;
  level: Level;
  icon: string;
  cat: Category;
  isNew?: boolean;
  soon?: boolean; // « bientôt disponible »
};

const GAMES: GameMeta[] = [
  // Solo — crédit de points quotidien
  { id: "spin", key: "spin", name: "Roue de la chance", reward: "Jusqu'à 500 pts", grad: "linear-gradient(135deg,#FFE2B0,#FBC02D)", level: "Facile", icon: "🎡", cat: "Solo" },
  { id: "scratch", key: "scratch", name: "Carte à gratter", reward: "Jusqu'à 150 pts", grad: "linear-gradient(135deg,#FFC9B3,#F4682E)", level: "Facile", icon: "🎁", cat: "Solo" },
  { id: "quiz", key: "quiz", name: "Quiz gourmand", reward: "Jusqu'à 200 pts", grad: "linear-gradient(135deg,#B9E0C6,#1F8A5B)", level: "Moyen", icon: "❓", cat: "Solo" },
  { id: "memory", key: "memory", name: "Jeu de mémoire", reward: "Jusqu'à 300 pts", grad: "linear-gradient(135deg,#B9CCF2,#2A6FDB)", level: "Moyen", icon: "🧠", cat: "Solo" },
  { id: "anagram", key: "anagram", name: "Anagramme culinaire", reward: "Jusqu'à 300 pts", grad: "linear-gradient(135deg,#F6C9A6,#E8814B)", level: "Moyen", icon: "🔤", cat: "Solo", isNew: true },
  { id: "taquin", key: "taquin", name: "Taquin culinaire", reward: "Jusqu'à 400 pts", grad: "linear-gradient(135deg,#C6B8E8,#8A4FBE)", level: "Difficile", icon: "🧩", cat: "Solo" },
  { id: "simon", key: "simon", name: "Séquence du chef", reward: "Jusqu'à 450 pts", grad: "linear-gradient(135deg,#F5B8C4,#E24C6E)", level: "Difficile", icon: "🎛️", cat: "Solo" },
  { id: "tower", key: "tower", name: "Empilage", reward: "Jusqu'à 500 pts", grad: "linear-gradient(135deg,#A6D8D2,#1F8A7E)", level: "Difficile", icon: "🧱", cat: "Solo" },

  // Enfants — jeux éducatifs (crédit de points quotidien)
  { id: "kidsquiz", key: "kidsquiz", name: "Quiz des petits", reward: "Jusqu'à 180 pts · fruits & légumes", grad: "linear-gradient(135deg,#FFD8A8,#FF922B)", level: "Facile", icon: "🍎", cat: "Enfants", isNew: true },
  { id: "kidsmath", key: "kidsmath", name: "Compte les ingrédients", reward: "Jusqu'à 180 pts · calcul", grad: "linear-gradient(135deg,#B2F2BB,#2F9E44)", level: "Facile", icon: "🔢", cat: "Enfants" },
  { id: "kidsabc", key: "kidsabc", name: "Abécédaire gourmand", reward: "Jusqu'à 180 pts · lettres", grad: "linear-gradient(135deg,#A5D8FF,#1C7ED6)", level: "Facile", icon: "🔤", cat: "Enfants" },

  // Multijoueur — en local, à la même table
  { id: "ludo", key: "ludo", name: "Ludo", reward: "Jusqu'à 200 pts · 2-4 joueurs", grad: "linear-gradient(135deg,#FFC078,#E8590C)", level: "Moyen", icon: "🎲", cat: "Multijoueur", isNew: true },
  { id: "tictactoe", key: "tictactoe", name: "Morpion en duo", reward: "Jusqu'à 180 pts · 2 joueurs / IA", grad: "linear-gradient(135deg,#D0BFFF,#7048E8)", level: "Facile", icon: "⭕", cat: "Multijoueur" },
  { id: "quizbattle", key: "quizbattle", name: "Quiz Battle", reward: "Jusqu'à 200 pts · duel", grad: "linear-gradient(135deg,#99E9F2,#1098AD)", level: "Moyen", icon: "⚔️", cat: "Multijoueur" },
];

const LEVEL_COLOR: Record<Level, string> = {
  Facile: "#1F8A5B",
  Moyen: "#C88A2A",
  Difficile: "#C4392B",
};

const FILTERS: ("Tous" | Category)[] = ["Tous", "Solo", "Enfants", "Multijoueur"];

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
    <div style={{ position: "absolute", inset: 0, background: `linear-gradient(180deg, ${colors.peachA} 0%, ${colors.peachB} 17%, #F6F5F4 30%)` }}>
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

        {/* hero → lance la roue */}
        <button
          onClick={() => setActive("spin")}
          style={{ display: "block", textAlign: "left", width: "calc(100% - 48px)", margin: "18px 24px 0", background: "#1f1733", borderRadius: 24, padding: 20, color: "#fff", position: "relative", overflow: "hidden", boxShadow: "0 12px 28px rgba(31,23,51,.32)", border: "none" }}
        >
          <div style={{ position: "absolute", right: -20, top: "50%", transform: "translateY(-50%)", width: 130, height: 130, borderRadius: "50%", background: "conic-gradient(#F4682E 0 60deg,#FBC02D 60deg 120deg,#1F8A5B 120deg 180deg,#2A6FDB 180deg 240deg,#F4682E 240deg 300deg,#FBC02D 300deg 360deg)", boxShadow: "0 0 0 6px rgba(255,255,255,.12)" }} />
          <div style={{ position: "absolute", right: 36, top: "50%", transform: "translateY(-50%)", width: 0, height: 0, borderLeft: "10px solid transparent", borderRight: "10px solid transparent", borderTop: "16px solid #fff" }} />
          <div style={{ position: "relative", maxWidth: 200 }}>
            <div style={{ font: "800 22px var(--font)" }}>Roue de la chance</div>
            <div style={{ font: "400 12px var(--font)", opacity: 0.82, marginTop: 6 }}>Un tour offert chaque jour · jusqu&apos;à 500 pts</div>
            <span style={{ display: "inline-block", marginTop: 16, height: 40, lineHeight: "40px", padding: "0 22px", borderRadius: 22, background: "#fff", color: "#1f1733", font: "700 13px var(--font)" }}>
              {played.has("spin") ? "Revenez demain" : "Jouer"}
            </span>
          </div>
        </button>

        {/* filtres par difficulté */}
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
                  borderRadius: 18,
                  border: "none",
                  cursor: "pointer",
                  background: on ? colors.brand : "#fff",
                  color: on ? "#fff" : "#7a7a7a",
                  font: "600 13px var(--font)",
                  boxShadow: on ? "0 6px 14px color-mix(in srgb, var(--brand, #F4682E) 30%, transparent)" : "0 4px 12px rgba(0,0,0,.05)",
                }}
              >
                {f}
              </button>
            );
          })}
        </div>

        <div style={{ padding: "20px 24px 0" }}>
          <span style={{ font: "700 17px var(--font)", color: colors.ink }}>Tous les jeux</span>
        </div>

        {/* grid */}
        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 16, padding: "16px 24px 0" }}>
          {visible.map((g) => {
            const done = g.key ? played.has(g.key) : false;
            return (
              <button
                key={g.id}
                onClick={() => {
                  if (g.soon || !g.key) {
                    toast(`« ${g.name} » arrive bientôt 🎮`);
                    return;
                  }
                  setActive(g.key);
                }}
                style={{ textAlign: "left", background: "#fff", borderRadius: 20, boxShadow: "0 8px 20px rgba(0,0,0,.07)", overflow: "hidden", border: "none", padding: 0, cursor: "pointer" }}
              >
                <div style={{ height: 96, background: g.grad, display: "flex", alignItems: "center", justifyContent: "center", position: "relative", opacity: done || g.soon ? 0.6 : 1 }}>
                  <span style={{ fontSize: 40, filter: "drop-shadow(0 4px 8px rgba(0,0,0,.2))" }}>{g.icon}</span>
                  {/* badge difficulté */}
                  <span style={{ position: "absolute", top: 8, left: 8, background: "rgba(255,255,255,.9)", color: LEVEL_COLOR[g.level], font: "700 10px var(--font)", padding: "3px 8px", borderRadius: 10 }}>
                    {g.level}
                  </span>
                  {g.soon ? (
                    <span style={{ position: "absolute", top: 8, right: 8, background: "#1f1733", color: "#fff", font: "700 10px var(--font)", padding: "3px 8px", borderRadius: 10 }}>
                      Bientôt
                    </span>
                  ) : g.isNew && !done ? (
                    <span style={{ position: "absolute", top: 8, right: 8, background: colors.brand, color: "#fff", font: "700 10px var(--font)", padding: "3px 8px", borderRadius: 10 }}>
                      NEW
                    </span>
                  ) : done ? (
                    <span style={{ position: "absolute", top: 8, right: 8, background: "rgba(0,0,0,.45)", color: "#fff", font: "600 10px var(--font)", padding: "3px 8px", borderRadius: 10 }}>
                      Joué ✓
                    </span>
                  ) : null}
                </div>
                <div style={{ padding: "12px 14px" }}>
                  <div style={{ font: "600 14px var(--font)", color: colors.ink }}>{g.name}</div>
                  <div style={{ font: "600 12px var(--font)", color: colors.brand, marginTop: 4 }}>{g.reward}</div>
                </div>
              </button>
            );
          })}
        </div>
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
          <div style={{ flex: 1, minHeight: 0, position: "relative" }}>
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
        </div>
      )}
    </div>
  );
}
