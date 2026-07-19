import AddServerForm from "@/components/admin/AddServerForm";

/** Recherche par code SRV-XXXX puis envoi d'invitation (voir AddServerForm). */
export default function AddServerPage() {
  return (
    <div style={{ position: "fixed", inset: 0, background: "rgba(23,19,28,.32)", display: "flex", alignItems: "center", justifyContent: "center", zIndex: 50 }}>
      <AddServerForm />
    </div>
  );
}
