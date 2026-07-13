import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import { colors } from "@/lib/theme";
import { getRestaurant } from "@/data/restaurant";

type Bubble = { from: "them" | "me"; text: string; time: string };

const messages: Bubble[] = [
  { from: "them", text: "Hi! Welcome to Le Canari 👋 How can we help you today?", time: "10:32" },
  { from: "me", text: "Hi, is table 14 still reserved for tonight?", time: "10:33" },
  { from: "them", text: "Yes! Table 14 is reserved at 8:00 PM for 2 guests. See you soon!", time: "10:34" },
  { from: "me", text: "Perfect, thank you!", time: "10:34" },
];

export default async function MessagesPage() {
  const restaurant = await getRestaurant();
  return (
    <div style={{ position: "absolute", inset: 0, background: "#F6F5F4" }}>
      {/* white header band */}
      <div style={{ position: "absolute", top: 0, left: 0, right: 0, height: 118, background: "#fff", boxShadow: "0 4px 18px rgba(0,0,0,.05)" }} />

      <div style={{ position: "relative" }}>
        <StatusBar />
        <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 24px 0" }}>
          <BackButton size={40} />
          <div style={{ width: 44, height: 44, borderRadius: "50%", background: "#1f1f1f", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={restaurant.logo} alt={restaurant.name} style={{ width: 30, height: "auto" }} />
          </div>
          <div style={{ flex: 1 }}>
            <div style={{ font: "700 16px var(--font)", color: colors.ink }}>{restaurant.name}</div>
            <div style={{ display: "flex", alignItems: "center", gap: 5, marginTop: 1 }}>
              <span style={{ width: 7, height: 7, borderRadius: "50%", background: "#1F8A5B" }} />
              <span style={{ font: "400 12px var(--font)", color: "#1F8A5B" }}>Online now</span>
            </div>
          </div>
          <div style={{ width: 40, height: 40, borderRadius: "50%", background: colors.peachB, display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke={colors.brand} strokeWidth="1.8">
              <path d="M22 16.9v3a2 2 0 01-2.2 2 19.8 19.8 0 01-8.6-3 19.5 19.5 0 01-6-6 19.8 19.8 0 01-3-8.6A2 2 0 014.1 2h3a2 2 0 012 1.7c.1.9.3 1.8.7 2.7a2 2 0 01-.5 2.1L8.1 9.9a16 16 0 006 6l1.4-1.2a2 2 0 012.1-.5c.9.4 1.8.6 2.7.7a2 2 0 011.7 2z" />
            </svg>
          </div>
        </div>
      </div>

      {/* thread */}
      <div className="noscroll" style={{ position: "absolute", top: 130, left: 0, right: 0, bottom: 88, overflowY: "auto", padding: "18px 20px 0" }}>
        <div style={{ textAlign: "center", marginBottom: 18 }}>
          <span style={{ font: "500 11px var(--font)", color: colors.inkMute, background: "#EAE7E4", padding: "5px 12px", borderRadius: 12 }}>Today</span>
        </div>

        {messages.map((m, i) => {
          const me = m.from === "me";
          return (
            <div key={i} style={{ display: "flex", justifyContent: me ? "flex-end" : "flex-start", marginBottom: 12 }}>
              <div
                style={{
                  maxWidth: "76%",
                  background: me ? colors.brand : "#fff",
                  color: me ? "#fff" : "#333",
                  borderRadius: me ? "18px 18px 5px 18px" : "18px 18px 18px 5px",
                  padding: "11px 14px",
                  font: "400 13px/1.45 var(--font)",
                  boxShadow: me ? "0 5px 14px rgba(244,104,46,.28)" : "0 3px 10px rgba(0,0,0,.05)",
                }}
              >
                {m.text}
                <div style={{ font: "400 10px var(--font)", color: me ? "rgba(255,255,255,.7)" : "#b5b5b5", marginTop: 5, textAlign: me ? "right" : "left" }}>
                  {m.time}
                </div>
              </div>
            </div>
          );
        })}

        {/* typing */}
        <div style={{ display: "flex", justifyContent: "flex-start" }}>
          <div style={{ background: "#fff", borderRadius: "18px 18px 18px 5px", padding: "13px 16px", boxShadow: "0 3px 10px rgba(0,0,0,.05)", display: "flex", gap: 4 }}>
            <span style={{ width: 7, height: 7, borderRadius: "50%", background: "#cfcfcf" }} />
            <span style={{ width: 7, height: 7, borderRadius: "50%", background: "#cfcfcf" }} />
            <span style={{ width: 7, height: 7, borderRadius: "50%", background: "#cfcfcf" }} />
          </div>
        </div>
      </div>

      {/* input bar */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "12px 18px 26px", background: "#F6F5F4", display: "flex", alignItems: "center", gap: 10 }}>
        <div style={{ width: 44, height: 44, borderRadius: "50%", background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.06)", flex: "none" }}>
          <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke={colors.brand} strokeWidth="2" strokeLinecap="round">
            <path d="M12 5v14M5 12h14" />
          </svg>
        </div>
        <div style={{ flex: 1, height: 46, background: "#fff", borderRadius: 23, display: "flex", alignItems: "center", padding: "0 18px", boxShadow: "0 4px 12px rgba(0,0,0,.05)" }}>
          <span style={{ font: "400 13px var(--font)", color: "#aaa" }}>Type a message...</span>
        </div>
        <div style={{ width: 46, height: 46, borderRadius: "50%", background: colors.brand, display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 8px 18px rgba(244,104,46,.35)", flex: "none" }}>
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
            <path d="M22 2L11 13" />
            <path d="M22 2l-7 20-4-9-9-4 20-7z" />
          </svg>
        </div>
      </div>
    </div>
  );
}
