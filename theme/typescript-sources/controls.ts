import { themeKey } from "./shared/preference-keys.ts";
import { navigationGroupKey, restoreGroups } from "./shared/navigation-state.ts";

(() => {
  const root = document.documentElement;
  // Scroll can leave a stationary pointer over a preview as its anchor moves.
  document.addEventListener("scroll", () => {
    root.toggleAttribute("data-link-preview-scrolled", true);
  }, { capture: true, passive: true });
  document.addEventListener("pointermove", () => {
    root.removeAttribute("data-link-preview-scrolled");
  }, { passive: true });

  const save = (key: string, value: string) => {
    try { localStorage.setItem(key, value); } catch { /* Preferences also work without storage. */ }
  };
  const remove = (key: string) => {
    try { localStorage.removeItem(key); } catch { /* Preferences also work without storage. */ }
  };
  const themeMeta = document.querySelector<HTMLMetaElement>('meta[name="color-scheme"]');
  const darkScheme = matchMedia("(prefers-color-scheme: dark)");
  for (const button of document.querySelectorAll<HTMLButtonElement>("[data-theme-toggle]")) {
    button.addEventListener("click", () => {
      if (!themeMeta) return;
      const systemDark = darkScheme.matches;
      const isDark = themeMeta.content === "dark" || (themeMeta.content !== "light" && systemDark);
      const target = isDark ? "light" : "dark";
      const system = systemDark ? "dark" : "light";
      if (target === system) {
        remove(themeKey);
        themeMeta.content = "light dark";
      } else {
        save(themeKey, target);
        themeMeta.content = target;
      }
    });
    button.disabled = false;
  }
  addEventListener("storage", event => {
    if (event.key !== themeKey || !themeMeta) return;
    themeMeta.content = event.newValue === "light" || event.newValue === "dark" ? event.newValue : "light dark";
  });

  for (const navigation of document.querySelectorAll<HTMLElement>("[data-navigation-base]")) {
    // A queued toggle event can arrive after the browser restores a page.
    const observer = new MutationObserver(records => {
      for (const record of records) {
        const disclosure = record.target as HTMLDetailsElement;
        if (disclosure.dataset.navigationGroup) {
          save(navigationGroupKey(navigation, disclosure.dataset.navigationGroup), String(disclosure.open));
        }
      }
    });
    const restoreNavigation = () => {
      // Drop pending mutations from the history snapshot before restoring saved choices.
      observer.disconnect();
      restoreGroups(navigation);
      observer.observe(navigation, { subtree: true, attributeFilter: ["open"] });
    };
    restoreNavigation();
    addEventListener("pageshow", event => { if (event.persisted) restoreNavigation(); });
  }

  // Animate reader actions on summaries, including keyboard activation.
  document.addEventListener("click", event => {
    const summary = event.target instanceof Element ? event.target.closest("summary") : null;
    const disclosure = summary?.parentElement;
    if (disclosure instanceof HTMLDetailsElement) disclosure.dataset.disclosureAnimate = "";
  });
})();
