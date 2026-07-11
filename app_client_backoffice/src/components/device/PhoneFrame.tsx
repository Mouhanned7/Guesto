import styles from "./PhoneFrame.module.css";

/**
 * Mobile-first shell: the app fills the device viewport (100dvh). On desktop it
 * stays a centered mobile-width column — no device bezel, notch, or scaling.
 */
export default function PhoneFrame({ children }: { children: React.ReactNode }) {
  return (
    <div className={styles.stage}>
      <div className={styles.device}>{children}</div>
    </div>
  );
}
