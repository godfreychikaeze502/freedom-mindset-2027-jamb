import type { Metadata, Viewport } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Freedom Mindset | 2027 JAMB Past Questions",
  description: "Prepare, practise, pass and succeed with Freedom Mindset.",
  manifest: "/manifest.webmanifest",
};
export const viewport: Viewport = { themeColor: "#0b1f4d" };

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en"><body>{children}</body></html>;
}
