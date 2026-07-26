import styles from "./PhoneFrame.module.css";

/**
 * Coque de l'App Client : l'application occupe tout le viewport, en portrait
 * comme en paysage (le client peut tourner son téléphone), et sur ordinateur.
 *
 * L'ancienne maquette « téléphone posé sur un fond de marque » (badge Guesto,
 * fond pêche, légende QR code, colonne 460px) a été retirée : elle enfermait
 * l'app dans une colonne étroite dès que la largeur dépassait 560px — donc en
 * paysage sur téléphone.
 */
export default function PhoneFrame({ children }: { children: React.ReactNode }) {
  return (
    <div className={styles.stage}>
      <div className={styles.device}>{children}</div>
    </div>
  );
}
