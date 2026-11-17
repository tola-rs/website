(() => {
  const toc = document.querySelector<HTMLElement>(".page-toc");
  if (!toc) return;
  // Address-bar fragments can contain invalid percent escapes.
  const decodeHash = (hash: string): string | null => {
    try { return decodeURIComponent(hash.slice(1)); } catch { return null; }
  };
  type Entry = { link: HTMLAnchorElement; heading: HTMLElement; activationOffset: number };
  const entries: Entry[] = [...toc.querySelectorAll<HTMLAnchorElement>('a[href^="#"]')].flatMap((link) => {
    const id = decodeHash(link.hash);
    const heading = id === null ? null : document.getElementById(id);
    return heading ? [{ link, heading, activationOffset: 0 }] : [];
  });
  if (!entries.length) return;
  let isSticky = getComputedStyle(toc).position === "sticky";
  const keepVisible = (link: HTMLAnchorElement) => {
    if (!isSticky) return;
    const box = toc.getBoundingClientRect();
    const rect = link.getBoundingClientRect();
    const top = box.top + toc.clientTop;
    const bottom = top + toc.clientHeight;
    if (rect.top < top) toc.scrollTop += rect.top - top;
    else if (rect.bottom > bottom) toc.scrollTop += rect.bottom - bottom;
  };

  if (CSS.supports("scroll-target-group: auto")) {
    let current: HTMLAnchorElement | null = null;
    const syncAriaCurrent = () => {
      const target = toc.querySelector<HTMLAnchorElement>("a:target-current");
      if (target === current) return;
      current?.removeAttribute("aria-current");
      if (target) {
        target.setAttribute("aria-current", "true");
        keepVisible(target);
      }
      current = target;
    };
    addEventListener("resize", () => { isSticky = getComputedStyle(toc).position === "sticky"; });
    addEventListener("hashchange", syncAriaCurrent);
    if ("onscrollend" in window) {
      document.addEventListener("scrollend", syncAriaCurrent);
    } else {
      addEventListener("scroll", syncAriaCurrent, { passive: true });
    }
    syncAriaCurrent();
    return;
  }

  const measure = () => {
    isSticky = getComputedStyle(toc).position === "sticky";
    for (const entry of entries) {
      // Match the browser's fragment scroll margin.
      entry.activationOffset = (Number.parseFloat(getComputedStyle(entry.heading).scrollMarginTop) || 0) + 4;
    }
  };
  let active: Entry | undefined;
  let pinnedUntil = 0;
  const activate = (entry: Entry) => {
    if (entry === active) return;
    active?.link.removeAttribute("aria-current");
    entry.link.setAttribute("aria-current", "true");
    active = entry;
    // Keep the entry visible inside the sticky outline, never the page.
    keepVisible(entry.link);
  };
  // Hold the selected entry while the browser scrolls to its fragment.
  const pin = (hash: string) => {
    const id = decodeHash(hash);
    if (id === null) return;
    const entry = entries.find(({ heading }) => heading.id === id);
    if (!entry) return;
    pinnedUntil = performance.now() + 200;
    activate(entry);
  };
  const update = () => {
    if (performance.now() < pinnedUntil) return;
    const page = document.scrollingElement ?? document.documentElement;
    const gap = page.scrollHeight - page.scrollTop - page.clientHeight;
    let next = entries[0];
    if (page.scrollHeight - page.clientHeight > 4 && gap < 2) {
      // A short final section may never reach the activation offset.
      next = entries[entries.length - 1];
    } else {
      for (const entry of entries) {
        if (entry.heading.getBoundingClientRect().top <= entry.activationOffset) next = entry;
        else break;
      }
    }
    activate(next);
  };
  toc.addEventListener("click", (event) => {
    if (event.defaultPrevented || event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    const link = event.target instanceof Element ? event.target.closest<HTMLAnchorElement>('a[href^="#"]') : null;
    if (link) pin(link.hash);
  });
  addEventListener("hashchange", () => pin(location.hash));
  addEventListener("scroll", update, { passive: true });
  addEventListener("resize", () => { measure(); update(); });
  measure();
  if (location.hash) pin(location.hash);
  update();
})();
