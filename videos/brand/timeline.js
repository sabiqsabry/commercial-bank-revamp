// Deterministic animation helpers. Every animation spans the whole video with fill "both",
// so the renderer can seek to any frame in any order.
(() => {
  const D = Number(document.getElementById("root").dataset.duration);
  const clamp = (t) => Math.min(Math.max(t / D, 0), 1);
  function animate(el, frames) {
    // frames: [[seconds, {css}]], in time order
    const keys = frames.map(([t, css]) => ({ offset: clamp(t), ...css }));
    keys.unshift({ ...keys[0], offset: 0 });
    keys.push({ ...keys[keys.length - 1], offset: 1 });
    el.animate(keys, { duration: D * 1000, fill: "both" }).pause();
  }
  const num = (el, k) => Number(el.dataset[k]);
  document.querySelectorAll("[data-from]").forEach((el) => {
    const a = num(el, "from"), b = num(el, "to"), f = 0.3;
    // later scenes paint on top, so only the incoming scene needs to fade
    animate(el, [[a - f, { opacity: 0 }], [a, { opacity: 1 }], [b, { opacity: 1 }], [b + 0.001, { opacity: 0 }]]);
  });
  document.querySelectorAll("[data-rise]").forEach((el) => {
    const a = num(el, "rise");
    animate(el, [[a, { opacity: 0, translate: "0 16px" }], [a + 0.45, { opacity: 1, translate: "0 0" }]]);
  });
  document.querySelectorAll("[data-push]").forEach((el) => {
    const [a, b] = el.dataset.push.split(",").map(Number);
    animate(el, [[a, { scale: "1" }], [b, { scale: "1.04" }]]);
  });
  document.querySelectorAll("[data-reveal]").forEach((el) => {
    const a = num(el, "reveal");
    animate(el, [[a, { clipPath: "polygon(0 0, 0 0, -20% 100%, 0 100%)" }], [a + 1.2, { clipPath: "polygon(0 0, 120% 0, 100% 100%, 0 100%)" }]]);
  });
  document.querySelectorAll("[data-tap]").forEach((el) => {
    const a = num(el, "tap");
    animate(el, [[a - 0.05, { opacity: 0, scale: "1.3" }], [a, { opacity: 1, scale: "1" }], [a + 0.3, { opacity: 0, scale: "1" }]]);
  });
  document.querySelectorAll("[data-wipe]").forEach((el) => {
    const a = num(el, "wipe");
    animate(el, [[a - 0.45, { transform: "translateX(-2600px)" }], [a + 0.45, { transform: "translateX(2000px)" }]]);
  });
})();
