import type { Metadata, Viewport } from "next";
import "./globals.css";
import { getStore } from "@/lib/server/db";
import { Appearance } from "@/lib/data/store";
import { Nav } from "@/components/Nav";

export const metadata: Metadata = {
  title: "Spendly",
  description: "Personal finance, offline and private.",
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  const appearance = getStore().snapshot.settings.appearance;
  // Dark mode: explicit setting wins; SYSTEM follows the OS preference via
  // a tiny inline script that avoids a flash of the wrong theme.
  const darkClass = appearance === Appearance.DARK ? "dark" : "";

  return (
    <html lang="en" className={darkClass} suppressHydrationWarning>
      <head>
        {appearance === Appearance.SYSTEM ? (
          <script
            dangerouslySetInnerHTML={{
              __html: `(function(){try{var m=window.matchMedia('(prefers-color-scheme: dark)');function apply(){document.documentElement.className=m.matches?'dark':'';}apply();m.addEventListener('change',apply);}catch(e){}})();`,
            }}
          />
        ) : null}
      </head>
      <body>
        <header className="app-header">
          <div className="app-header-inner">
            <span className="app-title">Spendly</span>
            <Nav />
          </div>
        </header>
        {children}
      </body>
    </html>
  );
}