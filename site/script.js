const paletteButtons = document.querySelectorAll("[data-palette]");

for (const button of paletteButtons) {
  button.addEventListener("click", () => {
    const palette = button.dataset.palette;
    document.body.dataset.palette = palette;
    document.querySelector("#palette-name").textContent = "Glow · " + palette[0].toUpperCase() + palette.slice(1);

    for (const candidate of paletteButtons) {
      const isActive = candidate === button;
      candidate.classList.toggle("is-active", isActive);
      candidate.setAttribute("aria-pressed", String(isActive));
    }
  });
}

const revealTargets = document.querySelectorAll(".reveal");
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

if (reducedMotion || !("IntersectionObserver" in window)) {
  for (const target of revealTargets) target.classList.add("is-visible");
} else {
  document.documentElement.classList.add("motion-ready");
  const observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        entry.target.classList.add("is-visible");
        observer.unobserve(entry.target);
      }
    },
    { rootMargin: "0px 0px -8%", threshold: 0.12 }
  );

  for (const target of revealTargets) observer.observe(target);
}
