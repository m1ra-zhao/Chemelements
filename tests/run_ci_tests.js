const fs = require("fs");
const path = require("path");
const vm = require("vm");

const root = path.resolve(__dirname, "..");
const ctx = {
  console,
  Math,
  Number,
  String,
  Array,
  Object,
  Set,
  Map,
  Int32Array,
  Uint8Array,
  JSON,
  RegExp,
  Error,
  isNaN,
  isFinite
};
ctx.window = ctx;
ctx.globalThis = ctx;
vm.createContext(ctx);

for (const file of ["web/data.js", "web/spectral_lines.js", "web/spectrum.js", "web/ib_tables.js", "web/chem_3d.js", "web/chem_engine.js"]) {
  const code = fs.readFileSync(path.join(root, file), "utf8");
  vm.runInContext(code, ctx, { filename: file });
}

const Chem = ctx.createChemEngine(ctx.ELEMENTS_DATA, ctx.SPECIES_DATA, ctx.CURATED_REACTIONS);
let passed = 0, failed = 0;

function assert(cond, msg) {
  if (cond) passed++;
  else {
    failed++;
    console.error("FAIL:", msg);
  }
}

// 1. Molecule resolution, 3D geometry & dipole checks
const molChecks = [
  ["H2O", "Polar", 3],
  ["CH4", "Nonpolar", 5],
  ["CO2", "Nonpolar", 3],
  ["NH3", "Polar", 4],
  ["C7H8", "Nonpolar", 15],
  ["C6H5OH", "Polar", 13],
  ["Na2[Fe(CN)5NO]", null, 15],
  ["Ba(H8O5)2", null, 27],
  ["Ba2B2AsH3F18", null, 26],
  ["SF4", "Polar", 5],
  ["XeF4", "Nonpolar", 5],
  ["1,2-difluoroethane", null, 8],
  ["Cs2ZnFe(CN)6", null, 16],
  ["Sr25Cl52", null, 77]
];

for (const [q, expectedPol, expectedAtoms] of molChecks) {
  const sp = Chem.resolve(q);
  assert(sp && Array.isArray(sp.atoms) && sp.atoms.length === expectedAtoms, `${q}: expected ${expectedAtoms} atoms, got ${sp ? sp.atoms.length : 0}`);
  if (!sp) continue;
  for (let i = 0; i < sp.atoms.length; i++) {
    const [, x, y, z] = sp.atoms[i];
    assert(Number.isFinite(x) && Number.isFinite(y) && Number.isFinite(z), `${q}: non-finite coords`);
    for (let j = i + 1; j < sp.atoms.length; j++) {
      const dx = x - sp.atoms[j][1], dy = y - sp.atoms[j][2], dz = z - sp.atoms[j][3];
      assert(dx * dx + dy * dy + dz * dz >= 0.12, `${q}: 3D atom overlap between ${i} and ${j}`);
    }
  }
  // Connectivity
  const adj = Array.from({ length: sp.atoms.length }, () => []);
  (sp.bonds || []).forEach(([u, v]) => { adj[u].push(v); adj[v].push(u); });
  const vis = new Uint8Array(sp.atoms.length);
  const st = [0]; vis[0] = 1;
  let cnt = 0;
  while (st.length) {
    const u = st.pop(); cnt++;
    for (const v of adj[u]) if (!vis[v]) { vis[v] = 1; st.push(v); }
  }
  assert(cnt === sp.atoms.length, `${q}: disconnected graph (${cnt}/${sp.atoms.length})`);

  const info = Chem.analyzeMolecule(sp.atoms, sp.bonds);
  assert(info && info.molarMass > 0, `${q}: analyzeMolecule failed`);
  if (expectedPol && info) {
    assert(info.polarity === expectedPol, `${q}: expected polarity ${expectedPol}, got ${info.polarity}`);
    if (expectedPol === "Polar") assert(info.dipoleMag > 0.15 && Array.isArray(info.dipoleVector), `${q}: expected positive dipoleMag`);
    if (expectedPol === "Nonpolar") assert(info.dipoleMag < 0.12, `${q}: expected near-zero dipoleMag, got ${info.dipoleMag}`);
  }
}

// 2. Reaction stoichiometry checks
const rxChecks = [
  [["Al", "NaOH"], ["Na3AlO3", "H2"]],
  [["Si", "NaOH"], ["Na4SiO4", "H2"]],
  [["Al", "NaOH", "H2O"], ["NaAlO2", "H2"]],
  [["Si", "NaOH", "H2O"], ["Na2SiO3", "H2"]],
  [["KMnO4", "HCl"], ["KCl", "MnCl2", "Cl2", "H2O"]],
  [["Pb(NO3)2", "KI"], ["PbI2", "KNO3"]]
];

const normSub = (s) => String(s || "").replace(/[₀₁₂₃₄₅₆₇₈₉]/g, c => String("₀₁₂₃₄₅₆₇₈₉".indexOf(c)));
for (const [lhs, rhsIds] of rxChecks) {
  const rs = lhs.map(x => Chem.resolve(x));
  assert(rs.every(Boolean), `reaction reactants resolved: ${lhs.join(" + ")}`);
  const out = Chem.predictReaction(rs);
  assert(out && out.products && out.products.length > 0, `reaction happened: ${lhs.join(" + ")}`);
  const prodFormulas = new Set((out.products || []).map(p => normSub(p.species.formula)));
  const prodIds = new Set((out.products || []).map(p => p.species.id));
  for (const rid of rhsIds) {
    assert(prodIds.has(rid) || prodFormulas.has(rid), `${lhs.join(" + ")}: missing product ${rid}`);
  }
}

