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

    let lastW = 0;
    function refresh() {
      const w = el.offsetWidth;
      const h = el.offsetHeight;
      if (!w || !h) return;
      lastW = w;
      if (w > 800 || h > 800) {
        const frosted = "blur(" + o.fallbackBlur + "px) saturate(" + o.saturate + ")";
        el.style.backdropFilter = frosted;
        el.style.webkitBackdropFilter = frosted;
        return;
      }
      const radius = resolveRadius(el, w, h, o.radius);
      parts.feImage.setAttribute("href", makeMap(w, h, radius, o.border, o.mapBlur));
      parts.feImage.setAttribute("width", w);
      parts.feImage.setAttribute("height", h);
      el.style.backdropFilter =
        "url(#" + id + ") blur(" + o.blur + "px) saturate(" + o.saturate + ")";
    }

    refresh();

    let timer = null;
    const ro = new ResizeObserver(function () {
      clearTimeout(timer);
      if (lastW === 0 && el.offsetWidth > 0) {
        requestAnimationFrame(refresh);
      } else {
        timer = setTimeout(refresh, 120);
      }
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
        el.style.webkitBackdropFilter = "";
      },
    };
  }

  global.liquidGlass = liquidGlass;

  // Selector for standalone interactive buttons & glass pills (exclude .nav-tab inside .pill-bar to avoid nested backdrop-filter artifacts)
  const BUTTON_SELECTOR = [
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

  const instances = new Set();

  function attachGlass(el, opts) {
    if (!el || el._lgInstance) return;
    const inst = liquidGlass(el, opts);
    el._lgInstance = inst;
    instances.add(inst);
  }

  function detachTree(node) {
    if (!node || node.nodeType !== 1) return;
    if (node._lgInstance) {
      node._lgInstance.destroy();
      instances.delete(node._lgInstance);
      delete node._lgInstance;
    }
    if (node.querySelectorAll) {
      node.querySelectorAll("*").forEach(function (child) {
        if (child._lgInstance) {
          child._lgInstance.destroy();
          instances.delete(child._lgInstance);
          delete child._lgInstance;
        }
      });
    }
  }

  function wireAll(root) {
    if (!root || root.nodeType !== 1) return;

    const btnOpts = { scale: -44, chroma: 2, border: 0.14, mapBlur: 2.5, blur: 2, saturate: 1.05, fallbackBlur: 10 };
    const panelOpts = { scale: -52, chroma: 2, border: 0.11, mapBlur: 8, blur: 5, saturate: 1.05, fallbackBlur: 10 };
    const barOpts = { scale: -40, chroma: 2, border: 0.15, mapBlur: 4, blur: 2, saturate: 1.05, fallbackBlur: 10 };

    function processEl(el) {
      if (!el || el.nodeType !== 1 || el._lgInstance) return;
      if (el.matches(".pill-bar")) {
        attachGlass(el, barOpts);
      } else if (el.matches(BUTTON_SELECTOR)) {
        attachGlass(el, btnOpts);
      } else if (el.matches(PANEL_SELECTOR)) {
        attachGlass(el, panelOpts);
      }
    }

    processEl(root);
    if (root.querySelectorAll) {
      root.querySelectorAll(".pill-bar, " + BUTTON_SELECTOR + ", " + PANEL_SELECTOR).forEach(processEl);
    }
  }

  // Auto-wire Elements UI glass chrome + all buttons + pointer-reactive sheen
  global.addEventListener("DOMContentLoaded", function () {
    document.addEventListener("pointermove", function (e) {
      const target = e.target && e.target.closest
        ? e.target.closest(".pill-bar, " + BUTTON_SELECTOR + ", " + PANEL_SELECTOR)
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

    document.addEventListener("click", function (e) {
      if (e.target && e.target.closest && e.target.closest("#mainNav .nav-tab")) {
        requestAnimationFrame(function () {
          instances.forEach(function (g) { g.refresh(); });
        });
      }
    });
  });
})(window);
