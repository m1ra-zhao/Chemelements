// Embed the same records in the standalone Swift executable without a resource bundle.
const fs = require("node:fs");
const path = require("node:path");
const root = path.resolve(__dirname, "..");
const target = path.join(root, "Sources/Elements/SpectrumCatalog.swift");
const input = fs.readFileSync(path.join(root, "web/spectral_lines.js"), "utf8");
const json = input.slice(input.indexOf("{"), input.lastIndexOf("}") + 1);
JSON.parse(json);
// Precompute the same illustrative bands for native catalog IDs. Both clients
// use the same alias and functional-group tables, independent of 3D layout.
const vm = require("node:vm");
const ctx = vm.createContext({});
ctx.window = ctx;
for (const name of ["data", "chem_3d", "chem_engine"]) {
  vm.runInContext(fs.readFileSync(path.join(root, "web", name + ".js"), "utf8"), ctx);
}
const chem = ctx.createChemEngine(ctx.ELEMENTS_DATA, ctx.SPECIES_DATA, ctx.CURATED_REACTIONS);
const ir = {};
for (const species of ctx.SPECIES_DATA) {
  const bands = chem.matchIRPeaks(species);
  if (bands.length) ir[species.id] = bands.map(({color, ...band}) => band);
}
const swift = `// Generated from web/spectral_lines.js, data.js and chem_engine.js by scripts/sync-spectra.js. Do not edit.
import Foundation

enum SpectrumCatalog {
    private static let data = #"""
${json}
"""#
    private static let ir = #"""
${JSON.stringify(ir).replaceAll('],"', '],\n"')}
"""#
    private static let aliases = #"""
${JSON.stringify(Object.fromEntries(chem.irByName))}
"""#
    static let irByName: [String: String] = (try? JSONDecoder().decode([String: String].self, from: Data(aliases.utf8))) ?? [:]
    static let bands: [String: [IRBand]] = decode(ir)
    static let lines: [String: [SpectralLine]] = decode(data)

    private static func decode<T: Decodable>(_ json: String) -> [String: [T]] {
        do {
            return try JSONDecoder().decode([String: [T]].self, from: Data(json.utf8))
        } catch {
            assertionFailure("Invalid bundled spectral catalog: \\(error)")
            return [:]
        }
    }
}
`;
if (process.argv.includes("--check")) {
  if (fs.readFileSync(target, "utf8") !== swift) {
    throw new Error("Run node scripts/sync-spectra.js to synchronize the spectra.");
  }
} else {
  fs.writeFileSync(target, swift);
}