// 3. Equation balancer checks
assert(Chem.balanceEquation("Fe + O2 -> Fe2O3").ok, "balance Fe + O2 -> Fe2O3");
assert(Chem.balanceEquation("KMnO4 + HCl -> KCl + MnCl2 + Cl2 + H2O").ok, "balance KMnO4 + HCl");
assert(!Chem.balanceEquation("Li3N + H2 -> LiOH + NH3").ok, "reject impossible Li3N + H2 -> LiOH + NH3");

// 4. Neutral atomic line catalog. Numeric assertions are for air wavelengths;
// the energy comparison uses the corresponding vacuum wavenumber.
require("node:child_process").execFileSync(process.execPath, [path.join(root, "scripts/sync-spectra.js"), "--check"]);
const { linesFor, findElement, strongest } = ctx.Spectrum;
let total = 0, covered = 0, paired = 0;
for (const element of ctx.ELEMENTS_DATA) {
  const symbol = element.sym;
  assert(findElement(ctx.ELEMENTS_DATA, symbol)?.sym === symbol, "symbol lookup " + symbol);
  assert(findElement(ctx.ELEMENTS_DATA, String(element.z))?.sym === symbol, "number lookup " + symbol);
  const lines = linesFor(symbol);
  if (lines.length) covered++;
  total += lines.length;
  for (const [i, line] of lines.entries()) {
    const key = symbol + " " + line.nm;
    assert(line.nm >= 380 && line.nm <= 750 && (!i || line.nm > lines[i-1].nm), "distinct, sorted " + key);
    assert(line.energy >= 1.65 && line.energy <= 3.27 && line.brightness > 0 && line.brightness <= 1, "energy/brightness " + key);
    assert((line.lowerCm == null) === (line.upperCm == null), "complete level pair " + key);
    if (line.lowerCm != null) {
      paired++;
      assert(Math.abs(line.upperCm - line.lowerCm - line.energy * 1e7 / 1239.841984332) <= 0.35, "level spacing " + key);
    }
  }
}
assert(covered === 93 && total === 2831 && paired === 491, "NIST selection size");
const h = linesFor("H"), alpha = h[strongest(h)];
assert(h.length === 11 && h.every(x => x.low === "n = 2" && x.n >= 3 && x.n <= 9), "Balmer lower level");
assert(alpha.nm === 656.28518 && alpha.n === 3 && Math.abs(alpha.energy - 1.8887) < 0.0002, "H alpha");
for (const [sym, wavelengths] of [["Na", [588.995,589.5924]], ["Hg",[435.8328,546.0735]], ["He",[587.56148]], ["C",[538.034]]]) {
  for (const nm of wavelengths) assert(linesFor(sym).some(l => l.nm === nm), sym + " I " + nm);
}
assert(!linesFor("Og").length && !linesFor("B").length, "no invented lines");
assert(!findElement(ctx.ELEMENTS_DATA, "") && !findElement(ctx.ELEMENTS_DATA, "xyz"), "reject invalid searches");

// 5. Illustrative organic IR and nominal molecular ions
const bands = q => Chem.matchIRPeaks(Chem.resolveSpectra(q)).map(p => p.bond).join(" ");
for (const q of ["water", "NaCl", "KOH", "CO2", "acetate", "xyzoh", ""]) {
  assert(!bands(q), "no guessed bands for " + q);
}
for (const [q, required, forbidden] of [
  ["acetone","C=O","O–H"], ["ethylene glycol","Alcohol","C=O"], ["dimethyl ether","C–O","O–H"],
  ["acetic acid","Carboxylic","Alcohol"], ["acetonitrile","C≡N","N–H"], ["nitrobenzene","NO₂","C=O"],
  ["ethyne","≡C–H","C≡C"], ["ethene","sp²","sp³"], ["benzene","Aromatic","sp³"],
  ["propanol","Alcohol","C=O"], ["propanal","Aldehyde","Alcohol"], ["sucrose","Alcohol","C=O"]
]) {
  const result = bands(q);
  assert(result.includes(required) && !result.includes(forbidden), "IR groups for " + q);
}
for (const q of ["acetone", "ethylene glycol"]) {
  const s = Chem.resolve(q);
  for (const [z, count] of Object.entries(s.elementCounts)) {
    assert(s.atoms.filter(a => a[0] === +z).length === count, q + " atom count " + z);
  }
}
for (const [q, mz] of [["CH3Br",94], ["C2H5Br",108], ["CHCl3",118], ["CCl4",152], ["acetone",58]]) {
  assert(Chem.analyzeMassSpec(Chem.resolve(q)).molecularIon === mz, "nominal mass " + q);
}
assert(!Chem.analyzeMassSpec(Chem.resolve("NaCl")), "no organic MS for salt");
assert(!Chem.analyzeMassSpec(Chem.resolve("acetone")).fragments.some(f => f.note.includes("H₂O")), "no assumed water loss for ketone");

console.log(`CI_TESTS: passed=${passed}, failed=${failed}`);
if (failed > 0) process.exit(1);
