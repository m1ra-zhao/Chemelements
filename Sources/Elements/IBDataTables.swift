import SwiftUI

enum DataBookletTab: String, CaseIterable, Identifiable {
    case formulasConstants = "Formulas & Constants"
    case bondLengths = "Bond Lengths"
    case bondEnthalpies = "Bond Enthalpies"
    case thermodynamic = "Thermodynamic Data"
    case combustion = "Enthalpies of Combustion"
    case lattice = "Lattice Enthalpies"
    case reductionPotentials = "Standard Reduction Potentials"
    case infrared = "Infrared Data"
    case nmr = "¹H NMR Data"
    case massSpec = "Mass Spectral Fragments Lost"
    case uncertainties = "Uncertainties"

    var id: String { rawValue }
}

struct IBDataTableSpec {
    let title: String
    let subtitle: String
    let columns: [String]
    let rows: [[String]]
}

enum IBDataTablesCatalog {
    static func spec(for tab: DataBookletTab) -> IBDataTableSpec? {
        switch tab {
        case .formulasConstants:
            return nil
        case .bondLengths:
            return IBDataTableSpec(
                title: "11. Covalent or average covalent bond lengths",
                subtitle: "IB Chemistry Data Booklet (First assessment 2025, Version 1.1) — Length / 10⁻¹² m (pm)",
                columns: ["Bond", "Length / 10⁻¹² m", "Bond Type"],
                rows: [
                    // Single bonds
                    ["H — H", "74", "Single"],
                    ["H — F", "92", "Single"],
                    ["H — Cl", "128", "Single"],
                    ["H — Br", "141", "Single"],
                    ["H — I", "160", "Single"],
                    ["C — H", "108", "Single"],
                    ["C — C", "154", "Single"],
                    ["C — N", "147", "Single"],
                    ["C — O", "143", "Single"],
                    ["C — Si", "185", "Single"],
                    ["C — P", "184", "Single"],
                    ["C — S", "182", "Single"],
                    ["C — F", "138", "Single"],
                    ["C — Cl", "177", "Single"],
                    ["C — Br", "194", "Single"],
                    ["C — I", "214", "Single"],
                    ["N — H", "101", "Single"],
                    ["N — N", "146", "Single"],
                    ["N — O", "136", "Single"],
                    ["N — Si", "174", "Single"],
                    ["N — S", "175", "Single"],
                    ["N — F", "136", "Single"],
                    ["N — Cl", "197", "Single"],
                    ["N — Br", "214", "Single"],
                    ["O — H", "97", "Single"],
                    ["O — O", "148", "Single"],
                    ["O — Si", "163", "Single"],
                    ["O — P", "154", "Single"],
                    ["O — S", "161", "Single"],
                    ["O — F", "142", "Single"],
                    ["O — Cl", "170", "Single"],
                    ["Si — H", "148", "Single"],
                    ["Si — Si", "232", "Single"],
                    ["Si — S", "215", "Single"],
                    ["Si — F", "156", "Single"],
                    ["Si — Cl", "202", "Single"],
                    ["Si — Br", "216", "Single"],
                    ["Si — I", "243", "Single"],
                    ["P — H", "142", "Single"],
                    ["P — P", "221", "Single"],
                    ["P — S", "210", "Single"],
                    ["P — F", "154", "Single"],
                    ["P — Cl", "203", "Single"],
                    ["P — Br", "220", "Single"],
                    ["P — I", "247", "Single"],
                    ["S — H", "134", "Single"],
                    ["S — S", "205", "Single"],
                    ["S — F", "158", "Single"],
                    ["S — Cl", "199", "Single"],
                    ["S — Br", "227", "Single"],
                    ["F — F", "142", "Single"],
                    ["F — Cl", "163", "Single"],
                    ["F — Br", "176", "Single"],
                    ["F — I", "191", "Single"],
                    ["Cl — Cl", "199", "Single"],
                    ["Cl — Br", "214", "Single"],
                    ["Cl — I", "232", "Single"],
                    ["Br — Br", "228", "Single"],
                    ["Br — I", "247", "Single"],
                    ["I — I", "267", "Single"],
                    // Multiple bonds
                    ["C = C", "134", "Multiple (Double)"],
                    ["C = N", "130", "Multiple (Double)"],
                    ["C = O", "122", "Multiple (Double)"],
                    ["C = S", "156", "Multiple (Double)"],
                    ["C ≡ C", "120", "Multiple (Triple)"],
                    ["C ≡ N", "116", "Multiple (Triple)"],
                    ["C ≡ O", "113", "Multiple (Triple)"],
                    ["N = N", "125", "Multiple (Double)"],
                    ["N = O", "114", "Multiple (Double)"],
                    ["N ≡ N", "110", "Multiple (Triple)"],
                    ["O = O", "121", "Multiple (Double)"],
                    ["O = S", "143", "Multiple (Double)"],
                    ["S = S", "189", "Multiple (Double)"]
                ]
            )
        case .bondEnthalpies:
            return IBDataTableSpec(
                title: "12. Bond enthalpies or average bond enthalpies at 298.15 K",
                subtitle: "IB Chemistry Data Booklet (First assessment 2025, Version 1.1) — Enthalpy / kJ mol⁻¹",
                columns: ["Bond", "Enthalpy / kJ mol⁻¹", "Bond Type"],
                rows: [
                    // Single bonds
                    ["H — H", "436", "Single"],
                    ["H — F", "567", "Single"],
                    ["H — Cl", "431", "Single"],
                    ["H — Br", "366", "Single"],
                    ["H — I", "298", "Single"],
                    ["C — H", "414", "Single"],
                    ["C — C", "346", "Single"],
                    ["C — N", "286", "Single"],
                    ["C — O", "358", "Single"],
                    ["C — Si", "307", "Single"],
                    ["C — P", "264", "Single"],
                    ["C — S", "289", "Single"],
                    ["C — F", "492", "Single"],
                    ["C — Cl", "324", "Single"],
                    ["C — Br", "285", "Single"],
                    ["C — I", "228", "Single"],
                    ["N — H", "391", "Single"],
                    ["N — N", "158", "Single"],
                    ["N — O", "214", "Single"],
                    ["N — F", "278", "Single"],
                    ["N — Cl", "192", "Single"],
                    ["O — H", "463", "Single"],
                    ["O — O", "144", "Single"],
                    ["O — Si", "466", "Single"],
                    ["O — P", "363", "Single"],
                    ["O — F", "191", "Single"],
                    ["O — Cl", "206", "Single"],
                    ["O — Br", "201", "Single"],
                    ["O — I", "201", "Single"],
                    ["Si — H", "323", "Single"],
                    ["Si — Si", "226", "Single"],
                    ["Si — S", "293", "Single"],
                    ["Si — F", "597", "Single"],
                    ["Si — Cl", "400", "Single"],
                    ["Si — Br", "330", "Single"],
                    ["Si — I", "234", "Single"],
                    ["P — H", "322", "Single"],
                    ["P — P", "198", "Single"],
                    ["P — F", "490", "Single"],
                    ["P — Cl", "322", "Single"],
                    ["P — Br", "264", "Single"],
                    ["P — I", "184", "Single"],
                    ["S — H", "364", "Single"],
                    ["S — S", "266", "Single"],
                    ["S — F", "327", "Single"],
                    ["S — Cl", "271", "Single"],
                    ["S — Br", "218", "Single"],
                    ["F — F", "159", "Single"],
                    ["F — Cl", "255", "Single"],
                    ["F — Br", "249", "Single"],
                    ["F — I", "280", "Single"],
                    ["Cl — Cl", "242", "Single"],
                    ["Cl — Br", "219", "Single"],
                    ["Cl — I", "211", "Single"],
                    ["Br — Br", "193", "Single"],
                    ["Br — I", "178", "Single"],
                    ["I — I", "151", "Single"],
                    // Multiple bonds
                    ["C = C", "614", "Multiple (Double)"],
                    ["C = N", "615", "Multiple (Double)"],
                    ["C = O", "804", "Multiple (Double)"],
                    ["C = S", "536", "Multiple (Double)"],
                    ["C ≡ C", "839", "Multiple (Triple)"],
                    ["C ≡ N", "890", "Multiple (Triple)"],
                    ["C ≡ O", "1077", "Multiple (Triple)"],
                    ["N = N", "470", "Multiple (Double)"],
                    ["N = O", "587", "Multiple (Double)"],
                    ["N ≡ N", "945", "Multiple (Triple)"],
                    ["O = O", "498", "Multiple (Double)"],
                    ["O = S", "522", "Multiple (Double)"],
                    ["S = S", "429", "Multiple (Double)"]
                ]
            )
        case .thermodynamic:
            return IBDataTableSpec(
                title: "13. Thermodynamic data (selected compounds)",
                subtitle: "IB Chemistry Data Booklet (First assessment 2025, Version 1.1) — ΔH°f, ΔG°f, S° at 298.15 K",
                columns: ["Substance", "Formula", "State", "ΔH°f / kJ mol⁻¹", "ΔG°f / kJ mol⁻¹", "S° / J K⁻¹ mol⁻¹"],
                rows: [
                    ["methane", "CH₄", "g", "−74", "−50", "+186"],
                    ["ethane", "C₂H₆", "g", "−84", "−32", "+230"],
                    ["propane", "C₃H₈", "g", "−105", "−24", "+270"],
                    ["butane", "C₄H₁₀", "g", "−126", "−17", "+310"],
                    ["pentane", "C₅H₁₂", "l", "−173", "—", "—"],
                    ["hexane", "C₆H₁₄", "l", "−199", "—", "—"],
                    ["ethene", "C₂H₄", "g", "+52", "+68", "+220"],
                    ["propene", "C₃H₆", "g", "+20", "+62", "+267"],
                    ["but-1-ene", "C₄H₈", "g", "+0.1", "+71", "+306"],
                    ["cis-but-2-ene", "C₄H₈", "g", "−7", "+66", "+301"],
                    ["trans-but-2-ene", "C₄H₈", "g", "−11", "+63", "+297"],
                    ["ethyne", "C₂H₂", "g", "+228", "+211", "+201"],
                    ["propyne", "C₃H₄", "g", "+185", "+194", "+248"],
                    ["buta-1,3-diene", "C₄H₆", "g", "+110", "+151", "+279"],
                    ["cyclohexane", "C₆H₁₂", "l", "−156", "—", "—"],
                    ["benzene", "C₆H₆", "l", "+49", "+125", "+173"],
                    ["methylbenzene", "C₆H₅CH₃", "l", "+12", "—", "—"],
                    ["ethylbenzene", "C₆H₅CH₂CH₃", "l", "−12", "—", "—"],
                    ["phenylethene", "C₆H₅CHCH₂", "l", "+104", "—", "—"],
                    ["chloromethane", "CH₃Cl", "g", "−82", "−58", "+235"],
                    ["dichloromethane", "CH₂Cl₂", "l", "−124", "—", "+178"],
                    ["trichloromethane", "CHCl₃", "l", "−134", "−74", "+202"],
                    ["bromomethane", "CH₃Br", "g", "−36", "−26", "+246"],
                    ["iodomethane", "CH₃I", "l", "−14", "—", "+163"],
                    ["chloroethane", "C₂H₅Cl", "g", "−137", "−53", "—"],
                    ["bromoethane", "C₂H₅Br", "l", "−90", "−26", "+199"],
                    ["chlorobenzene", "C₆H₅Cl", "l", "+11", "—", "—"],
                    ["methanol", "CH₃OH", "l", "−239", "−167", "+127"],
                    ["ethanol", "C₂H₅OH", "l", "−278", "−175", "+161"],
                    ["phenol", "C₆H₅OH", "s", "−165", "—", "+144"],
                    ["methanal", "HCHO", "g", "−109", "−102", "+219"],
                    ["ethanal", "CH₃CHO", "g", "−166", "−133", "+264"],
                    ["propanone", "(CH₃)₂CO", "l", "−248", "—", "+200"],
                    ["methanoic acid", "HCOOH", "l", "−425", "−361", "+129"],
                    ["ethanoic acid", "CH₃COOH", "l", "−484", "−390", "+160"],
                    ["benzoic acid", "C₆H₅COOH", "s", "−385", "—", "+168"],
                    ["methylamine", "CH₃NH₂", "g", "−23", "+32", "+243"],
                    ["water", "H₂O", "l", "−286", "−237", "+70"],
                    ["steam", "H₂O", "g", "−242", "−229", "+189"],
                    ["carbon monoxide", "CO", "g", "−111", "−137", "+198"],
                    ["carbon dioxide", "CO₂", "g", "−394", "−394", "+214"],
                    ["hydrogen bromide", "HBr", "g", "−36", "−53", "+199"],
                    ["hydrogen chloride", "HCl", "g", "−92", "−95", "+187"],
                    ["hydrogen fluoride", "HF", "g", "−273", "−275", "+174"],
                    ["hydrogen iodide", "HI", "g", "+26", "+2", "+207"]
                ]
            )
        case .combustion:
            return IBDataTableSpec(
                title: "14. Enthalpies of combustion",
                subtitle: "Molar enthalpy of combustion (ΔH°c) at 298.15 K and 100 kPa",
                columns: ["Substance", "Formula", "State", "ΔH°c / kJ mol⁻¹"],
                rows: [
                    ["hydrogen", "H₂", "g", "−286"],
                    ["sulfur", "S", "s", "−297"],
                    ["carbon (graphite)", "C", "s", "−394"],
                    ["carbon monoxide", "CO", "g", "−283"],
                    ["methane", "CH₄", "g", "−891"],
                    ["ethane", "C₂H₆", "g", "−1561"],
                    ["propane", "C₃H₈", "g", "−2219"],
                    ["butane", "C₄H₁₀", "g", "−2878"],
                    ["pentane", "C₅H₁₂", "l", "−3509"],
                    ["hexane", "C₆H₁₄", "l", "−4163"],
                    ["octane", "C₈H₁₈", "l", "−5470"],
                    ["cyclohexane", "C₆H₁₂", "l", "−3920"],
                    ["ethene", "C₂H₄", "g", "−1411"],
                    ["buta-1,3-diene", "C₄H₆", "g", "−2541"],
                    ["ethyne", "C₂H₂", "g", "−1301"],
                    ["benzene", "C₆H₆", "l", "−3268"],
                    ["methylbenzene", "C₆H₅CH₃", "l", "−3910"],
                    ["naphthalene", "C₁₀H₈", "s", "−5156"],
                    ["chloroethane", "C₂H₅Cl", "g", "−1413"],
                    ["iodoethane", "C₂H₅I", "l", "−1463"],
                    ["trichloromethane", "CHCl₃", "l", "−473"],
                    ["methanol", "CH₃OH", "l", "−726"],
                    ["ethanol", "C₂H₅OH", "l", "−1367"],
                    ["propan-1-ol", "C₃H₇OH", "l", "−2021"],
                    ["butan-1-ol", "C₄H₉OH", "l", "−2676"],
                    ["cyclohexanol", "C₆H₁₁OH", "s", "−3728"],
                    ["phenol", "C₆H₅OH", "s", "−3053"],
                    ["ethoxyethane", "(C₂H₅)₂O", "l", "−2724"],
                    ["methanal", "HCHO", "g", "−571"],
                    ["ethanal", "CH₃CHO", "g", "−1167"],
                    ["benzaldehyde", "C₆H₅CHO", "l", "−3525"],
                    ["propanone", "(CH₃)₂CO", "l", "−1790"],
                    ["pentan-3-one", "(C₂H₅)₂CO", "l", "−3100"],
                    ["phenylethanone", "CH₃COC₆H₅", "l", "−4149"],
                    ["methanoic acid", "HCOOH", "l", "−255"],
                    ["ethanoic acid", "CH₃COOH", "l", "−874"],
                    ["benzoic acid", "C₆H₅COOH", "s", "−3228"],
                    ["ethanedioic acid", "(COOH)₂", "s", "−243"],
                    ["ethyl ethanoate", "CH₃COOC₂H₅", "l", "−2238"],
                    ["ethanamide", "CH₃CONH₂", "s", "−1186"],
                    ["methylamine", "CH₃NH₂", "g", "−1086"],
                    ["phenylamine", "C₆H₅NH₂", "l", "−3393"],
                    ["nitrobenzene", "C₆H₅NO₂", "l", "−3088"],
                    ["urea", "CO(NH₂)₂", "s", "−633"],
                    ["glucose", "C₆H₁₂O₆", "s", "−2803"],
                    ["sucrose", "C₁₂H₂₂O₁₁", "s", "−5640"]
                ]
            )
        case .lattice:
            return IBDataTableSpec(
                title: "16. Lattice enthalpies at 298.15 K (experimental values)",
                subtitle: "Endothermic process MₐX_b(s) → aMᵇ⁺(g) + bXᵃ⁻(g) — Born–Haber cycle values",
                columns: ["Compound", "ΔH°lattice / kJ mol⁻¹", "Category / Ions"],
                rows: [
                    ["LiF", "1049", "Alkali metal halide (Li⁺ + F⁻)"],
                    ["LiCl", "864", "Alkali metal halide (Li⁺ + Cl⁻)"],
                    ["LiBr", "820", "Alkali metal halide (Li⁺ + Br⁻)"],
                    ["LiI", "764", "Alkali metal halide (Li⁺ + I⁻)"],
                    ["NaF", "930", "Alkali metal halide (Na⁺ + F⁻)"],
                    ["NaCl", "790", "Alkali metal halide (Na⁺ + Cl⁻)"],
                    ["NaBr", "754", "Alkali metal halide (Na⁺ + Br⁻)"],
                    ["NaI", "705", "Alkali metal halide (Na⁺ + I⁻)"],
                    ["KF", "829", "Alkali metal halide (K⁺ + F⁻)"],
                    ["KCl", "720", "Alkali metal halide (K⁺ + Cl⁻)"],
                    ["KBr", "691", "Alkali metal halide (K⁺ + Br⁻)"],
                    ["KI", "650", "Alkali metal halide (K⁺ + I⁻)"],
                    ["RbF", "795", "Alkali metal halide (Rb⁺ + F⁻)"],
                    ["RbCl", "695", "Alkali metal halide (Rb⁺ + Cl⁻)"],
                    ["RbBr", "668", "Alkali metal halide (Rb⁺ + Br⁻)"],
                    ["RbI", "632", "Alkali metal halide (Rb⁺ + I⁻)"],
                    ["CsF", "759", "Alkali metal halide (Cs⁺ + F⁻)"],
                    ["CsCl", "670", "Alkali metal halide (Cs⁺ + Cl⁻)"],
                    ["CsBr", "647", "Alkali metal halide (Cs⁺ + Br⁻)"],
                    ["CsI", "613", "Alkali metal halide (Cs⁺ + I⁻)"],
                    ["CaF₂", "2651", "Other substance (Ca²⁺ + 2F⁻)"],
                    ["BeCl₂", "3033", "Other substance (Be²⁺ + 2Cl⁻)"],
                    ["MgCl₂", "2540", "Other substance (Mg²⁺ + 2Cl⁻)"],
                    ["CaCl₂", "2271", "Other substance (Ca²⁺ + 2Cl⁻)"],
                    ["SrCl₂", "2170", "Other substance (Sr²⁺ + 2Cl⁻)"],
                    ["BaCl₂", "2069", "Other substance (Ba²⁺ + 2Cl⁻)"],
                    ["MgO", "3791", "Other substance (Mg²⁺ + O²⁻)"],
                    ["CaO", "3401", "Other substance (Ca²⁺ + O²⁻)"],
                    ["SrO", "3223", "Other substance (Sr²⁺ + O²⁻)"],
                    ["BaO", "3054", "Other substance (Ba²⁺ + O²⁻)"],
                    ["CuCl₂", "2824", "Other substance (Cu²⁺ + 2Cl⁻)"],
                    ["AgF", "974", "Other substance (Ag⁺ + F⁻)"],
                    ["AgCl", "918", "Other substance (Ag⁺ + Cl⁻)"],
                    ["AgBr", "905", "Other substance (Ag⁺ + Br⁻)"],
                    ["AgI", "892", "Other substance (Ag⁺ + I⁻)"]
                ]
            )
        case .reductionPotentials:
            return IBDataTableSpec(
                title: "19. Standard reduction potentials at 298.15 K",
                subtitle: "Oxidized species ⇌ Reduced species (1 mol dm⁻³, 100 kPa)",
                columns: ["Oxidized species ⇌ Reduced species", "E° / V"],
                rows: [
                    ["Li⁺(aq) + e⁻ ⇌ Li(s)", "−3.04"],
                    ["K⁺(aq) + e⁻ ⇌ K(s)", "−2.93"],
                    ["Ca²⁺(aq) + 2e⁻ ⇌ Ca(s)", "−2.87"],
                    ["Na⁺(aq) + e⁻ ⇌ Na(s)", "−2.71"],
                    ["Mg²⁺(aq) + 2e⁻ ⇌ Mg(s)", "−2.37"],
                    ["Al³⁺(aq) + 3e⁻ ⇌ Al(s)", "−1.66"],
                    ["Mn²⁺(aq) + 2e⁻ ⇌ Mn(s)", "−1.18"],
                    ["H₂O(l) + e⁻ ⇌ ½H₂(g) + OH⁻(aq)", "−0.83"],
                    ["Zn²⁺(aq) + 2e⁻ ⇌ Zn(s)", "−0.76"],
                    ["Fe²⁺(aq) + 2e⁻ ⇌ Fe(s)", "−0.45"],
                    ["Ni²⁺(aq) + 2e⁻ ⇌ Ni(s)", "−0.26"],
                    ["Sn²⁺(aq) + 2e⁻ ⇌ Sn(s)", "−0.14"],
                    ["Pb²⁺(aq) + 2e⁻ ⇌ Pb(s)", "−0.13"],
                    ["H⁺(aq) + e⁻ ⇌ ½H₂(g)", "0.00"],
                    ["Cu²⁺(aq) + e⁻ ⇌ Cu⁺(aq)", "+0.15"],
                    ["SO₄²⁻(aq) + 4H⁺(aq) + 2e⁻ ⇌ H₂SO₃(aq) + H₂O(l)", "+0.17"],
                    ["Cu²⁺(aq) + 2e⁻ ⇌ Cu(s)", "+0.34"],
                    ["½O₂(g) + H₂O(l) + 2e⁻ ⇌ 2OH⁻(aq)", "+0.40"],
                    ["Cu⁺(aq) + e⁻ ⇌ Cu(s)", "+0.52"],
                    ["½I₂(s) + e⁻ ⇌ I⁻(aq)", "+0.54"],
                    ["Fe³⁺(aq) + e⁻ ⇌ Fe²⁺(aq)", "+0.77"],
                    ["Ag⁺(aq) + e⁻ ⇌ Ag(s)", "+0.80"],
                    ["½Br₂(l) + e⁻ ⇌ Br⁻(aq)", "+1.09"],
                    ["½O₂(g) + 2H⁺(aq) + 2e⁻ ⇌ H₂O(l)", "+1.23"],
                    ["Cr₂O₇²⁻(aq) + 14H⁺(aq) + 6e⁻ ⇌ 2Cr³⁺(aq) + 7H₂O(l)", "+1.36"],
                    ["½Cl₂(g) + e⁻ ⇌ Cl⁻(aq)", "+1.36"],
                    ["MnO₄⁻(aq) + 8H⁺(aq) + 5e⁻ ⇌ Mn²⁺(aq) + 4H₂O(l)", "+1.51"],
                    ["½F₂(g) + e⁻ ⇌ F⁻(aq)", "+2.87"]
                ]
            )
        case .infrared:
            return IBDataTableSpec(
                title: "20. Infrared data",
                subtitle: "Characteristic ranges for infrared absorption due to stretching vibrations in organic molecules",
                columns: ["Bond", "Types of organic molecules", "Wavenumber / cm⁻¹", "Intensity"],
                rows: [
                    ["C — I", "iodoalkanes", "490–620", "strong"],
                    ["C — Br", "bromoalkanes", "500–600", "strong"],
                    ["C — Cl", "chloroalkanes", "600–800", "strong"],
                    ["C — F", "fluoroalkanes", "1000–1400", "strong"],
                    ["C — O", "alcohols, esters, ethers", "1050–1410", "strong"],
                    ["C = C", "alkenes", "1620–1680", "medium-weak; multiple bands"],
                    ["C = O", "aldehydes, ketones, carboxylic acids and esters", "1700–1750", "strong"],
                    ["C ≡ C", "alkynes", "2100–2260", "variable"],
                    ["O — H", "carboxylic acids (with hydrogen bonding)", "2500–3000", "strong, very broad"],
                    ["C — H", "alkanes, alkenes, arenes", "2850–3090", "strong"],
                    ["O — H", "alcohols and phenols (with hydrogen bonding)", "3200–3600", "strong, broad"],
                    ["N — H", "primary amines", "3300–3500", "medium; two bands"]
                ]
            )
        case .nmr:
            return IBDataTableSpec(
                title: "21. ¹H NMR data",
                subtitle: "Typical proton chemical shift values (δ) relative to tetramethylsilane (TMS)",
                columns: ["Type of proton", "Chemical shift / ppm"],
                rows: [
                    ["—CH₃", "0.9–1.0"],
                    ["—CH₂—R", "1.3–1.4"],
                    ["—CHR₂", "1.5"],
                    ["RO—C(=O)—CH₂—", "2.0–2.5"],
                    ["R—C(=O)—CH₂—", "2.2–2.7"],
                    ["Ar—CH₃ (benzene ring—CH₃)", "2.5–3.5"],
                    ["—C≡C—H", "1.8–3.1"],
                    ["—CH₂—Hal (Hal = F, Cl, Br, I)", "3.5–4.4"],
                    ["R—O—CH₂—", "3.3–3.7"],
                    ["R—C(=O)—O—CH₂—", "3.7–4.8"],
                    ["R—C(=O)—O—H (carboxylic acid)", "9.0–13.0"],
                    ["R—O—H (alcohol)", "1.0–6.0"],
                    ["—CH=CH₂", "4.5–6.0"],
                    ["Ar—OH (phenol)", "4.0–12.0"],
                    ["Ar—H (aromatic ring)", "6.9–9.0"],
                    ["R—C(=O)—H (aldehyde)", "9.4–10.0"]
                ]
            )
        case .massSpec:
            return IBDataTableSpec(
                title: "22. Mass spectral fragments lost",
                subtitle: "IB Chemistry Data Booklet (First assessment 2025, Version 1.1)",
                columns: ["Mass lost (Mᵣ)", "Possible neutral fragment lost"],
                rows: [
                    ["15", "•CH₃"],
                    ["17", "•OH"],
                    ["18", "H₂O"],
                    ["28", "CH₂=CH₂,  CO"],
                    ["29", "•CH₂CH₃,  •CHO"],
                    ["31", "•OCH₃"],
                    ["45", "•COOH"]
                ]
            )
        case .uncertainties:
            return IBDataTableSpec(
                title: "23. Uncertainties",
                subtitle: "Uncertainty propagation formulae (IB Chemistry Data Booklet, First assessment 2025)",
                columns: ["Relationship", "Uncertainty Propagation"],
                rows: [
                    ["If  y = a ± b", "then:  Δy = Δa + Δb"],
                    ["If  y = ab / c", "then:  Δy / y = Δa / a + Δb / b + Δc / c"],
                    ["If  y = aⁿ", "then:  Δy / y = | n · (Δa / a) |"]
                ]
            )
        }
    }
}

