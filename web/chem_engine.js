// Chemical Species Resolver, IUPAC Parser, 3D VSEPR Layout, Reaction Engine & Beaker Phenomenon Analyzer
// Full parity with Elements macOS Swift engine
(() => {
  const SUB_MAP = { "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4", "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9" };
  const SUB_DIGITS = ["₀", "₁", "₂", "₃", "₄", "₅", "₆", "₇", "₈", "₉"];

  function toSub(n) {
    if (n === 1) return "";
    return String(n).split("").map(ch => SUB_DIGITS[Number(ch)] ?? ch).join("");
  }

  function normSub(s) {
    return String(s).split("").map(ch => SUB_MAP[ch] ?? ch).join("");
  }

  function gcd(a, b) { a = Math.abs(a); b = Math.abs(b); return b === 0 ? a : gcd(b, a % b); }
  function lcm(a, b) { return (a === 0 || b === 0) ? 0 : (a / gcd(a, b)) * b; }

  function countsEqual(a, b) {
    const ka = Object.keys(a).filter(k => a[k] > 0);
    const kb = Object.keys(b).filter(k => b[k] > 0);
    if (ka.length !== kb.length) return false;
    return ka.every(k => a[k] === b[k]);
  }

  const HYDRIDES_CENTRAL_BEFORE_H = new Set([5, 13, 14, 7, 15, 31, 32, 33, 49, 50, 51, 83]);
  const HALOGENS = new Set([9, 17, 35, 53, 85]);
  const NOBLE_GASES = new Set([2, 10, 18, 36, 54, 86, 118]);

  function formulaSortRank(z, counts, byZ) {
    const el = byZ.get(z);
    const en = el?.en ?? 2.0;
    const sym = el?.sym || "";
    if (NOBLE_GASES.has(z)) return [0, 0.0, sym];
    if (z === 1) return [1, 2.2, sym];
    if (z === 8) return [3, en, sym];
    if (HALOGENS.has(z)) {
      if (counts[1] > 0 && counts[8] > 0 && z !== 9) return [2, en, sym];
      return [4, en, sym];
    }
    return [1, en, sym];
  }

  const ALKALI_ALK_EARTH_SET = new Set([3, 4, 11, 12, 19, 20, 37, 38, 55, 56, 87, 88]);

  function formatFormula(counts, byZ) {
    const keys = Object.keys(counts).map(Number).filter(z => counts[z] > 0);
    if (!keys.length) return "Empty";
    // Recognize common inorganic patterns: M(NH2)v, M(OH)v, MBH4/MAlH4
    if (keys.length === 3 && counts[1] > 0) {
      const mZ = keys.find(z => ALKALI_ALK_EARTH_SET.has(z));
      if (mZ) {
        const mSym = byZ.get(mZ)?.sym || "M";
        const mCnt = counts[mZ];
        if (counts[7] > 0 && counts[1] === 2 * counts[7]) {
          const n = counts[7];
          return (mCnt > 1 ? mSym + toSub(mCnt) : mSym) + (n > 1 ? `(NH₂)${toSub(n)}` : "NH₂");
        }
        if (counts[8] > 0 && counts[1] === counts[8]) {
          const n = counts[8];
          return (mCnt > 1 ? mSym + toSub(mCnt) : mSym) + (n > 1 ? `(OH)${toSub(n)}` : "OH");
        }
        if ((counts[5] === 1 || counts[13] === 1) && counts[1] === 4 && mCnt === 1) {
          const cSym = counts[5] === 1 ? "B" : "Al";
          return `${mSym}${cSym}H₄`;
        }
      }
    }
    let ordered;
    if (counts[6] > 0) {
      ordered = [6];
      if (counts[1] > 0) ordered.push(1);
      const rest = keys.filter(z => z !== 6 && z !== 1).sort((a, b) => {
        const sa = byZ.get(a)?.sym || "";
        const sb = byZ.get(b)?.sym || "";
        return sa.localeCompare(sb);
      });
      ordered.push(...rest);
    } else if (keys.length === 2 && counts[1] > 0 && HYDRIDES_CENTRAL_BEFORE_H.has(keys.find(z => z !== 1))) {
      ordered = [keys.find(z => z !== 1), 1];
    } else {
      ordered = keys.slice().sort((a, b) => {
        const ra = formulaSortRank(a, counts, byZ);
        const rb = formulaSortRank(b, counts, byZ);
        if (ra[0] !== rb[0]) return ra[0] - rb[0];
        if (ra[1] !== rb[1]) return ra[1] - rb[1];
        return ra[2].localeCompare(rb[2]);
      });
    }
    return ordered.map(z => {
      const sym = byZ.get(z)?.sym || "X";
      return sym + toSub(counts[z]);
    }).join("");
  }

  // ---------- 3D Geometry Builder (VSEPR, Cages, Oxoacids, Chains) ----------
  function buildPhosphorusOxideCage(oCount) {
    // Adamantane-like cage for P4O6 (4P + 6O, 12 P-O bonds) and P4O10 (4P + 10O, +4 P=O)
    const pDirs = [[1, 1, 1], [1, -1, -1], [-1, 1, -1], [-1, -1, 1]];
    const pScale = 1.15;
    const atoms = [];
    const bonds = [];
    pDirs.forEach(d => atoms.push([15, +(d[0] * pScale).toFixed(3), +(d[1] * pScale).toFixed(3), +(d[2] * pScale).toFixed(3)]));
    const pairs = [[0, 1], [0, 2], [0, 3], [1, 2], [1, 3], [2, 3]];
    pairs.forEach(([i, j]) => {
      const mx = (atoms[i][1] + atoms[j][1]) * 0.5;
      const my = (atoms[i][2] + atoms[j][2]) * 0.5;
      const mz = (atoms[i][3] + atoms[j][3]) * 0.5;
      const oIdx = atoms.length;
      atoms.push([8, +(mx * 1.48).toFixed(3), +(my * 1.48).toFixed(3), +(mz * 1.48).toFixed(3)]);
      bonds.push([i, oIdx, 1], [j, oIdx, 1]);
    });
    if (oCount === 10) {
      pDirs.forEach((d, i) => {
        const oIdx = atoms.length;
        atoms.push([8, +(d[0] * 2.18).toFixed(3), +(d[1] * 2.18).toFixed(3), +(d[2] * 2.18).toFixed(3)]);
        bonds.push([i, oIdx, 2]);
      });
    }
    return { atoms, bonds };
  }

  function maxRealValence(z) {
    if (z === 1 || HALOGENS.has(z)) return 1;
    if (z === 17 || z === 35 || z === 53) return 7;
    if (z === 6 || z === 14) return 4;
    if (z === 7) return 4;
    if (z === 15 || z === 33) return 5;
    if (z === 16 || z === 34) return 6;
    if (z === 8) return 2;
    if (z === 5 || z === 13) return 3;
    return 4;
  }

  function typicalValence(z) {
    if (z === 1 || HALOGENS.has(z)) return 1;
    if (z === 8 || z === 16) return 2;
    if (z === 7 || z === 15 || z === 5 || z === 13) return 3;
    if (z === 6 || z === 14) return 4;
    return 2;
  }

  function autoBondFromCounts(counts, byZ) {
    const atoms = [];
    Object.keys(counts).map(Number).sort((a, b) => a - b).forEach(z => {
      for (let i = 0; i < counts[z]; i++) atoms.push(z);
    });
    if (atoms.length <= 1) return { atoms, bonds: [] };
    if (atoms.length === 2) {
      const z0 = atoms[0], z1 = atoms[1];
      let order = 1;
      if ((z0 === 8 && z1 === 8) || (z0 === 6 && z1 === 8) || (z0 === 12 && z1 === 8)) order = 2;
      if (z0 === 7 && z1 === 7) order = 3;
      return { atoms, bonds: [[0, 1, order]] };
    }

    // 1. P4O6 / P4O10 adamantane-like cage
    if (counts[15] === 4 && (counts[8] === 6 || counts[8] === 10) && atoms.length === 4 + counts[8]) {
      return { _preset3D: buildPhosphorusOxideCage(counts[8]) };
    }

    // 2. Single-center inorganic oxoacids (e.g., H2SO4, H3PO4, HNO3, HClO4, H2CO3)
    const hIdx = [], oIdx = [], otherIdx = [];
    atoms.forEach((z, i) => { if (z === 1) hIdx.push(i); else if (z === 8) oIdx.push(i); else otherIdx.push(i); });
    const oxoCenters = new Set([5, 6, 7, 14, 15, 16, 17, 24, 25, 33, 34, 35, 51, 52, 53]);
    if (otherIdx.length === 1 && oIdx.length >= 2 && hIdx.length >= 1 && hIdx.length <= oIdx.length && oxoCenters.has(atoms[otherIdx[0]])) {
      const cIdx = otherIdx[0];
      let rem = maxRealValence(atoms[cIdx]);
      const bonds = [];
      for (let i = 0; i < hIdx.length; i++) {
        bonds.push([cIdx, oIdx[i], 1], [oIdx[i], hIdx[i], 1]);
        rem -= 1;
      }
      for (let i = hIdx.length; i < oIdx.length; i++) {
        const remOxos = oIdx.length - i - 1;
        const ord = (rem - 2 >= remOxos) ? 2 : 1;
        bonds.push([cIdx, oIdx[i], ord]);
        rem -= ord;
      }
      return { atoms, bonds };
    }

    // 2b. Ammonium carbonate / bicarbonate (inorganic salts containing C)
    if (counts[6] === 1 && counts[8] === 3 && counts[7] >= 1 && (counts[1] === 4 * counts[7] || counts[1] === 4 * counts[7] + 1) && Object.keys(counts).every(k => [1, 6, 7, 8].includes(Number(k)))) {
      const nCount = counts[7];
      const isBicarb = counts[1] === 4 * nCount + 1;
      const sAtoms = [6, 8, 8, 8];
      const sBonds = [[0, 1, 2], [0, 2, 1], [0, 3, 1]];
      if (isBicarb) {
        const hB = sAtoms.length; sAtoms.push(1);
        sBonds.push([3, hB, 1]);
      }
      for (let k = 0; k < nCount; k++) {
        const nIdx = sAtoms.length; sAtoms.push(7);
        const oTarget = k === 0 ? 2 : 3;
        sBonds.push([nIdx, oTarget, 1]);
        for (let h = 0; h < 4; h++) {
          const hIdx = sAtoms.length; sAtoms.push(1);
          sBonds.push([nIdx, hIdx, 1]);
        }
      }
      return { atoms: sAtoms, bonds: sBonds };
    }

    // 2c. Inorganic Metal Carbonates / Bicarbonates / Carbon Oxoanion Salts (route to Branch 4 oxosalts, NOT organic!)
    const hasMetalCationForCarb = atoms.some(z => ALKALI_ALK_EARTH_SET.has(z) || [26, 29, 30, 47, 82].includes(z));
    const isMetalCarbonate = counts[6] >= 1 && ((counts[8] >= 3 * counts[6]) || (!counts[1] && counts[8] >= counts[6])) && hasMetalCationForCarb && Object.keys(counts).every(k => [1, 6, 8].includes(Number(k)) || ALKALI_ALK_EARTH_SET.has(Number(k)) || [26, 29, 30, 47, 82].includes(Number(k)));

    // 2d. Metal Cyanides & Cyanates (e.g., NaCN, KCN, Ca(CN)2, NaOCN, KOCN, K4Fe(CN)6)
    if (counts[6] >= 1 && counts[7] === counts[6] && (!counts[8] || counts[8] === counts[6]) && !counts[1] && hasMetalCationForCarb && Object.keys(counts).every(k => [6, 7, 8].includes(Number(k)) || ALKALI_ALK_EARTH_SET.has(Number(k)) || [26, 29, 30, 47, 82].includes(Number(k)))) {
      const mIdxs = [], cIdxs = [], nIdxs = [], oIdxs = [];
      atoms.forEach((z, i) => { if (z === 6) cIdxs.push(i); else if (z === 7) nIdxs.push(i); else if (z === 8) oIdxs.push(i); else mIdxs.push(i); });
      const tmIdxs = mIdxs.filter(i => !ALKALI_ALK_EARTH_SET.has(atoms[i]));
      const alkIdxs = mIdxs.filter(i => ALKALI_ALK_EARTH_SET.has(atoms[i]));
      if (tmIdxs.length === 1 && cIdxs.length >= 4) {
        const cBonds = [];
        const fe = tmIdxs[0];
        cIdxs.forEach((ci, idx) => {
          cBonds.push([fe, ci, 1]);
          cBonds.push([ci, nIdxs[idx], 3]);
        });
        alkIdxs.forEach((ai, idx) => {
          cBonds.push([nIdxs[idx % nIdxs.length], ai, 1]);
        });
        return { atoms, bonds: cBonds };
      }
      if (mIdxs.length >= 1) {
        const cBonds = [];
        cIdxs.forEach((ci, idx) => {
          cBonds.push([ci, nIdxs[idx], 3]);
          if (oIdxs[idx] !== undefined) {
            cBonds.push([ci, oIdxs[idx], 1]);
            cBonds.push([mIdxs[idx % mIdxs.length], oIdxs[idx], 1]);
          } else {
            cBonds.push([mIdxs[idx % mIdxs.length], ci, 1]);
          }
        });
        for (let m = cIdxs.length; m < mIdxs.length; m++) {
          const target = oIdxs.length ? oIdxs[m % oIdxs.length] : cIdxs[m % cIdxs.length];
          cBonds.push([mIdxs[m], target, 1]);
        }
        return { atoms, bonds: cBonds };
      }
    }

    // 2e. Metal Oxalates (e.g., Na2C2O4, CaC2O4)
    if (counts[6] === 2 && counts[8] === 4 && !counts[1] && !counts[7] && hasMetalCationForCarb && Object.keys(counts).every(k => [6, 8].includes(Number(k)) || ALKALI_ALK_EARTH_SET.has(Number(k)) || [26, 29, 30, 47, 82].includes(Number(k)))) {
      const mIdxs = [], cIdxs = [], oIdxs = [];
      atoms.forEach((z, i) => { if (z === 6) cIdxs.push(i); else if (z === 8) oIdxs.push(i); else mIdxs.push(i); });
      const oxBonds = [
        [cIdxs[0], cIdxs[1], 1],
        [cIdxs[0], oIdxs[0], 2], [cIdxs[0], oIdxs[1], 1],
        [cIdxs[1], oIdxs[2], 2], [cIdxs[1], oIdxs[3], 1]
      ];
      if (mIdxs.length === 1) {
        oxBonds.push([mIdxs[0], oIdxs[1], 1], [mIdxs[0], oIdxs[3], 1]);
      } else {
        mIdxs.forEach((mi, idx) => oxBonds.push([mi, idx % 2 === 0 ? oIdxs[1] : oIdxs[3], 1]));
      }
      return { atoms, bonds: oxBonds };
    }

    // 2f. Nitroprusside / Mixed Cyano-Nitrosyl Complexes (e.g., Na2[Fe(CN)5NO])
    if (counts[6] === 5 && counts[7] === 6 && counts[8] === 1 && !counts[1] && atoms.includes(26)) {
      const fe = atoms.indexOf(26);
      const cIdxs = [], nIdxs = [], alkIdxs = [];
      const oIdx = atoms.indexOf(8);
      atoms.forEach((z, i) => { if (z === 6) cIdxs.push(i); else if (z === 7) nIdxs.push(i); else if (ALKALI_ALK_EARTH_SET.has(z)) alkIdxs.push(i); });
      const npBonds = [];
      cIdxs.forEach((ci, idx) => { npBonds.push([fe, ci, 1], [ci, nIdxs[idx], 3]); });
      npBonds.push([fe, nIdxs[5], 1], [nIdxs[5], oIdx, 2]);
      alkIdxs.forEach(ai => npBonds.push([oIdx, ai, 1]));
      return { atoms, bonds: npBonds };
    }

    // 3. Organic molecules (1+ carbons, valence-aware: C=4, N=3, O=2, H/Hal=1)
    const cIdx = [];
    atoms.forEach((z, i) => { if (z === 6) cIdx.push(i); });
    if (cIdx.length >= 1 && !isMetalCarbonate) {
      const bonds = [];
      const used = new Array(atoms.length).fill(0);
      const cap = i => typicalValence(atoms[i]);
      const term = [];
      const skeleton = [];
      const chalcogens = [];
      const orgMetals = [];
      atoms.forEach((z, i) => {
        if (z === 1 || HALOGENS.has(z)) term.push(i);
        else if (z === 8 || z === 16 || z === 34 || z === 52) chalcogens.push(i);
        else if (ALKALI_ALK_EARTH_SET.has(z)) orgMetals.push(i);
        else skeleton.push(i);
      });
      const heavy = [...skeleton, ...chalcogens];
      const placedHeavy = [];
      if (skeleton.length > 0) {
        placedHeavy.push(skeleton[0]);
        for (let k = 1; k < skeleton.length; k++) {
          bonds.push([skeleton[k - 1], skeleton[k], 1]);
          used[skeleton[k - 1]]++; used[skeleton[k]]++;
          placedHeavy.push(skeleton[k]);
        }
      }
      chalcogens.forEach(ch => {
        if (placedHeavy.length === 0) {
          placedHeavy.push(ch);
        } else {
          const rev = [...placedHeavy].reverse();
          const host = rev.find(h => atoms[h] === 6 && cap(h) - used[h] >= 2)
            ?? rev.find(h => atoms[h] === 6 && cap(h) - used[h] >= 1)
            ?? rev.find(h => cap(h) - used[h] >= 2 && skeleton.includes(h))
            ?? rev.find(h => cap(h) - used[h] >= 1 && skeleton.includes(h))
            ?? rev.find(h => cap(h) - used[h] >= 1)
            ?? placedHeavy[placedHeavy.length - 1];
          bonds.push([host, ch, 1]);
          used[host]++; used[ch]++;
          placedHeavy.push(ch);
        }
      });
      // First promote unsaturated bonds (C=O, C=N/C#N, C=C/C#C) BEFORE attaching terminal H/halogens
      let curRem = heavy.reduce((s, h) => s + Math.max(0, cap(h) - used[h]), 0) - orgMetals.length;
      let safety = 0;
      while (curRem - term.length >= 2 && safety < 40) {
        safety++;
        let bestBi = -1, bestPrio = -1;
        for (let bi = 0; bi < bonds.length; bi++) {
          const [u, v, ord] = bonds[bi];
          if (ord >= 3) continue;
          if (cap(u) - used[u] < 1 || cap(v) - used[v] < 1) continue;
          const zu = atoms[u], zv = atoms[v];
          let prio = 10;
          if ((zu === 6 && zv === 8) || (zu === 8 && zv === 6)) prio = 100;
          else if ((zu === 6 && zv === 7) || (zu === 7 && zv === 6)) prio = 80;
          else if (zu === 6 && zv === 6) prio = 60;
          if (ord === 1) prio += 15;
          if (prio > bestPrio) { bestPrio = prio; bestBi = bi; }
        }
        if (bestBi < 0) break;
        const [u, v] = bonds[bestBi];
        bonds[bestBi][2]++;
        used[u]++; used[v]++;
        curRem -= 2;
      }
      // Attach alkali/alkaline-earth metals to O/S (alkoxides/carboxylates) or C (organolithiums)
      orgMetals.forEach((m, idx) => {
        const host = chalcogens.find(ch => used[ch] < cap(ch))
          ?? (chalcogens.length ? chalcogens[idx % chalcogens.length] : undefined)
          ?? heavy.find(h => used[h] < cap(h) && atoms[h] === 6)
          ?? heavy[0];
        bonds.push([host, m, 1]);
        used[host]++;
      });
      // Then attach monovalent terminal atoms (H, F, Cl, Br, I) strictly respecting remaining valence
      term.forEach(t => {
        const host = heavy.find(h => used[h] < cap(h) && atoms[h] === 6)
          ?? heavy.find(h => used[h] < cap(h))
          ?? heavy[0];
        bonds.push([host, t, 1]);
        used[host]++; used[t]++;
      });
      return { atoms, bonds };
    }

    // 4. Single-center or binary inorganic fallback
    const heavy = atoms.map((z, i) => ({ z, i })).filter(a => a.z !== 1);
    const term = atoms.map((z, i) => ({ z, i })).filter(a => a.z === 1);
    const bonds = [];
    if (!heavy.length) {
      for (let i = 1; i < atoms.length; i++) bonds.push([0, i, 1]);
      return { atoms, bonds };
    }
    const priority = z => {
      if (NOBLE_GASES.has(z)) return -1;
      if (z === 6) return 0;
      if ([7, 14, 15, 16, 5].includes(z)) return 1;
      if (![8, 9, 17, 35, 53].includes(z)) return 2;
      if (z === 8) return 3;
      return 4;
    };
    heavy.sort((a, b) => priority(a.z) - priority(b.z));
    // Binary inorganic compounds with >= 2 cation/metal centers (exact match to Swift arrangeInorganicBinaryIfApplicable)
    const distinctZ = Object.keys(counts).map(Number).filter(z => counts[z] > 0);
    if (distinctZ.length === 2 && !counts[6] && !counts[1]) {
      const sortedZ = distinctZ.slice().sort((a, b) => {
        const ha = HALOGENS.has(a) ? 1 : 0, hb = HALOGENS.has(b) ? 1 : 0;
        if (ha !== hb) return ha - hb;
        return (byZ.get(a)?.en ?? 2.0) - (byZ.get(b)?.en ?? 2.0);
      });
      const catZ = sortedZ[0], anZ = sortedZ[1];
      const catIndices = [], anIndices = [];
      atoms.forEach((z, i) => { if (z === catZ) catIndices.push(i); else if (z === anZ) anIndices.push(i); });
      if (catIndices.length >= 2 && anIndices.length > 0) {
        const chalcogens = new Set([8, 16, 34, 52]);
        const pnictogens = new Set([7, 15, 33]);
        if (chalcogens.has(anZ)) {
          if (catZ === 7 && catIndices.length === 2 && anIndices.length === 4) {
            bonds.push([catIndices[0], catIndices[1], 1]);
            bonds.push([catIndices[0], anIndices[0], 2], [catIndices[0], anIndices[1], 2]);
            bonds.push([catIndices[1], anIndices[2], 2], [catIndices[1], anIndices[3], 2]);
          } else {
            const bridges = Math.min(catIndices.length - 1, anIndices.length);
            for (let i = 0; i < bridges; i++) {
              bonds.push([catIndices[i], anIndices[i], 1], [anIndices[i], catIndices[i + 1], 1]);
            }
            if (bridges < catIndices.length - 1) {
              for (let i = bridges + 1; i < catIndices.length; i++) bonds.push([catIndices[i], anIndices[0], 1]);
            }
            const remOs = anIndices.slice(bridges);
            const orderedCats = catIndices.length > 2
              ? [catIndices[0], catIndices[catIndices.length - 1], ...catIndices.slice(1, -1)]
              : catIndices;
            remOs.forEach((oIdx, idx) => bonds.push([orderedCats[idx % orderedCats.length], oIdx, 2]));
          }
          return { atoms, bonds };
        } else if (pnictogens.has(anZ)) {
          const bridges = Math.min(catIndices.length - 1, anIndices.length);
          for (let i = 0; i < bridges; i++) {
            bonds.push([catIndices[i], anIndices[i], 1], [anIndices[i], catIndices[i + 1], 1]);
          }
          if (bridges < catIndices.length - 1) {
            for (let i = bridges + 1; i < catIndices.length; i++) bonds.push([catIndices[i], anIndices[0], 1]);
          }
          for (let i = bridges; i < anIndices.length; i++) {
            bonds.push([catIndices[i % catIndices.length], anIndices[i], 1]);
          }
          return { atoms, bonds };
        } else if (HALOGENS.has(anZ)) {
          if (catIndices.length === 2 && anIndices.length >= 4) {
            bonds.push([catIndices[0], anIndices[0], 1], [anIndices[0], catIndices[1], 1]);
            bonds.push([catIndices[0], anIndices[1], 1], [anIndices[1], catIndices[1], 1]);
            for (let i = 2; i < anIndices.length; i++) {
              bonds.push([catIndices[i % 2], anIndices[i], 1]);
            }
          } else {
            if (ALKALI_ALK_EARTH_SET.has(catZ)) {
              for (let i = 0; i < catIndices.length; i++) {
                bonds.push([catIndices[i], anIndices[i % anIndices.length], 1]);
              }
              for (let i = catIndices.length; i < anIndices.length; i++) {
                bonds.push([catIndices[i % catIndices.length], anIndices[i], 1]);
              }
            } else {
              for (let i = 0; i < catIndices.length - 1; i++) {
                bonds.push([catIndices[i], catIndices[i + 1], 1]);
              }
              for (let i = 0; i < anIndices.length; i++) {
                bonds.push([catIndices[i % catIndices.length], anIndices[i], 1]);
              }
            }
          }
          return { atoms, bonds };
        }
      }
    }
    // Ternary / Polyatomic Inorganic Oxosalts, Oxyhalides & Metal Hydroxides
    const ALKALI_ALK_EARTH = new Set([3, 4, 11, 12, 19, 20, 37, 38, 55, 56, 87, 88]);
    const OXO_CENTER_Z = new Set([5, 6, 7, 14, 15, 16, 17, 23, 24, 25, 33, 34, 35, 42, 51, 52, 53, 74]);
    const oIndicesAll = [];
    const halIndicesAll = [];
    const halOxoCand = [];
    atoms.forEach((z, i) => {
      if (z === 8) oIndicesAll.push(i);
      else if (HALOGENS.has(z)) {
        if (OXO_CENTER_Z.has(z)) halOxoCand.push(i);
        else halIndicesAll.push(i);
      }
    });
    const xCenters = [];
    const mCations = [];
    atoms.forEach((z, i) => {
      if (z === 1 || z === 8 || HALOGENS.has(z)) return;
      if (OXO_CENTER_Z.has(z) && !ALKALI_ALK_EARTH.has(z)) xCenters.push(i);
      else mCations.push(i);
    });
    if (halOxoCand.length > 0) {
      const treatHalAsOxo = (oIndicesAll.length >= 3 * (xCenters.length + halOxoCand.length))
        || (xCenters.length === 0 && oIndicesAll.length >= halOxoCand.length && !atoms.some(z => z >= 89));
      if (treatHalAsOxo) xCenters.push(...halOxoCand);
      else halIndicesAll.push(...halOxoCand);
    }
    const ensureConnectedVia = (anchors, targets) => {
      const parent = Array.from({ length: atoms.length }, (_, i) => i);
      const find = x => parent[x] === x ? x : (parent[x] = find(parent[x]));
      const unite = (a, b) => { const ra = find(a), rb = find(b); if (ra !== rb) parent[rb] = ra; };
      bonds.forEach(([u, v]) => unite(u, v));
      const root0 = find(anchors[0] ?? 0);
      for (const t of targets) {
        if (find(t) !== root0) {
          const a = anchors.find(x => find(x) === root0) ?? anchors[0];
          if (a !== undefined && a !== t) { bonds.push([a, t, 1]); unite(a, t); }
        }
      }
      for (let i = 0; i < atoms.length; i++) {
        if (find(i) !== root0) {
          const a = anchors.find(x => find(x) === root0) ?? anchors[0];
          if (a !== undefined && a !== i && !(ALKALI_ALK_EARTH.has(atoms[a]) && ALKALI_ALK_EARTH.has(atoms[i]))) {
            bonds.push([a, i, 1]); unite(a, i);
          }
        }
      }
    };
    if (mCations.length === 0 && xCenters.length >= 2 && oIndicesAll.length >= 3) {
      const distinctXZ = new Set(xCenters.map(i => atoms[i]));
      if (distinctXZ.size >= 2) {
        const hasPS = distinctXZ.has(15) || distinctXZ.has(16);
        const hasCrMn = distinctXZ.has(24) || distinctXZ.has(25);
        const catZSet = (hasPS && hasCrMn) ? new Set([15, 16].filter(z => distinctXZ.has(z))) : null;
        const minEn = Math.min(...[...distinctXZ].map(z => byZ.get(z)?.en ?? 2.0));
        const newX = [];
        for (const i of xCenters) {
          const isCat = catZSet ? catZSet.has(atoms[i]) : ((byZ.get(atoms[i])?.en ?? 2.0) <= minEn + 0.05);
          if (isCat) mCations.push(i);
          else newX.push(i);
        }
        xCenters.length = 0;
        xCenters.push(...newX);
      }
    }
    if (mCations.length >= 1 && oIndicesAll.length >= 1) {
      if (xCenters.length === 0 && halIndicesAll.length === 0 && term.length >= oIndicesAll.length) {
        // Metal Hydroxide / Hydrate: NaOH, KOH, Ca(OH)2, Ba(OH)2·8H2O, CsOH·H2O
        oIndicesAll.forEach((oIdx, idx) => {
          bonds.push([mCations[idx % mCations.length], oIdx, 1]);
          if (term[idx] !== undefined) bonds.push([oIdx, term[idx].i, 1]);
        });
        for (let k = oIndicesAll.length; k < term.length; k++) {
          bonds.push([oIndicesAll[k % oIndicesAll.length], term[k].i, 1]);
        }
        ensureConnectedVia(oIndicesAll, mCations);
        return { atoms, bonds };
      }
      if (xCenters.length >= 1 && oIndicesAll.length >= xCenters.length) {
        // Oxosalt / Oxyhalide: e.g. K2Cr2O7, KMnO4, Na2SO4, Ca5B3O9F, Ba3In2P4O16
        let oCursor = 0;
        const attachedToM = new Set();
        const isDichromate = (xCenters.length % 2 === 0) && oIndicesAll.length >= xCenters.length * 2.5 && xCenters.some(i => atoms[i] === 24 || atoms[i] === 16 || atoms[i] === 15);
        if (isDichromate) {
          for (let p = 0; p + 1 < xCenters.length; p += 2) {
            if (oCursor < oIndicesAll.length) {
              const bridgeO = oIndicesAll[oCursor++];
              bonds.push([xCenters[p], bridgeO, 1], [bridgeO, xCenters[p + 1], 1]);
            }
          }
        }
        const startCursor = oCursor;
        const perCenterOs = xCenters.map(() => []);
        while (oCursor < oIndicesAll.length) {
          const ci = (oCursor - startCursor) % xCenters.length;
          perCenterOs[ci].push(oIndicesAll[oCursor++]);
        }
        const allFlatOs = perCenterOs.flat();
        let hIdx = 0;
        while (hIdx < term.length && hIdx < allFlatOs.length) {
          const oIdx = allFlatOs[hIdx++];
          bonds.push([oIdx, term[hIdx - 1].i, 1]);
          attachedToM.add(oIdx);
        }
        const mConnected = new Set();
        xCenters.forEach((_, ci) => {
          const os = perCenterOs[ci];
          if (!os.length) return;
          const mIdx = ci % mCations.length;
          const oTarget = os.find(o => !attachedToM.has(o)) ?? os[0];
          bonds.push([mCations[mIdx], oTarget, 1]);
          attachedToM.add(oTarget);
          mConnected.add(mIdx);
          if (mCations.length >= 2 && ci + 1 < xCenters.length) {
            const mNext = (ci + 1) % mCations.length;
            const oTarget2 = os.find(o => !attachedToM.has(o)) ?? os[0];
            bonds.push([mCations[mNext], oTarget2, 1]);
            attachedToM.add(oTarget2);
            mConnected.add(mNext);
          } else if (mCations.length >= 2 && xCenters.length > mCations.length && ci === xCenters.length - 1 && os.length >= 2) {
            const mNext = (ci + 1) % mCations.length;
            const oTarget2 = os.find(o => !attachedToM.has(o)) ?? os[1];
            bonds.push([mCations[mNext], oTarget2, 1]);
            attachedToM.add(oTarget2);
            mConnected.add(mNext);
          }
        });
        let flatPos = hIdx;
        for (let mIdx = 0; mIdx < mCations.length; mIdx++) {
          if (mConnected.has(mIdx) || !allFlatOs.length) continue;
          const oIdx = allFlatOs[flatPos % allFlatOs.length];
          bonds.push([mCations[mIdx], oIdx, 1]);
          attachedToM.add(oIdx);
          flatPos++;
        }
        halIndicesAll.forEach((hI, idx) => {
          bonds.push([mCations[idx % mCations.length], hI, 1]);
        });
        xCenters.forEach((xIdx, ci) => {
          const xZ = atoms[xIdx];
          const maxV = (xZ === 24 || xZ === 16 || xZ === 34 || xZ === 42 || xZ === 74) ? 6 : (xZ === 25 || xZ === 17 || xZ === 35 || xZ === 53 ? 7 : (xZ === 15 || xZ === 7 || xZ === 23 || xZ === 33 ? 5 : 4));
          let usedV = isDichromate ? 1 : 0;
          const os = perCenterOs[ci];
          os.forEach((oIdx, oi) => {
            const remOs = os.length - oi - 1;
            const isBridgedToMH = attachedToM.has(oIdx);
            const ord = (!isBridgedToMH && usedV + 2 + remOs <= maxV) ? 2 : 1;
            bonds.push([xIdx, oIdx, ord]);
            usedV += ord;
          });
        });
        ensureConnectedVia(allFlatOs.length ? allFlatOs : oIndicesAll, [...mCations, ...xCenters, ...halIndicesAll]);
        return { atoms, bonds };
      }
    }

    const nonMetalHosts = heavy.filter(a => !HALOGENS.has(a.z) && !ALKALI_ALK_EARTH.has(a.z));
    const metalHeavy = heavy.filter(a => ALKALI_ALK_EARTH.has(a.z));
    const hasHalogenHeavy = heavy.some(a => HALOGENS.has(a.z));
    if (metalHeavy.length >= 1 && nonMetalHosts.length >= 1 && term.length >= 1 && !hasHalogenHeavy) {
      // e.g., LiNH2, NaNH2, Ca(NH2)2, LiBH4, NaBH4, LiAlH4, NaHS
      nonMetalHosts.forEach((nh, idx) => {
        bonds.push([metalHeavy[idx % metalHeavy.length].i, nh.i, 1]);
      });
      for (let m = 1; m < metalHeavy.length; m++) {
        bonds.push([metalHeavy[m].i, nonMetalHosts[0].i, 1]);
      }
      term.forEach((t, idx) => {
        bonds.push([nonMetalHosts[idx % nonMetalHosts.length].i, t.i, 1]);
      });
      ensureConnectedVia(nonMetalHosts.map(x => x.i), metalHeavy.map(x => x.i));
      return { atoms, bonds };
    }
    // General anion-bridged inorganic solids (mixed-metal oxides, chalcogenides, halides, pnictides)
    const ANION_Z = new Set([8, 16, 34, 52, 9, 17, 35, 53, 7, 15, 33]);
    const anionIdx = [], catIdx = [];
    atoms.forEach((z, i) => {
      if (z === 1) return;
      if (ANION_Z.has(z)) anionIdx.push(i);
      else catIdx.push(i);
    });
    if (anionIdx.length >= 1 && catIdx.length >= 1) {
      catIdx.sort((a, b) => (ALKALI_ALK_EARTH.has(atoms[a]) ? 1 : 0) - (ALKALI_ALK_EARTH.has(atoms[b]) ? 1 : 0));
      const anRank = z => ([8, 16, 34, 52].includes(z) ? 0 : (HALOGENS.has(z) ? 1 : 2));
      anionIdx.sort((a, b) => anRank(atoms[a]) - anRank(atoms[b]));
      if (catIdx.length === 1) {
        anionIdx.forEach(ai => bonds.push([catIdx[0], ai, 1]));
      } else if (anionIdx.length === 1) {
        catIdx.forEach(ci => bonds.push([ci, anionIdx[0], 1]));
      } else {
        for (let i = 0; i < catIdx.length; i++) {
          const a1 = anionIdx[i % anionIdx.length];
          bonds.push([catIdx[i], a1, 1]);
          if (i > 0) {
            const aPrev = anionIdx[(i - 1) % anionIdx.length];
            if (aPrev !== a1) bonds.push([catIdx[i], aPrev, 1]);
          }
        }
        for (let j = catIdx.length; j < anionIdx.length; j++) {
          bonds.push([catIdx[j % catIdx.length], anionIdx[j], 1]);
        }
      }
      term.forEach((t, idx) => bonds.push([anionIdx[idx % anionIdx.length], t.i, 1]));
      ensureConnectedVia(anionIdx, catIdx);
      return { atoms, bonds };
    }
    const center = heavy[0].i;
    for (let k = 1; k < heavy.length; k++) {
      let ord = 1;
      if (atoms[center] === 6 && atoms[heavy[k].i] === 8 && heavy.length <= 3) ord = 2;
      bonds.push([center, heavy[k].i, ord]);
    }
    const hHosts = nonMetalHosts.length ? nonMetalHosts : heavy.filter(a => !HALOGENS.has(a.z));
    term.forEach((t, idx) => {
      const host = hHosts.length ? hHosts[idx % hHosts.length].i : center;
      bonds.push([host, t.i, 1]);
    });
    return { atoms, bonds };
  }

  function layout3D(atomsZ, bonds) {
    const n = atomsZ.length;
    if (n === 0) return { atoms: [], bonds: [] };
    if (n === 1) return { atoms: [[atomsZ[0], 0, 0, 0]], bonds: [] };
    if (n === 2) {
      return { atoms: [[atomsZ[0], -0.75, 0, 0], [atomsZ[1], 0.75, 0, 0]], bonds };
    }

    // Build adjacency
    const adj = Array.from({ length: n }, () => []);
    const bondOrdMap = new Map();
    bonds.forEach(([u, v, o]) => {
      if (u < n && v < n) {
        adj[u].push(v); adj[v].push(u);
        bondOrdMap.set(`${Math.min(u, v)}_${Math.max(u, v)}`, o || 1);
      }
    });

    // Exact VSEPR polyhedron layout for single-center AXnEm molecules (e.g. SF4, ClF3, XeF4, PF5, SF6, H2O, NH3, CH4)
    const starCenter = adj.findIndex(nbrs => nbrs.length === n - 1);
    if (starCenter >= 0 && n >= 3 && n <= 7) {
      const othersAllLeaf = adj.every((nbrs, i) => i === starCenter || nbrs.length === 1);
      if (othersAllLeaf) {
        const cz = atomsZ[starCenter];
        const veMap = { 1:1, 2:2, 5:3, 13:3, 31:3, 49:3, 6:4, 14:4, 32:4, 50:4, 82:4, 7:5, 15:5, 33:5, 51:5, 8:6, 16:6, 34:6, 52:6, 9:7, 17:7, 35:7, 53:7, 10:8, 18:8, 36:8, 54:8 };
        const ve = veMap[cz];
        const boSum = adj[starCenter].reduce((s, nb) => s + (bondOrdMap.get(`${Math.min(starCenter, nb)}_${Math.max(starCenter, nb)}`) || 1), 0);
        const X = n - 1;
        const E = ve !== undefined ? Math.max(0, Math.floor((ve - boSum) / 2)) : 0;
        const VSEPR_DIRS = {
          "2,0": [[1, 0, 0], [-1, 0, 0]],
          "2,3": [[1, 0, 0], [-1, 0, 0]],
          "2,1": [[0.862, -0.507, 0], [-0.862, -0.507, 0]],
          "2,2": [[0.791, -0.612, 0], [-0.791, -0.612, 0]],
          "3,0": [[1, 0, 0], [-0.5, 0.866, 0], [-0.5, -0.866, 0]],
          "3,1": [[0.927, -0.375, 0], [-0.464, -0.375, 0.803], [-0.464, -0.375, -0.803]],
          "3,2": [[0, 1, 0], [0, -1, 0], [1, 0, 0]],
          "4,0": [[0.577, 0.577, 0.577], [0.577, -0.577, -0.577], [-0.577, 0.577, -0.577], [-0.577, -0.577, 0.577]],
          "4,1": [[0, 1, 0], [0, -1, 0], [0.5, 0, 0.866], [0.5, 0, -0.866]],
          "4,2": [[1, 0, 0], [-1, 0, 0], [0, 0, 1], [0, 0, -1]],
          "5,0": [[0, 1, 0], [0, -1, 0], [1, 0, 0], [-0.5, 0, 0.866], [-0.5, 0, -0.866]],
          "5,1": [[0, 1, 0], [1, 0, 0], [-1, 0, 0], [0, 0, 1], [0, 0, -1]],
          "6,0": [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]]
        };
        const dirs = VSEPR_DIRS[`${X},${E}`];
        if (dirs && dirs.length === X) {
          const p = Array.from({ length: n }, () => [0, 0, 0]);
          adj[starCenter].forEach((nb, idx) => {
            const ord = bondOrdMap.get(`${Math.min(starCenter, nb)}_${Math.max(starCenter, nb)}`) || 1;
            const len = ord >= 2 ? 1.25 : (atomsZ[nb] === 1 || atomsZ[starCenter] === 1 ? 1.12 : 1.45);
            const d = dirs[idx];
            p[nb] = [d[0] * len, d[1] * len, d[2] * len];
          });
          const mean = [0, 0, 0];
          p.forEach(c => { mean[0] += c[0]; mean[1] += c[1]; mean[2] += c[2]; });
          mean[0] /= n; mean[1] /= n; mean[2] /= n;
          return {
            atoms: atomsZ.map((z, i) => [z, +(p[i][0] - mean[0]).toFixed(3), +(p[i][1] - mean[1]).toFixed(3), +(p[i][2] - mean[2]).toFixed(3)]),
            bonds
          };
        }
      }
    }

    // Extended BFS zigzag tetrahedral initialization (prevents long chains from collapsing into a ball)
    const pos = Array.from({ length: n }, () => [0, 0, 0]);
    const visited = new Uint8Array(n);
    const parent = new Int32Array(n).fill(-1);
    const depth = new Int32Array(n).fill(0);
    const childDirs = [
      [0.88, 0.42, 0.22], [0.88, -0.42, -0.22],
      [-0.25, 0.85, -0.46], [-0.25, -0.85, 0.46],
      [0.35, -0.35, 0.87], [-0.35, 0.35, -0.87]
    ];
    for (let root = 0; root < n; root++) {
      if (visited[root]) continue;
      const q = [root];
      visited[root] = 1;
      if (root > 0) pos[root] = [root * 1.5, 0, 0];
      while (q.length) {
        const u = q.shift();
        const nbrs = adj[u].filter(v => !visited[v]);
        // Heavy neighbors first so backbone extends cleanly along X-zigzag
        nbrs.sort((a, b) => (atomsZ[a] === 1 ? 1 : 0) - (atomsZ[b] === 1 ? 1 : 0));
        let hSlot = 0, heavySlot = 0;
        const useFib = nbrs.length > 4;
        nbrs.forEach((v, k) => {
          visited[v] = 1;
          parent[v] = u;
          depth[v] = depth[u] + 1;
          q.push(v);
          const len = atomsZ[v] === 1 ? 1.12 : 1.48;
          if (useFib) {
            const y = 1 - (2 * (k + 0.5)) / nbrs.length;
            const r = Math.sqrt(Math.max(0, 1 - y * y));
            const theta = k * 2.399963229728653;
            pos[v] = [pos[u][0] + Math.cos(theta) * r * len, pos[u][1] + y * len, pos[u][2] + Math.sin(theta) * r * len];
          } else if (atomsZ[v] !== 1 && heavySlot === 0) {
            heavySlot++;
            const sign = (depth[v] % 2 === 0) ? 1 : -1;
            const zSign = (depth[v] % 3 === 0) ? 0.25 : -0.18;
            pos[v] = [pos[u][0] + len * 0.84, pos[u][1] + sign * len * 0.50, pos[u][2] + zSign * len];
          } else {
            const idx = atomsZ[v] !== 1 ? (heavySlot++ + 1) : (hSlot++ + 2);
            const d = childDirs[(idx + depth[u]) % childDirs.length];
            const j = ((v % 7) - 3) * 0.025;
            pos[v] = [pos[u][0] + d[0] * len + j, pos[u][1] + d[1] * len - j, pos[u][2] + d[2] * len + j * 0.5];
          }
        });
      }
    }

    // Force-directed 3D relaxation (spring bonds + short-range steric repulsion)
    const bondedSet = new Set();
    bonds.forEach(([u, v]) => {
      const a = Math.min(u, v), b = Math.max(u, v);
      bondedSet.add(a * n + b);
    });
    const restLen = 1.45;
    for (let iter = 0; iter < 140; iter++) {
      const forces = Array.from({ length: n }, () => [0, 0, 0]);
      // Short-range non-bonded repulsion (skip directly bonded pairs so C-C bonds never over-stretch)
      for (let i = 0; i < n; i++) {
        for (let j = i + 1; j < n; j++) {
          if (bondedSet.has(i * n + j)) continue;
          let dx = pos[i][0] - pos[j][0];
          let dy = pos[i][1] - pos[j][1];
          let dz = pos[i][2] - pos[j][2];
          let rawD2 = dx * dx + dy * dy + dz * dz;
          if (rawD2 < 0.05) {
            const ang = i * 2.399963 + j * 1.618033;
            dx = Math.cos(ang) * 0.35;
            dy = Math.sin(ang) * 0.35;
            dz = (((i + j) % 2 === 0) ? 1 : -1) * 0.25;
            rawD2 = dx * dx + dy * dy + dz * dz;
          }
          const d2 = rawD2 + 0.04;
          if (d2 > 9.0) continue;
          const d = Math.sqrt(d2);
          const f = 0.72 / d2;
          const fx = (dx / d) * f, fy = (dy / d) * f, fz = (dz / d) * f;
          forces[i][0] += fx; forces[i][1] += fy; forces[i][2] += fz;
          forces[j][0] -= fx; forces[j][1] -= fy; forces[j][2] -= fz;
        }
      }
      // Bond springs
      bonds.forEach(([u, v, ord]) => {
        if (u >= n || v >= n) return;
        const target = ord >= 2 ? 1.25 : (atomsZ[u] === 1 || atomsZ[v] === 1 ? 1.12 : restLen);
        const dx = pos[v][0] - pos[u][0];
        const dy = pos[v][1] - pos[u][1];
        const dz = pos[v][2] - pos[u][2];
        const d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 0.001;
        const f = (d - target) * 0.80;
        const fx = (dx / d) * f, fy = (dy / d) * f, fz = (dz / d) * f;
        forces[u][0] += fx; forces[u][1] += fy; forces[u][2] += fz;
        forces[v][0] -= fx; forces[v][1] -= fy; forces[v][2] -= fz;
      });
      const step = 0.25 * (1 - iter / 180);
      for (let i = 0; i < n; i++) {
        pos[i][0] += Math.max(-0.4, Math.min(0.4, forces[i][0] * step));
        pos[i][1] += Math.max(-0.4, Math.min(0.4, forces[i][1] * step));
        pos[i][2] += Math.max(-0.4, Math.min(0.4, forces[i][2] * step));
      }
    }

    // Center at (0,0,0)
    const mean = [0, 0, 0];
    pos.forEach(p => { mean[0] += p[0]; mean[1] += p[1]; mean[2] += p[2]; });
    mean[0] /= n; mean[1] /= n; mean[2] /= n;
    return {
      atoms: atomsZ.map((z, i) => [z, +(pos[i][0] - mean[0]).toFixed(3), +(pos[i][1] - mean[1]).toFixed(3), +(pos[i][2] - mean[2]).toFixed(3)]),
      bonds
    };
  }

  function createEngine(elements, speciesList, curatedList) {
    const byZ = new Map(elements.map(e => [e.z, e]));
    const bySym = new Map(elements.map(e => [e.sym, e]));
    const byID = new Map(speciesList.map(s => [s.id, s]));

    // Ensure every species has numeric counts and sanitize any legacy invalid inorganic bonds
    const SAN_NM = new Set([5, 6, 7, 8, 14, 15, 16, 33, 34, 52]);
    const SAN_OXO = new Set([6, 7, 14, 15, 16, 17, 24, 25, 35, 53]);
    speciesList.forEach(s => {
      const c = {};
      Object.entries(s.counts || {}).forEach(([k, v]) => { c[Number(k)] = v; });
      s.elementCounts = c;
      if (s.atoms && s.atoms.length && s.bonds) {
        const zAt = i => s.atoms[i][0];
        const hasNM = s.atoms.some(a => SAN_NM.has(a[0]));
        const hasO = s.atoms.some(a => a[0] === 8);
        const hasAlk = s.atoms.some(a => ALKALI_ALK_EARTH_SET.has(a[0]));
        const bad = s.bonds.some(([u, v]) =>
          (hasNM && ((zAt(u) === 1 && ALKALI_ALK_EARTH_SET.has(zAt(v))) || (zAt(v) === 1 && ALKALI_ALK_EARTH_SET.has(zAt(u))))) ||
          (ALKALI_ALK_EARTH_SET.has(zAt(u)) && ALKALI_ALK_EARTH_SET.has(zAt(v))) ||
          (hasO && hasAlk && ((ALKALI_ALK_EARTH_SET.has(zAt(u)) && SAN_OXO.has(zAt(v))) || (ALKALI_ALK_EARTH_SET.has(zAt(v)) && SAN_OXO.has(zAt(u)))))
        );
        if (bad) {
          if (s.id === "C6H5ONa") {
            s._graph = { atoms: [6,6,6,6,6,6,8,11,1,1,1,1,1], bonds: [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[6,7,1],[1,8,1],[2,9,1],[3,10,1],[4,11,1],[5,12,1]] };
          }
          delete s.atoms;
          delete s.bonds;
          materializeSpecies(s);
        }
      }
      if (s.id === "C7H8" && s.atoms && s.atoms.length === 15) {
        const hex = Array.from({ length: 6 }, (_, k) => [6, +(1.40 * Math.cos(k * Math.PI / 3)).toFixed(3), +(1.40 * Math.sin(k * Math.PI / 3)).toFixed(3), 0]);
        const hs = Array.from({ length: 5 }, (_, k) => [1, +(2.49 * Math.cos((k + 1) * Math.PI / 3)).toFixed(3), +(2.49 * Math.sin((k + 1) * Math.PI / 3)).toFixed(3), 0]);
        s.atoms = [...hex, [6, 2.91, 0, 0], ...hs, [1, 3.27, 1.03, 0], [1, 3.27, -0.515, 0.892], [1, 3.27, -0.515, -0.892]];
      } else if (s.id === "C6H5OH" && s.atoms && s.atoms.length === 13) {
        const hex = Array.from({ length: 6 }, (_, k) => [6, +(1.40 * Math.cos(k * Math.PI / 3)).toFixed(3), +(1.40 * Math.sin(k * Math.PI / 3)).toFixed(3), 0]);
        const hs = Array.from({ length: 5 }, (_, k) => [1, +(2.49 * Math.cos((k + 1) * Math.PI / 3)).toFixed(3), +(2.49 * Math.sin((k + 1) * Math.PI / 3)).toFixed(3), 0]);
        s.atoms = [...hex, [8, 2.76, 0, 0], [1, 3.08, 0.915, 0], ...hs];
      }
    });

    function materializeSpecies(sp) {
      if (sp.atoms && sp.atoms.length) return sp;
      if (sp._graph) {
        const built = layout3D(sp._graph.atoms, sp._graph.bonds);
        sp.atoms = built.atoms;
        sp.bonds = built.bonds;
      } else {
        const g = autoBondFromCounts(sp.elementCounts, byZ);
        const built = g._preset3D ? g._preset3D : layout3D(g.atoms, g.bonds);
        sp.atoms = built.atoms;
        sp.bonds = built.bonds;
      }
      return sp;
    }

    function buildFromAtoms(atomsZ) {
      const counts = {};
      atomsZ.forEach(z => { counts[z] = (counts[z] || 0) + 1; });
      const existing = speciesList.find(s => countsEqual(s.elementCounts, counts));
      if (existing) {
        const copy = JSON.parse(JSON.stringify(existing));
        return copy;
      }
      const pretty = formatFormula(counts, byZ);
      const g = autoBondFromCounts(counts, byZ);
      const built = g._preset3D ? g._preset3D : layout3D(g.atoms, g.bonds);
      return { formula: pretty, name: `${atomsZ.length} atoms`, atoms: built.atoms, bonds: built.bonds, elementCounts: counts };
    }

    // ---------- Formula Parser ----------
    function stripIonCharge(s) {
      let t = s.replace(/[⁰¹²³⁴⁵⁶⁷⁸⁹]*[⁺⁻]+$/g, "");
      t = t.replace(/\^\d*[+-]?$/g, "");
      t = t.replace(/^([A-Z][a-z]?)[1-8][+-]$/g, "$1");
      t = t.replace(/[+-]+$/g, "");
      return t;
    }

    function parseFormulaCounts(raw) {
      const pre = stripIonCharge(normSub(raw).replace(/[\s=≡#]/g, "")).replace(/(?<=\S)-(?=\S)/g, "");
      if (!pre) return null;
      const parts = pre.split(/[·.]/).filter(Boolean);
      if (!parts.length) return null;
      const total = {};
      for (let pi = 0; pi < parts.length; pi++) {
        let part = stripIonCharge(parts[pi]);
        if (!part) return null;
        let partMult = 1;
        if (pi > 0) {
          const lm = part.match(/^(\d+)(.+)$/);
          if (lm) { partMult = parseInt(lm[1], 10); part = lm[2]; }
        }
        let idx = 0;
        function parseNumber() {
          let s = "";
          while (idx < part.length && /\d/.test(part[idx])) s += part[idx++];
          return s ? parseInt(s, 10) : 1;
        }
        function parseGroup(expectClose) {
          const counts = {};
          let closed = false;
          while (idx < part.length) {
            const c = part[idx];
            if (c === ")" || c === "]") {
              if (!expectClose || c !== expectClose) return null;
              idx++; closed = true; break;
            }
            if (c === "(" || c === "[") {
              idx++;
              const inner = parseGroup(c === "(" ? ")" : "]");
              if (!inner) return null;
              const mult = parseNumber();
              for (const [z, cnt] of Object.entries(inner)) counts[z] = (counts[z] || 0) + cnt * mult;
              continue;
            }
            if (!/[A-Z]/.test(c)) return null;
            let sym = c; idx++;
            if (idx < part.length && /[a-z]/.test(part[idx])) sym += part[idx++];
            const el = bySym.get(sym);
            if (!el) return null;
            const cnt = parseNumber();
            counts[el.z] = (counts[el.z] || 0) + cnt;
          }
          if (expectClose && !closed) return null;
          return counts;
        }
        const res = parseGroup(null);
        if (!res || idx !== part.length || Object.keys(res).length === 0) {
          const decRe = /([A-Z][a-z]?)(\d*\.\d+|\d+)/g;
          let dm, decOk = true, lastIdx = 0;
          const decPairs = [];
          while ((dm = decRe.exec(raw)) !== null) {
            if (dm.index !== lastIdx) { decOk = false; break; }
            lastIdx = decRe.lastIndex;
            const el = bySym.get(dm[1]);
            if (!el) { decOk = false; break; }
            decPairs.push([el.z, parseFloat(dm[2])]);
          }
          if (decOk && lastIdx === raw.length && decPairs.length > 0 && raw.includes(".")) {
            let scale = 10;
            if (decPairs.some(([, v]) => Math.abs(v * 10 - Math.round(v * 10)) > 1e-4)) scale = 100;
            const ints = decPairs.map(([z, v]) => [z, Math.max(1, Math.round(v * scale))]);
            let g = ints[0][1];
            ints.forEach(([, c]) => { g = gcd(g, c); });
            const out = {};
            ints.forEach(([z, c]) => { out[z] = (out[z] || 0) + c / g; });
            return out;
          }
          return null;
        }
        for (const [z, cnt] of Object.entries(res)) total[z] = (total[z] || 0) + cnt * partMult;
      }
      return Object.keys(total).length ? total : null;
    }

    // ---------- IUPAC Parser ----------
    function normalizeIUPACInput(raw) {
      let s = raw.trim().toLowerCase();
      if (!s) return "";
      s = s.replace(/\s*,\s*/g, ",").replace(/\s*-\s*/g, "-").replace(/\s+/g, " ");
      s = s.replace(/flouro/g, "fluoro").replace(/floro/g, "fluoro").replace(/fluro/g, "fluoro")
        .replace(/flour/g, "fluor").replace(/sulfer/g, "sulfur").replace(/sulph/g, "sulf")
        .replace(/aluminium/g, "aluminum").replace(/caesium/g, "cesium");
      return s;
    }

    function buildAminoAcidGraph(key) {
      const specs = {
        glycine:        [[], []],
        aminoaceticacid:[[], []],
        alanine:        [[6], [[1, 5, 1]]],
        valine:         [[6, 6, 6], [[1, 5, 1], [5, 6, 1], [5, 7, 1]]],
        leucine:        [[6, 6, 6, 6], [[1, 5, 1], [5, 6, 1], [6, 7, 1], [6, 8, 1]]],
        isoleucine:     [[6, 6, 6, 6], [[1, 5, 1], [5, 6, 1], [5, 7, 1], [7, 8, 1]]],
        serine:         [[6, 8], [[1, 5, 1], [5, 6, 1]]],
        threonine:      [[6, 8, 6], [[1, 5, 1], [5, 6, 1], [5, 7, 1]]],
        cysteine:       [[6, 16], [[1, 5, 1], [5, 6, 1]]],
        methionine:     [[6, 6, 16, 6], [[1, 5, 1], [5, 6, 1], [6, 7, 1], [7, 8, 1]]],
        "aspartic acid":[[6, 6, 8, 8], [[1, 5, 1], [5, 6, 1], [6, 7, 2], [6, 8, 1]]],
        "glutamic acid":[[6, 6, 6, 8, 8], [[1, 5, 1], [5, 6, 1], [6, 7, 1], [7, 8, 2], [7, 9, 1]]],
        asparagine:     [[6, 6, 8, 7], [[1, 5, 1], [5, 6, 1], [6, 7, 2], [6, 8, 1]]],
        glutamine:      [[6, 6, 6, 8, 7], [[1, 5, 1], [5, 6, 1], [6, 7, 1], [7, 8, 2], [7, 9, 1]]],
        lysine:         [[6, 6, 6, 6, 7], [[1, 5, 1], [5, 6, 1], [6, 7, 1], [7, 8, 1], [8, 9, 1]]],
        arginine:       [[6, 6, 6, 7, 6, 7, 7], [[1, 5, 1], [5, 6, 1], [6, 7, 1], [7, 8, 1], [8, 9, 1], [9, 10, 2], [9, 11, 1]]],
        histidine:      [[6, 6, 6, 7, 6, 7], [[1, 5, 1], [5, 6, 1], [6, 7, 2], [7, 8, 1], [8, 9, 1], [9, 10, 2], [10, 6, 1]]],
        phenylalanine:  [[6, 6, 6, 6, 6, 6, 6], [[1, 5, 1], [5, 6, 1], [6, 7, 2], [7, 8, 1], [8, 9, 2], [9, 10, 1], [10, 11, 2], [11, 6, 1]]],
        tyrosine:       [[6, 6, 6, 6, 6, 6, 6, 8], [[1, 5, 1], [5, 6, 1], [6, 7, 2], [7, 8, 1], [8, 9, 2], [9, 10, 1], [10, 11, 2], [11, 6, 1], [9, 12, 1]]],
        tryptophan:     [[6, 6, 6, 7, 6, 6, 6, 6, 6, 6], [[1, 5, 1], [5, 6, 1], [6, 7, 2], [7, 8, 1], [8, 9, 1], [9, 10, 2], [10, 6, 1], [10, 11, 1], [11, 12, 2], [12, 13, 1], [13, 14, 2], [14, 9, 1]]],
        proline:        [[6, 6, 6], [[1, 5, 1], [5, 6, 1], [6, 7, 1], [7, 0, 1]]]
      };
      const entry = specs[key];
      if (!entry) return null;
      const atoms = [7, 6, 6, 8, 8, ...entry[0]];
      const bonds = [[0, 1, 1], [1, 2, 1], [2, 3, 2], [2, 4, 1], ...entry[1].map(b => [...b])];
      const used = new Array(atoms.length).fill(0);
      bonds.forEach(([u, v, o]) => { used[u] += o; used[v] += o; });
      const heavyN = atoms.length;
      for (let i = 0; i < heavyN; i++) {
        const cap = typicalValence(atoms[i]);
        const need = Math.max(0, cap - used[i]);
        for (let k = 0; k < need; k++) {
          const hIdx = atoms.length;
          atoms.push(1);
          bonds.push([i, hIdx, 1]);
        }
      }
      return { atoms, bonds };
    }

    function buildMolecularGraph(key) {
      const specs = {
        glyoxal: [[6,6,8,8], [[0,1,1],[0,2,2],[1,3,2]]],
        propanedinitrile: [[7,6,6,6,7], [[0,1,3],[1,2,1],[2,3,1],[3,4,3]]],
        butanedinitrile: [[7,6,6,6,6,7], [[0,1,3],[1,2,1],[2,3,1],[3,4,1],[4,5,3]]],
        thiamine: [[6,7,6,7,6,6,7,6,6,7,6,16,6,6,6,6,6,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[2,6,1],[4,7,1],[5,8,1],[8,9,1],[9,10,2],[10,11,1],[11,12,1],[12,13,2],[13,9,1],[13,14,1],[12,15,1],[15,16,1],[16,17,1]]],
        "formic acid": [[6,8,8], [[0,1,2],[0,2,1]]],
        caffeine: [[7,6,7,6,6,6,7,6,7,8,8,6,6,6], [[0,1,1],[1,2,1],[2,3,1],[3,4,2],[4,5,1],[5,0,1],[4,6,1],[6,7,1],[7,8,2],[8,3,1],[1,9,2],[5,10,2],[0,11,1],[2,12,1],[6,13,1]]],
        naphthalene: [[6,6,6,6,6,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[4,6,1],[6,7,2],[7,8,1],[8,9,2],[9,3,1]]],
        anthracene: [[6,6,6,6,6,6,6,6,6,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[4,6,1],[6,7,2],[7,8,1],[8,9,2],[9,3,1],[8,10,1],[10,11,2],[11,12,1],[12,13,2],[13,7,1]]],
        furan: [[6,6,6,6,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,0,1]]],
        tetrahydrofuran: [[6,6,6,6,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,0,1]]],
        thf: [[6,6,6,6,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,0,1]]],
        thiophene: [[6,6,6,6,16], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,0,1]]],
        pyrrole: [[6,6,6,6,7], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,0,1]]],
        imidazole: [[6,6,7,6,7], [[0,1,2],[1,2,1],[2,3,1],[3,4,2],[4,0,1]]],
        pyrimidine: [[6,7,6,7,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1]]],
        indole: [[6,6,7,6,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,1],[3,4,2],[4,0,1],[4,5,1],[5,6,2],[6,7,1],[7,8,2],[8,3,1]]],
        quinoline: [[6,6,6,7,6,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[4,6,1],[6,7,2],[7,8,1],[8,9,2],[9,5,1]]],
        purine: [[7,6,7,6,6,6,7,6,7], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[6,7,2],[7,8,1],[8,4,1]]],
        adenine: [[7,6,7,6,6,6,7,6,7,7], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[6,7,2],[7,8,1],[8,4,1],[5,9,1]]],
        guanine: [[7,6,7,6,6,6,7,6,7,8,7], [[0,1,1],[1,2,2],[2,3,1],[3,4,2],[4,5,1],[5,0,1],[3,6,1],[6,7,2],[7,8,1],[8,4,1],[5,9,2],[1,10,1]]],
        cytosine: [[7,6,7,6,6,6,8,7], [[0,1,1],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[1,6,2],[3,7,1]]],
        thymine: [[7,6,7,6,6,6,8,8,6], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,2],[5,0,1],[1,6,2],[3,7,2],[4,8,1]]],
        uracil: [[7,6,7,6,6,6,8,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,2],[5,0,1],[1,6,2],[3,7,2]]],
        dopamine: [[6,6,6,6,6,6,8,8,6,6,7], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[2,6,1],[3,7,1],[0,8,1],[8,9,1],[9,10,1]]],
        norepinephrine: [[6,6,6,6,6,6,8,8,6,6,7,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[2,6,1],[3,7,1],[0,8,1],[8,9,1],[9,10,1],[8,11,1]]],
        adrenaline: [[6,6,6,6,6,6,8,8,6,6,7,8,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[2,6,1],[3,7,1],[0,8,1],[8,9,1],[9,10,1],[8,11,1],[10,12,1]]],
        epinephrine: [[6,6,6,6,6,6,8,8,6,6,7,8,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[2,6,1],[3,7,1],[0,8,1],[8,9,1],[9,10,1],[8,11,1],[10,12,1]]],
        serotonin: [[6,6,7,6,6,6,6,6,6,8,6,6,7], [[0,1,2],[1,2,1],[2,3,1],[3,4,2],[4,0,1],[4,5,1],[5,6,2],[6,7,1],[7,8,2],[8,3,1],[6,9,1],[0,10,1],[10,11,1],[11,12,1]]],
        histamine: [[6,6,7,6,7,6,6,7], [[0,1,2],[1,2,1],[2,3,1],[3,4,2],[4,0,1],[0,5,1],[5,6,1],[6,7,1]]],
        ibuprofen: [[6,6,6,6,6,6,6,6,6,6,6,6,6,8,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[6,7,1],[6,8,1],[8,13,2],[8,14,1],[3,9,1],[9,10,1],[10,11,1],[10,12,1]]],
        paracetamol: [[6,6,6,6,6,6,8,7,6,8,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[0,7,1],[7,8,1],[8,9,2],[8,10,1]]],
        acetaminophen: [[6,6,6,6,6,6,8,7,6,8,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[0,7,1],[7,8,1],[8,9,2],[8,10,1]]],
        nicotine: [[6,7,6,6,6,6,6,6,6,7,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[2,6,1],[6,7,1],[7,8,1],[8,9,1],[9,6,1],[9,10,1]]],
        vanillin: [[6,6,6,6,6,6,6,8,8,8,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[6,7,2],[3,8,1],[2,9,1],[9,10,1]]],
        catechol: [[6,6,6,6,6,6,8,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[1,7,1]]],
        hydroquinone: [[6,6,6,6,6,6,8,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[3,7,1]]],
        niacin: [[6,7,6,6,6,6,6,8,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[2,6,1],[6,7,2],[6,8,1]]],
        "nicotinic acid": [[6,7,6,6,6,6,6,8,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[2,6,1],[6,7,2],[6,8,1]]],
        "phthalic acid": [[6,6,6,6,6,6,6,8,8,6,8,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[6,7,2],[6,8,1],[1,9,1],[9,10,2],[9,11,1]]],
        "terephthalic acid": [[6,6,6,6,6,6,6,8,8,6,8,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[6,7,2],[6,8,1],[3,9,1],[9,10,2],[9,11,1]]],
        melamine: [[6,7,6,7,6,7,7,7,7], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[2,7,1],[4,8,1]]],
        thiourea: [[6,16,7,7], [[0,1,2],[0,2,1],[0,3,1]]],
        guanidine: [[6,7,7,7], [[0,1,2],[0,2,1],[0,3,1]]],
        caprolactam: [[6,7,6,6,6,6,6,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,6,1],[6,0,1],[0,7,2]]],
        "bisphenol a": [[6,6,6,6,6,6,8,6,6,6,6,6,6,6,6,6,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[0,7,1],[7,8,1],[7,9,1],[7,10,1],[10,11,2],[11,12,1],[12,13,2],[13,14,1],[14,15,2],[15,10,1],[13,16,1]]],
        camphor: [[6,6,6,6,6,6,6,6,6,6,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1],[0,6,1],[6,3,1],[6,7,1],[6,8,1],[0,9,1],[1,10,2]]],
        cinnamaldehyde: [[6,6,6,6,6,6,6,6,6,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[6,7,2],[7,8,1],[8,9,2]]],
        limonene: [[6,6,6,6,6,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1],[0,6,1],[3,7,1],[7,8,2],[7,9,1]]],
        acrylonitrile: [[6,6,6,7], [[0,1,2],[1,2,1],[2,3,3]]],
        acrylamide: [[6,6,6,8,7], [[0,1,2],[1,2,1],[2,3,2],[2,4,1]]],
        "ethylene oxide": [[6,6,8], [[0,1,1],[1,2,1],[2,0,1]]],
        oxirane: [[6,6,8], [[0,1,1],[1,2,1],[2,0,1]]],
        epichlorohydrin: [[6,6,8,6,17], [[0,1,1],[1,2,1],[2,0,1],[0,3,1],[3,4,1]]],
        cyclohexanol: [[6,6,6,6,6,6,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1],[0,6,1]]],
        cyclohexanone: [[6,6,6,6,6,6,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1],[0,6,2]]],
        morpholine: [[6,6,8,6,6,7], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1]]],
        piperidine: [[6,6,6,6,6,7], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1]]],
        piperazine: [[6,6,7,6,6,7], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1]]],
        pyrrolidine: [[6,6,6,6,7], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,0,1]]],
        "1,4-dioxane": [[6,6,8,6,6,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1]]],
        dioxane: [[6,6,8,6,6,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1]]],
        creatine: [[7,6,7,7,6,6,6,8,8], [[0,1,2],[1,2,1],[1,3,1],[3,4,1],[3,5,1],[5,6,1],[6,7,2],[6,8,1]]],
        creatinine: [[7,6,7,6,6,7,6,8], [[0,1,2],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,1,1],[2,6,1],[4,7,2]]],
        ribose: [[6,6,6,6,8,6,8,8,8,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,0,1],[3,5,1],[0,6,1],[1,7,1],[2,8,1],[5,9,1]]],
        deoxyribose: [[6,6,6,6,8,6,8,8,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,0,1],[3,5,1],[0,6,1],[2,7,1],[5,8,1]]],
        benzophenone: [[6,6,6,6,6,6,6,8,6,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[6,7,2],[6,8,1],[8,9,2],[9,10,1],[10,11,2],[11,12,1],[12,13,2],[13,8,1]]],
        lidocaine: [[6,6,6,6,6,6,6,6,7,6,8,6,7,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[1,6,1],[5,7,1],[0,8,1],[8,9,1],[9,10,2],[9,11,1],[11,12,1],[12,13,1],[13,14,1],[12,15,1],[15,16,1]]],
        procaine: [[6,6,6,6,6,6,7,6,8,8,6,6,7,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[0,7,1],[7,8,2],[7,9,1],[9,10,1],[10,11,1],[11,12,1],[12,13,1],[13,14,1],[12,15,1],[15,16,1]]],
        benzocaine: [[6,6,6,6,6,6,7,6,8,8,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[0,7,1],[7,8,2],[7,9,1],[9,10,1],[10,11,1]]],
        metformin: [[6,6,7,6,7,7,6,7,7], [[0,2,1],[1,2,1],[2,3,1],[3,4,2],[3,5,1],[5,6,1],[6,7,2],[6,8,1]]],
        warfarin: [[6,6,6,6,6,6,8,6,8,6,6,8,6,6,6,8,6,6,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[5,6,1],[6,7,1],[7,8,2],[7,9,1],[9,10,2],[10,4,1],[10,11,1],[9,12,1],[12,13,1],[13,14,1],[14,15,2],[14,16,1],[12,17,1],[17,18,2],[18,19,1],[19,20,2],[20,21,1],[21,22,2],[22,17,1]]],
        resveratrol: [[6,6,6,6,6,6,8,8,6,6,6,6,6,6,6,6,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[2,6,1],[4,7,1],[0,8,1],[8,9,2],[9,10,1],[10,11,2],[11,12,1],[12,13,2],[13,14,1],[14,15,2],[15,10,1],[13,16,1]]],
        quercetin: [[6,6,6,6,6,6,8,8,8,6,6,6,8,8,6,6,6,6,6,6,8,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[1,6,1],[3,7,1],[4,8,1],[8,9,1],[9,10,2],[10,11,1],[11,5,1],[11,12,2],[10,13,1],[9,14,1],[14,15,2],[15,16,1],[16,17,2],[17,18,1],[18,19,2],[19,14,1],[16,20,1],[17,21,1]]],
        camphorquinone: [[6,6,6,6,6,6,6,6,6,6,8,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1],[0,6,1],[6,3,1],[6,7,1],[6,8,1],[0,9,1],[1,10,2],[2,11,2]]],
        curcumin: [[6,6,6,6,6,6,8,8,6,6,6,6,8,6,6,8,6,6,6,6,6,6,6,6,8,8,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[2,7,1],[7,8,1],[0,9,1],[9,10,2],[10,11,1],[11,12,2],[11,13,1],[13,14,1],[14,15,2],[14,16,1],[16,17,2],[17,18,1],[18,19,2],[19,20,1],[20,21,2],[21,22,1],[22,23,2],[23,18,1],[21,24,1],[20,25,1],[25,26,1]]],
        capsaicin: [[6,6,6,6,6,6,8,8,6,6,7,6,8,6,6,6,6,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[2,7,1],[7,8,1],[0,9,1],[9,10,1],[10,11,1],[11,12,2],[11,13,1],[13,14,1],[14,15,1],[15,16,1],[16,17,1],[17,18,2],[18,19,1],[19,20,1],[19,21,1]]],
        piperine: [[6,6,6,6,6,6,8,6,8,6,6,6,6,6,8,7,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[3,6,1],[6,7,1],[7,8,1],[8,4,1],[0,9,1],[9,10,2],[10,11,1],[11,12,2],[12,13,1],[13,14,2],[13,15,1],[15,16,1],[16,17,1],[17,18,1],[18,19,1],[19,20,1],[20,15,1]]],
        retinol: [[6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8], [[0,1,2],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1],[5,6,1],[5,7,1],[1,8,1],[0,9,1],[9,10,2],[10,11,1],[11,12,1],[11,13,2],[13,14,1],[14,15,2],[15,16,1],[16,17,1],[16,18,2],[18,19,1],[19,20,1]]],
        testosterone: [[6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,6,6,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,2],[4,5,1],[5,0,1],[4,6,1],[6,7,1],[7,8,1],[8,9,1],[9,5,1],[8,10,1],[10,11,1],[11,12,1],[12,13,1],[13,9,1],[13,14,1],[14,15,1],[15,16,1],[16,12,1],[2,17,2],[12,18,1],[5,19,1],[16,20,1]]],
        estradiol: [[6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,6,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[4,6,1],[6,7,1],[7,8,1],[8,9,1],[9,5,1],[8,10,1],[10,11,1],[11,12,1],[12,13,1],[13,9,1],[13,14,1],[14,15,1],[15,16,1],[16,12,1],[2,17,1],[12,18,1],[16,19,1]]],
        progesterone: [[6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,6,6,6,8,6], [[0,1,1],[1,2,1],[2,3,1],[3,4,2],[4,5,1],[5,0,1],[4,6,1],[6,7,1],[7,8,1],[8,9,1],[9,5,1],[8,10,1],[10,11,1],[11,12,1],[12,13,1],[13,9,1],[13,14,1],[14,15,1],[15,16,1],[16,12,1],[2,17,2],[12,18,1],[5,19,1],[16,20,1],[20,21,2],[20,22,1]]],
        cortisol: [[6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,6,6,6,8,6,8,8,8], [[0,1,1],[1,2,1],[2,3,1],[3,4,2],[4,5,1],[5,0,1],[4,6,1],[6,7,1],[7,8,1],[8,9,1],[9,5,1],[8,10,1],[10,11,1],[11,12,1],[12,13,1],[13,9,1],[13,14,1],[14,15,1],[15,16,1],[16,12,1],[2,17,2],[12,18,1],[5,19,1],[16,20,1],[20,21,2],[20,22,1],[10,23,1],[16,24,1],[22,25,1]]],
        morphine: [[6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,8,8,6,7,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[6,7,1],[7,8,1],[8,9,1],[9,5,1],[9,10,1],[10,15,1],[15,4,1],[10,11,1],[11,12,1],[12,13,2],[13,8,1],[9,14,1],[14,18,1],[18,19,1],[19,7,1],[19,20,1],[3,16,1],[11,17,1]]],
        codeine: [[6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,8,8,6,7,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[0,6,1],[6,7,1],[7,8,1],[8,9,1],[9,5,1],[9,10,1],[10,15,1],[15,4,1],[10,11,1],[11,12,1],[12,13,2],[13,8,1],[9,14,1],[14,18,1],[18,19,1],[19,7,1],[19,20,1],[3,16,1],[11,17,1],[16,21,1]]],
        quinine: [[6,6,6,7,6,6,6,6,6,6,8,6,6,8,6,7,6,6,6,6,6,6,6,6], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[4,6,1],[6,7,2],[7,8,1],[8,9,2],[9,5,1],[7,10,1],[10,11,1],[0,12,1],[12,13,1],[12,14,1],[14,15,1],[14,16,1],[16,17,1],[15,18,1],[18,19,1],[19,17,1],[15,20,1],[20,21,1],[21,17,1],[16,22,1],[22,23,2]]],
        riboflavin: [[6,6,6,6,6,6,7,6,6,7,6,7,6,7,6,6,8,8,6,6,6,6,6,8,8,8,8], [[0,1,2],[1,2,1],[2,3,2],[3,4,1],[4,5,2],[5,0,1],[1,14,1],[2,15,1],[5,6,1],[6,7,2],[7,8,1],[8,9,1],[9,4,1],[7,10,1],[10,16,2],[10,11,1],[11,12,1],[12,17,2],[12,13,1],[13,8,2],[9,18,1],[18,19,1],[19,20,1],[20,21,1],[21,22,1],[19,23,1],[20,24,1],[21,25,1],[22,26,1]]],
        "beta-carotene": [Array(40).fill(6), [[0,1,2],[1,2,1],[2,3,1],[3,4,1],[4,5,1],[5,0,1],[5,6,1],[5,7,1],[1,8,1],[0,9,1],[9,10,2],[10,11,1],[11,12,2],[12,13,1],[13,14,2],[14,15,1],[15,16,2],[16,17,1],[17,18,2],[18,19,1],[19,20,2],[20,21,1],[21,22,2],[22,23,1],[23,24,2],[24,25,1],[25,26,2],[26,31,1],[11,27,1],[15,28,1],[20,29,1],[24,30,1],[31,32,2],[32,33,1],[33,34,1],[34,35,1],[35,36,1],[36,31,1],[36,37,1],[36,38,1],[32,39,1]]],
        lycopene: [Array(40).fill(6), [[0,1,2],[1,2,1],[2,3,1],[3,4,1],[4,5,2],[5,6,1],[6,7,2],[7,8,1],[8,9,2],[9,10,1],[10,11,2],[11,12,1],[12,13,2],[13,14,1],[14,15,2],[15,16,1],[16,17,2],[17,18,1],[18,19,2],[19,20,1],[20,21,2],[21,22,1],[22,23,2],[23,24,1],[24,25,2],[25,26,1],[26,27,1],[27,28,1],[28,29,2],[0,30,1],[0,31,1],[4,32,1],[8,33,1],[12,34,1],[17,35,1],[21,36,1],[25,37,1],[29,38,1],[29,39,1]]]
      };
      const entry = specs[key];
      if (!entry) return null;
      const atoms = [...entry[0]];
      const bonds = entry[1].map(b => [...b]);
      const used = new Array(atoms.length).fill(0);
      bonds.forEach(([u, v, o]) => { used[u] += o; used[v] += o; });
      const heavyN = atoms.length;
      for (let i = 0; i < heavyN; i++) {
        const cap = typicalValence(atoms[i]);
        const need = Math.max(0, cap - used[i]);
        for (let k = 0; k < need; k++) { bonds.push([i, atoms.length, 1]); atoms.push(1); }
      }
      return { atoms, bonds };
    }

    function buildEsterGraph(acidC, alcC) {
      const atoms = [], bonds = [];
      for (let i = 0; i < acidC - 1; i++) {
        atoms.push(6);
        if (i > 0) bonds.push([i - 1, i, 1]);
      }
      const cCarb = atoms.length; atoms.push(6);
      if (acidC > 1) bonds.push([acidC - 2, cCarb, 1]);
      const oDbl = atoms.length; atoms.push(8); bonds.push([cCarb, oDbl, 2]);
      const oBridge = atoms.length; atoms.push(8); bonds.push([cCarb, oBridge, 1]);
      const alcIdx = [];
      for (let i = 0; i < alcC; i++) {
        const idx = atoms.length; atoms.push(6); alcIdx.push(idx);
        bonds.push([i === 0 ? oBridge : alcIdx[i - 1], idx, 1]);
      }
      const attachH = (cIdx, cnt) => {
        for (let k = 0; k < cnt; k++) { const h = atoms.length; atoms.push(1); bonds.push([cIdx, h, 1]); }
      };
      if (acidC === 1) attachH(cCarb, 1);
      else for (let i = 0; i < acidC - 1; i++) attachH(i, i === 0 ? 3 : 2);
      alcIdx.forEach((cIdx, i) => attachH(cIdx, alcC === 1 ? 3 : (i === alcIdx.length - 1 ? 3 : 2)));
      return { atoms, bonds };
    }

    function buildAliphaticGraph(opts) {
      const { baseC, dblBonds, trpBonds, alkylBranches, halogenBranches, funcLocant, multiLocant, isAcid, isAlcohol, isAldehyde, isKetone, isAmine } = opts;
      const atoms = [], bonds = [], used = {};
      const addAtom = z => { const i = atoms.length; atoms.push(z); used[i] = 0; return i; };
      const addBond = (u, v, ord) => { bonds.push([u, v, ord]); used[u] = (used[u] || 0) + ord; used[v] = (used[v] || 0) + ord; };

      const backbone = [];
      const mLoc = multiLocant ?? funcLocant;
      const multiStart = (mLoc && mLoc >= 1 && mLoc < baseC) ? mLoc - 1 : 0;
      for (let i = 0; i < baseC; i++) {
        const c = addAtom(6);
        backbone.push(c);
        if (i > 0) {
          const isM = (i - 1 === multiStart);
          const ord = (isM && dblBonds === 1) ? 2 : ((isM && trpBonds === 1) ? 3 : 1);
          addBond(backbone[i - 1], c, ord);
        }
      }
      const targetCarbon = (loc, fallback) => {
        if (loc && loc >= 1 && loc <= backbone.length) {
          const cand = backbone[loc - 1];
          if ((4 - (used[cand] || 0)) >= 1) return cand;
        }
        return fallback;
      };
      if (isAcid && backbone.length) {
        const cT = backbone[backbone.length - 1];
        const o1 = addAtom(8), o2 = addAtom(8), h = addAtom(1);
        addBond(cT, o1, 2); addBond(cT, o2, 1); addBond(o2, h, 1);
      } else if (isAldehyde && backbone.length) {
        const o = addAtom(8); addBond(backbone[backbone.length - 1], o, 2);
      } else if (isKetone && backbone.length) {
        const cand = (funcLocant && funcLocant >= 1 && funcLocant <= backbone.length && (4 - (used[backbone[funcLocant - 1]] || 0)) >= 2)
          ? backbone[funcLocant - 1]
          : (backbone.find(c => (4 - (used[c] || 0)) >= 2 && c !== backbone[0]) ?? backbone[Math.min(1, backbone.length - 1)]);
        if (cand !== undefined) { const o = addAtom(8); addBond(cand, o, 2); }
      } else if (isAlcohol && backbone.length) {
        const t = targetCarbon(funcLocant, backbone[backbone.length - 1]);
        if (t !== undefined) { const o = addAtom(8), h = addAtom(1); addBond(t, o, 1); addBond(o, h, 1); }
      } else if (isAmine && backbone.length) {
        const t = targetCarbon(funcLocant, backbone[backbone.length - 1]);
        if (t !== undefined) { const n = addAtom(7), h1 = addAtom(1), h2 = addAtom(1); addBond(t, n, 1); addBond(n, h1, 1); addBond(n, h2, 1); }
      }
      for (const [bLen, loc] of alkylBranches) {
        const fb = backbone.find(c => (4 - (used[c] || 0)) >= 1 && c !== backbone[0]) ?? backbone.find(c => (4 - (used[c] || 0)) >= 1);
        const host = targetCarbon(loc, fb);
        if (host !== undefined) {
          let prev = host;
          for (let k = 0; k < bLen; k++) { const bc = addAtom(6); addBond(prev, bc, 1); prev = bc; }
        }
      }
      halogenBranches.forEach(([hz, loc], idx) => {
        const start = backbone.length ? idx % backbone.length : 0;
        const rotated = backbone.slice(start).concat(backbone.slice(0, start));
        const fb = rotated.find(c => (4 - (used[c] || 0)) >= 1);
        const host = targetCarbon(loc, fb);
        if (host !== undefined) { const ha = addAtom(hz); addBond(host, ha, 1); }
      });
      const carbons = atoms.map((z, i) => z === 6 ? i : -1).filter(i => i >= 0);
      for (const c of carbons) {
        const rem = Math.max(0, 4 - (used[c] || 0));
        for (let k = 0; k < rem; k++) { const h = addAtom(1); addBond(c, h, 1); }
      }
      return { atoms, bonds };
    }

    function parseIUPAC(raw) {
      const trimmed = normalizeIUPACInput(raw);
      if (!trimmed || !/[a-z]/.test(trimmed)) return null;

      // 1. Pure element name
      const elMatch = elements.find(e => e.name.toLowerCase() === trimmed);
      if (elMatch) {
        return materializeSpecies({
          id: `el_${elMatch.sym}`, formula: elMatch.sym, name: elMatch.name, sub: "",
          aliases: [trimmed], elementCounts: { [elMatch.z]: 1 }
        });
      }

      // 2. Inorganic acids
      if (trimmed.endsWith(" acid")) {
        const acidTable = {
          "hydrofluoric acid": ["HF", { 1: 1, 9: 1 }],
          "hydrochloric acid": ["HCl", { 1: 1, 17: 1 }],
          "hydrobromic acid": ["HBr", { 1: 1, 35: 1 }],
          "hydroiodic acid": ["HI", { 1: 1, 53: 1 }],
          "hydrocyanic acid": ["HCN", { 1: 1, 6: 1, 7: 1 }],
          "hydrosulfuric acid": ["H₂S", { 1: 2, 16: 1 }],
          "hypochlorous acid": ["HClO", { 1: 1, 17: 1, 8: 1 }],
          "chlorous acid": ["HClO₂", { 1: 1, 17: 1, 8: 2 }],
          "chloric acid": ["HClO₃", { 1: 1, 17: 1, 8: 3 }],
          "perchloric acid": ["HClO₄", { 1: 1, 17: 1, 8: 4 }],
          "nitrous acid": ["HNO₂", { 1: 1, 7: 1, 8: 2 }],
          "nitric acid": ["HNO₃", { 1: 1, 7: 1, 8: 3 }],
          "sulfurous acid": ["H₂SO₃", { 1: 2, 16: 1, 8: 3 }],
          "sulfuric acid": ["H₂SO₄", { 1: 2, 16: 1, 8: 4 }],
          "phosphorous acid": ["H₃PO₃", { 1: 3, 15: 1, 8: 3 }],
          "phosphoric acid": ["H₃PO₄", { 1: 3, 15: 1, 8: 4 }],
          "carbonic acid": ["H₂CO₃", { 1: 2, 6: 1, 8: 3 }],
          "boric acid": ["H₃BO₃", { 1: 3, 5: 1, 8: 3 }],
          "chromic acid": ["H₂CrO₄", { 1: 2, 24: 1, 8: 4 }],
          "dichromic acid": ["H₂Cr₂O₇", { 1: 2, 24: 2, 8: 7 }],
          "permanganic acid": ["HMnO₄", { 1: 1, 25: 1, 8: 4 }],
          "oxalic acid": ["H₂C₂O₄", { 1: 2, 6: 2, 8: 4 }],
          "ethanedioic acid": ["H₂C₂O₄", { 1: 2, 6: 2, 8: 4 }]
        };
        if (acidTable[trimmed]) {
          const [f, c] = acidTable[trimmed];
          const title = raw.trim().replace(/\b\w/g, m => m.toUpperCase());
          return materializeSpecies({ id: `iupac_${f}`, formula: f, name: title, sub: "", aliases: [trimmed], elementCounts: c });
        }
      }

      // 3. Inorganic salts & binary covalent
      if (trimmed === "iron(ii,iii) oxide" || trimmed === "iron(ii,iii)oxide") {
        return materializeSpecies({ id: "iupac_Fe3O4", formula: "Fe₃O₄", name: "Iron(II,III) Oxide", sub: "Magnetite", aliases: [trimmed], elementCounts: { 26: 3, 8: 4 } });
      }
      let norm = trimmed.replace(/\s+\(/g, "(")
        .replace(/ dihydrogen /g, " dihydrogen_")
        .replace(/ hydrogen /g, " hydrogen_");
      const words = norm.split(/\s+/).filter(Boolean);
      if (words.length === 2) {
        const prefixes = [["deca", 10], ["dec", 10], ["nona", 9], ["non", 9], ["octa", 8], ["oct", 8], ["hepta", 7], ["hept", 7], ["hexa", 6], ["hex", 6], ["penta", 5], ["pent", 5], ["tetra", 4], ["tet", 4], ["tri", 3], ["di", 2], ["mono", 1], ["mon", 1]];
        const stripP = w => {
          for (const [p, n] of prefixes) if (w.startsWith(p) && w.length > p.length + 2) return [n, w.slice(p.length)];
          return [null, w];
        };
        let catWord = words[0], expOx = null;
        for (const [rom, val] of [["(viii)", 8], ["(vii)", 7], ["(vi)", 6], ["(iv)", 4], ["(v)", 5], ["(iii)", 3], ["(ii)", 2], ["(i)", 1]]) {
          if (catWord.endsWith(rom)) { expOx = val; catWord = catWord.slice(0, -rom.length); break; }
        }
        const triv = { ferrous: [26, 2], ferric: [26, 3], cuprous: [29, 1], cupric: [29, 2], stannous: [50, 2], stannic: [50, 4], plumbous: [82, 2], plumbic: [82, 4] };
        const [catMult, catBase] = stripP(catWord);
        const wholeAn = new Set(["dichromate", "disulfate", "dihydrogen_phosphate", "diphosphate"]);
        const [anMult, anBase] = wholeAn.has(words[1]) ? [null, words[1]] : stripP(words[1]);

        let catCounts = null, catDefOx = 1;
        if (catBase === "ammonium") { catCounts = { 7: 1, 1: 4 }; catDefOx = 1; }
        else if (catBase === "hydronium") { catCounts = { 1: 3, 8: 1 }; catDefOx = 1; }
        else if (triv[catBase]) { const [z, ox] = triv[catBase]; catCounts = { [z]: 1 }; catDefOx = ox; }
        else {
          const el = elements.find(e => e.name.toLowerCase() === catBase);
          if (el) { catCounts = { [el.z]: 1 }; catDefOx = Math.max(1, el.val || 1); }
        }
        const anions = {
          oxide: [{ 8: 1 }, 2], peroxide: [{ 8: 2 }, 2], fluoride: [{ 9: 1 }, 1], chloride: [{ 17: 1 }, 1],
          bromide: [{ 35: 1 }, 1], iodide: [{ 53: 1 }, 1], hydride: [{ 1: 1 }, 1], sulfide: [{ 16: 1 }, 2],
          nitride: [{ 7: 1 }, 3], phosphide: [{ 15: 1 }, 3], carbide: [{ 6: 1 }, 4], hydroxide: [{ 8: 1, 1: 1 }, 1],
          cyanide: [{ 6: 1, 7: 1 }, 1], nitrate: [{ 7: 1, 8: 3 }, 1], nitrite: [{ 7: 1, 8: 2 }, 1],
          sulfate: [{ 16: 1, 8: 4 }, 2], sulfite: [{ 16: 1, 8: 3 }, 2], hydrogen_sulfate: [{ 1: 1, 16: 1, 8: 4 }, 1],
          bisulfate: [{ 1: 1, 16: 1, 8: 4 }, 1], carbonate: [{ 6: 1, 8: 3 }, 2],
          hydrogen_carbonate: [{ 1: 1, 6: 1, 8: 3 }, 1], bicarbonate: [{ 1: 1, 6: 1, 8: 3 }, 1],
          phosphate: [{ 15: 1, 8: 4 }, 3], hydrogen_phosphate: [{ 1: 1, 15: 1, 8: 4 }, 2],
          dihydrogen_phosphate: [{ 1: 2, 15: 1, 8: 4 }, 1], permanganate: [{ 25: 1, 8: 4 }, 1],
          chromate: [{ 24: 1, 8: 4 }, 2], dichromate: [{ 24: 2, 8: 7 }, 2], oxalate: [{ 6: 2, 8: 4 }, 2],
          acetate: [{ 6: 2, 1: 3, 8: 2 }, 1], ethanoate: [{ 6: 2, 1: 3, 8: 2 }, 1]
        };
        if (catCounts && anions[anBase]) {
          const [anCounts, anCharge] = anions[anBase];
          let cCount, aCount;
          if (anMult !== null) {
            cCount = (catMult === null && anCharge === 2 && anMult * anCharge > 8) ? anCharge : (catMult ?? 1);
            aCount = anMult;
          } else {
            const ox = expOx ?? catDefOx;
            const g = gcd(ox, anCharge);
            cCount = anCharge / g; aCount = ox / g;
          }
          const counts = {};
          for (const [z, cnt] of Object.entries(catCounts)) counts[z] = (counts[z] || 0) + cnt * cCount;
          for (const [z, cnt] of Object.entries(anCounts)) counts[z] = (counts[z] || 0) + cnt * aCount;
          const pretty = formatFormula(counts, byZ);
          const title = raw.trim().replace(/\b\w/g, m => m.toUpperCase());
          return materializeSpecies({ id: `iupac_${pretty}`, formula: pretty, name: title, sub: "", aliases: [trimmed], elementCounts: counts });
        }
      }

      // 4. Organic Esters
      if (words.length === 2 && (words[1].endsWith("oate") || words[1].endsWith("ate"))) {
        const alkylMap = { methyl: 1, ethyl: 2, propyl: 3, isopropyl: 3, butyl: 4, isobutyl: 4, "tert-butyl": 4, pentyl: 5, hexyl: 6, heptyl: 7, octyl: 8 };
        const alcC = alkylMap[words[0]];
        if (alcC) {
          const trivEst = { formate: 1, acetate: 2, propionate: 3, butyrate: 4, valerate: 5, caproate: 6 };
          let acidC = trivEst[words[1]];
          if (!acidC && words[1].endsWith("oate")) {
            let stem = words[1].slice(0, -4);
            if (stem.endsWith("an")) stem = stem.slice(0, -2);
            const roots = { meth: 1, eth: 2, prop: 3, but: 4, pent: 5, hex: 6, hept: 7, oct: 8, non: 9, dec: 10, undec: 11, dodec: 12 };
            acidC = roots[stem];
          }
          if (acidC) {
            const totalC = acidC + alcC, totalH = 2 * totalC;
            const counts = { 6: totalC, 1: totalH, 8: 2 };
            const pretty = formatFormula(counts, byZ);
            const title = raw.trim().replace(/\b\w/g, m => m.toUpperCase());
            return materializeSpecies({
              id: `iupac_ester_${acidC}_${alcC}`, formula: pretty, name: title, sub: "", aliases: [trimmed],
              elementCounts: counts, _graph: buildEsterGraph(acidC, alcC)
            });
          }
          // Substituted esters: e.g. "ethyl 2-methylpropanoate", "methyl 4-chlorobenzoate"
          const acidName = words[1].endsWith("oate")
            ? words[1].slice(0, -4) + "oic acid"
            : words[1].slice(0, -3) + "ic acid";
          const acidSp = parseIUPAC(acidName);
          if (acidSp && acidSp.elementCounts) {
            const counts = Object.assign({}, acidSp.elementCounts);
            counts[6] = (counts[6] || 0) + alcC;
            counts[1] = (counts[1] || 0) + 2 * alcC;
            const pretty = formatFormula(counts, byZ);
            const title = raw.trim().replace(/\b\w/g, m => m.toUpperCase());
            return materializeSpecies({ id: `iupac_${pretty}`, formula: pretty, name: title, sub: "", aliases: [trimmed], elementCounts: counts });
          }
        }
      }

      // 4b. Alkoxyalkanes / Ethers ("methoxyethane", "ethoxybenzene", "1-propoxypropane")
      {
        let es = trimmed.replace(/\b\d+(,\d+)*-/g, "").replace(/[-\s]/g, "");
        const alkoxys = [["methoxy", 1], ["ethoxy", 2], ["propoxy", 3], ["butoxy", 4], ["pentoxy", 5], ["hexoxy", 6]];
        const hit = alkoxys.find(([p]) => es.startsWith(p));
        if (hit) {
          const rest = es.slice(hit[0].length);
          const base = parseIUPAC(rest);
          if (base && base.elementCounts && base.elementCounts[6] && base.elementCounts[1]) {
            const counts = { ...base.elementCounts };
            counts[6] += hit[1];
            counts[1] += 2 * hit[1];
            counts[8] = (counts[8] || 0) + 1;
            const pretty = formatFormula(counts, byZ);
            const title = raw.trim().replace(/\b\w/g, m => m.toUpperCase());
            return materializeSpecies({ id: `iupac_${pretty}`, formula: pretty, name: title, sub: "", aliases: [trimmed], elementCounts: counts });
          }
        }
      }

      // 5. Aromatic IUPAC
      const polyArom = {
        naphthalene: ["C₁₀H₈", { 6: 10, 1: 8 }], anthracene: ["C₁₄H₁₀", { 6: 14, 1: 10 }],
        phenanthrene: ["C₁₄H₁₀", { 6: 14, 1: 10 }], biphenyl: ["C₁₂H₁₀", { 6: 12, 1: 10 }],
        xylene: ["C₈H₁₀", { 6: 8, 1: 10 }], "o-xylene": ["C₈H₁₀", { 6: 8, 1: 10 }],
        "m-xylene": ["C₈H₁₀", { 6: 8, 1: 10 }], "p-xylene": ["C₈H₁₀", { 6: 8, 1: 10 }],
        tetrahydrofuran: ["C₄H₈O", { 6: 4, 1: 8, 8: 1 }], thf: ["C₄H₈O", { 6: 4, 1: 8, 8: 1 }],
        furan: ["C₄H₄O", { 6: 4, 1: 4, 8: 1 }], quinoline: ["C₉H₇N", { 6: 9, 1: 7, 7: 1 }],
        indole: ["C₈H₇N", { 6: 8, 1: 7, 7: 1 }], pyrrole: ["C₄H₅N", { 6: 4, 1: 5, 7: 1 }],
        thiophene: ["C₄H₄S", { 6: 4, 1: 4, 16: 1 }], imidazole: ["C₃H₄N₂", { 6: 3, 1: 4, 7: 2 }],
        pyrimidine: ["C₄H₄N₂", { 6: 4, 1: 4, 7: 2 }], purine: ["C₅H₄N₄", { 6: 5, 1: 4, 7: 4 }]
      };
      if (polyArom[trimmed]) {
        const [f, c] = polyArom[trimmed];
        const title = raw.trim().replace(/\b\w/g, m => m.toUpperCase());
        const sp = { id: `iupac_${f}`, formula: f, name: title, sub: "", aliases: [trimmed], elementCounts: c };
        const mg = buildMolecularGraph(trimmed);
        if (mg) sp._graph = mg;
        return materializeSpecies(sp);
      }
      {
        let s = trimmed.replace(/\b\d+(,\d+)*-/g, "").replace(/-\d+(,\d+)*-/g, "").replace(/[-\s]/g, "");
        const cores = [
          ["benzenecarboxylicacid", { 6: 7, 1: 6, 8: 2 }], ["benzoicacid", { 6: 7, 1: 6, 8: 2 }],
          ["benzaldehyde", { 6: 7, 1: 6, 8: 1 }], ["benzonitrile", { 6: 7, 1: 5, 7: 1 }],
          ["benzamide", { 6: 7, 1: 7, 7: 1, 8: 1 }], ["acetophenone", { 6: 8, 1: 8, 8: 1 }],
          ["pyridine", { 6: 5, 1: 5, 7: 1 }], ["benzene", { 6: 6, 1: 6 }],
          ["toluene", { 6: 7, 1: 8 }], ["phenol", { 6: 6, 1: 6, 8: 1 }],
          ["aniline", { 6: 6, 1: 7, 7: 1 }], ["styrene", { 6: 8, 1: 8 }], ["anisole", { 6: 7, 1: 8, 8: 1 }]
        ];
        const core = cores.find(([suf]) => s.endsWith(suf));
        if (core) {
          let prefix = s.slice(0, -core[0].length);
          const counts = { ...core[1] };
          const mults = [["hexa", 6], ["penta", 5], ["tetra", 4], ["tri", 3], ["di", 2]];
          const subs = [
            ["tertbutyl", m => { counts[6] = (counts[6] || 0) + 4 * m; counts[1] = (counts[1] || 0) + 8 * m; }],
            ["isopropyl", m => { counts[6] = (counts[6] || 0) + 3 * m; counts[1] = (counts[1] || 0) + 6 * m; }],
            ["propyl", m => { counts[6] = (counts[6] || 0) + 3 * m; counts[1] = (counts[1] || 0) + 6 * m; }],
            ["butyl", m => { counts[6] = (counts[6] || 0) + 4 * m; counts[1] = (counts[1] || 0) + 8 * m; }],
            ["methyl", m => { counts[6] = (counts[6] || 0) + m; counts[1] = (counts[1] || 0) + 2 * m; }],
            ["ethyl", m => { counts[6] = (counts[6] || 0) + 2 * m; counts[1] = (counts[1] || 0) + 4 * m; }],
            ["fluoro", m => { counts[9] = (counts[9] || 0) + m; counts[1] = (counts[1] || 0) - m; }],
            ["chloro", m => { counts[17] = (counts[17] || 0) + m; counts[1] = (counts[1] || 0) - m; }],
            ["bromo", m => { counts[35] = (counts[35] || 0) + m; counts[1] = (counts[1] || 0) - m; }],
            ["iodo", m => { counts[53] = (counts[53] || 0) + m; counts[1] = (counts[1] || 0) - m; }],
            ["hydroxy", m => { counts[8] = (counts[8] || 0) + m; }],
            ["amino", m => { counts[7] = (counts[7] || 0) + m; counts[1] = (counts[1] || 0) + m; }],
            ["nitro", m => { counts[7] = (counts[7] || 0) + m; counts[8] = (counts[8] || 0) + 2 * m; counts[1] = (counts[1] || 0) - m; }],
            ["ethoxy", m => { counts[6] = (counts[6] || 0) + 2 * m; counts[1] = (counts[1] || 0) + 4 * m; counts[8] = (counts[8] || 0) + m; }],
            ["methoxy", m => { counts[6] = (counts[6] || 0) + m; counts[1] = (counts[1] || 0) + 2 * m; counts[8] = (counts[8] || 0) + m; }]
          ];
          let ok = true;
          while (prefix.length) {
            let hit = false;
            for (const [sub, apply] of subs) {
              let mult = 1;
              for (const [mp, mv] of mults) {
                if (prefix.startsWith(mp + sub)) { prefix = prefix.slice((mp + sub).length); mult = mv; hit = true; break; }
              }
              if (!hit && prefix.startsWith(sub)) { prefix = prefix.slice(sub.length); hit = true; }
              if (hit) { apply(mult); break; }
            }
            if (!hit) { ok = false; break; }
          }
          if (ok && (counts[1] || 0) >= 0) {
            const pretty = formatFormula(counts, byZ);
            const title = raw.trim().replace(/\b\w/g, m => m.toUpperCase());
            return materializeSpecies({ id: `iupac_${pretty}`, formula: pretty, name: title, sub: "", aliases: [trimmed], elementCounts: counts });
          }
        }
      }

      // 6. Aliphatic Organic IUPAC
      const trivAlip = {
        "propionaldehyde": ["C₃H₆O", {6:3,1:6,8:1}], "butyraldehyde": ["C₄H₈O", {6:4,1:8,8:1}],
        "acrolein": ["C₃H₄O", {6:3,1:4,8:1}], "glyoxal": ["C₂H₂O₂", {6:2,1:2,8:2}],
        "glutaraldehyde": ["C₅H₈O₂", {6:5,1:8,8:2}],
        "butyric acid": ["C₄H₈O₂", {6:4,1:8,8:2}], "valeric acid": ["C₅H₁₀O₂", {6:5,1:10,8:2}],
        "caproic acid": ["C₆H₁₂O₂", {6:6,1:12,8:2}], "lauric acid": ["C₁₂H₂₄O₂", {6:12,1:24,8:2}],
        "myristic acid": ["C₁₄H₂₈O₂", {6:14,1:28,8:2}], "palmitic acid": ["C₁₆H₃₂O₂", {6:16,1:32,8:2}],
        "stearic acid": ["C₁₈H₃₆O₂", {6:18,1:36,8:2}], "oleic acid": ["C₁₈H₃₄O₂", {6:18,1:34,8:2}],
        "linoleic acid": ["C₁₈H₃₂O₂", {6:18,1:32,8:2}], "glutaric acid": ["C₅H₈O₄", {6:5,1:8,8:4}],
        "pimelic acid": ["C₇H₁₂O₄", {6:7,1:12,8:4}], "suberic acid": ["C₈H₁₄O₄", {6:8,1:14,8:4}],
        "azelaic acid": ["C₉H₁₆O₄", {6:9,1:16,8:4}], "sebacic acid": ["C₁₀H₁₈O₄", {6:10,1:18,8:4}],
        "malic acid": ["C₄H₆O₅", {6:4,1:6,8:5}], "pyruvic acid": ["C₃H₄O₃", {6:3,1:4,8:3}],
        "glycolic acid": ["C₂H₄O₃", {6:2,1:4,8:3}], "crotonic acid": ["C₄H₆O₂", {6:4,1:6,8:2}],
        "sorbic acid": ["C₆H₈O₂", {6:6,1:8,8:2}], "allyl chloride": ["C₃H₅Cl", {6:3,1:5,17:1}],
        "dipropylamine": ["C₆H₁₅N", {6:6,1:15,7:1}], "dibutylamine": ["C₈H₁₉N", {6:8,1:19,7:1}],
        "ethanolamine": ["C₂H₇NO", {6:2,1:7,7:1,8:1}], "propionitrile": ["C₃H₅N", {6:3,1:5,7:1}],
        "butyronitrile": ["C₄H₇N", {6:4,1:7,7:1}], "n-methylformamide": ["C₂H₅NO", {6:2,1:5,7:1,8:1}],
        "n,n-dimethylformamide": ["C₃H₇NO", {6:3,1:7,7:1,8:1}], "n,n-dimethylacetamide": ["C₄H₉NO", {6:4,1:9,7:1,8:1}],
        "benzenethiol": ["C₆H₆S", {6:6,1:6,16:1}], "thiophenol": ["C₆H₆S", {6:6,1:6,16:1}],
        "dimethyl sulfide": ["C₂H₆S", {6:2,1:6,16:1}], "diethyl sulfide": ["C₄H₁₀S", {6:4,1:10,16:1}],
        "dimethyl sulfone": ["C₂H₆O₂S", {6:2,1:6,8:2,16:1}], "isoamyl acetate": ["C₇H₁₄O₂", {6:7,1:14,8:2}],
        "methyl salicylate": ["C₈H₈O₃", {6:8,1:8,8:3}], "vinyl acetate": ["C₄H₆O₂", {6:4,1:6,8:2}],
        "methyl acrylate": ["C₄H₆O₂", {6:4,1:6,8:2}], "ethyl acrylate": ["C₅H₈O₂", {6:5,1:8,8:2}],
        "methyl methacrylate": ["C₅H₈O₂", {6:5,1:8,8:2}],
        "dipropyl ether": ["C₆H₁₄O", {6:6,1:14,8:1}], "dibutyl ether": ["C₈H₁₈O", {6:8,1:18,8:1}],
        "propylene oxide": ["C₃H₆O", {6:3,1:6,8:1}], "phenetole": ["C₈H₁₀O", {6:8,1:10,8:1}],
        "diphenyl ether": ["C₁₂H₁₀O", {6:12,1:10,8:1}], "cyclohexanecarboxylic acid": ["C₇H₁₂O₂", {6:7,1:12,8:2}],
        "cyclohexanecarbonitrile": ["C₇H₁₁N", {6:7,1:11,7:1}], "norbornane": ["C₇H₁₂", {6:7,1:12}],
        "adamantane": ["C₁₀H₁₆", {6:10,1:16}], "decalin": ["C₁₀H₁₈", {6:10,1:18}],
        "tetralin": ["C₁₀H₁₂", {6:10,1:12}], "indane": ["C₉H₁₀", {6:9,1:10}], "indene": ["C₉H₈", {6:9,1:8}],
        "alpha-methylstyrene": ["C₉H₁₀", {6:9,1:10}], "mesitylene": ["C₉H₁₂", {6:9,1:12}],
        "cumene": ["C₉H₁₂", {6:9,1:12}], "pyrene": ["C₁₆H₁₀", {6:16,1:10}],
        "fluorene": ["C₁₃H₁₀", {6:13,1:10}], "acenaphthene": ["C₁₂H₁₀", {6:12,1:10}],
        "fluoranthene": ["C₁₆H₁₀", {6:16,1:10}], "resorcinol": ["C₆H₆O₂", {6:6,1:6,8:2}],
        "pyrogallol": ["C₆H₆O₃", {6:6,1:6,8:3}], "o-cresol": ["C₇H₈O", {6:7,1:8,8:1}],
        "m-cresol": ["C₇H₈O", {6:7,1:8,8:1}], "p-cresol": ["C₇H₈O", {6:7,1:8,8:1}],
        "picric acid": ["C₆H₃N₃O₇", {6:6,1:3,7:3,8:7}], "1-naphthol": ["C₁₀H₈O", {6:10,1:8,8:1}],
        "2-naphthol": ["C₁₀H₈O", {6:10,1:8,8:1}], "n-methylaniline": ["C₇H₉N", {6:7,1:9,7:1}],
        "n,n-dimethylaniline": ["C₈H₁₁N", {6:8,1:11,7:1}], "diphenylamine": ["C₁₂H₁₁N", {6:12,1:11,7:1}],
        "acetanilide": ["C₈H₉NO", {6:8,1:9,7:1,8:1}], "benzyl chloride": ["C₇H₇Cl", {6:7,1:7,17:1}],
        "benzyl bromide": ["C₇H₇Br", {6:7,1:7,35:1}], "benzyl alcohol": ["C₇H₈O", {6:7,1:8,8:1}],
        "2-phenylethanol": ["C₈H₁₀O", {6:8,1:10,8:1}], "1-phenylethanol": ["C₈H₁₀O", {6:8,1:10,8:1}],
        "isophthalic acid": ["C₈H₆O₄", {6:8,1:6,8:4}], "gallic acid": ["C₇H₆O₅", {6:7,1:6,8:5}],
        "cinnamic acid": ["C₉H₈O₂", {6:9,1:8,8:2}], "mandelic acid": ["C₈H₈O₃", {6:8,1:8,8:3}],
        "phenylacetic acid": ["C₈H₈O₂", {6:8,1:8,8:2}], "syringaldehyde": ["C₉H₁₀O₄", {6:9,1:10,8:4}],
        "isonicotinic acid": ["C₆H₅NO₂", {6:6,1:5,7:1,8:2}], "pyrazine": ["C₄H₄N₂", {6:4,1:4,7:2}],
        "pyridazine": ["C₄H₄N₂", {6:4,1:4,7:2}], "1,3,5-triazine": ["C₃H₃N₃", {6:3,1:3,7:3}],
        "2-methylfuran": ["C₅H₆O", {6:5,1:6,8:1}], "furfural": ["C₅H₄O₂", {6:5,1:4,8:2}],
        "furfuryl alcohol": ["C₅H₆O₂", {6:5,1:6,8:2}], "pyrazole": ["C₃H₄N₂", {6:3,1:4,7:2}],
        "oxazole": ["C₃H₃NO", {6:3,1:3,7:1,8:1}], "isoxazole": ["C₃H₃NO", {6:3,1:3,7:1,8:1}],
        "thiazole": ["C₃H₃NS", {6:3,1:3,7:1,16:1}], "1,2,3-triazole": ["C₂H₃N₃", {6:2,1:3,7:3}],
        "1,2,4-triazole": ["C₂H₃N₃", {6:2,1:3,7:3}], "isoindole": ["C₈H₇N", {6:8,1:7,7:1}],
        "isoquinoline": ["C₉H₇N", {6:9,1:7,7:1}], "pteridine": ["C₆H₄N₄", {6:6,1:4,7:4}],
        "benzimidazole": ["C₇H₆N₂", {6:7,1:6,7:2}], "benzofuran": ["C₈H₆O", {6:8,1:6,8:1}],
        "benzothiophene": ["C₈H₆S", {6:8,1:6,16:1}], "benzothiazole": ["C₇H₅NS", {6:7,1:5,7:1,16:1}],
        "benzoxazole": ["C₇H₅NO", {6:7,1:5,7:1,8:1}], "carbazole": ["C₁₂H₉N", {6:12,1:9,7:1}],
        "acridine": ["C₁₃H₉N", {6:13,1:9,7:1}], "phenazine": ["C₁₂H₈N₂", {6:12,1:8,7:2}],
        "phenothiazine": ["C₁₂H₉NS", {6:12,1:9,7:1,16:1}], "xanthene": ["C₁₃H₁₀O", {6:13,1:10,8:1}],
        "coumarin": ["C₉H₆O₂", {6:9,1:6,8:2}], "chromone": ["C₉H₆O₂", {6:9,1:6,8:2}],
        "flavone": ["C₁₅H₁₀O₂", {6:15,1:10,8:2}], "thiomorpholine": ["C₄H₉NS", {6:4,1:9,7:1,16:1}],
        "tetrahydropyran": ["C₅H₁₀O", {6:5,1:10,8:1}], "mannose": ["C₆H₁₂O₆", {6:6,1:12,8:6}],
        "xylose": ["C₅H₁₀O₅", {6:5,1:10,8:5}], "arabinose": ["C₅H₁₀O₅", {6:5,1:10,8:5}],
        "trehalose": ["C₁₂H₂₂O₁₁", {6:12,1:22,8:11}], "cellobiose": ["C₁₂H₂₂O₁₁", {6:12,1:22,8:11}],
        "adenosine": ["C₁₀H₁₃N₅O₄", {6:10,1:13,7:5,8:4}], "guanosine": ["C₁₀H₁₃N₅O₅", {6:10,1:13,7:5,8:5}],
        "cytidine": ["C₉H₁₃N₃O₅", {6:9,1:13,7:3,8:5}], "uridine": ["C₉H₁₂N₂O₆", {6:9,1:12,7:2,8:6}],
        "thymidine": ["C₁₀H₁₄N₂O₅", {6:10,1:14,7:2,8:5}], "inosine": ["C₁₀H₁₂N₄O₅", {6:10,1:12,7:4,8:5}],
        "theobromine": ["C₇H₈N₄O₂", {6:7,1:8,7:4,8:2}], "theophylline": ["C₇H₈N₄O₂", {6:7,1:8,7:4,8:2}],
        "naproxen": ["C₁₄H₁₄O₃", {6:14,1:14,8:3}], "diclofenac": ["C₁₄H₁₁Cl₂NO₂", {6:14,1:11,17:2,7:1,8:2}],
        "indomethacin": ["C₁₉H₁₆ClNO₄", {6:19,1:16,17:1,7:1,8:4}], "celecoxib": ["C₁₇H₁₄F₃N₃O₂S", {6:17,1:14,9:3,7:3,8:2,16:1}],
        "ketoprofen": ["C₁₆H₁₄O₃", {6:16,1:14,8:3}], "bupivacaine": ["C₁₈H₂₈N₂O", {6:18,1:28,7:2,8:1}],
        "kaempferol": ["C₁₅H₁₀O₆", {6:15,1:10,8:6}], "catechin": ["C₁₅H₁₄O₆", {6:15,1:14,8:6}],
        "epicatechin": ["C₁₅H₁₄O₆", {6:15,1:14,8:6}], "naringenin": ["C₁₅H₁₂O₅", {6:15,1:12,8:5}],
        "thymol": ["C₁₀H₁₄O", {6:10,1:14,8:1}], "carvacrol": ["C₁₀H₁₄O", {6:10,1:14,8:1}],
        "eugenol": ["C₁₀H₁₂O₂", {6:10,1:12,8:2}], "isoeugenol": ["C₁₀H₁₂O₂", {6:10,1:12,8:2}],
        "alpha-pinene": ["C₁₀H₁₆", {6:10,1:16}], "beta-pinene": ["C₁₀H₁₆", {6:10,1:16}],
        "myrcene": ["C₁₀H₁₆", {6:10,1:16}], "linalool": ["C₁₀H₁₈O", {6:10,1:18,8:1}],
        "geraniol": ["C₁₀H₁₈O", {6:10,1:18,8:1}], "citral": ["C₁₀H₁₆O", {6:10,1:16,8:1}],
        "citronellal": ["C₁₀H₁₈O", {6:10,1:18,8:1}], "squalene": ["C₃₀H₅₀", {6:30,1:50}],
        "niacinamide": ["C₆H₆N₂O", {6:6,1:6,7:2,8:1}], "pantothenic acid": ["C₉H₁₇NO₅", {6:9,1:17,7:1,8:5}],
        "pyridoxine": ["C₈H₁₁NO₃", {6:8,1:11,7:1,8:3}], "vitamin d3": ["C₂₇H₄₄O", {6:27,1:44,8:1}],
        "cholecalciferol": ["C₂₇H₄₄O", {6:27,1:44,8:1}],
        fluoroform: ["CHF₃", { 6: 1, 1: 1, 9: 3 }], chloroform: ["CHCl₃", { 6: 1, 1: 1, 17: 3 }],
        bromoform: ["CHBr₃", { 6: 1, 1: 1, 35: 3 }], iodoform: ["CHI₃", { 6: 1, 1: 1, 53: 3 }],
        "carbon tetrachloride": ["CCl₄", { 6: 1, 17: 4 }], isobutane: ["C₄H₁₀", { 6: 4, 1: 10 }],
        isopentane: ["C₅H₁₂", { 6: 5, 1: 12 }], neopentane: ["C₅H₁₂", { 6: 5, 1: 12 }],
        isobutene: ["C₄H₈", { 6: 4, 1: 8 }], isobutylene: ["C₄H₈", { 6: 4, 1: 8 }],
        "sodium benzoate": ["C₆H₅COONa", { 6: 7, 1: 5, 8: 2, 11: 1 }],
        acetylene: ["C₂H₂", { 6: 2, 1: 2 }], ethylene: ["C₂H₄", { 6: 2, 1: 4 }],
        propylene: ["C₃H₆", { 6: 3, 1: 6 }], isoprene: ["C₅H₈", { 6: 5, 1: 8 }],
        alanine: ["C₃H₇NO₂", { 6: 3, 1: 7, 7: 1, 8: 2 }], valine: ["C₅H₁₁NO₂", { 6: 5, 1: 11, 7: 1, 8: 2 }],
        leucine: ["C₆H₁₃NO₂", { 6: 6, 1: 13, 7: 1, 8: 2 }], serine: ["C₃H₇NO₃", { 6: 3, 1: 7, 7: 1, 8: 3 }],
        cysteine: ["C₃H₇NO₂S", { 6: 3, 1: 7, 7: 1, 8: 2, 16: 1 }],
        histidine: ["C₆H₉N₃O₂", { 6: 6, 1: 9, 7: 3, 8: 2 }],
        phenylalanine: ["C₉H₁₁NO₂", { 6: 9, 1: 11, 7: 1, 8: 2 }],
        tryptophan: ["C₁₁H₁₂N₂O₂", { 6: 11, 1: 12, 7: 2, 8: 2 }],
        dopamine: ["C₈H₁₁NO₂", { 6: 8, 1: 11, 7: 1, 8: 2 }],
        serotonin: ["C₁₀H₁₂N₂O", { 6: 10, 1: 12, 7: 2, 8: 1 }],
        ibuprofen: ["C₁₃H₁₈O₂", { 6: 13, 1: 18, 8: 2 }],
        paracetamol: ["C₈H₉NO₂", { 6: 8, 1: 9, 7: 1, 8: 2 }],
        acetaminophen: ["C₈H₉NO₂", { 6: 8, 1: 9, 7: 1, 8: 2 }],
        nicotine: ["C₁₀H₁₄N₂", { 6: 10, 1: 14, 7: 2 }],
        proline: ["C₅H₉NO₂", { 6: 5, 1: 9, 7: 1, 8: 2 }],
        glutamine: ["C₅H₁₀N₂O₃", { 6: 5, 1: 10, 7: 2, 8: 3 }],
        asparagine: ["C₄H₈N₂O₃", { 6: 4, 1: 8, 7: 2, 8: 3 }],
        methionine: ["C₅H₁₁NO₂S", { 6: 5, 1: 11, 7: 1, 8: 2, 16: 1 }],
        lysine: ["C₆H₁₄N₂O₂", { 6: 6, 1: 14, 7: 2, 8: 2 }],
        arginine: ["C₆H₁₄N₄O₂", { 6: 6, 1: 14, 7: 4, 8: 2 }],
        tyrosine: ["C₉H₁₁NO₃", { 6: 9, 1: 11, 7: 1, 8: 3 }],
        threonine: ["C₄H₉NO₃", { 6: 4, 1: 9, 7: 1, 8: 3 }],
        "dimethyl sulfoxide": ["C₂H₆OS", { 6: 2, 1: 6, 8: 1, 16: 1 }],
        dmso: ["C₂H₆OS", { 6: 2, 1: 6, 8: 1, 16: 1 }],
        dimethylformamide: ["C₃H₇NO", { 6: 3, 1: 7, 7: 1, 8: 1 }],
        dmf: ["C₃H₇NO", { 6: 3, 1: 7, 7: 1, 8: 1 }],
        ethylenediamine: ["C₂H₈N₂", { 6: 2, 1: 8, 7: 2 }],
        catechol: ["C₆H₆O₂", { 6: 6, 1: 6, 8: 2 }],
        hydroquinone: ["C₆H₆O₂", { 6: 6, 1: 6, 8: 2 }],
        melatonin: ["C₁₃H₁₆N₂O₂", { 6: 13, 1: 16, 7: 2, 8: 2 }],
        adrenaline: ["C₉H₁₃NO₃", { 6: 9, 1: 13, 7: 1, 8: 3 }],
        epinephrine: ["C₉H₁₃NO₃", { 6: 9, 1: 13, 7: 1, 8: 3 }],
        histamine: ["C₅H₉N₃", { 6: 5, 1: 9, 7: 3 }],
        acetylcholine: ["C₇H₁₆NO₂", { 6: 7, 1: 16, 7: 1, 8: 2 }],
        cholesterol: ["C₂₇H₄₆O", { 6: 27, 1: 46, 8: 1 }],
        vanillin: ["C₈H₈O₃", { 6: 8, 1: 8, 8: 3 }],
        menthol: ["C₁₀H₂₀O", { 6: 10, 1: 20, 8: 1 }],
        camphor: ["C₁₀H₁₆O", { 6: 10, 1: 16, 8: 1 }],
        cinnamaldehyde: ["C₉H₈O", { 6: 9, 1: 8, 8: 1 }],
        limonene: ["C₁₀H₁₆", { 6: 10, 1: 16 }],
        thiourea: ["CH₄N₂S", { 6: 1, 1: 4, 7: 2, 16: 1 }],
        melamine: ["C₃H₆N₆", { 6: 3, 1: 6, 7: 6 }],
        guanidine: ["CH₅N₃", { 6: 1, 1: 5, 7: 3 }],
        hydroxylamine: ["NH₂OH", { 7: 1, 1: 3, 8: 1 }],
        phosgene: ["COCl₂", { 6: 1, 8: 1, 17: 2 }],
        acrylonitrile: ["C₃H₃N", { 6: 3, 1: 3, 7: 1 }],
        acrylamide: ["C₃H₅NO", { 6: 3, 1: 5, 7: 1, 8: 1 }],
        "ethylene oxide": ["C₂H₄O", { 6: 2, 1: 4, 8: 1 }],
        oxirane: ["C₂H₄O", { 6: 2, 1: 4, 8: 1 }],
        epichlorohydrin: ["C₃H₅ClO", { 6: 3, 1: 5, 17: 1, 8: 1 }],
        ribose: ["C₅H₁₀O₅", { 6: 5, 1: 10, 8: 5 }],
        deoxyribose: ["C₅H₁₀O₄", { 6: 5, 1: 10, 8: 4 }],
        galactose: ["C₆H₁₂O₆", { 6: 6, 1: 12, 8: 6 }],
        sorbitol: ["C₆H₁₄O₆", { 6: 6, 1: 14, 8: 6 }],
        mannitol: ["C₆H₁₄O₆", { 6: 6, 1: 14, 8: 6 }],
        isoleucine: ["C₆H₁₃NO₂", { 6: 6, 1: 13, 7: 1, 8: 2 }],
        "aspartic acid": ["C₄H₇NO₄", { 6: 4, 1: 7, 7: 1, 8: 4 }],
        "glutamic acid": ["C₅H₉NO₄", { 6: 5, 1: 9, 7: 1, 8: 4 }],
        taurine: ["C₂H₇NO₃S", { 6: 2, 1: 7, 7: 1, 8: 3, 16: 1 }],
        creatine: ["C₄H₉N₃O₂", { 6: 4, 1: 9, 7: 3, 8: 2 }],
        creatinine: ["C₄H₇N₃O", { 6: 4, 1: 7, 7: 3, 8: 1 }],
        morpholine: ["C₄H₉NO", { 6: 4, 1: 9, 7: 1, 8: 1 }],
        piperidine: ["C₅H₁₁N", { 6: 5, 1: 11, 7: 1 }],
        piperazine: ["C₄H₁₀N₂", { 6: 4, 1: 10, 7: 2 }],
        pyrrolidine: ["C₄H₉N", { 6: 4, 1: 9, 7: 1 }],
        "1,4-dioxane": ["C₄H₈O₂", { 6: 4, 1: 8, 8: 2 }],
        dioxane: ["C₄H₈O₂", { 6: 4, 1: 8, 8: 2 }],
        niacin: ["C₆H₅NO₂", { 6: 6, 1: 5, 7: 1, 8: 2 }],
        "nicotinic acid": ["C₆H₅NO₂", { 6: 6, 1: 5, 7: 1, 8: 2 }],
        biotin: ["C₁₀H₁₆N₂O₃S", { 6: 10, 1: 16, 7: 2, 8: 3, 16: 1 }],
        "folic acid": ["C₁₉H₁₉N₇O₆", { 6: 19, 1: 19, 7: 7, 8: 6 }],
        "phthalic acid": ["C₈H₆O₄", { 6: 8, 1: 6, 8: 4 }],
        "terephthalic acid": ["C₈H₆O₄", { 6: 8, 1: 6, 8: 4 }],
        caprolactam: ["C₆H₁₁NO", { 6: 6, 1: 11, 7: 1, 8: 1 }],
        "bisphenol a": ["C₁₅H₁₆O₂", { 6: 15, 1: 16, 8: 2 }],
        adenine: ["C₅H₅N₅", { 6: 5, 1: 5, 7: 5 }],
        guanine: ["C₅H₅N₅O", { 6: 5, 1: 5, 7: 5, 8: 1 }],
        cytosine: ["C₄H₅N₃O", { 6: 4, 1: 5, 7: 3, 8: 1 }],
        thymine: ["C₅H₆N₂O₂", { 6: 5, 1: 6, 7: 2, 8: 2 }],
        uracil: ["C₄H₄N₂O₂", { 6: 4, 1: 4, 7: 2, 8: 2 }],
        morphine: ["C₁₇H₁₉NO₃", { 6: 17, 1: 19, 7: 1, 8: 3 }],
        codeine: ["C₁₈H₂₁NO₃", { 6: 18, 1: 21, 7: 1, 8: 3 }],
        lidocaine: ["C₁₄H₂₂N₂O", { 6: 14, 1: 22, 7: 2, 8: 1 }],
        procaine: ["C₁₃H₂₀N₂O₂", { 6: 13, 1: 20, 7: 2, 8: 2 }],
        benzocaine: ["C₉H₁₁NO₂", { 6: 9, 1: 11, 7: 1, 8: 2 }],
        metformin: ["C₄H₁₁N₅", { 6: 4, 1: 11, 7: 5 }],
        warfarin: ["C₁₉H₁₆O₄", { 6: 19, 1: 16, 8: 4 }],
        testosterone: ["C₁₉H₂₈O₂", { 6: 19, 1: 28, 8: 2 }],
        estradiol: ["C₁₈H₂₄O₂", { 6: 18, 1: 24, 8: 2 }],
        progesterone: ["C₂₁H₃₀O₂", { 6: 21, 1: 30, 8: 2 }],
        cortisol: ["C₂₁H₃₀O₅", { 6: 21, 1: 30, 8: 5 }],
        norepinephrine: ["C₈H₁₁NO₃", { 6: 8, 1: 11, 7: 1, 8: 3 }],
        retinol: ["C₂₀H₃₀O", { 6: 20, 1: 30, 8: 1 }],
        riboflavin: ["C₁₇H₂₀N₄O₆", { 6: 17, 1: 20, 7: 4, 8: 6 }],
        thiamine: ["C₁₂H₁₇N₄OS", { 6: 12, 1: 17, 7: 4, 8: 1, 16: 1 }],
        benzophenone: ["C₁₃H₁₀O", { 6: 13, 1: 10, 8: 1 }],
        quinine: ["C₂₀H₂₄N₂O₂", { 6: 20, 1: 24, 7: 2, 8: 2 }],
        capsaicin: ["C₁₈H₂₇NO₃", { 6: 18, 1: 27, 7: 1, 8: 3 }],
        piperine: ["C₁₇H₁₉NO₃", { 6: 17, 1: 19, 7: 1, 8: 3 }],
        curcumin: ["C₂₁H₂₀O₆", { 6: 21, 1: 20, 8: 6 }],
        resveratrol: ["C₁₄H₁₂O₃", { 6: 14, 1: 12, 8: 3 }],
        quercetin: ["C₁₅H₁₀O₇", { 6: 15, 1: 10, 8: 7 }],
        "beta-carotene": ["C₄₀H₅₆", { 6: 40, 1: 56 }],
        lycopene: ["C₄₀H₅₆", { 6: 40, 1: 56 }],
        camphorquinone: ["C₁₀H₁₄O₂", { 6: 10, 1: 14, 8: 2 }],
        cyclohexanol: ["C₆H₁₂O", { 6: 6, 1: 12, 8: 1 }],
        cyclohexanone: ["C₆H₁₀O", { 6: 6, 1: 10, 8: 1 }],
        formaldehyde: ["CH₂O", { 6: 1, 1: 2, 8: 1 }], acetaldehyde: ["C₂H₄O", { 6: 2, 1: 4, 8: 1 }],
        acetone: ["C₃H₆O", { 6: 3, 1: 6, 8: 1 }], "formic acid": ["HCOOH", { 6: 1, 1: 2, 8: 2 }],
        "acetic acid": ["CH₃COOH", { 6: 2, 1: 4, 8: 2 }], "propionic acid": ["C₃H₆O₂", { 6: 3, 1: 6, 8: 2 }],
        isopropanol: ["C₃H₈O", { 6: 3, 1: 8, 8: 1 }], "isopropyl alcohol": ["C₃H₈O", { 6: 3, 1: 8, 8: 1 }],
        isobutanol: ["C₄H₁₀O", { 6: 4, 1: 10, 8: 1 }], "sec-butanol": ["C₄H₁₀O", { 6: 4, 1: 10, 8: 1 }],
        "tert-butanol": ["C₄H₁₀O", { 6: 4, 1: 10, 8: 1 }], sugar: ["C₁₂H₂₂O₁₁", { 6: 12, 1: 22, 8: 11 }],
        methylamine: ["CH₅N", { 6: 1, 1: 5, 7: 1 }], ethylamine: ["C₂H₇N", { 6: 2, 1: 7, 7: 1 }],
        propylamine: ["C₃H₉N", { 6: 3, 1: 9, 7: 1 }], butylamine: ["C₄H₁₁N", { 6: 4, 1: 11, 7: 1 }],
        pentylamine: ["C₅H₁₃N", { 6: 5, 1: 13, 7: 1 }], hexylamine: ["C₆H₁₅N", { 6: 6, 1: 15, 7: 1 }],
        dimethylamine: ["C₂H₇N", { 6: 2, 1: 7, 7: 1 }], diethylamine: ["C₄H₁₁N", { 6: 4, 1: 11, 7: 1 }],
        trimethylamine: ["C₃H₉N", { 6: 3, 1: 9, 7: 1 }], triethylamine: ["C₆H₁₅N", { 6: 6, 1: 15, 7: 1 }],
        formamide: ["CH₃NO", { 6: 1, 1: 3, 7: 1, 8: 1 }], acetamide: ["C₂H₅NO", { 6: 2, 1: 5, 7: 1, 8: 1 }],
        propionamide: ["C₃H₇NO", { 6: 3, 1: 7, 7: 1, 8: 1 }], butyramide: ["C₄H₉NO", { 6: 4, 1: 9, 7: 1, 8: 1 }],
        "tartaric acid": ["C₄H₆O₆", { 6: 4, 1: 6, 8: 6 }], "maleic acid": ["C₄H₄O₄", { 6: 4, 1: 4, 8: 4 }],
        "fumaric acid": ["C₄H₄O₄", { 6: 4, 1: 4, 8: 4 }], "succinic acid": ["C₄H₆O₄", { 6: 4, 1: 6, 8: 4 }],
        "malonic acid": ["C₃H₄O₄", { 6: 3, 1: 4, 8: 4 }], "adipic acid": ["C₆H₁₀O₄", { 6: 6, 1: 10, 8: 4 }],
        "acrylic acid": ["C₃H₄O₂", { 6: 3, 1: 4, 8: 2 }], "methacrylic acid": ["C₄H₆O₂", { 6: 4, 1: 6, 8: 2 }],
        "vinyl chloride": ["C₂H₃Cl", { 6: 2, 1: 3, 17: 1 }],
        "dimethyl ether": ["C₂H₆O", { 6: 2, 1: 6, 8: 1 }], "diethyl ether": ["C₄H₁₀O", { 6: 4, 1: 10, 8: 1 }],
        "ethyl methyl ether": ["C₃H₈O", { 6: 3, 1: 8, 8: 1 }],
        "methyl tert-butyl ether": ["C₅H₁₂O", { 6: 5, 1: 12, 8: 1 }], mtbe: ["C₅H₁₂O", { 6: 5, 1: 12, 8: 1 }]
      };
      if (trivAlip[trimmed]) {
        const [f, c] = trivAlip[trimmed];
        const title = raw.trim().replace(/\b\w/g, m => m.toUpperCase());
        const sp = { id: `iupac_${f}`, formula: f, name: title, sub: "", aliases: [trimmed], elementCounts: c };
        const aaGraph = buildAminoAcidGraph(trimmed) || buildMolecularGraph(trimmed);
        if (aaGraph) sp._graph = aaGraph;
        return materializeSpecies(sp);
      }

      let s = trimmed;
      for (const [old, rep] of [["oic anhydride", "oicanhydride"], ["oic acid", "oicacid"], ["dioic acid", "dioicacid"], ["oyl chloride", "oylchloride"], ["oyl bromide", "oylbromide"]]) {
        if (s.endsWith(old)) { s = s.slice(0, -old.length) + rep; break; }
      }
      s = s.replace(/\s+/g, "");
      const mults = [["hexa", 6], ["penta", 5], ["tetra", 4], ["tri", 3], ["di", 2]];
      let extraC = 0, extraH = 0, extraO = 0, extraN = 0, extraS = 0;
      const halogens = {}, alkylBranches = [], halogenBranches = [];
      let pendingLocs = [];

      const consumeLocs = () => {
        while (s.startsWith("-")) s = s.slice(1);
        const m = s.match(/^[n\d]+(,[n\d]+)*-/);
        if (m) {
          pendingLocs = m[0].slice(0, -1).split(",").map(x => parseInt(x, 10)).filter(n => !isNaN(n));
          s = s.slice(m[0].length);
        }
      };

      const subPats = [
        ["tertbutyl", (m, locs) => { extraC += 4 * m; for (let i = 0; i < m; i++) alkylBranches.push([4, locs[i] ?? null]); }],
        ["isobutyl", (m, locs) => { extraC += 4 * m; for (let i = 0; i < m; i++) alkylBranches.push([4, locs[i] ?? null]); }],
        ["isopropyl", (m, locs) => { extraC += 3 * m; for (let i = 0; i < m; i++) alkylBranches.push([3, locs[i] ?? null]); }],
        ["methyl", (m, locs) => { extraC += m; for (let i = 0; i < m; i++) alkylBranches.push([1, locs[i] ?? null]); }],
        ["ethyl", (m, locs) => { extraC += 2 * m; for (let i = 0; i < m; i++) alkylBranches.push([2, locs[i] ?? null]); }],
        ["propyl", (m, locs) => { extraC += 3 * m; for (let i = 0; i < m; i++) alkylBranches.push([3, locs[i] ?? null]); }],
        ["butyl", (m, locs) => { extraC += 4 * m; for (let i = 0; i < m; i++) alkylBranches.push([4, locs[i] ?? null]); }],
        ["fluoro", (m, locs) => { halogens[9] = (halogens[9] || 0) + m; extraH -= m; for (let i = 0; i < m; i++) halogenBranches.push([9, locs[i] ?? null]); }],
        ["chloro", (m, locs) => { halogens[17] = (halogens[17] || 0) + m; extraH -= m; for (let i = 0; i < m; i++) halogenBranches.push([17, locs[i] ?? null]); }],
        ["bromo", (m, locs) => { halogens[35] = (halogens[35] || 0) + m; extraH -= m; for (let i = 0; i < m; i++) halogenBranches.push([35, locs[i] ?? null]); }],
        ["iodo", (m, locs) => { halogens[53] = (halogens[53] || 0) + m; extraH -= m; for (let i = 0; i < m; i++) halogenBranches.push([53, locs[i] ?? null]); }],
        ["hydroxy", m => { extraO += m; }],
        ["amino", m => { extraN += m; extraH += m; }],
        ["nitro", m => { extraN += m; extraO += 2 * m; extraH -= m; }],
        ["cyano", m => { extraC += m; extraN += m; extraH -= 2 * m; }],
        ["oxo", m => { extraO += m; extraH -= 2 * m; }],
        ["methoxy", m => { extraC += m; extraO += m; }],
        ["ethoxy", m => { extraC += 2 * m; extraO += m; }]
      ];

      let changed = true;
      while (changed) {
        changed = false;
        consumeLocs();
        for (const [sub, apply] of subPats) {
          let mult = 1, hit = false;
          for (const [mp, mv] of mults) {
            if (s.startsWith(mp + sub)) { s = s.slice((mp + sub).length); mult = mv; hit = true; break; }
          }
          if (!hit && s.startsWith(sub)) { s = s.slice(sub.length); hit = true; }
          if (hit) { apply(mult, pendingLocs); pendingLocs = []; changed = true; break; }
        }
      }

      let funcLocant = pendingLocs[0] ?? null;
      let multiLocant = null;
      const enInfixM = s.match(/-(\d+)(?:,\d+)*-(?:en|yn)/);
      const fnInfixM = s.match(/-(\d+)(?:,\d+)*-(?:ol|one|amine)/);
      if (enInfixM) multiLocant = parseInt(enInfixM[1], 10);
      if (fnInfixM) {
        if (pendingLocs.length > 0 && !enInfixM) multiLocant = pendingLocs[0];
        funcLocant = parseInt(fnInfixM[1], 10);
      }
      s = s.replace(/\b[n\d]+(,[n\d]+)*-/g, "").replace(/-\d+(,\d+)*-/g, "").replace(/-/g, "");

      let isCyclo = false;
      if (s.startsWith("cyclo")) { isCyclo = true; s = s.slice(5); }

      const roots = [
        ["eicos", 20], ["dodec", 12], ["undec", 11], ["meth", 1], ["eth", 2], ["prop", 3],
        ["but", 4], ["pent", 5], ["hex", 6], ["hept", 7], ["oct", 8], ["non", 9], ["dec", 10]
      ];
      const rMatch = roots.find(([r]) => s.startsWith(r));
      if (!rMatch) return null;
      const baseC = rMatch[1];
      s = s.slice(rMatch[0].length);
      if (s.startsWith("a") && !s.startsWith("an") && !s.startsWith("al")) s = s.slice(1);

      let dblBonds = 0, trpBonds = 0;
      if (s.startsWith("an")) s = s.slice(2);
      else if (s.startsWith("trien")) { dblBonds = 3; s = s.slice(5); }
      else if (s.startsWith("dien")) { dblBonds = 2; s = s.slice(4); }
      else if (s.startsWith("en")) { dblBonds = 1; s = s.slice(2); }
      else if (s.startsWith("diyn")) { trpBonds = 2; s = s.slice(4); }
      else if (s.startsWith("yn")) { trpBonds = 1; s = s.slice(2); }
      else return null;

      if (s.startsWith("e") && s.length > 1) s = s.slice(1);

      let funcO = 0, funcN = 0, funcS = 0, funcCl = 0, funcBr = 0, funcHDelta = 0;
      let isAcid = false, isAldehyde = false, isKetone = false, isAlcohol = false, isAmine = false;
      if (s === "e" || s === "") {}
      else if (s === "ol") { funcO = 1; isAlcohol = true; }
      else if (s === "diol") { funcO = 2; }
      else if (s === "triol") { funcO = 3; }
      else if (s === "al") { funcO = 1; funcHDelta = -2; isAldehyde = true; }
      else if (s === "dial") { funcO = 2; funcHDelta = -4; }
      else if (s === "one") { funcO = 1; funcHDelta = -2; isKetone = true; }
      else if (s === "dione") { funcO = 2; funcHDelta = -4; }
      else if (s === "oicacid") { funcO = 2; funcHDelta = -2; isAcid = true; }
      else if (s === "dioicacid") { funcO = 4; funcHDelta = -4; }
      else if (s === "amine") { funcN = 1; funcHDelta = 1; isAmine = true; }
      else if (s === "diamine") { funcN = 2; funcHDelta = 2; }
      else if (s === "amide") { funcN = 1; funcO = 1; funcHDelta = -1; }
      else if (s === "thiol") { funcS = 1; }
      else if (s === "nitrile") { funcN = 1; funcHDelta = -3; }
      else if (s === "dinitrile") { funcN = 2; funcHDelta = -6; }
      else if (s === "oylchloride") { funcO = 1; funcCl = 1; funcHDelta = -3; }
      else if (s === "oylbromide") { funcO = 1; funcBr = 1; funcHDelta = -3; }
      else return null;

      const totalC = baseC + extraC;
      const totalH = 2 * totalC + 2 - (isCyclo ? 2 : 0) - 2 * dblBonds - 4 * trpBonds + extraH + funcHDelta;
      if (totalC < 1 || totalH < 0) return null;

      const counts = { 6: totalC };
      if (totalH > 0) counts[1] = totalH;
      if (extraO + funcO > 0) counts[8] = extraO + funcO;
      if (extraN + funcN > 0) counts[7] = extraN + funcN;
      if (extraS + funcS > 0) counts[16] = extraS + funcS;
      if (funcCl > 0) halogens[17] = (halogens[17] || 0) + funcCl;
      if (funcBr > 0) halogens[35] = (halogens[35] || 0) + funcBr;
      for (const [z, cnt] of Object.entries(halogens)) if (cnt > 0) counts[Number(z)] = (counts[Number(z)] || 0) + cnt;

      const pretty = formatFormula(counts, byZ);
      const title = raw.trim().replace(/\b\w/g, m => m.toUpperCase());
      const canGraph = !isCyclo && extraO === 0 && extraN === 0 && extraS === 0 && (dblBonds + trpBonds <= 1) && totalC <= 12
        && (funcO === 0 || isAcid || isAlcohol || isAldehyde || isKetone) && (funcN === 0 || isAmine) && funcCl === 0 && funcBr === 0;

      const mg = buildMolecularGraph(trimmed);
      const sp = {
        id: `iupac_${pretty}_${s}`, formula: pretty, name: title, sub: "", aliases: [trimmed], elementCounts: counts
      };
      if (mg) { sp._graph = mg; } else if (canGraph) {
        sp._graph = buildAliphaticGraph({ baseC, dblBonds, trpBonds, alkylBranches, halogenBranches, funcLocant, multiLocant, isAcid, isAlcohol, isAldehyde, isKetone, isAmine });
      }
      return materializeSpecies(sp);
    }

    // ---------- Master Resolve ----------
    function resolve(rawInput) {
      const trimmed = (rawInput || "").trim();
      if (!trimmed) return null;

      // Case-sensitive 2-letter element symbols: Co vs CO, Hf vs HF, No vs NO
      if (trimmed.length === 2 && /^[A-Z][a-z]$/.test(trimmed)) {
        const el = bySym.get(trimmed);
        if (el) {
          const ec = { [el.z]: 1 };
          const existing = speciesList.find(s => countsEqual(s.elementCounts, ec));
          if (existing) return existing;
          return materializeSpecies({ id: el.sym, formula: el.sym, name: el.name, sub: "", aliases: [el.sym.toLowerCase(), el.name.toLowerCase()], elementCounts: ec });
        }
      }

      const normAlias = normSub(trimmed).toLowerCase().replace(/\s+/g, "").replace(/–/g, "-");
      const exact = speciesList.find(s =>
        (s.aliases && s.aliases.some(a => normSub(a).toLowerCase().replace(/\s+/g, "").replace(/–/g, "-") === normAlias)) ||
        s.id.toLowerCase() === normAlias ||
        s.name.toLowerCase() === trimmed.toLowerCase()
      );
      if (exact) return exact;

      const iupac = parseIUPAC(trimmed);
      if (iupac) return iupac;

      const counts = parseFormulaCounts(trimmed);
      if (counts) {
        const existing = speciesList.find(s => countsEqual(s.elementCounts, counts));
        if (existing) return existing;
        const pretty = formatFormula(counts, byZ);
        return materializeSpecies({ id: `custom_${pretty}`, formula: pretty, name: pretty, sub: "", aliases: [trimmed.toLowerCase()], elementCounts: counts });
      }

      if (normAlias.length >= 4 && /[a-z]/i.test(trimmed)) {
        const partial = speciesList.find(s => s.name.toLowerCase().includes(trimmed.toLowerCase()));
        if (partial) return partial;
      }
      return null;
    }

    // ---------- Reaction Engine (Curated + 5 General Solvers + No Reaction) ----------
    const CATIONS = [
      { key: "NH4", formula: "NH₄", name: "Ammonium", charge: 1, counts: { 7: 1, 1: 4 } },
      { key: "H", formula: "H", name: "Hydrogen", charge: 1, counts: { 1: 1 } },
      { key: "Li", formula: "Li", name: "Lithium", charge: 1, counts: { 3: 1 } },
      { key: "Na", formula: "Na", name: "Sodium", charge: 1, counts: { 11: 1 } },
      { key: "K", formula: "K", name: "Potassium", charge: 1, counts: { 19: 1 } },
      { key: "Ag", formula: "Ag", name: "Silver", charge: 1, counts: { 47: 1 } },
      { key: "Mg", formula: "Mg", name: "Magnesium", charge: 2, counts: { 12: 1 } },
      { key: "Ca", formula: "Ca", name: "Calcium", charge: 2, counts: { 20: 1 } },
      { key: "Ba", formula: "Ba", name: "Barium", charge: 2, counts: { 56: 1 } },
      { key: "Zn", formula: "Zn", name: "Zinc", charge: 2, counts: { 30: 1 } },
      { key: "Cu", formula: "Cu", name: "Copper(II)", charge: 2, counts: { 29: 1 } },
      { key: "Pb", formula: "Pb", name: "Lead(II)", charge: 2, counts: { 82: 1 } },
      { key: "Fe", formula: "Fe", name: "Iron", charge: 2, counts: { 26: 1 } },
      { key: "Al", formula: "Al", name: "Aluminum", charge: 3, counts: { 13: 1 } }
    ];
    const ANIONS = [
      { key: "CH3COO", formula: "CH₃COO", name: "Acetate", charge: 1, counts: { 6: 2, 1: 3, 8: 2 } },
      { key: "HCO3", formula: "HCO₃", name: "Bicarbonate", charge: 1, counts: { 1: 1, 6: 1, 8: 3 } },
      { key: "OH", formula: "OH", name: "Hydroxide", charge: 1, counts: { 8: 1, 1: 1 } },
      { key: "NO3", formula: "NO₃", name: "Nitrate", charge: 1, counts: { 7: 1, 8: 3 } },
      { key: "SO4", formula: "SO₄", name: "Sulfate", charge: 2, counts: { 16: 1, 8: 4 } },
      { key: "CO3", formula: "CO₃", name: "Carbonate", charge: 2, counts: { 6: 1, 8: 3 } },
      { key: "PO4", formula: "PO₄", name: "Phosphate", charge: 3, counts: { 15: 1, 8: 4 } },
      { key: "Cl", formula: "Cl", name: "Chloride", charge: 1, counts: { 17: 1 } },
      { key: "Br", formula: "Br", name: "Bromide", charge: 1, counts: { 35: 1 } },
      { key: "I", formula: "I", name: "Iodide", charge: 1, counts: { 53: 1 } },
      { key: "F", formula: "F", name: "Fluoride", charge: 1, counts: { 9: 1 } },
      { key: "S", formula: "S", name: "Sulfide", charge: 2, counts: { 16: 1 } }
    ];

    function decomposeIonic(sp) {
      const ec = sp.elementCounts;
      for (const cat of CATIONS) {
        for (const an of ANIONS) {
          const catOx = (cat.key === "Fe" && (ec[17] === 3 || ec[8] === 3 || ec[8] === 9)) ? 3 : cat.charge;
          const g = gcd(catOx, an.charge);
          const cCount = an.charge / g, aCount = catOx / g;
          const exp = {};
          for (const [z, cnt] of Object.entries(cat.counts)) exp[z] = (exp[z] || 0) + cnt * cCount;
          for (const [z, cnt] of Object.entries(an.counts)) exp[z] = (exp[z] || 0) + cnt * aCount;
          if (countsEqual(exp, ec)) {
            const resCat = (catOx === 3 && cat.key === "Fe")
              ? { key: "Fe3", formula: "Fe", name: "Iron(III)", charge: 3, counts: { 26: 1 } }
              : cat;
            return { cation: resCat, catCount: cCount, anion: an, anCount: aCount };
          }
        }
      }
      return null;
    }

    function isInsoluble(catKey, anKey) {
      if (anKey === "OH" && !["Na", "K", "Li", "Ba", "Ca", "NH4", "H"].includes(catKey)) return true;
      if (anKey === "CO3" && !["Na", "K", "Li", "NH4", "H"].includes(catKey)) return true;
      if (anKey === "PO4" && !["Na", "K", "Li", "NH4", "H"].includes(catKey)) return true;
      if (anKey === "S" && !["Na", "K", "Li", "NH4", "Ca", "Ba", "Mg", "H"].includes(catKey)) return true;
      if (["Cl", "Br", "I"].includes(anKey) && ["Ag", "Pb"].includes(catKey)) return true;
      if (anKey === "SO4" && ["Ba", "Pb", "Ca", "Ag"].includes(catKey)) return true;
      return false;
    }

    function makeIonicSpecies(cat, an) {
      const g = gcd(cat.charge, an.charge);
      const cCount = an.charge / g, aCount = cat.charge / g;
      const counts = {};
      for (const [z, cnt] of Object.entries(cat.counts)) counts[z] = (counts[z] || 0) + cnt * cCount;
      for (const [z, cnt] of Object.entries(an.counts)) counts[z] = (counts[z] || 0) + cnt * aCount;
      const precip = isInsoluble(cat.key, an.key);
      const existing = speciesList.find(s => countsEqual(s.elementCounts, counts));
      if (existing) return { species: existing, isPrecipitate: precip };

      const catStr = (Object.keys(cat.counts).length > 1 && cCount > 1) ? `(${cat.formula})${toSub(cCount)}` : `${cat.formula}${toSub(cCount)}`;
      const anStr = (Object.keys(an.counts).length > 1 && aCount > 1) ? `(${an.formula})${toSub(aCount)}` : `${an.formula}${toSub(aCount)}`;
      const formula = (cat.key === "H" && an.key === "CH3COO") ? "CH₃COOH" : `${catStr}${anStr}`;
      const name = (cat.key === "H" && an.key === "OH") ? "Water" : `${cat.name} ${an.name}`;
      const sp = materializeSpecies({ id: `ionic_${cat.key}_${an.key}`, formula, name, sub: "", aliases: [], elementCounts: counts });
      return { species: sp, isPrecipitate: precip };
    }

    const METAL_RANK = {
      19: [{ key: "K", formula: "K", name: "Potassium", charge: 1, counts: { 19: 1 } }, 11],
      11: [{ key: "Na", formula: "Na", name: "Sodium", charge: 1, counts: { 11: 1 } }, 10],
      3:  [{ key: "Li", formula: "Li", name: "Lithium", charge: 1, counts: { 3: 1 } }, 9],
      20: [{ key: "Ca", formula: "Ca", name: "Calcium", charge: 2, counts: { 20: 1 } }, 8],
      56: [{ key: "Ba", formula: "Ba", name: "Barium", charge: 2, counts: { 56: 1 } }, 8],
      12: [{ key: "Mg", formula: "Mg", name: "Magnesium", charge: 2, counts: { 12: 1 } }, 7],
      13: [{ key: "Al", formula: "Al", name: "Aluminum", charge: 3, counts: { 13: 1 } }, 6],
      30: [{ key: "Zn", formula: "Zn", name: "Zinc", charge: 2, counts: { 30: 1 } }, 5],
      26: [{ key: "Fe", formula: "Fe", name: "Iron(II)", charge: 2, counts: { 26: 1 } }, 4],
      82: [{ key: "Pb", formula: "Pb", name: "Lead(II)", charge: 2, counts: { 82: 1 } }, 3],
      29: [{ key: "Cu", formula: "Cu", name: "Copper(II)", charge: 2, counts: { 29: 1 } }, 1],
      47: [{ key: "Ag", formula: "Ag", name: "Silver", charge: 1, counts: { 47: 1 } }, 0]
    };
    const RANK_BY_KEY = { K: 11, Na: 10, Li: 9, Ca: 8, Ba: 8, Mg: 7, Al: 6, Zn: 5, Fe: 4, Pb: 3, H: 2, Cu: 1, Ag: 0 };

    function singleElementSpecies(z) {
      const counts = { [z]: 1 };
      const ex = speciesList.find(s => countsEqual(s.elementCounts, counts));
      if (ex) return ex;
      const el = byZ.get(z);
      return materializeSpecies({ id: `elem_${el?.sym || z}`, formula: el?.sym || `X${z}`, name: el?.name || `X${z}`, sub: "", aliases: [], elementCounts: counts });
    }

    function predictReaction(reactants) {
      if (!reactants || !reactants.length) return null;
      const idSet = new Set(reactants.map(r => r.id));

      // 0. Essential acid/salt/hydroxide decompositions & alkene additions
      if (reactants.length === 1 && idSet.has("H2CO3")) {
        return {
          equation: "H₂CO₃ → H₂O + CO₂↑",
          reactionType: "Decomposition",
          conditions: "Room Temperature (Spontaneous in Aqueous Solution)",
          notes: "Carbonic acid is unstable and spontaneously decomposes into water and carbon dioxide gas.",
          reactantCoefficients: { H2CO3: 1 },
          products: [{ species: byID.get("H2O"), coefficient: 1 }, { species: byID.get("CO2"), coefficient: 1 }]
        };
      }
      if (reactants.length === 1) {
        const r0 = reactants[0];
        if (countsEqual(r0.elementCounts, { 19: 1, 17: 1, 8: 3 })) {
          return {
            equation: "2 KClO₃ → 2 KCl + 3 O₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "MnO₂ Catalyst, Heat (Δ)",
            notes: "Potassium chlorate decomposes on heating to produce potassium chloride and oxygen gas.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: resolve("KCl"), coefficient: 2 }, { species: byID.get("O2"), coefficient: 3 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 7: 2, 1: 8, 24: 2, 8: 7 })) {
          return {
            equation: "(NH₄)₂Cr₂O₇ → Cr₂O₃ + N₂↑ + 4 H₂O",
            reactionType: "Thermal Decomposition (Volcano Reaction)",
            conditions: "Ignition / Heat (Δ)",
            notes: "Ammonium dichromate decomposes exothermically into green chromium(III) oxide, nitrogen gas, and steam.",
            reactantCoefficients: { [r0.id]: 1 },
            products: [{ species: resolve("Cr2O3"), coefficient: 1 }, { species: byID.get("N2"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 4 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 26: 1, 8: 3, 1: 3 })) {
          return {
            equation: "2 Fe(OH)₃ → Fe₂O₃ + 3 H₂O",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (Δ)",
            notes: "Iron(III) hydroxide dehydrates upon heating to form iron(III) oxide and water.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: byID.get("Fe2O3"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 3 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 29: 1, 8: 2, 1: 2 })) {
          return {
            equation: "Cu(OH)₂ → CuO + H₂O",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (Δ)",
            notes: "Blue copper(II) hydroxide decomposes upon heating into black copper(II) oxide and water.",
            reactantCoefficients: { [r0.id]: 1 },
            products: [{ species: byID.get("CuO"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 7: 1, 1: 5, 6: 1, 8: 3 })) {
          return {
            equation: "NH₄HCO₃ → NH₃↑ + H₂O + CO₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (> 60 °C)",
            notes: "Ammonium bicarbonate decomposes completely into ammonia, water vapor, and carbon dioxide.",
            reactantCoefficients: { [r0.id]: 1 },
            products: [{ species: byID.get("NH3"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 1 }, { species: byID.get("CO2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 47: 1, 7: 1, 8: 3 })) {
          return {
            equation: "2 AgNO₃ → 2 Ag + 2 NO₂↑ + O₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (> 440 °C)",
            notes: "Silver nitrate decomposes on heating to metallic silver, nitrogen dioxide, and oxygen gas.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: resolve("Ag"), coefficient: 2 }, { species: byID.get("NO2"), coefficient: 2 }, { species: byID.get("O2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 29: 1, 7: 2, 8: 6 })) {
          return {
            equation: "2 Cu(NO₃)₂ → 2 CuO + 4 NO₂↑ + O₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (Δ)",
            notes: "Copper(II) nitrate decomposes into black copper(II) oxide, brown NO₂ gas, and oxygen.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: byID.get("CuO"), coefficient: 2 }, { species: byID.get("NO2"), coefficient: 4 }, { species: byID.get("O2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 82: 1, 7: 2, 8: 6 })) {
          return {
            equation: "2 Pb(NO₃)₂ → 2 PbO + 4 NO₂↑ + O₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (Δ)",
            notes: "Lead(II) nitrate crackles on heating to yield lead(II) oxide, nitrogen dioxide, and oxygen.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: resolve("PbO"), coefficient: 2 }, { species: byID.get("NO2"), coefficient: 4 }, { species: byID.get("O2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 19: 1, 7: 1, 8: 3 })) {
          return {
            equation: "2 KNO₃ → 2 KNO₂ + O₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (> 400 °C)",
            notes: "Potassium nitrate decomposes on strong heating to potassium nitrite and oxygen gas.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: resolve("KNO2"), coefficient: 2 }, { species: byID.get("O2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 11: 1, 7: 1, 8: 3 })) {
          return {
            equation: "2 NaNO₃ → 2 NaNO₂ + O₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (> 380 °C)",
            notes: "Sodium nitrate decomposes on heating to sodium nitrite and oxygen gas.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: resolve("NaNO2"), coefficient: 2 }, { species: byID.get("O2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 12: 1, 6: 1, 8: 3 })) {
          return {
            equation: "MgCO₃ → MgO + CO₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (> 350 °C)",
            notes: "Magnesium carbonate decomposes upon heating into magnesium oxide and carbon dioxide.",
            reactantCoefficients: { [r0.id]: 1 },
            products: [{ species: byID.get("MgO"), coefficient: 1 }, { species: byID.get("CO2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 12: 1, 8: 2, 1: 2 })) {
          return {
            equation: "Mg(OH)₂ → MgO + H₂O",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (> 350 °C)",
            notes: "Magnesium hydroxide dehydrates on heating to form magnesium oxide and steam.",
            reactantCoefficients: { [r0.id]: 1 },
            products: [{ species: byID.get("MgO"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 13: 1, 8: 3, 1: 3 })) {
          return {
            equation: "2 Al(OH)₃ → Al₂O₃ + 3 H₂O",
            reactionType: "Thermal Decomposition",
            conditions: "Calcination (Heat Δ)",
            notes: "Aluminium hydroxide dehydrates upon heating to form alumina and water.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: resolve("Al2O3"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 3 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 7: 2, 1: 8, 6: 1, 8: 3 })) {
          return {
            equation: "(NH₄)₂CO₃ → 2 NH₃↑ + H₂O + CO₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Gentle Heat (> 60 °C)",
            notes: "Ammonium carbonate decomposes completely into ammonia, water, and carbon dioxide.",
            reactantCoefficients: { [r0.id]: 1 },
            products: [{ species: byID.get("NH3"), coefficient: 2 }, { species: byID.get("H2O"), coefficient: 1 }, { species: byID.get("CO2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 20: 1, 1: 2, 6: 2, 8: 6 })) {
          return {
            equation: "Ca(HCO₃)₂ → CaCO₃↓ + H₂O + CO₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Boiling / Heat (Δ)",
            notes: "Calcium bicarbonate decomposes on heating to precipitate calcium carbonate (temporary hardness scale).",
            reactantCoefficients: { [r0.id]: 1 },
            products: [{ species: byID.get("CaCO3"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 1 }, { species: byID.get("CO2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 29: 2, 8: 5, 1: 2, 6: 1 })) {
          return {
            equation: "Cu₂(OH)₂CO₃ → 2 CuO + H₂O + CO₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (Δ)",
            notes: "Basic copper(II) carbonate (malachite) decomposes on heating into black copper(II) oxide, steam, and CO₂.",
            reactantCoefficients: { [r0.id]: 1 },
            products: [{ species: byID.get("CuO"), coefficient: 2 }, { species: byID.get("H2O"), coefficient: 1 }, { species: byID.get("CO2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 26: 1, 16: 1, 8: 4 })) {
          return {
            equation: "2 FeSO₄ → Fe₂O₃ + SO₂↑ + SO₃↑",
            reactionType: "Thermal Decomposition",
            conditions: "Strong Heat (Δ)",
            notes: "Anhydrous iron(II) sulfate decomposes on strong heating into iron(III) oxide, sulfur dioxide, and sulfur trioxide.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: byID.get("Fe2O3"), coefficient: 1 }, { species: byID.get("SO2"), coefficient: 1 }, { species: byID.get("SO3"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 7: 2, 1: 4, 8: 2 })) {
          return {
            equation: "NH₄NO₂ → N₂↑ + 2 H₂O",
            reactionType: "Thermal Decomposition (Redox)",
            conditions: "Gentle Heat (~70 °C)",
            notes: "Ammonium nitrite decomposes cleanly into nitrogen gas and water.",
            reactantCoefficients: { [r0.id]: 1 },
            products: [{ species: byID.get("N2"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 2 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 47: 2, 8: 1 })) {
          return {
            equation: "2 Ag₂O → 4 Ag + O₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (> 200 °C)",
            notes: "Silver(I) oxide decomposes on gentle heating to metallic silver and oxygen gas.",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: resolve("Ag"), coefficient: 4 }, { species: byID.get("O2"), coefficient: 1 }]
          };
        }
        if (countsEqual(r0.elementCounts, { 80: 1, 8: 1 })) {
          return {
            equation: "2 HgO → 2 Hg + O₂↑",
            reactionType: "Thermal Decomposition",
            conditions: "Heat (> 400 °C)",
            notes: "Mercury(II) oxide decomposes on heating into liquid mercury and oxygen gas (Priestley's experiment).",
            reactantCoefficients: { [r0.id]: 2 },
            products: [{ species: resolve("Hg"), coefficient: 2 }, { species: byID.get("O2"), coefficient: 1 }]
          };
        }
      }
      if (reactants.length === 2 && idSet.has("C2H4") && idSet.has("Br2")) {
        const prod = resolve("1,2-dibromoethane");
        return {
          equation: "C₂H₄ + Br₂ → C₂H₄Br₂",
          reactionType: "Electrophilic Addition (Halogenation)",
          conditions: "Room Temperature (Bromine Water Test)",
          notes: "Bromine adds across the C=C double bond of ethene, decolorizing orange-brown bromine water.",
          reactantCoefficients: { C2H4: 1, Br2: 1 },
          products: [{ species: prod, coefficient: 1 }]
        };
      }
      if (reactants.length === 2 && idSet.has("C2H4") && idSet.has("HCl")) {
        const prod = resolve("chloroethane");
        return {
          equation: "C₂H₄ + HCl → C₂H₅Cl",
          reactionType: "Electrophilic Addition (Hydrohalogenation)",
          conditions: "Room Temperature",
          notes: "Hydrogen chloride adds across the C=C double bond of ethene to form chloroethane.",
          reactantCoefficients: { C2H4: 1, HCl: 1 },
          products: [{ species: prod, coefficient: 1 }]
        };
      }

      // 1. Curated
      for (const rx of curatedList) {
        if (rx.reactants.length === idSet.size && rx.reactants.every(id => idSet.has(id))) {
          return {
            equation: rx.eq,
            reactionType: rx.type,
            conditions: rx.cond,
            notes: rx.notes,
            reactantCoefficients: rx.rCoeffs,
            products: rx.products.map(p => ({ species: byID.get(p.id) || resolve(p.id), coefficient: p.coeff })).filter(p => p.species)
          };
        }
      }

      // 1b. Essential Oxide + Acid/Base/Water, Peroxide, Sulfite/Sulfide + Acid, & Organic Additions
      if (reactants.length === 2) {
        const findByCounts = c => reactants.find(r => countsEqual(r.elementCounts, c));
        const hasWater = findByCounts({ 1: 2, 8: 1 });
        const hasHCl = findByCounts({ 1: 1, 17: 1 });
        const hasNaOH = findByCounts({ 11: 1, 8: 1, 1: 1 });
        const hasCO2 = findByCounts({ 6: 1, 8: 2 });
        const hasSO2 = findByCounts({ 16: 1, 8: 2 });
        const mkOut = (eq, type, cond, notes, rCoeffs, prods) => ({
          equation: eq, reactionType: type, conditions: cond, notes,
          reactantCoefficients: rCoeffs,
          products: prods.map(([sp, coeff]) => ({ species: typeof sp === "string" ? (byID.get(sp) || resolve(sp)) : sp, coefficient: coeff }))
        });
        const al2o3 = findByCounts({ 13: 2, 8: 3 });
        if (al2o3 && hasHCl) return mkOut(`${al2o3.formula} + 6 ${hasHCl.formula} → 2 AlCl₃ + 3 H₂O`, "Amphoteric Oxide + Acid", "Aqueous", "Aluminium oxide reacts with hydrochloric acid to form aluminium chloride and water.", { [al2o3.id]: 1, [hasHCl.id]: 6 }, [["AlCl3", 2], ["H2O", 3]]);
        if (al2o3 && hasNaOH) {
          const naalo2 = resolve("NaAlO2");
          return mkOut(`${al2o3.formula} + 2 ${hasNaOH.formula} → 2 NaAlO₂ + H₂O`, "Amphoteric Oxide + Strong Base", "Concentrated NaOH, Heat", "Amphoteric aluminium oxide dissolves in strong base to form sodium aluminate and water.", { [al2o3.id]: 1, [hasNaOH.id]: 2 }, [[naalo2, 2], ["H2O", 1]]);
        }
        const zno = findByCounts({ 30: 1, 8: 1 });
        if (zno && hasHCl) return mkOut(`${zno.formula} + 2 ${hasHCl.formula} → ZnCl₂ + H₂O`, "Acid–Base (Oxide + Acid)", "Aqueous", "Zinc oxide reacts with hydrochloric acid to yield zinc chloride and water.", { [zno.id]: 1, [hasHCl.id]: 2 }, [["ZnCl2", 1], ["H2O", 1]]);
        if (hasCO2 && hasNaOH) return mkOut(`${hasCO2.formula} + 2 ${hasNaOH.formula} → Na₂CO₃ + H₂O`, "Acidic Oxide + Base", "Aqueous", "Carbon dioxide is absorbed by sodium hydroxide solution to form sodium carbonate.", { [hasCO2.id]: 1, [hasNaOH.id]: 2 }, [["Na2CO3", 1], ["H2O", 1]]);
        if (hasSO2 && hasNaOH) {
          const na2so3 = resolve("Na2SO3");
          return mkOut(`${hasSO2.formula} + 2 ${hasNaOH.formula} → Na₂SO₃ + H₂O`, "Acidic Oxide + Base", "Aqueous", "Sulfur dioxide reacts with sodium hydroxide to form sodium sulfite and water.", { [hasSO2.id]: 1, [hasNaOH.id]: 2 }, [[na2so3, 1], ["H2O", 1]]);
        }
        const no2 = findByCounts({ 7: 1, 8: 2 });
        if (no2 && hasWater) return mkOut(`3 ${no2.formula} + ${hasWater.formula} → 2 HNO₃ + NO`, "Disproportionation (Redox)", "Room Temperature", "Nitrogen dioxide disproportionates in water to form nitric acid and nitric oxide.", { [no2.id]: 3, [hasWater.id]: 1 }, [["HNO3", 2], ["NO", 1]]);
        const na2o = findByCounts({ 11: 2, 8: 1 });
        if (na2o && hasWater) return mkOut(`${na2o.formula} + ${hasWater.formula} → 2 NaOH`, "Basic Oxide + Water", "Exothermic", "Sodium oxide reacts vigorously with water to form sodium hydroxide.", { [na2o.id]: 1, [hasWater.id]: 1 }, [["NaOH", 2]]);
        const na2o2 = findByCounts({ 11: 2, 8: 2 });
        if (na2o2 && hasWater) return mkOut(`2 ${na2o2.formula} + 2 ${hasWater.formula} → 4 NaOH + O₂↑`, "Peroxide + Water (Redox)", "Room Temperature", "Sodium peroxide reacts with water to produce sodium hydroxide and oxygen gas.", { [na2o2.id]: 2, [hasWater.id]: 2 }, [["NaOH", 4], ["O2", 1]]);
        if (na2o2 && hasCO2) return mkOut(`2 ${na2o2.formula} + 2 ${hasCO2.formula} → 2 Na₂CO₃ + O₂↑`, "Peroxide + CO₂ (Redox)", "Room Temperature", "Sodium peroxide absorbs CO₂ and releases O₂ (used in breathing apparatus).", { [na2o2.id]: 2, [hasCO2.id]: 2 }, [["Na2CO3", 2], ["O2", 1]]);
        const fes = findByCounts({ 26: 1, 16: 1 });
        if (fes && hasHCl) {
          const h2s = resolve("H2S");
          return mkOut(`${fes.formula} + 2 ${hasHCl.formula} → FeCl₂ + H₂S↑`, "Double Displacement / Gas Evolution", "Aqueous", "Iron(II) sulfide reacts with hydrochloric acid to evolve hydrogen sulfide gas.", { [fes.id]: 1, [hasHCl.id]: 2 }, [["FeCl2", 1], [h2s, 1]]);
        }
        const na2so3 = findByCounts({ 11: 2, 16: 1, 8: 3 });
        if (na2so3 && hasHCl) return mkOut(`${na2so3.formula} + 2 ${hasHCl.formula} → 2 NaCl + H₂O + SO₂↑`, "Double Displacement / Gas Evolution", "Aqueous", "Sodium sulfite reacts with hydrochloric acid to evolve sulfur dioxide gas.", { [na2so3.id]: 1, [hasHCl.id]: 2 }, [["NaCl", 2], ["H2O", 1], ["SO2", 1]]);
        const etoh = findByCounts({ 6: 2, 1: 6, 8: 1 });
        const naElem = findByCounts({ 11: 1 });
        if (etoh && naElem) {
          const etona = materializeSpecies({ id: "C2H5ONa", formula: "C₂H₅ONa", name: "Sodium Ethoxide", sub: "", aliases: [], elementCounts: { 6: 2, 1: 5, 8: 1, 11: 1 } });
          return mkOut(`2 ${etoh.formula} + 2 ${naElem.formula} → 2 C₂H₅ONa + H₂↑`, "Alcohol + Alkali Metal (Redox)", "Room Temperature", "Sodium reacts with ethanol to form sodium ethoxide and hydrogen gas.", { [etoh.id]: 2, [naElem.id]: 2 }, [[etona, 2], ["H2", 1]]);
        }
        const c2h2 = findByCounts({ 6: 2, 1: 2 });
        const br2 = findByCounts({ 35: 2 });
        if (c2h2 && br2) {
          const prod = resolve("1,1,2,2-tetrabromoethane");
          return mkOut(`${c2h2.formula} + 2 ${br2.formula} → C₂H₂Br₄`, "Electrophilic Addition (Alkyne Bromination)", "Room Temperature", "Ethyne adds two equivalents of bromine across its triple bond to form 1,1,2,2-tetrabromoethane.", { [c2h2.id]: 1, [br2.id]: 2 }, [[prod, 1]]);
        }
        if (zno && hasNaOH) {
          const na2zno2 = materializeSpecies({ id: "Na2ZnO2", formula: "Na₂ZnO₂", name: "Sodium Zincate", sub: "", aliases: [], elementCounts: { 11: 2, 30: 1, 8: 2 } });
          return mkOut(`${zno.formula} + 2 ${hasNaOH.formula} → Na₂ZnO₂ + H₂O`, "Amphoteric Oxide + Strong Base", "Concentrated NaOH, Heat", "Amphoteric zinc oxide dissolves in strong base to form sodium zincate and water.", { [zno.id]: 1, [hasNaOH.id]: 2 }, [[na2zno2, 1], ["H2O", 1]]);
        }
        const fecl3 = findByCounts({ 26: 1, 17: 3 });
        const feElem = findByCounts({ 26: 1 });
        if (feElem && fecl3) return mkOut(`${feElem.formula} + 2 ${fecl3.formula} → 3 FeCl₂`, "Redox (Comproportionation)", "Aqueous", "Iron reduces iron(III) chloride to iron(II) chloride.", { [feElem.id]: 1, [fecl3.id]: 2 }, [["FeCl2", 3]]);
        const cuElem = findByCounts({ 29: 1 });
        if (cuElem && fecl3) return mkOut(`${cuElem.formula} + 2 ${fecl3.formula} → CuCl₂ + 2 FeCl₂`, "Redox (Copper Etching)", "Aqueous", "Iron(III) chloride oxidizes metallic copper to copper(II) chloride.", { [cuElem.id]: 1, [fecl3.id]: 2 }, [["CuCl2", 1], ["FeCl2", 2]]);
        const fecl2 = findByCounts({ 26: 1, 17: 2 });
        const cl2 = findByCounts({ 17: 2 });
        if (fecl2 && cl2) {
          const fecl3Prod = resolve("FeCl3");
          return mkOut(`2 ${fecl2.formula} + ${cl2.formula} → 2 FeCl₃`, "Redox (Oxidation)", "Aqueous / Gas Bubbling", "Chlorine gas oxidizes iron(II) chloride to iron(III) chloride.", { [fecl2.id]: 2, [cl2.id]: 1 }, [[fecl3Prod, 2]]);
        }
        const nahco3 = findByCounts({ 11: 1, 1: 1, 6: 1, 8: 3 });
        if (nahco3 && hasNaOH) return mkOut(`${nahco3.formula} + ${hasNaOH.formula} → Na₂CO₃ + H₂O`, "Acid–Base Neutralization", "Aqueous", "Sodium hydrogen carbonate reacts with sodium hydroxide to form sodium carbonate and water.", { [nahco3.id]: 1, [hasNaOH.id]: 1 }, [["Na2CO3", 1], ["H2O", 1]]);
        const lihReact = findByCounts({ 3: 1, 1: 1 });
        if (lihReact && hasWater) return mkOut(`${lihReact.formula} + ${hasWater.formula} → LiOH + H₂↑`, "Hydride Hydrolysis (Redox)", "Room Temperature", "Lithium hydride reacts vigorously with water to produce lithium hydroxide and hydrogen gas.", { [lihReact.id]: 1, [hasWater.id]: 1 }, [[resolve("LiOH"), 1], ["H2", 1]]);
        const nah = findByCounts({ 11: 1, 1: 1 });
        if (nah && hasWater) return mkOut(`${nah.formula} + ${hasWater.formula} → NaOH + H₂↑`, "Hydride Hydrolysis (Redox)", "Room Temperature", "Sodium hydride reacts vigorously with water to produce sodium hydroxide and hydrogen gas.", { [nah.id]: 1, [hasWater.id]: 1 }, [["NaOH", 1], ["H2", 1]]);
        const khReact = findByCounts({ 19: 1, 1: 1 });
        if (khReact && hasWater) return mkOut(`${khReact.formula} + ${hasWater.formula} → KOH + H₂↑`, "Hydride Hydrolysis (Redox)", "Room Temperature", "Potassium hydride reacts violently with water to produce potassium hydroxide and hydrogen gas.", { [khReact.id]: 1, [hasWater.id]: 1 }, [[resolve("KOH"), 1], ["H2", 1]]);
        const cah2 = findByCounts({ 20: 1, 1: 2 });
        if (cah2 && hasWater) return mkOut(`${cah2.formula} + 2 ${hasWater.formula} → Ca(OH)₂ + 2 H₂↑`, "Hydride Hydrolysis (Redox)", "Room Temperature", "Calcium hydride reacts with water to produce calcium hydroxide and hydrogen gas.", { [cah2.id]: 1, [hasWater.id]: 2 }, [["Ca(OH)2", 1], ["H2", 2]]);
        const li2o = findByCounts({ 3: 2, 8: 1 });
        if (li2o && hasWater) return mkOut(`${li2o.formula} + ${hasWater.formula} → 2 LiOH`, "Basic Oxide + Water", "Exothermic", "Lithium oxide reacts with water to form lithium hydroxide.", { [li2o.id]: 1, [hasWater.id]: 1 }, [[resolve("LiOH"), 2]]);
        if (li2o && hasHCl) return mkOut(`${li2o.formula} + 2 ${hasHCl.formula} → 2 LiCl + H₂O`, "Acid–Base (Basic Oxide + Acid)", "Aqueous", "Lithium oxide reacts with hydrochloric acid to form lithium chloride and water.", { [li2o.id]: 1, [hasHCl.id]: 2 }, [[resolve("LiCl"), 2], ["H2O", 1]]);
        const k2oAcid = findByCounts({ 19: 2, 8: 1 });
        if (k2oAcid && hasHCl) return mkOut(`${k2oAcid.formula} + 2 ${hasHCl.formula} → 2 KCl + H₂O`, "Acid–Base (Basic Oxide + Acid)", "Aqueous", "Potassium oxide reacts with hydrochloric acid to form potassium chloride and water.", { [k2oAcid.id]: 1, [hasHCl.id]: 2 }, [[resolve("KCl"), 2], ["H2O", 1]]);
        const baoAcid = findByCounts({ 56: 1, 8: 1 });
        if (baoAcid && hasHCl) return mkOut(`${baoAcid.formula} + 2 ${hasHCl.formula} → BaCl₂ + H₂O`, "Acid–Base (Basic Oxide + Acid)", "Aqueous", "Barium oxide reacts with hydrochloric acid to form barium chloride and water.", { [baoAcid.id]: 1, [hasHCl.id]: 2 }, [[resolve("BaCl2"), 1], ["H2O", 1]]);
        const feo = findByCounts({ 26: 1, 8: 1 });
        if (feo && hasHCl) return mkOut(`${feo.formula} + 2 ${hasHCl.formula} → FeCl₂ + H₂O`, "Acid–Base (Basic Oxide + Acid)", "Aqueous", "Iron(II) oxide dissolves in hydrochloric acid to form iron(II) chloride and water.", { [feo.id]: 1, [hasHCl.id]: 2 }, [["FeCl2", 1], ["H2O", 1]]);
        const n2o5 = findByCounts({ 7: 2, 8: 5 });
        if (n2o5 && hasWater) return mkOut(`${n2o5.formula} + ${hasWater.formula} → 2 HNO₃`, "Acidic Oxide + Water", "Room Temperature", "Dinitrogen pentoxide reacts with water to form nitric acid.", { [n2o5.id]: 1, [hasWater.id]: 1 }, [["HNO3", 2]]);
        const kmno4 = findByCounts({ 19: 1, 25: 1, 8: 4 });
        if (kmno4 && hasHCl) {
          const kcl = resolve("KCl"), mncl2 = resolve("MnCl2");
          return mkOut(`2 ${kmno4.formula} + 16 ${hasHCl.formula} → 2 KCl + 2 MnCl₂ + 5 Cl₂↑ + 8 H₂O`, "Redox (Chlorine Gas Preparation)", "Conc. HCl, Room Temp", "Potassium permanganate oxidizes concentrated hydrochloric acid to evolve chlorine gas.", { [kmno4.id]: 2, [hasHCl.id]: 16 }, [[kcl, 2], [mncl2, 2], ["Cl2", 5], ["H2O", 8]]);
        }
        const hno3 = findByCounts({ 1: 1, 7: 1, 8: 3 });
        if (cuElem && hno3) {
          const cuno32 = resolve("Cu(NO3)2");
          return mkOut(`${cuElem.formula} + 4 ${hno3.formula} → Cu(NO₃)₂ + 2 NO₂↑ + 2 H₂O`, "Redox (Oxidizing Acid)", "Conc. HNO₃", "Copper reacts with concentrated nitric acid to form copper(II) nitrate, brown NO₂ gas, and water.", { [cuElem.id]: 1, [hno3.id]: 4 }, [[cuno32, 1], ["NO2", 2], ["H2O", 2]]);
        }
        const cuo = findByCounts({ 29: 1, 8: 1 });
        const h2so4 = findByCounts({ 1: 2, 16: 1, 8: 4 });
        if (cuo && h2so4) return mkOut(`${cuo.formula} + ${h2so4.formula} → CuSO₄ + H₂O`, "Acid–Base (Oxide + Acid)", "Warm Aqueous", "Copper(II) oxide dissolves in sulfuric acid to form blue copper(II) sulfate solution.", { [cuo.id]: 1, [h2so4.id]: 1 }, [["CuSO4", 1], ["H2O", 1]]);
        const fe2o3 = findByCounts({ 26: 2, 8: 3 });
        if (fe2o3 && hasHCl) {
          const fecl3Prod = resolve("FeCl3");
          return mkOut(`${fe2o3.formula} + 6 ${hasHCl.formula} → 2 FeCl₃ + 3 H₂O`, "Acid–Base (Rust Removal)", "Aqueous", "Iron(III) oxide reacts with hydrochloric acid to form yellow-brown iron(III) chloride solution.", { [fe2o3.id]: 1, [hasHCl.id]: 6 }, [[fecl3Prod, 2], ["H2O", 3]]);
        }
        const nh3 = findByCounts({ 7: 1, 1: 3 });
        if (nh3 && h2so4) {
          const nh42so4 = resolve("(NH4)2SO4");
          return mkOut(`2 ${nh3.formula} + ${h2so4.formula} → (NH₄)₂SO₄`, "Acid–Base Neutralization (Synthesis)", "Aqueous / Gas", "Ammonia reacts with sulfuric acid to form ammonium sulfate fertilizer.", { [nh3.id]: 2, [h2so4.id]: 1 }, [[nh42so4, 1]]);
        }
        if (nh3 && hno3) {
          const nh4no3 = resolve("NH4NO3");
          return mkOut(`${nh3.formula} + ${hno3.formula} → NH₄NO₃`, "Acid–Base Neutralization (Synthesis)", "Aqueous / Gas", "Ammonia reacts with nitric acid to form ammonium nitrate.", { [nh3.id]: 1, [hno3.id]: 1 }, [[nh4no3, 1]]);
        }
        const mno2 = findByCounts({ 25: 1, 8: 2 });
        if (mno2 && hasHCl) {
          const mncl2 = resolve("MnCl2");
          return mkOut(`${mno2.formula} + 4 ${hasHCl.formula} → MnCl₂ + Cl₂↑ + 2 H₂O`, "Redox (Chlorine Gas Preparation)", "Conc. HCl, Heat (Δ)", "Manganese(IV) dioxide oxidizes concentrated hydrochloric acid to produce chlorine gas.", { [mno2.id]: 1, [hasHCl.id]: 4 }, [[mncl2, 1], ["Cl2", 1], ["H2O", 2]]);
        }
        const k2cr2o7 = findByCounts({ 19: 2, 24: 2, 8: 7 });
        if (k2cr2o7 && hasHCl) {
          const kcl = resolve("KCl"), crcl3 = resolve("CrCl3");
          return mkOut(`${k2cr2o7.formula} + 14 ${hasHCl.formula} → 2 KCl + 2 CrCl₃ + 3 Cl₂↑ + 7 H₂O`, "Redox (Oxidizing Agent)", "Conc. HCl, Heat", "Potassium dichromate oxidizes concentrated hydrochloric acid to chromium(III) chloride and chlorine gas.", { [k2cr2o7.id]: 1, [hasHCl.id]: 14 }, [[kcl, 2], [crcl3, 2], ["Cl2", 3], ["H2O", 7]]);
        }
        const aloh3 = findByCounts({ 13: 1, 8: 3, 1: 3 });
        if (aloh3 && hasNaOH) {
          const naalo2 = resolve("NaAlO2");
          return mkOut(`${aloh3.formula} + ${hasNaOH.formula} → NaAlO₂ + 2 H₂O`, "Amphoteric Hydroxide + Strong Base", "Aqueous", "Amphoteric aluminium hydroxide dissolves in sodium hydroxide to form sodium aluminate and water.", { [aloh3.id]: 1, [hasNaOH.id]: 1 }, [[naalo2, 1], ["H2O", 2]]);
        }
        const na2s2o3 = findByCounts({ 11: 2, 16: 2, 8: 3 });
        if (na2s2o3 && hasHCl) {
          return mkOut(`${na2s2o3.formula} + 2 ${hasHCl.formula} → 2 NaCl + SO₂↑ + S↓ + H₂O`, "Disproportionation / Clock Reaction", "Aqueous", "Sodium thiosulfate reacts with acid to precipitate colloidal sulfur and evolve sulfur dioxide.", { [na2s2o3.id]: 1, [hasHCl.id]: 2 }, [["NaCl", 2], ["SO2", 1], ["S", 1], ["H2O", 1]]);
        }
        const h2s = findByCounts({ 1: 2, 16: 1 });
        if (h2s && hasSO2) return mkOut(`2 ${h2s.formula} + ${hasSO2.formula} → 3 S↓ + 2 H₂O`, "Comproportionation (Redox)", "Room Temperature", "Hydrogen sulfide and sulfur dioxide undergo redox comproportionation to form elemental sulfur and water.", { [h2s.id]: 2, [hasSO2.id]: 1 }, [["S", 3], ["H2O", 2]]);
        const o2 = findByCounts({ 8: 2 });
        if (h2s && o2) return mkOut(`2 ${h2s.formula} + 3 ${o2.formula} → 2 SO₂↑ + 2 H₂O`, "Complete Combustion", "Ignition", "Hydrogen sulfide burns in excess oxygen to form sulfur dioxide and water.", { [h2s.id]: 2, [o2.id]: 3 }, [["SO2", 2], ["H2O", 2]]);
        const cao = findByCounts({ 20: 1, 8: 1 });
        if (cao && hasCO2) return mkOut(`${cao.formula} + ${hasCO2.formula} → CaCO₃`, "Basic Oxide + Acidic Oxide", "Heat / Carbonation", "Calcium oxide absorbs carbon dioxide to form calcium carbonate.", { [cao.id]: 1, [hasCO2.id]: 1 }, [["CaCO3", 1]]);
        if (hasSO2 && hasWater) {
          const h2so3 = resolve("H2SO3");
          return mkOut(`${hasSO2.formula} + ${hasWater.formula} → H₂SO₃`, "Acidic Oxide + Water", "Aqueous", "Sulfur dioxide dissolves in water to form weak sulfurous acid.", { [hasSO2.id]: 1, [hasWater.id]: 1 }, [[h2so3, 1]]);
        }
        const fes2 = findByCounts({ 26: 1, 16: 2 });
        if (fes2 && o2) return mkOut(`4 ${fes2.formula} + 11 ${o2.formula} → 2 Fe₂O₃ + 8 SO₂↑`, "Sulfide Roasting (Contact Process)", "High Heat (Δ)", "Pyrite is roasted in air to produce iron(III) oxide and sulfur dioxide for sulfuric acid production.", { [fes2.id]: 4, [o2.id]: 11 }, [["Fe2O3", 2], ["SO2", 8]]);
        const naclo = findByCounts({ 11: 1, 17: 1, 8: 1 });
        if (naclo && hasHCl) return mkOut(`${naclo.formula} + 2 ${hasHCl.formula} → NaCl + Cl₂↑ + H₂O`, "Comproportionation (Redox)", "Room Temperature", "Sodium hypochlorite reacts with hydrochloric acid to release toxic chlorine gas.", { [naclo.id]: 1, [hasHCl.id]: 2 }, [["NaCl", 1], ["Cl2", 1], ["H2O", 1]]);
        if (na2o && hasCO2) return mkOut(`${na2o.formula} + ${hasCO2.formula} → Na₂CO₃`, "Basic Oxide + Acidic Oxide", "Room Temperature / Heat", "Sodium oxide reacts with carbon dioxide to form sodium carbonate.", { [na2o.id]: 1, [hasCO2.id]: 1 }, [["Na2CO3", 1]]);
        const baoh2 = findByCounts({ 56: 1, 8: 2, 1: 2 });
        if (baoh2 && hasCO2) {
          const baco3 = resolve("BaCO3");
          return mkOut(`${baoh2.formula} + ${hasCO2.formula} → BaCO₃↓ + H₂O`, "Precipitation / Acid–Base", "Aqueous", "Carbon dioxide turns barium hydroxide solution cloudy by precipitating barium carbonate.", { [baoh2.id]: 1, [hasCO2.id]: 1 }, [[baco3, 1], ["H2O", 1]]);
        }
        if (cuElem && h2so4) {
          return mkOut(`${cuElem.formula} + 2 ${h2so4.formula} → CuSO₄ + SO₂↑ + 2 H₂O`, "Redox (Oxidizing Acid)", "Conc. H₂SO₄, Heat (Δ)", "Copper reduces hot concentrated sulfuric acid to sulfur dioxide gas.", { [cuElem.id]: 1, [h2so4.id]: 2 }, [["CuSO4", 1], ["SO2", 1], ["H2O", 2]]);
        }
        const cElem = findByCounts({ 6: 1 });
        if (cElem && h2so4) {
          return mkOut(`${cElem.formula} + 2 ${h2so4.formula} → CO₂↑ + 2 SO₂↑ + 2 H₂O`, "Redox (Oxidizing Acid)", "Conc. H₂SO₄, Heat (Δ)", "Carbon is oxidized by hot concentrated sulfuric acid to carbon dioxide and sulfur dioxide.", { [cElem.id]: 1, [h2so4.id]: 2 }, [["CO2", 1], ["SO2", 2], ["H2O", 2]]);
        }
        if (cElem && hno3) {
          return mkOut(`${cElem.formula} + 4 ${hno3.formula} → CO₂↑ + 4 NO₂↑ + 2 H₂O`, "Redox (Oxidizing Acid)", "Conc. HNO₃, Heat (Δ)", "Hot concentrated nitric acid oxidizes carbon to carbon dioxide and nitrogen dioxide.", { [cElem.id]: 1, [hno3.id]: 4 }, [["CO2", 1], ["NO2", 4], ["H2O", 2]]);
        }
        const sElem = findByCounts({ 16: 1 });
        if (sElem && hno3) {
          return mkOut(`${sElem.formula} + 6 ${hno3.formula} → H₂SO₄ + 6 NO₂↑ + 2 H₂O`, "Redox (Oxidizing Acid)", "Conc. HNO₃, Heat (Δ)", "Concentrated nitric acid oxidizes sulfur to sulfuric acid and brown NO₂ gas.", { [sElem.id]: 1, [hno3.id]: 6 }, [["H2SO4", 1], ["NO2", 6], ["H2O", 2]]);
        }
        const agElem = findByCounts({ 47: 1 });
        if (agElem && hno3) {
          return mkOut(`${agElem.formula} + 2 ${hno3.formula} → AgNO₃ + NO₂↑ + H₂O`, "Redox (Oxidizing Acid)", "Conc. HNO₃", "Silver dissolves in concentrated nitric acid to form silver nitrate, nitrogen dioxide, and water.", { [agElem.id]: 1, [hno3.id]: 2 }, [["AgNO3", 1], ["NO2", 1], ["H2O", 1]]);
        }
        const znElem = findByCounts({ 30: 1 });
        if (znElem && hno3) {
          const znno32 = resolve("Zn(NO3)2");
          return mkOut(`${znElem.formula} + 4 ${hno3.formula} → Zn(NO₃)₂ + 2 NO₂↑ + 2 H₂O`, "Redox (Oxidizing Acid)", "Conc. HNO₃", "Zinc reacts with concentrated nitric acid to form zinc nitrate, nitrogen dioxide, and water.", { [znElem.id]: 1, [hno3.id]: 4 }, [[znno32, 1], ["NO2", 2], ["H2O", 2]]);
        }
        const na2sio3 = findByCounts({ 11: 2, 14: 1, 8: 3 });
        if (na2sio3 && hasHCl) {
          const h2sio3 = resolve("H2SiO3");
          return mkOut(`${na2sio3.formula} + 2 ${hasHCl.formula} → 2 NaCl + H₂SiO₃↓`, "Double Displacement / Precipitation", "Aqueous", "Sodium silicate reacts with hydrochloric acid to precipitate gelatinous silicic acid.", { [na2sio3.id]: 1, [hasHCl.id]: 2 }, [["NaCl", 2], [h2sio3, 1]]);
        }
        if (na2o2 && hasHCl) {
          return mkOut(`2 ${na2o2.formula} + 4 ${hasHCl.formula} → 4 NaCl + 2 H₂O + O₂↑`, "Peroxide + Acid (Redox)", "Room Temperature", "Sodium peroxide reacts with hydrochloric acid to form sodium chloride, water, and oxygen gas.", { [na2o2.id]: 2, [hasHCl.id]: 4 }, [["NaCl", 4], ["H2O", 2], ["O2", 1]]);
        }
        const caclo2 = findByCounts({ 20: 1, 17: 2, 8: 2 });
        if (caclo2 && hasHCl) {
          return mkOut(`${caclo2.formula} + 4 ${hasHCl.formula} → CaCl₂ + 2 Cl₂↑ + 2 H₂O`, "Comproportionation (Redox)", "Room Temperature", "Bleaching powder reacts with hydrochloric acid to release chlorine gas.", { [caclo2.id]: 1, [hasHCl.id]: 4 }, [["CaCl2", 1], ["Cl2", 2], ["H2O", 2]]);
        }
        const na2co3 = findByCounts({ 11: 2, 6: 1, 8: 3 });
        const sio2 = findByCounts({ 14: 1, 8: 2 });
        if (na2co3 && sio2) {
          const na2sio3Prod = resolve("Na2SiO3");
          return mkOut(`${na2co3.formula} + ${sio2.formula} → Na₂SiO₃ + CO₂↑`, "Silicate Glass Synthesis (High-Temp)", "High Heat (> 1000 °C)", "Silicon dioxide displaces carbon dioxide from molten sodium carbonate to form sodium silicate.", { [na2co3.id]: 1, [sio2.id]: 1 }, [[na2sio3Prod, 1], ["CO2", 1]]);
        }
        const caco3 = findByCounts({ 20: 1, 6: 1, 8: 3 });
        if (caco3 && sio2) {
          const casio3 = resolve("CaSiO3");
          return mkOut(`${caco3.formula} + ${sio2.formula} → CaSiO₃ + CO₂↑`, "Silicate Slag / Glass Synthesis", "High Heat (> 1000 °C)", "Calcium carbonate reacts with silica at high temperature to form calcium silicate and carbon dioxide.", { [caco3.id]: 1, [sio2.id]: 1 }, [[casio3, 1], ["CO2", 1]]);
        }
        if (no2 && hasNaOH) {
          const nano2 = resolve("NaNO2");
          return mkOut(`2 ${no2.formula} + 2 ${hasNaOH.formula} → NaNO₃ + NaNO₂ + H₂O`, "Disproportionation (Redox)", "Aqueous", "Nitrogen dioxide disproportionates in sodium hydroxide solution to form sodium nitrate and sodium nitrite.", { [no2.id]: 2, [hasNaOH.id]: 2 }, [["NaNO3", 1], [nano2, 1], ["H2O", 1]]);
        }
        const siElem = findByCounts({ 14: 1 });
        if (siElem && hasNaOH) {
          const na4sio4Prod = resolve("Na4SiO4");
          return mkOut(`${siElem.formula} + 4 ${hasNaOH.formula} → Na₄SiO₄ + 2 H₂↑`, "Metalloid + Strong Base (Redox)", "Molten / Concentrated NaOH", "Silicon reacts with sodium hydroxide to form sodium orthosilicate and hydrogen gas.", { [siElem.id]: 1, [hasNaOH.id]: 4 }, [[na4sio4Prod, 1], ["H2", 2]]);
        }
        const hf = findByCounts({ 1: 1, 9: 1 });
        if (sio2 && hf) {
          const sif4 = resolve("SiF4");
          return mkOut(`${sio2.formula} + 4 ${hf.formula} → SiF₄↑ + 2 H₂O`, "Glass Etching (Oxide + HF)", "Room Temperature", "Hydrofluoric acid attacks silicon dioxide to form volatile silicon tetrafluoride gas and water.", { [sio2.id]: 1, [hf.id]: 4 }, [[sif4, 1], ["H2O", 2]]);
        }
        if (sio2 && hasNaOH) {
          const na2sio3Prod = resolve("Na2SiO3");
          return mkOut(`${sio2.formula} + 2 ${hasNaOH.formula} → Na₂SiO₃ + H₂O`, "Acidic Oxide + Strong Base", "Concentrated NaOH, Heat", "Silicon dioxide slowly dissolves in hot concentrated sodium hydroxide to form sodium silicate.", { [sio2.id]: 1, [hasNaOH.id]: 2 }, [[na2sio3Prod, 1], ["H2O", 1]]);
        }
        const fe3o4 = findByCounts({ 26: 3, 8: 4 });
        if (fe3o4 && hasHCl) {
          const fecl3Prod = resolve("FeCl3");
          return mkOut(`${fe3o4.formula} + 8 ${hasHCl.formula} → FeCl₂ + 2 FeCl₃ + 4 H₂O`, "Mixed-Valence Oxide + Acid", "Warm Aqueous", "Magnetite dissolves in hydrochloric acid to form both iron(II) and iron(III) chlorides.", { [fe3o4.id]: 1, [hasHCl.id]: 8 }, [["FeCl2", 1], [fecl3Prod, 2], ["H2O", 4]]);
        }
        const co = findByCounts({ 6: 1, 8: 1 });
        if (fe3o4 && co) {
          return mkOut(`${fe3o4.formula} + 4 ${co.formula} → 3 Fe + 4 CO₂↑`, "Blast Furnace Reduction", "High Heat (Δ)", "Carbon monoxide reduces magnetite to metallic iron and carbon dioxide.", { [fe3o4.id]: 1, [co.id]: 4 }, [["Fe", 3], ["CO2", 4]]);
        }
        const cr2o3 = findByCounts({ 24: 2, 8: 3 });
        const alElem = findByCounts({ 13: 1 });
        if (cr2o3 && alElem) {
          const cr = resolve("Cr");
          return mkOut(`${cr2o3.formula} + 2 ${alElem.formula} → 2 Cr + Al₂O₃`, "Aluminothermic Reduction (Thermite)", "Ignition", "Aluminium reduces chromium(III) oxide to metallic chromium and alumina.", { [cr2o3.id]: 1, [alElem.id]: 2 }, [[cr, 2], ["Al2O3", 1]]);
        }
        if (na2o2 && hasSO2) {
          return mkOut(`${na2o2.formula} + ${hasSO2.formula} → Na₂SO₄`, "Peroxide + SO₂ (Redox)", "Room Temperature", "Sodium peroxide oxidizes sulfur dioxide to sodium sulfate.", { [na2o2.id]: 1, [hasSO2.id]: 1 }, [["Na2SO4", 1]]);
        }
        if (cao && hasSO2) {
          const caso3 = resolve("CaSO3");
          return mkOut(`${cao.formula} + ${hasSO2.formula} → CaSO₃`, "Flue-Gas Desulfurization", "Heat", "Calcium oxide scrubs sulfur dioxide gas to form calcium sulfite.", { [cao.id]: 1, [hasSO2.id]: 1 }, [[caso3, 1]]);
        }
        const caoh2 = findByCounts({ 20: 1, 8: 2, 1: 2 });
        if (caoh2 && cl2) {
          const caclo2Prod = resolve("Ca(ClO)2");
          return mkOut(`2 ${caoh2.formula} + 2 ${cl2.formula} → CaCl₂ + Ca(ClO)₂ + 2 H₂O`, "Disproportionation (Bleaching Powder)", "Room Temperature", "Chlorine reacts with slaked lime to produce bleaching powder (calcium hypochlorite and chloride).", { [caoh2.id]: 2, [cl2.id]: 2 }, [["CaCl2", 1], [caclo2Prod, 1], ["H2O", 2]]);
        }
        const koh = findByCounts({ 19: 1, 8: 1, 1: 1 });
        if (cl2 && koh) {
          const kcl = resolve("KCl"), kclo = resolve("KClO");
          return mkOut(`${cl2.formula} + 2 ${koh.formula} → KCl + KClO + H₂O`, "Disproportionation (Redox)", "Cold Aqueous", "Chlorine disproportionates in cold potassium hydroxide to form potassium chloride and hypochlorite.", { [cl2.id]: 1, [koh.id]: 2 }, [[kcl, 1], [kclo, 1], ["H2O", 1]]);
        }
        const h3po4 = findByCounts({ 1: 3, 15: 1, 8: 4 });
        if (nh3 && h3po4) {
          const nh43po4 = resolve("(NH4)3PO4");
          return mkOut(`3 ${nh3.formula} + ${h3po4.formula} → (NH₄)₃PO₄`, "Acid–Base Neutralization (Synthesis)", "Aqueous", "Ammonia neutralizes phosphoric acid to form ammonium phosphate.", { [nh3.id]: 3, [h3po4.id]: 1 }, [[nh43po4, 1]]);
        }
        if (h2s && cl2) {
          return mkOut(`${h2s.formula} + ${cl2.formula} → 2 HCl + S↓`, "Redox (Halogen Oxidation)", "Room Temperature", "Chlorine oxidizes hydrogen sulfide to precipitate elemental sulfur and form HCl.", { [h2s.id]: 1, [cl2.id]: 1 }, [["HCl", 2], ["S", 1]]);
        }
        const ki = findByCounts({ 19: 1, 53: 1 });
        if (ki && fecl3) {
          const kcl = resolve("KCl");
          return mkOut(`2 ${ki.formula} + 2 ${fecl3.formula} → 2 FeCl₂ + I₂ + 2 KCl`, "Redox (Iodide Oxidation)", "Aqueous", "Iron(III) chloride oxidizes iodide ions to iodine while reducing to iron(II) chloride.", { [ki.id]: 2, [fecl3.id]: 2 }, [["FeCl2", 2], ["I2", 1], [kcl, 2]]);
        }
        const noElem = findByCounts({ 7: 1, 8: 1 });
        if (noElem && co) {
          return mkOut(`2 ${noElem.formula} + 2 ${co.formula} → N₂↑ + 2 CO₂↑`, "Catalytic Converter Redox", "Pt / Rh Catalyst, Heat", "Nitric oxide and carbon monoxide react over a catalytic converter to form nitrogen and carbon dioxide.", { [noElem.id]: 2, [co.id]: 2 }, [["N2", 1], ["CO2", 2]]);
        }
        const ch4 = findByCounts({ 6: 1, 1: 4 });
        if (ch4 && hasWater) {
          return mkOut(`${ch4.formula} + ${hasWater.formula} → CO↑ + 3 H₂↑`, "Steam Methane Reforming", "Ni Catalyst, 800 °C", "Methane reacts with steam at high temperature to produce synthesis gas (CO and H₂).", { [ch4.id]: 1, [hasWater.id]: 1 }, [["CO", 1], ["H2", 3]]);
        }
        const nacl = findByCounts({ 11: 1, 17: 1 });
        if (nacl && h2so4) {
          return mkOut(`2 ${nacl.formula} + ${h2so4.formula} → Na₂SO₄ + 2 HCl↑`, "Acid–Salt Gas Evolution", "Conc. H₂SO₄, Heat (Δ)", "Concentrated sulfuric acid displaces volatile hydrogen chloride gas from sodium chloride.", { [nacl.id]: 2, [h2so4.id]: 1 }, [["Na2SO4", 1], ["HCl", 2]]);
        }
        const mg3n2 = findByCounts({ 12: 3, 7: 2 });
        if (mg3n2 && hasWater) {
          const mgoh2 = resolve("Mg(OH)2");
          return mkOut(`${mg3n2.formula} + 6 ${hasWater.formula} → 3 Mg(OH)₂↓ + 2 NH₃↑`, "Nitride Hydrolysis", "Warm Water", "Magnesium nitride hydrolyzes in water to form magnesium hydroxide and ammonia gas.", { [mg3n2.id]: 1, [hasWater.id]: 6 }, [[mgoh2, 3], ["NH3", 2]]);
        }
        const li3n = findByCounts({ 3: 3, 7: 1 });
        if (li3n && hasWater) {
          const lioh = resolve("LiOH");
          return mkOut(`${li3n.formula} + 3 ${hasWater.formula} → 3 LiOH + NH₃↑`, "Nitride Hydrolysis", "Room Temperature (Vigorous)", "Lithium nitride hydrolyzes vigorously in water to form lithium hydroxide and ammonia gas.", { [li3n.id]: 1, [hasWater.id]: 3 }, [[lioh, 3], ["NH3", 1]]);
        }
        const h2Gas = findByCounts({ 1: 2 });
        if (li3n && h2Gas) {
          const linh2 = materializeSpecies({ id: "LiNH2", formula: "LiNH₂", name: "Lithium Amide", sub: "", aliases: ["linh2", "lithium amide"], elementCounts: { 3: 1, 7: 1, 1: 2 }, _graph: { atoms: [3, 7, 1, 1], bonds: [[0, 1, 1], [1, 2, 1], [1, 3, 1]] } });
          const lih = resolve("LiH");
          return mkOut(`${li3n.formula} + 2 ${h2Gas.formula} → LiNH₂ + 2 LiH`, "Nitride Hydrogenation (Hydrogen Storage)", "170–250 °C, H₂ Pressure", "Lithium nitride absorbs hydrogen reversibly to form lithium amide and lithium hydride.", { [li3n.id]: 1, [h2Gas.id]: 2 }, [[linh2, 1], [lih, 2]]);
        }
        const na3n = findByCounts({ 11: 3, 7: 1 });
        if (na3n && hasWater) {
          return mkOut(`${na3n.formula} + 3 ${hasWater.formula} → 3 NaOH + NH₃↑`, "Nitride Hydrolysis", "Room Temperature (Vigorous)", "Sodium nitride hydrolyzes vigorously in water to form sodium hydroxide and ammonia gas.", { [na3n.id]: 1, [hasWater.id]: 3 }, [["NaOH", 3], ["NH3", 1]]);
        }
        const k3n = findByCounts({ 19: 3, 7: 1 });
        if (k3n && hasWater) {
          const kohProd = resolve("KOH");
          return mkOut(`${k3n.formula} + 3 ${hasWater.formula} → 3 KOH + NH₃↑`, "Nitride Hydrolysis", "Room Temperature (Vigorous)", "Potassium nitride hydrolyzes vigorously in water to form potassium hydroxide and ammonia gas.", { [k3n.id]: 1, [hasWater.id]: 3 }, [[kohProd, 3], ["NH3", 1]]);
        }
        const ca3n2 = findByCounts({ 20: 3, 7: 2 });
        if (ca3n2 && hasWater) {
          return mkOut(`${ca3n2.formula} + 6 ${hasWater.formula} → 3 Ca(OH)₂↓ + 2 NH₃↑`, "Nitride Hydrolysis", "Room Temperature", "Calcium nitride hydrolyzes in water to form calcium hydroxide and ammonia gas.", { [ca3n2.id]: 1, [hasWater.id]: 6 }, [["Ca(OH)2", 3], ["NH3", 2]]);
        }
        const aln = findByCounts({ 13: 1, 7: 1 });
        if (aln && hasWater) {
          const aloh3Prod = resolve("Al(OH)3");
          return mkOut(`${aln.formula} + 3 ${hasWater.formula} → Al(OH)₃↓ + NH₃↑`, "Nitride Hydrolysis", "Warm Water", "Aluminium nitride slowly hydrolyzes in warm water to form aluminium hydroxide and ammonia gas.", { [aln.id]: 1, [hasWater.id]: 3 }, [[aloh3Prod, 1], ["NH3", 1]]);
        }
        const al4c3 = findByCounts({ 13: 4, 6: 3 });
        if (al4c3 && hasWater) {
          const aloh3Prod = resolve("Al(OH)3");
          return mkOut(`${al4c3.formula} + 12 ${hasWater.formula} → 4 Al(OH)₃↓ + 3 CH₄↑`, "Carbide Hydrolysis", "Room Temperature", "Aluminium carbide hydrolyzes in water to produce aluminium hydroxide and methane gas.", { [al4c3.id]: 1, [hasWater.id]: 12 }, [[aloh3Prod, 4], ["CH4", 3]]);
        }
        const pcl3 = findByCounts({ 15: 1, 17: 3 });
        if (pcl3 && hasWater) {
          const h3po3 = resolve("H3PO3");
          return mkOut(`${pcl3.formula} + 3 ${hasWater.formula} → H₃PO₃ + 3 HCl`, "Halide Hydrolysis", "Room Temperature", "Phosphorus trichloride hydrolyzes vigorously in water to form phosphorous acid and HCl.", { [pcl3.id]: 1, [hasWater.id]: 3 }, [[h3po3, 1], ["HCl", 3]]);
        }
        const pcl5 = findByCounts({ 15: 1, 17: 5 });
        if (pcl5 && hasWater) {
          return mkOut(`${pcl5.formula} + 4 ${hasWater.formula} → H₃PO₄ + 5 HCl`, "Halide Hydrolysis", "Room Temperature", "Phosphorus pentachloride hydrolyzes completely in excess water to phosphoric acid and HCl.", { [pcl5.id]: 1, [hasWater.id]: 4 }, [["H3PO4", 1], ["HCl", 5]]);
        }
        const socl2 = findByCounts({ 16: 1, 8: 1, 17: 2 });
        if (socl2 && hasWater) {
          return mkOut(`${socl2.formula} + ${hasWater.formula} → SO₂↑ + 2 HCl↑`, "Acyl Halide Hydrolysis", "Room Temperature", "Thionyl chloride reacts vigorously with water to yield sulfur dioxide and hydrogen chloride gases.", { [socl2.id]: 1, [hasWater.id]: 1 }, [["SO2", 1], ["HCl", 2]]);
        }
        const sicl4 = findByCounts({ 14: 1, 17: 4 });
        if (sicl4 && hasWater) {
          return mkOut(`${sicl4.formula} + 2 ${hasWater.formula} → SiO₂↓ + 4 HCl`, "Halide Hydrolysis", "Room Temperature", "Silicon tetrachloride fumes in moist air and hydrolyzes to silica and hydrochloric acid.", { [sicl4.id]: 1, [hasWater.id]: 2 }, [["SiO2", 1], ["HCl", 4]]);
        }
        const na2so3Prod = findByCounts({ 11: 2, 16: 1, 8: 3 });
        if (na2so3Prod && o2) {
          return mkOut(`2 ${na2so3Prod.formula} + ${o2.formula} → 2 Na₂SO₄`, "Oxidation (Redox)", "Aqueous / Air", "Sodium sulfite is slowly oxidized by oxygen to sodium sulfate.", { [na2so3Prod.id]: 2, [o2.id]: 1 }, [["Na2SO4", 2]]);
        }
        const h2o2 = findByCounts({ 1: 2, 8: 2 });
        if (h2o2 && hasSO2) {
          return mkOut(`${h2o2.formula} + ${hasSO2.formula} → H₂SO₄`, "Peroxide Oxidation (Redox)", "Aqueous", "Hydrogen peroxide oxidizes sulfur dioxide directly to sulfuric acid.", { [h2o2.id]: 1, [hasSO2.id]: 1 }, [["H2SO4", 1]]);
        }
        if (h2o2 && h2s) {
          return mkOut(`${h2o2.formula} + ${h2s.formula} → S↓ + 2 H₂O`, "Peroxide Oxidation (Redox)", "Aqueous", "Hydrogen peroxide oxidizes hydrogen sulfide to precipitate elemental sulfur.", { [h2o2.id]: 1, [h2s.id]: 1 }, [["S", 1], ["H2O", 2]]);
        }
        const cu2s = findByCounts({ 29: 2, 16: 1 });
        if (cu2s && o2) return mkOut(`2 ${cu2s.formula} + 3 ${o2.formula} → 2 Cu₂O + 2 SO₂↑`, "Sulfide Roasting (Metallurgy)", "High Heat (Δ)", "Copper(I) sulfide is roasted in air to copper(I) oxide and sulfur dioxide.", { [cu2s.id]: 2, [o2.id]: 3 }, [[resolve("Cu2O"), 2], ["SO2", 2]]);
        const zns = findByCounts({ 30: 1, 16: 1 });
        if (zns && o2) return mkOut(`2 ${zns.formula} + 3 ${o2.formula} → 2 ZnO + 2 SO₂↑`, "Sulfide Roasting (Metallurgy)", "High Heat (Δ)", "Zinc blende is roasted in oxygen to zinc oxide and sulfur dioxide.", { [zns.id]: 2, [o2.id]: 3 }, [["ZnO", 2], ["SO2", 2]]);
        const pbs = findByCounts({ 82: 1, 16: 1 });
        if (pbs && o2) return mkOut(`2 ${pbs.formula} + 3 ${o2.formula} → 2 PbO + 2 SO₂↑`, "Sulfide Roasting (Metallurgy)", "High Heat (Δ)", "Galena is roasted in air to lead(II) oxide and sulfur dioxide.", { [pbs.id]: 2, [o2.id]: 3 }, [[resolve("PbO"), 2], ["SO2", 2]]);
        if (fes && o2) return mkOut(`4 ${fes.formula} + 7 ${o2.formula} → 2 Fe₂O₃ + 4 SO₂↑`, "Sulfide Roasting", "High Heat (Δ)", "Iron(II) sulfide is roasted in excess oxygen to iron(III) oxide and sulfur dioxide.", { [fes.id]: 4, [o2.id]: 7 }, [["Fe2O3", 2], ["SO2", 4]]);
        if (nh3 && cuo) return mkOut(`2 ${nh3.formula} + 3 ${cuo.formula} → 3 Cu + N₂↑ + 3 H₂O`, "Oxide Reduction by Ammonia", "Heat (Δ)", "Ammonia reduces hot copper(II) oxide to metallic copper, nitrogen gas, and steam.", { [nh3.id]: 2, [cuo.id]: 3 }, [["Cu", 3], ["N2", 1], ["H2O", 3]]);
        if (nh3 && cl2) return mkOut(`8 ${nh3.formula} + 3 ${cl2.formula} → N₂↑ + 6 NH₄Cl`, "Redox (Ammonia + Chlorine)", "Room Temperature", "Excess ammonia reacts with chlorine gas to form nitrogen and white ammonium chloride smoke.", { [nh3.id]: 8, [cl2.id]: 3 }, [["N2", 1], ["NH4Cl", 6]]);
        const kclo3 = findByCounts({ 19: 1, 17: 1, 8: 3 });
        if (kclo3 && hasHCl) return mkOut(`${kclo3.formula} + 6 ${hasHCl.formula} → KCl + 3 Cl₂↑ + 3 H₂O`, "Comproportionation (Redox)", "Conc. HCl", "Potassium chlorate oxidizes hydrochloric acid to evolve chlorine gas.", { [kclo3.id]: 1, [hasHCl.id]: 6 }, [[resolve("KCl"), 1], ["Cl2", 3], ["H2O", 3]]);
        const kbro3 = findByCounts({ 19: 1, 35: 1, 8: 3 }), hbr = findByCounts({ 1: 1, 35: 1 });
        if (kbro3 && hbr) return mkOut(`${kbro3.formula} + 6 ${hbr.formula} → KBr + 3 Br₂ + 3 H₂O`, "Comproportionation (Redox)", "Aqueous", "Potassium bromate oxidizes hydrobromic acid to elemental bromine.", { [kbro3.id]: 1, [hbr.id]: 6 }, [[resolve("KBr"), 1], ["Br2", 3], ["H2O", 3]]);
        const i2 = findByCounts({ 53: 2 });
        if (i2 && na2s2o3) return mkOut(`${i2.formula} + 2 ${na2s2o3.formula} → 2 NaI + Na₂S₄O₆`, "Iodometric Titration (Redox)", "Aqueous", "Iodine is reduced by thiosulfate to iodide while forming sodium tetrathionate.", { [i2.id]: 1, [na2s2o3.id]: 2 }, [[resolve("NaI"), 2], [resolve("Na2S4O6"), 1]]);
        const cuso4 = findByCounts({ 29: 1, 16: 1, 8: 4 });
        if (cuso4 && ki) return mkOut(`2 ${cuso4.formula} + 4 ${ki.formula} → 2 CuI↓ + I₂ + 2 K₂SO₄`, "Redox / Precipitation", "Aqueous", "Copper(II) sulfate oxidizes iodide to iodine and precipitates white copper(I) iodide.", { [cuso4.id]: 2, [ki.id]: 4 }, [[resolve("CuI"), 2], ["I2", 1], [resolve("K2SO4"), 2]]);
        const bao2 = findByCounts({ 56: 1, 8: 2 });
        if (bao2 && h2so4) return mkOut(`${bao2.formula} + ${h2so4.formula} → BaSO₄↓ + H₂O₂`, "Peroxide Preparation", "Cold Aqueous", "Barium peroxide reacts with sulfuric acid to precipitate barium sulfate and yield hydrogen peroxide.", { [bao2.id]: 1, [h2so4.id]: 1 }, [["BaSO4", 1], ["H2O2", 1]]);
        const p4o10 = findByCounts({ 15: 4, 8: 10 });
        if (cao && p4o10) return mkOut(`6 ${cao.formula} + ${p4o10.formula} → 2 Ca₃(PO₄)₂`, "Basic Oxide + Acidic Oxide", "High Heat (Δ)", "Calcium oxide reacts with phosphorus pentoxide to form calcium phosphate.", { [cao.id]: 6, [p4o10.id]: 1 }, [[resolve("Ca3(PO4)2"), 2]]);
        if (cao && sio2) return mkOut(`${cao.formula} + ${sio2.formula} → CaSiO₃`, "Blast Furnace Slag Formation", "High Heat (> 1200 °C)", "Lime flux combines with silica impurity to form molten calcium silicate slag.", { [cao.id]: 1, [sio2.id]: 1 }, [[resolve("CaSiO3"), 1]]);
        if (etoh && hbr) return mkOut(`${etoh.formula} + ${hbr.formula} → C₂H₅Br + H₂O`, "Nucleophilic Substitution (SN2)", "H₂SO₄ Catalyst, Heat (Δ)", "Ethanol reacts with hydrobromic acid to form bromoethane and water.", { [etoh.id]: 1, [hbr.id]: 1 }, [["C2H5Br", 1], ["H2O", 1]]);
        const meoh = findByCounts({ 6: 1, 1: 4, 8: 1 });
        if (meoh && hbr) return mkOut(`${meoh.formula} + ${hbr.formula} → CH₃Br + H₂O`, "Nucleophilic Substitution (SN2)", "Heat (Δ)", "Methanol reacts with hydrobromic acid to form bromomethane and water.", { [meoh.id]: 1, [hbr.id]: 1 }, [[resolve("CH3Br"), 1], ["H2O", 1]]);
        if (meoh && co) return mkOut(`${meoh.formula} + ${co.formula} → CH₃COOH`, "Monsanto Acetic Acid Process", "Rh / I⁻ Catalyst, 180 °C, 30 atm", "Carbonylation of methanol yields acetic acid.", { [meoh.id]: 1, [co.id]: 1 }, [["CH3COOH", 1]]);
        if (c2h2 && hasWater) return mkOut(`${c2h2.formula} + ${hasWater.formula} → CH₃CHO`, "Kucherov Alkyne Hydration", "HgSO₄ / H₂SO₄ Catalyst, 60 °C", "Ethyne hydrates via vinyl alcohol tautomerization to acetaldehyde.", { [c2h2.id]: 1, [hasWater.id]: 1 }, [["CH3CHO", 1]]);
        if (c2h2 && hasHCl) return mkOut(`${c2h2.formula} + ${hasHCl.formula} → C₂H₃Cl`, "Alkyne Hydrochlorination", "HgCl₂ Catalyst, 150 °C", "Hydrogen chloride adds across acetylene to produce vinyl chloride monomer.", { [c2h2.id]: 1, [hasHCl.id]: 1 }, [[resolve("vinyl chloride"), 1]]);
        const c6h6 = findByCounts({ 6: 6, 1: 6 }), h2 = findByCounts({ 1: 2 });
        if (c6h6 && h2) return mkOut(`${c6h6.formula} + 3 ${h2.formula} → C₆H₁₂`, "Catalytic Hydrogenation", "Ni / Pt Catalyst, 150 °C, High Pressure", "Benzene is fully hydrogenated to cyclohexane.", { [c6h6.id]: 1, [h2.id]: 3 }, [[resolve("cyclohexane"), 1]]);
        const phoh = findByCounts({ 6: 6, 1: 6, 8: 1 });
        if (phoh && br2) return mkOut(`${phoh.formula} + 3 ${br2.formula} → C₆H₂Br₃OH↓ + 3 HBr`, "Electrophilic Aromatic Bromination", "Aqueous Bromine Water", "Phenol rapidly reacts with bromine water to form a white precipitate of 2,4,6-tribromophenol.", { [phoh.id]: 1, [br2.id]: 3 }, [[resolve("C6H3Br3O"), 1], ["HBr", 3]]);
        if (h2s && i2) return mkOut(`${h2s.formula} + ${i2.formula} → 2 HI + S↓`, "Redox (Iodine Oxidation)", "Aqueous", "Iodine oxidizes hydrogen sulfide to elemental sulfur and hydroiodic acid.", { [h2s.id]: 1, [i2.id]: 1 }, [["HI", 2], ["S", 1]]);
        if (alElem && hasNaOH) {
          const na3alo3 = resolve("Na3AlO3");
          return mkOut(`2 ${alElem.formula} + 6 ${hasNaOH.formula} → 2 Na₃AlO₃ + 3 H₂↑`, "Amphoteric Metal + Strong Base", "Concentrated / Molten NaOH", "Aluminium reacts with sodium hydroxide, producing sodium aluminate and hydrogen gas.", { [alElem.id]: 2, [hasNaOH.id]: 6 }, [[na3alo3, 2], ["H2", 3]]);
        }
        const benzAcid = findByCounts({ 6: 7, 1: 6, 8: 2 });
        if (benzAcid && meoh) {
          const meBenz = materializeSpecies({ id: "C8H8O2", formula: "C₆H₅COOCH₃", name: "Methyl Benzoate", sub: "", aliases: [], elementCounts: { 6: 8, 1: 8, 8: 2 } });
          return mkOut(`${benzAcid.formula} + ${meoh.formula} ⇌ C₆H₅COOCH₃ + H₂O`, "Fischer Esterification", "Conc. H₂SO₄ Catalyst, Heat (Δ)", "Benzoic acid and methanol condense to form methyl benzoate and water.", { [benzAcid.id]: 1, [meoh.id]: 1 }, [[meBenz, 1], ["H2O", 1]]);
        }
        if (benzAcid && hasNaOH) {
          const naBenz = resolve("sodium benzoate");
          return mkOut(`${benzAcid.formula} + ${hasNaOH.formula} → C₆H₅COONa + H₂O`, "Acid–Base Neutralization", "Aqueous", "Benzoic acid is neutralized by sodium hydroxide to form soluble sodium benzoate.", { [benzAcid.id]: 1, [hasNaOH.id]: 1 }, [[naBenz, 1], ["H2O", 1]]);
        }
        const formAcid = findByCounts({ 6: 1, 1: 2, 8: 2 });
        if (formAcid && hasNaOH) {
          const naForm = resolve("HCOONa");
          return mkOut(`${formAcid.formula} + ${hasNaOH.formula} → HCOONa + H₂O`, "Acid–Base Neutralization", "Aqueous", "Formic acid reacts with sodium hydroxide to form sodium formate and water.", { [formAcid.id]: 1, [hasNaOH.id]: 1 }, [[naForm, 1], ["H2O", 1]]);
        }
        const oxAcid = findByCounts({ 1: 2, 6: 2, 8: 4 });
        if (oxAcid && hasNaOH) {
          const naOx = resolve("Na2C2O4");
          return mkOut(`${oxAcid.formula} + 2 ${hasNaOH.formula} → Na₂C₂O₄ + 2 H₂O`, "Acid–Base Neutralization", "Aqueous", "Oxalic acid neutralizes sodium hydroxide to form sodium oxalate and water.", { [oxAcid.id]: 1, [hasNaOH.id]: 2 }, [[naOx, 1], ["H2O", 2]]);
        }
        const acetone = findByCounts({ 6: 3, 1: 6, 8: 1 });
        if (acetone && h2) {
          const ipoh = resolve("isopropanol");
          return mkOut(`${acetone.formula} + ${h2.formula} → C₃H₇OH`, "Catalytic Hydrogenation (Ketone Reduction)", "Ni / Pt Catalyst, Heat", "Acetone is hydrogenated to isopropanol (2-propanol).", { [acetone.id]: 1, [h2.id]: 1 }, [[ipoh, 1]]);
        }
        const acetald = findByCounts({ 6: 2, 1: 4, 8: 1 });
        if (acetald && h2) {
          return mkOut(`${acetald.formula} + ${h2.formula} → C₂H₅OH`, "Catalytic Hydrogenation (Aldehyde Reduction)", "Ni / Pt Catalyst", "Acetaldehyde is reduced by hydrogen to ethanol.", { [acetald.id]: 1, [h2.id]: 1 }, [["C2H5OH", 1]]);
        }
        if (pcl3 && cl2) return mkOut(`${pcl3.formula} + ${cl2.formula} ⇌ PCl₅`, "Synthesis (Halogenation)", "Room Temp / Dry Cl₂", "Phosphorus trichloride reacts with chlorine to form phosphorus pentachloride.", { [pcl3.id]: 1, [cl2.id]: 1 }, [[resolve("PCl5"), 1]]);
        if (cao && hasHCl) return mkOut(`${cao.formula} + 2 ${hasHCl.formula} → CaCl₂ + H₂O`, "Acid–Base (Basic Oxide + Acid)", "Aqueous", "Calcium oxide dissolves in hydrochloric acid to form calcium chloride and water.", { [cao.id]: 1, [hasHCl.id]: 2 }, [["CaCl2", 1], ["H2O", 1]]);
        const mgo = findByCounts({ 12: 1, 8: 1 });
        if (mgo && hasHCl) return mkOut(`${mgo.formula} + 2 ${hasHCl.formula} → MgCl₂ + H₂O`, "Acid–Base (Basic Oxide + Acid)", "Aqueous", "Magnesium oxide reacts with hydrochloric acid to form magnesium chloride and water.", { [mgo.id]: 1, [hasHCl.id]: 2 }, [["MgCl2", 1], ["H2O", 1]]);
        if (na2o && hasHCl) return mkOut(`${na2o.formula} + 2 ${hasHCl.formula} → 2 NaCl + H₂O`, "Acid–Base (Basic Oxide + Acid)", "Aqueous", "Sodium oxide reacts with hydrochloric acid to form sodium chloride and water.", { [na2o.id]: 1, [hasHCl.id]: 2 }, [["NaCl", 2], ["H2O", 1]]);
        if (cuo && hasHCl) return mkOut(`${cuo.formula} + 2 ${hasHCl.formula} → CuCl₂ + H₂O`, "Acid–Base (Basic Oxide + Acid)", "Warm Aqueous", "Black copper(II) oxide dissolves in hydrochloric acid to form green-blue copper(II) chloride.", { [cuo.id]: 1, [hasHCl.id]: 2 }, [[resolve("CuCl2"), 1], ["H2O", 1]]);
        const k2o = findByCounts({ 19: 2, 8: 1 });
        if (k2o && hasWater) return mkOut(`${k2o.formula} + ${hasWater.formula} → 2 KOH`, "Basic Oxide + Water", "Exothermic", "Potassium oxide reacts vigorously with water to form potassium hydroxide.", { [k2o.id]: 1, [hasWater.id]: 1 }, [[resolve("KOH"), 2]]);
        const bao = findByCounts({ 56: 1, 8: 1 });
        if (bao && hasWater) return mkOut(`${bao.formula} + ${hasWater.formula} → Ba(OH)₂`, "Basic Oxide + Water", "Exothermic", "Barium oxide reacts with water to form barium hydroxide.", { [bao.id]: 1, [hasWater.id]: 1 }, [[resolve("Ba(OH)2"), 1]]);
        if (co && cl2) return mkOut(`${co.formula} + ${cl2.formula} → COCl₂`, "Photochemical Synthesis", "Activated Carbon Catalyst / UV", "Carbon monoxide and chlorine combine to form phosgene.", { [co.id]: 1, [cl2.id]: 1 }, [[resolve("COCl2"), 1]]);
        if (hasSO2 && cl2) return mkOut(`${hasSO2.formula} + ${cl2.formula} → SO₂Cl₂`, "Synthesis (Chlorination)", "Camphor / Activated Carbon Catalyst", "Sulfur dioxide and chlorine combine to form sulfuryl chloride.", { [hasSO2.id]: 1, [cl2.id]: 1 }, [[resolve("SO2Cl2"), 1]]);
        if (feElem && cl2) return mkOut(`2 ${feElem.formula} + 3 ${cl2.formula} → 2 FeCl₃`, "Direct Redox Synthesis", "Heat (Δ)", "Iron burns in chlorine gas to form iron(III) chloride.", { [feElem.id]: 2, [cl2.id]: 3 }, [[resolve("FeCl3"), 2]]);
        if (feElem && br2) return mkOut(`2 ${feElem.formula} + 3 ${br2.formula} → 2 FeBr₃`, "Direct Redox Synthesis", "Warm / Liquid Br₂", "Iron reacts with bromine to form iron(III) bromide.", { [feElem.id]: 2, [br2.id]: 3 }, [[resolve("FeBr3"), 2]]);
        if (fe2o3 && h2so4) return mkOut(`${fe2o3.formula} + 3 ${h2so4.formula} → Fe₂(SO₄)₃ + 3 H₂O`, "Acid–Base (Oxide + Acid)", "Warm Aqueous", "Iron(III) oxide dissolves in sulfuric acid to form iron(III) sulfate and water.", { [fe2o3.id]: 1, [h2so4.id]: 3 }, [[resolve("Fe2(SO4)3"), 1], ["H2O", 3]]);
        const acAcid = findByCounts({ 6: 2, 1: 4, 8: 2 });
        if (nh3 && acAcid) return mkOut(`${nh3.formula} + ${acAcid.formula} → CH₃COONH₄`, "Acid–Base Neutralization (Synthesis)", "Aqueous / Gas", "Ammonia neutralizes acetic acid to form ammonium acetate.", { [nh3.id]: 1, [acAcid.id]: 1 }, [[resolve("CH3COONH4"), 1]]);
      }
      if (reactants.length === 3) {
        const findByCounts = c => reactants.find(r => countsEqual(r.elementCounts, c));
        const alElem = findByCounts({ 13: 1 }), naoh = findByCounts({ 11: 1, 8: 1, 1: 1 }), w = findByCounts({ 1: 2, 8: 1 });
        if (alElem && naoh && w) {
          const naalo2 = resolve("NaAlO2");
          return {
            equation: `2 ${alElem.formula} + 2 ${naoh.formula} + 2 ${w.formula} → 2 NaAlO₂ + 3 H₂↑`,
            reactionType: "Amphoteric Metal + Strong Base",
            conditions: "Aqueous NaOH",
            notes: "Aluminium dissolves in aqueous sodium hydroxide, producing sodium aluminate and hydrogen gas.",
            reactantCoefficients: { [alElem.id]: 2, [naoh.id]: 2, [w.id]: 2 },
            products: [{ species: naalo2, coefficient: 2 }, { species: byID.get("H2"), coefficient: 3 }]
          };
        }
        const siElem = findByCounts({ 14: 1 });
        if (siElem && naoh && w) {
          const na2sio3Prod = resolve("Na2SiO3");
          return {
            equation: `${siElem.formula} + 2 ${naoh.formula} + ${w.formula} → Na₂SiO₃ + 2 H₂↑`,
            reactionType: "Metalloid + Strong Base (Redox)",
            conditions: "Warm Aqueous NaOH",
            notes: "Silicon dissolves in aqueous sodium hydroxide to form sodium silicate and hydrogen gas.",
            reactantCoefficients: { [siElem.id]: 1, [naoh.id]: 2, [w.id]: 1 },
            products: [{ species: na2sio3Prod, coefficient: 1 }, { species: byID.get("H2"), coefficient: 2 }]
          };
        }
        const nh3 = findByCounts({ 7: 1, 1: 3 }), co2 = findByCounts({ 6: 1, 8: 2 });
        if (nh3 && co2 && w) {
          const nh4hco3 = resolve("NH4HCO3");
          return {
            equation: `${nh3.formula} + ${co2.formula} + ${w.formula} → NH₄HCO₃`,
            reactionType: "Solvay Process Step (Synthesis)",
            conditions: "Aqueous, Room Temp",
            notes: "Ammonia, carbon dioxide, and water combine to form ammonium bicarbonate.",
            reactantCoefficients: { [nh3.id]: 1, [co2.id]: 1, [w.id]: 1 },
            products: [{ species: nh4hco3, coefficient: 1 }]
          };
        }
        const kmno4 = findByCounts({ 19: 1, 25: 1, 8: 4 }), h2o2 = findByCounts({ 1: 2, 8: 2 }), h2so4 = findByCounts({ 1: 2, 16: 1, 8: 4 });
        if (kmno4 && h2o2 && h2so4) {
          const k2so4 = resolve("K2SO4"), mnso4 = resolve("MnSO4");
          return {
            equation: `2 ${kmno4.formula} + 5 ${h2o2.formula} + 3 ${h2so4.formula} → K₂SO₄ + 2 MnSO₄ + 5 O₂↑ + 8 H₂O`,
            reactionType: "Redox Titration (Permanganate + Peroxide)",
            conditions: "Acidic Aqueous, Room Temp",
            notes: "Acidified potassium permanganate oxidizes hydrogen peroxide to oxygen gas, losing its purple color.",
            reactantCoefficients: { [kmno4.id]: 2, [h2o2.id]: 5, [h2so4.id]: 3 },
            products: [{ species: k2so4, coefficient: 1 }, { species: mnso4, coefficient: 2 }, { species: byID.get("O2"), coefficient: 5 }, { species: byID.get("H2O"), coefficient: 8 }]
          };
        }
        const k2cr2o7 = findByCounts({ 19: 2, 24: 2, 8: 7 }), feso4 = findByCounts({ 26: 1, 16: 1, 8: 4 });
        if (k2cr2o7 && feso4 && h2so4) {
          const k2so4 = resolve("K2SO4"), cr2so43 = resolve("Cr2(SO4)3"), fe2so43 = resolve("Fe2(SO4)3");
          return {
            equation: `${k2cr2o7.formula} + 6 ${feso4.formula} + 7 ${h2so4.formula} → K₂SO₄ + Cr₂(SO₄)₃ + 3 Fe₂(SO₄)₃ + 7 H₂O`,
            reactionType: "Redox Titration (Dichromate + Iron(II))",
            conditions: "Acidic Aqueous",
            notes: "Orange dichromate oxidizes iron(II) to iron(III) while reducing to green chromium(III) sulfate.",
            reactantCoefficients: { [k2cr2o7.id]: 1, [feso4.id]: 6, [h2so4.id]: 7 },
            products: [{ species: k2so4, coefficient: 1 }, { species: cr2so43, coefficient: 1 }, { species: fe2so43, coefficient: 3 }, { species: byID.get("H2O"), coefficient: 7 }]
          };
        }
        const feoh2 = findByCounts({ 26: 1, 8: 2, 1: 2 }), o2 = findByCounts({ 8: 2 });
        if (feoh2 && o2 && w) {
          const feoh3 = resolve("Fe(OH)3");
          return {
            equation: `4 ${feoh2.formula} + ${o2.formula} + 2 ${w.formula} → 4 Fe(OH)₃↓`,
            reactionType: "Air Oxidation (Hydroxide)",
            conditions: "Aqueous / Air",
            notes: "Pale-green iron(II) hydroxide rapidly oxidizes in air and water to reddish-brown iron(III) hydroxide.",
            reactantCoefficients: { [feoh2.id]: 4, [o2.id]: 1, [w.id]: 2 },
            products: [{ species: feoh3, coefficient: 4 }]
          };
        }
        const cl2 = findByCounts({ 17: 2 }), so2 = findByCounts({ 16: 1, 8: 2 });
        if (cl2 && so2 && w) {
          return {
            equation: `${cl2.formula} + ${so2.formula} + 2 ${w.formula} → H₂SO₄ + 2 HCl`,
            reactionType: "Redox (Halogen + SO₂ in Water)",
            conditions: "Aqueous",
            notes: "Chlorine oxidizes sulfur dioxide in aqueous solution to sulfuric acid and hydrochloric acid.",
            reactantCoefficients: { [cl2.id]: 1, [so2.id]: 1, [w.id]: 2 },
            products: [{ species: byID.get("H2SO4"), coefficient: 1 }, { species: byID.get("HCl"), coefficient: 2 }]
          };
        }
        const no2 = findByCounts({ 7: 1, 8: 2 });
        if (no2 && o2 && w) return { equation: `4 ${no2.formula} + ${o2.formula} + 2 ${w.formula} → 4 HNO₃`, reactionType: "Ostwald Absorption (Redox)", conditions: "Aqueous", notes: "Nitrogen dioxide and oxygen are absorbed in water to produce nitric acid cleanly.", reactantCoefficients: { [no2.id]: 4, [o2.id]: 1, [w.id]: 2 }, products: [{ species: byID.get("HNO3"), coefficient: 4 }] };
        const no = findByCounts({ 7: 1, 8: 1 });
        if (no && o2 && w) return { equation: `4 ${no.formula} + 3 ${o2.formula} + 2 ${w.formula} → 4 HNO₃`, reactionType: "Ostwald Oxidation & Absorption", conditions: "Aqueous", notes: "Nitric oxide is oxidized by oxygen in water to form nitric acid.", reactantCoefficients: { [no.id]: 4, [o2.id]: 3, [w.id]: 2 }, products: [{ species: byID.get("HNO3"), coefficient: 4 }] };
        if (so2 && kmno4 && w) return { equation: `5 ${so2.formula} + 2 ${kmno4.formula} + 2 ${w.formula} → K₂SO₄ + 2 MnSO₄ + 2 H₂SO₄`, reactionType: "Redox (Permanganate + SO₂)", conditions: "Aqueous", notes: "Sulfur dioxide decolorizes purple potassium permanganate solution.", reactantCoefficients: { [so2.id]: 5, [kmno4.id]: 2, [w.id]: 2 }, products: [{ species: resolve("K2SO4"), coefficient: 1 }, { species: resolve("MnSO4"), coefficient: 2 }, { species: byID.get("H2SO4"), coefficient: 2 }] };
        const h2s = findByCounts({ 1: 2, 16: 1 });
        if (h2s && kmno4 && h2so4) return { equation: `5 ${h2s.formula} + 2 ${kmno4.formula} + 3 ${h2so4.formula} → K₂SO₄ + 2 MnSO₄ + 5 S↓ + 8 H₂O`, reactionType: "Redox (Permanganate + H₂S)", conditions: "Acidic Aqueous", notes: "Acidified permanganate oxidizes hydrogen sulfide to elemental sulfur.", reactantCoefficients: { [h2s.id]: 5, [kmno4.id]: 2, [h2so4.id]: 3 }, products: [{ species: resolve("K2SO4"), coefficient: 1 }, { species: resolve("MnSO4"), coefficient: 2 }, { species: byID.get("S"), coefficient: 5 }, { species: byID.get("H2O"), coefficient: 8 }] };
        const ki = findByCounts({ 19: 1, 53: 1 });
        if (ki && kmno4 && h2so4) return { equation: `10 ${ki.formula} + 2 ${kmno4.formula} + 8 ${h2so4.formula} → 6 K₂SO₄ + 2 MnSO₄ + 5 I₂ + 8 H₂O`, reactionType: "Redox Titration (Permanganate + Iodide)", conditions: "Acidic Aqueous", notes: "Acidified permanganate oxidizes iodide to iodine.", reactantCoefficients: { [ki.id]: 10, [kmno4.id]: 2, [h2so4.id]: 8 }, products: [{ species: resolve("K2SO4"), coefficient: 6 }, { species: resolve("MnSO4"), coefficient: 2 }, { species: byID.get("I2"), coefficient: 5 }, { species: byID.get("H2O"), coefficient: 8 }] };
        if (feso4 && kmno4 && h2so4) return { equation: `10 ${feso4.formula} + 2 ${kmno4.formula} + 8 ${h2so4.formula} → K₂SO₄ + 2 MnSO₄ + 5 Fe₂(SO₄)₃ + 8 H₂O`, reactionType: "Redox Titration (Permanganate + Iron(II))", conditions: "Acidic Aqueous", notes: "Classic permanganatometric titration of iron(II) sulfate to iron(III) sulfate.", reactantCoefficients: { [feso4.id]: 10, [kmno4.id]: 2, [h2so4.id]: 8 }, products: [{ species: resolve("K2SO4"), coefficient: 1 }, { species: resolve("MnSO4"), coefficient: 2 }, { species: resolve("Fe2(SO4)3"), coefficient: 5 }, { species: byID.get("H2O"), coefficient: 8 }] };
        const h2c2o4 = findByCounts({ 1: 2, 6: 2, 8: 4 });
        if (h2c2o4 && kmno4 && h2so4) return { equation: `5 ${h2c2o4.formula} + 2 ${kmno4.formula} + 3 ${h2so4.formula} → K₂SO₄ + 2 MnSO₄ + 10 CO₂↑ + 8 H₂O`, reactionType: "Redox Titration (Permanganate + Oxalic Acid)", conditions: "Acidic Aqueous, Warm (60 °C)", notes: "Autocatalytic redox titration of oxalic acid by permanganate.", reactantCoefficients: { [h2c2o4.id]: 5, [kmno4.id]: 2, [h2so4.id]: 3 }, products: [{ species: resolve("K2SO4"), coefficient: 1 }, { species: resolve("MnSO4"), coefficient: 2 }, { species: byID.get("CO2"), coefficient: 10 }, { species: byID.get("H2O"), coefficient: 8 }] };
        const na2so3 = findByCounts({ 11: 2, 16: 1, 8: 3 });
        if (na2so3 && kmno4 && h2so4) return { equation: `5 ${na2so3.formula} + 2 ${kmno4.formula} + 3 ${h2so4.formula} → 5 Na₂SO₄ + K₂SO₄ + 2 MnSO₄ + 3 H₂O`, reactionType: "Redox (Permanganate + Sulfite)", conditions: "Acidic Aqueous", notes: "Acidified permanganate oxidizes sulfite ions to sulfate.", reactantCoefficients: { [na2so3.id]: 5, [kmno4.id]: 2, [h2so4.id]: 3 }, products: [{ species: byID.get("Na2SO4"), coefficient: 5 }, { species: resolve("K2SO4"), coefficient: 1 }, { species: resolve("MnSO4"), coefficient: 2 }, { species: byID.get("H2O"), coefficient: 3 }] };
        const kio3 = findByCounts({ 19: 1, 53: 1, 8: 3 });
        if (kio3 && ki && h2so4) return { equation: `${kio3.formula} + 5 ${ki.formula} + 3 ${h2so4.formula} → 3 K₂SO₄ + 3 I₂ + 3 H₂O`, reactionType: "Comproportionation (Iodate + Iodide)", conditions: "Acidic Aqueous", notes: "Iodate and iodide comproportionate in acid to liberate iodine.", reactantCoefficients: { [kio3.id]: 1, [ki.id]: 5, [h2so4.id]: 3 }, products: [{ species: resolve("K2SO4"), coefficient: 3 }, { species: byID.get("I2"), coefficient: 3 }, { species: byID.get("H2O"), coefficient: 3 }] };
        const sio2 = findByCounts({ 14: 1, 8: 2 }), c = findByCounts({ 6: 1 });
        if (sio2 && c && cl2) return { equation: `${sio2.formula} + 2 ${c.formula} + 2 ${cl2.formula} → SiCl₄ + 2 CO↑`, reactionType: "Carbochlorination", conditions: "High Heat (~1000 °C)", notes: "Silica reacts with carbon and chlorine at high temperature to form silicon tetrachloride.", reactantCoefficients: { [sio2.id]: 1, [c.id]: 2, [cl2.id]: 2 }, products: [{ species: resolve("SiCl4"), coefficient: 1 }, { species: byID.get("CO"), coefficient: 2 }] };
        const tio2 = findByCounts({ 22: 1, 8: 2 });
        if (tio2 && c && cl2) return { equation: `${tio2.formula} + 2 ${c.formula} + 2 ${cl2.formula} → TiCl₄ + 2 CO↑`, reactionType: "Kroll Process (Carbochlorination)", conditions: "~900 °C", notes: "Titanium dioxide is chlorinated with carbon and chlorine to titanium tetrachloride.", reactantCoefficients: { [tio2.id]: 1, [c.id]: 2, [cl2.id]: 2 }, products: [{ species: resolve("TiCl4"), coefficient: 1 }, { species: byID.get("CO"), coefficient: 2 }] };
        const i2 = findByCounts({ 53: 2 });
        if (so2 && i2 && w) return { equation: `${so2.formula} + ${i2.formula} + 2 ${w.formula} → H₂SO₄ + 2 HI`, reactionType: "Bunsen Reaction (Redox)", conditions: "Aqueous", notes: "Sulfur dioxide reduces iodine in water to form sulfuric and hydroiodic acids.", reactantCoefficients: { [so2.id]: 1, [i2.id]: 1, [w.id]: 2 }, products: [{ species: byID.get("H2SO4"), coefficient: 1 }, { species: resolve("HI"), coefficient: 2 }] };
        if (h2o2 && ki && h2so4) return { equation: `${h2o2.formula} + 2 ${ki.formula} + ${h2so4.formula} → K₂SO₄ + I₂ + 2 H₂O`, reactionType: "Peroxide Oxidation (Redox)", conditions: "Acidic Aqueous", notes: "Acidified hydrogen peroxide oxidizes iodide to brown iodine.", reactantCoefficients: { [h2o2.id]: 1, [ki.id]: 2, [h2so4.id]: 1 }, products: [{ species: resolve("K2SO4"), coefficient: 1 }, { species: byID.get("I2"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 2 }] };
        if (h2o2 && feso4 && h2so4) return { equation: `${h2o2.formula} + 2 ${feso4.formula} + ${h2so4.formula} → Fe₂(SO₄)₃ + 2 H₂O`, reactionType: "Fenton / Iron(II) Oxidation", conditions: "Acidic Aqueous", notes: "Hydrogen peroxide oxidizes iron(II) sulfate to iron(III) sulfate in acid.", reactantCoefficients: { [h2o2.id]: 1, [feso4.id]: 2, [h2so4.id]: 1 }, products: [{ species: resolve("Fe2(SO4)3"), coefficient: 1 }, { species: byID.get("H2O"), coefficient: 2 }] };
        const naclo = findByCounts({ 11: 1, 17: 1, 8: 1 });
        if (naclo && co2 && w) return { equation: `${naclo.formula} + ${co2.formula} + ${w.formula} → NaHCO₃ + HClO`, reactionType: "Weak Acid Displacement", conditions: "Aqueous", notes: "Carbonic acid displaces hypochlorous acid from sodium hypochlorite, activating bleach.", reactantCoefficients: { [naclo.id]: 1, [co2.id]: 1, [w.id]: 1 }, products: [{ species: byID.get("NaHCO3"), coefficient: 1 }, { species: resolve("HClO"), coefficient: 1 }] };
        const caclo2 = findByCounts({ 20: 1, 17: 2, 8: 2 });
        if (caclo2 && co2 && w) return { equation: `${caclo2.formula} + ${co2.formula} + ${w.formula} → CaCO₃↓ + 2 HClO`, reactionType: "Bleaching Powder Activation", conditions: "Moist Air / Aqueous", notes: "Atmospheric CO₂ reacts with bleaching powder to release hypochlorous acid.", reactantCoefficients: { [caclo2.id]: 1, [co2.id]: 1, [w.id]: 1 }, products: [{ species: byID.get("CaCO3"), coefficient: 1 }, { species: resolve("HClO"), coefficient: 2 }] };
      }

      // 2. General Hydrocarbon / Alcohol Combustion
      if (reactants.length === 2 && idSet.has("O2")) {
        const fuel = reactants.find(r => r.id !== "O2");
        const c = fuel.elementCounts[6] || 0, h = fuel.elementCounts[1] || 0, o = fuel.elementCounts[8] || 0;
        const onlyCHO = Object.keys(fuel.elementCounts).every(z => [6, 1, 8].includes(Number(z)));
        if (onlyCHO && c >= 1 && h >= 2) {
          const fourO2 = 4 * c + h - 2 * o;
          if (fourO2 > 0) {
            let fC = 4, oC = fourO2, cC = 4 * c, wC = 2 * h;
            const g = gcd(gcd(fC, oC), gcd(cC, wC));
            fC /= g; oC /= g; cC /= g; wC /= g;
            return {
              equation: `${fC > 1 ? fC + " " : ""}${fuel.formula} + ${oC > 1 ? oC + " " : ""}O₂ → ${cC > 1 ? cC + " " : ""}CO₂ + ${wC > 1 ? wC + " " : ""}H₂O`,
              reactionType: "Complete Combustion",
              conditions: "Ignition / Excess O₂",
              notes: `Balanced complete combustion of ${fuel.name} producing carbon dioxide and water.`,
              reactantCoefficients: { [fuel.id]: fC, O2: oC },
              products: [{ species: byID.get("CO2"), coefficient: cC }, { species: byID.get("H2O"), coefficient: wC }]
            };
          }
        }
      }

      // 3. General Fischer Esterification
      if (reactants.length === 2) {
        const isAcid = sp => {
          const c = sp.elementCounts[6] || 0, h = sp.elementCounts[1] || 0, o = sp.elementCounts[8] || 0;
          const only = Object.keys(sp.elementCounts).every(z => [6, 1, 8].includes(Number(z)));
          if (!only || c < 1 || o !== 2 || h !== 2 * c) return null;
          if (sp.name.toLowerCase().includes("acid") || sp.id.toLowerCase().includes("cooh")) return c;
          return null;
        };
        const isAlc = sp => {
          const c = sp.elementCounts[6] || 0, h = sp.elementCounts[1] || 0, o = sp.elementCounts[8] || 0;
          const only = Object.keys(sp.elementCounts).every(z => [6, 1, 8].includes(Number(z)));
          if (!only || c < 1 || o !== 1 || h !== 2 * c + 2) return null;
          if (sp.name.toLowerCase().endsWith("ol") || sp.name.toLowerCase().includes("alcohol") || sp.id.toLowerCase().includes("oh")) return c;
          return null;
        };
        let acid, alc, acC, alC;
        if ((acC = isAcid(reactants[0])) && (alC = isAlc(reactants[1]))) { acid = reactants[0]; alc = reactants[1]; }
        else if ((acC = isAcid(reactants[1])) && (alC = isAlc(reactants[0]))) { acid = reactants[1]; alc = reactants[0]; }
        if (acid && alc) {
          const eC = acC + alC, eH = 2 * eC;
          const alkylNames = ["", "Methyl", "Ethyl", "Propyl", "Butyl", "Pentyl", "Hexyl"];
          const alkanoateNames = ["", "Formate", "Acetate", "Propanoate", "Butanoate", "Pentanoate", "Hexanoate"];
          const eName = `${alkylNames[alC] || `C${alC}`} ${alkanoateNames[acC] || `C${acC}-oate`}`;
          const acidPre = acC === 1 ? "H" : (acC === 2 ? "CH₃" : `C${toSub(acC - 1)}H${toSub(2 * acC - 1)}`);
          const alcSuf = alC === 1 ? "CH₃" : `C${toSub(alC)}H${toSub(2 * alC + 1)}`;
          const ester = materializeSpecies({
            id: `ester_${acC}_${alC}`, formula: `${acidPre}COO${alcSuf}`, name: eName, sub: "", aliases: [],
            elementCounts: { 6: eC, 1: eH, 8: 2 }, _graph: buildEsterGraph(acC, alC)
          });
          return {
            equation: `${acid.formula} + ${alc.formula} ⇌ ${ester.formula} + H₂O`,
            reactionType: "Fischer Esterification",
            conditions: "Conc. H₂SO₄ Catalyst, Heat (Δ)",
            notes: `${acid.name} and ${alc.name} condense to form ${eName} and water.`,
            reactantCoefficients: { [acid.id]: 1, [alc.id]: 1 },
            products: [{ species: ester, coefficient: 1 }, { species: byID.get("H2O"), coefficient: 1 }]
          };
        }
      }

      // 4. General Double Displacement (never treat pure H2O as an ionic reactant)
      if (reactants.length === 2 && !reactants.some(r => countsEqual(r.elementCounts, { 1: 2, 8: 1 }))) {
        const d1 = decomposeIonic(reactants[0]), d2 = decomposeIonic(reactants[1]);
        if (d1 && d2 && d1.cation.key !== d2.cation.key && d1.anion.key !== d2.anion.key) {
          const p1 = makeIonicSpecies(d1.cation, d2.anion);
          const p2 = makeIonicSpecies(d2.cation, d1.anion);
          const q1 = d1.catCount * d1.cation.charge, q2 = d2.catCount * d2.cation.charge;
          const totQ = lcm(q1, q2);
          let c1 = totQ / q1, c2 = totQ / q2;
          const u1 = (d1.cation.charge * d2.anion.charge) / gcd(d1.cation.charge, d2.anion.charge);
          const u2 = (d2.cation.charge * d1.anion.charge) / gcd(d2.cation.charge, d1.anion.charge);
          let k1 = totQ / u1, k2 = totQ / u2;
          const gA = gcd(gcd(c1, c2), gcd(k1, k2));
          c1 /= gA; c2 /= gA; k1 /= gA; k2 /= gA;

          const pList = [];
          const expand = (sp, coeff, isPrecip, cKey, aKey) => {
            if (cKey === "H" && (aKey === "CO3" || aKey === "HCO3")) {
              pList.push({ species: byID.get("H2O"), coefficient: coeff, suffix: "" });
              pList.push({ species: byID.get("CO2"), coefficient: coeff, suffix: "↑" });
            } else if (cKey === "NH4" && aKey === "OH") {
              pList.push({ species: byID.get("NH3"), coefficient: coeff, suffix: "↑" });
              pList.push({ species: byID.get("H2O"), coefficient: coeff, suffix: "" });
            } else if (cKey === "H" && aKey === "S") {
              pList.push({ species: resolve("H2S"), coefficient: coeff, suffix: "↑" });
            } else {
              pList.push({ species: sp, coefficient: coeff, suffix: isPrecip ? "↓" : "" });
            }
          };
          expand(p1.species, k1, p1.isPrecipitate, d1.cation.key, d2.anion.key);
          expand(p2.species, k2, p2.isPrecipitate, d2.cation.key, d1.anion.key);

          const isNeut = (d1.cation.key === "H" && d2.anion.key === "OH") || (d2.cation.key === "H" && d1.anion.key === "OH");
          const formsWeak = (d1.cation.key === "H" && ["CH3COO", "F", "PO4", "SO3"].includes(d2.anion.key)) || (d2.cation.key === "H" && ["CH3COO", "F", "PO4", "SO3"].includes(d1.anion.key));
          const hasGas = pList.some(x => x.suffix === "↑"), hasPrecip = pList.some(x => x.suffix === "↓");
          if (isNeut || hasGas || hasPrecip || formsWeak) {
            return {
              equation: `${c1 > 1 ? c1 + " " : ""}${reactants[0].formula} + ${c2 > 1 ? c2 + " " : ""}${reactants[1].formula} → ${pList.map(x => `${x.coefficient > 1 ? x.coefficient + " " : ""}${x.species.formula}${x.suffix}`).join(" + ")}`,
              reactionType: isNeut ? "Acid–Base Neutralization" : (hasPrecip ? "Double Displacement / Precipitation" : (hasGas ? "Double Displacement / Gas Evolution" : "Double Displacement")),
              conditions: "Aqueous, Room Temp",
              notes: `Ion-exchange reaction swapping ${d1.cation.name} and ${d2.cation.name} partners.`,
              reactantCoefficients: { [reactants[0].id]: c1, [reactants[1].id]: c2 },
              products: pList.map(x => ({ species: x.species, coefficient: x.coefficient }))
            };
          }
        }
      }

      // 5. Metal + Water
      if (reactants.length === 2) {
        const wCounts = { 1: 2, 8: 1 };
        const water = reactants.find(r => countsEqual(r.elementCounts, wCounts));
        const metal = reactants.find(r => r !== water && Object.keys(r.elementCounts).length === 1);
        if (water && metal) {
          const z = Number(Object.keys(metal.elementCounts)[0]);
          const entry = METAL_RANK[z];
          if (metal.elementCounts[z] === 1 && entry && entry[1] >= 8) {
            const v = entry[0].charge;
            const oh = { key: "OH", formula: "OH", name: "Hydroxide", charge: 1, counts: { 8: 1, 1: 1 } };
            const { species: hyd } = makeIonicSpecies(entry[0], oh);
            let mC = 2, wC = 2 * v, hC = 2, h2C = v;
            const g = gcd(gcd(mC, wC), gcd(hC, h2C));
            mC /= g; wC /= g; hC /= g; h2C /= g;
            return {
              equation: `${mC > 1 ? mC + " " : ""}${metal.formula} + ${wC > 1 ? wC + " " : ""}H₂O → ${hC > 1 ? hC + " " : ""}${hyd.formula} + ${h2C > 1 ? h2C + " " : ""}H₂↑`,
              reactionType: "Single Displacement (Metal + Water)",
              conditions: "Room Temp (Exothermic)",
              notes: `${metal.name} reacts vigorously with water to form ${hyd.name.toLowerCase()} and hydrogen gas.`,
              reactantCoefficients: { [metal.id]: mC, [water.id]: wC },
              products: [{ species: hyd, coefficient: hC }, { species: byID.get("H2"), coefficient: h2C }]
            };
          }
        }
      }

      // 6. Metal + Acid
      if (reactants.length === 2) {
        for (const [m, acid] of [[reactants[0], reactants[1]], [reactants[1], reactants[0]]]) {
          const keys = Object.keys(m.elementCounts).map(Number);
          if (keys.length === 1 && m.elementCounts[keys[0]] === 1 && METAL_RANK[keys[0]] && METAL_RANK[keys[0]][1] > 2) {
            const d = decomposeIonic(acid);
            if (d && d.cation.key === "H" && d.anion.key !== "OH" && d.anion.key !== "NO3") {
              const entry = METAL_RANK[keys[0]][0];
              const vM = entry.charge, vA = d.anion.charge, gv = gcd(vM, vA);
              const x = vA / gv, y = vM / gv;
              let sC = (y * vA) % 2 === 0 ? 1 : 2, mC = sC * x, aC = sC * y, h2C = (sC * y * vA) / 2;
              const gA = gcd(gcd(mC, aC), gcd(sC, h2C));
              mC /= gA; aC /= gA; sC /= gA; h2C /= gA;
              const { species: salt, isPrecipitate } = makeIonicSpecies(entry, d.anion);
              return {
                equation: `${mC > 1 ? mC + " " : ""}${m.formula} + ${aC > 1 ? aC + " " : ""}${acid.formula} → ${sC > 1 ? sC + " " : ""}${salt.formula}${isPrecipitate ? "↓" : ""} + ${h2C > 1 ? h2C + " " : ""}H₂↑`,
                reactionType: "Single Displacement (Metal + Acid)",
                conditions: "Aqueous",
                notes: `${m.name} is above hydrogen in the activity series and displaces H₂ from ${acid.name.toLowerCase()}.`,
                reactantCoefficients: { [m.id]: mC, [acid.id]: aC },
                products: [{ species: salt, coefficient: sC }, { species: byID.get("H2"), coefficient: h2C }]
              };
            }
          }
        }
      }

      // 7. Halogen Displacement
      if (reactants.length === 2) {
        const HAL = {
          9:  [{ key: "F", formula: "F", name: "Fluoride", charge: 1, counts: { 9: 1 } }, 4],
          17: [{ key: "Cl", formula: "Cl", name: "Chloride", charge: 1, counts: { 17: 1 } }, 3],
          35: [{ key: "Br", formula: "Br", name: "Bromide", charge: 1, counts: { 35: 1 } }, 2],
          53: [{ key: "I", formula: "I", name: "Iodide", charge: 1, counts: { 53: 1 } }, 1]
        };
        for (const [hal, salt] of [[reactants[0], reactants[1]], [reactants[1], reactants[0]]]) {
          const keys = Object.keys(hal.elementCounts).map(Number);
          if (keys.length === 1 && hal.elementCounts[keys[0]] === 2 && HAL[keys[0]]) {
            const d = decomposeIonic(salt);
            const yKeys = d ? Object.keys(d.anion.counts).map(Number) : [];
            if (d && d.cation.key !== "H" && yKeys.length === 1 && HAL[yKeys[0]] && HAL[keys[0]][1] > HAL[yKeys[0]][1]) {
              const v = d.cation.charge;
              let hC = v % 2 === 0 ? v / 2 : v, sC = v % 2 === 0 ? 1 : 2, nsC = sC, y2C = hC;
              const g = gcd(hC, sC);
              hC /= g; sC /= g; nsC /= g; y2C /= g;
              const { species: newSalt, isPrecipitate } = makeIonicSpecies(d.cation, HAL[keys[0]][0]);
              const y2 = speciesList.find(s => countsEqual(s.elementCounts, { [yKeys[0]]: 2 })) || byID.get("I2");
              return {
                equation: `${hC > 1 ? hC + " " : ""}${hal.formula} + ${sC > 1 ? sC + " " : ""}${salt.formula} → ${nsC > 1 ? nsC + " " : ""}${newSalt.formula}${isPrecipitate ? "↓" : ""} + ${y2C > 1 ? y2C + " " : ""}${y2.formula}`,
                reactionType: "Halogen Single Displacement",
                conditions: "Aqueous, Room Temp",
                notes: `More reactive ${hal.name.toLowerCase()} oxidizes ${d.anion.name.toLowerCase()} to elemental ${y2.name.toLowerCase()}.`,
                reactantCoefficients: { [hal.id]: hC, [salt.id]: sC },
                products: [{ species: newSalt, coefficient: nsC }, { species: y2, coefficient: y2C }]
              };
            }
          }
        }
      }

      // 8. Metal + Salt Single Displacement
      if (reactants.length === 2) {
        for (const [m1, salt] of [[reactants[0], reactants[1]], [reactants[1], reactants[0]]]) {
          const keys = Object.keys(m1.elementCounts).map(Number);
          if (keys.length === 1 && m1.elementCounts[keys[0]] === 1 && METAL_RANK[keys[0]]) {
            const d = decomposeIonic(salt);
            if (d && d.cation.key !== "H" && d.cation.key !== "NH4" && RANK_BY_KEY[d.cation.key] !== undefined && METAL_RANK[keys[0]][1] > RANK_BY_KEY[d.cation.key]) {
              const z2 = Number(Object.keys(d.cation.counts)[0]);
              const { species: newSalt, isPrecipitate } = makeIonicSpecies(METAL_RANK[keys[0]][0], d.anion);
              const dispM = singleElementSpecies(z2);
              const g1 = gcd(METAL_RANK[keys[0]][0].charge, d.anion.charge);
              const c1 = d.anion.charge / g1, a1 = METAL_RANK[keys[0]][0].charge / g1;
              const totA = lcm(a1, d.anCount);
              let sC = totA / d.anCount, nsC = totA / a1, m1C = nsC * c1, m2C = sC * d.catCount;
              const gA = gcd(gcd(m1C, sC), gcd(nsC, m2C));
              m1C /= gA; sC /= gA; nsC /= gA; m2C /= gA;
              return {
                equation: `${m1C > 1 ? m1C + " " : ""}${m1.formula} + ${sC > 1 ? sC + " " : ""}${salt.formula} → ${nsC > 1 ? nsC + " " : ""}${newSalt.formula}${isPrecipitate ? "↓" : ""} + ${m2C > 1 ? m2C + " " : ""}${dispM.formula}`,
                reactionType: "Single Displacement (Redox)",
                conditions: "Aqueous",
                notes: `${m1.name} is more reactive than ${dispM.name.toLowerCase()} and displaces it from solution.`,
                reactantCoefficients: { [m1.id]: m1C, [salt.id]: sC },
                products: [{ species: newSalt, coefficient: nsC }, { species: dispM, coefficient: m2C }]
              };
            }
          }
        }
      }

      // 9. Oxide Reduction by Active Metal
      if (reactants.length === 2) {
        const TARGET_RANKS = { 6: 2, 14: 2, 25: 3, 26: 4, 30: 5, 82: 3, 29: 1, 47: 0 };
        for (const [m, ox] of [[reactants[0], reactants[1]], [reactants[1], reactants[0]]]) {
          const mKeys = Object.keys(m.elementCounts).map(Number);
          const oxKeys = Object.keys(ox.elementCounts).map(Number);
          if (mKeys.length === 1 && m.elementCounts[mKeys[0]] === 1 && METAL_RANK[mKeys[0]] && METAL_RANK[mKeys[0]][1] >= 6 && oxKeys.length === 2 && ox.elementCounts[8] >= 1) {
            const zE = oxKeys.find(k => k !== 8), p = ox.elementCounts[zE], q = ox.elementCounts[8];
            if (TARGET_RANKS[zE] !== undefined && METAL_RANK[mKeys[0]][1] > TARGET_RANKS[zE]) {
              const vM = METAL_RANK[mKeys[0]][0].charge, gv = gcd(vM, 2);
              const x = 2 / gv, y = vM / gv;
              const moCounts = { [mKeys[0]]: x, 8: y };
              const moFormula = formatFormula(moCounts, byZ);
              const moSp = speciesList.find(s => countsEqual(s.elementCounts, moCounts)) || materializeSpecies({ id: `oxide_${moFormula}`, formula: moFormula, name: `${m.name} Oxide`, sub: "", aliases: [], elementCounts: moCounts });
              const redEl = singleElementSpecies(zE);
              const totO = lcm(q, y);
              let oC = totO / q, moC = totO / y, mC = moC * x, eC = oC * p;
              const gA = gcd(gcd(mC, oC), gcd(moC, eC));
              mC /= gA; oC /= gA; moC /= gA; eC /= gA;
              return {
                equation: `${mC > 1 ? mC + " " : ""}${m.formula} + ${oC > 1 ? oC + " " : ""}${ox.formula} → ${moC > 1 ? moC + " " : ""}${moSp.formula} + ${eC > 1 ? eC + " " : ""}${redEl.formula}`,
                reactionType: "Oxide Reduction (Redox)",
                conditions: "Ignition / High Temperature (Δ)",
                notes: `${m.name} reduces ${ox.name.toLowerCase()} to elemental ${redEl.name.toLowerCase()} and ${moSp.name.toLowerCase()}.`,
                reactantCoefficients: { [m.id]: mC, [ox.id]: oC },
                products: [{ species: moSp, coefficient: moC }, { species: redEl, coefficient: eC }]
              };
            }
          }
        }
      }

      // 10. Direct Binary Synthesis (exclude noble metals with O2)
      if (reactants.length === 2) {
        const [r1, r2] = reactants;
        const k1 = Object.keys(r1.elementCounts).map(Number), k2 = Object.keys(r2.elementCounts).map(Number);
        const reactiveNonmetals = new Set([1, 6, 7, 8, 9, 15, 16, 17, 35, 53]);
        const nobleMetals = new Set([44, 45, 46, 47, 76, 77, 78, 79, 80]);
        if (k1.length === 1 && k2.length === 1 && k1[0] !== k2[0]) {
          const z1 = k1[0], z2 = k2[0], c1 = r1.elementCounts[z1], c2 = r2.elementCounts[z2];
          const isNobleOxidation = (z1 === 8 && nobleMetals.has(z2)) || (z2 === 8 && nobleMetals.has(z1));
          const v1 = byZ.get(z1)?.val || 0, v2 = byZ.get(z2)?.val || 0;
          if (!isNobleOxidation && v1 > 0 && v2 > 0 && (reactiveNonmetals.has(z1) || reactiveNonmetals.has(z2))) {
            const gv = gcd(v1, v2), sub1 = v2 / gv, sub2 = v1 / gv;
            const pCounts = { [z1]: sub1, [z2]: sub2 };
            const pFormula = formatFormula(pCounts, byZ);
            const pSp = speciesList.find(s => countsEqual(s.elementCounts, pCounts)) || materializeSpecies({ id: `synth_${pFormula}`, formula: pFormula, name: pFormula, sub: "", aliases: [], elementCounts: pCounts });
            const l1 = lcm(c1, sub1) / c1, kA = (l1 * c1) / sub1;
            const l2 = lcm(c2, sub2) / c2, kB = (l2 * c2) / sub2;
            const k = lcm(kA, kB);
            const aC = (k * sub1) / c1, bC = (k * sub2) / c2;
            return {
              equation: `${aC > 1 ? aC + " " : ""}${r1.formula} + ${bC > 1 ? bC + " " : ""}${r2.formula} → ${k > 1 ? k + " " : ""}${pSp.formula}`,
              reactionType: "Direct Binary Synthesis",
              conditions: "Heat / Catalyst",
              notes: `Stoichiometric combination based on typical valences (${v1} and ${v2}).`,
              reactantCoefficients: { [r1.id]: aC, [r2.id]: bC },
              products: [{ species: pSp, coefficient: k }]
            };
          }
        }
      }

      // 11. Unreactive -> No Reaction
      return {
        equation: `${reactants.map(r => r.formula).join(" + ")} → No Reaction`,
        reactionType: "No Reaction",
        conditions: "Unreactive Under Standard Conditions",
        notes: "No chemical reaction occurs between these substances under standard conditions.",
        reactantCoefficients: Object.fromEntries(reactants.map(r => [r.id, 1])),
        products: []
      };
    }

    // ---------- Beaker Phenomenon Analyzer ----------
    const GAS_IDS = new Set(["H2", "O2", "N2", "CO2", "CO", "NH3", "Cl2", "NO2", "N2O", "C2H2", "SO2", "H2S"]);

    function solidColor(list) {
      for (const sp of list) {
        if (["Fe2O3", "Fe(OH)3"].includes(sp.id)) return "#ad4024";
        if (["CuO", "C", "MnO2"].includes(sp.id)) return "#2e3038";
        if (sp.id === "KMnO4") return "#6b1a85";
        if (sp.id === "K2MnO4") return "#246b42";
        if (sp.id === "Cu") return "#cc6e33";
        if (sp.id === "Fe") return "#7a828f";
        if (["Mg", "Al", "Zn", "Na", "K", "Ca", "Ag", "Pb", "Si"].includes(sp.id)) return "#c7cfd9";
        if (sp.id === "S") return "#ebd12e";
        if (["MgO", "Al2O3", "SiO2", "CaCO3", "CaO", "NH4NO3", "NaCl"].includes(sp.id)) return "#f0f2f7";
        if (sp.id === "PbI2") return "#f5cc1f";
      }
      return null;
    }

    function solutionColor(list) {
      for (const sp of list) {
        if (sp.id === "KMnO4" || sp.formula.includes("MnO₄")) return "rgba(143, 36, 173, 0.68)";
        if (sp.id === "K2MnO4") return "rgba(36, 138, 87, 0.62)";
        if (sp.formula.includes("Cr₂O₇")) return "rgba(245, 122, 26, 0.66)";
        if ((sp.elementCounts[29] || 0) > 0 && Object.keys(sp.elementCounts).length > 1 && sp.id !== "CuO" && sp.id !== "Cu(OH)2") return "rgba(41, 158, 240, 0.55)";
        if (sp.id === "FeCl3" || sp.id === "Fe(NO3)3" || ((sp.elementCounts[26] || 0) > 0 && (sp.elementCounts[17] || 0) === 3)) return "rgba(219, 148, 41, 0.55)";
        if (sp.id === "FeSO4" || sp.id === "FeCl2" || ((sp.elementCounts[26] || 0) > 0 && Object.keys(sp.elementCounts).length > 1 && sp.id !== "Fe2O3" && sp.id !== "Fe(OH)3")) return "rgba(133, 209, 158, 0.50)";
        if (sp.id === "Br2") return "rgba(184, 61, 20, 0.65)";
        if (sp.id === "I2") return "rgba(163, 92, 26, 0.65)";
        if (sp.id === "Cl2") return "rgba(199, 230, 107, 0.45)";
      }
      return null;
    }

    function gasTint(list) {
      for (const sp of list) {
        if (sp.id === "Cl2") return "rgba(194, 230, 97, 0.28)";
        if (sp.id === "NO2") return "rgba(189, 87, 31, 0.32)";
        if (sp.id === "Br2") return "rgba(184, 66, 20, 0.32)";
      }
      return "rgba(217, 235, 250, 0.16)";
    }

    function inferPrePhase(reactants) {
      if (!reactants.length) return "Aqueous";
      const ids = new Set(reactants.map(r => r.id));
      if (["H2O", "HCl", "NaOH", "H2SO4", "AgNO3", "CuSO4", "KI"].some(id => ids.has(id))) return "Aqueous";
      if (reactants.every(r => GAS_IDS.has(r.id) || ["CH4", "C2H6", "C3H8", "C2H4", "C2H2", "O2", "F2", "Br2"].includes(r.id))) return "Gas Phase";
      if (reactants.some(r => solidColor([r]) !== null) && !ids.has("H2O")) return "Solid / Thermal";
      return "Aqueous";
    }

    function detectReactionHazards(reactants, prodSp, isExothermic, hasAlkW, typeL) {
      const all = [...(reactants || []), ...(prodSp || [])];
      const ids = new Set(all.map(s => s && s.id).filter(Boolean));
      const hazards = [];
      const toxicGases = ["Cl2", "NO2", "H2S", "CO", "SO2", "NH3", "Br2", "COCl2", "HF"];
      const hitGas = toxicGases.filter(id => ids.has(id));
      if (hitGas.length) {
        hazards.push({ label: `Toxic Gas (${hitGas.join(", ")}) — Fume Hood`, level: "danger" });
      }
      const corrosives = ["HCl", "H2SO4", "HNO3", "HF", "NaOH", "KOH", "NaClO"];
      if (corrosives.some(id => ids.has(id))) {
        hazards.push({ label: "Corrosive — Gloves & Goggles", level: "warn" });
      }
      if (hasAlkW || typeL.includes("thermite")) {
        hazards.push({ label: "Violent Exotherm — Blast Shield", level: "danger" });
      } else if (isExothermic) {
        hazards.push({ label: "Exothermic — Thermal Caution", level: "warn" });
      }
      if (["KMnO4", "K2Cr2O7", "KClO3", "H2O2", "AgNO3", "Pb(NO3)2"].some(id => ids.has(id))) {
        hazards.push({ label: "Strong Oxidizer / Heavy Metal", level: "warn" });
      }
      return hazards;
    }

    function analyzePhenomenon(reactants, outcome) {
      if (!outcome) {
        const phaseMode = inferPrePhase(reactants);
        const initLiq = solutionColor(reactants) || "rgba(199, 230, 250, 0.42)";
        return {
          phaseMode, initialSolutionColor: initLiq, finalSolutionColor: initLiq,
          initialSolidColor: solidColor(reactants), finalSolidColor: solidColor(reactants),
          gasFillColor: gasTint(reactants), precipitateColor: null, precipitateLabel: null,
          gasColor: null, gasLabel: null, isExothermic: false, isHeated: false, hasSparks: false, flameColor: null,
          observations: reactants.length ? [phaseMode, "Ready to React"] : [],
          hazards: detectReactionHazards(reactants, [], false, false, ""),
          summary: reactants.length ? "Click React to simulate phase behavior, color changes, precipitates, or gas evolution." : "Add reactants and click React to simulate the reaction vessel."
        };
      }
      const eq = outcome.equation, typeL = outcome.reactionType.toLowerCase(), condL = outcome.conditions.toLowerCase();
      const prodSp = outcome.products.map(p => p.species);
      if (typeL.includes("no reaction") || !prodSp.length) {
        const phaseMode = inferPrePhase(reactants);
        const initLiq = solutionColor(reactants) || "rgba(199, 230, 250, 0.42)";
        return {
          phaseMode, initialSolutionColor: initLiq, finalSolutionColor: initLiq,
          initialSolidColor: solidColor(reactants), finalSolidColor: solidColor(reactants),
          gasFillColor: gasTint(reactants), precipitateColor: null, precipitateLabel: null,
          gasColor: null, gasLabel: null, isExothermic: false, isHeated: false, hasSparks: false, flameColor: null,
          observations: [phaseMode, "No Reaction"],
          hazards: detectReactionHazards(reactants, [], false, false, typeL),
          summary: outcome.notes
        };
      }

      let phaseMode = "Aqueous";
      const hasSolidR = reactants.some(r => solidColor([r]) !== null);
      if (condL.includes("aqueous") || typeL.includes("metal + water") || typeL.includes("neutralization") || typeL.includes("precipitation") || typeL.includes("fermentation") || typeL.includes("disproportionation") || typeL.includes("halogen")) phaseMode = "Aqueous";
      else if (typeL.includes("esterification") || typeL.includes("saponification") || reactants.some(r => ["H2O2", "C2H5OH", "CH3COOH"].includes(r.id))) phaseMode = "Liquid";
      else if (typeL.includes("thermite") || typeL.includes("carbothermal") || typeL.includes("oxide reduction") || typeL.includes("thermal decomposition") || typeL.includes("water–gas")) phaseMode = "Solid / Thermal";
      else if (typeL.includes("combustion")) phaseMode = hasSolidR ? "Solid / Thermal" : "Gas Phase";
      else if (typeL.includes("binary synthesis") && hasSolidR) phaseMode = "Solid / Thermal";
      else if (reactants.every(r => GAS_IDS.has(r.id) || ["CH4", "C2H6", "C3H8", "C4H10", "C2H4", "C2H2", "C4H6", "O2", "F2", "CH3Cl"].includes(r.id))) phaseMode = "Gas Phase";
      else if (hasSolidR && !reactants.some(r => ["H2O", "HCl", "H2SO4", "NaOH"].includes(r.id))) phaseMode = "Solid / Thermal";

      const initLiq = solutionColor(reactants) || "rgba(199, 230, 250, 0.42)";
      const finalLiq = solutionColor(prodSp) || initLiq;
      const initSol = solidColor(reactants);
      const finalSol = solidColor(prodSp) || (phaseMode === "Solid / Thermal" ? initSol : null);
      const gTint = gasTint(reactants.concat(prodSp));

      let precipColor = null, precipLabel = null;
      if (phaseMode === "Aqueous" || phaseMode === "Liquid") {
        if (eq.includes("↓") || prodSp.some(s => ["C", "Si", "Fe", "Cu", "Ag", "Pb", "Zn", "MgO", "Al2O3", "MnO2"].includes(s.id))) {
          for (const sp of prodSp) {
            if (sp.id === "PbI2") { precipColor = "#f5cc1f"; precipLabel = "PbI₂"; break; }
            if (sp.id === "Cu(OH)2") { precipColor = "#2e9ef5"; precipLabel = sp.formula; break; }
            if (sp.id === "Fe(OH)3") { precipColor = "#ad421f"; precipLabel = sp.formula; break; }
            if (sp.id === "Cu") { precipColor = "#d17033"; precipLabel = "Cu"; break; }
            if (sp.id === "Ag") { precipColor = "#c7d1e0"; precipLabel = "Ag"; break; }
            if (sp.id === "Fe") { precipColor = "#6b7380"; precipLabel = "Fe"; break; }
            if (sp.id === "C") { precipColor = "#292e38"; precipLabel = "C"; break; }
            if (sp.id === "MnO2") { precipColor = "#3d3833"; precipLabel = "MnO₂"; break; }
            if (eq.includes(`${sp.formula}↓`) || ["MgO", "Al2O3", "AgCl", "BaSO4", "CaCO3"].includes(sp.id)) {
              precipColor = "#f2f5fa"; precipLabel = sp.formula; break;
            }
          }
        }
      }

      let gasColor = null, gasLabel = null;
      if (eq.includes("↑") || prodSp.some(s => GAS_IDS.has(s.id))) {
        const gs = prodSp.find(s => GAS_IDS.has(s.id));
        if (gs) {
          gasColor = gs.id === "NO2" ? "#b8571f" : (gs.id === "Cl2" ? "#b8e05c" : "#ffffff");
          gasLabel = gs.formula;
        }
      }

      const isComb = typeL.includes("combustion") || typeL.includes("thermite");
      const hasAlkW = typeL.includes("metal + water");
      const isNeut = typeL.includes("neutralization");
      const isHeated = condL.includes("heat") || condL.includes("Δ") || condL.includes("furnace") || condL.includes("800") || condL.includes("240") || condL.includes("400");
      const isExothermic = isComb || hasAlkW || isNeut || condL.includes("exothermic") || condL.includes("spark");
      const hasSparks = typeL.includes("thermite") || (isComb && reactants.some(r => ["Mg", "Fe", "Na", "Al"].includes(r.id))) || hasAlkW;
      let flameColor = null;
      if (isComb || hasAlkW) {
        if (reactants.some(r => r.id === "Mg") || typeL.includes("thermite")) flameColor = "#ffffff";
        else if (reactants.some(r => r.id === "K")) flameColor = "#c77af5";
        else if (reactants.some(r => r.id === "Na")) flameColor = "#ffc729";
        else if (reactants.some(r => r.id === "Cu")) flameColor = "#38d973";
        else flameColor = "#ff8524";
      }

      const obs = [phaseMode];
      if ((phaseMode === "Aqueous" || phaseMode === "Liquid") && initLiq !== finalLiq) obs.push("Color Change");
      if (phaseMode === "Solid / Thermal" && initSol && finalSol && initSol !== finalSol) obs.push("Solid Color Shift");
      if (precipLabel) obs.push(`Precipitate (${precipLabel})`);
      if (gasLabel) obs.push((phaseMode === "Aqueous" || phaseMode === "Liquid") ? `Gas Bubbles (${gasLabel})` : `Gas Evolved (${gasLabel})`);
      if (isExothermic) obs.push(isComb ? "Exothermic / Flame" : "Exothermic (ΔH < 0)");
      else if (isHeated) obs.push("Heated (Δ)");
      if (obs.length === 1) obs.push(phaseMode === "Gas Phase" ? "Gas Mixture" : "Reaction Complete");

      return {
        phaseMode, initialSolutionColor: initLiq, finalSolutionColor: finalLiq,
        initialSolidColor: initSol, finalSolidColor: finalSol,
        gasFillColor: gTint, precipitateColor: precipColor, precipitateLabel: precipLabel,
        gasColor, gasLabel, isExothermic, isHeated, hasSparks, flameColor,
        observations: obs,
        hazards: detectReactionHazards(reactants, prodSp, isExothermic, hasAlkW, typeL),
        summary: outcome.notes
      };
    }

    function suggestions(query) {
      const q = (query || "").trim();
      if (!q) return [];
      const lower = q.toLowerCase();
      const norm = normSub(q).toLowerCase().replace(/\s+/g, "").replace(/–/g, "-");
      const matches = speciesList.filter(s =>
        s.formula.toLowerCase().includes(lower) ||
        s.name.toLowerCase().includes(lower) ||
        (s.sub && s.sub.toLowerCase().includes(lower)) ||
        (s.aliases && s.aliases.some(a => normSub(a).toLowerCase().replace(/\s+/g, "").replace(/–/g, "-").includes(norm)))
      );
      const resolved = resolve(q);
      if (resolved && !matches.some(m => m.id === resolved.id || m.name.toLowerCase() === resolved.name.toLowerCase())) {
        matches.unshift(resolved);
      }
      const rank = m => {
        const nl = m.name.toLowerCase();
        if (nl === lower || m.id.toLowerCase() === norm) return 0;
        if (nl.startsWith(lower) || m.id.toLowerCase().startsWith(norm)) return 1;
        return 2;
      };
      matches.sort((a, b) => rank(a) - rank(b));
      return matches.slice(0, 8);
    }

    // ---------- Atomic Structure (Aufbau + Ground-State Exceptions + Isotopes) ----------
    const AUFBAU_ORDER = [
      [1, 0], [2, 0], [2, 1], [3, 0], [3, 1], [4, 0], [3, 2], [4, 1],
      [5, 0], [4, 2], [5, 1], [6, 0], [4, 3], [5, 2], [6, 1], [7, 0], [5, 3], [6, 2], [7, 1]
    ];
    const AUFBAU_EXCEPTIONS = {
      24: { "4s": 1, "3d": 5 }, 29: { "4s": 1, "3d": 10 }, 41: { "5s": 1, "4d": 4 },
      42: { "5s": 1, "4d": 5 }, 44: { "5s": 1, "4d": 7 }, 45: { "5s": 1, "4d": 8 },
      46: { "5s": 0, "4d": 10 }, 47: { "5s": 1, "4d": 10 },
      57: { "6s": 2, "4f": 0, "5d": 1 }, 58: { "6s": 2, "4f": 1, "5d": 1 }, 64: { "6s": 2, "4f": 7, "5d": 1 },
      78: { "6s": 1, "5d": 9 }, 79: { "6s": 1, "5d": 10 },
      89: { "7s": 2, "5f": 0, "6d": 1 }, 90: { "7s": 2, "5f": 0, "6d": 2 },
      91: { "7s": 2, "5f": 2, "6d": 1 }, 92: { "7s": 2, "5f": 3, "6d": 1 },
      93: { "7s": 2, "5f": 4, "6d": 1 }, 96: { "7s": 2, "5f": 7, "6d": 1 },
      103: { "7s": 2, "5f": 14, "6d": 0, "7p": 1 }
    };
    const L_LETTERS = ["s", "p", "d", "f"];
    const L_COLORS = ["#0d9ee0", "#576beb", "#eb8f29", "#d64dad"];
    const SUP_DIGITS = ["⁰", "¹", "²", "³", "⁴", "⁵", "⁶", "⁷", "⁸", "⁹"];
    const toSup = n => String(n).split("").map(c => SUP_DIGITS[Number(c)] ?? c).join("");

    function getSubshells(atomicNumber, electronCount) {
      let rem = Math.max(0, Math.min(electronCount, 118));
      if (!rem) return [];
      const map = new Map();
      for (const [n, l] of AUFBAU_ORDER) {
        if (rem <= 0) break;
        const cap = 2 * (2 * l + 1);
        const take = Math.min(rem, cap);
        const label = `${n}${L_LETTERS[l]}`;
        map.set(label, { n, l, label, count: take, capacity: cap, color: L_COLORS[l] });
        rem -= take;
      }
      if (electronCount === atomicNumber && AUFBAU_EXCEPTIONS[atomicNumber]) {
        for (const [lbl, cnt] of Object.entries(AUFBAU_EXCEPTIONS[atomicNumber])) {
          const n = parseInt(lbl[0], 10);
          const l = L_LETTERS.indexOf(lbl.slice(1));
          if (cnt === 0) map.delete(lbl);
          else map.set(lbl, { n, l, label: lbl, count: cnt, capacity: 2 * (2 * l + 1), color: L_COLORS[l] });
        }
      }
      return [...map.values()]
        .sort((a, b) => (a.n !== b.n ? a.n - b.n : a.l - b.l))
        .map(s => Object.assign({}, s, { formatted: `${s.label}${toSup(s.count)}` }));
    }

    function getShells(subshells) {
      const letters = ["", "K", "L", "M", "N", "O", "P", "Q"];
      const byN = new Map();
      subshells.forEach(s => byN.set(s.n, (byN.get(s.n) || 0) + s.count));
      return [...byN.keys()].sort((a, b) => a - b).map(n => ({ shell: n, letter: letters[n] || `n${n}`, count: byN.get(n) }));
    }

    const CURATED_ISOTOPES = {
      1: [[1, "Protium", "99.98% • Stable", false], [2, "Deuterium", "0.02% • Stable", false], [3, "Tritium", "Radioactive (t½ 12.3 y)", true]],
      2: [[3, "Helium-3", "0.0001% • Stable", false], [4, "Helium-4", "99.999% • Stable", false]],
      3: [[6, "Lithium-6", "7.6% • Stable", false], [7, "Lithium-7", "92.4% • Stable", false]],
      5: [[10, "Boron-10", "19.9% • Stable", false], [11, "Boron-11", "80.1% • Stable", false]],
      6: [[12, "Carbon-12", "98.9% • Stable", false], [13, "Carbon-13", "1.1% • Stable (NMR)", false], [14, "Carbon-14", "Radioactive (t½ 5,730 y)", true]],
      7: [[14, "Nitrogen-14", "99.6% • Stable", false], [15, "Nitrogen-15", "0.4% • Stable", false]],
      8: [[16, "Oxygen-16", "99.76% • Stable", false], [17, "Oxygen-17", "0.04% • Stable", false], [18, "Oxygen-18", "0.20% • Stable", false]],
      11: [[22, "Sodium-22", "Radioactive (t½ 2.6 y)", true], [23, "Sodium-23", "100% • Stable", false], [24, "Sodium-24", "Radioactive (t½ 15 h)", true]],
      15: [[31, "Phosphorus-31", "100% • Stable", false], [32, "Phosphorus-32", "Radioactive (t½ 14.3 d)", true]],
      17: [[35, "Chlorine-35", "75.8% • Stable", false], [37, "Chlorine-37", "24.2% • Stable", false]],
      19: [[39, "Potassium-39", "93.3% • Stable", false], [40, "Potassium-40", "Radioactive (t½ 1.25 Gy)", true], [41, "Potassium-41", "6.7% • Stable", false]],
      26: [[54, "Iron-54", "5.8% • Stable", false], [56, "Iron-56", "91.8% • Stable", false], [57, "Iron-57", "2.1% • Stable", false]],
      27: [[59, "Cobalt-59", "100% • Stable", false], [60, "Cobalt-60", "Radioactive (t½ 5.27 y)", true]],
      29: [[63, "Copper-63", "69.2% • Stable", false], [65, "Copper-65", "30.8% • Stable", false]],
      35: [[79, "Bromine-79", "50.7% • Stable", false], [81, "Bromine-81", "49.3% • Stable", false]],
      53: [[127, "Iodine-127", "100% • Stable", false], [131, "Iodine-131", "Radioactive (t½ 8.0 d)", true]],
      79: [[197, "Gold-197", "100% • Stable", false], [198, "Gold-198", "Radioactive (t½ 2.7 d)", true]],
      82: [[206, "Lead-206", "24.1% • Stable", false], [207, "Lead-207", "22.1% • Stable", false], [208, "Lead-208", "52.4% • Stable", false]],
      92: [[234, "Uranium-234", "0.005% • Radioactive", true], [235, "Uranium-235", "0.72% • Fissile", true], [238, "Uranium-238", "99.27% • Radioactive", true]]
    };

    function getIsotopes(el) {
      if (CURATED_ISOTOPES[el.z]) {
        return CURATED_ISOTOPES[el.z].map(([massNumber, name, note, isRadioactive]) => ({
          massNumber, name, note, isRadioactive, supLabel: `${toSup(massNumber)}${el.sym}`
        }));
      }
      const baseM = Math.max(el.z, Math.round(el.mass));
      const isRad = el.z >= 84 || el.z === 43 || el.z === 61;
      const list = [];
      if (baseM - 1 >= el.z) {
        list.push({ massNumber: baseM - 1, name: `${el.name}-${baseM - 1}`, note: isRad ? "Radioactive" : "Light Isotope", isRadioactive: isRad, supLabel: `${toSup(baseM - 1)}${el.sym}` });
      }
      list.push({ massNumber: baseM, name: `${el.name}-${baseM}`, note: isRad ? "Most Stable (Radioactive)" : "Primary Isotope", isRadioactive: isRad, supLabel: `${toSup(baseM)}${el.sym}` });
      list.push({ massNumber: baseM + 1, name: `${el.name}-${baseM + 1}`, note: isRad ? "Radioactive" : "Heavy Isotope", isRadioactive: isRad, supLabel: `${toSup(baseM + 1)}${el.sym}` });
      return list;
    }


    // ---------- Molecule Analyzer (Molar Mass, Hybridization, Polarity, Isomers) ----------
    function analyzeMolecule(atomsList, bondsList) {
      if (!atomsList || !atomsList.length) return null;
      const counts = {};
      atomsList.forEach(a => {
        const z = Array.isArray(a) ? a[0] : (a.z ?? a.atomicNumber);
        counts[z] = (counts[z] || 0) + 1;
      });
      let totalMass = 0;
      for (const [zStr, cnt] of Object.entries(counts)) {
        const el = byZ.get(Number(zStr));
        totalMass += (el?.mass || 0) * cnt;
      }
      const composition = Object.entries(counts)
        .map(([zStr, cnt]) => {
          const el = byZ.get(Number(zStr));
          const m = (el?.mass || 0) * cnt;
          return { sym: el?.sym || "X", pct: totalMass > 0 ? (m / totalMass) * 100 : 0 };
        })
        .sort((a, b) => b.pct - a.pct);

      const n = atomsList.length;
      const adj = Array.from({ length: n }, () => []);
      (bondsList || []).forEach(([u, v, o]) => {
        if (u < n && v < n) { adj[u].push([v, o]); adj[v].push([u, o]); }
      });

      const hybs = new Set();
      let hasPolarBond = false;
      const zAt = i => Array.isArray(atomsList[i]) ? atomsList[i][0] : (atomsList[i].z ?? atomsList[i].atomicNumber);
      for (let i = 0; i < n; i++) {
        const zi = zAt(i);
        if (zi === 6 || zi === 7 || zi === 8) {
          const maxOrd = adj[i].reduce((mx, [, o]) => Math.max(mx, o), 1);
          const dblCount = adj[i].filter(([, o]) => o === 2).length;
          if (zi === 6) {
            if (maxOrd === 3 || dblCount >= 2) hybs.add("sp");
            else if (maxOrd === 2) hybs.add("sp²");
            else if (adj[i].length > 0) hybs.add("sp³");
          } else if (zi === 7) {
            hybs.add(maxOrd === 3 ? "sp" : (maxOrd === 2 ? "sp²" : "sp³"));
          } else if (zi === 8 && adj[i].length >= 2) {
            hybs.add("sp³");
          }
        }
        const enI = byZ.get(zi)?.en ?? 2.2;
        adj[i].forEach(([j]) => {
          const enJ = byZ.get(zAt(j))?.en ?? 2.2;
          if (Math.abs(enI - enJ) >= 0.45) hasPolarBond = true;
        });
      }

      const formula = formatFormula(counts, byZ);
      const symmetricNonpolar = new Set(["CH₄", "CCl₄", "CF₄", "CO₂", "CS₂", "BF₃", "SF₆", "PF₅", "C₆H₆", "C₂H₂", "C₂H₄", "C₂H₆", "XeF₄"]);
      let mx = 0, my = 0, mz = 0;
      const partialCharges = new Array(n).fill(0);
      const posAt = i => Array.isArray(atomsList[i]) ? [atomsList[i][1] || 0, atomsList[i][2] || 0, atomsList[i][3] || 0] : [atomsList[i].x || 0, atomsList[i].y || 0, atomsList[i].z || 0];
      (bondsList || []).forEach(([u, v]) => {
        if (u >= n || v >= n) return;
        const enU = byZ.get(zAt(u))?.en ?? 2.2;
        const enV = byZ.get(zAt(v))?.en ?? 2.2;
        const dEN = enV - enU;
        partialCharges[u] += dEN * 0.35;
        partialCharges[v] -= dEN * 0.35;
        const pu = posAt(u), pv = posAt(v);
        const dx = pv[0] - pu[0], dy = pv[1] - pu[1], dz = pv[2] - pu[2];
        const len = Math.hypot(dx, dy, dz) || 1;
        mx += (dx / len) * dEN;
        my += (dy / len) * dEN;
        mz += (dz / len) * dEN;
      });
      const dipoleMag = symmetricNonpolar.has(formula) ? 0 : Math.hypot(mx, my, mz);
      const polarity = (n <= 2 && Object.keys(counts).length === 1) || symmetricNonpolar.has(formula) || !hasPolarBond || dipoleMag < 0.12
        ? "Nonpolar"
        : "Polar";

      const ISOMERS = {
        "C₂H₆O": [
          { id: "ethanol", name: "Ethanol (CH₃CH₂OH)", query: "ethanol" },
          { id: "dimethyl_ether", name: "Dimethyl Ether (CH₃OCH₃)", query: "dimethyl ether" }
        ],
        "C₃H₈O": [
          { id: "1-propanol", name: "1-Propanol", query: "1-propanol" },
          { id: "2-propanol", name: "2-Propanol", query: "2-propanol" },
          { id: "methoxyethane", name: "Methoxyethane", query: "methoxyethane" }
        ],
        "C₄H₁₀": [
          { id: "butane", name: "n-Butane", query: "butane" },
          { id: "isobutane", name: "Isobutane (2-Methylpropane)", query: "2-methylpropane" }
        ],
        "C₃H₆": [
          { id: "propene", name: "Propene", query: "propene" },
          { id: "cyclopropane", name: "Cyclopropane", query: "cyclopropane" }
        ],
        "C₂H₄O": [
          { id: "acetaldehyde", name: "Acetaldehyde (CH₃CHO)", query: "acetaldehyde" },
          { id: "oxirane", name: "Oxirane (Ethylene Oxide)", query: "oxirane" }
        ],
        "C₂H₄O₂": [
          { id: "acetic_acid", name: "Acetic Acid (CH₃COOH)", query: "acetic acid" },
          { id: "methyl_formate", name: "Methyl Formate (HCOOCH₃)", query: "methyl formate" }
        ]
      };

      return {
        formula,
        molarMass: +totalMass.toFixed(2),
        composition,
        hybridization: [...hybs].join(" / ") || "—",
        polarity,
        dipoleVector: symmetricNonpolar.has(formula) ? [0, 0, 0] : [+mx.toFixed(3), +my.toFixed(3), +mz.toFixed(3)],
        dipoleMag: +dipoleMag.toFixed(2),
        partialCharges: partialCharges.map(q => +q.toFixed(2)),
        isomers: ISOMERS[formula] || []
      };
    }

    // ---------- Exact Matrix Equation Balancer (Rational Gaussian Elimination) ----------
    function balanceEquation(rawEq) {
      const s = (rawEq || "").trim();
      if (!s) return { ok: false, error: "Enter an equation like Fe + O2 -> Fe2O3" };
      const sides = s.split(/->|→|⇌|=/);
      if (sides.length !== 2) return { ok: false, error: "Use '->' or '=' to separate reactants and products" };
      const parseSide = side => side.split("+").map(t => t.trim().replace(/^\d+\s*/, "")).filter(Boolean);
      const lhsNames = parseSide(sides[0]);
      const rhsNames = parseSide(sides[1]);
      if (!lhsNames.length || !rhsNames.length) return { ok: false, error: "Both sides must have at least one substance" };

      const lhsSp = lhsNames.map(n => resolve(n));
      const rhsSp = rhsNames.map(n => resolve(n));
      const badIdxL = lhsSp.findIndex(x => !x);
      if (badIdxL >= 0) return { ok: false, error: `Unrecognized reactant: "${lhsNames[badIdxL]}"` };
      const badIdxR = rhsSp.findIndex(x => !x);
      if (badIdxR >= 0) return { ok: false, error: `Unrecognized product: "${rhsNames[badIdxR]}"` };

      const allSp = [...lhsSp, ...rhsSp];
      const elems = [...new Set(allSp.flatMap(sp => Object.keys(sp.elementCounts || {}).map(Number)))];
      const rows = elems.length, cols = allSp.length;
      if (cols < 2 || rows === 0) return { ok: false, error: "Invalid chemical species" };

      // Rational arithmetic [num, den]
      const rat = (n, d = 1) => {
        if (d < 0) { n = -n; d = -d; }
        const g = gcd(Math.abs(n), d) || 1;
        return [n / g, d / g];
      };
      const addR = (a, b) => rat(a[0] * b[1] + b[0] * a[1], a[1] * b[1]);
      const subR = (a, b) => rat(a[0] * b[1] - b[0] * a[1], a[1] * b[1]);
      const mulR = (a, b) => rat(a[0] * b[0], a[1] * b[1]);
      const divR = (a, b) => rat(a[0] * b[1], a[1] * b[0]);

      const mat = Array.from({ length: rows }, (_, r) =>
        Array.from({ length: cols }, (__, c) => {
          const sign = c < lhsSp.length ? 1 : -1;
          return rat(sign * (allSp[c].elementCounts[elems[r]] || 0), 1);
        })
      );

      let pivotRow = 0;
      const pivotCols = [];
      for (let c = 0; c < cols && pivotRow < rows; c++) {
        let sel = -1;
        for (let r = pivotRow; r < rows; r++) if (mat[r][c][0] !== 0) { sel = r; break; }
        if (sel < 0) continue;
        [mat[pivotRow], mat[sel]] = [mat[sel], mat[pivotRow]];
        const piv = mat[pivotRow][c];
        for (let j = c; j < cols; j++) mat[pivotRow][j] = divR(mat[pivotRow][j], piv);
        for (let r = 0; r < rows; r++) {
          if (r === pivotRow || mat[r][c][0] === 0) continue;
          const f = mat[r][c];
          for (let j = c; j < cols; j++) mat[r][j] = subR(mat[r][j], mulR(f, mat[pivotRow][j]));
        }
        pivotCols.push(c);
        pivotRow++;
      }

      const freeCols = [];
      for (let c = 0; c < cols; c++) if (!pivotCols.includes(c)) freeCols.push(c);
      if (freeCols.length !== 1) {
        return { ok: false, error: freeCols.length === 0 ? "Cannot balance (only trivial zero solution)" : "Underdetermined equation (check reactants/products)" };
      }
      const fCol = freeCols[0];
      const vec = Array(cols).fill(null).map(() => rat(0, 1));
      vec[fCol] = rat(1, 1);
      pivotCols.forEach((pCol, rIdx) => { vec[pCol] = rat(-mat[rIdx][fCol][0], mat[rIdx][fCol][1]); });

      let commonDen = 1;
      vec.forEach(([, d]) => { commonDen = lcm(commonDen, d); });
      let ints = vec.map(([n, d]) => (n * commonDen) / d);
      if (ints[0] < 0) ints = ints.map(x => -x);
      if (ints.some(x => x <= 0)) return { ok: false, error: "Invalid stoichiometry (negative or zero coefficient)" };
      let gAll = ints[0];
      ints.forEach(x => { gAll = gcd(gAll, x); });
      ints = ints.map(x => x / gAll);

      const reactants = lhsSp.map((sp, i) => ({ species: sp, coeff: ints[i] }));
      const products = rhsSp.map((sp, i) => ({ species: sp, coeff: ints[lhsSp.length + i] }));
      const fmtSide = arr => arr.map(x => `${x.coeff > 1 ? x.coeff + " " : ""}${x.species.formula}`).join(" + ");
      return { ok: true, equation: `${fmtSide(reactants)} → ${fmtSide(products)}`, reactants, products };
    }

    // ---------- IR Characteristic Absorption Peak Matcher ----------
    function matchIRPeaks(sp) {
      if (!sp || !sp.atoms || !sp.bonds) return [];
      const atoms = sp.atoms, bonds = sp.bonds;
      const zAt = i => Array.isArray(atoms[i]) ? atoms[i][0] : (atoms[i].z ?? atoms[i].atomicNumber);
      const adj = Array.from({ length: atoms.length }, () => []);
      bonds.forEach(([u, v, o]) => { if (u < atoms.length && v < atoms.length) { adj[u].push([v, o]); adj[v].push([u, o]); } });

      let hasOH = false, hasCOOH = false, hasNH = false, hasCN = false, hasCC3 = false, hasCO2 = false, hasCC2 = false, hasCO1 = false, hasCH = false, hasCX = false;
      bonds.forEach(([u, v, o]) => {
        const zu = zAt(u), zv = zAt(v);
        if ((zu === 8 && zv === 1) || (zu === 1 && zv === 8)) {
          hasOH = true;
          const oIdx = zu === 8 ? u : v;
          adj[oIdx].forEach(([cIdx]) => {
            if (zAt(cIdx) === 6 && adj[cIdx].some(([nb, ord]) => zAt(nb) === 8 && ord === 2)) hasCOOH = true;
          });
        }
        if ((zu === 7 && zv === 1) || (zu === 1 && zv === 7)) hasNH = true;
        if (o === 3 && ((zu === 6 && zv === 7) || (zu === 7 && zv === 6))) hasCN = true;
        if (o === 3 && zu === 6 && zv === 6) hasCC3 = true;
        if (o === 2 && ((zu === 6 && zv === 8) || (zu === 8 && zv === 6))) hasCO2 = true;
        if (o === 2 && zu === 6 && zv === 6) hasCC2 = true;
        if (o === 1 && ((zu === 6 && zv === 8) || (zu === 8 && zv === 6))) hasCO1 = true;
        if ((zu === 6 && zv === 1) || (zu === 1 && zv === 6)) hasCH = true;
        if ((zu === 6 && [17, 35, 53].includes(zv)) || (zv === 6 && [17, 35, 53].includes(zu))) hasCX = true;
      });

      const peaks = [];
      if (hasCOOH) peaks.push({ bond: "O–H (Carboxylic Acid)", range: "2500–3300 cm⁻¹", intensity: "Very Broad", color: "#0d9ee0", center: 2950, width: 320, depth: 0.72 });
      else if (hasOH) peaks.push({ bond: "O–H (Alcohol / Phenol)", range: "3200–3550 cm⁻¹", intensity: "Broad, Strong", color: "#0d9ee0", center: 3380, width: 160, depth: 0.75 });
      if (hasNH) peaks.push({ bond: "N–H (Amine / Amide)", range: "3300–3500 cm⁻¹", intensity: "Medium", color: "#576beb", center: 3400, width: 85, depth: 0.45 });
      if (hasCH) peaks.push({ bond: "C–H (Alkane / Alkene)", range: "2850–3100 cm⁻¹", intensity: "Medium–Strong", color: "#64748b", center: 2960, width: 70, depth: 0.60 });
      if (hasCN) peaks.push({ bond: "C≡N (Nitrile)", range: "2210–2260 cm⁻¹", intensity: "Sharp, Medium", color: "#8b5cf6", center: 2240, width: 30, depth: 0.50 });
      if (hasCC3) peaks.push({ bond: "C≡C (Alkyne)", range: "2100–2260 cm⁻¹", intensity: "Weak–Medium", color: "#ec4899", center: 2150, width: 35, depth: 0.35 });
      if (hasCO2) peaks.push({ bond: "C=O (Carbonyl)", range: "1680–1750 cm⁻¹", intensity: "Very Strong", color: "#ef4444", center: 1715, width: 35, depth: 0.88 });
      if (hasCC2) peaks.push({ bond: "C=C (Alkene / Aromatic)", range: "1580–1680 cm⁻¹", intensity: "Medium", color: "#f59e0b", center: 1630, width: 40, depth: 0.48 });
      if (hasCO1) peaks.push({ bond: "C–O (Alcohol / Ester / Ether)", range: "1050–1300 cm⁻¹", intensity: "Strong", color: "#10b981", center: 1180, width: 65, depth: 0.72 });
      if (hasCX) peaks.push({ bond: "C–Cl / C–Br (Halide)", range: "550–850 cm⁻¹", intensity: "Strong", color: "#06b6d4", center: 720, width: 55, depth: 0.68 });
      return peaks;
    }

    // ---------- Mass Spectrometry (M+ & Common Neutral-Loss Fragments) ----------
    function analyzeMassSpec(sp) {
      if (!sp || !sp.elementCounts) return null;
      let exactMass = 0;
      Object.entries(sp.elementCounts).forEach(([zStr, cnt]) => {
        const el = byZ.get(Number(zStr));
        exactMass += (el?.mass || 0) * cnt;
      });
      const mPlus = Math.round(exactMass);
      const c = sp.elementCounts[6] || 0;
      const h = sp.elementCounts[1] || 0;
      const o = sp.elementCounts[8] || 0;
      const n = sp.elementCounts[7] || 0;
      const cl = sp.elementCounts[17] || 0;
      const br = sp.elementCounts[35] || 0;
      const fragments = [{ mz: mPlus, label: "M⁺ (Molecular Ion)", note: `${sp.formula}•⁺` }];
      if (cl > 0) fragments.push({ mz: mPlus + 2, label: "M+2 (³⁷Cl Isotope)", note: "~3:1 intensity ratio" });
      if (br > 0) fragments.push({ mz: mPlus + 2, label: "M+2 (⁸¹Br Isotope)", note: "~1:1 intensity ratio" });
      const ir = matchIRPeaks(sp);
      const hasCOOH = ir.some(p => p.bond.includes("Carboxylic"));
      const hasOH = ir.some(p => p.bond.includes("O–H"));
      const hasCO = ir.some(p => p.bond.includes("C=O"));
      if (c >= 1 && h >= 3 && mPlus > 15) fragments.push({ mz: mPlus - 15, label: "[M−15]⁺", note: "Loss of •CH₃" });
      if (hasOH && mPlus > 17) fragments.push({ mz: mPlus - 17, label: "[M−17]⁺", note: "Loss of •OH" });
      if ((hasOH || o >= 1) && h >= 2 && mPlus > 18) fragments.push({ mz: mPlus - 18, label: "[M−18]⁺", note: "Loss of H₂O" });
      if (hasCO && mPlus > 28) fragments.push({ mz: mPlus - 28, label: "[M−28]⁺", note: "Loss of CO" });
      if (c >= 2 && h >= 5 && mPlus > 29) fragments.push({ mz: mPlus - 29, label: "[M−29]⁺", note: "Loss of •C₂H₅ or •CHO" });
      if (cl > 0 && mPlus > 35) fragments.push({ mz: mPlus - 35, label: "[M−35]⁺", note: "Loss of •Cl" });
      if (hasCOOH && mPlus > 45) fragments.push({ mz: mPlus - 45, label: "[M−45]⁺", note: "Loss of •COOH" });
      if (br > 0 && mPlus > 79) fragments.push({ mz: mPlus - 79, label: "[M−79]⁺", note: "Loss of •Br" });
      if (c >= 6 && h >= 5 && mPlus >= 77) fragments.push({ mz: 77, label: "m/z 77", note: "C₆H₅⁺ (Phenyl cation)" });
      if (n > 0 && mPlus >= 30) fragments.push({ mz: 30, label: "m/z 30", note: "CH₂=NH₂⁺ (Amine α-cleavage)" });
      return { molarMass: +exactMass.toFixed(2), molecularIon: mPlus, fragments: fragments.slice(0, 8) };
    }

    // ---------- VSEPR Geometry & Lone-Pair Analyzer ----------
    function valenceElectronsForZ(z) {
      const el = byZ.get(z);
      if (z === 1) return 1;
      if (z === 2) return 2;
      if (el && el.c) {
        if (el.c === 1) return 1;
        if (el.c === 2) return 2;
        if (el.c >= 13 && el.c <= 18) return el.c - 10;
      }
      if ([5, 13, 31, 49, 81].includes(z)) return 3;
      if ([6, 14, 32, 50, 82].includes(z)) return 4;
      if ([7, 15, 33, 51, 83].includes(z)) return 5;
      if ([8, 16, 34, 52, 84].includes(z)) return 6;
      if ([9, 17, 35, 53, 85].includes(z)) return 7;
      if ([10, 18, 36, 54, 86].includes(z)) return 8;
      return null;
    }

    function analyzeVSEPR(atomsList, bondsList, focusIdx = null) {
      if (!atomsList || !atomsList.length) return null;
      const n = atomsList.length;
      const zAt = i => Array.isArray(atomsList[i]) ? atomsList[i][0] : (atomsList[i].z ?? atomsList[i].atomicNumber);
      const posAt = i => Array.isArray(atomsList[i]) ? [atomsList[i][1] || 0, atomsList[i][2] || 0, atomsList[i][3] || 0] : [0, 0, 0];
      const adj = Array.from({ length: n }, () => []);
      (bondsList || []).forEach(([u, v, o]) => {
        if (u < n && v < n) { adj[u].push([v, o || 1]); adj[v].push([u, o || 1]); }
      });

      let cIdx = (focusIdx !== null && focusIdx >= 0 && focusIdx < n) ? focusIdx : -1;
      if (cIdx < 0) {
        let bestScore = -1;
        for (let i = 0; i < n; i++) {
          const zi = zAt(i);
          if (zi === 1 && n > 1) continue;
          const deg = adj[i].length;
          const bo = adj[i].reduce((s, [, o]) => s + o, 0);
          const score = deg * 10 + bo + (zi === 6 || zi === 7 || zi === 15 || zi === 16 ? 2 : 0);
          if (score > bestScore) { bestScore = score; cIdx = i; }
        }
        if (cIdx < 0) cIdx = 0;
      }

      const cz = zAt(cIdx);
      const cSym = byZ.get(cz)?.sym || "X";
      const X = adj[cIdx].length;
      const bondOrderSum = adj[cIdx].reduce((s, [, o]) => s + o, 0);
      const ve = valenceElectronsForZ(cz);
      let E = 0;
      if (ve !== null && X > 0) {
        E = Math.max(0, Math.floor((ve - bondOrderSum) / 2));
      }
      const SN = X + E;

      const VSEPR_TABLE = {
        "1,0": ["Linear", "Linear", "180°"],
        "2,0": ["Linear", "Linear", "180°"],
        "2,1": ["Trigonal Planar", "Bent", "~119°"],
        "2,2": ["Tetrahedral", "Bent", "104.5°"],
        "2,3": ["Trigonal Bipyramidal", "Linear", "180°"],
        "3,0": ["Trigonal Planar", "Trigonal Planar", "120°"],
        "3,1": ["Tetrahedral", "Trigonal Pyramidal", "107°"],
        "3,2": ["Trigonal Bipyramidal", "T-Shaped", "<90°"],
        "4,0": ["Tetrahedral", "Tetrahedral", "109.5°"],
        "4,1": ["Trigonal Bipyramidal", "Seesaw", "90° / 120°"],
        "4,2": ["Octahedral", "Square Planar", "90°"],
        "5,0": ["Trigonal Bipyramidal", "Trigonal Bipyramidal", "90° / 120°"],
        "5,1": ["Octahedral", "Square Pyramidal", "<90°"],
        "6,0": ["Octahedral", "Octahedral", "90°"]
      };
      const entry = VSEPR_TABLE[`${X},${E}`];
      const electronGeometry = entry ? entry[0] : (SN <= 2 ? "Linear" : SN === 3 ? "Trigonal Planar" : SN === 4 ? "Tetrahedral" : SN === 5 ? "Trigonal Bipyramidal" : "Octahedral");
      const molecularGeometry = entry ? entry[1] : (X === 0 ? "Atom" : `${X}-Coordinate`);
      const bondAngle = entry ? entry[2] : "—";
      const axe = `AX${toSub(X)}${E > 0 ? `E${toSub(E)}` : ""}`;

      const cp = posAt(cIdx);
      const bondDirs = adj[cIdx].map(([nb]) => {
        const np = posAt(nb);
        const dx = np[0] - cp[0], dy = np[1] - cp[1], dz = np[2] - cp[2];
        const l = Math.hypot(dx, dy, dz) || 1;
        return [dx / l, dy / l, dz / l];
      });
      const lonePairDirs = [];
      const golden = Math.PI * (3 - Math.sqrt(5));
      for (let lp = 0; lp < E; lp++) {
        const occ = [...bondDirs, ...lonePairDirs];
        if (occ.length === 0) {
          lonePairDirs.push([0, 1, 0]);
        } else {
          let best = [0, 1, 0], bestScore = -1e9;
          for (let i = 0; i < 42; i++) {
            const y = 1 - (i / 41) * 2;
            const r = Math.sqrt(Math.max(0, 1 - y * y));
            const th = golden * i;
            const dx = Math.cos(th) * r, dy = y, dz = Math.sin(th) * r;
            let minD2 = 1e9;
            occ.forEach(([ox, oy, oz]) => {
              const d2 = (dx - ox) ** 2 + (dy - oy) ** 2 + (dz - oz) ** 2;
              if (d2 < minD2) minD2 = d2;
            });
            if (minD2 > bestScore) { bestScore = minD2; best = [dx, dy, dz]; }
          }
          lonePairDirs.push(best);
        }
      }

      return {
        centerIdx: cIdx,
        centerSym: cSym,
        bondingDomains: X,
        lonePairs: E,
        stericNumber: SN,
        axe,
        electronGeometry,
        molecularGeometry,
        bondAngle,
        lonePairDirs,
        neighborIndices: adj[cIdx].map(([nb]) => nb)
      };
    }

    return {
      resolve, suggestions, predictReaction, analyzePhenomenon, layout3D, buildFromAtoms, formatFormula, parseFormulaCounts,
      analyzeMolecule, analyzeVSEPR, balanceEquation, matchIRPeaks, analyzeMassSpec,
      atomic: { getSubshells, getShells, getIsotopes, toSup }
    };
  }

  if (typeof window !== "undefined") {
    window.createChemEngine = createEngine;
  }
  if (typeof module !== "undefined" && module.exports) {
    module.exports = { createEngine };
  }
})();
