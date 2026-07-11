import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import HomeIndicator from "@/components/device/HomeIndicator";
import Icon from "@/components/ui/Icon";
import { ASSET, IMG } from "@/data/images";

const circles = [
  { left: 24, top: 60, size: 120, bg: "#d9a06a", img: IMG.curry, anim: "floatB 5.6s ease-in-out infinite" },
  { left: 124, top: 150, size: 185, bg: "#c8763c", img: IMG.biryani, anim: "floatA 7s ease-in-out infinite" },
  { right: 20, top: 84, size: 118, bg: "#7a4a2b", img: IMG.grill, anim: "floatC 6.4s ease-in-out -1s infinite" },
  { left: 22, top: 320, size: 74, bg: "#9c6a3c", img: IMG.noodles, anim: "floatC 4.8s ease-in-out infinite" },
  { left: 118, top: 402, size: 120, bg: "#7fae54", img: IMG.tacos, anim: "floatB 5.4s ease-in-out -2s infinite" },
  { right: 14, top: 348, size: 150, bg: "#5a3a22", img: IMG.shrimpNoodles, anim: "floatA 6.8s ease-in-out -1.5s infinite" },
] as const;

export default function WelcomePage() {
  return (
    <div style={{ position: "absolute", inset: 0, background: "#15100c", overflow: "hidden" }}>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={IMG.hero}
        alt=""
        style={{ position: "absolute", inset: 0, width: "100%", height: "100%", objectFit: "cover" }}
      />
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "linear-gradient(180deg, rgba(20,12,8,.55) 0%, rgba(20,12,8,.30) 35%, rgba(20,12,8,.55) 70%, rgba(15,9,6,.88) 100%)",
        }}
      />

      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={ASSET.logo}
        alt="Canari"
        style={{
          position: "absolute",
          left: "50%",
          top: 46,
          transform: "translateX(-50%)",
          width: 98,
          height: "auto",
          zIndex: 6,
          filter: "drop-shadow(0 6px 18px rgba(0,0,0,.55))",
        }}
      />

      <div style={{ position: "relative", zIndex: 5 }}>
        <StatusBar time="10:40" color="#fff" />
      </div>

      {/* scattered floating food circles */}
      <div style={{ position: "relative", height: 510 }}>
        {circles.map((c, i) => (
          <div
            key={i}
            style={{
              position: "absolute",
              left: "left" in c ? c.left : undefined,
              right: "right" in c ? c.right : undefined,
              top: c.top,
              width: c.size,
              height: c.size,
              borderRadius: "50%",
              background: c.bg,
              overflow: "hidden",
              boxShadow: "0 0 0 4px #fff, 0 20px 34px rgba(0,0,0,.5), 0 0 38px rgba(150,120,255,.28)",
              animation: c.anim,
              willChange: "transform",
            }}
          >
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={c.img} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
          </div>
        ))}
      </div>

      {/* text + buttons */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 40, padding: "0 30px", zIndex: 6 }}>
        <h1
          style={{
            margin: "0 0 20px",
            textAlign: "center",
            font: "800 34px/1.12 var(--font)",
            color: "#F4682E",
            textShadow: "0 2px 20px rgba(0,0,0,.45)",
          }}
        >
          Welcome to
          <br />
          CANARI !
        </h1>

        <div style={{ display: "flex", flexDirection: "column", alignItems: "stretch", gap: 14 }}>
          <Link
            href="/menu"
            style={{
              display: "grid",
              justifyItems: "center",
              color: "#fff",
              animation: "menuScale 2s ease-in-out infinite",
            }}
          >
            <span style={{ font: "700 18px var(--font)", letterSpacing: "2.4px" }}>
              &lt;&lt;&lt; View Menu &gt;&gt;&gt;
            </span>
          </Link>

          <Link
            href="/inscription"
            style={{
              position: "relative",
              overflow: "hidden",
              height: 60,
              borderRadius: 30,
              background: "rgba(255,255,255,.10)",
              backdropFilter: "blur(6px)",
              border: "1.5px solid rgba(255,255,255,.30)",
              display: "flex",
              alignItems: "center",
              gap: 12,
              padding: "0 18px",
              textAlign: "left",
            }}
          >
            <span
              style={{
                width: 38,
                height: 38,
                borderRadius: "50%",
                background: "#F4682E",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                flex: "0 0 auto",
                animation: "menuPulse 1.6s ease-in-out infinite",
              }}
            >
              <Icon name="gift" size={20} color="#fff" strokeWidth={2} />
            </span>
            <span style={{ display: "flex", flexDirection: "column", lineHeight: 1.25 }}>
              <span style={{ font: "700 15px var(--font)", color: "#fff" }}>Create an account</span>
              <span style={{ font: "500 11.5px var(--font)", color: "rgba(255,255,255,.75)" }}>
                Win more discounts &amp; coupons
              </span>
            </span>
          </Link>
        </div>
      </div>

      <HomeIndicator color="rgba(255,255,255,.85)" />
    </div>
  );
}
