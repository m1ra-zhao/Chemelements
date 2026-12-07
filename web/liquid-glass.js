/*!
 * liquid-glass.js — Apple-style liquid glass refraction for any element.
 * Source: https://github.com/deepika-builds/liquid-glass
 */
(function (global) {
  "use strict";

  const SVG_NS = "http://www.w3.org/2000/svg";
  let uid = 0;
  let svgDefs = null;

  const supported = (() => {
    const ua = navigator.userAgent;
    const isSafari = /Safari/.test(ua) && !/Chrome|Chromium|Edg/.test(ua);
    const isFirefox = /Firefox/.test(ua);
    if (isSafari || isFirefox) return false;
    if (!CSS.supports("backdrop-filter", "url(#lg)")) return false;
    try {
      const c = document.createElement("canvas");
      c.width = c.height = 4;
      c.getContext("2d").getImageData(0, 0, 1, 1);
      return true;
    } catch (_) {
      return false;
    }
  })();

  function ensureDefs() {
    if (svgDefs) return svgDefs;
    const svg = document.createElementNS(SVG_NS, "svg");
    svg.setAttribute("width", "0");
    svg.setAttribute("height", "0");
    svg.setAttribute("aria-hidden", "true");
    svg.style.position = "absolute";
    svgDefs = document.createElementNS(SVG_NS, "defs");
    svg.appendChild(svgDefs);
    document.body.appendChild(svg);
    return svgDefs;
  }

  function makeMap(w, h, radius, border, mapBlur) {
    const canvas = document.createElement("canvas");
    canvas.width = w;
    canvas.height = h;
    const ctx = canvas.getContext("2d");

    const gx = ctx.createLinearGradient(0, 0, w, 0);
    gx.addColorStop(0, "rgb(0,0,0)");
    gx.addColorStop(1, "rgb(255,0,0)");
    ctx.fillStyle = gx;
    ctx.fillRect(0, 0, w, h);

    const gy = ctx.createLinearGradient(0, 0, 0, h);
    gy.addColorStop(0, "rgb(0,0,0)");
    gy.addColorStop(1, "rgb(0,0,255)");
    ctx.globalCompositeOperation = "difference";
    ctx.fillStyle = gy;
    ctx.fillRect(0, 0, w, h);

    ctx.globalCompositeOperation = "source-over";
    const inset = border * Math.min(w, h);
    ctx.filter = "blur(" + mapBlur + "px)";
    ctx.fillStyle = "rgba(128,128,128,0.93)";
    ctx.beginPath();
    ctx.roundRect(inset, inset, w - inset * 2, h - inset * 2,
                  Math.max(radius - inset, 2));
    ctx.fill();
    ctx.filter = "none";
    return canvas.toDataURL();
  }

  function buildFilter(id, scales) {
    const filter = document.createElementNS(SVG_NS, "filter");
    filter.setAttribute("id", id);
    filter.setAttribute("x", "0");
    filter.setAttribute("y", "0");
    filter.setAttribute("width", "100%");
    filter.setAttribute("height", "100%");
    filter.setAttribute("color-interpolation-filters", "sRGB");

    const feImage = document.createElementNS(SVG_NS, "feImage");
    feImage.setAttribute("x", "0");
    feImage.setAttribute("y", "0");
    feImage.setAttribute("result", "map");
    feImage.setAttribute("preserveAspectRatio", "none");
    filter.appendChild(feImage);

    const keep = [
      "1 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 1 0",
      "0 0 0 0 0  0 1 0 0 0  0 0 0 0 0  0 0 0 1 0",
      "0 0 0 0 0  0 0 0 0 0  0 0 1 0 0  0 0 0 1 0",
    ];
    const channels = [];
    for (let i = 0; i < 3; i++) {
      const disp = document.createElementNS(SVG_NS, "feDisplacementMap");
      disp.setAttribute("in", "SourceGraphic");
      disp.setAttribute("in2", "map");
      disp.setAttribute("scale", scales[i]);
      disp.setAttribute("xChannelSelector", "R");
      disp.setAttribute("yChannelSelector", "B");
      disp.setAttribute("result", "d" + i);
      filter.appendChild(disp);

      const cm = document.createElementNS(SVG_NS, "feColorMatrix");
      cm.setAttribute("in", "d" + i);
      cm.setAttribute("type", "matrix");
      cm.setAttribute("values", keep[i]);
      cm.setAttribute("result", "c" + i);
      filter.appendChild(cm);
      channels.push("c" + i);
    }

    const blend1 = document.createElementNS(SVG_NS, "feBlend");
    blend1.setAttribute("in", channels[0]);
    blend1.setAttribute("in2", channels[1]);
    blend1.setAttribute("mode", "screen");
    blend1.setAttribute("result", "c01");
    filter.appendChild(blend1);

    const blend2 = document.createElementNS(SVG_NS, "feBlend");
    blend2.setAttribute("in", "c01");
    blend2.setAttribute("in2", channels[2]);
    blend2.setAttribute("mode", "screen");
    filter.appendChild(blend2);

    ensureDefs().appendChild(filter);
    return { filter, feImage };
  }

  function resolveRadius(el, w, h, override) {
    if (override != null) return override;
    const raw = getComputedStyle(el).borderTopLeftRadius || "0px";
    const v = parseFloat(raw) || 0;
    return raw.trim().endsWith("%") ? (v / 100) * Math.min(w, h) : v;
  }

  function liquidGlass(el, opts) {
    const o = Object.assign(
      { scale: -112, chroma: 6, border: 0.07, mapBlur: 12,
        blur: 3, saturate: 1.5, radius: null, fallbackBlur: 16 },
      opts
    );

    if (!supported) {
      const frosted = "blur(" + o.fallbackBlur + "px) saturate(" + o.saturate + ")";
      el.style.backdropFilter = frosted;
      el.style.webkitBackdropFilter = frosted;
      el.classList.add("lg-fallback");
      return { supported: false, refresh: function () {}, destroy: function () {
        el.style.backdropFilter = "";
        el.style.webkitBackdropFilter = "";
        el.classList.remove("lg-fallback");
      } };
    }

    const id = "lg-filter-" + (++uid);
    const scales = [o.scale, o.scale + o.chroma, o.scale + 2 * o.chroma];
    const parts = buildFilter(id, scales);

    function refresh() {
      const w = el.offsetWidth;
      const h = el.offsetHeight;
      if (!w || !h) return;
      const radius = resolveRadius(el, w, h, o.radius);
      parts.feImage.setAttribute("href", makeMap(w, h, radius, o.border, o.mapBlur));
      parts.feImage.setAttribute("width", w);
      parts.feImage.setAttribute("height", h);
    }

    refresh();
    el.style.backdropFilter =
      "url(#" + id + ") blur(" + o.blur + "px) saturate(" + o.saturate + ")";

    let timer = null;
    const ro = new ResizeObserver(function () {
      clearTimeout(timer);
      timer = setTimeout(refresh, 120);
    });
    ro.observe(el);

    return {
      supported: true,
      refresh: refresh,
      destroy: function () {
        ro.disconnect();
        clearTimeout(timer);
        parts.filter.remove();
        el.style.backdropFilter = "";
      },
    };
  }

  global.liquidGlass = liquidGlass;

  // Auto-wire Elements UI glass chrome + pointer-reactive sheen
  global.addEventListener("DOMContentLoaded", function () {
    document.addEventListener("pointermove", function (e) {
      const target = e.target && e.target.closest
        ? e.target.closest(".glass-btn, .pill-bar, .fc-calc-card")
        : null;
      if (!target) return;
      const rect = target.getBoundingClientRect();
      if (!rect.width || !rect.height) return;
      target.style.setProperty("--lg-mx", (((e.clientX - rect.left) / rect.width) * 100).toFixed(1) + "%");
      target.style.setProperty("--lg-my", (((e.clientY - rect.top) / rect.height) * 100).toFixed(1) + "%");
    }, { passive: true });

    const targets = [
      ["#mainNav", { scale: -38, chroma: 4, border: 0.16, mapBlur: 5, blur: 0.5, saturate: 1.75, fallbackBlur: 14 }],
      ["#ptModeBar", { scale: -36, chroma: 4, border: 0.16, mapBlur: 5, blur: 0.5, saturate: 1.7, fallbackBlur: 12 }],
      ["#ptKeyBox", { scale: -64, chroma: 5, border: 0.12, mapBlur: 8, blur: 0.5, saturate: 1.65, fallbackBlur: 14 }],
      ["#mbMiniPT", { scale: -88, chroma: 6, border: 0.08, mapBlur: 10, blur: 1, saturate: 1.6, fallbackBlur: 14 }],
      ["#mbAtomicPanel", { scale: -88, chroma: 6, border: 0.08, mapBlur: 10, blur: 1, saturate: 1.6, fallbackBlur: 14 }],
      ["#mbModeBar", { scale: -36, chroma: 4, border: 0.16, mapBlur: 5, blur: 0.5, saturate: 1.7, fallbackBlur: 12 }],
      ["#mbAtomicModeBar", { scale: -30, chroma: 3, border: 0.16, mapBlur: 4, blur: 0.5, saturate: 1.6, fallbackBlur: 10 }],
      ["#mbAtomEditBar", { scale: -36, chroma: 4, border: 0.16, mapBlur: 5, blur: 0.5, saturate: 1.7, fallbackBlur: 12 }],
      [".viewport-hint", { scale: -32, chroma: 4, border: 0.16, mapBlur: 4, blur: 0.5, saturate: 1.65, fallbackBlur: 12 }]
    ];
    const instances = [];
    targets.forEach(function ([sel, opts]) {
      const el = document.querySelector(sel);
      if (el) instances.push(liquidGlass(el, opts));
    });
    document.querySelectorAll(".glass-panel").forEach(function (panel) {
      if (panel.id === "mbMiniPT" || panel.id === "mbAtomicPanel") return;
      if (panel.offsetWidth <= 800 && panel.offsetHeight <= 800) {
        instances.push(liquidGlass(panel, { scale: -86, chroma: 5, border: 0.07, mapBlur: 11, blur: 1.5, saturate: 1.65, fallbackBlur: 16 }));
      }
    });
    document.querySelectorAll("#mainNav .nav-tab").forEach(function (tab) {
      tab.addEventListener("click", function () {
        requestAnimationFrame(function () {
          instances.forEach(function (g) { g.refresh(); });
        });
      });
    });
  });
})(window);
