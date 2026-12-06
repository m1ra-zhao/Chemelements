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
      if (tmIdxs.length >= 1 && cIdxs.length >= 4) {
        const cBonds = [];
        const fe = tmIdxs.find(i => [26, 27, 28, 24, 25].includes(atoms[i])) ?? tmIdxs[0];
        const otherMetals = mIdxs.filter(i => i !== fe);
        cIdxs.forEach((ci, idx) => {
          cBonds.push([fe, ci, 1]);
          cBonds.push([ci, nIdxs[idx], 3]);
        });
        otherMetals.forEach((mi, idx) => {
          cBonds.push([nIdxs[idx % nIdxs.length], mi, 1]);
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
                if (i + 1 < catIndices.length) {
                  bonds.push([catIndices[i + 1], anIndices[i % anIndices.length], 1]);
                }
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


  window.Chem3D = {
    toSub, normSub, gcd, lcm, countsEqual,
    HALOGENS, NOBLE_GASES, ALKALI_ALK_EARTH_SET,
    formatFormula, maxRealValence, typicalValence,
    autoBondFromCounts, layout3D
  };
})();
