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
    // WebKit and Firefox can parse url() without refracting the backdrop.
    if (!/Chrome\/|Chromium\//.test(ua)) return false;
    if (!global.CSS?.supports("backdrop-filter", "url(#lg)") || !global.ResizeObserver) return false;
    try {
      const c = document.createElement("canvas");
      c.width = c.height = 4;
      const ctx = c.getContext("2d");
      if (!ctx?.roundRect) return false;
      ctx.getImageData(0, 0, 1, 1);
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
    const effectiveBlur = Math.min(mapBlur, Math.max(2, inset * 0.65));
    ctx.filter = "blur(" + effectiveBlur + "px)";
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
    for (let i = 0; i < scales.length; i++) {
      const disp = document.createElementNS(SVG_NS, "feDisplacementMap");
      disp.setAttribute("in", "SourceGraphic");
      disp.setAttribute("in2", "map");
      disp.setAttribute("scale", scales[i]);
      disp.setAttribute("xChannelSelector", "R");
      disp.setAttribute("yChannelSelector", "B");
      disp.setAttribute("result", "d" + i);
      filter.appendChild(disp);
      if (scales.length === 1) {
        ensureDefs().appendChild(filter);
        return { filter, feImage };
      }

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

  // Identical tiles share one SVG and one map.
  const filters = new Map();
  function acquireFilter(key, w, h, radius, o) {
    let entry = filters.get(key);
    if (!entry) {
      // Bound map generation by area. A wide, shallow toolbar is inexpensive.
      const ratio = Math.min(1, 2048 / Math.max(w, h), Math.sqrt(256000 / (w * h)));
      const map = makeMap(Math.max(1, Math.round(w * ratio)), Math.max(1, Math.round(h * ratio)),
                          radius * ratio, o.border, o.mapBlur * ratio);
      const id = "lg-filter-" + (++uid);
      const scales = !o.chroma || w * h > 256000
        ? [o.scale] : [o.scale, o.scale + o.chroma, o.scale + 2 * o.chroma];
      const { filter, feImage } = buildFilter(id, scales);
      feImage.setAttribute("href", map);
      feImage.setAttribute("width", w);
      feImage.setAttribute("height", h);
      entry = { key, id, filter, users: 0 };
      filters.set(key, entry);
    }
    entry.users++;
    return entry;
  }

  function releaseFilter(entry) {
    if (entry && --entry.users === 0) {
      entry.filter.remove();
      filters.delete(entry.key);
    }
  }

  function liquidGlass(el, opts) {
    const o = Object.assign(
      { scale: -112, chroma: 6, border: 0.07, mapBlur: 12,
        blur: 3, saturate: 1.5, radius: null, fallbackBlur: 16 },
      opts
    );

    function frost() {
      const frosted = "blur(" + o.fallbackBlur + "px) saturate(" + o.saturate + ")";
      el.style.backdropFilter = frosted;
      el.style.webkitBackdropFilter = frosted;
      el.classList.add("lg-fallback");
    }

    let entry = null;
    let timer = null;
    let ro = null;
    function refresh() {
      if (!supported) return frost();
      const w = el.offsetWidth;
      const h = el.offsetHeight;
      if (!w || !h) return;
      const radius = Math.min(resolveRadius(el, w, h, o.radius), w / 2, h / 2);
      const key = [w, h, radius, o.scale, o.chroma, o.border, o.mapBlur].join("/");
      if (entry?.key === key) return;
      releaseFilter(entry);
      entry = null;
      try {
        entry = acquireFilter(key, w, h, radius, o);
      } catch (_) {
        // A browser may block canvas export even when getImageData works.
        return frost();
      }
      el.classList.remove("lg-fallback");
      el.style.webkitBackdropFilter = "";
      el.style.backdropFilter =
        "url(#" + entry.id + ") blur(" + o.blur + "px) saturate(" + o.saturate + ")";
    }

    refresh();
    if (supported) {
      ro = new ResizeObserver(function () {
        clearTimeout(timer);
        if (!entry) refresh();
        else timer = setTimeout(refresh, 120);
      });
      ro.observe(el);
    }

    return {
      supported,
      refresh: refresh,
      destroy: function () {
        ro?.disconnect();
        clearTimeout(timer);
        releaseFilter(entry);
        entry = null;
        el.style.backdropFilter = "";
        el.style.webkitBackdropFilter = "";
        el.classList.remove("lg-fallback");
      },
    };
  }

  global.liquidGlass = liquidGlass;

  // Selector for standalone interactive buttons & glass pills (exclude .nav-tab inside .pill-bar to avoid nested backdrop-filter artifacts)
  const BUTTON_SELECTOR = [
    ".brand-pill",
    ".glass-btn",
    ".fc-tab-pill",
    ".legend-pill",
    ".mb-edit-chip",
    ".mb-iso-btn",
    ".mb-vsepr-btn",
    ".as-sub-pill",
    ".mb-sds-link",
    ".rx-sds-chip"
  ].join(", ");

  const PANEL_SELECTOR = [
    ".glass-panel",
    ".modal-card",
    ".suggestions-pop",
    ".mb-props-bar",
    ".eq-banner",
    ".pt-key-box",
    ".as-float-card",
    ".mb-atom-edit-bar",
    ".viewport-hint"
  ].join(", ");

  const GLASS_SELECTOR = ".pill-bar, .pt-tile, " + BUTTON_SELECTOR + ", " + PANEL_SELECTOR;
  const btnOpts = { scale: -34, chroma: 2, border: 0.14, mapBlur: 2.5, blur: 1.5, saturate: 1.24, fallbackBlur: 8 };
  const tileOpts = { scale: -28, chroma: 0, border: 0.12, mapBlur: 3, blur: 2, saturate: 1.12, fallbackBlur: 6 };
  const panelOpts = { scale: -60, chroma: 2, border: 0.065, mapBlur: 8, blur: 5, saturate: 1.22, fallbackBlur: 14 };
  const barOpts = { scale: -44, chroma: 2, border: 0.16, mapBlur: 4, blur: 2, saturate: 1.35, fallbackBlur: 9 };

  function attachGlass(el, opts) {
    if (!el || el._lgInstance) return;
    el._lgInstance = liquidGlass(el, opts);
  }

  function detachTree(node) {
    if (!node || node.nodeType !== 1) return;
    if (node._lgInstance) {
      node._lgInstance.destroy();
      delete node._lgInstance;
    }
    if (node.querySelectorAll) {
      node.querySelectorAll("*").forEach(function (child) {
        if (child._lgInstance) {
          child._lgInstance.destroy();
          delete child._lgInstance;
        }
      });
    }
  }

  function wireAll(root) {
    if (!root || root.nodeType !== 1) return;

    function processEl(el) {
      if (!el || el.nodeType !== 1 || el._lgInstance) return;
      if (el.matches(".pill-bar")) {
        attachGlass(el, barOpts);
      } else if (el.matches(".pt-tile")) {
        attachGlass(el, tileOpts);
      } else if (el.matches(BUTTON_SELECTOR)) {
        attachGlass(el, btnOpts);
      } else if (el.matches(PANEL_SELECTOR)) {
        attachGlass(el, panelOpts);
      }
    }

    processEl(root);
    if (root.querySelectorAll) {
      root.querySelectorAll(GLASS_SELECTOR).forEach(processEl);
    }
  }

  // Auto-wire Elements UI glass chrome + all buttons + pointer-reactive sheen
  global.addEventListener("DOMContentLoaded", function () {
    const reducedMotion = global.matchMedia("(prefers-reduced-motion: reduce)");
    document.addEventListener("pointermove", function (e) {
      if (reducedMotion.matches) return;
      const target = e.target && e.target.closest
        ? e.target.closest(GLASS_SELECTOR)
        : null;
      if (!target) return;
      const rect = target.getBoundingClientRect();
      if (!rect.width || !rect.height) return;
      target.style.setProperty("--lg-mx", (((e.clientX - rect.left) / rect.width) * 100).toFixed(1) + "%");
      target.style.setProperty("--lg-my", (((e.clientY - rect.top) / rect.height) * 100).toFixed(1) + "%");
    }, { passive: true });

    wireAll(document.body);

    // Watch for dynamically created buttons/pills/cards (IB tabs, edit bars, etc.)
    const mo = new MutationObserver(function (mutations) {
      for (let i = 0; i < mutations.length; i++) {
        const m = mutations[i];
        m.removedNodes.forEach(detachTree);
        m.addedNodes.forEach(wireAll);
      }
    });
    mo.observe(document.body, { childList: true, subtree: true });

    // Populate the newly visible section immediately, even if resize delivery
    // is throttled while the chart or 3D canvas starts up.
    document.getElementById("mainNav")?.addEventListener("click", function (event) {
      if (!supported || !event.target.closest(".nav-tab")) return;
      const active = document.querySelector(".section-view.active");
      active?.querySelectorAll(GLASS_SELECTOR).forEach(el => {
        if (!el.style.backdropFilter) el._lgInstance?.refresh();
      });
    });
  });
})(window);
