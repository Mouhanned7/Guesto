import PhoneFrame from "@/components/device/PhoneFrame";

/** Wraps every client screen in the mobile viewport shell. */
export default function ClientLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return <PhoneFrame>{children}</PhoneFrame>;
}
