// Faithful Apple-style Liquid Glass optics for the web (Chromium SVG feDisplacementMap + RGB prism fringe)
// Architecture:
// 1. Canvas displacement map: X/Y linear ramps + blurred 50%-gray inset rounded rect (smooth dome curvature)
// 2. SVG filter (sRGB): feImage -> 3 staggered feDisplacementMap passes (R/G/B) -> feColorMatrix -> feBlend screen
// 3. Automatic frosted-blur fallback on Safari/Firefox + pointer-reactive specular sheen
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

  function drawRoundedRect(ctx, x, y, w, h, r) {
    const rad = Math.min(r, w / 2, h / 2);
    ctx.beginPath();
    ctx.moveTo(x + rad, y);
    ctx.lineTo(x + w - rad, y);
    ctx.quadraticCurveTo(x + w, y, x + w, y + rad);
    ctx.lineTo(x + w, y + h - rad);
    ctx.quadraticCurveTo(x + w, y + h, x + w - rad, y + h);
    ctx.lineTo(x + rad, y + h);
    ctx.quadraticCurveTo(x, y + h, x, y + h - rad);
    ctx.lineTo(x, y + rad);
    ctx.quadraticCurveTo(x, y, x + rad, y);
    ctx.closePath();
  }

  // Exact author displacement map:
  // - Red left->right ramp (X) + Green top->bottom ramp (Y) combined with "difference"
  // - Blurred inset 50%-gray rounded rect neutralizes interior & creates smooth dome curvature at rim
  function makeDisplacementMap(w, h, radius, borderFrac, mapBlur) {
    const cw = Math.max(4, Math.round(w));
    const ch = Math.max(4, Math.round(h));
    const canvas = document.createElement("canvas");
    canvas.width = cw;
    canvas.height = ch;
    const ctx = canvas.getContext("2d");

    // 1. Neutral 50% gray base outside rounded shape
    ctx.fillStyle = "rgb(128, 128, 128)";
    ctx.fillRect(0, 0, cw, ch);

    // 2. X ramp (Red 0 -> 255) & Y ramp (Green 0 -> 255) combined via difference
    const offX = document.createElement("canvas");
    offX.width = cw; offX.height = ch;
    const ctxX = offX.getContext("2d");
    const gX = ctxX.createLinearGradient(0, 0, cw, 0);
    gX.addColorStop(0, "rgb(0, 0, 0)");
    gX.addColorStop(1, "rgb(255, 0, 0)");
    ctxX.fillStyle = gX;
    ctxX.fillRect(0, 0, cw, ch);

    const gY = ctx.createLinearGradient(0, 0, 0, ch);
    gY.addColorStop(0, "rgb(0, 0, 0)");
    gY.addColorStop(1, "rgb(0, 255, 0)");
    ctx.fillStyle = gY;
    ctx.fillRect(0, 0, cw, ch);

    ctx.globalCompositeOperation = "difference";
    ctx.drawImage(offX, 0, 0);
    ctx.globalCompositeOperation = "source-over";

    // 3. Blurred inset 50%-gray rounded rect to confine refraction to a smooth curved bezel
    const inset = Math.max(3, Math.min(cw, ch) * borderFrac);
    const iw = Math.max(2, cw - inset * 2);
    const ih = Math.max(2, ch - inset * 2);
    const ir = Math.max(2, radius - inset * 0.6);

    ctx.save();
    ctx.filter = `blur(${mapBlur}px)`;
    ctx.fillStyle = "rgb(128, 128, 128)";
    drawRoundedRect(ctx, inset, inset, iw, ih, ir);
    ctx.fill();
    ctx.restore();

    return canvas.toDataURL();
  }

  function buildFilter(fid, opts) {
    const scale = opts.scale ?? -96;
    const chroma = opts.chroma ?? 5;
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
    filter.appendChild(feImg);

    const channels = [
      { id: "r", scale: scale, matrix: "1 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 1 0" },
      { id: "g", scale: scale + chroma, matrix: "0 0 0 0 0  0 1 0 0 0  0 0 0 0 0  0 0 0 1 0" },
      { id: "b", scale: scale + chroma * 2, matrix: "0 0 0 0 0  0 0 0 0 0  0 0 1 0 0  0 0 0 1 0" }
    ];

    channels.forEach(ch => {
      const disp = document.createElementNS(SVG_NS, "feDisplacementMap");
      disp.setAttribute("in", "SourceGraphic");
      disp.setAttribute("in2", "map");
      disp.setAttribute("scale", String(ch.scale));
      disp.setAttribute("xChannelSelector", "R");
      disp.setAttribute("yChannelSelector", "G");
      disp.setAttribute("result", `disp_${ch.id}`);
      filter.appendChild(disp);

      const cm = document.createElementNS(SVG_NS, "feColorMatrix");
      cm.setAttribute("type", "matrix");
      cm.setAttribute("in", `disp_${ch.id}`);
      cm.setAttribute("values", ch.matrix);
      cm.setAttribute("result", `ch_${ch.id}`);
      filter.appendChild(cm);
    });

    const blend1 = document.createElementNS(SVG_NS, "feBlend");
    blend1.setAttribute("in", "ch_r");
    blend1.setAttribute("in2", "ch_g");
    blend1.setAttribute("mode", "screen");
    blend1.setAttribute("result", "rg");
    filter.appendChild(blend1);

    const blend2 = document.createElementNS(SVG_NS, "feBlend");
    blend2.setAttribute("in", "rg");
    blend2.setAttribute("in2", "ch_b");
    blend2.setAttribute("mode", "screen");
    filter.appendChild(blend2);

    return { filter, feImg };
  }

  function attachRefraction(el, opts = {}) {
    if (!el || !isChromium) return null;
    const borderFrac = opts.border ?? 0.08;
    const mapBlur = opts.mapBlur ?? 12;
    const blur = opts.blur ?? 3;
    const saturate = opts.saturate ?? 1.65;
    const host = ensureSvgHost();
    const fid = `lg-refract-${++idSeq}`;
    const { filter, feImg } = buildFilter(fid, opts);
    host.appendChild(filter);

    let lastW = 0;
    let lastH = 0;
    let timer = null;

    const update = () => {
      const rect = el.getBoundingClientRect();
      const w = Math.round(rect.width);
      const h = Math.round(rect.height);
      if (w < 16 || h < 16 || w > 1200 || h > 900) return;
      if (w === lastW && h === lastH) return;
      lastW = w;
      lastH = h;

      const cs = getComputedStyle(el);
      const br = parseFloat(cs.borderTopLeftRadius) || 24;
      feImg.setAttribute("width", String(w));
      feImg.setAttribute("height", String(h));
      feImg.setAttribute("href", makeDisplacementMap(w, h, br, borderFrac, mapBlur));
      const bf = `url(#${fid}) blur(${blur}px) saturate(${saturate})`;
      el.style.backdropFilter = bf;
      el.style.webkitBackdropFilter = bf;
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
    const targets = [
      ["#mainNav", { scale: -86, chroma: 5, border: 0.08, mapBlur: 11, blur: 3, saturate: 1.6 }],
      ["#ptKeyBox", { scale: -72, chroma: 4, border: 0.08, mapBlur: 10, blur: 3, saturate: 1.5 }],
      ["#asNucleusCard", { scale: -76, chroma: 4, border: 0.08, mapBlur: 10, blur: 3, saturate: 1.55 }],
      ["#asSpeedCard", { scale: -72, chroma: 4, border: 0.08, mapBlur: 10, blur: 3, saturate: 1.55 }],
      ["#asConfigCard", { scale: -76, chroma: 4, border: 0.08, mapBlur: 10, blur: 3, saturate: 1.55 }],
      ["#mbAtomEditBar", { scale: -68, chroma: 4, border: 0.08, mapBlur: 9, blur: 3, saturate: 1.55 }]
    ];
    targets.forEach(([sel, opts]) => {
      const el = document.querySelector(sel);
      if (el) attachRefraction(el, opts);
    });
  });
})();
