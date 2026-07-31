/**
 * Squelette de contenu des back-offices (Owner et SuperAdmin), rendu par les
 * loading.tsx des panels pendant le rendu serveur d'une page : la coque
 * (sidebar + header) reste en place, seule la zone de contenu "pulse".
 * Forme générique — rangée de cartes KPI puis grands blocs — qui approxime
 * la plupart des écrans (dashboard, listes, tableaux).
 */
export default function PanelSkeleton() {
  const block = (height: number | string, flex?: number): React.CSSProperties => ({
    height,
    ...(flex ? { flex } : {}),
    borderRadius: 18,
    background: "#ECE8E4",
    animation: "loaderPulse 1.3s ease-in-out infinite",
  });

  return (
    <div aria-hidden style={{ display: "flex", flexDirection: "column", gap: 18 }}>
      <div style={{ display: "flex", gap: 18, flexWrap: "wrap" }}>
        <div style={{ ...block(108), flex: 1, minWidth: 160 }} />
        <div style={{ ...block(108), flex: 1, minWidth: 160 }} />
        <div style={{ ...block(108), flex: 1, minWidth: 160 }} />
        <div style={{ ...block(108), flex: 1, minWidth: 160 }} />
      </div>
      <div style={block(280)} />
      <div style={block(180)} />
    </div>
  );
}
