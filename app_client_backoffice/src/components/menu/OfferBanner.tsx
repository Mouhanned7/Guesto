import { colors } from "@/lib/theme";

/** The orange "30% Off" promo card on Home. */
export default function OfferBanner({
  percent,
  title,
  image,
}: {
  percent: string;
  title: React.ReactNode;
  image: string;
}) {
  return (
    <div
      style={{
        margin: "14px 24px 0",
        height: 138,
        background: colors.brand,
        borderRadius: 24,
        position: "relative",
        overflow: "hidden",
        display: "flex",
        alignItems: "center",
        animation: "offerFloat 3.6s ease-in-out infinite",
        willChange: "transform",
      }}
    >
      <div style={{ paddingLeft: 24, color: "#fff", zIndex: 1 }}>
        <div style={{ font: "800 46px/1 var(--font)" }}>{percent}</div>
        <div style={{ font: "600 19px/1.2 var(--font)", marginTop: 6 }}>{title}</div>
      </div>
      <div
        style={{
          position: "absolute",
          right: 18,
          top: "50%",
          transform: "translateY(-50%)",
          width: 118,
          height: 118,
          borderRadius: "50%",
          overflow: "hidden",
          boxShadow: "0 8px 20px rgba(0,0,0,.2)",
          animation: "offerPulse 3s ease-in-out infinite",
        }}
      >
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={image} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
      </div>
      <div
        style={{
          position: "absolute",
          left: -30,
          bottom: -40,
          width: 160,
          height: 160,
          borderRadius: "50%",
          background: "rgba(255,255,255,.08)",
        }}
      />
      <div
        style={{
          position: "absolute",
          top: 0,
          bottom: 0,
          left: "-60%",
          width: "34%",
          background: "linear-gradient(110deg, transparent, rgba(255,255,255,.30), transparent)",
          transform: "skewX(-18deg)",
          animation: "offerShine 3.4s ease-in-out infinite",
          pointerEvents: "none",
        }}
      />
    </div>
  );
}
