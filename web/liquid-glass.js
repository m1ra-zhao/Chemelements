// Real Apple-style Liquid Glass optics for the web (Chromium SVG feDisplacementMap + CSS fallback)
// Based on SDF bezel refraction with color-interpolation-filters="sRGB"
(() => {
  const isChromium = typeof navigator !== "undefined" && (
    (navigator.userAgentData && Array.isArray(navigator.userAgentData.brands) &&
      navigator.userAgentData.brands.some(b => /chrom|edge|opera|brave/i.test(b.brand))) ||
    (/Chrome|Chromium|Edg\//.test(navigator.userAgent) && !/OPR\/|Firefox|FxiOS/.test(navigator.userAgent))
  );

  const SVG_NS = "http://www.w3.org/2000/svg";
  let svgHost = null;
  let idSeq = 0;

  function ensureSvgHost() {
    if (svgHost) return svgHost;
    svgHost = document.createElementNS(SVG_NS, "svg");
    svgHost.setAttribute("width", "0");
    svgHost.setAttribute("height", "0");
    svgHost.setAttribute("aria-hidden", "true");
    svgHost.style.cssText = "position:fixed;width:0;height:0;pointer-events:none;opacity:0;";
    document.body.appendChild(svgHost);
    return svgHost;
  }

  function makeDisplacementMap(w, h, r, bezel) {
    const cw = Math.max(2, Math.round(w));
    const ch = Math.max(2, Math.round(h));
    const rad = Math.min(r, cw * 0.49, ch * 0.49);
    const bez = Math.min(bezel, cw * 0.45, ch * 0.45);
    const canvas = document.createElement("canvas");
    canvas.width = cw;
    canvas.height = ch;
    const ctx = canvas.getContext("2d");
    const img = ctx.createImageData(cw, ch);
    const data = img.data;

    const halfW = cw / 2;
    const halfH = ch / 2;
    const bx = halfW - rad;
    const by = halfH - rad;

    const sdf = (x, y) => {
      const qx = Math.abs(x - halfW) - bx;
      const qy = Math.abs(y - halfH) - by;
      return Math.hypot(Math.max(qx, 0), Math.max(qy, 0)) + Math.min(Math.max(qx, qy), 0) - rad;
    };

    for (let y = 0; y < ch; y++) {
      for (let x = 0; x < cw; x++) {
        const inset = -sdf(x, y);
        let dx = 0;
        let dy = 0;
        if (inset > 0 && inset < bez) {
          const nx = sdf(x + 1, y) - sdf(x - 1, y);
          const ny = sdf(x, y + 1) - sdf(x, y - 1);
          const len = Math.hypot(nx, ny) || 1;
          const t = 1 - inset / bez;
          const strength = t * t;
          dx = (-nx / len) * strength;
          dy = (-ny / len) * strength;
        }
        const i = (y * cw + x) * 4;
        data[i] = 128 + dx * 127;
        data[i + 1] = 128 + dy * 127;
        data[i + 2] = 128;
        data[i + 3] = 255;
      }
    }
    ctx.putImageData(img, 0, 0);
    return canvas.toDataURL();
  }

  function attachRefraction(el, opts = {}) {
    if (!el || !isChromium) return null;
    const scale = opts.scale ?? 42;
    const bezel = opts.bezel ?? 20;
    const host = ensureSvgHost();
    const fid = `lg-refract-${++idSeq}`;

    const filter = document.createElementNS(SVG_NS, "filter");
    filter.setAttribute("id", fid);
    filter.setAttribute("x", "0");
    filter.setAttribute("y", "0");
    filter.setAttribute("width", "100%");
    filter.setAttribute("height", "100%");
    filter.setAttribute("color-interpolation-filters", "sRGB");

    const feImg = document.createElementNS(SVG_NS, "feImage");
    feImg.setAttribute("x", "0");
    feImg.setAttribute("y", "0");
    feImg.setAttribute("preserveAspectRatio", "none");
    feImg.setAttribute("result", "map");

    const feDisp = document.createElementNS(SVG_NS, "feDisplacementMap");
    feDisp.setAttribute("in", "SourceGraphic");
    feDisp.setAttribute("in2", "map");
    feDisp.setAttribute("scale", String(scale));
    feDisp.setAttribute("xChannelSelector", "R");
    feDisp.setAttribute("yChannelSelector", "G");

    filter.appendChild(feImg);
    filter.appendChild(feDisp);
    host.appendChild(filter);

    let lastW = 0;
    let lastH = 0;
    let timer = null;

    const update = () => {
      const rect = el.getBoundingClientRect();
      const w = Math.round(rect.width);
      const h = Math.round(rect.height);
      if (w < 12 || h < 12 || w > 1200 || h > 900) return;
      if (w === lastW && h === lastH) return;
      lastW = w;
      lastH = h;

      const cs = getComputedStyle(el);
      const br = parseFloat(cs.borderTopLeftRadius) || 20;
      feImg.setAttribute("width", String(w));
      feImg.setAttribute("height", String(h));
      feImg.setAttribute("href", makeDisplacementMap(w, h, br, bezel));
      el.style.backdropFilter = `url(#${fid}) blur(3px) saturate(185%) brightness(1.03)`;
      el.style.webkitBackdropFilter = el.style.backdropFilter;
      el.classList.add("is-refracting");
    };

    const scheduleUpdate = () => {
      clearTimeout(timer);
      timer = setTimeout(update, 60);
    };

    update();
    const ro = typeof ResizeObserver !== "undefined" ? new ResizeObserver(scheduleUpdate) : null;
    if (ro) ro.observe(el);
    return { update, destroy: () => { ro?.disconnect(); filter.remove(); } };
  }

  function initPointerSheen() {
    document.addEventListener("pointermove", e => {
      const target = e.target && e.target.closest ? e.target.closest(".glass-btn, .pill-bar, .fc-calc-card") : null;
      if (!target) return;
      const rect = target.getBoundingClientRect();
      if (!rect.width || !rect.height) return;
      const mx = (((e.clientX - rect.left) / rect.width) * 100).toFixed(1) + "%";
      const my = (((e.clientY - rect.top) / rect.height) * 100).toFixed(1) + "%";
      target.style.setProperty("--lg-mx", mx);
      target.style.setProperty("--lg-my", my);
    }, { passive: true });
  }

  window.addEventListener("DOMContentLoaded", () => {
    initPointerSheen();
    if (!isChromium) return;
    // Apply real SVG bezel refraction to floating chrome controls
    const targets = [
      ["#mainNav", { scale: 46, bezel: 18 }],
      ["#ptKeyBox", { scale: 34, bezel: 18 }],
      ["#asNucleusCard", { scale: 36, bezel: 18 }],
      ["#asSpeedCard", { scale: 36, bezel: 16 }],
      ["#asConfigCard", { scale: 36, bezel: 18 }],
      ["#mbAtomEditBar", { scale: 32, bezel: 14 }]
    ];
    targets.forEach(([sel, opts]) => {
      const el = document.querySelector(sel);
      if (el) attachRefraction(el, opts);
    });
  });
})();
