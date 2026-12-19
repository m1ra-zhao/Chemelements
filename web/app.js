(() => {
  const ELEMENTS = window.ELEMENTS_DATA || [];
  const SPECIES = window.SPECIES_DATA || [];
  const PALETTE_IDS = window.PALETTE_IDS || [];
  const CURATED = window.CURATED_REACTIONS || [];
  const Chem = window.createChemEngine(ELEMENTS, SPECIES, CURATED);

  const BY_Z = new Map(ELEMENTS.map(e => [e.z, e]));
  const BY_ID = new Map(SPECIES.map(s => [s.id, s]));

  const CAT_COLORS = {
    "Alkali Metal": "#e65959",
    "Alkaline Earth": "#eb8f40",
    "Transition Metal": "#e0b83d",
    "Post-Transition": "#59b88f",
    "Metalloid": "#3db3b8",
    "Nonmetal": "#478ce0",
    "Noble Gas": "#9e70db",
    "Lanthanide": "#d973ad",
    "Actinide": "#c2668a"
  };

  function hexToRgba(hex, alpha) {
    const h = hex.replace("#", "");
    const r = parseInt(h.slice(0, 2), 16);
    const g = parseInt(h.slice(2, 4), 16);
    const b = parseInt(h.slice(4, 6), 16);
    return `rgba(${r}, ${g}, ${b}, ${alpha})`;
  }

  const CPK = {
    1: "#f0f2f7", 2: "#d9ffff", 3: "#cc80ff", 4: "#c2ff00", 5: "#ffb5b5",
    6: "#3d454f", 7: "#304ff7", 8: "#e62929", 9: "#73d161", 10: "#b3e3f5",
    11: "#ab5cf2", 12: "#8aff00", 13: "#bfa6a6", 14: "#d9b380", 15: "#ff8000",
    16: "#fad62e", 17: "#1fc740", 18: "#80d1e3", 19: "#8f40d4", 20: "#3dff00",
    24: "#8a99c7", 25: "#9c7ac7", 26: "#e06633", 29: "#c78033", 30: "#7d80b0",
    35: "#a62929", 47: "#c0c0c0", 53: "#941fc7", 54: "#429eb0", 56: "#00c900",
    80: "#b8b8d0", 82: "#575961"
  };

  // ---------- 1. Navigation ----------
  const mainNav = document.getElementById("mainNav");
  const mainNavSlider = document.getElementById("mainNavSlider");
  function moveMainNavSlider(targetBtn, animate = true) {
    if (!mainNav || !mainNavSlider || !targetBtn) return;
    const x = targetBtn.offsetLeft || 0;
    const w = targetBtn.offsetWidth || 0;
    if (!w) return;
    mainNav.classList.add("has-slider");
    if (!animate) {
      mainNavSlider.style.transition = "none";
      mainNavSlider.style.width = `${w}px`;
      mainNavSlider.style.transform = `translateX(${x}px)`;
      mainNavSlider.offsetWidth;
      mainNavSlider.style.transition = "";
    } else {
      mainNavSlider.style.width = `${w}px`;
      mainNavSlider.style.transform = `translateX(${x}px)`;
    }
  }
  document.querySelectorAll("#mainNav .nav-tab").forEach(btn => {
    btn.addEventListener("click", () => {
      document.querySelectorAll("#mainNav .nav-tab").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      moveMainNavSlider(btn, true);
      const sec = btn.dataset.section;
      document.querySelectorAll(".section-view").forEach(s => s.classList.remove("active"));
      document.getElementById("sec-" + sec).classList.add("active");
      if (sec === "spectrum" && typeof requestAnimationFrame === "function") {
        requestAnimationFrame(() => drawSimulatedIR(spLastIrPeaks));
      }
    });
  });
  const initActiveNav = document.querySelector("#mainNav .nav-tab.active");
  if (initActiveNav) {
    if (typeof requestAnimationFrame === "function") {
      requestAnimationFrame(() => moveMainNavSlider(initActiveNav, false));
    } else {
      moveMainNavSlider(initActiveNav, false);
    }
  }
  if (typeof window !== "undefined" && window.addEventListener) {
    window.addEventListener("resize", () => {
      const act = document.querySelector("#mainNav .nav-tab.active");
      if (act) moveMainNavSlider(act, false);
      if (document.getElementById("sec-spectrum")?.classList.contains("active")) {
        drawSimulatedIR(spLastIrPeaks);
      }
    });
  }

  // ---------- 2. Data Tables ----------
  const TABLE_META = {
    periodic: ["Periodic Table of Elements", "Atomic number, symbol, name, and relative atomic mass"],
    electronegativity: ["Electronegativity of the Elements", "Pauling electronegativity values — click any element for full data"],
    meltingBoiling: ["Melting & Boiling Points at 101.325 kPa", "Melting point (top) and boiling point (bottom) in °C at 101.325 kPa"],
    ionizationAffinityEN: ["First Ionization Energy, Electron Affinity & Electronegativity", "First ionization energy (kJ mol⁻¹), electron affinity (kJ mol⁻¹), and electronegativity"],
    radii: ["Atomic and Ionic Radii of the Elements", "Covalent atomic radius (top) and ionic radii with charge (bottom) in 10⁻¹² m"]
  };
  let currentTableMode = "periodic";

  function enColor(v, alpha = 1) {
    const t = Math.min(Math.max((v - 0.7) / 3.3, 0), 1);
    const hue = Math.round(209 * (1 - t));
    return `hsla(${hue}, 74%, 52%, ${alpha})`;
  }

  function renderPeriodicTable() {
    const [title, sub] = TABLE_META[currentTableMode];
    document.getElementById("ptTitle").textContent = title;
    document.getElementById("ptSubtitle").textContent = sub;

    // Legend
    const leg = document.getElementById("ptLegendBar");
    if (currentTableMode === "periodic") {
      leg.innerHTML = Object.entries(CAT_COLORS).map(([cat, col]) =>
        `<span class="legend-pill"><span class="legend-dot" style="background:${col}"></span>${cat}</span>`
      ).join("");
    } else if (currentTableMode === "electronegativity") {
      leg.innerHTML = `<span class="legend-pill">Low (0.7) <span style="display:inline-block;width:200px;height:9px;border-radius:99px;background:linear-gradient(90deg,${enColor(0.7, 0.9)},${enColor(1.5, 0.9)},${enColor(2.4, 0.9)},${enColor(3.2, 0.9)},${enColor(4.0, 0.9)});border:1px solid rgba(0,0,0,0.12);"></span> High (4.0) <span style="opacity:0.35;margin:0 4px;">|</span> <span class="legend-dot" style="background:rgba(128,128,128,0.4)"></span> No value</span>`;
    } else if (currentTableMode === "meltingBoiling") {
      leg.innerHTML = `<span class="legend-pill"><b style="color:var(--accent)">Top:</b> Melting point / °C • <b style="color:var(--accent)">Center:</b> Symbol • <b style="color:var(--accent)">Bottom:</b> Boiling point / °C</span>`;
    } else if (currentTableMode === "ionizationAffinityEN") {
      leg.innerHTML = `<span class="legend-pill"><b style="color:var(--accent)">Top-Left:</b> 1st IE / kJ mol⁻¹ • <b style="color:var(--accent)">Top-Right:</b> EA (2nd EA) • <b style="color:var(--accent)">Bottom:</b> Electronegativity</span>`;
    } else {
      leg.innerHTML = `<span class="legend-pill"><b style="color:var(--accent)">Top:</b> Atomic radius / 10⁻¹² m • <b style="color:var(--accent)">Bottom:</b> Ionic radius (charge)</span>`;
    }

    // Key Box
    const keyBox = document.getElementById("ptKeyBox");
    if (currentTableMode === "periodic") {
      keyBox.innerHTML = `<span style="font:500 10.5px var(--font-sans);color:rgba(0,0,0,0.72)">Atomic number</span><strong style="font:700 16px var(--font-sans)">Element</strong><span style="font:500 10px var(--font-sans);color:rgba(0,0,0,0.65)">Relative atomic mass</span>`;
    } else if (currentTableMode === "electronegativity") {
      keyBox.innerHTML = `<span style="align-self:flex-start;font:500 9.5px var(--font-sans);color:rgba(0,0,0,0.65)">Atomic number</span><div><strong style="font:700 15.5px var(--font-sans)">Element</strong><div style="font:500 9.5px var(--font-sans);color:rgba(0,0,0,0.6)">Name</div></div><span style="font:600 10.5px var(--font-sans)">Electronegativity</span>`;
    } else if (currentTableMode === "meltingBoiling") {
      keyBox.innerHTML = `<span style="font:600 10.5px var(--font-sans);color:#0073b8">Melting point / °C</span><strong style="font:700 16px var(--font-sans)">Element</strong><span style="font:600 10.5px var(--font-sans);color:#c75c0d">Boiling point / °C</span>`;
    } else if (currentTableMode === "ionizationAffinityEN") {
      keyBox.innerHTML = `<div style="width:100%;display:flex;justify-content:space-between;font:500 8.5px var(--font-sans);text-align:left"><span>1st IE /<br>kJ mol⁻¹</span><span style="text-align:right;color:#0f8057">EA / kJ mol⁻¹<br>(2nd EA)</span></div><strong style="font:700 15.5px var(--font-sans)">Element</strong><span style="font:600 10px var(--font-sans);color:#ad7000">Electronegativity</span>`;
    } else {
      keyBox.innerHTML = `<span style="font:600 9.5px var(--font-sans)">Atomic radius / 10⁻¹² m</span><strong style="font:700 15.5px var(--font-sans)">Element</strong><span style="font:600 9.5px var(--font-sans);color:#0073b8">Ionic radius /<br>10⁻¹² m (charge)</span>`;
    }

    // Grid (row 8 is 10px spacer; rows 9,10 map to gridRow 9,10)
    const grid = document.getElementById("ptGrid");
    grid.innerHTML = "";
    const posMap = new Map(ELEMENTS.map(e => [`${e.r},${e.c}`, e]));
    for (const r of [1, 2, 3, 4, 5, 6, 7, 9, 10]) {
      for (let c = 1; c <= 18; c++) {
        const el = posMap.get(`${r},${c}`);
        const gridRow = r;
        if (el) {
          const btn = document.createElement("button");
          btn.className = "pt-tile";
          btn.style.gridRow = gridRow;
          btn.style.gridColumn = c;
          const catCol = CAT_COLORS[el.cat] || "#888888";

          const hasEN = el.en !== undefined && el.en !== null;
          if (currentTableMode === "electronegativity") {
            btn.style.backgroundColor = hasEN
              ? enColor(el.en, 0.28)
              : "rgba(128, 128, 128, 0.05)";
          } else {
            btn.style.backgroundColor = hexToRgba(catCol, 0.24);
          }

          let top = `<span>${el.z}</span><span></span>`;
          let midSub = el.name;
          let bot = el.mass;

          if (currentTableMode === "electronegativity") {
            bot = hasEN ? el.en.toFixed(1) : "—";
          } else if (currentTableMode === "meltingBoiling") {
            top = `<span style="width:100%;text-align:center;color:#0073b8">${el.mp ?? "—"}</span>`;
            midSub = "";
            bot = `<span style="color:#c75c0d">${el.bp ?? "—"}</span>`;
          } else if (currentTableMode === "ionizationAffinityEN") {
            top = `<span>${el.ie ?? ""}</span><span style="color:#0f8057">${el.ea ?? ""}</span>`;
            midSub = "";
            bot = `<span style="color:#ad7000">${hasEN ? el.en.toFixed(1) : ""}</span>`;
          } else if (currentTableMode === "radii") {
            top = `<span style="width:100%;text-align:center">${el.rad ?? "—"}</span>`;
            midSub = "";
            bot = `<span style="color:#0073b8">${(el.ir && el.ir[0]) ? el.ir[0] : ""}</span>`;
          }

          btn.innerHTML = `
            <div class="pt-tile-top">${top}</div>
            <div class="pt-tile-sym" style="${currentTableMode === "electronegativity" && !hasEN ? "color:rgba(0,0,0,0.35)" : ""}">${el.sym}</div>
            ${midSub ? `<div class="pt-tile-name">${midSub}</div>` : ""}
            <div class="pt-tile-bot">${bot}</div>
          `;
          btn.addEventListener("click", () => openElementModal(el));
          grid.appendChild(btn);
        } else if ((r === 6 || r === 7) && c === 3) {
          const marker = document.createElement("div");
          marker.className = "pt-tile";
          marker.style.gridRow = gridRow;
          marker.style.gridColumn = c;
          marker.style.cursor = "default";
          marker.style.justifyContent = "center";
          const col = r === 6 ? CAT_COLORS.Lanthanide : CAT_COLORS.Actinide;
          marker.style.background = `linear-gradient(160deg, ${hexToRgba(col, 0.14)} 0%, ${hexToRgba(col, 0.06)} 100%)`;
          marker.style.color = col;
          marker.innerHTML = `<div style="font:600 9.5px var(--font-sans)">${r === 6 ? "57–71" : "89–103"}</div><div style="font:500 8px var(--font-sans)">${r === 6 ? "Lanthanides" : "Actinides"}</div>`;
          grid.appendChild(marker);
        } else if ((r === 9 || r === 10) && c === 3) {
          const lbl = document.createElement("div");
          lbl.style.gridRow = gridRow;
          lbl.style.gridColumn = c;
          lbl.style.display = "flex";
          lbl.style.alignItems = "center";
          lbl.style.justifyContent = "flex-end";
          lbl.style.paddingRight = "4px";
          lbl.style.font = "600 10px var(--font-sans)";
          lbl.style.color = "rgba(0,0,0,0.5)";
          lbl.textContent = r === 9 ? "57–71" : "89–103";
          grid.appendChild(lbl);
        }
      }
    }
  }

  document.querySelectorAll("#ptModeBar .nav-tab").forEach(btn => {
    btn.addEventListener("click", () => {
      document.querySelectorAll("#ptModeBar .nav-tab").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      currentTableMode = btn.dataset.mode;
      renderPeriodicTable();
    });
  });

  function openElementModal(el) {
    document.getElementById("mNum").textContent = `#${el.z}`;
    document.getElementById("mCat").textContent = el.cat;
    document.getElementById("mSym").textContent = el.sym;
    document.getElementById("mSym").style.color = CAT_COLORS[el.cat] || "#006bae";
    document.getElementById("mName").textContent = el.name;
    document.getElementById("mMass").textContent = `Relative Atomic Mass: ${el.mass}`;
    const hasEN = el.en !== undefined && el.en !== null;
    const rows = [
      ["Melting Point (101.325 kPa)", el.mp ? `${el.mp} °C` : "—"],
      ["Boiling Point (101.325 kPa)", el.bp ? `${el.bp} °C` : "—"],
      ["First Ionization Energy", el.ie ? `${el.ie} kJ mol⁻¹` : "—"],
      ["Electron Affinity", el.ea ? `${el.ea} kJ mol⁻¹${el.ea2 ? ` (2nd: ${el.ea2})` : ""}` : "—"],
      ["Electronegativity", hasEN ? el.en.toFixed(1) : "—"],
      ["Atomic (Covalent) Radius", el.rad ? `${el.rad} × 10⁻¹² m` : "—"],
      ["Ionic Radii", (el.ir && el.ir.length) ? el.ir.map(x => `${x} × 10⁻¹² m`).join(", ") : "—"]
    ];
    document.getElementById("mProps").innerHTML = rows.map(([k, v]) =>
      `<div class="prop-row"><span style="color:rgba(0,0,0,0.58)">${k}</span><strong>${v}</strong></div>`
    ).join("");
    document.getElementById("elemModal").classList.add("open");
  }
  document.getElementById("mCloseBtn").addEventListener("click", () => document.getElementById("elemModal").classList.remove("open"));
  document.getElementById("elemModal").addEventListener("click", e => {
    if (e.target.id === "elemModal") e.target.classList.remove("open");
  });

  // ---------- 3. Formulas & Constants ----------
  const FORMULAS = [
    { cat: "Waves & Photons", title: "Wave Equation", html: "c = fλ", copy: "c = fλ" },
    { cat: "Waves & Photons", title: "Photon Energy", html: "E = hf", copy: "E = hf" },
    { cat: "Stoichiometry", title: "Moles from Mass", html: `n = <span class="frac"><span class="frac-num">m</span><span class="frac-den">M</span></span>`, copy: "n = m / M" },
    { cat: "Stoichiometry", title: "Moles from Concentration", html: "n = CV", copy: "n = CV" },
    { cat: "Gases", title: "Ideal Gas Law", html: "PV = nRT", copy: "PV = nRT" },
    { cat: "Gases", title: "Combined Gas Law", html: `<span class="frac"><span class="frac-num">P<sub>1</sub>V<sub>1</sub></span><span class="frac-den">T<sub>1</sub></span></span> = <span class="frac"><span class="frac-num">P<sub>2</sub>V<sub>2</sub></span><span class="frac-den">T<sub>2</sub></span></span>`, copy: "(P1V1)/T1 = (P2V2)/T2" },
    { cat: "Thermochemistry", title: "Heat Energy (Calorimetry)", html: "Q = mcΔT", copy: "Q = mcΔT" },
    { cat: "Green Chemistry", title: "Percentage Atom Economy", html: `<span style="font-size:12px;white-space:nowrap;">% atom economy =</span><span class="frac" style="font-size:11px;"><span class="frac-num">molar mass of desired product</span><span class="frac-den">molar mass of all reactants</span></span><span style="font-size:12px;white-space:nowrap;">× 100</span>`, copy: "% atom economy = (molar mass of desired product / molar mass of all reactants) × 100" },
    { cat: "Thermochemistry", title: "Enthalpy from Formation", html: "ΔH<sup>⊖</sup> = ∑(ΔH<sub>f</sub><sup>⊖</sup> products) − ∑(ΔH<sub>f</sub><sup>⊖</sup> reactants)", copy: "ΔH⊖ = ∑(ΔHf⊖ products) − ∑(ΔHf⊖ reactants)" },
    { cat: "Thermochemistry", title: "Enthalpy from Combustion", html: "ΔH<sup>⊖</sup> = ∑(ΔH<sub>c</sub><sup>⊖</sup> reactants) − ∑(ΔH<sub>c</sub><sup>⊖</sup> products)", copy: "ΔH⊖ = ∑(ΔHc⊖ reactants) − ∑(ΔHc⊖ products)" },
    { cat: "Thermodynamics", title: "Gibbs Free Energy", html: "ΔG<sup>⊖</sup> = ΔH<sup>⊖</sup> − TΔS<sup>⊖</sup>", copy: "ΔG⊖ = ΔH⊖ − TΔS⊖" },
    { cat: "Thermodynamics", title: "Non-Standard Gibbs Energy", html: "ΔG = ΔG<sup>⊖</sup> + RT ln Q", copy: "ΔG = ΔG⊖ + RT ln Q" },
    { cat: "Thermodynamics", title: "Gibbs Energy & Equilibrium", html: "ΔG<sup>⊖</sup> = −RT ln K", copy: "ΔG⊖ = −RT ln K" },
    { cat: "Electrochemistry", title: "Gibbs Energy & Cell Potential", html: "ΔG<sup>⊖</sup> = −nFE<sup>⊖</sup>", copy: "ΔG⊖ = −nFE⊖" },
    { cat: "Kinetics", title: "Arrhenius Equation", html: `k = Ae<sup style="font-size:10px;">(−E<sub>a</sub> / RT)</sup>`, copy: "k = A e^(-Ea / RT)" },
    { cat: "Kinetics", title: "Arrhenius Equation (Linear)", html: `ln k = <span class="frac"><span class="frac-num">−E<sub>a</sub></span><span class="frac-den">RT</span></span> + ln A`, copy: "ln k = (−Ea / RT) + ln A" },
    { cat: "Acids & Bases", title: "pH Definition", html: `<div>pH = −log<sub>10</sub>[H<sub>3</sub>O<sup>+</sup>]<div style="font-size:12px;color:rgba(0,0,0,0.72);margin-top:2px;">or pH = −log<sub>10</sub>[H<sup>+</sup>]</div></div>`, copy: "pH = −log10[H3O+] or pH = −log10[H+]" },
    { cat: "Acids & Bases", title: "Ionic Product of Water", html: "K<sub>w</sub> = [H<sup>+</sup>][OH<sup>−</sup>]", copy: "Kw = [H+][OH-]" },
    { cat: "Acids & Bases", title: "pOH Definition", html: "pOH = −log<sub>10</sub>[OH<sup>−</sup>]", copy: "pOH = −log10[OH-]" },
    { cat: "Uncertainties", title: "Addition / Subtraction", html: "If y = a ± b, then Δy = Δa + Δb", copy: "If y = a ± b, then Δy = Δa + Δb" },
    { cat: "Uncertainties", title: "Multiplication / Division", html: `If y = <span class="frac"><span class="frac-num">ab</span><span class="frac-den">c</span></span>, then <span class="frac"><span class="frac-num">Δy</span><span class="frac-den">y</span></span> = <span class="frac"><span class="frac-num">Δa</span><span class="frac-den">a</span></span> + <span class="frac"><span class="frac-num">Δb</span><span class="frac-den">b</span></span> + <span class="frac"><span class="frac-num">Δc</span><span class="frac-den">c</span></span>`, copy: "Δy/y = Δa/a + Δb/b + Δc/c" },
    { cat: "Uncertainties", title: "Powers", html: `If y = a<sup>n</sup>, then <span class="frac"><span class="frac-num">Δy</span><span class="frac-den">y</span></span> = |n <span class="frac"><span class="frac-num">Δa</span><span class="frac-den">a</span></span>|`, copy: "Δy/y = |n(Δa/a)|" }
  ];

  const CONSTANTS = [
    ["Elementary charge", "e", "1.602177 × 10⁻¹⁹ C"],
    ["Electron rest mass", "mₑ", "9.109384 × 10⁻³¹ kg"],
    ["Proton rest mass", "mₚ", "1.672622 × 10⁻²⁷ kg"],
    ["Neutron rest mass", "mₙ", "1.674927 × 10⁻²⁷ kg"],
    ["Speed of light in vacuum", "c", "3.00 × 10⁸ m s⁻¹"],
    ["Planck constant", "h", "6.63 × 10⁻³⁴ J s"],
    ["Avogadro constant", "Nₐ", "6.02 × 10²³ mol⁻¹"],
    ["Gas constant", "R", "8.31 J K⁻¹ mol⁻¹"],
    ["Molar volume of an ideal gas at STP", "Vₘ", "2.27 × 10⁻² m³ mol⁻¹ = 22.7 dm³ mol⁻¹"],
    ["Specific heat capacity of water", "c_w", "4.18 kJ kg⁻¹ K⁻¹ = 4.18 J g⁻¹ K⁻¹"],
    ["Ionic product constant for water at 298.15 K", "K_w", "1.00 × 10⁻¹⁴ mol² dm⁻⁶"],
    ["Faraday constant", "F", "9.65 × 10⁴ C mol⁻¹"]
  ];

  let fcActiveTab = "formulasConstants";
  function renderFCTabs() {
    const bar = document.getElementById("fcTabBar");
    if (!bar || !window.IB_DATA_TABS) return;
    bar.innerHTML = window.IB_DATA_TABS.map(t =>
      `<button type="button" class="fc-tab-pill${fcActiveTab === t.id ? " active" : ""}" data-fctab="${t.id}">${t.label}</button>`
    ).join("");
    bar.querySelectorAll("[data-fctab]").forEach(btn => {
      btn.addEventListener("click", () => {
        fcActiveTab = btn.dataset.fctab;
        renderFCTabs();
        renderFormulasConstants();
      });
    });
  }

  function buildTableCardHtml(spec, q, flexStyle = "flex:1;min-height:0;") {
    const rows = spec.rows.filter(r => !q || r.some(c => c.toLowerCase().includes(q)));
    return `
      <div class="glass-panel panel-col" style="${flexStyle}">
        <div class="panel-head">
          <div>
            <h2 class="panel-title">${spec.title}</h2>
            <div style="font:400 11px var(--font-sans);color:rgba(0,0,0,0.55);margin-top:2px;">${spec.subtitle}</div>
          </div>
          <span class="badge-cyan">${rows.length} entries</span>
        </div>
        <div class="fc-table-wrap">
          <table class="fc-data-table">
            <thead><tr>${spec.columns.map(c => `<th>${c}</th>`).join("")}</tr></thead>
            <tbody>${rows.map(r => `<tr>${r.map(c => `<td>${c}</td>`).join("")}</tr>`).join("")}</tbody>
          </table>
        </div>
      </div>
    `;
  }

  function renderFormulasConstants() {
    const q = document.getElementById("fcSearch").value.trim().toLowerCase();
    const splitEl = document.getElementById("fcMainSplit");
    const tablePanel = document.getElementById("fcDataTablePanel");
    const multiSplit = document.getElementById("fcMultiTableSplit");

    if (fcActiveTab === "bondLengthsEnthalpies" && window.IB_DATA_TABLES) {
      if (splitEl) splitEl.style.display = "none";
      if (tablePanel) tablePanel.style.display = "none";
      if (multiSplit) {
        multiSplit.style.display = "grid";
        document.getElementById("fcMultiLeft").innerHTML = buildTableCardHtml(window.IB_DATA_TABLES.bondLengths, q);
        document.getElementById("fcMultiRight").innerHTML = buildTableCardHtml(window.IB_DATA_TABLES.bondEnthalpies, q);
      }
      return;
    }

    if (fcActiveTab === "spectra" && window.IB_DATA_TABLES) {
      if (splitEl) splitEl.style.display = "none";
      if (tablePanel) tablePanel.style.display = "none";
      if (multiSplit) {
        multiSplit.style.display = "grid";
        document.getElementById("fcMultiLeft").innerHTML =
          buildTableCardHtml(window.IB_DATA_TABLES.infrared, q, "flex:1.4;min-height:0;") +
          buildTableCardHtml(window.IB_DATA_TABLES.massSpec, q, "flex:1;min-height:0;");
        document.getElementById("fcMultiRight").innerHTML = buildTableCardHtml(window.IB_DATA_TABLES.nmr, q);
      }
      return;
    }

    if ((fcActiveTab === "thermodynamic" || fcActiveTab === "combustion" || fcActiveTab === "lattice") && window.IB_DATA_TABLES && window.IB_DATA_TABLES[fcActiveTab]) {
      const spec = window.IB_DATA_TABLES[fcActiveTab];
      const filtered = spec.rows.filter(r => !q || r.some(c => c.toLowerCase().includes(q)));
      const mid = Math.ceil(filtered.length / 2);
      const leftSpec = { ...spec, rows: filtered.slice(0, mid) };
      const rightSpec = { ...spec, title: `${spec.title} (cont.)`, rows: filtered.slice(mid) };
      if (splitEl) splitEl.style.display = "none";
      if (tablePanel) tablePanel.style.display = "none";
      if (multiSplit) {
        multiSplit.style.display = "grid";
        document.getElementById("fcMultiLeft").innerHTML = buildTableCardHtml(leftSpec, "");
        document.getElementById("fcMultiRight").innerHTML = buildTableCardHtml(rightSpec, "");
      }
      return;
    }

    if (fcActiveTab !== "formulasConstants" && window.IB_DATA_TABLES && window.IB_DATA_TABLES[fcActiveTab]) {
      const spec = window.IB_DATA_TABLES[fcActiveTab];
      const rows = spec.rows.filter(r => !q || r.some(c => c.toLowerCase().includes(q)));
      if (splitEl) splitEl.style.display = "none";
      if (multiSplit) multiSplit.style.display = "none";
      if (tablePanel) {
        tablePanel.style.display = "flex";
        document.getElementById("fcTableTitle").textContent = spec.title;
        document.getElementById("fcTableSub").textContent = spec.subtitle;
        document.getElementById("fcTableCount").textContent = `${rows.length} entries`;
        document.getElementById("fcDataTable").innerHTML = `
          <thead><tr>${spec.columns.map(c => `<th>${c}</th>`).join("")}</tr></thead>
          <tbody>${rows.map(r => `<tr>${r.map(c => `<td>${c}</td>`).join("")}</tr>`).join("")}</tbody>
        `;
      }
      return;
    }
    if (splitEl) splitEl.style.display = "grid";
    if (tablePanel) tablePanel.style.display = "none";
    if (multiSplit) multiSplit.style.display = "none";

    const fList = FORMULAS.filter(f => !q || f.title.toLowerCase().includes(q) || f.cat.toLowerCase().includes(q) || f.copy.toLowerCase().includes(q));
    const cList = CONSTANTS.filter(([n, s, v]) => !q || n.toLowerCase().includes(q) || s.toLowerCase().includes(q) || v.toLowerCase().includes(q));

    document.getElementById("fcFormulaCount").textContent = `${fList.length} equations`;
    document.getElementById("fcConstCount").textContent = `${cList.length} physical constants`;

    const fBox = document.getElementById("fcFormulasList");
    fBox.innerHTML = fList.map((f, idx) => `
      <div class="formula-card">
        <div class="formula-meta"><div class="formula-cat">${f.cat}</div><div class="formula-name">${f.title}</div></div>
        <div class="formula-eq">${f.html}</div>
        <button class="glass-btn" data-copy="${idx}" style="padding:6px 9px;" title="Copy">📋</button>
      </div>
    `).join("");
    fBox.querySelectorAll("button[data-copy]").forEach(btn => {
      btn.addEventListener("click", () => {
        navigator.clipboard?.writeText(fList[Number(btn.dataset.copy)].copy);
        btn.textContent = "✓";
        setTimeout(() => (btn.textContent = "📋"), 900);
      });
    });

    const cBox = document.getElementById("fcConstantsList");
    cBox.innerHTML = `
      <div class="const-table">
        <div class="const-row head"><span>Quantity</span><span style="text-align:center">Symbol</span><span style="text-align:right">Approximate Value</span></div>
        ${cList.map(([n, s, v]) => `<div class="const-row"><span>${n}</span><strong style="text-align:center;color:var(--accent)">${s}</strong><strong style="text-align:right">${v}</strong></div>`).join("")}
      </div>
    `;
  }
  renderFCTabs();
  document.getElementById("fcSearch").addEventListener("input", renderFormulasConstants);

  // ---------- 4. 3D Molecule Renderer & Molecule Builder ----------
  function draw3DMolecule(canvas, mol, rotX, rotY, mode, zoom = 1) {
    const ctx = canvas.getContext("2d");
    const dpr = window.devicePixelRatio || 1;
    const w = canvas.clientWidth, h = canvas.clientHeight;
    if (!w || !h) return;
    if (canvas.width !== w * dpr || canvas.height !== h * dpr) {
      canvas.width = w * dpr; canvas.height = h * dpr;
    }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);

    if (!mol || !mol.atoms || !mol.atoms.length) return;
    let maxR = 1.25;
    mol.atoms.forEach(([, x, y, z]) => {
      const d = Math.hypot(x, y, z);
      if (d > maxR) maxR = d;
    });
    const isMini = Math.min(w, h) < 220;
    const scale = Math.min(Math.min(w, h) * (isMini ? 0.36 : 0.34) / maxR, 82) * zoom;
    const cx = w / 2, cy = h / 2;

    const pts = mol.atoms.map(([z, x, y, zp], idx) => {
      const cosY = Math.cos(rotY), sinY = Math.sin(rotY);
      const x1 = x * cosY - zp * sinY;
      const z1 = x * sinY + zp * cosY;
      const cosX = Math.cos(rotX), sinX = Math.sin(rotX);
      const y2 = y * cosX - z1 * sinX;
      const z2 = y * sinX + z1 * cosX;
      return { z, x: cx + x1 * scale, y: cy - y2 * scale, depth: z2, idx };
    });

    // Match native macOS SceneKit proportion: atom radius scales with zoom/molecule size (~0.24-0.32x bond length)
    const rBase = Math.max(4.8, Math.min(isMini ? 14 : 21, scale * 0.32));

    if (mode === "cloud") {
      const cosY = Math.cos(rotY), sinY = Math.sin(rotY);
      const cosX = Math.cos(rotX), sinX = Math.sin(rotX);
      const golden = Math.PI * (3 - Math.sqrt(5));
      pts.forEach((p, idx) => {
        const el = BY_Z.get(p.z);
        const en = (el && el.en) ? el.en : 2.2;
        const enFactor = Math.min(1.35, Math.max(0.85, en / 2.5));
        const rad = (p.z === 1 ? rBase * 2.15 : rBase * 3.15) * enFactor;
        const grad = ctx.createRadialGradient(p.x, p.y, 1, p.x, p.y, rad);
        grad.addColorStop(0, "rgba(14, 165, 233, 0.44)");
        grad.addColorStop(0.55, "rgba(56, 189, 248, 0.24)");
        grad.addColorStop(1, "rgba(56, 189, 248, 0)");
        ctx.fillStyle = grad;
        ctx.beginPath(); ctx.arc(p.x, p.y, rad, 0, Math.PI * 2); ctx.fill();

        const rawAtom = mol.atoms[idx];
        if (rawAtom) {
          const [, ax, ay, az] = rawAtom;
          const dotCount = p.z === 1 ? 14 : 26;
          const shellR = p.z === 1 ? 0.62 : 0.92;
          ctx.fillStyle = "rgba(2, 132, 199, 0.55)";
          for (let k = 0; k < dotCount; k++) {
            const t = (k + 0.5) / dotCount;
            const y0 = 1 - 2 * t;
            const rr = Math.sqrt(Math.max(0, 1 - y0 * y0));
            const th = golden * k + idx * 1.7;
            const radial = shellR * (0.45 + 0.55 * ((k * 0.37) % 1));
            const dx = ax + Math.cos(th) * rr * radial;
            const dy = ay + y0 * radial;
            const dz = az + Math.sin(th) * rr * radial;
            const x1 = dx * cosY - dz * sinY, z1 = dx * sinY + dz * cosY;
            const y2 = dy * cosX - z1 * sinX;
            ctx.beginPath();
            ctx.arc(cx + x1 * scale, cy - y2 * scale, isMini ? 1.1 : 1.55, 0, Math.PI * 2);
            ctx.fill();
          }
        }
      });
    } else if (mode === "orbital") {
      pts.forEach(p => {
        const rad = p.z === 1 ? rBase * 1.55 : rBase * 2.35;
        const grad = ctx.createRadialGradient(p.x, p.y, 2, p.x, p.y, rad);
        grad.addColorStop(0, "rgba(124, 58, 237, 0.34)");
        grad.addColorStop(0.65, "rgba(139, 92, 246, 0.16)");
        grad.addColorStop(1, "rgba(139, 92, 246, 0)");
        ctx.fillStyle = grad;
        ctx.beginPath(); ctx.arc(p.x, p.y, rad, 0, Math.PI * 2); ctx.fill();
        if (p.z !== 1) {
          ctx.strokeStyle = "rgba(124, 58, 237, 0.24)";
          ctx.lineWidth = 1;
          ctx.beginPath(); ctx.arc(p.x, p.y, rad * 0.72, 0, Math.PI * 2); ctx.stroke();
        }
      });
      (mol.bonds || []).forEach(([i, j, order]) => {
        if (order !== undefined && order < 1) return;
        const a = pts[i], b = pts[j];
        if (!a || !b) return;
        const dx = b.x - a.x, dy = b.y - a.y;
        const len = Math.hypot(dx, dy);
        if (len < 4) return;
        const ang = Math.atan2(dy, dx);
        const mx = (a.x + b.x) * 0.5, my = (a.y + b.y) * 0.5;
        const rx = Math.max(12, len * 0.44);
        const ry = Math.max(7, rBase * (order >= 2 ? 0.92 : 0.72));
        ctx.save();
        ctx.translate(mx, my);
        ctx.rotate(ang);
        const sg = ctx.createRadialGradient(0, 0, 2, 0, 0, rx);
        sg.addColorStop(0, "rgba(14, 165, 233, 0.34)");
        sg.addColorStop(1, "rgba(14, 165, 233, 0.08)");
        ctx.fillStyle = sg;
        ctx.strokeStyle = "rgba(2, 132, 199, 0.42)";
        ctx.lineWidth = 1.1;
        ctx.beginPath(); ctx.ellipse(0, 0, rx, ry, 0, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
        if ((order || 1) >= 2) {
          const piOff = ry * 1.15;
          [[-piOff, "rgba(124, 58, 237, 0.30)", "rgba(124, 58, 237, 0.45)"], [piOff, "rgba(236, 72, 153, 0.26)", "rgba(219, 39, 119, 0.42)"]].forEach(([oy, fillC, strC]) => {
            ctx.fillStyle = fillC;
            ctx.strokeStyle = strC;
            ctx.beginPath(); ctx.ellipse(0, oy, rx * 0.85, ry * 0.52, 0, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
          });
        }
        ctx.restore();
      });
    }

    // Bonds
    const isMainBuilder = (canvas.id === "mbCanvas");
    if (isMainBuilder) { mbLastPts = []; mbLastBonds = []; }
    const singleW = Math.max(1.5, Math.min(isMini ? 3.5 : 4.6, rBase * 0.24));
    const multiW = Math.max(1.0, singleW * 0.62);
    const multiOff = Math.max(1.6, singleW * 0.78);
    (mol.bonds || []).forEach(([i, j, order], bIdx) => {
      const a = pts[i], b = pts[j];
      if (!a || !b) return;
      if (order !== undefined && order < 1) {
        ctx.save();
        ctx.strokeStyle = "rgba(14, 132, 199, 0.48)";
        ctx.lineWidth = Math.max(1.1, singleW * 0.62);
        ctx.lineCap = "round";
        ctx.setLineDash([4, 4]);
        ctx.beginPath();
        ctx.moveTo(a.x, a.y);
        ctx.lineTo(b.x, b.y);
        ctx.stroke();
        ctx.restore();
        return;
      }
      if (isMainBuilder) mbLastBonds.push({ bIdx, x1: a.x, y1: a.y, x2: b.x, y2: b.y });
      const dx = b.x - a.x, dy = b.y - a.y, len = Math.hypot(dx, dy) || 1;
      const nx = -dy / len, ny = dx / len;
      const offsets = order === 1 ? [0] : (order === 2 ? [-multiOff, multiOff] : [-multiOff * 1.4, 0, multiOff * 1.4]);
      ctx.strokeStyle = "rgba(95, 106, 122, 0.78)";
      ctx.lineWidth = order === 1 ? singleW : multiW;
      ctx.lineCap = "round";
      offsets.forEach(off => {
        ctx.beginPath();
        ctx.moveTo(a.x + nx * off, a.y + ny * off);
        ctx.lineTo(b.x + nx * off, b.y + ny * off);
        ctx.stroke();
      });
    });

    // Atoms
    const lightCPK = new Set([1, 2, 4, 5, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 20, 47, 56, 80]);
    [...pts].sort((a, b) => a.depth - b.depth).forEach(p => {
      const r = (p.z === 1 ? rBase * 0.68 : rBase);
      if (isMainBuilder) mbLastPts.push({ idx: p.idx, x: p.x, y: p.y, r, depth: p.depth, z: p.z });
      if (isMainBuilder && (p.idx === mbSelectedIdx || p.idx === mbDropTargetIdx)) {
        ctx.save();
        ctx.strokeStyle = p.idx === mbDropTargetIdx ? "#00d4ff" : "#0099e6";
        ctx.lineWidth = 2.6;
        ctx.beginPath(); ctx.arc(p.x, p.y, r + 4, 0, Math.PI * 2); ctx.stroke();
        ctx.fillStyle = "rgba(0, 188, 240, 0.14)";
        ctx.beginPath(); ctx.arc(p.x, p.y, r + 4, 0, Math.PI * 2); ctx.fill();
        ctx.restore();
      }
      const base = CPK[p.z] || "#6699cc";
      const grad = ctx.createRadialGradient(p.x - r * 0.32, p.y - r * 0.32, r * 0.1, p.x, p.y, r);
      grad.addColorStop(0, "#ffffff");
      grad.addColorStop(0.45, base);
      grad.addColorStop(1, "rgba(0,0,0,0.28)");
      ctx.fillStyle = grad;
      ctx.beginPath(); ctx.arc(p.x, p.y, r, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = "rgba(0,0,0,0.16)";
      ctx.lineWidth = 0.8; ctx.stroke();

      if (r >= 5.2) {
        const el = BY_Z.get(p.z);
        ctx.fillStyle = lightCPK.has(p.z) ? "#1a1d24" : "#ffffff";
        ctx.font = `700 ${Math.max(6, Math.round(p.z === 1 ? r * 0.68 : r * 0.56))}px var(--font-sans)`;
        ctx.textAlign = "center"; ctx.textBaseline = "middle";
        ctx.fillText(el ? el.sym : "X", p.x, p.y);
      }
    });

    // VSEPR 3D Overlay: lone-pair electron-domain lobes & bond-angle arc
    if (mode === "vsepr" && isMainBuilder) {
      const vsepr = Chem.analyzeVSEPR(mol.atoms, mol.bonds, mbSelectedIdx);
      if (vsepr && pts[vsepr.centerIdx]) {
        const cp = pts[vsepr.centerIdx];
        const cosY = Math.cos(rotY), sinY = Math.sin(rotY);
        const cosX = Math.cos(rotX), sinX = Math.sin(rotX);
        vsepr.lonePairDirs.forEach(([dx, dy, dz]) => {
          const x1 = dx * cosY - dz * sinY;
          const z1 = dx * sinY + dz * cosY;
          const y2 = dy * cosX - z1 * sinX;
          const px = x1, py = -y2;
          const len2D = Math.hypot(px, py) || 0.001;
          const ang = Math.atan2(py, px);
          const lobeDist = scale * 0.78;
          const lx = cp.x + px * lobeDist;
          const ly = cp.y + py * lobeDist;

          ctx.save();
          ctx.translate(lx, ly);
          ctx.rotate(ang);
          const rx = Math.max(14, scale * 0.42 * Math.min(1, 0.4 + len2D * 0.6));
          const ry = Math.max(11, scale * 0.25);
          const lg = ctx.createRadialGradient(0, 0, 2, 0, 0, rx);
          lg.addColorStop(0, "rgba(139, 92, 246, 0.36)");
          lg.addColorStop(1, "rgba(139, 92, 246, 0.08)");
          ctx.fillStyle = lg;
          ctx.strokeStyle = "rgba(124, 58, 237, 0.55)";
          ctx.lineWidth = 1.3;
          ctx.setLineDash([4, 3]);
          ctx.beginPath();
          ctx.ellipse(0, 0, rx, ry, 0, 0, Math.PI * 2);
          ctx.fill();
          ctx.stroke();
          ctx.setLineDash([]);
          ctx.fillStyle = "#7c3aed";
          ctx.beginPath(); ctx.arc(rx * 0.18, -3.5, 2.5, 0, Math.PI * 2); ctx.fill();
          ctx.beginPath(); ctx.arc(rx * 0.18, 3.5, 2.5, 0, Math.PI * 2); ctx.fill();
          ctx.restore();
        });

        if (vsepr.neighborIndices.length >= 2 && vsepr.bondAngle !== "—") {
          const n1 = pts[vsepr.neighborIndices[0]];
          const n2 = pts[vsepr.neighborIndices[1]];
          if (n1 && n2) {
            const a1 = Math.atan2(n1.y - cp.y, n1.x - cp.x);
            const a2 = Math.atan2(n2.y - cp.y, n2.x - cp.x);
            let diff = a2 - a1;
            while (diff > Math.PI) diff -= Math.PI * 2;
            while (diff < -Math.PI) diff += Math.PI * 2;
            const arcR = Math.max(22, scale * 0.48);
            ctx.save();
            ctx.strokeStyle = "rgba(13, 158, 224, 0.78)";
            ctx.lineWidth = 1.6;
            ctx.setLineDash([3, 3]);
            ctx.beginPath();
            ctx.arc(cp.x, cp.y, arcR, a1, a1 + diff, diff < 0);
            ctx.stroke();
            ctx.setLineDash([]);
            const midA = a1 + diff * 0.5;
            const tx = cp.x + Math.cos(midA) * (arcR + 14);
            const ty = cp.y + Math.sin(midA) * (arcR + 14);
            ctx.fillStyle = "#0369a1";
            ctx.font = "700 11px var(--font-sans)";
            ctx.textAlign = "center"; ctx.textBaseline = "middle";
            ctx.fillText(vsepr.bondAngle, tx, ty);
            ctx.restore();
          }
        }
      }
    }

    // 3D Measure Mode Overlay (2 atoms -> distance in Å, 3 atoms -> bond angle in °)
    if (isMainBuilder && mbMeasureMode && mbMeasureIndices.length) {
      mbMeasureIndices.forEach((aIdx, order) => {
        const p = pts[aIdx];
        if (!p) return;
        ctx.save();
        ctx.strokeStyle = "#f59e0b";
        ctx.lineWidth = 2.6;
        ctx.beginPath(); ctx.arc(p.x, p.y, (p.z === 1 ? rBase * 0.68 : rBase) + 6, 0, Math.PI * 2); ctx.stroke();
        ctx.fillStyle = "#d97706";
        ctx.font = "700 10px var(--font-sans)";
        ctx.fillText(String(order + 1), p.x + 11, p.y - 11);
        ctx.restore();
      });
      if (mbMeasureIndices.length === 2) {
        const [i0, i1] = mbMeasureIndices;
        const a0 = mol.atoms[i0], a1 = mol.atoms[i1];
        const p0 = pts[i0], p1 = pts[i1];
        if (a0 && a1 && p0 && p1) {
          const distA = Math.hypot(a1[1] - a0[1], a1[2] - a0[2], a1[3] - a0[3]);
          ctx.save();
          ctx.strokeStyle = "#f59e0b";
          ctx.lineWidth = 2;
          ctx.setLineDash([5, 4]);
          ctx.beginPath(); ctx.moveTo(p0.x, p0.y); ctx.lineTo(p1.x, p1.y); ctx.stroke();
          ctx.setLineDash([]);
          const mx = (p0.x + p1.x) * 0.5, my = (p0.y + p1.y) * 0.5;
          ctx.fillStyle = "rgba(255,255,255,0.92)";
          ctx.fillRect(mx - 26, my - 10, 52, 20);
          ctx.fillStyle = "#b45309";
          ctx.font = "700 11px var(--font-sans)";
          ctx.textAlign = "center"; ctx.textBaseline = "middle";
          ctx.fillText(`${distA.toFixed(2)} Å`, mx, my);
          ctx.restore();
        }
      } else if (mbMeasureIndices.length === 3) {
        const [i0, i1, i2] = mbMeasureIndices;
        const a0 = mol.atoms[i0], a1 = mol.atoms[i1], a2 = mol.atoms[i2];
        const p0 = pts[i0], p1 = pts[i1], p2 = pts[i2];
        if (a0 && a1 && a2 && p0 && p1 && p2) {
          const v1 = [a0[1] - a1[1], a0[2] - a1[2], a0[3] - a1[3]];
          const v2 = [a2[1] - a1[1], a2[2] - a1[2], a2[3] - a1[3]];
          const l1 = Math.hypot(...v1) || 1, l2 = Math.hypot(...v2) || 1;
          const cosT = Math.max(-1, Math.min(1, (v1[0] * v2[0] + v1[1] * v2[1] + v1[2] * v2[2]) / (l1 * l2)));
          const deg = Math.acos(cosT) * 180 / Math.PI;
          ctx.save();
          ctx.strokeStyle = "#f59e0b";
          ctx.lineWidth = 2;
          ctx.setLineDash([5, 4]);
          ctx.beginPath(); ctx.moveTo(p0.x, p0.y); ctx.lineTo(p1.x, p1.y); ctx.lineTo(p2.x, p2.y); ctx.stroke();
          ctx.setLineDash([]);
          ctx.fillStyle = "rgba(255,255,255,0.92)";
          ctx.fillRect(p1.x - 28, p1.y - 32, 56, 20);
          ctx.fillStyle = "#b45309";
          ctx.font = "700 11px var(--font-sans)";
          ctx.textAlign = "center"; ctx.textBaseline = "middle";
          ctx.fillText(`${deg.toFixed(1)}°`, p1.x, p1.y - 22);
          ctx.restore();
        }
      }
    }
    // 3D Dipole Moment Vector & Partial Charges (δ+ → δ−)
    if (isMainBuilder && mbShowDipole) {
      const dInfo = Chem.analyzeMolecule(mol.atoms, mol.bonds);
      if (dInfo) {
        const charges = dInfo.partialCharges || [];
        pts.forEach(p => {
          const q = charges[p.idx] || 0;
          if (Math.abs(q) >= 0.25) {
            const r = p.z === 1 ? rBase * 0.68 : rBase;
            ctx.save();
            ctx.font = "700 9.5px var(--font-sans)";
            ctx.textAlign = "center"; ctx.textBaseline = "middle";
            ctx.fillStyle = q > 0 ? "#0284c7" : "#dc2626";
            ctx.fillText(q > 0 ? "δ+" : "δ−", p.x, p.y - r - 8);
            ctx.restore();
          }
        });
        const [dx, dy, dz] = dInfo.dipoleVector || [0, 0, 0];
        const mag = dInfo.dipoleMag || 0;
        if (mag >= 0.12) {
          const cosY = Math.cos(rotY), sinY = Math.sin(rotY);
          const x1 = dx * cosY - dz * sinY, z1 = dx * sinY + dz * cosY;
          const cosX = Math.cos(rotX), sinX = Math.sin(rotX);
          const y2 = dy * cosX - z1 * sinX;
          const ux = x1 / mag, uy = -y2 / mag;
          const halfLen = Math.min(82, Math.max(36, scale * 1.15));
          const sx = cx - ux * halfLen, sy = cy - uy * halfLen;
          const ex = cx + ux * halfLen, ey = cy + uy * halfLen;
          const ang = Math.atan2(ey - sy, ex - sx);
          ctx.save();
          ctx.strokeStyle = "#0284c7"; ctx.fillStyle = "#0284c7"; ctx.lineWidth = 2.8; ctx.lineCap = "round";
          ctx.beginPath(); ctx.moveTo(sx, sy); ctx.lineTo(ex, ey); ctx.stroke();
          const tx = sx + Math.cos(ang) * 9, ty = sy + Math.sin(ang) * 9;
          const px = -Math.sin(ang) * 6, py = Math.cos(ang) * 6;
          ctx.beginPath(); ctx.moveTo(tx - px, ty - py); ctx.lineTo(tx + px, ty + py); ctx.stroke();
          ctx.beginPath();
          ctx.moveTo(ex, ey);
          ctx.lineTo(ex - 11 * Math.cos(ang - 0.42), ey - 11 * Math.sin(ang - 0.42));
          ctx.lineTo(ex - 11 * Math.cos(ang + 0.42), ey - 11 * Math.sin(ang + 0.42));
          ctx.closePath(); ctx.fill();
          ctx.font = "700 11px var(--font-sans)"; ctx.textAlign = "center"; ctx.textBaseline = "bottom";
          ctx.fillText(`μ = ${mag.toFixed(2)} (${dInfo.polarity})`, ex, ey - 8);
          ctx.restore();
        } else {
          ctx.save();
          ctx.fillStyle = "rgba(15, 23, 42, 0.72)";
          ctx.font = "700 11px var(--font-sans)"; ctx.textAlign = "right"; ctx.textBaseline = "bottom";
          ctx.fillText("Net Dipole μ ≈ 0 (Nonpolar)", w - 14, h - 14);
          ctx.restore();
        }
      }
    }
  }

  // Molecule Builder State
  let mbMol = JSON.parse(JSON.stringify(BY_ID.get("CH4") || Chem.resolve("CH4")));
  let mbRotX = 0.25, mbRotY = 0.4, mbMode = "ball", mbAuto = true, mbDrag = false, mbLast = [0, 0], mbDownPos = [0, 0], mbZoom = 1;
  let mbSelectedIdx = null, mbDropTargetIdx = null, mbLastPts = [], mbLastBonds = [], mbMeasureMode = false, mbMeasureIndices = [], mbShowDipole = false;
  let mbAtomicMode = "bohr", mbAtomicAnim = true, mbAtomicZoom = 1.0, mbAtomicRotX = 0.28, mbAtomicRotY = 0.42, mbAtomicPhase = 0, mbAtomicLastFrame = performance.now(), mbAtomicDrag = false, mbAtomicLast = [0, 0], mbAtomicOverrideZ = null;
  let mbAtomicLastZ = 6, mbAtomicNeutronOff = 0, mbAtomicChargeOff = 0, mbAtomicHighlightSub = null;
  function getBuilderAtomicZ() {
    if (mbSelectedIdx !== null && mbMol.atoms && mbMol.atoms[mbSelectedIdx]) return mbMol.atoms[mbSelectedIdx][0];
    if (mbAtomicOverrideZ) return mbAtomicOverrideZ;
    if (mbMol.atoms && mbMol.atoms.length) {
      let bestZ = mbMol.atoms[0][0];
      mbMol.atoms.forEach(a => { if (a[0] > bestZ) bestZ = a[0]; });
      return bestZ;
    }
    return 6;
  }
  function buildAtomicStateForZ(z) {
    const el = BY_Z.get(z) || BY_Z.get(6);
    const protons = el.z;
    const defN = Math.max(0, Math.round(el.mass) - protons);
    const neutrons = Math.max(0, defN + mbAtomicNeutronOff);
    const electrons = Math.max(0, Math.min(118, protons - mbAtomicChargeOff));
    const massNumber = protons + neutrons;
    const subshells = Chem.atomic.getSubshells(protons, electrons);
    const shells = Chem.atomic.getShells(subshells);
    const chargeLabel = mbAtomicChargeOff === 0 ? "Neutral" : (Math.abs(mbAtomicChargeOff) === 1 ? (mbAtomicChargeOff > 0 ? "+" : "−") : `${Math.abs(mbAtomicChargeOff)}${mbAtomicChargeOff > 0 ? "+" : "−"}`);
    return { el, protons, defN, neutrons, electrons, massNumber, subshells, shells, chargeLabel };
  }
  function updateMbAtomicPanel() {
    const z = getBuilderAtomicZ();
    if (z !== mbAtomicLastZ) {
      mbAtomicLastZ = z;
      mbAtomicNeutronOff = 0;
      mbAtomicChargeOff = 0;
      mbAtomicHighlightSub = null;
    }
    const pill = document.getElementById("mbAtomicPill");
    const ctrl = document.getElementById("mbAtomicControls");
    const cfg = document.getElementById("mbAtomicConfig");
    if (!pill || !cfg) return;
    const st = buildAtomicStateForZ(z);
    pill.innerHTML = `${Chem.atomic.toSup(st.massNumber)}${st.el.sym}${mbAtomicChargeOff !== 0 ? `<sup>${st.chargeLabel}</sup>` : ""} • ${st.el.name}`;
    if (ctrl) {
      ctrl.innerHTML = `
        <span>p⁺ <strong>${st.protons}</strong></span>
        <span style="display:inline-flex;align-items:center;gap:3px;">n⁰ <button type="button" class="as-mini-btn" id="mbANMinus">⊖</button><strong>${st.neutrons}</strong><button type="button" class="as-mini-btn" id="mbANPlus">⊕</button></span>
        <span style="display:inline-flex;align-items:center;gap:3px;">e⁻ <button type="button" class="as-mini-btn" id="mbAEMinus">⊖</button><strong>${st.electrons}</strong><button type="button" class="as-mini-btn" id="mbAEPlus">⊕</button></span>
        ${(mbAtomicNeutronOff !== 0 || mbAtomicChargeOff !== 0 || mbAtomicHighlightSub) ? `<button type="button" class="as-mini-btn" id="mbAResetBtn" style="color:var(--accent);font-size:10.5px;">Reset</button>` : `<span>${st.chargeLabel}</span>`}
      `;
      document.getElementById("mbANMinus")?.addEventListener("click", () => { mbAtomicNeutronOff = Math.max(-st.defN, mbAtomicNeutronOff - 1); updateMbAtomicPanel(); });
      document.getElementById("mbANPlus")?.addEventListener("click", () => { mbAtomicNeutronOff = Math.min(20, mbAtomicNeutronOff + 1); updateMbAtomicPanel(); });
      document.getElementById("mbAEMinus")?.addEventListener("click", () => { mbAtomicChargeOff = Math.min(st.protons, mbAtomicChargeOff + 1); updateMbAtomicPanel(); });
      document.getElementById("mbAEPlus")?.addEventListener("click", () => { mbAtomicChargeOff = Math.max(st.protons - 118, mbAtomicChargeOff - 1); updateMbAtomicPanel(); });
      document.getElementById("mbAResetBtn")?.addEventListener("click", () => { mbAtomicNeutronOff = 0; mbAtomicChargeOff = 0; mbAtomicHighlightSub = null; updateMbAtomicPanel(); });
    }
    const valence = st.shells.length ? st.shells[st.shells.length - 1].count : 0;
    const pills = st.subshells.slice(-5).map(s => {
      const hl = mbAtomicHighlightSub === s.label;
      return `<button type="button" class="as-sub-pill" data-mbsub="${s.label}" style="padding:2px 6px;font-size:10px;background:${hl ? s.color : hexToRgba(s.color, 0.16)};color:${hl ? "#fff" : "rgba(15,23,42,0.86)"};">${s.formatted}</button>`;
    }).join("");
    const shellStr = st.shells.map(sh => `${sh.letter}:${sh.count}`).join(" · ");
    cfg.innerHTML = `<div style="display:flex;gap:4px;flex-wrap:wrap;align-items:center;">${pills}</div><span>${shellStr} • Val e⁻: <strong style="color:var(--accent);">${valence}</strong></span>`;
    cfg.querySelectorAll("[data-mbsub]").forEach(b => b.addEventListener("click", () => {
      mbAtomicHighlightSub = (mbAtomicHighlightSub === b.dataset.mbsub) ? null : b.dataset.mbsub;
      updateMbAtomicPanel();
    }));
  }
  const mbUndoStack = [], mbRedoStack = [];
  function syncUndoRedoButtons() {
    const uBtn = document.getElementById("mbUndoBtn");
    const rBtn = document.getElementById("mbRedoBtn");
    if (uBtn) uBtn.disabled = mbUndoStack.length === 0;
    if (rBtn) rBtn.disabled = mbRedoStack.length === 0;
  }
  function pushBuilderSnapshot() {
    mbUndoStack.push(JSON.stringify(mbMol));
    if (mbUndoStack.length > 40) mbUndoStack.shift();
    mbRedoStack.length = 0;
    syncUndoRedoButtons();
  }
  function undoBuilder() {
    if (!mbUndoStack.length) return;
    mbRedoStack.push(JSON.stringify(mbMol));
    mbMol = JSON.parse(mbUndoStack.pop());
    mbSelectedIdx = null; mbDropTargetIdx = null; mbMeasureIndices = [];
    updateBuilderPill();
  }
  function redoBuilder() {
    if (!mbRedoStack.length) return;
    mbUndoStack.push(JSON.stringify(mbMol));
    mbMol = JSON.parse(mbRedoStack.pop());
    mbSelectedIdx = null; mbDropTargetIdx = null; mbMeasureIndices = [];
    updateBuilderPill();
  }

  function mbMaxRealValence(z) {
    switch (z) {
      case 1: return 1;
      case 2: case 10: case 18: case 36: case 86: case 118: return 0;
      case 3: case 11: case 19: case 37: case 55: case 87: return 1;
      case 4: case 12: case 20: case 38: case 56: case 88: return 2;
      case 5: case 13: case 31: case 49: case 81: return 4;
      case 6: case 14: case 32: case 50: case 82: return 4;
      case 7: return 4;
      case 15: case 33: case 51: return 5;
      case 8: return 2;
      case 16: case 34: case 52: return 6;
      case 9: return 1;
      case 17: case 35: case 53: return 7;
      case 54: return 8;
      default: {
        const el = BY_Z.get(z);
        if (el && el.cat === "transition") {
          if (el.c === 5) return 5;
          if (el.c === 6) return 6;
          if (el.c === 7) return 7;
          if (el.c === 8) return 8;
          return 6;
        }
        return Math.max(1, (el && el.val) ? el.val : 4);
      }
    }
  }

  function mbBondOrderSum(idx) {
    return (mbMol.bonds || []).reduce((sum, [i, j, ord]) => ((i === idx || j === idx) && (ord === undefined || ord >= 1)) ? sum + (ord || 1) : sum, 0);
  }

  function removeBuilderAtom(idx) {
    if (idx === null || !mbMol.atoms || idx < 0 || idx >= mbMol.atoms.length) return;
    pushBuilderSnapshot();
    const atomsZ = mbMol.atoms.map(a => a[0]).filter((_, i) => i !== idx);
    if (!atomsZ.length) {
      mbMol = { formula: "Empty", name: "Empty Canvas", atoms: [], bonds: [] };
      mbSelectedIdx = null;
      updateBuilderPill();
      return;
    }
    const bonds = (mbMol.bonds || [])
      .filter(([i, j]) => i !== idx && j !== idx)
      .map(([i, j, ord]) => [i > idx ? i - 1 : i, j > idx ? j - 1 : j, ord || 1]);
    const built = Chem.layout3D(atomsZ, bonds);
    const counts = {};
    atomsZ.forEach(az => { counts[az] = (counts[az] || 0) + 1; });
    mbMol = { formula: Chem.formatFormula(counts, BY_Z), name: `${atomsZ.length} atoms`, atoms: built.atoms, bonds: built.bonds, elementCounts: counts };
    mbSelectedIdx = null;
    updateBuilderPill();
  }

  function renderAtomEditBar() {
    const bar = document.getElementById("mbAtomEditBar");
    if (!bar) return;
    if (mbSelectedIdx === null || !mbMol.atoms || !mbMol.atoms[mbSelectedIdx]) {
      bar.style.display = "none";
      bar.innerHTML = "";
      return;
    }
    const z = mbMol.atoms[mbSelectedIdx][0];
    const el = BY_Z.get(z);
    const sym = el ? el.sym : "?";
    const used = mbBondOrderSum(mbSelectedIdx);
    const maxV = mbMaxRealValence(z);
    const canBond = maxV >= 1;
    const quick = [[1, "H"], [6, "C"], [8, "O"], [7, "N"]];
    bar.innerHTML = `
      <span class="mb-edit-label${used > maxV ? " over" : ""}">${sym} • ${used}/${maxV} bonds</span>
      <span class="mb-edit-divider"></span>
      ${quick.map(([qz, lbl]) => `<button type="button" class="mb-edit-chip" data-quickz="${qz}" ${canBond ? "" : "disabled"} title="${used >= maxV ? `Bond a new ${lbl} atom to ${sym}` : `Bond a new ${lbl} atom to selected ${sym}`}">+${lbl}</button>`).join("")}
      <button type="button" class="mb-edit-del" id="mbEditDelBtn" title="Remove selected ${sym}">
        <svg viewBox="0 0 16 16" width="12" height="12" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M2.5 4.2h11M6 4.2V2.7h4v1.5M4.2 4.2l.6 8.8h6.4l.6-8.8M6.6 6.8v4M9.4 6.8v4"/></svg>
      </button>
    `;
    bar.style.display = "flex";
    bar.querySelectorAll("[data-quickz]").forEach(btn => {
      btn.addEventListener("click", e => {
        e.stopPropagation();
        addBuilderAtom(Number(btn.dataset.quickz), mbSelectedIdx);
      });
    });
    const delBtn = document.getElementById("mbEditDelBtn");
    if (delBtn) {
      delBtn.addEventListener("click", e => {
        e.stopPropagation();
        removeBuilderAtom(mbSelectedIdx);
      });
    }
  }

  function updateBuilderPill() {
    const aCnt = (mbMol.atoms || []).length;
    const bCnt = (mbMol.bonds || []).length;
    const selAtom = (mbSelectedIdx !== null && mbMol.atoms && mbMol.atoms[mbSelectedIdx]) ? BY_Z.get(mbMol.atoms[mbSelectedIdx][0]) : null;
    const selText = selAtom ? ` • Selected: ${selAtom.sym}` : "";
    document.getElementById("mbFormulaPill").textContent = aCnt
      ? `${mbMol.formula} • ${aCnt}A / ${bCnt}B${selText}`
      : "Empty Canvas";
    syncUndoRedoButtons();
    renderAtomEditBar();
    updateMbAtomicPanel();
    const sdsEl = document.getElementById("mbSdsLink");
    if (sdsEl) {
      if (!sdsEl.dataset.home) sdsEl.dataset.home = sdsEl.href;
      const baseHome = sdsEl.dataset.home;
      const subMap = { "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4", "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9" };
      const asciiFormula = (mbMol.formula || "").replace(/[₀-₉]/g, ch => subMap[ch] || ch);
      const sdsQuery = (mbMol.name && !/^\d+ atoms$/i.test(mbMol.name) && mbMol.name !== "Empty Canvas") ? mbMol.name : asciiFormula;
      if (sdsQuery && sdsQuery !== "Empty") {
        const u = new URL(baseHome.replace("sdshome.html", "sds"));
        u.searchParams.set("store", "Scientific");
        u.searchParams.set("msdsKeyword", sdsQuery);
        sdsEl.href = u.toString();
      } else {
        sdsEl.href = baseHome;
      }
    }
    const propsBar = document.getElementById("mbPropsBar");
    if (propsBar) {
      if (!aCnt) {
        propsBar.innerHTML = `<span style="color:rgba(0,0,0,0.45)">Add or load a molecule to inspect molar mass, composition, hybridization &amp; polarity</span>`;
      } else {
        const info = Chem.analyzeMolecule(mbMol.atoms, mbMol.bonds);
        if (info) {
          const compStr = info.composition.map(c => `${c.sym} ${c.pct.toFixed(1)}%`).join(" · ");
          const isoHtml = info.isomers.length
            ? `<span style="opacity:0.4">|</span><span>Isomers:</span>` + info.isomers.map(iso => `<button type="button" class="mb-iso-btn" data-isoq="${iso.query}">${iso.name}</button>`).join("")
            : "";
          propsBar.innerHTML = `
            <span class="mb-prop-chip">M = ${info.molarMass.toFixed(2)} g/mol</span>
            <span>${compStr}</span>
            <span class="mb-prop-chip">Hybrid: ${info.hybridization}</span>
            <span class="mb-prop-chip">${info.polarity}${info.dipoleMag > 0 ? ` (μ≈${info.dipoleMag})` : ""}</span>
            ${isoHtml}
          `;
          const vsepr = Chem.analyzeVSEPR(mbMol.atoms, mbMol.bonds, mbSelectedIdx);
          if (vsepr) {
            const vBtn = document.createElement("button");
            vBtn.type = "button";
            vBtn.className = "mb-vsepr-btn";
            vBtn.id = "mbVseprChip";
            vBtn.title = `Electron geometry: ${vsepr.electronGeometry} • Lone pairs: ${vsepr.lonePairs}`;
            vBtn.textContent = `VSEPR (${vsepr.centerSym}): ${vsepr.axe} · ${vsepr.molecularGeometry} (${vsepr.bondAngle})`;
            vBtn.addEventListener("click", () => {
              const nextMode = mbMode === "vsepr" ? "ball" : "vsepr";
              document.querySelector(`#mbModeBar .nav-tab[data-mbmode="${nextMode}"]`)?.click();
            });
            propsBar.insertBefore(vBtn, propsBar.children[2] || null);
          }
          propsBar.querySelectorAll("[data-isoq]").forEach(btn => {
            btn.addEventListener("click", () => {
              mbSearchEl.value = btn.dataset.isoq;
              loadBuilderMolecule(btn.dataset.isoq);
            });
          });
        }
      }
    }
  }
  updateBuilderPill();

  let mbDraggingZ = null;
  const miniPT = document.getElementById("mbMiniPT");
  const mbPosMap = new Map(ELEMENTS.map(e => [`${e.r},${e.c}`, e]));
  for (const r of [1, 2, 3, 4, 5, 6, 7, 9, 10]) {
    for (let c = 1; c <= 18; c++) {
      const el = mbPosMap.get(`${r},${c}`);
      if (el) {
        const b = document.createElement("div");
        b.className = "mini-tile";
        b.setAttribute("role", "button");
        b.tabIndex = 0;
        b.draggable = true;
        b.style.gridRow = r; b.style.gridColumn = c;
        const col = CAT_COLORS[el.cat] || "#999999";
        b.style.background = hexToRgba(col, 0.12);
        b.innerHTML = `<span class="mz">${el.z}</span><span class="ms">${el.sym}</span>`;
        b.title = `${el.name} (${el.sym}) — Drag or click to add`;
        b.addEventListener("dragstart", e => {
          mbDraggingZ = el.z;
          if (e.dataTransfer) { e.dataTransfer.setData("text/plain", String(el.z)); e.dataTransfer.effectAllowed = "copy"; }
        });
        b.addEventListener("dragend", () => { mbDraggingZ = null; });
        b.addEventListener("click", () => {
          mbAtomicOverrideZ = el.z;
          addBuilderAtom(el.z);
        });
        miniPT.appendChild(b);
      } else if ((r === 6 || r === 7) && c === 3) {
        const ph = document.createElement("div");
        ph.className = "mini-tile";
        ph.style.gridRow = r; ph.style.gridColumn = c;
        ph.style.cursor = "default";
        ph.style.background = "linear-gradient(180deg, rgba(255,255,255,0.72) 0%, rgba(0,0,0,0.04) 100%)";
        ph.innerHTML = `<span class="mz" style="font-size:5.5px;white-space:nowrap;letter-spacing:-0.3px;">${r === 6 ? "57–71" : "89–103"}</span>`;
        miniPT.appendChild(ph);
      }
    }
  }

  function loadBuilderMolecule(queryOrSpecies) {
    const sp = (typeof queryOrSpecies === "object" && queryOrSpecies !== null)
      ? queryOrSpecies
      : Chem.resolve(queryOrSpecies);
    if (sp) {
      pushBuilderSnapshot();
      mbMol = JSON.parse(JSON.stringify(sp));
      mbSelectedIdx = null;
      mbDropTargetIdx = null;
      mbAtomicOverrideZ = null;
      mbZoom = 1;
      updateBuilderPill();
      document.getElementById("mbSuggestions").style.display = "none";
    } else {
      document.getElementById("mbFormulaPill").textContent = `Not found: "${queryOrSpecies}"`;
    }
  }

  const mbSearchEl = document.getElementById("mbSearch");
  const mbSuggEl = document.getElementById("mbSuggestions");
  mbSearchEl.addEventListener("input", () => {
    const q = mbSearchEl.value.trim();
    if (!q) { mbSuggEl.style.display = "none"; return; }
    const list = Chem.suggestions(q);
    if (!list.length) { mbSuggEl.style.display = "none"; return; }
    mbSuggEl.innerHTML = list.map((s, idx) =>
      `<div class="sugg-item" data-sidx="${idx}"><span><strong style="color:var(--accent)">${s.formula}</strong> • ${s.name}</span><span style="font-size:10.5px;color:rgba(0,0,0,0.45)">${s.sub || ""}</span></div>`
    ).join("");
    mbSuggEl.style.display = "flex";
    mbSuggEl.querySelectorAll("[data-sidx]").forEach(el => {
      el.addEventListener("click", () => {
        const picked = list[Number(el.dataset.sidx)];
        mbSearchEl.value = picked.name;
        loadBuilderMolecule(picked);
      });
    });
  });
  document.addEventListener("click", e => {
    if (!mbSuggEl.contains(e.target) && e.target !== mbSearchEl) mbSuggEl.style.display = "none";
  });

  document.getElementById("mbLoadBtn").addEventListener("click", () => loadBuilderMolecule(mbSearchEl.value));
  mbSearchEl.addEventListener("keydown", e => { if (e.key === "Enter") loadBuilderMolecule(e.target.value); });
  document.getElementById("mbPresetSelect").addEventListener("change", e => { if (e.target.value) loadBuilderMolecule(e.target.value); });
  document.getElementById("mbUndoBtn")?.addEventListener("click", undoBuilder);
  document.getElementById("mbRedoBtn")?.addEventListener("click", redoBuilder);
  window.addEventListener("keydown", e => {
    if (!(e.metaKey || e.ctrlKey) || e.altKey) return;
    const tag = (e.target && e.target.tagName) ? e.target.tagName.toLowerCase() : "";
    if (tag === "input" || tag === "textarea" || tag === "select") return;
    if (!document.getElementById("sec-moleculeBuilder")?.classList.contains("active")) return;
    if (e.key.toLowerCase() === "z" && !e.shiftKey) { e.preventDefault(); undoBuilder(); }
    else if ((e.key.toLowerCase() === "z" && e.shiftKey) || e.key.toLowerCase() === "y") { e.preventDefault(); redoBuilder(); }
  });
  document.getElementById("mbClearBtn").addEventListener("click", () => {
    pushBuilderSnapshot();
    mbMol = { formula: "Empty", name: "Empty Canvas", atoms: [], bonds: [] };
    mbSelectedIdx = null; mbDropTargetIdx = null; mbMeasureIndices = [];
    updateBuilderPill();
  });
  document.getElementById("mbMeasureBtn")?.addEventListener("click", e => {
    mbMeasureMode = !mbMeasureMode;
    mbMeasureIndices = [];
    e.currentTarget.classList.toggle("cyan", mbMeasureMode);
  });
  document.getElementById("mbDipoleBtn")?.addEventListener("click", e => {
    mbShowDipole = !mbShowDipole;
    e.currentTarget.classList.toggle("cyan", mbShowDipole);
  });
  document.getElementById("mbPngBtn")?.addEventListener("click", () => {
    if (!mbCanvas) return;
    const a = document.createElement("a");
    a.download = `${(mbMol.formula || "molecule").replace(/[^A-Za-z0-9_-]/g, "") || "molecule"}.png`;
    a.href = mbCanvas.toDataURL("image/png");
    a.click();
  });
  document.getElementById("mbXyzBtn")?.addEventListener("click", () => {
    const atoms = mbMol.atoms || [];
    if (!atoms.length) return;
    const lines = [String(atoms.length), mbMol.name || mbMol.formula || "Molecule"];
    atoms.forEach(([z, x, y, zp]) => {
      const sym = BY_Z.get(z)?.sym || "X";
      lines.push(`${sym} ${Number(x).toFixed(4)} ${Number(y).toFixed(4)} ${Number(zp).toFixed(4)}`);
    });
    const blob = new Blob([lines.join("\n") + "\n"], { type: "chemical/x-xyz" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.download = `${(mbMol.formula || "molecule").replace(/[^A-Za-z0-9_-]/g, "") || "molecule"}.xyz`;
    a.href = url;
    a.click();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  });
  document.getElementById("mbRotateBtn").addEventListener("click", e => {
    mbAuto = !mbAuto;
    e.currentTarget.classList.toggle("cyan", mbAuto);
  });
  document.querySelectorAll("#mbModeBar .nav-tab").forEach(b => {
    b.addEventListener("click", () => {
      document.querySelectorAll("#mbModeBar .nav-tab").forEach(x => x.classList.remove("active"));
      b.classList.add("active"); mbMode = b.dataset.mbmode;
    });
  });
  function hitTestMbAtom(clientX, clientY) {
    const rect = mbCanvas.getBoundingClientRect();
    const mx = clientX - rect.left, my = clientY - rect.top;
    for (let i = mbLastPts.length - 1; i >= 0; i--) {
      const p = mbLastPts[i];
      if (Math.hypot(p.x - mx, p.y - my) <= p.r + 7) return p.idx;
    }
    return null;
  }
  function hitTestMbBond(clientX, clientY) {
    const rect = mbCanvas.getBoundingClientRect();
    const mx = clientX - rect.left, my = clientY - rect.top;
    let bestIdx = null, bestDist = 10;
    mbLastBonds.forEach(b => {
      const dx = b.x2 - b.x1, dy = b.y2 - b.y1;
      const l2 = dx * dx + dy * dy;
      if (l2 < 1) return;
      const t = Math.max(0.15, Math.min(0.85, ((mx - b.x1) * dx + (my - b.y1) * dy) / l2));
      const d = Math.hypot(mx - (b.x1 + t * dx), my - (b.y1 + t * dy));
      if (d < bestDist) { bestDist = d; bestIdx = b.bIdx; }
    });
    return bestIdx;
  }
  function cycleBuilderBond(bondIdx) {
    if (bondIdx === null || !mbMol.bonds || !mbMol.bonds[bondIdx]) return;
    pushBuilderSnapshot();
    const [u, v, ord] = mbMol.bonds[bondIdx];
    const nextOrd = (ord || 1) >= 3 ? 1 : (ord || 1) + 1;
    mbMol.bonds[bondIdx][2] = nextOrd;
    mbMol.atoms = relaxExisting3D(mbMol.atoms, mbMol.bonds);
    updateBuilderPill();
  }
  function relaxExisting3D(atoms, bonds) {
    const n = atoms.length;
    if (n <= 1) return atoms;
    const pos = atoms.map(a => [a[1], a[2], a[3]]);
    const restLen = 1.45;
    for (let iter = 0; iter < 55; iter++) {
      const forces = Array.from({ length: n }, () => [0, 0, 0]);
      for (let i = 0; i < n; i++) {
        for (let j = i + 1; j < n; j++) {
          const dx = pos[i][0] - pos[j][0];
          const dy = pos[i][1] - pos[j][1];
          const dz = pos[i][2] - pos[j][2];
          const d2 = dx * dx + dy * dy + dz * dz + 0.04;
          const d = Math.sqrt(d2);
          const f = 1.15 / d2;
          const fx = (dx / d) * f, fy = (dy / d) * f, fz = (dz / d) * f;
          forces[i][0] += fx; forces[i][1] += fy; forces[i][2] += fz;
          forces[j][0] -= fx; forces[j][1] -= fy; forces[j][2] -= fz;
        }
      }
      bonds.forEach(([u, v, ord]) => {
        if (u >= n || v >= n) return;
        const target = (ord || 1) >= 2 ? 1.25 : (atoms[u][0] === 1 || atoms[v][0] === 1 ? 1.12 : restLen);
        const dx = pos[v][0] - pos[u][0];
        const dy = pos[v][1] - pos[u][1];
        const dz = pos[v][2] - pos[u][2];
        const d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 0.001;
        const f = (d - target) * 0.45;
        const fx = (dx / d) * f, fy = (dy / d) * f, fz = (dz / d) * f;
        forces[u][0] += fx; forces[u][1] += fy; forces[u][2] += fz;
        forces[v][0] -= fx; forces[v][1] -= fy; forces[v][2] -= fz;
      });
      const step = 0.22 * (1 - iter / 75);
      for (let i = 0; i < n; i++) {
        pos[i][0] += Math.max(-0.35, Math.min(0.35, forces[i][0] * step));
        pos[i][1] += Math.max(-0.35, Math.min(0.35, forces[i][1] * step));
        pos[i][2] += Math.max(-0.35, Math.min(0.35, forces[i][2] * step));
      }
    }
    const mean = [0, 0, 0];
    pos.forEach(p => { mean[0] += p[0]; mean[1] += p[1]; mean[2] += p[2]; });
    mean[0] /= n; mean[1] /= n; mean[2] /= n;
    return atoms.map((a, i) => [a[0], +(pos[i][0] - mean[0]).toFixed(3), +(pos[i][1] - mean[1]).toFixed(3), +(pos[i][2] - mean[2]).toFixed(3)]);
  }

  function bestOpenVSEPRDir(atoms, bonds, targetIdx) {
    const tPos = atoms[targetIdx];
    const nbrVecs = [];
    bonds.forEach(([u, v]) => {
      const other = u === targetIdx ? v : (v === targetIdx ? u : -1);
      if (other < 0 || !atoms[other]) return;
      const dx = atoms[other][1] - tPos[1];
      const dy = atoms[other][2] - tPos[2];
      const dz = atoms[other][3] - tPos[3];
      const len = Math.hypot(dx, dy, dz) || 1;
      nbrVecs.push([dx / len, dy / len, dz / len]);
    });
    if (!nbrVecs.length) return [1, 0, 0];
    if (nbrVecs.length === 1) {
      const [vx, vy, vz] = nbrVecs[0];
      // 109.5 deg tetrahedral cone away from single neighbor
      const px = Math.abs(vx) < 0.8 ? 1 : 0, py = Math.abs(vx) < 0.8 ? 0 : 1, pz = 0;
      const ax = vy * pz - vz * py, ay = vz * px - vx * pz, az = vx * py - vy * px;
      const al = Math.hypot(ax, ay, az) || 1;
      const rx = -vx * 0.333 + (ax / al) * 0.943;
      const ry = -vy * 0.333 + (ay / al) * 0.943;
      const rz = -vz * 0.333 + (az / al) * 0.943;
      const rl = Math.hypot(rx, ry, rz) || 1;
      return [rx / rl, ry / rl, rz / rl];
    }
    // Sample 26 unit sphere directions and pick the one maximizing minimum distance to existing neighbor vectors
    let bestDir = [0, 1, 0], bestScore = -1e9;
    const golden = Math.PI * (3 - Math.sqrt(5));
    for (let i = 0; i < 28; i++) {
      const y = 1 - (i / 27) * 2;
      const r = Math.sqrt(Math.max(0, 1 - y * y));
      const th = golden * i;
      const dx = Math.cos(th) * r, dy = y, dz = Math.sin(th) * r;
      let minDot = 1e9;
      nbrVecs.forEach(([nx, ny, nz]) => {
        const d = (dx - nx) ** 2 + (dy - ny) ** 2 + (dz - nz) ** 2;
        if (d < minDot) minDot = d;
      });
      if (minDot > bestScore) { bestScore = minDot; bestDir = [dx, dy, dz]; }
    }
    return bestDir;
  }

  function addBuilderAtom(z, targetIdx = mbSelectedIdx) {
    const numZ = Number(z);
    if (!numZ || Number.isNaN(numZ)) return;
    pushBuilderSnapshot();
    if (targetIdx !== null && mbMol.atoms && targetIdx >= 0 && targetIdx < mbMol.atoms.length) {
      let atoms = mbMol.atoms.map(a => a.slice());
      let bonds = (mbMol.bonds || []).map(b => b.slice());
      let tIdx = targetIdx;
      const targetZ = atoms[tIdx][0];
      const maxV = mbMaxRealValence(targetZ);
      if (maxV < 1) return;

      const used = bonds.reduce((s, [u, v, ord]) => (u === tIdx || v === tIdx) ? s + (ord || 1) : s, 0);
      if (used >= maxV) {
        // Smart +H delegation: if adding H to a saturated atom (e.g. C(=O)-O) that has a single-bonded
        // unsaturated O/N/S neighbor (like -O•), attach H to that neighbor so -COOH forms automatically!
        if (numZ === 1) {
          const delegate = bonds
            .filter(([u, v, ord]) => (u === tIdx || v === tIdx) && (ord || 1) === 1)
            .map(([u, v]) => (u === tIdx ? v : u))
            .find(nb => {
              const nz = atoms[nb] ? atoms[nb][0] : 0;
              if (![8, 7, 16].includes(nz)) return false;
              const nbUsed = bonds.reduce((s, [a, b, o]) => (a === nb || b === nb) ? s + (o || 1) : s, 0);
              return nbUsed < mbMaxRealValence(nz);
            });
          if (delegate !== undefined) {
            tIdx = delegate;
          }
        }
      }
      const usedNow = bonds.reduce((s, [u, v, ord]) => (u === tIdx || v === tIdx) ? s + (ord || 1) : s, 0);
      if (usedNow >= mbMaxRealValence(atoms[tIdx][0])) {
        const mono = new Set([1, 9, 17, 35, 53]);
        const multiIdx = bonds.findIndex(([u, v, ord]) => (u === tIdx || v === tIdx) && (ord || 1) > 1);
        if (multiIdx >= 0) {
          bonds[multiIdx][2] = bonds[multiIdx][2] === 3 ? 2 : 1;
        } else {
          const termBondIdx = bonds.findIndex(([u, v]) => {
            if (u !== tIdx && v !== tIdx) return false;
            const other = u === tIdx ? v : u;
            return atoms[other] && mono.has(atoms[other][0]);
          });
          if (termBondIdx >= 0) {
            const [u, v] = bonds[termBondIdx];
            const remIdx = u === tIdx ? v : u;
            atoms.splice(remIdx, 1);
            bonds = bonds
              .filter(([a, b]) => a !== remIdx && b !== remIdx)
              .map(([a, b, o]) => [a > remIdx ? a - 1 : a, b > remIdx ? b - 1 : b, o || 1]);
            if (remIdx < tIdx) tIdx -= 1;
          } else {
            const anyIdx = bonds.findIndex(([u, v]) => u === tIdx || v === tIdx);
            if (anyIdx >= 0) bonds.splice(anyIdx, 1);
            else return;
          }
        }
      }

      const usedAfter = bonds.reduce((s, [u, v, ord]) => (u === tIdx || v === tIdx) ? s + (ord || 1) : s, 0);
      const remVal = maxV - usedAfter;
      let bondOrd = 1;
      if (numZ === 8 && [6, 7, 15, 16].includes(targetZ) && remVal >= 2) bondOrd = 2;
      else if (targetZ === 8 && [6, 7, 15, 16].includes(numZ) && remVal >= 2) bondOrd = 2;

      const dir = bestOpenVSEPRDir(atoms, bonds, tIdx);
      const bondLen = bondOrd >= 2 ? 1.25 : (numZ === 1 ? 1.12 : 1.45);
      const tp = atoms[tIdx];
      atoms.push([numZ, +(tp[1] + dir[0] * bondLen).toFixed(3), +(tp[2] + dir[1] * bondLen).toFixed(3), +(tp[3] + dir[2] * bondLen).toFixed(3)]);
      bonds.push([tIdx, atoms.length - 1, bondOrd]);
      atoms = relaxExisting3D(atoms, bonds);

      const counts = {};
      atoms.forEach(a => { counts[a[0]] = (counts[a[0]] || 0) + 1; });
      mbMol = { formula: Chem.formatFormula(counts, BY_Z), name: `${atoms.length} atoms`, atoms, bonds, elementCounts: counts };
      mbSelectedIdx = tIdx;
    } else {
      const atomsZ = (mbMol.atoms || []).map(a => a[0]).concat([numZ]);
      mbMol = Chem.buildFromAtoms(atomsZ);
    }
    updateBuilderPill();
  }
  const mbCanvas = document.getElementById("mbCanvas");
  mbCanvas.addEventListener("dragover", e => {
    e.preventDefault();
    if (e.dataTransfer) e.dataTransfer.dropEffect = "copy";
    mbDropTargetIdx = hitTestMbAtom(e.clientX, e.clientY);
    mbCanvas.parentElement.style.boxShadow = "inset 0 0 0 2px rgba(0, 188, 224, 0.55)";
  });
  mbCanvas.addEventListener("dragleave", () => {
    mbDropTargetIdx = null;
    mbCanvas.parentElement.style.boxShadow = "";
  });
  mbCanvas.addEventListener("drop", e => {
    e.preventDefault();
    mbCanvas.parentElement.style.boxShadow = "";
    const target = hitTestMbAtom(e.clientX, e.clientY);
    mbDropTargetIdx = null;
    const raw = (e.dataTransfer ? e.dataTransfer.getData("text/plain") : "") || mbDraggingZ;
    mbDraggingZ = null;
    addBuilderAtom(raw, target !== null ? target : mbSelectedIdx);
  });
  mbCanvas.addEventListener("mousedown", e => { mbDrag = true; mbLast = [e.clientX, e.clientY]; mbDownPos = [e.clientX, e.clientY]; });
  mbCanvas.addEventListener("wheel", e => {
    e.preventDefault();
    mbZoom = Math.min(2.6, Math.max(0.45, mbZoom - e.deltaY * 0.001));
  }, { passive: false });
  window.addEventListener("mouseup", e => {
    if (mbDrag && Math.hypot(e.clientX - mbDownPos[0], e.clientY - mbDownPos[1]) < 5) {
      const hit = hitTestMbAtom(e.clientX, e.clientY);
      if (mbMeasureMode) {
        if (hit !== null) {
          if (mbMeasureIndices.length >= 3) mbMeasureIndices = [hit];
          else if (!mbMeasureIndices.includes(hit)) mbMeasureIndices.push(hit);
        } else {
          mbMeasureIndices = [];
        }
      } else if (hit !== null) {
        mbAtomicOverrideZ = null;
        mbSelectedIdx = (hit === mbSelectedIdx) ? null : hit;
        updateBuilderPill();
      } else {
        const bHit = hitTestMbBond(e.clientX, e.clientY);
        if (bHit !== null) {
          cycleBuilderBond(bHit);
        } else if (mbSelectedIdx !== null) {
          mbSelectedIdx = null;
          updateBuilderPill();
        }
      }
    }
    mbDrag = false;
  });
  window.addEventListener("mousemove", e => {
    if (!mbDrag) return;
    mbRotY += (e.clientX - mbLast[0]) * 0.01;
    mbRotX += (e.clientY - mbLast[1]) * 0.01;
    mbLast = [e.clientX, e.clientY];
  });

  // ---------- 5. Reactions & Multi-Phase Beaker Simulation ----------
  let rxReactants = [BY_ID.get("CH4"), BY_ID.get("O2")].filter(Boolean);
  let rxOutcome = Chem.predictReaction(rxReactants);
  let rxSimStart = performance.now();
  let rxCanvasMap = new Map();

  function renderReactionsUI() {
    const filter = document.getElementById("rxPaletteFilter").value.trim().toLowerCase();
    const pal = document.getElementById("rxPaletteList");
    const palSpecies = PALETTE_IDS.map(id => BY_ID.get(id)).filter(Boolean).filter(m =>
      !filter || m.id.toLowerCase().includes(filter) || m.name.toLowerCase().includes(filter) || m.formula.toLowerCase().includes(filter) || (m.sub && m.sub.toLowerCase().includes(filter))
    );
    pal.innerHTML = palSpecies.map(m =>
      `<div class="species-row" data-add="${m.id}"><strong style="color:var(--accent);width:76px;font-size:12px;">${m.formula}</strong><div style="flex:1;min-width:0;"><div style="font-size:11.5px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${m.name}</div>${m.sub ? `<div style="font-size:10px;color:rgba(0,0,0,0.48);">${m.sub}</div>` : ""}</div><span style="opacity:0.4">+</span></div>`
    ).join("");
    pal.querySelectorAll("[data-add]").forEach(el => {
      el.addEventListener("click", () => {
        const sp = BY_ID.get(el.dataset.add);
        if (sp && !rxReactants.some(r => r.id === sp.id)) rxReactants.push(sp);
        rxOutcome = null; renderReactionsUI();
      });
    });

    rxCanvasMap.clear();
    const rGrid = document.getElementById("rxReactantsGrid");
    rGrid.innerHTML = rxReactants.map((m, idx) =>
      `<div class="mol-card"><div style="display:flex;justify-content:space-between;align-items:center;gap:4px;"><span style="min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;"><strong>${m.formula}</strong> <small style="color:rgba(0,0,0,0.55)">${m.name}</small></span><span style="display:flex;gap:4px;flex-shrink:0;"><button class="glass-btn" data-open="r_${idx}" style="padding:2px 7px;font-size:10px;" title="Open in Molecule Builder">⤢</button><button class="glass-btn" data-rem="${idx}" style="padding:2px 7px;font-size:10px;" title="Remove">✕</button></span></div><canvas class="rx-mini-canvas" data-rkey="r_${idx}" title="Drag to rotate 3D • Scroll to zoom • Double-click to reset"></canvas></div>`
    ).join("") || `<div style="padding:24px;text-align:center;color:rgba(0,0,0,0.5);font-size:12.5px;">Click a structure from the left palette or enter a formula above</div>`;
    rxReactants.forEach((m, idx) => rxCanvasMap.set(`r_${idx}`, { mol: m, rotX: 0.25, rotY: 0.4, zoom: 1, auto: true }));

    rGrid.querySelectorAll("[data-rem]").forEach(b => {
      b.addEventListener("click", () => {
        rxReactants.splice(Number(b.dataset.rem), 1);
        rxOutcome = null; renderReactionsUI();
      });
    });

    const banner = document.getElementById("rxBanner");
    const pBox = document.getElementById("rxProductsBox");
    const pBody = document.getElementById("rxProductsBody");
    if (rxOutcome) {
      banner.style.display = "flex";
      banner.innerHTML = `<div style="display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;"><strong style="font-size:15px;">⬇ ${rxOutcome.equation}</strong><div style="display:flex;gap:6px;align-items:center;flex-wrap:wrap;" id="rxBannerBadges"><span class="badge-cyan">${rxOutcome.reactionType}</span><span class="badge-cyan" style="background:rgba(0,0,0,0.06);color:rgba(0,0,0,0.68)">${rxOutcome.conditions}</span></div></div><div style="font-size:11.5px;color:rgba(0,0,0,0.62)">${rxOutcome.notes}</div>`;
      const ACID_PKA = { CH3COOH: ["weak", 4.76], HCOOH: ["weak", 3.75], H2CO3: ["weak", 6.35], H3PO4: ["weak", 2.15], HF: ["weak", 3.17], HCl: ["strong", 1.0], HNO3: ["strong", 1.0], H2SO4: ["strong", 1.0] };
      const matchedAcid = rxReactants.find(r => ACID_PKA[r.id]);
      if (rxOutcome.reactionType.toLowerCase().includes("neutralization") || matchedAcid) {
        const [tType, tPka] = matchedAcid ? ACID_PKA[matchedAcid.id] : ["strong", 1.0];
        const tBtn = document.createElement("button");
        tBtn.type = "button";
        tBtn.className = "glass-btn cyan";
        tBtn.style.cssText = "padding:3px 9px;font-size:11px;";
        tBtn.textContent = "📈 Simulate Titration";
        tBtn.addEventListener("click", () => {
          const card = document.getElementById("rxTitrationCard");
          const typeEl = document.getElementById("titType");
          const pkaEl = document.getElementById("titPka");
          if (typeEl) typeEl.value = tType;
          if (pkaEl) pkaEl.value = String(tPka);
          if (card) card.style.display = "flex";
          pkaEl?.dispatchEvent(new Event("input"));
        });
        document.getElementById("rxBannerBadges")?.appendChild(tBtn);
      }
      pBox.style.display = "flex";
      if (!rxOutcome.products.length) {
        pBody.innerHTML = `<div style="padding:14px;border-radius:12px;background:rgba(0,0,0,0.03);display:flex;gap:10px;align-items:center;"><span style="font-size:18px;">⊘</span><div><strong>No Reaction</strong><div style="font-size:11.5px;color:rgba(0,0,0,0.58)">${rxOutcome.notes}</div></div></div>`;
      } else {
        pBody.innerHTML = `<div class="mol-grid">${rxOutcome.products.map((p, idx) =>
          `<div class="mol-card"><div style="display:flex;justify-content:space-between;align-items:center;gap:4px;"><span style="min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">${p.coefficient > 1 ? `<span class="badge-cyan" style="padding:2px 6px;margin-right:4px;">${p.coefficient}×</span>` : ""}<strong>${p.species.formula}</strong> <small style="color:rgba(0,0,0,0.55)">${p.species.name}</small></span><span style="display:flex;gap:4px;flex-shrink:0;" data-prod-actions="p_${idx}"><button class="glass-btn" data-open="p_${idx}" style="padding:2px 7px;font-size:10px;" title="Open in Molecule Builder">⤢</button></span></div><canvas class="rx-mini-canvas" data-rkey="p_${idx}" title="Drag to rotate 3D • Scroll to zoom • Double-click to reset"></canvas></div>`
        ).join("")}</div>`;
        const sdsBase = document.getElementById("mbSdsLink")?.dataset.home || document.getElementById("mbSdsLink")?.href;
        rxOutcome.products.forEach((p, idx) => {
          rxCanvasMap.set(`p_${idx}`, { mol: p.species, rotX: 0.25, rotY: 0.4, zoom: 1, auto: true });
          if (sdsBase && p.species.id !== "H2O") {
            const actBox = pBody.querySelector(`[data-prod-actions="p_${idx}"]`);
            if (actBox) {
              const link = document.createElement("a");
              const u = new URL(sdsBase.replace("sdshome.html", "sds"));
              u.searchParams.set("store", "Scientific");
              u.searchParams.set("msdsKeyword", p.species.name || p.species.formula);
              link.href = u.toString();
              link.target = "_blank";
              link.rel = "noopener noreferrer";
              link.className = "rx-sds-chip";
              link.title = `Fisher SDS for ${p.species.name}`;
              link.textContent = "SDS ↗";
              actBox.appendChild(link);
            }
          }
        });
      }
    } else {
      banner.style.display = "none"; pBox.style.display = "none";
    }

    // Wire up Open-in-Molecule-Builder buttons and per-card 3D orbit/zoom
    document.querySelectorAll("#sec-reactions [data-open]").forEach(btn => {
      btn.addEventListener("click", () => {
        const st = rxCanvasMap.get(btn.dataset.open);
        if (!st || !st.mol) return;
        mbSearchEl.value = st.mol.name || st.mol.formula || "";
        loadBuilderMolecule(JSON.parse(JSON.stringify(st.mol)));
        document.querySelector("#mainNav .nav-tab[data-section='moleculeBuilder']")?.click();
      });
    });
    document.querySelectorAll("#sec-reactions .rx-mini-canvas").forEach(c => {
      const st = rxCanvasMap.get(c.dataset.rkey);
      if (!st) return;
      let dragging = false, last = [0, 0];
      c.addEventListener("mousedown", e => { dragging = true; st.auto = false; last = [e.clientX, e.clientY]; c.style.cursor = "grabbing"; });
      window.addEventListener("mouseup", () => { if (dragging) { dragging = false; c.style.cursor = "grab"; } });
      window.addEventListener("mousemove", e => {
        if (!dragging) return;
        st.rotY += (e.clientX - last[0]) * 0.015;
        st.rotX += (e.clientY - last[1]) * 0.015;
        last = [e.clientX, e.clientY];
      });
      c.addEventListener("wheel", e => {
        e.preventDefault();
        st.zoom = Math.min(2.6, Math.max(0.5, st.zoom - e.deltaY * 0.0015));
      }, { passive: false });
      c.addEventListener("dblclick", () => { st.rotX = 0.25; st.rotY = 0.4; st.zoom = 1; st.auto = true; });
    });

    const phen = Chem.analyzePhenomenon(rxReactants, rxOutcome);
    const tagHtml = phen.observations.map(t => `<span class="badge-cyan" style="text-align:center;">${t}</span>`).join("");
    const hazHtml = (phen.hazards || []).map(h => `<span class="rx-hazard-pill ${h.level}" style="grid-column:span 2;text-align:center;">⚠ ${h.label}</span>`).join("");
    document.getElementById("beakerTags").innerHTML = tagHtml + hazHtml;
    document.getElementById("beakerSummary").textContent = phen.summary;
  }

  document.getElementById("rxCollapseBtn").addEventListener("click", () => {
    document.getElementById("rxPaletteCol").classList.add("collapsed");
    document.getElementById("rxExpandBtn").style.display = "inline-flex";
  });
  document.getElementById("rxExpandBtn").addEventListener("click", () => {
    document.getElementById("rxPaletteCol").classList.remove("collapsed");
    document.getElementById("rxExpandBtn").style.display = "none";
  });
  document.getElementById("rxPaletteFilter").addEventListener("input", renderReactionsUI);

  function addReactantsFromInput() {
    const val = document.getElementById("rxInput").value.trim();
    if (!val) return;
    val.split("+").map(s => s.trim()).filter(Boolean).forEach(part => {
      const sp = Chem.resolve(part);
      if (sp && !rxReactants.some(r => r.id === sp.id)) rxReactants.push(sp);
    });
    document.getElementById("rxInput").value = "";
    rxOutcome = null; renderReactionsUI();
  }
  document.getElementById("rxAddBtn").addEventListener("click", addReactantsFromInput);
  document.getElementById("rxInput").addEventListener("keydown", e => { if (e.key === "Enter") addReactantsFromInput(); });

  document.getElementById("rxReactBtn").addEventListener("click", () => {
    if (!rxReactants.length) return;
    rxOutcome = Chem.predictReaction(rxReactants);
    rxSimStart = performance.now();
    renderReactionsUI();
  });
  document.getElementById("beakerReplayBtn").addEventListener("click", () => { rxSimStart = performance.now(); });
  document.getElementById("rxClearBtn").addEventListener("click", () => { rxReactants = []; rxOutcome = null; renderReactionsUI(); });
  document.getElementById("rxPresetSelect").addEventListener("change", e => {
    if (!e.target.value) return;
    rxReactants = e.target.value.split("+").map(id => BY_ID.get(id) || Chem.resolve(id)).filter(Boolean);
    rxOutcome = Chem.predictReaction(rxReactants);
    rxSimStart = performance.now();
    renderReactionsUI();
  });

  function drawBeakerFrame(now) {
    const canvas = document.getElementById("beakerCanvas");
    const ctx = canvas.getContext("2d");
    const dpr = window.devicePixelRatio || 1;
    const w = canvas.clientWidth || 240, h = canvas.clientHeight || 260;
    if (canvas.width !== Math.round(w * dpr) || canvas.height !== Math.round(h * dpr)) {
      canvas.width = Math.round(w * dpr); canvas.height = Math.round(h * dpr);
    }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);

    const phen = Chem.analyzePhenomenon(rxReactants, rxOutcome);
    const hasOutcome = !!rxOutcome;
    const bW = Math.min(w * 0.66, 152), bH = Math.min(h * 0.66, 170);
    const left = (w - bW) / 2, right = left + bW, top = h * 0.20, bottom = top + bH;
    const elapsed = (now - rxSimStart) / 1000;
    const prog = hasOutcome ? Math.min(1, elapsed / 2.0) : 0;
    const phase = phen.phaseMode;

    if (hasOutcome && phen.flameColor) {
      const flk = 0.85 + 0.15 * Math.sin(elapsed * 11);
      ctx.fillStyle = phen.flameColor;
      ctx.globalAlpha = 0.16 * flk * prog;
      ctx.beginPath(); ctx.ellipse(w / 2, top + bH / 2, bW * 0.65, bH * 0.65, 0, 0, Math.PI * 2); ctx.fill();
      ctx.globalAlpha = 0.7;
      const fy = phase === "Solid / Thermal" ? bottom - 26 : top + bH * 0.34;
      for (let i = -1; i <= 1; i++) {
        const fx = w / 2 + i * 18, fh = 32 * flk * prog;
        ctx.beginPath(); ctx.moveTo(fx - 9, fy);
        ctx.quadraticCurveTo(fx - 10, fy - fh * 0.5, fx, fy - fh);
        ctx.quadraticCurveTo(fx + 10, fy - fh * 0.5, fx + 9, fy);
        ctx.fill();
      }
      ctx.globalAlpha = 1;
    } else if (hasOutcome && phen.isHeated) {
      const pulse = 0.7 + 0.3 * Math.sin(elapsed * 4);
      ctx.fillStyle = `rgba(255, 140, 30, ${0.55 * pulse})`;
      ctx.beginPath(); ctx.roundRect(left + 16, bottom + 5, bW - 32, 6, 3); ctx.fill();
    }

    if (phase === "Aqueous" || phase === "Liquid") {
      const liqTop = top + bH * 0.34;
      ctx.fillStyle = (hasOutcome && prog > 0.45) ? phen.finalSolutionColor : phen.initialSolutionColor;
      ctx.beginPath(); ctx.roundRect(left + 3, liqTop, bW - 6, bottom - liqTop - 3, 11); ctx.fill();

      ctx.strokeStyle = "rgba(255,255,255,0.65)";
      ctx.lineWidth = 1.6;
      ctx.beginPath(); ctx.moveTo(left + 4, liqTop); ctx.quadraticCurveTo(w / 2, liqTop + 6, right - 4, liqTop); ctx.stroke();

      if (hasOutcome && phen.precipitateColor) {
        const layerH = 14 * Math.min(1, elapsed / 2.4);
        ctx.fillStyle = phen.precipitateColor;
        ctx.beginPath(); ctx.roundRect(left + 6, bottom - 5 - layerH, bW - 12, layerH, 5); ctx.fill();
        for (let i = 0; i < 20; i++) {
          const px = left + 12 + ((i * 0.618) % 1) * (bW - 24);
          const py = liqTop + 8 + ((elapsed * (28 + (i % 4) * 6) + i * 17) % (bottom - liqTop - 16));
          ctx.beginPath(); ctx.arc(px, py, 2.3, 0, Math.PI * 2); ctx.fill();
        }
      }
      if (hasOutcome && phen.gasColor) {
        ctx.strokeStyle = phen.gasColor;
        ctx.lineWidth = 1.1;
        for (let i = 0; i < 16; i++) {
          const px = left + 14 + ((i * 0.382) % 1) * (bW - 28) + Math.sin(elapsed * 4 + i) * 3;
          const py = bottom - 10 - ((elapsed * 42 + i * 14) % (bottom - liqTop + 20));
          ctx.beginPath(); ctx.arc(px, py, 2.8, 0, Math.PI * 2); ctx.stroke();
        }
      }
    } else if (phase === "Solid / Thermal") {
      ctx.fillStyle = (hasOutcome && prog > 0.5 && phen.finalSolidColor) ? phen.finalSolidColor : (phen.initialSolidColor || "#8a929e");
      ctx.beginPath(); ctx.roundRect(left + 8, bottom - 34, bW - 16, 28, 8); ctx.fill();
      if (hasOutcome && phen.hasSparks) {
        ctx.fillStyle = phen.flameColor || "#ff8c24";
        for (let i = 0; i < 12; i++) {
          const life = (elapsed * 1.5 + i * 0.21) % 1;
          const ang = -Math.PI * (0.2 + 0.6 * ((i * 0.41) % 1));
          const sx = w / 2 + Math.cos(ang) * life * 70;
          const sy = (bottom - 34) + Math.sin(ang) * life * 70;
          ctx.globalAlpha = 1 - life;
          ctx.beginPath(); ctx.arc(sx, sy, 2.2, 0, Math.PI * 2); ctx.fill();
        }
        ctx.globalAlpha = 1;
      }
    } else {
      ctx.fillStyle = phen.gasFillColor || "rgba(180, 225, 248, 0.16)";
      ctx.beginPath(); ctx.roundRect(left + 3, top + 12, bW - 6, bH - 15, 11); ctx.fill();
      ctx.fillStyle = hasOutcome && phen.gasColor ? phen.gasColor : "rgba(0, 180, 220, 0.35)";
      for (let i = 0; i < 14; i++) {
        const gx = left + 16 + (((i * 0.517 + elapsed * 0.08 * (i % 2 === 0 ? 1 : -1)) % 1 + 1) % 1) * (bW - 32);
        const gy = top + 24 + ((i * 0.29 + elapsed * 0.14) % 1) * (bH - 40);
        ctx.beginPath(); ctx.arc(gx, gy, 3.2, 0, Math.PI * 2); ctx.fill();
      }
    }

    // Beaker outline
    ctx.strokeStyle = "rgba(0,0,0,0.45)";
    ctx.lineWidth = 2.2;
    ctx.beginPath();
    ctx.moveTo(left - 6, top); ctx.lineTo(left, top + 10); ctx.lineTo(left, bottom - 14);
    ctx.quadraticCurveTo(left, bottom, left + 14, bottom);
    ctx.lineTo(right - 14, bottom);
    ctx.quadraticCurveTo(right, bottom, right, bottom - 14);
    ctx.lineTo(right, top + 10); ctx.lineTo(right + 6, top);
    ctx.stroke();

    if (hasOutcome && phen.isExothermic) {
      ctx.fillStyle = "#d15714"; ctx.font = "600 10px var(--font-sans)"; ctx.textAlign = "center";
      ctx.fillText("ΔH < 0 (Exothermic)", w / 2, bottom + 18);
    } else if (hasOutcome && phen.isHeated) {
      ctx.fillStyle = "#d97706"; ctx.font = "600 10px var(--font-sans)"; ctx.textAlign = "center";
      ctx.fillText("Heat Applied (Δ)", w / 2, bottom + 18);
    }
  }

  // ---------- 6. Spectrum ----------
  let spElement = BY_Z.get(1) || ELEMENTS[0];
  let spLines = window.Spectrum.linesFor(spElement.sym);
  let spLineIdx = window.Spectrum.strongest(spLines);
  let spAbsorbing = false, spStart = performance.now(), spFrozen = 0;
  let spPlaying = true;

  function nmToRGB(w) {
    w = Math.min(Math.max(w, 380), 750);
    let r = 0, g = 0, b = 0;
    if (w < 440) { r = -(w - 440) / 60; b = 1; }
    else if (w < 490) { g = (w - 440) / 50; b = 1; }
    else if (w < 510) { g = 1; b = -(w - 510) / 20; }
    else if (w < 580) { r = (w - 510) / 70; g = 1; }
    else if (w < 645) { r = 1; g = -(w - 645) / 65; }
    else { r = 1; }
    const f = w < 420 ? 0.35 + 0.65 * (w - 380) / 40 : (w <= 700 ? 1 : 0.35 + 0.65 * (750 - w) / 50);
    return `rgb(${Math.round(255 * Math.pow(r * f, 0.8))},${Math.round(255 * Math.pow(g * f, 0.8))},${Math.round(255 * Math.pow(b * f, 0.8))})`;
  }

  function renderSpectrumUI() {
    const col = CAT_COLORS[spElement.cat] || "#478ce0";
    const box = document.getElementById("spElemBox");
    box.style.background = `linear-gradient(160deg, ${hexToRgba(col, 0.22)} 0%, ${hexToRgba(col, 0.10)} 100%)`;
    box.innerHTML = `<span style="font:600 13px var(--font-sans);color:rgba(0,0,0,0.75)">${spElement.z}</span><strong style="font:700 30px var(--font-sans)">${spElement.sym}</strong><span style="font:500 11.5px var(--font-sans);color:rgba(0,0,0,0.78)">${spElement.name}</span>`;

    const quickNums = [1, 2, 3, 10, 11, 19, 20, 26, 29, 80];
    document.getElementById("spQuickPills").innerHTML = `<span style="font:500 11px var(--font-sans);color:rgba(0,0,0,0.45)">Common Spectra:</span>` + quickNums.map(n => {
      const e = BY_Z.get(n);
      const active = e.z === spElement.z;
      return `<button class="glass-btn ${active ? "primary" : ""}" data-spz="${e.z}" style="padding:4px 10px;font-size:11px;">${e.z} <strong>${e.sym}</strong></button>`;
    }).join("");
    document.querySelectorAll("[data-spz]").forEach(b => b.addEventListener("click", () => {
      selectSpectrum(BY_Z.get(Number(b.dataset.spz)));
    }));

    const lines = spLines;
    const active = lines[spLineIdx];
    const emBar = document.getElementById("spEmissionBar");
    const abBar = document.getElementById("spAbsorptionBar");
    const summary = document.getElementById("spActiveSummary");
    const pills = document.getElementById("spLinePills");
    const play = document.getElementById("spPlayBtn");
    const phase = document.getElementById("spPhasePill");
    document.getElementById("spLineCount").textContent = lines.length + (lines.length === 1 ? " line" : " lines");
    document.getElementById("spSource").href = spElement.z <= 99
      ? "https://physics.nist.gov/PhysRefData/Handbook/Tables/" + spElement.name.toLowerCase() + "table2.htm"
      : "https://physics.nist.gov/PhysRefData/Handbook/periodictable.htm";
    play.disabled = !active;
    for (const el of [emBar, abBar, pills, phase]) el.replaceChildren();
    document.getElementById("spRuler").innerHTML = [380, 450, 520, 590, 660, 750].map(nm =>
      `<span style="position:absolute;white-space:nowrap;left:${(nm - 380) / 370 * 100}%;top:4px;transform:translateX(${nm === 380 ? 0 : nm === 750 ? -100 : -50}%)">${nm} nm</span>`
    ).join("");
    if (!active) {
      summary.textContent = `No neutral ${spElement.sym} lines in this 380–750 nm dataset.`;
      abBar.style.background = "#182132";
      phase.textContent = "No transition data available for this selection.";
      for (const bar of [emBar, abBar]) bar.textContent = "No data";
      return;
    }
    const stops = [];
    for (let nm = 380; nm <= 750; nm += 5) stops.push(nmToRGB(nm));
    abBar.style.background = `linear-gradient(90deg, ${stops.join(",")})`;
    for (const [bar, absorption] of [[emBar, false], [abBar, true]]) {
      lines.forEach((line, i) => {
        const mark = document.createElement("div");
        const color = nmToRGB(line.nm);
        const selected = i === spLineIdx;
        mark.className = "sp-line";
        mark.title = line.nm + " nm";
        mark.style.left = ((line.nm - 380) / 370 * 100) + "%";
        mark.style.width = selected ? "2.5px" : "1.25px";
        mark.style.zIndex = selected ? "1" : "0";
        mark.style.background = absorption ? "rgba(0,0,0,0.9)" : color;
        if (!absorption) {
          mark.style.opacity = selected ? 1 : 0.38 + 0.62 * line.brightness;
          mark.style.boxShadow = `0 0 ${selected ? 9 : 3}px ${color}`;
        }
        if (selected) mark.classList.add("sp-selected");
        mark.onclick = () => chooseLine(i, absorption);
        bar.appendChild(mark);
      });
    }
    const direction = spAbsorbing ? [active.low, active.up] : [active.up, active.low];
    summary.textContent = `${active.nm} nm · ΔE = ${active.energy.toFixed(3)} eV · ${direction.join(" → ")}`;
    const picker = document.createElement("select");
    picker.setAttribute("aria-label", "Wavelength in air");
    lines.forEach((line, i) => {
      const label = line.nm + " nm" + (line.n ? `  (n = 2 ↔ ${line.n})` : "");
      picker.add(new Option(label, i));
    });
    picker.selectedIndex = spLineIdx;
    picker.onchange = () => { chooseLine(picker.selectedIndex, spAbsorbing); pills.querySelector("select").focus(); };
    pills.appendChild(picker);
    for (const [label, absorption] of [["Emission", false], ["Absorption", true]]) {
      const button = document.createElement("button");
      button.textContent = label;
      button.className = "glass-btn" + (absorption === spAbsorbing ? " cyan" : "");
      button.setAttribute("aria-pressed", String(absorption === spAbsorbing));
      button.onclick = () => chooseLine(spLineIdx, absorption);
      pills.appendChild(button);
    }
  }

  function chooseLine(i, absorption) {
    spLineIdx = i;
    spAbsorbing = absorption;
    spStart = performance.now();
    spFrozen = 0;
    renderSpectrumUI();
  }
  function selectSpectrum(element) {
    spElement = element;
    spLines = window.Spectrum.linesFor(element.sym);
    const input = document.getElementById("spSearch");
    input.value = "";
    input.setCustomValidity("");
    chooseLine(window.Spectrum.strongest(spLines), false);
  }
  function searchSpectrum() {
    const input = document.getElementById("spSearch");
    const element = window.Spectrum.findElement(ELEMENTS, input.value);
    if (element) selectSpectrum(element);
    else {
      input.setCustomValidity("Enter an element name, symbol or atomic number.");
      input.reportValidity();
    }
  }
  document.getElementById("spSelectBtn").addEventListener("click", searchSpectrum);
  document.getElementById("spSearch").addEventListener("input", e => e.target.setCustomValidity(""));
  document.getElementById("spSearch").addEventListener("keydown", e => { if (e.key === "Enter") searchSpectrum(); });
  document.getElementById("spPlayBtn").addEventListener("click", e => {
    const now = performance.now();
    if (spPlaying) spFrozen = now - spStart;
    else spStart = now - spFrozen;
    spPlaying = !spPlaying;
    e.currentTarget.textContent = spPlaying ? "⏸ Pause" : "▶ Play";
  });

  function drawSpectrumFrame(now) {
    const canvas = document.getElementById("spCanvas");
    const ctx = canvas.getContext("2d");
    const dpr = window.devicePixelRatio || 1;
    const w = canvas.clientWidth, h = canvas.clientHeight;
    if (!w || !h) return;
    if (canvas.width !== Math.round(w * dpr) || canvas.height !== Math.round(h * dpr)) {
      canvas.width = Math.round(w * dpr); canvas.height = Math.round(h * dpr);
    }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);
    const active = spLines[spLineIdx];
    if (!active) return;
    // Two energy levels, not classical orbital radii. The vertical gap scales with ΔE.
    const t = (Math.max(0, spPlaying ? now - spStart : spFrozen) % 4000) / 4000;
    const u = Math.max(0, Math.min(1, (t - 0.36) / 0.22));
    const low = h * .78, high = low - h * .56 * active.energy / 3.27;
    const before = spAbsorbing ? low : high, after = spAbsorbing ? high : low;
    const mid = w * .44, ex = w * .32;
    const col = nmToRGB(active.nm);
    const pill = document.getElementById("spPhasePill");
    const message = `${spAbsorbing ? "Absorption" : "Emission"} · ${spElement.sym} I · ${active.nm} nm · ${active.energy.toFixed(3)} eV`;
    if (pill.textContent !== message) pill.textContent = message;
    ctx.textAlign = "left";
    ctx.font = "600 13px system-ui";
    for (const [y, name, color, offset] of [[low, active.low, "#7ce6ff", 21], [high, active.up, "#ffc172", -10]]) {
      ctx.fillStyle = color;
      ctx.fillRect(w * .08, y, w * .52, 2);
      ctx.fillText(name, w * .08, y + offset, w * .55);
    }
    ctx.strokeStyle = "#a7bacc";
    ctx.lineWidth = 1.5;
    ctx.beginPath(); ctx.moveTo(ex, before); ctx.lineTo(ex, after); ctx.stroke();
    const sign = spAbsorbing ? 1 : -1;
    ctx.beginPath(); ctx.moveTo(ex - 5, after + sign * 9); ctx.lineTo(ex, after);
    ctx.lineTo(ex + 5, after + sign * 9); ctx.stroke();
    const y = before + (after - before) * u * u * (3 - 2 * u);
    ctx.fillStyle = "#66eaff"; ctx.beginPath(); ctx.arc(ex, y, 7, 0, 2 * Math.PI); ctx.fill();
    ctx.textAlign = "center"; ctx.fillStyle = "#e4ecf9";
    ctx.fillText(active.energy.toFixed(3) + " eV", mid + .03*w, (low + high) / 2 + 4, .23*w);
    const f = spAbsorbing ? 1 - t / .40 : (t - .55) / .45;
    if (f >= 0 && f <= 1) {
      const start = w * (.33 + .46 * f), py = low - 9;
      ctx.save();
      ctx.shadowColor = col; ctx.shadowBlur = 7; ctx.strokeStyle = col; ctx.lineWidth = 3;
      ctx.beginPath();
      for (let i = 0; i <= 64; i++) ctx.lineTo(start + w * .15 * i / 64, py + 6 * Math.sin(i * Math.PI / 10 * 550 / active.nm));
      ctx.stroke(); ctx.restore();
    }
    ctx.fillStyle = "#cad9ee"; ctx.font = "12px system-ui";
    ctx.fillText(spAbsorbing ? "← Photon in" : "Photon out →", w * .79, low + 18, .35*w);
  }

  // ---------- 7. Atomic Structure (3D Nucleus, Bohr Shells, s/p/d/f Orbitals & Cloud) ----------
  let asZ = 6, asNeutronOff = 0, asChargeOff = 0, asMode = "bohr", asAnim = true, asSpeed = 1.0, asHighlightSub = null;
  let asRotX = 0.30, asRotY = 0.45, asZoom = 1.0, asDrag = false, asLast = [0, 0], asAnimPhase = 0, asLastFrame = performance.now();
  const AS_QUICK_Z = [1, 2, 6, 7, 8, 11, 17, 26, 29, 47, 79, 92];

  function asState() {
    const el = BY_Z.get(asZ) || BY_Z.get(6);
    const protons = el.z;
    const defN = Math.max(0, Math.round(el.mass) - protons);
    const neutrons = Math.max(0, defN + asNeutronOff);
    const electrons = Math.max(0, Math.min(118, protons - asChargeOff));
    const massNumber = protons + neutrons;
    const subshells = Chem.atomic.getSubshells(protons, electrons);
    const shells = Chem.atomic.getShells(subshells);
    const isotopes = Chem.atomic.getIsotopes(el);
    const activeIso = isotopes.find(i => i.massNumber === massNumber) || null;
    const chargeLabel = asChargeOff === 0 ? "Neutral" : (Math.abs(asChargeOff) === 1 ? (asChargeOff > 0 ? "+" : "−") : `${Math.abs(asChargeOff)}${asChargeOff > 0 ? "+" : "−"}`);
    return { el, protons, defN, defM: protons + defN, neutrons, electrons, massNumber, subshells, shells, isotopes, activeIso, chargeLabel };
  }

  function renderAtomicUI() {
    const st = asState();
    const q = document.getElementById("asSearch").value.trim().toLowerCase();

    // Quick element pills
    const qBar = document.getElementById("asQuickBar");
    qBar.innerHTML = AS_QUICK_Z.map(z => {
      const e = BY_Z.get(z); if (!e) return "";
      const isSel = z === asZ;
      return `<button class="glass-btn${isSel ? " cyan" : ""}" data-asz="${z}" style="padding:4px 9px;font-size:11px;">${e.sym}</button>`;
    }).join("");
    qBar.querySelectorAll("[data-asz]").forEach(b => b.addEventListener("click", () => {
      asZ = Number(b.dataset.asz); asNeutronOff = 0; asChargeOff = 0; asHighlightSub = null; asZoom = 1.0; if (document.getElementById("asElementGrid")) renderAtomicUI();
    }));

    // 118-element grid
    const list = ELEMENTS.filter(e => !q || e.name.toLowerCase().includes(q) || e.sym.toLowerCase().startsWith(q) || String(e.z) === q);
    const grid = document.getElementById("asElementGrid");
    grid.innerHTML = list.map(e => {
      const isSel = e.z === asZ;
      const col = CAT_COLORS[e.cat] || "#888";
      const bg = isSel ? "rgba(0, 148, 224, 0.16)" : "rgba(255, 255, 255, 0.78)";
      const extra = isSel
        ? "border-color:rgba(0,119,194,0.55);box-shadow:0 4px 14px rgba(0,119,194,0.20),inset 0 1px 0 rgba(255,255,255,0.95);"
        : "";
      return `<button class="as-el-tile${isSel ? " selected" : ""}" data-asz="${e.z}" style="background:${bg};${extra}"><div style="width:100%;display:flex;justify-content:space-between;align-items:center;"><span style="font:600 8px var(--font-sans);color:rgba(15,23,42,0.52);">${e.z}</span><span style="width:5px;height:5px;border-radius:50%;background:${col};opacity:0.8;"></span></div><span style="font:700 13px var(--font-sans);color:${isSel ? "var(--accent)" : "rgba(15,23,42,0.88)"};line-height:1;">${e.sym}</span><span style="font:500 7px var(--font-sans);color:rgba(15,23,42,0.58);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;width:100%;max-width:100%;">${e.name}</span></button>`;
    }).join("");
    grid.querySelectorAll("[data-asz]").forEach(b => b.addEventListener("click", () => {
      asZ = Number(b.dataset.asz); asNeutronOff = 0; asChargeOff = 0; asHighlightSub = null; asZoom = 1.0; if (document.getElementById("asElementGrid")) renderAtomicUI();
    }));

    // Title pill + speed/mass
    const supM = Chem.atomic.toSup(st.massNumber);
    document.getElementById("asTitlePill").innerHTML = `${supM}${st.el.sym}${asChargeOff !== 0 ? `<sup style="color:var(--accent)">${st.chargeLabel}</sup>` : ""} • ${st.el.name}`;
    document.getElementById("asTitlePill").style.background = hexToRgba(CAT_COLORS[st.el.cat] || "#00bce0", 0.16);
    document.getElementById("asMassChargeLine").textContent = `Mass: ${st.massNumber} u • Charge: ${st.chargeLabel}`;

    // Nucleus & Charge + Isotopes card
    const nCard = document.getElementById("asNucleusCard");
    nCard.innerHTML = `
      <div style="display:flex;justify-content:space-between;align-items:center;">
        <strong style="font-size:12px;">Nucleus &amp; Charge</strong>
        ${(asNeutronOff !== 0 || asChargeOff !== 0) ? `<button class="as-mini-btn" id="asResetIsoBtn" style="font-size:10.5px;color:var(--accent);">Reset</button>` : ""}
      </div>
      <div style="display:flex;align-items:center;gap:7px;font-size:11px;"><span style="width:9px;height:9px;border-radius:50%;background:#e63946;display:inline-block;"></span><span>Protons (p⁺)</span><strong style="margin-left:auto;">${st.protons}</strong></div>
      <div style="display:flex;align-items:center;gap:7px;font-size:11px;"><span style="width:9px;height:9px;border-radius:50%;background:#708299;display:inline-block;"></span><span>Neutrons (n⁰)</span><span style="margin-left:auto;display:flex;align-items:center;gap:4px;"><button class="as-mini-btn" id="asNMinus">⊖</button><strong style="min-width:22px;text-align:center;">${st.neutrons}</strong><button class="as-mini-btn" id="asNPlus">⊕</button></span></div>
      <div style="display:flex;align-items:center;gap:7px;font-size:11px;"><span style="width:9px;height:9px;border-radius:50%;background:#00b8f2;display:inline-block;"></span><span>Electrons (e⁻)</span><span style="margin-left:auto;display:flex;align-items:center;gap:4px;"><button class="as-mini-btn" id="asEMinus">⊖</button><strong style="min-width:22px;text-align:center;">${st.electrons}</strong><button class="as-mini-btn" id="asEPlus">⊕</button></span></div>
      <div style="height:1px;background:rgba(0,0,0,0.08);margin:2px 0;"></div>
      <div style="font:700 10.5px var(--font-sans);color:rgba(0,0,0,0.72);">Isotopes</div>
      <div class="as-iso-row">
        ${st.isotopes.map(iso => {
          const act = st.massNumber === iso.massNumber;
          const bg = act ? (iso.isRadioactive ? "rgba(245,130,32,0.24)" : "rgba(0,188,224,0.22)") : "rgba(255,255,255,0.55)";
          const fg = act ? (iso.isRadioactive ? "#c7381e" : "var(--accent)") : "rgba(0,0,0,0.78)";
          return `<button class="as-sub-pill" data-iso="${iso.massNumber}" style="background:${bg};color:${fg};box-shadow:0 0 0 0.5px rgba(0,0,0,0.08);">${iso.supLabel}</button>`;
        }).join("")}
      </div>
      ${st.activeIso ? `<div style="display:flex;align-items:center;gap:5px;font-size:9.5px;color:rgba(0,0,0,0.62);"><span style="width:6px;height:6px;border-radius:50%;background:${st.activeIso.isRadioactive ? "#f58220" : "#28a745"};display:inline-block;"></span><span>${st.activeIso.note}</span></div>` : ""}
    `;
    document.getElementById("asResetIsoBtn")?.addEventListener("click", () => { asNeutronOff = 0; asChargeOff = 0; if (document.getElementById("asElementGrid")) renderAtomicUI(); });
    document.getElementById("asNMinus").addEventListener("click", () => { asNeutronOff = Math.max(-st.defN, asNeutronOff - 1); if (document.getElementById("asElementGrid")) renderAtomicUI(); });
    document.getElementById("asNPlus").addEventListener("click", () => { asNeutronOff = Math.min(20, asNeutronOff + 1); if (document.getElementById("asElementGrid")) renderAtomicUI(); });
    document.getElementById("asEMinus").addEventListener("click", () => { asChargeOff = Math.min(st.protons, asChargeOff + 1); if (document.getElementById("asElementGrid")) renderAtomicUI(); });
    document.getElementById("asEPlus").addEventListener("click", () => { asChargeOff = Math.max(st.protons - 118, asChargeOff - 1); if (document.getElementById("asElementGrid")) renderAtomicUI(); });
    nCard.querySelectorAll("[data-iso]").forEach(b => b.addEventListener("click", () => {
      asNeutronOff = Number(b.dataset.iso) - st.defM; if (document.getElementById("asElementGrid")) renderAtomicUI();
    }));

    // Electron Configuration card
    const valence = st.shells.length ? st.shells[st.shells.length - 1].count : 0;
    const cCard = document.getElementById("asConfigCard");
    cCard.innerHTML = `
      <div style="display:flex;align-items:center;gap:8px;font-size:11.5px;">
        <strong>Electron Configuration</strong>
        <span style="color:var(--accent);font-weight:600;font-size:10.5px;">Valence e⁻: ${valence}</span>
        ${asHighlightSub ? `<button class="as-mini-btn" id="asShowAllSub" style="font-size:10.5px;color:var(--accent);">Show All</button>` : ""}
      </div>
      <div class="as-iso-row">
        ${st.subshells.map(s => {
          const hl = asHighlightSub === s.label;
          return `<button class="as-sub-pill" data-sub="${s.label}" style="background:${hl ? s.color : hexToRgba(s.color, 0.16)};color:${hl ? "#fff" : "rgba(0,0,0,0.85)"};">${s.formatted}</button>`;
        }).join("")}
      </div>
      <div style="display:flex;gap:8px;flex-wrap:wrap;font:600 10.5px var(--font-sans);color:rgba(0,0,0,0.66);">
        ${st.shells.map(sh => `<span>${sh.letter}: ${sh.count}</span>`).join("")}
      </div>
    `;
    document.getElementById("asShowAllSub")?.addEventListener("click", () => { asHighlightSub = null; if (document.getElementById("asElementGrid")) renderAtomicUI(); });
    cCard.querySelectorAll("[data-sub]").forEach(b => b.addEventListener("click", () => {
      const lbl = b.dataset.sub;
      asHighlightSub = (asHighlightSub === lbl) ? null : lbl;
      if (document.getElementById("asElementGrid")) renderAtomicUI();
    }));
  }

  function project3D(x, y, z, cx, cy, scale, rX = asRotX, rY = asRotY) {
    const cosY = Math.cos(rY), sinY = Math.sin(rY);
    const x1 = x * cosY - z * sinY, z1 = x * sinY + z * cosY;
    const cosX = Math.cos(rX), sinX = Math.sin(rX);
    const y2 = y * cosX - z1 * sinX, z2 = y * sinX + z1 * cosX;
    return { x: cx + x1 * scale, y: cy - y2 * scale, depth: z2 };
  }

  function drawAtomicFrame(now, opts = null) {
    const canvas = opts ? opts.canvas : document.getElementById("asCanvas");
    if (!canvas) return;
    const ctx = canvas.getContext("2d");
    const dpr = window.devicePixelRatio || 1;
    const w = canvas.clientWidth, h = canvas.clientHeight;
    if (!w || !h) return;
    if (canvas.width !== Math.round(w * dpr) || canvas.height !== Math.round(h * dpr)) {
      canvas.width = Math.round(w * dpr); canvas.height = Math.round(h * dpr);
    }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);

    let st, mode, rotX, rotY, zoom, phase, highlightSub;
    if (opts) {
      const dt = Math.min(0.05, (now - mbAtomicLastFrame) / 1000);
      mbAtomicLastFrame = now;
      if (mbAtomicAnim) mbAtomicPhase += dt;
      st = opts.st; mode = opts.mode; rotX = opts.rotX; rotY = opts.rotY;
      zoom = opts.zoom || 1; phase = mbAtomicPhase; highlightSub = opts.highlightSub || null;
    } else {
      const dt = Math.min(0.05, (now - asLastFrame) / 1000);
      asLastFrame = now;
      if (asAnim) asAnimPhase += dt * asSpeed;
      st = asState(); mode = asMode; rotX = asRotX; rotY = asRotY;
      zoom = asZoom; phase = asAnimPhase; highlightSub = asHighlightSub;
    }
    const asModeCur = mode, asZoomCur = zoom, asAnimPhaseCur = phase, asHighlightSubCur = highlightSub;
    const p3d = (x, y, z, cx, cy, sc) => project3D(x, y, z, cx, cy, sc, rotX, rotY);
    const maxN = Math.max(1, st.shells.length ? st.shells[st.shells.length - 1].shell : 1);
    const outerR = asModeCur === "subshells" ? (1.4 + maxN * 0.45) : (1.35 + (maxN - 1) * 0.85);
    const scale = Math.min(w, h) * 0.36 / Math.max(2.2, outerR) * asZoomCur;
    const cx = w / 2, cy = h / 2;
    const drawList = []; // { depth, draw() }

    // 1. 3D Nucleus (Fibonacci packed protons & neutrons)
    const totalNuc = st.protons + st.neutrons;
    const renderNuc = Math.min(totalNuc, 96);
    const pRender = Math.max(1, Math.round((st.protons / Math.max(1, totalNuc)) * renderNuc));
    const nucR = renderNuc === 1 ? 0.24 : (renderNuc <= 16 ? 0.17 : (renderNuc <= 48 ? 0.13 : 0.105));
    const golden = Math.PI * (3 - Math.sqrt(5));
    for (let i = 0; i < renderNuc; i++) {
      const isP = ((i * pRender) % renderNuc) < pRender;
      let nx = 0, ny = 0, nz = 0;
      if (renderNuc > 1) {
        const t = (i + 0.5) / renderNuc;
        const sr = Math.cbrt(t) * nucR * Math.cbrt(renderNuc) * 1.15;
        const yy = 1 - 2 * t, ry = Math.sqrt(Math.max(0, 1 - yy * yy));
        const th = golden * i + asAnimPhaseCur * 0.25;
        nx = Math.cos(th) * ry * sr; ny = yy * sr; nz = Math.sin(th) * ry * sr;
      }
      const p = p3d(nx, ny, nz, cx, cy, scale);
      const rPx = Math.max(3, nucR * scale);
      drawList.push({
        depth: p.depth,
        draw: () => {
          const g = ctx.createRadialGradient(p.x - rPx * 0.3, p.y - rPx * 0.3, rPx * 0.1, p.x, p.y, rPx);
          g.addColorStop(0, "#ffffff");
          g.addColorStop(0.42, isP ? "#e63946" : "#708299");
          g.addColorStop(1, "rgba(0,0,0,0.32)");
          ctx.fillStyle = g;
          ctx.beginPath(); ctx.arc(p.x, p.y, rPx, 0, Math.PI * 2); ctx.fill();
        }
      });
    }

    // 2. Orbitals & Electrons
    if (asModeCur === "bohr") {
      const hlN = asHighlightSubCur ? parseInt(asHighlightSubCur[0], 10) : null;
      const tilts = [[0.22, 0.08], [-0.36, 0.30], [0.50, -0.34], [-0.54, -0.26], [0.30, 0.54], [-0.24, -0.50], [0.62, 0.16]];
      st.shells.forEach((sh, idx) => {
        const rad = 1.35 + (sh.shell - 1) * 0.85;
        const [tx, tz] = tilts[idx % tilts.length];
        const dim = hlN !== null && hlN !== sh.shell;
        const isVal = idx === st.shells.length - 1;
        const rotPt = (px, pz) => {
          const y1 = -pz * Math.sin(tx), z1 = pz * Math.cos(tx);
          const x2 = px * Math.cos(tz) - y1 * Math.sin(tz);
          const y2 = px * Math.sin(tz) + y1 * Math.cos(tz);
          return [x2, y2, z1];
        };
        // Ring segments
        ctx.strokeStyle = isVal ? `rgba(0, 165, 224, ${dim ? 0.16 : 0.55})` : `rgba(56, 122, 217, ${dim ? 0.12 : 0.35})`;
        ctx.lineWidth = dim ? 1.0 : 1.5;
        ctx.beginPath();
        for (let k = 0; k <= 64; k++) {
          const a = (k / 64) * Math.PI * 2;
          const [rx, ry, rz] = rotPt(Math.cos(a) * rad, Math.sin(a) * rad);
          const pt = p3d(rx, ry, rz, cx, cy, scale);
          if (k === 0) ctx.moveTo(pt.x, pt.y); else ctx.lineTo(pt.x, pt.y);
        }
        ctx.stroke();
        // Electrons
        const dir = idx % 2 === 0 ? 1 : -1;
        const omega = dir * (1.8 / (1 + sh.shell * 0.45));
        for (let eIdx = 0; eIdx < sh.count; eIdx++) {
          const a = (eIdx / Math.max(1, sh.count)) * Math.PI * 2 + asAnimPhaseCur * omega;
          const [rx, ry, rz] = rotPt(Math.cos(a) * rad, Math.sin(a) * rad);
          const pt = p3d(rx, ry, rz, cx, cy, scale);
          const eR = Math.max(3.2, (dim ? 0.08 : (isVal ? 0.12 : 0.10)) * scale);
          drawList.push({
            depth: pt.depth,
            draw: () => {
              ctx.fillStyle = isVal ? `rgba(0,195,245,${dim ? 0.2 : 0.35})` : `rgba(45,140,250,${dim ? 0.15 : 0.28})`;
              ctx.beginPath(); ctx.arc(pt.x, pt.y, eR * 1.7, 0, Math.PI * 2); ctx.fill();
              const g = ctx.createRadialGradient(pt.x - eR * 0.3, pt.y - eR * 0.3, 1, pt.x, pt.y, eR);
              g.addColorStop(0, "#ffffff");
              g.addColorStop(0.5, isVal ? "#00c4f5" : "#388ef5");
              g.addColorStop(1, "#005fa3");
              ctx.fillStyle = g; ctx.globalAlpha = dim ? 0.35 : 1.0;
              ctx.beginPath(); ctx.arc(pt.x, pt.y, eR, 0, Math.PI * 2); ctx.fill();
              ctx.globalAlpha = 1.0;
            }
          });
        }
      });
    } else if (asModeCur === "subshells") {
      const isSingleHL = Boolean(asHighlightSubCur);
      const vis = asHighlightSubCur ? st.subshells.filter(s => s.label === asHighlightSubCur) : st.subshells;
      vis.forEach(sub => {
        const baseR = 0.90 + (sub.n - 1) * 0.45;
        const sR = sub.l === 0 ? baseR : baseR * 1.08;
        const tips = [];
        if (sub.l === 0) {
          const p = p3d(0, 0, 0, cx, cy, scale);
          const rPx = sR * 0.92 * scale;
          drawList.push({ depth: p.depth - 0.5, draw: () => {
            const g = ctx.createRadialGradient(p.x - rPx * 0.2, p.y - rPx * 0.2, 2, p.x, p.y, rPx);
            g.addColorStop(0, hexToRgba(sub.color, 0.02)); g.addColorStop(1, hexToRgba(sub.color, isSingleHL ? 0.16 : 0.07));
            ctx.fillStyle = g; ctx.beginPath(); ctx.arc(p.x, p.y, rPx, 0, Math.PI * 2); ctx.fill();
            ctx.strokeStyle = hexToRgba(sub.color, isSingleHL ? 0.34 : 0.18); ctx.lineWidth = 1; ctx.stroke();
          }});
          tips.push([sR * 0.92, 0, 0], [-sR * 0.92, 0, 0]);
        } else {
          const cnt = sub.count || 0;
          const dirs = sub.l === 1
            ? [[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]].slice(0, Math.min(3, Math.max(1, cnt)) * 2)
            : (sub.l === 2 ? [[1,1,0],[-1,-1,0],[1,-1,0],[-1,1,0],[0,1,1],[0,-1,-1],[0,1,-1],[0,-1,1]].slice(0, cnt > 4 ? 8 : 4)
              : [[1,1,1],[-1,-1,-1],[1,-1,-1],[-1,1,-1],[1,1,-1],[-1,-1,1],[1,-1,1],[-1,1,1]]);
          dirs.forEach(d => {
            const len = Math.hypot(d[0], d[1], d[2]) || 1;
            const ux = d[0]/len, uy = d[1]/len, uz = d[2]/len;
            const th = asAnimPhaseCur * 0.4;
            const rx = ux * Math.cos(th) - uz * Math.sin(th), rz = ux * Math.sin(th) + uz * Math.cos(th);
            const lp = p3d(rx * sR * 0.72, uy * sR * 0.72, rz * sR * 0.72, cx, cy, scale);
            const lR = Math.max(9, sR * 0.36 * scale);
            drawList.push({ depth: lp.depth, draw: () => {
              const g = ctx.createRadialGradient(lp.x - lR * 0.2, lp.y - lR * 0.2, 1, lp.x, lp.y, lR);
              g.addColorStop(0, hexToRgba(sub.color, isSingleHL ? 0.56 : 0.36)); g.addColorStop(1, hexToRgba(sub.color, isSingleHL ? 0.16 : 0.08));
              ctx.fillStyle = g; ctx.beginPath(); ctx.arc(lp.x, lp.y, lR, 0, Math.PI * 2); ctx.fill();
              ctx.strokeStyle = hexToRgba(sub.color, isSingleHL ? 0.52 : 0.32); ctx.lineWidth = 1; ctx.stroke();
            }});
            tips.push([rx * sR * 1.05, uy * sR * 1.05, rz * sR * 1.05]);
          });
        }
        for (let i = 0; i < (sub.count || 0) && tips.length; i++) {
          const t = tips[i % tips.length];
          const j = i >= tips.length ? 0.14 : 0;
          const ep = p3d(t[0] + j, t[1] - j, t[2] + j, cx, cy, scale);
          const eR = Math.max(3.5, 0.11 * scale);
          drawList.push({ depth: ep.depth + 0.05, draw: () => {
            ctx.fillStyle = sub.color; ctx.beginPath(); ctx.arc(ep.x, ep.y, eR, 0, Math.PI * 2); ctx.fill();
          }});
        }
      });
    } else {
      // Electron Cloud
      st.shells.forEach((sh, idx) => {
        const r = 1.25 + (sh.shell - 1) * 0.82;
        const cp = p3d(0, 0, 0, cx, cy, scale);
        const rPx = r * scale;
        const g = ctx.createRadialGradient(cp.x, cp.y, rPx * 0.15, cp.x, cp.y, rPx);
        g.addColorStop(0, "rgba(36, 158, 245, 0.02)");
        g.addColorStop(1, `rgba(36, 158, 245, ${idx === st.shells.length - 1 ? 0.16 : 0.09})`);
        ctx.fillStyle = g; ctx.beginPath(); ctx.arc(cp.x, cp.y, rPx, 0, Math.PI * 2); ctx.fill();
        const dots = sh.count * 4;
        for (let i = 0; i < dots; i++) {
          const y = 1 - 2 * (i + 0.5) / dots, ry = Math.sqrt(Math.max(0, 1 - y * y));
          const th = golden * i + sh.shell + asAnimPhaseCur * 0.35;
          const jr = r * (0.88 + 0.22 * Math.sin(i * 7));
          const dp = p3d(Math.cos(th) * ry * jr, y * jr, Math.sin(th) * ry * jr, cx, cy, scale);
          drawList.push({ depth: dp.depth, draw: () => {
            ctx.fillStyle = "rgba(0, 184, 245, 0.72)"; ctx.beginPath(); ctx.arc(dp.x, dp.y, 2.2, 0, Math.PI * 2); ctx.fill();
          }});
        }
      });
    }

    drawList.sort((a, b) => a.depth - b.depth).forEach(item => item.draw());
  }

  document.getElementById("asSearch")?.addEventListener("input", renderAtomicUI);
  document.querySelectorAll("#asModeBar .nav-tab").forEach(b => {
    b.addEventListener("click", () => {
      document.querySelectorAll("#asModeBar .nav-tab").forEach(x => x.classList.remove("active"));
      b.classList.add("active"); asMode = b.dataset.asmode;
    });
  });
  document.getElementById("asAnimBtn")?.addEventListener("click", e => {
    asAnim = !asAnim;
    e.currentTarget.classList.toggle("cyan", asAnim);
    e.currentTarget.textContent = asAnim ? "⏸ Orbiting" : "▶ Paused";
  });
  document.getElementById("asResetViewBtn")?.addEventListener("click", () => { asRotX = 0.30; asRotY = 0.45; asZoom = 1.0; });
  document.getElementById("asSpeedSlider")?.addEventListener("input", e => {
    asSpeed = parseFloat(e.target.value);
    document.getElementById("asSpeedVal").textContent = `${asSpeed.toFixed(1)}×`;
  });
  const asCanvas = document.getElementById("asCanvas");
  asCanvas?.addEventListener("mousedown", e => { asDrag = true; asLast = [e.clientX, e.clientY]; });
  asCanvas?.addEventListener("wheel", e => { e.preventDefault(); asZoom = Math.min(2.6, Math.max(0.45, asZoom - e.deltaY * 0.001)); }, { passive: false });
  window.addEventListener("mouseup", () => (asDrag = false));
  window.addEventListener("mousemove", e => {
    if (!asDrag) return;
    asRotY += (e.clientX - asLast[0]) * 0.01;
    asRotX += (e.clientY - asLast[1]) * 0.01;
    asLast = [e.clientX, e.clientY];
  });

  // ---------- Main Animation Loop ----------
  function loop(now) {
    if (mbAuto && !mbDrag) mbRotY += 0.008;
    if (document.getElementById("sec-atomicStructure")?.classList.contains("active")) {
      drawAtomicFrame(now);
    }
    if (document.getElementById("sec-moleculeBuilder").classList.contains("active")) {
      draw3DMolecule(mbCanvas, mbMol, mbRotX, mbRotY, mbMode, mbZoom);
      const mbAC = document.getElementById("mbAtomicCanvas");
      if (mbAC) {
        drawAtomicFrame(now, { canvas: mbAC, st: buildAtomicStateForZ(getBuilderAtomicZ()), mode: mbAtomicMode, rotX: mbAtomicRotX, rotY: mbAtomicRotY, zoom: mbAtomicZoom, highlightSub: mbAtomicHighlightSub });
      }
    }
    if (document.getElementById("sec-reactions").classList.contains("active")) {
      document.querySelectorAll(".rx-mini-canvas").forEach(c => {
        const st = rxCanvasMap.get(c.dataset.rkey);
        if (st && st.mol) {
          if (st.auto) st.rotY += 0.008;
          draw3DMolecule(c, st.mol, st.rotX, st.rotY, "ball", st.zoom);
        }
      });
      drawBeakerFrame(now);
    }
    if (document.getElementById("sec-spectrum").classList.contains("active")) {
      drawSpectrumFrame(now);
    }
    requestAnimationFrame(loop);
  }


  // ---------- 8. Interactive Formula Calculators ----------
  function initQuickCalculators() {
    const toggleBtn = document.getElementById("fcCalcToggleBtn");
    const grid = document.getElementById("fcCalcGrid");
    if (toggleBtn && grid) {
      toggleBtn.addEventListener("click", () => {
        const hidden = grid.style.display === "none";
        grid.style.display = hidden ? "grid" : "none";
        toggleBtn.textContent = hidden ? "Hide" : "Show";
      });
    }
    const updateGas = () => {
      const mode = document.getElementById("calcGasSolve")?.value || "P";
      const P = parseFloat(document.getElementById("calcGasP")?.value);
      const V = parseFloat(document.getElementById("calcGasV")?.value);
      const n = parseFloat(document.getElementById("calcGasN")?.value);
      const T = parseFloat(document.getElementById("calcGasT")?.value);
      const R = 8.31446;
      const out = document.getElementById("calcGasOut");
      if (!out) return;
      if (mode === "P" && V > 0) out.textContent = `P = ${((n * R * T) / V).toFixed(2)} kPa`;
      else if (mode === "V" && P > 0) out.textContent = `V = ${((n * R * T) / P).toFixed(2)} L`;
      else if (mode === "n" && T > 0) out.textContent = `n = ${((P * V) / (R * T)).toFixed(4)} mol`;
      else if (mode === "T" && n > 0) out.textContent = `T = ${((P * V) / (n * R)).toFixed(2)} K`;
      else out.textContent = "Check positive non-zero inputs";
    };
    ["calcGasSolve", "calcGasP", "calcGasV", "calcGasN", "calcGasT"].forEach(id => {
      document.getElementById(id)?.addEventListener("input", updateGas);
      document.getElementById(id)?.addEventListener("change", updateGas);
    });

    const updateGibbs = () => {
      const mode = document.getElementById("calcGibbsSolve")?.value || "G";
      const G = parseFloat(document.getElementById("calcGibbsG")?.value) || 0;
      const H = parseFloat(document.getElementById("calcGibbsH")?.value) || 0;
      const S = parseFloat(document.getElementById("calcGibbsS")?.value) || 0;
      const T = parseFloat(document.getElementById("calcGibbsT")?.value) || 0;
      const out = document.getElementById("calcGibbsOut");
      if (!out) return;
      if (mode === "G") {
        const res = H - T * (S / 1000);
        out.textContent = `ΔG = ${res.toFixed(2)} kJ/mol (${res < 0 ? "Spontaneous" : res > 0 ? "Non-spontaneous" : "Equilibrium"})`;
      } else if (mode === "H") {
        const res = G + T * (S / 1000);
        out.textContent = `ΔH = ${res.toFixed(2)} kJ/mol`;
      } else if (mode === "S") {
        out.textContent = T !== 0 ? `ΔS = ${(((H - G) / T) * 1000).toFixed(2)} J/(mol·K)` : "T must be non-zero";
      } else if (mode === "T") {
        out.textContent = S !== 0 ? `T = ${((H - G) / (S / 1000)).toFixed(2)} K` : "ΔS must be non-zero";
      }
    };
    ["calcGibbsSolve", "calcGibbsG", "calcGibbsH", "calcGibbsS", "calcGibbsT"].forEach(id => {
      document.getElementById(id)?.addEventListener("input", updateGibbs);
      document.getElementById(id)?.addEventListener("change", updateGibbs);
    });

    const updateDil = () => {
      const mode = document.getElementById("calcDilSolve")?.value || "c2";
      const c1 = parseFloat(document.getElementById("calcDilC1")?.value) || 0;
      const v1 = parseFloat(document.getElementById("calcDilV1")?.value) || 0;
      const c2 = parseFloat(document.getElementById("calcDilC2")?.value) || 0;
      const v2 = parseFloat(document.getElementById("calcDilV2")?.value) || 0;
      const out = document.getElementById("calcDilOut");
      if (!out) return;
      if (mode === "c2") out.textContent = v2 > 0 ? `c₂ = ${((c1 * v1) / v2).toFixed(3)} M` : "V₂ must be > 0";
      else if (mode === "V2") out.textContent = c2 > 0 ? `V₂ = ${((c1 * v1) / c2).toFixed(2)} mL` : "c₂ must be > 0";
      else if (mode === "c1") out.textContent = v1 > 0 ? `c₁ = ${((c2 * v2) / v1).toFixed(3)} M` : "V₁ must be > 0";
      else if (mode === "V1") out.textContent = c1 > 0 ? `V₁ = ${((c2 * v2) / c1).toFixed(2)} mL` : "c₁ must be > 0";
    };
    ["calcDilSolve", "calcDilC1", "calcDilV1", "calcDilC2", "calcDilV2"].forEach(id => {
      document.getElementById(id)?.addEventListener("input", updateDil);
      document.getElementById(id)?.addEventListener("change", updateDil);
    });

    const updatePh = () => {
      const mode = document.getElementById("calcPhMode")?.value || "pH";
      const val = parseFloat(document.getElementById("calcPhVal")?.value);
      const out = document.getElementById("calcPhOut");
      if (!out || Number.isNaN(val)) return;
      let ph = 7;
      if (mode === "pH") ph = val;
      else if (mode === "H") { if (val <= 0) { out.textContent = "[H⁺] must be > 0"; return; } ph = -Math.log10(val); }
      else if (mode === "pOH") ph = 14 - val;
      else if (mode === "OH") { if (val <= 0) { out.textContent = "[OH⁻] must be > 0"; return; } ph = 14 + Math.log10(val); }
      const poh = 14 - ph;
      const hConc = Math.pow(10, -ph).toExponential(2);
      const ohConc = Math.pow(10, -poh).toExponential(2);
      out.textContent = `pH = ${ph.toFixed(2)} • [H⁺] = ${hConc} M • pOH = ${poh.toFixed(2)} • [OH⁻] = ${ohConc} M`;
    };
    ["calcPhMode", "calcPhVal"].forEach(id => {
      document.getElementById(id)?.addEventListener("input", updatePh);
      document.getElementById(id)?.addEventListener("change", updatePh);
    });

    const gcd = (a, b) => (b ? gcd(b, a % b) : a);
    const updateCell = () => {
      const aRaw = (document.getElementById("calcCellAnode")?.value || "-0.76|2").split("|");
      const cRaw = (document.getElementById("calcCellCathode")?.value || "0.34|2").split("|");
      const eAn = parseFloat(aRaw[0]) || 0, nAn = parseInt(aRaw[1], 10) || 1;
      const eCat = parseFloat(cRaw[0]) || 0, nCat = parseInt(cRaw[1], 10) || 1;
      const eCell = eCat - eAn;
      const n = (nAn * nCat) / gcd(nAn, nCat);
      const dG = -(n * 96.485 * eCell);
      const out = document.getElementById("calcCellOut");
      if (out) {
        const sign = eCell >= 0 ? "+" : "";
        const status = eCell > 0 ? "Spontaneous (Galvanic)" : (eCell < 0 ? "Non-spontaneous (Electrolytic)" : "Equilibrium");
        out.textContent = `E°cell = ${sign}${eCell.toFixed(2)} V • n = ${n} e⁻ • ΔG° = ${dG.toFixed(1)} kJ/mol (${status})`;
      }
    };
    ["calcCellAnode", "calcCellCathode"].forEach(id => {
      document.getElementById(id)?.addEventListener("change", updateCell);
    });
    updateCell();
  }

  // ---------- 9. Equation Balancer & Limiting Reagent ----------
  function initBalancerAndTitration() {
    const balCard = document.getElementById("rxBalancerCard");
    const titCard = document.getElementById("rxTitrationCard");
    document.getElementById("rxBalToggleBtn")?.addEventListener("click", () => {
      if (balCard) balCard.style.display = balCard.style.display === "none" ? "flex" : "none";
    });
    document.getElementById("rxBalCloseBtn")?.addEventListener("click", () => { if (balCard) balCard.style.display = "none"; });
    document.getElementById("rxTitToggleBtn")?.addEventListener("click", () => {
      if (titCard) {
        titCard.style.display = titCard.style.display === "none" ? "flex" : "none";
        if (titCard.style.display !== "none") drawTitrationCurve();
      }
    });
    document.getElementById("rxTitCloseBtn")?.addEventListener("click", () => { if (titCard) titCard.style.display = "none"; });

    const runBalance = () => {
      const eqStr = document.getElementById("rxBalInput")?.value || "";
      const resEl = document.getElementById("rxBalResult");
      const stoichEl = document.getElementById("rxStoichArea");
      if (!resEl || !stoichEl) return;
      const res = Chem.balanceEquation(eqStr);
      if (!res.ok) {
        resEl.style.color = "#c7381e";
        resEl.textContent = res.error;
        stoichEl.innerHTML = "";
        return;
      }
      resEl.style.color = "#097bb0";
      resEl.textContent = `✓ ${res.equation}`;
      const calcMass = sp => {
        let m = 0;
        Object.entries(sp.elementCounts || {}).forEach(([z, cnt]) => { m += (BY_Z.get(Number(z))?.mass || 0) * cnt; });
        return m || 1;
      };
      stoichEl.innerHTML = `
        <div style="font:600 11.5px var(--font-sans);color:rgba(0,0,0,0.68);">Limiting Reagent &amp; Theoretical Yield (enter reactant mass in g):</div>
        <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center;">
          ${res.reactants.map((r, i) => `<label style="font:600 11px var(--font-sans);">${r.species.formula} (g): <input class="stoich-mass" data-ridx="${i}" type="number" value="${(calcMass(r.species) * r.coeff).toFixed(1)}" step="any" style="width:66px;padding:3px 6px;border-radius:6px;border:1px solid rgba(0,0,0,0.16);" /></label>`).join("")}
        </div>
        <div id="rxStoichOut" style="font:500 11.5px var(--font-sans);color:rgba(0,0,0,0.8);"></div>
      `;
      const updateStoich = () => {
        const inputs = [...stoichEl.querySelectorAll(".stoich-mass")];
        if (!inputs.length) return;
        const extents = inputs.map((inp, i) => {
          const g = Math.max(0, parseFloat(inp.value) || 0);
          const mol = g / calcMass(res.reactants[i].species);
          return { idx: i, mol, extent: mol / res.reactants[i].coeff };
        });
        const minExt = extents.reduce((a, b) => (b.extent < a.extent ? b : a), extents[0]);
        const limSp = res.reactants[minExt.idx].species.formula;
        const yields = res.products.map(p => {
          const pMol = minExt.extent * p.coeff;
          const pG = pMol * calcMass(p.species);
          return `${p.species.formula}: <strong>${pG.toFixed(2)} g</strong> (${pMol.toFixed(3)} mol)`;
        }).join(" • ");
        const out = document.getElementById("rxStoichOut");
        if (out) out.innerHTML = `Limiting Reagent: <strong style="color:#097bb0;">${limSp}</strong> → Theoretical Yield: ${yields}`;
      };
      stoichEl.querySelectorAll(".stoich-mass").forEach(inp => inp.addEventListener("input", updateStoich));
      updateStoich();
    };
    document.getElementById("rxBalRunBtn")?.addEventListener("click", runBalance);
    document.getElementById("rxBalInput")?.addEventListener("keydown", e => { if (e.key === "Enter") runBalance(); });

    const drawTitrationCurve = () => {
      const canvas = document.getElementById("titrationCanvas");
      if (!canvas) return;
      const ctx = canvas.getContext("2d");
      const dpr = (typeof window !== "undefined" && window.devicePixelRatio) ? window.devicePixelRatio : 1;
      const w = canvas.clientWidth || 440;
      const h = canvas.clientHeight || 190;
      if (canvas.width !== Math.round(w * dpr) || canvas.height !== Math.round(h * dpr)) {
        canvas.width = Math.round(w * dpr);
        canvas.height = Math.round(h * dpr);
      }
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      ctx.clearRect(0, 0, w, h);

      const type = document.getElementById("titType")?.value || "weak";
      const pka = parseFloat(document.getElementById("titPka")?.value) || 4.76;
      const Ca = Math.max(0.001, parseFloat(document.getElementById("titCa")?.value) || 0.1);
      const Va = Math.max(1, parseFloat(document.getElementById("titVa")?.value) || 25);
      const Cb = Math.max(0.001, parseFloat(document.getElementById("titCb")?.value) || 0.1);
      const Ka = Math.pow(10, -pka);
      const Kw = 1e-14;
      const Veq = (Ca * Va) / Cb;
      const maxV = Math.max(Veq * 2, 10);

      const calcPH = Vb => {
        const Vtot = Va + Vb;
        const CaEff = (Ca * Va) / Vtot;
        const CbEff = (Cb * Vb) / Vtot;
        // Exact charge-balance bisection: [H+] + CbEff - Kw/[H+] - [A-] = 0
        let lo = 0, hi = 14;
        for (let iter = 0; iter < 48; iter++) {
          const mid = (lo + hi) * 0.5;
          const H = Math.pow(10, -mid);
          const aMinus = type === "strong" ? CaEff : (CaEff * Ka) / (H + Ka);
          const f = H + CbEff - Kw / H - aMinus;
          if (f > 0) lo = mid; else hi = mid;
        }
        return (lo + hi) * 0.5;
      };

      const padL = 32, padR = 16, padT = 14, padB = 24;
      const pw = w - padL - padR, phH = h - padT - padB;
      const toX = v => padL + (v / maxV) * pw;
      const toY = ph => padT + (1 - Math.min(14, Math.max(0, ph)) / 14) * phH;

      const INDICATORS = {
        phenolphthalein: { name: "Phenolphthalein", min: 8.2, max: 10.0, fill: "rgba(236, 72, 153, 0.14)", text: "#be185d" },
        bromothymol: { name: "Bromothymol Blue", min: 6.0, max: 7.6, fill: "rgba(34, 197, 94, 0.14)", text: "#15803d" },
        methyl_red: { name: "Methyl Red", min: 4.4, max: 6.2, fill: "rgba(249, 115, 22, 0.14)", text: "#c2410c" },
        methyl_orange: { name: "Methyl Orange", min: 3.1, max: 4.4, fill: "rgba(245, 158, 11, 0.16)", text: "#b45309" }
      };
      const indKey = document.getElementById("titIndicator")?.value || "none";
      const ind = INDICATORS[indKey];
      if (ind) {
        const yTop = toY(ind.max), yBot = toY(ind.min);
        ctx.fillStyle = ind.fill;
        ctx.fillRect(padL, yTop, pw, yBot - yTop);
        ctx.fillStyle = ind.text; ctx.font = "600 9px var(--font-sans)"; ctx.textAlign = "right";
        ctx.fillText(`${ind.name} (${ind.min}–${ind.max})`, w - padR - 4, yTop + 10);
      }

      // Grid
      ctx.strokeStyle = "rgba(0,0,0,0.08)"; ctx.lineWidth = 1;
      [0, 7, 14].forEach(p => {
        const y = Math.round(toY(p)) + 0.5;
        ctx.beginPath(); ctx.moveTo(padL, y); ctx.lineTo(w - padR, y); ctx.stroke();
        ctx.fillStyle = "rgba(0,0,0,0.52)"; ctx.font = "600 10px var(--font-sans)"; ctx.textAlign = "right";
        ctx.fillText(String(p), padL - 6, y + 3.5);
      });
      // X-axis labels
      ctx.fillStyle = "rgba(0,0,0,0.48)"; ctx.font = "500 9.5px var(--font-sans)"; ctx.textAlign = "center";
      ctx.fillText("0", toX(0), h - 6);
      ctx.fillText(`${Veq.toFixed(1)} mL`, toX(Veq), h - 6);
      ctx.fillText(`${maxV.toFixed(0)} mL`, toX(maxV) - 10, h - 6);

      // Curve
      ctx.strokeStyle = "#0088cc"; ctx.lineWidth = 2.2; ctx.lineJoin = "round"; ctx.lineCap = "round";
      ctx.beginPath();
      for (let i = 0; i <= 200; i++) {
        const v = (i / 200) * maxV;
        const x = toX(v), y = toY(calcPH(v));
        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
      }
      ctx.stroke();

      // Half-equivalence point for weak acid
      if (type === "weak") {
        const halfPH = calcPH(Veq / 2);
        ctx.fillStyle = "#0d9ee0";
        ctx.beginPath(); ctx.arc(toX(Veq / 2), toY(halfPH), 3.5, 0, Math.PI * 2); ctx.fill();
      }

      // Equivalence point marker
      const eqPH = calcPH(Veq);
      ctx.fillStyle = "#ef4444";
      ctx.beginPath(); ctx.arc(toX(Veq), toY(eqPH), 4.5, 0, Math.PI * 2); ctx.fill();
      ctx.font = "600 10.5px var(--font-sans)"; ctx.textAlign = "left";
      const lblX = Math.min(w - 135, toX(Veq) + 8);
      ctx.fillText(`Eq (${Veq.toFixed(1)} mL, pH ${eqPH.toFixed(2)})`, lblX, toY(eqPH) - 4);

      const infoEl = document.getElementById("titInfo");
      if (infoEl) {
        const indSuit = ind
          ? `<div><strong>Indicator:</strong> ${ind.name} (${eqPH >= ind.min - 0.8 && eqPH <= ind.max + 0.8 ? "<span style='color:#15803d'>Suitable</span>" : "<span style='color:#dc2626'>Poor match</span>"})</div>`
          : "";
        infoEl.innerHTML = `
          <div><strong>Equivalence Vol:</strong> ${Veq.toFixed(2)} mL</div>
          <div><strong>Equivalence pH:</strong> ${eqPH.toFixed(2)}</div>
          <div><strong>Initial pH:</strong> ${calcPH(0).toFixed(2)}</div>
          ${type === "weak" ? `<div><strong>Half-Eq (pH = pKa):</strong> ${(Veq / 2).toFixed(2)} mL (pH ${pka.toFixed(2)})</div>` : ""}
          ${indSuit}
        `;
      }
    };
    ["titType", "titPka", "titCa", "titVa", "titCb", "titIndicator"].forEach(id => {
      document.getElementById(id)?.addEventListener("input", drawTitrationCurve);
      document.getElementById(id)?.addEventListener("change", drawTitrationCurve);
    });
  }

  // ---------- 10. IR Functional Group Matcher + Simulated IR Spectrum & Mass Spec ----------
  let spLastIrPeaks = [];
  let spIrHoverWn = null;
  function drawSimulatedIR(peaks, hoverWn = spIrHoverWn) {
    spLastIrPeaks = peaks || [];
    const canvas = document.getElementById("spIrCanvas");
    if (!canvas) return;
    canvas.style.display = spLastIrPeaks.length ? "block" : "none";
    if (!spLastIrPeaks.length) return;
    const w = canvas.clientWidth, h = canvas.clientHeight;
    if (!w || !h) return;
    const ctx = canvas.getContext("2d");
    const dpr = (typeof window !== "undefined" && window.devicePixelRatio) ? window.devicePixelRatio : 1;
    if (canvas.width !== Math.round(w * dpr) || canvas.height !== Math.round(h * dpr)) {
      canvas.width = Math.round(w * dpr); canvas.height = Math.round(h * dpr);
    }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);

    const padL = 28, padR = 12, padT = 14, padB = 20;
    const pw = w - padL - padR, ph = h - padT - padB;
    const toX = wn => padL + ((4000 - wn) / 3500) * pw;
    const evalTrans = wn => {
      let trans = 0.94;
      (spLastIrPeaks || []).forEach(p => {
        if (!p.center || !p.width) return;
        const d = (wn - p.center) / p.width;
        trans -= p.depth * Math.exp(-d * d);
      });
      return Math.max(0.06, Math.min(0.96, trans));
    };

    ctx.strokeStyle = "rgba(0,0,0,0.06)"; ctx.lineWidth = 1;
    [4000, 3000, 2000, 1500, 1000, 500].forEach(wn => {
      const x = Math.round(toX(wn)) + 0.5;
      ctx.beginPath(); ctx.moveTo(x, padT); ctx.lineTo(x, h - padB); ctx.stroke();
      ctx.fillStyle = "rgba(0,0,0,0.48)"; ctx.font = "500 9.5px var(--font-sans)"; ctx.textAlign = "center";
      ctx.fillText(String(wn), x, h - 6);
    });
    ctx.fillStyle = "rgba(0,0,0,0.45)"; ctx.font = "600 9px var(--font-sans)"; ctx.textAlign = "right";
    ctx.fillText("%T", padL - 5, padT + 6);

    ctx.strokeStyle = "#097bb0"; ctx.lineWidth = 1.8; ctx.lineJoin = "round"; ctx.lineCap = "round";
    ctx.beginPath();
    for (let i = 0; i <= 500; i++) {
      const wn = 4000 - (i / 500) * 3500;
      const x = toX(wn);
      const y = padT + (1 - evalTrans(wn)) * ph;
      if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
    }
    ctx.stroke();

    if (hoverWn !== null && hoverWn >= 500 && hoverWn <= 4000) {
      const hx = toX(hoverWn);
      const trans = evalTrans(hoverWn);
      const hy = padT + (1 - trans) * ph;
      let nearest = null, bestD = 150;
      (spLastIrPeaks || []).forEach(p => {
        if (!p.center) return;
        const d = Math.abs(p.center - hoverWn);
        if (d < bestD) { bestD = d; nearest = p; }
      });
      ctx.save();
      ctx.strokeStyle = "rgba(9, 123, 176, 0.35)"; ctx.lineWidth = 1; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(hx, padT); ctx.lineTo(hx, h - padB); ctx.stroke();
      ctx.setLineDash([]);
      ctx.fillStyle = nearest ? (nearest.color || "#097bb0") : "#097bb0";
      ctx.beginPath(); ctx.arc(hx, hy, 4, 0, Math.PI * 2); ctx.fill();
      const label = nearest
        ? `${Math.round(hoverWn)} cm⁻¹ · ${(trans * 100).toFixed(0)}%T · ${nearest.bond} (${nearest.intensity})`
        : `${Math.round(hoverWn)} cm⁻¹ · ${(trans * 100).toFixed(0)}%T`;
      ctx.font = "600 10px var(--font-sans)";
      const tw = ctx.measureText(label).width + 12;
      const bx = Math.min(w - padR - tw, Math.max(padL, hx - tw / 2));
      ctx.fillStyle = "rgba(255, 255, 255, 0.94)";
      ctx.strokeStyle = "rgba(9, 123, 176, 0.25)";
      ctx.beginPath(); ctx.roundRect(bx, 3, tw, 18, 5); ctx.fill(); ctx.stroke();
      ctx.fillStyle = "#0f172a"; ctx.textAlign = "left"; ctx.textBaseline = "middle";
      ctx.fillText(label, bx + 6, 12);
      ctx.restore();
    }
  }

  function initIRMatcher() {
    const irCanvas = document.getElementById("spIrCanvas");
    if (irCanvas) {
      irCanvas.style.cursor = "crosshair";
      irCanvas.addEventListener("mousemove", e => {
        const rect = irCanvas.getBoundingClientRect();
        const padL = 28, padR = 12;
        const pw = rect.width - padL - padR;
        if (pw <= 0) return;
        const frac = Math.min(1, Math.max(0, (e.clientX - rect.left - padL) / pw));
        spIrHoverWn = 4000 - frac * 3500;
        drawSimulatedIR(spLastIrPeaks, spIrHoverWn);
      });
      irCanvas.addEventListener("mouseleave", () => {
        spIrHoverWn = null;
        drawSimulatedIR(spLastIrPeaks, null);
      });
    }
    const runIR = () => {
      const q = document.getElementById("spIrInput")?.value.trim() || "";
      const out = document.getElementById("spIrResults");
      const msOut = document.getElementById("spMsResults");
      if (!out) return;
      const sp = Chem.resolveSpectra(q);
      if (!sp) {
        out.textContent = "Unrecognized molecule. Try ethanol or acetone.";
        if (msOut) msOut.innerHTML = "";
        drawSimulatedIR([]);
        return;
      }
      const peaks = Chem.matchIRPeaks(sp);
      if (!peaks.length) {
        out.textContent = "No supported organic IR bands for this structure.";
      } else {
        out.innerHTML = peaks.map(p =>
          `<span class="ir-peak-pill"><span style="width:8px;height:8px;border-radius:50%;background:${p.color};"></span><span>${p.bond}</span><strong style="color:var(--accent);">${p.range}</strong><small style="color:rgba(0,0,0,0.5);">${p.intensity}</small></span>`
        ).join("");
      }
      drawSimulatedIR(peaks);
      if (msOut && Chem.analyzeMassSpec) {
        const ms = Chem.analyzeMassSpec(sp);
        msOut.innerHTML = ms && ms.fragments.length
          ? `<span style="font:700 11px var(--font-sans);color:rgba(0,0,0,0.62);align-self:center;">Possible MS ions (nominal m/z)</span>` + ms.fragments.map(f => `<span class="ms-frag-pill"><strong>m/z ${f.mz}</strong> ${f.label} <small style="color:rgba(0,0,0,0.5)">${f.note}</small></span>`).join("")
          : "";
      }
    };
    document.getElementById("spIrBtn")?.addEventListener("click", runIR);
    document.getElementById("spIrInput")?.addEventListener("keydown", e => { if (e.key === "Enter") runIR(); });
    runIR();
  }

  // Init all sections
  renderPeriodicTable();
  renderFormulasConstants();
  if (document.getElementById("asElementGrid")) renderAtomicUI();
  renderReactionsUI();
  renderSpectrumUI();
  initQuickCalculators();
  initBalancerAndTitration();
  initIRMatcher();

  // Embedded Atomic Structure Panel controls (registered once at init)
  document.querySelectorAll("#mbAtomicModeBar .nav-tab").forEach(b => {
    b.addEventListener("click", () => {
      document.querySelectorAll("#mbAtomicModeBar .nav-tab").forEach(x => x.classList.remove("active"));
      b.classList.add("active");
      mbAtomicMode = b.dataset.mbamode;
    });
  });
  document.getElementById("mbAtomicAnimBtn")?.addEventListener("click", e => {
    mbAtomicAnim = !mbAtomicAnim;
    e.currentTarget.classList.toggle("cyan", mbAtomicAnim);
    e.currentTarget.textContent = mbAtomicAnim ? "⏸" : "▶";
  });
  const mbACanvas = document.getElementById("mbAtomicCanvas");
  if (mbACanvas) {
    mbACanvas.addEventListener("mousedown", e => { mbAtomicDrag = true; mbAtomicLast = [e.clientX, e.clientY]; mbACanvas.style.cursor = "grabbing"; });
    mbACanvas.addEventListener("wheel", e => { e.preventDefault(); mbAtomicZoom = Math.min(2.4, Math.max(0.55, mbAtomicZoom - e.deltaY * 0.0012)); }, { passive: false });
    mbACanvas.addEventListener("dblclick", () => { mbAtomicRotX = 0.28; mbAtomicRotY = 0.42; mbAtomicZoom = 1.0; });
    window.addEventListener("mouseup", () => { if (mbAtomicDrag) { mbAtomicDrag = false; mbACanvas.style.cursor = "grab"; } });
    window.addEventListener("mousemove", e => {
      if (!mbAtomicDrag) return;
      mbAtomicRotY += (e.clientX - mbAtomicLast[0]) * 0.012;
      mbAtomicRotX += (e.clientY - mbAtomicLast[1]) * 0.012;
      mbAtomicLast = [e.clientX, e.clientY];
    });
  }
  updateMbAtomicPanel();

  requestAnimationFrame(loop);
})();
