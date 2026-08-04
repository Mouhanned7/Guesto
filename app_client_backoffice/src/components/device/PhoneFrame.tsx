import styles from "./PhoneFrame.module.css";

/**
 * Coque de l'App Client.
 *
 * Sur TÉLÉPHONE et TABLETTE — le cas réel, celui du QR scanné à table —
 * l'application occupe tout le viewport, en portrait comme en paysage.
 *
 * Sur ORDINATEUR, elle est présentée dans un cadre de téléphone centré :
 * étirée sur toute la largeur d'un écran de bureau, une interface conçue pour
 * 390 px devient illisible. Les seuils sont dans le module CSS, et écartent
 * explicitement le téléphone en paysage (large mais bas) — c'est ce cas qui
 * avait fait retirer l'ancienne coque.
 */
export default function PhoneFrame({ children }: { children: React.ReactNode }) {
  return (
    <div className={styles.stage}>
      <div className={styles.device}>{children}</div>
    </div>
  );
}
