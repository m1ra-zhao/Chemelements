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

for (const file of ["web/data.js", "web/ib_tables.js", "web/chem_3d.js", "web/chem_engine.js"]) {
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

console.log(`CI_TESTS: passed=${passed}, failed=${failed}`);
if (failed > 0) process.exit(1);
