// Set platform and theme state once, before the first paint.
// components/head.typ embeds this script before loading stylesheets.

import { themeKey } from "./shared/preference-keys.ts";

(() => {
  const platform = navigator.platform ?? "";
  document.documentElement.classList.toggle("mac", /Mac|iPhone|iPad/.test(platform));
  document.documentElement.classList.toggle("windows", /Win/i.test(platform) || /Windows/i.test(navigator.userAgent));

  const restoreTheme = () => {
    const meta = document.querySelector<HTMLMetaElement>('meta[name="color-scheme"]');
    if (!meta) return;
    try {
      const theme = localStorage.getItem(themeKey);
      meta.content = theme === "light" || theme === "dark" ? theme : "light dark";
    } catch { /* Browser storage is optional. Keep the current/system theme. */ }
  };
  restoreTheme();
  // History may restore a document older than a choice made on another page.
  // Ordinary pageshow does not repeat the parser-time initialization.
  addEventListener("pageshow", event => { if (event.persisted) restoreTheme(); });
})();
