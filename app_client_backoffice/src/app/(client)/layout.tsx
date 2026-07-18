import PhoneFrame from "@/components/device/PhoneFrame";
import { ToastProvider } from "@/components/ui/Toast";

/** Wraps every client screen in the mobile viewport shell. */
export default function ClientLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <PhoneFrame>
      <ToastProvider>{children}</ToastProvider>
    </PhoneFrame>
  );
}
