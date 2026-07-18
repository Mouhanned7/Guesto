import styles from "./PhoneFrame.module.css";

/**
 * Mobile-first shell: the app fills the device viewport (100dvh). On desktop it
 * becomes a centered mobile column on a Guesto-branded backdrop.
 */
export default function PhoneFrame({ children }: { children: React.ReactNode }) {
  return (
    <div className={styles.stage}>
      <div className={styles.brand} aria-hidden="true">
        <div className={styles.brandLogo}>🍽️</div>
        <span className={styles.brandName}>Guesto</span>
      </div>
      <div className={styles.device}>{children}</div>
      <p className={styles.tagline} aria-hidden="true">
        Scannez le QR code sur votre table pour commander depuis votre téléphone
      </p>
    </div>
  );
}