struct IBDataTableDetailView: View {
    let spec: IBDataTableSpec
    let searchQuery: String

    private var filteredRows: [[String]] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return spec.rows }
        return spec.rows.filter { row in
            row.contains { $0.lowercased().contains(q) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(spec.title)
                        .font(Font.custom("Graphik", size: 15.5).weight(.semibold))
                        .foregroundStyle(Color.black.opacity(0.88))
                    Text(spec.subtitle)
                        .font(Font.custom("Graphik", size: 11.5))
                        .foregroundStyle(Color.black.opacity(0.55))
                }
                Spacer()
                Text("\(filteredRows.count) entries")
                    .font(Font.custom("Graphik", size: 11).weight(.semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.cyan.opacity(0.12)))
            }

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    ForEach(Array(spec.columns.enumerated()), id: \.offset) { idx, col in
                        Text(col)
                            .font(Font.custom("Graphik", size: 11).weight(.semibold))
                            .foregroundStyle(Color.black.opacity(0.55))
                            .frame(maxWidth: .infinity, alignment: idx == 0 ? .leading : (idx == spec.columns.count - 1 ? .trailing : .center))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.black.opacity(0.035))

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(filteredRows.enumerated()), id: \.offset) { rIdx, row in
                            HStack(spacing: 10) {
                                ForEach(Array(row.enumerated()), id: \.offset) { cIdx, cell in
                                    Text(cell)
                                        .font(Font.custom("Graphik", size: 12).weight(cIdx == 0 ? .semibold : .medium))
                                        .foregroundStyle(cIdx == 1 ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(cIdx == 0 ? 0.88 : 0.72))
                                        .frame(maxWidth: .infinity, alignment: cIdx == 0 ? .leading : (cIdx == row.count - 1 ? .trailing : .center))
                                        .textSelection(.enabled)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(rIdx.isMultiple(of: 2) ? Color.clear : Color.black.opacity(0.018))

                            if rIdx < filteredRows.count - 1 {
                                Divider().opacity(0.35)
                            }
                        }
                    }
                }
            }
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.55))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.black.opacity(0.06), lineWidth: 1)
                    }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(LiquidGlassTileModifier(tint: Color.white.opacity(0.24), shape: RoundedRectangle(cornerRadius: 20, style: .continuous), interactive: false))
    }
}
