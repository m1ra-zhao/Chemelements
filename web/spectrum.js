// All wavelengths shown on the ruler are in standard air. Photon energy uses
// vacuum wavelength. Peck & Reeder (1972), wavenumber in inverse micrometres.
(() => {
  function energyEV(nm) {
    let vacuum = nm;
    for (let i = 0; i < 3; i++) {
      const s = (1000 / vacuum) ** 2;
      vacuum = nm * (1 + 1e-8 * (8060.51 + 2480990 / (132.274 - s) + 17455.7 / (39.32957 - s)));
    }
    return 1239.841984332 / vacuum;
  }

  function levels(line) {
    if (line.n) return ["n = 2", "n = " + line.n];
    if (line.lowerCm != null && line.upperCm != null) {
      return [line.lowerCm + " cm⁻¹", line.upperCm + " cm⁻¹"];
    }
    return ["Lower level", "Upper level"];
  }

  function linesFor(symbol) {
    const lines = window.ATOMIC_SPECTRA[symbol] || [];
    const maxIntensity = Math.max(1, ...lines.map(line => line.intensity ?? 1));
    return lines.map(line => {
      const [low, up] = levels(line);
      return { ...line, low, up, energy: energyEV(line.nm),
        brightness: Math.sqrt((line.intensity ?? 1) / maxIntensity) };
    });
  }

  function findElement(elements, input) {
    const q = input.trim().toLowerCase();
    if (!q) return null;
    return elements.find(e => String(e.z) === q || e.sym.toLowerCase() === q || e.name.toLowerCase() === q)
      || elements.find(e => e.name.toLowerCase().includes(q));
  }

  function strongest(lines) {
    return lines.reduce((best, line, i) => line.brightness > lines[best].brightness ? i : best, 0);
  }
  window.Spectrum = { linesFor, findElement, strongest, energyEV };
})();
