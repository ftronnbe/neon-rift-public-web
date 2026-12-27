// Neon Rift's site: the store link and the start page's motion. No dependencies. Progressive enhancement only:
// without it everything still reads (stills instead of films).
// The App Store page. Fill in the link and flip LIVE.ios to true on launch day: until then the badge shows but does nothing,
// with "Coming soon". (Then also add <meta name="apple-itunes-app" content="app-id=..."> to every page for Safari's banner.)
const LINKS = { ios: "" };
const LIVE = { ios: false };
document.querySelectorAll("[data-store]").forEach((a) => {
  const k = a.dataset.store;
  if (LIVE[k] && LINKS[k]) { a.href = LINKS[k]; a.rel = "noopener"; }
  else { a.classList.add("soon-link"); a.removeAttribute("href"); a.setAttribute("role", "img"); a.setAttribute("aria-label", "Coming soon to the App Store"); }
});
document.querySelectorAll("[data-soon]").forEach((p) => { p.textContent = LIVE.ios ? "Free on iPhone" : "Coming soon to iPhone"; });

const root = document.documentElement;
const calm = matchMedia("(prefers-reduced-motion: reduce)");
const saver = !!navigator.connection?.saveData;
const $ = (q) => document.querySelector(q);
const IO = "IntersectionObserver" in window;

/* ---------- parallax, where CSS scroll timelines are missing (styles.css: @supports animation-timeline) ---------- */
(() => {
  if (window.CSS && CSS.supports && CSS.supports("animation-timeline: view()")) return;
  const cols = $(".cols"), mid = $(".col:nth-child(2)");
  const items = [...document.querySelectorAll(".par")].map((el) => ({ el, d: parseFloat(el.dataset.depth) || 0, top: el.closest(".hero") !== null, base: 0, h: 0, y: 0 }));
  if (!items.length && !cols) return;
  let vh = innerHeight, scale = 1, queued = false;
  const frame = () => {
    queued = false;
    for (const it of items) {
      let y = 0;
      if (!calm.matches) {
        if (it.top) y = scrollY < vh * 1.5 ? scrollY * it.d * scale : it.y;     // the hero: pinned to the top of the page
        else {
          const top = it.base - scrollY;
          if (top > vh + 200 || top + it.h < -200) continue;                    // off screen: leave it
          y = -((top + it.h / 2) - vh / 2) * it.d * scale;
        }
      }
      y = Math.round(y * 10) / 10;
      if (y !== it.y) { it.y = y; it.el.style.transform = y ? `translate3d(0,${y}px,0)` : ""; }
    }
    // the middle column of screenshots moves into line with the others (styles.css: @keyframes line-up)
    if (cols && mid) {
      let y = "";
      if (!calm.matches && innerWidth >= 700) {
        const t = Math.min(1, Math.max(0, (vh - cols.getBoundingClientRect().top) / (vh * 0.6))), e = t * t * (3 - 2 * t);
        y = `0 ${Math.round((40 - (40 + parseFloat(getComputedStyle(mid).marginTop)) * e) * 10) / 10}px`;
      }
      mid.style.translate = y;
    }
  };
  const measure = () => {
    vh = innerHeight;
    scale = innerWidth < 700 ? 0.65 : 1;
    for (const it of items) {
      const r = it.el.getBoundingClientRect();
      it.base = r.top + scrollY - it.y;     // where it would be with no shift
      it.h = r.height;
    }
    frame();
  };
  addEventListener("scroll", () => { if (!queued) { queued = true; requestAnimationFrame(frame); } }, { passive: true });
  addEventListener("resize", () => requestAnimationFrame(measure));
  addEventListener("load", measure);
  calm.addEventListener?.("change", measure);
  measure();
})();

/* ---------- the hero film: plays while on screen, a button pauses it; a still for reduced motion and data saver ---------- */
(() => {
  const film = $("#film"), ctl = $("#filmctl");
  if (!film) return;
  let paused = calm.matches || saver, seen = true;
  if (paused) film.preload = "none";
  const sync = () => {
    if (!paused && seen && !document.hidden) film.play()?.catch(() => {}); else film.pause();
    ctl.setAttribute("aria-pressed", String(paused));
    ctl.setAttribute("aria-label", paused ? "Play the film" : "Pause the film");
  };
  film.addEventListener("playing", () => film.classList.add("on"));
  ctl.hidden = false;
  ctl.addEventListener("click", () => { paused = !paused; sync(); });
  document.addEventListener("visibilitychange", sync);
  if (IO) new IntersectionObserver(([e]) => { seen = e.isIntersecting; sync(); }).observe(film.closest(".hero"));
  sync();
})();

/* ---------- the game in the phone: muted while on screen, with a Sound on button; ordinary controls for reduced motion and data saver ---------- */
(() => {
  const pv = $("#preview"), snd = $("#sound");
  if (!pv) return;
  if (calm.matches || saver || !IO) { pv.controls = true; pv.muted = false; return; }
  const label = snd.querySelector("span");
  const state = () => {
    snd.setAttribute("aria-pressed", String(!pv.muted));
    snd.setAttribute("aria-label", pv.muted ? "Sound on" : "Sound off");
    label.textContent = pv.muted ? "Sound on" : "Sound off";
  };
  snd.hidden = false;
  snd.addEventListener("click", () => { pv.muted = !pv.muted; if (!pv.muted && pv.paused) pv.play()?.catch(() => {}); });
  pv.addEventListener("volumechange", state);
  state();
  new IntersectionObserver(([e]) => {
    if (e.isIntersecting) { pv.preload = "auto"; pv.play()?.catch(() => {}); } else pv.pause();
  }, { threshold: 0.35 }).observe(pv);
})();

/* ---------- rise in ---------- */
if (IO && !calm.matches) {
  root.classList.add("rise");
  const io = new IntersectionObserver((es) => es.forEach((e) => { if (e.isIntersecting) { e.target.classList.add("in"); io.unobserve(e.target); } }), { rootMargin: "0px 0px -8% 0px" });
  document.querySelectorAll(".rv").forEach((el) => io.observe(el));
}

/* ---------- the big picture: a tapped screenshot ---------- */
(() => {
  const dlg = $("#big");
  if (!dlg || !dlg.showModal) return;
  const img = dlg.querySelector("img");
  document.querySelectorAll(".shot").forEach((b) => b.addEventListener("click", () => {
    img.src = b.dataset.full; img.alt = b.querySelector("img").alt; dlg.showModal();
  }));
  dlg.addEventListener("click", (e) => { if (e.target !== img) dlg.close(); });
})();
