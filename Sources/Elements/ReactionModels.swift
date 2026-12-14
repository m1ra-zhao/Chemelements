import Combine
import Foundation
import SwiftUI

struct ChemicalSpecies: Identifiable, Hashable {
    let id: String
    let formula: String
    let name: String
    let chineseName: String
    let aliases: [String]
    let elementCounts: [Int: Int]
    let customBonds: (@MainActor ([Int]) -> (atoms: [Int], bonds: [(Int, Int, BondOrder)]))?

    init(
        id: String,
        formula: String,
        name: String,
        chineseName: String,
        aliases: [String],
        elementCounts: [Int: Int],
        customBonds: (@MainActor ([Int]) -> (atoms: [Int], bonds: [(Int, Int, BondOrder)]))? = nil
    ) {
        self.id = id
        self.formula = formula
        self.name = name
        self.chineseName = chineseName
        self.aliases = aliases
        self.elementCounts = elementCounts
        self.customBonds = customBonds
    }

    static func == (lhs: ChemicalSpecies, rhs: ChemicalSpecies) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    var englishCommonSubtitle: String {
        let asciiAliases = aliases.filter { alias in
            let trimmed = alias.trimmingCharacters(in: .whitespacesAndNewlines)
            let looksLikeFormula = trimmed.allSatisfy { $0.isLetter || $0.isNumber || "-=≡#()".contains($0) }
                && !trimmed.contains(" ")
                && (trimmed.contains(where: { $0.isNumber }) || "-=≡#".contains(where: { trimmed.contains($0) }))
            return alias.unicodeScalars.allSatisfy { $0.isASCII }
                && !looksLikeFormula
                && alias.lowercased() != id.lowercased()
                && alias.lowercased() != name.lowercased()
                && alias.contains(where: { $0.isLetter })
        }
        return asciiAliases.first?.capitalized ?? ""
    }

    @MainActor
    func makeBuilderStore(displayMode: MoleculeDisplayMode, isAutoRotating: Bool) -> MoleculeBuilderStore {
        let store = MoleculeBuilderStore()
        store.clear()
        store.displayMode = displayMode
        store.isAutoRotating = isAutoRotating
        store.canvasSize = CGSize(width: 280, height: 220)

        if let customBonds {
            let built = customBonds([])
            for z in built.atoms {
                store.atoms.append(MoleculeAtom(atomicNumber: z, position: CGPoint(x: 140, y: 110), z: 0))
            }
            for (u, v, order) in built.bonds where u < store.atoms.count && v < store.atoms.count {
                store.bonds.append(MoleculeBond(fromAtomID: store.atoms[u].id, toAtomID: store.atoms[v].id, order: order))
            }
            store.arrangeVSEPR(preserveExistingBonds: true)
            return store
        }

        for (z, count) in elementCounts.sorted(by: { $0.key < $1.key }) {
            for _ in 0..<count {
                store.atoms.append(MoleculeAtom(atomicNumber: z, position: CGPoint(x: 140, y: 110), z: 0))
            }
        }
        store.arrangeVSEPR(preserveExistingBonds: false)
        return store
    }
}

struct ReactantEntry: Identifiable {
    let id = UUID()
    let species: ChemicalSpecies
    let store: MoleculeBuilderStore
}

struct ProductEntry: Identifiable {
    let id = UUID()
    let species: ChemicalSpecies
    let coefficient: Int
    let store: MoleculeBuilderStore
}

struct ReactionOutcome {
    let equation: String
    let reactionType: String
    let conditions: String
    let notes: String
    let reactantCoefficients: [String: Int]
    let products: [(species: ChemicalSpecies, coefficient: Int)]
}

@MainActor
enum ChemicalSpeciesCatalog {
    static let all: [ChemicalSpecies] = [
        // Common Gases & Diatomics
        ChemicalSpecies(
            id: "H2", formula: "H₂", name: "Hydrogen", chineseName: "氢气",
            aliases: ["h2", "hydrogen", "h-h", "氢气", "氢"],
            elementCounts: [1: 2]
        ),
        ChemicalSpecies(
            id: "O2", formula: "O₂", name: "Oxygen", chineseName: "氧气",
            aliases: ["o2", "oxygen", "o=o", "氧气", "氧"],
            elementCounts: [8: 2]
        ),
        ChemicalSpecies(
            id: "N2", formula: "N₂", name: "Nitrogen", chineseName: "氮气",
            aliases: ["n2", "nitrogen", "n#n", "n≡n", "氮气", "氮"],
            elementCounts: [7: 2]
        ),
        ChemicalSpecies(
            id: "Cl2", formula: "Cl₂", name: "Chlorine", chineseName: "氯气",
            aliases: ["cl2", "chlorine", "cl-cl", "氯气", "氯"],
            elementCounts: [17: 2]
        ),
        ChemicalSpecies(
            id: "F2", formula: "F₂", name: "Fluorine", chineseName: "氟气",
            aliases: ["f2", "fluorine", "f-f", "氟气", "氟"],
            elementCounts: [9: 2]
        ),
        ChemicalSpecies(
            id: "Br2", formula: "Br₂", name: "Bromine", chineseName: "溴",
            aliases: ["br2", "bromine", "br-br", "溴", "液溴"],
            elementCounts: [35: 2]
        ),
        ChemicalSpecies(
            id: "O3", formula: "O₃", name: "Ozone", chineseName: "臭氧",
            aliases: ["o3", "ozone", "臭氧"],
            elementCounts: [8: 3]
        ),

        // Water & Peroxide
        ChemicalSpecies(
            id: "H2O", formula: "H₂O", name: "Water", chineseName: "水",
            aliases: ["h2o", "water", "hoh", "h-o-h", "水", "纯水", "蒸馏水"],
            elementCounts: [1: 2, 8: 1]
        ),
        ChemicalSpecies(
            id: "H2O2", formula: "H₂O₂", name: "Hydrogen Peroxide", chineseName: "过氧化氢 / 双氧水",
            aliases: ["h2o2", "hydrogen peroxide", "peroxide", "h-o-o-h", "hooh", "过氧化氢", "双氧水"],
            elementCounts: [1: 2, 8: 2]
        ),

        // Carbon Oxides & Simple Carbon
        ChemicalSpecies(
            id: "CO2", formula: "CO₂", name: "Carbon Dioxide", chineseName: "二氧化碳 / 干冰",
            aliases: ["co2", "carbon dioxide", "dry ice", "o=c=o", "二氧化碳", "干冰"],
            elementCounts: [6: 1, 8: 2]
        ),
        ChemicalSpecies(
            id: "CO", formula: "CO", name: "Carbon Monoxide", chineseName: "一氧化碳",
            aliases: ["co", "carbon monoxide", "c=o", "c≡o", "一氧化碳", "煤气"],
            elementCounts: [6: 1, 8: 1]
        ),
        ChemicalSpecies(
            id: "C", formula: "C", name: "Carbon", chineseName: "碳 / 木炭",
            aliases: ["c", "carbon", "charcoal", "graphite", "碳", "木炭", "石墨", "焦炭"],
            elementCounts: [6: 1]
        ),

        // Hydrocarbons & Organics
        ChemicalSpecies(
            id: "CH4", formula: "CH₄", name: "Methane", chineseName: "甲烷 / 沼气",
            aliases: ["ch4", "methane", "natural gas", "marsh gas", "甲烷", "沼气", "天然气"],
            elementCounts: [6: 1, 1: 4]
        ),
        ChemicalSpecies(
            id: "C2H6", formula: "C₂H₆", name: "Ethane", chineseName: "乙烷",
            aliases: ["c2h6", "ethane", "ch3ch3", "ch3-ch3", "乙烷"],
            elementCounts: [6: 2, 1: 6]
        ),
        ChemicalSpecies(
            id: "C2H4", formula: "C₂H₄", name: "Ethene (Ethylene)", chineseName: "乙烯",
            aliases: ["c2h4", "ethene", "ethylene", "ch2=ch2", "ch2ch2", "乙烯"],
            elementCounts: [6: 2, 1: 4]
        ),
        ChemicalSpecies(
            id: "C2H2", formula: "C₂H₂", name: "Ethyne (Acetylene)", chineseName: "乙炔 / 电石气",
            aliases: ["c2h2", "ethyne", "acetylene", "hc#ch", "ch#ch", "hc≡ch", "乙炔", "电石气"],
            elementCounts: [6: 2, 1: 2]
        ),
        ChemicalSpecies(
            id: "C6H6", formula: "C₆H₆", name: "Benzene", chineseName: "苯",
            aliases: ["c6h6", "benzene", "苯"],
            elementCounts: [6: 6, 1: 6]
        ),
        ChemicalSpecies(
            id: "CH3OH", formula: "CH₃OH", name: "Methanol", chineseName: "甲醇 / 木精",
            aliases: ["ch3oh", "ch4o", "methanol", "wood alcohol", "ch3-oh", "甲醇", "木精", "工业酒精"],
            elementCounts: [6: 1, 1: 4, 8: 1]
        ),
        ChemicalSpecies(
            id: "C2H5OH", formula: "C₂H₅OH", name: "Ethanol", chineseName: "乙醇 / 酒精",
            aliases: ["c2h5oh", "ch3ch2oh", "c2h6o", "ethanol", "ethyl alcohol", "alcohol", "ch3-ch2-oh", "乙醇", "酒精"],
            elementCounts: [6: 2, 1: 6, 8: 1],
            customBonds: { _ in
                // C0-C1-O2 + H3,H4,H5 on C0, H6,H7 on C1, H8 on O2
                ([6, 6, 8, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .single), (1, 2, .single),
                    (0, 3, .single), (0, 4, .single), (0, 5, .single),
                    (1, 6, .single), (1, 7, .single), (2, 8, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "CH3COOH", formula: "CH₃COOH", name: "Acetic Acid", chineseName: "乙酸 / 醋酸",
            aliases: ["ch3cooh", "c2h4o2", "acetic acid", "ethanoic acid", "vinegar", "ch3-c(=o)-oh", "ch3co2h", "乙酸", "醋酸", "冰醋酸"],
            elementCounts: [6: 2, 1: 4, 8: 2],
            customBonds: { _ in
                // C0-C1(=O2)-O3-H4 + H5,H6,H7 on C0
                ([6, 6, 8, 8, 1, 1, 1, 1], [
                    (0, 1, .single), (1, 2, .double), (1, 3, .single), (3, 4, .single),
                    (0, 5, .single), (0, 6, .single), (0, 7, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "CH3COOC2H5", formula: "CH₃COOC₂H₅", name: "Ethyl Acetate", chineseName: "乙酸乙酯",
            aliases: ["ch3cooc2h5", "c4h8o2", "ethyl acetate", "ch3cooch2ch3", "乙酸乙酯"],
            elementCounts: [6: 4, 1: 8, 8: 2],
            customBonds: { _ in
                // C0-C1(=O2)-O3-C4-C5 + H6..H13
                ([6, 6, 8, 8, 6, 6, 1, 1, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .single), (1, 2, .double), (1, 3, .single), (3, 4, .single), (4, 5, .single),
                    (0, 6, .single), (0, 7, .single), (0, 8, .single),
                    (4, 9, .single), (4, 10, .single),
                    (5, 11, .single), (5, 12, .single), (5, 13, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "CH3Cl", formula: "CH₃Cl", name: "Chloromethane", chineseName: "一氯甲烷",
            aliases: ["ch3cl", "chloromethane", "methyl chloride", "一氯甲烷", "氯甲烷"],
            elementCounts: [6: 1, 1: 3, 17: 1]
        ),
        ChemicalSpecies(
            id: "C2H4Cl2", formula: "C₂H₄Cl₂", name: "1,2-Dichloroethane", chineseName: "1,2-二氯乙烷",
            aliases: ["c2h4cl2", "ch2clch2cl", "dichloroethane", "1,2-dichloroethane", "二氯乙烷"],
            elementCounts: [6: 2, 1: 4, 17: 2],
            customBonds: { _ in
                // Cl2-C0-C1-Cl3 + H4,H5 on C0, H6,H7 on C1
                ([6, 6, 17, 17, 1, 1, 1, 1], [
                    (0, 1, .single), (0, 2, .single), (1, 3, .single),
                    (0, 4, .single), (0, 5, .single), (1, 6, .single), (1, 7, .single)
                ])
            }
        ),

        // Nitrogen & Ammonia & Acids
        ChemicalSpecies(
            id: "NH3", formula: "NH₃", name: "Ammonia", chineseName: "氨气",
            aliases: ["nh3", "ammonia", "氨气", "氨"],
            elementCounts: [7: 1, 1: 3]
        ),
        ChemicalSpecies(
            id: "NO", formula: "NO", name: "Nitric Oxide", chineseName: "一氧化氮",
            aliases: ["no", "nitric oxide", "nitrogen monoxide", "一氧化氮"],
            elementCounts: [7: 1, 8: 1]
        ),
        ChemicalSpecies(
            id: "NO2", formula: "NO₂", name: "Nitrogen Dioxide", chineseName: "二氧化氮",
            aliases: ["no2", "nitrogen dioxide", "二氧化氮"],
            elementCounts: [7: 1, 8: 2]
        ),
        ChemicalSpecies(
            id: "NH4Cl", formula: "NH₄Cl", name: "Ammonium Chloride", chineseName: "氯化铵 / 硇砂",
            aliases: ["nh4cl", "ammonium chloride", "sal ammoniac", "氯化铵", "硇砂"],
            elementCounts: [7: 1, 1: 4, 17: 1],
            customBonds: { _ in
                // N0 bonded to H1..H4, Cl5
                ([7, 1, 1, 1, 1, 17], [
                    (0, 1, .single), (0, 2, .single), (0, 3, .single), (0, 4, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "HCl", formula: "HCl", name: "Hydrogen Chloride / Hydrochloric Acid", chineseName: "氯化氢 / 盐酸",
            aliases: ["hcl", "hydrogen chloride", "hydrochloric acid", "muriatic acid", "h-cl", "氯化氢", "盐酸"],
            elementCounts: [1: 1, 17: 1]
        ),
        ChemicalSpecies(
            id: "HF", formula: "HF", name: "Hydrogen Fluoride", chineseName: "氟化氢 / 氢氟酸",
            aliases: ["hf", "hydrogen fluoride", "hydrofluoric acid", "h-f", "氟化氢", "氢氟酸"],
            elementCounts: [1: 1, 9: 1]
        ),
        ChemicalSpecies(
            id: "H2SO4", formula: "H₂SO₄", name: "Sulfuric Acid", chineseName: "硫酸",
            aliases: ["h2so4", "sulfuric acid", "sulphuric acid", "oil of vitriol", "硫酸", "浓硫酸", "稀硫酸"],
            elementCounts: [1: 2, 16: 1, 8: 4]
        ),
        ChemicalSpecies(
            id: "HNO3", formula: "HNO₃", name: "Nitric Acid", chineseName: "硝酸",
            aliases: ["hno3", "nitric acid", "aqua fortis", "硝酸"],
            elementCounts: [1: 1, 7: 1, 8: 3]
        ),
        ChemicalSpecies(
            id: "H2CO3", formula: "H₂CO₃", name: "Carbonic Acid", chineseName: "碳酸",
            aliases: ["h2co3", "carbonic acid", "碳酸"],
            elementCounts: [1: 2, 6: 1, 8: 3]
        ),
        ChemicalSpecies(
            id: "H3PO4", formula: "H₃PO₄", name: "Phosphoric Acid", chineseName: "磷酸",
            aliases: ["h3po4", "phosphoric acid", "磷酸"],
            elementCounts: [1: 3, 15: 1, 8: 4]
        ),

        // Sulfur & Phosphorus
        ChemicalSpecies(
            id: "S", formula: "S", name: "Sulfur", chineseName: "硫 / 硫磺",
            aliases: ["s", "sulfur", "sulphur", "硫", "硫磺"],
            elementCounts: [16: 1]
        ),
        ChemicalSpecies(
            id: "SO2", formula: "SO₂", name: "Sulfur Dioxide", chineseName: "二氧化硫",
            aliases: ["so2", "sulfur dioxide", "二氧化硫"],
            elementCounts: [16: 1, 8: 2]
        ),
        ChemicalSpecies(
            id: "SO3", formula: "SO₃", name: "Sulfur Trioxide", chineseName: "三氧化硫",
            aliases: ["so3", "sulfur trioxide", "三氧化硫"],
            elementCounts: [16: 1, 8: 3]
        ),
        ChemicalSpecies(
            id: "P", formula: "P", name: "Phosphorus", chineseName: "磷",
            aliases: ["p", "phosphorus", "磷", "红磷", "白磷"],
            elementCounts: [15: 1]
        ),
        ChemicalSpecies(
            id: "P4O10", formula: "P₄O₁₀", name: "Phosphorus Pentoxide", chineseName: "五氧化二磷",
            aliases: ["p4o10", "p2o5", "phosphorus pentoxide", "五氧化二磷"],
            elementCounts: [15: 4, 8: 10]
        ),

        // Metals, Bases, Salts & Oxides
        ChemicalSpecies(
            id: "Na", formula: "Na", name: "Sodium", chineseName: "钠",
            aliases: ["na", "sodium", "钠", "金属钠"],
            elementCounts: [11: 1]
        ),
        ChemicalSpecies(
            id: "Mg", formula: "Mg", name: "Magnesium", chineseName: "镁",
            aliases: ["mg", "magnesium", "镁", "镁条"],
            elementCounts: [12: 1]
        ),
        ChemicalSpecies(
            id: "Al", formula: "Al", name: "Aluminum", chineseName: "铝",
            aliases: ["al", "aluminum", "aluminium", "铝"],
            elementCounts: [13: 1]
        ),
        ChemicalSpecies(
            id: "Fe", formula: "Fe", name: "Iron", chineseName: "铁",
            aliases: ["fe", "iron", "铁", "铁粉"],
            elementCounts: [26: 1]
        ),
        ChemicalSpecies(
            id: "Cu", formula: "Cu", name: "Copper", chineseName: "铜",
            aliases: ["cu", "copper", "铜"],
            elementCounts: [29: 1]
        ),
        ChemicalSpecies(
            id: "Zn", formula: "Zn", name: "Zinc", chineseName: "锌",
            aliases: ["zn", "zinc", "锌", "锌粒"],
            elementCounts: [30: 1]
        ),
        ChemicalSpecies(
            id: "Xe", formula: "Xe", name: "Xenon", chineseName: "氙气",
            aliases: ["xe", "xenon", "氙", "氙气"],
            elementCounts: [54: 1]
        ),
        ChemicalSpecies(
            id: "XeF6", formula: "XeF₆", name: "Xenon Hexafluoride", chineseName: "六氟化氙",
            aliases: ["xef6", "xenon hexafluoride", "六氟化氙"],
            elementCounts: [54: 1, 9: 6]
        ),
        ChemicalSpecies(
            id: "NaOH", formula: "NaOH", name: "Sodium Hydroxide", chineseName: "氢氧化钠 / 烧碱",
            aliases: ["naoh", "sodium hydroxide", "caustic soda", "lye", "氢氧化钠", "烧碱", "火碱", "苛性钠"],
            elementCounts: [11: 1, 8: 1, 1: 1],
            customBonds: { _ in
                // Na0 - O1 - H2
                ([11, 8, 1], [(0, 1, .single), (1, 2, .single)])
            }
        ),
        ChemicalSpecies(
            id: "NaCl", formula: "NaCl", name: "Sodium Chloride", chineseName: "氯化钠 / 食盐",
            aliases: ["nacl", "sodium chloride", "table salt", "salt", "氯化钠", "食盐"],
            elementCounts: [11: 1, 17: 1]
        ),
        ChemicalSpecies(
            id: "Na2CO3", formula: "Na₂CO₃", name: "Sodium Carbonate", chineseName: "碳酸钠 / 纯碱 / 苏打",
            aliases: ["na2co3", "sodium carbonate", "soda ash", "washing soda", "碳酸钠", "纯碱", "苏打"],
            elementCounts: [11: 2, 6: 1, 8: 3],
            customBonds: { _ in
                // C0(=O1)(-O2-Na4)(-O3-Na5)
                ([6, 8, 8, 8, 11, 11], [
                    (0, 1, .double), (0, 2, .single), (0, 3, .single),
                    (2, 4, .single), (3, 5, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "NaHCO3", formula: "NaHCO₃", name: "Sodium Bicarbonate", chineseName: "碳酸氢钠 / 小苏打",
            aliases: ["nahco3", "sodium bicarbonate", "baking soda", "碳酸氢钠", "小苏打"],
            elementCounts: [11: 1, 1: 1, 6: 1, 8: 3],
            customBonds: { _ in
                // C0(=O1)(-O2-H4)(-O3-Na5)
                ([6, 8, 8, 8, 1, 11], [
                    (0, 1, .double), (0, 2, .single), (0, 3, .single),
                    (2, 4, .single), (3, 5, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "Na2SO4", formula: "Na₂SO₄", name: "Sodium Sulfate", chineseName: "硫酸钠 / 芒硝",
            aliases: ["na2so4", "sodium sulfate", "glauber's salt", "硫酸钠", "芒硝"],
            elementCounts: [11: 2, 16: 1, 8: 4],
            customBonds: { _ in
                ([16, 8, 8, 8, 8, 11, 11], [
                    (0, 1, .double), (0, 2, .double), (0, 3, .single), (0, 4, .single),
                    (3, 5, .single), (4, 6, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "NaNO3", formula: "NaNO₃", name: "Sodium Nitrate", chineseName: "硝酸钠",
            aliases: ["nano3", "sodium nitrate", "硝酸钠"],
            elementCounts: [11: 1, 7: 1, 8: 3],
            customBonds: { _ in
                ([7, 8, 8, 8, 11], [
                    (0, 1, .double), (0, 2, .single), (0, 3, .single), (3, 4, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "CH3COONa", formula: "CH₃COONa", name: "Sodium Acetate", chineseName: "乙酸钠 / 醋酸钠",
            aliases: ["ch3coona", "sodium acetate", "乙酸钠", "醋酸钠"],
            elementCounts: [6: 2, 1: 3, 8: 2, 11: 1],
            customBonds: { _ in
                ([6, 6, 8, 8, 11, 1, 1, 1], [
                    (0, 1, .single), (1, 2, .double), (1, 3, .single), (3, 4, .single),
                    (0, 5, .single), (0, 6, .single), (0, 7, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "CaO", formula: "CaO", name: "Calcium Oxide", chineseName: "氧化钙 / 生石灰",
            aliases: ["cao", "calcium oxide", "quicklime", "氧化钙", "生石灰"],
            elementCounts: [20: 1, 8: 1]
        ),
        ChemicalSpecies(
            id: "Ca(OH)2", formula: "Ca(OH)₂", name: "Calcium Hydroxide", chineseName: "氢氧化钙 / 熟石灰",
            aliases: ["ca(oh)2", "caoh2", "calcium hydroxide", "slaked lime", "limewater", "氢氧化钙", "熟石灰", "消石灰", "石灰水"],
            elementCounts: [20: 1, 8: 2, 1: 2],
            customBonds: { _ in
                // H3 - O1 - Ca0 - O2 - H4
                ([20, 8, 8, 1, 1], [
                    (0, 1, .single), (0, 2, .single), (1, 3, .single), (2, 4, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "CaCO3", formula: "CaCO₃", name: "Calcium Carbonate", chineseName: "碳酸钙 / 石灰石",
            aliases: ["caco3", "calcium carbonate", "limestone", "marble", "chalk", "碳酸钙", "石灰石", "大理石"],
            elementCounts: [20: 1, 6: 1, 8: 3],
            customBonds: { _ in
                // C0(=O1)(-O2-Ca4)(-O3)
                ([6, 8, 8, 8, 20], [
                    (0, 1, .double), (0, 2, .single), (0, 3, .single), (2, 4, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "CaCl2", formula: "CaCl₂", name: "Calcium Chloride", chineseName: "氯化钙",
            aliases: ["cacl2", "calcium chloride", "氯化钙"],
            elementCounts: [20: 1, 17: 2]
        ),
        ChemicalSpecies(
            id: "MgO", formula: "MgO", name: "Magnesium Oxide", chineseName: "氧化镁",
            aliases: ["mgo", "magnesium oxide", "氧化镁"],
            elementCounts: [12: 1, 8: 1]
        ),
        ChemicalSpecies(
            id: "MgCl2", formula: "MgCl₂", name: "Magnesium Chloride", chineseName: "氯化镁",
            aliases: ["mgcl2", "magnesium chloride", "氯化镁"],
            elementCounts: [12: 1, 17: 2]
        ),
        ChemicalSpecies(
            id: "AlCl3", formula: "AlCl₃", name: "Aluminum Chloride", chineseName: "氯化铝",
            aliases: ["alcl3", "aluminum chloride", "氯化铝"],
            elementCounts: [13: 1, 17: 3]
        ),
        ChemicalSpecies(
            id: "ZnCl2", formula: "ZnCl₂", name: "Zinc Chloride", chineseName: "氯化锌",
            aliases: ["zncl2", "zinc chloride", "氯化锌"],
            elementCounts: [30: 1, 17: 2]
        ),
        ChemicalSpecies(
            id: "ZnSO4", formula: "ZnSO₄", name: "Zinc Sulfate", chineseName: "硫酸锌",
            aliases: ["znso4", "zinc sulfate", "硫酸锌"],
            elementCounts: [30: 1, 16: 1, 8: 4],
            customBonds: { _ in
                ([16, 8, 8, 8, 8, 30], [
                    (0, 1, .double), (0, 2, .double), (0, 3, .single), (0, 4, .single), (3, 5, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "FeCl2", formula: "FeCl₂", name: "Iron(II) Chloride", chineseName: "氯化亚铁",
            aliases: ["fecl2", "iron(ii) chloride", "ferrous chloride", "氯化亚铁"],
            elementCounts: [26: 1, 17: 2]
        ),
        ChemicalSpecies(
            id: "Fe2O3", formula: "Fe₂O₃", name: "Iron(III) Oxide", chineseName: "氧化铁 / 铁锈",
            aliases: ["fe2o3", "iron(iii) oxide", "ferric oxide", "rust", "氧化铁", "铁锈"],
            elementCounts: [26: 2, 8: 3]
        ),
        ChemicalSpecies(
            id: "FeSO4", formula: "FeSO₄", name: "Iron(II) Sulfate", chineseName: "硫酸亚铁 / 绿矾",
            aliases: ["feso4", "iron(ii) sulfate", "ferrous sulfate", "硫酸亚铁", "绿矾"],
            elementCounts: [26: 1, 16: 1, 8: 4],
            customBonds: { _ in
                ([16, 8, 8, 8, 8, 26], [
                    (0, 1, .double), (0, 2, .double), (0, 3, .single), (0, 4, .single), (3, 5, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "CuO", formula: "CuO", name: "Copper(II) Oxide", chineseName: "氧化铜",
            aliases: ["cuo", "copper oxide", "copper(ii) oxide", "氧化铜"],
            elementCounts: [29: 1, 8: 1]
        ),
        ChemicalSpecies(
            id: "CuSO4", formula: "CuSO₄", name: "Copper(II) Sulfate", chineseName: "硫酸铜 / 胆矾",
            aliases: ["cuso4", "copper sulfate", "copper(ii) sulfate", "blue vitriol", "硫酸铜", "胆矾", "蓝矾"],
            elementCounts: [29: 1, 16: 1, 8: 4],
            customBonds: { _ in
                ([16, 8, 8, 8, 8, 29], [
                    (0, 1, .double), (0, 2, .double), (0, 3, .single), (0, 4, .single), (3, 5, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "Cu(OH)2", formula: "Cu(OH)₂", name: "Copper(II) Hydroxide", chineseName: "氢氧化铜",
            aliases: ["cu(oh)2", "cuoh2", "copper hydroxide", "copper(ii) hydroxide", "氢氧化铜"],
            elementCounts: [29: 1, 8: 2, 1: 2],
            customBonds: { _ in
                ([29, 8, 8, 1, 1], [
                    (0, 1, .single), (0, 2, .single), (1, 3, .single), (2, 4, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "AgNO3", formula: "AgNO₃", name: "Silver Nitrate", chineseName: "硝酸银",
            aliases: ["agno3", "silver nitrate", "lunar caustic", "硝酸银"],
            elementCounts: [47: 1, 7: 1, 8: 3],
            customBonds: { _ in
                ([7, 8, 8, 8, 47], [
                    (0, 1, .double), (0, 2, .single), (0, 3, .single), (3, 4, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "AgCl", formula: "AgCl", name: "Silver Chloride", chineseName: "氯化银",
            aliases: ["agcl", "silver chloride", "氯化银"],
            elementCounts: [47: 1, 17: 1]
        ),
        ChemicalSpecies(
            id: "BaCl2", formula: "BaCl₂", name: "Barium Chloride", chineseName: "氯化钡",
            aliases: ["bacl2", "barium chloride", "氯化钡"],
            elementCounts: [56: 1, 17: 2]
        ),
        ChemicalSpecies(
            id: "BaSO4", formula: "BaSO₄", name: "Barium Sulfate", chineseName: "硫酸钡 / 钡餐",
            aliases: ["baso4", "barium sulfate", "硫酸钡", "钡餐"],
            elementCounts: [56: 1, 16: 1, 8: 4],
            customBonds: { _ in
                ([16, 8, 8, 8, 8, 56], [
                    (0, 1, .double), (0, 2, .double), (0, 3, .single), (0, 4, .single), (3, 5, .single)
                ])
            }
        )
    ]

    static let byID: [String: ChemicalSpecies] = Dictionary(uniqueKeysWithValues: (all + extendedHidden).map { ($0.id, $0) })

    /// Additional IUPAC / common compounds that are searchable without cluttering the left palette
    static let extendedHidden: [ChemicalSpecies] = [
        ChemicalSpecies(id: "C3H8", formula: "C₃H₈", name: "Propane", chineseName: "Propane", aliases: ["c3h8", "propane", "ch3ch2ch3"], elementCounts: [6: 3, 1: 8]),
        ChemicalSpecies(id: "C4H10", formula: "C₄H₁₀", name: "Butane", chineseName: "Butane", aliases: ["c4h10", "butane", "n-butane", "isobutane", "2-methylpropane"], elementCounts: [6: 4, 1: 10]),
        ChemicalSpecies(id: "C5H12", formula: "C₅H₁₂", name: "Pentane", chineseName: "Pentane", aliases: ["c5h12", "pentane", "n-pentane", "isopentane", "neopentane"], elementCounts: [6: 5, 1: 12]),
        ChemicalSpecies(id: "C6H14", formula: "C₆H₁₄", name: "Hexane", chineseName: "Hexane", aliases: ["c6h14", "hexane", "n-hexane"], elementCounts: [6: 6, 1: 14]),
        ChemicalSpecies(
            id: "C7H8", formula: "C₇H₈", name: "Toluene", chineseName: "Methylbenzene",
            aliases: ["c7h8", "toluene", "methylbenzene"], elementCounts: [6: 7, 1: 8],
            customBonds: { _ in
                ([6, 6, 6, 6, 6, 6, 6, 1, 1, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .double), (1, 2, .single), (2, 3, .double), (3, 4, .single), (4, 5, .double), (5, 0, .single),
                    (0, 6, .single), (1, 7, .single), (2, 8, .single), (3, 9, .single), (4, 10, .single), (5, 11, .single),
                    (6, 12, .single), (6, 13, .single), (6, 14, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "C6H5OH", formula: "C₆H₅OH", name: "Phenol", chineseName: "Benzenol",
            aliases: ["c6h5oh", "c6h6o", "phenol", "benzenol", "hydroxybenzene", "carbolic acid"], elementCounts: [6: 6, 1: 6, 8: 1],
            customBonds: { _ in
                ([6, 6, 6, 6, 6, 6, 8, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .double), (1, 2, .single), (2, 3, .double), (3, 4, .single), (4, 5, .double), (5, 0, .single),
                    (0, 6, .single), (6, 7, .single), (1, 8, .single), (2, 9, .single), (3, 10, .single), (4, 11, .single), (5, 12, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "C6H5NH2", formula: "C₆H₅NH₂", name: "Aniline", chineseName: "Benzenamine",
            aliases: ["c6h5nh2", "c6h7n", "aniline", "benzenamine", "aminobenzene"], elementCounts: [6: 6, 1: 7, 7: 1],
            customBonds: { _ in
                ([6, 6, 6, 6, 6, 6, 7, 1, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .double), (1, 2, .single), (2, 3, .double), (3, 4, .single), (4, 5, .double), (5, 0, .single),
                    (0, 6, .single), (6, 7, .single), (6, 8, .single),
                    (1, 9, .single), (2, 10, .single), (3, 11, .single), (4, 12, .single), (5, 13, .single)
                ])
            }
        ),
        ChemicalSpecies(id: "C6H5COOH", formula: "C₆H₅COOH", name: "Benzoic Acid", chineseName: "Benzenecarboxylic acid", aliases: ["c6h5cooh", "c7h6o2", "benzoic acid", "benzenecarboxylic acid"], elementCounts: [6: 7, 1: 6, 8: 2]),
        ChemicalSpecies(id: "HCHO", formula: "HCHO", name: "Formaldehyde", chineseName: "Methanal", aliases: ["hcho", "ch2o", "formaldehyde", "methanal", "formalin"], elementCounts: [6: 1, 1: 2, 8: 1]),
        ChemicalSpecies(id: "CH3CHO", formula: "CH₃CHO", name: "Acetaldehyde", chineseName: "Ethanal", aliases: ["ch3cho", "c2h4o", "acetaldehyde", "ethanal"], elementCounts: [6: 2, 1: 4, 8: 1]),
        ChemicalSpecies(
            id: "CH3COCH3", formula: "CH₃COCH₃", name: "Acetone", chineseName: "Propanone",
            aliases: ["ch3coch3", "c3h6o", "acetone", "propanone", "propan-2-one", "dimethyl ketone"], elementCounts: [6: 3, 1: 6, 8: 1],
            customBonds: { _ in
                ([6, 6, 6, 8, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .single), (1, 2, .single), (1, 3, .double),
                    (0, 4, .single), (0, 5, .single), (0, 6, .single),
                    (2, 7, .single), (2, 8, .single), (2, 9, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "HCOOH", formula: "HCOOH", name: "Formic Acid", chineseName: "Methanoic acid",
            aliases: ["hcooh", "ch2o2", "formic acid", "methanoic acid"], elementCounts: [6: 1, 1: 2, 8: 2],
            customBonds: { _ in ([6, 8, 8, 1, 1], [(0, 1, .double), (0, 2, .single), (0, 3, .single), (2, 4, .single)]) }
        ),
        ChemicalSpecies(id: "H2C2O4", formula: "H₂C₂O₄", name: "Oxalic Acid", chineseName: "Ethanedioic acid", aliases: ["h2c2o4", "oxalic acid", "ethanedioic acid"], elementCounts: [1: 2, 6: 2, 8: 4]),
        ChemicalSpecies(id: "CHCl3", formula: "CHCl₃", name: "Chloroform", chineseName: "Trichloromethane", aliases: ["chcl3", "chloroform", "trichloromethane"], elementCounts: [6: 1, 1: 1, 17: 3]),
        ChemicalSpecies(id: "CCl4", formula: "CCl₄", name: "Carbon Tetrachloride", chineseName: "Tetrachloromethane", aliases: ["ccl4", "carbon tetrachloride", "tetrachloromethane"], elementCounts: [6: 1, 17: 4]),
        ChemicalSpecies(
            id: "CO(NH2)2", formula: "CO(NH₂)₂", name: "Urea", chineseName: "Carbamide",
            aliases: ["co(nh2)2", "ch4n2o", "urea", "carbamide"], elementCounts: [6: 1, 8: 1, 7: 2, 1: 4],
            customBonds: { _ in
                ([6, 8, 7, 7, 1, 1, 1, 1], [
                    (0, 1, .double), (0, 2, .single), (0, 3, .single),
                    (2, 4, .single), (2, 5, .single), (3, 6, .single), (3, 7, .single)
                ])
            }
        ),
        ChemicalSpecies(id: "HCN", formula: "HCN", name: "Hydrogen Cyanide", chineseName: "Prussic acid", aliases: ["hcn", "hydrogen cyanide", "hydrocyanic acid", "prussic acid"], elementCounts: [1: 1, 6: 1, 7: 1]),
        ChemicalSpecies(id: "H2S", formula: "H₂S", name: "Hydrogen Sulfide", chineseName: "Hydrosulfuric acid", aliases: ["h2s", "hydrogen sulfide", "dihydrogen sulfide"], elementCounts: [1: 2, 16: 1]),
        ChemicalSpecies(id: "HBr", formula: "HBr", name: "Hydrogen Bromide", chineseName: "Hydrobromic acid", aliases: ["hbr", "hydrogen bromide", "hydrobromic acid"], elementCounts: [1: 1, 35: 1]),
        ChemicalSpecies(id: "HI", formula: "HI", name: "Hydrogen Iodide", chineseName: "Hydroiodic acid", aliases: ["hi", "hydrogen iodide", "hydroiodic acid"], elementCounts: [1: 1, 53: 1]),
        ChemicalSpecies(id: "PH3", formula: "PH₃", name: "Phosphine", chineseName: "Phosphane", aliases: ["ph3", "phosphine", "phosphane", "phosphorus trihydride"], elementCounts: [15: 1, 1: 3]),
        ChemicalSpecies(id: "SiH4", formula: "SiH₄", name: "Silane", chineseName: "Silicon tetrahydride", aliases: ["sih4", "silane", "silicon tetrahydride"], elementCounts: [14: 1, 1: 4]),
        ChemicalSpecies(id: "B2H6", formula: "B₂H₆", name: "Diborane", chineseName: "Diborane(6)", aliases: ["b2h6", "diborane", "diborane(6)"], elementCounts: [5: 2, 1: 6]),
        ChemicalSpecies(id: "N2H4", formula: "N₂H₄", name: "Hydrazine", chineseName: "Diazane", aliases: ["n2h4", "hydrazine", "diazane"], elementCounts: [7: 2, 1: 4]),
        ChemicalSpecies(id: "N2O", formula: "N₂O", name: "Nitrous Oxide", chineseName: "Dinitrogen monoxide", aliases: ["n2o", "nitrous oxide", "dinitrogen monoxide", "laughing gas"], elementCounts: [7: 2, 8: 1]),
        ChemicalSpecies(id: "N2O4", formula: "N₂O₄", name: "Dinitrogen Tetroxide", chineseName: "Nitrogen tetroxide", aliases: ["n2o4", "dinitrogen tetroxide", "nitrogen tetroxide"], elementCounts: [7: 2, 8: 4]),
        ChemicalSpecies(id: "SF6", formula: "SF₆", name: "Sulfur Hexafluoride", chineseName: "Sulfur(VI) fluoride", aliases: ["sf6", "sulfur hexafluoride"], elementCounts: [16: 1, 9: 6]),
        ChemicalSpecies(id: "PCl5", formula: "PCl₅", name: "Phosphorus Pentachloride", chineseName: "Phosphorus(V) chloride", aliases: ["pcl5", "phosphorus pentachloride"], elementCounts: [15: 1, 17: 5]),
        ChemicalSpecies(id: "PCl3", formula: "PCl₃", name: "Phosphorus Trichloride", chineseName: "Phosphorus(III) chloride", aliases: ["pcl3", "phosphorus trichloride"], elementCounts: [15: 1, 17: 3]),
        ChemicalSpecies(id: "SOCl2", formula: "SOCl₂", name: "Thionyl Chloride", chineseName: "Sulfinyl chloride", aliases: ["socl2", "thionyl chloride", "sulfinyl chloride"], elementCounts: [16: 1, 8: 1, 17: 2]),
        ChemicalSpecies(id: "POCl3", formula: "POCl₃", name: "Phosphoryl Chloride", chineseName: "Phosphorus oxychloride", aliases: ["pocl3", "phosphoryl chloride", "phosphorus oxychloride"], elementCounts: [15: 1, 8: 1, 17: 3]),
        ChemicalSpecies(id: "HClO4", formula: "HClO₄", name: "Perchloric Acid", chineseName: "Hydrogen perchlorate", aliases: ["hclo4", "perchloric acid"], elementCounts: [1: 1, 17: 1, 8: 4]),
        ChemicalSpecies(id: "H3BO3", formula: "H₃BO₃", name: "Boric Acid", chineseName: "Orthoboric acid", aliases: ["h3bo3", "boric acid", "orthoboric acid"], elementCounts: [1: 3, 5: 1, 8: 3]),
        ChemicalSpecies(id: "KOH", formula: "KOH", name: "Potassium Hydroxide", chineseName: "Caustic potash", aliases: ["koh", "potassium hydroxide", "caustic potash"], elementCounts: [19: 1, 8: 1, 1: 1]),
        ChemicalSpecies(id: "LiOH", formula: "LiOH", name: "Lithium Hydroxide", chineseName: "Lithium hydroxide", aliases: ["lioh", "lithium hydroxide"], elementCounts: [3: 1, 8: 1, 1: 1]),
        ChemicalSpecies(id: "KMnO4", formula: "KMnO₄", name: "Potassium Permanganate", chineseName: "Potassium manganate(VII)", aliases: ["kmno4", "potassium permanganate", "potassium manganate(vii)"], elementCounts: [19: 1, 25: 1, 8: 4]),
        ChemicalSpecies(id: "K2Cr2O7", formula: "K₂Cr₂O₇", name: "Potassium Dichromate", chineseName: "Potassium dichromate(VI)", aliases: ["k2cr2o7", "potassium dichromate"], elementCounts: [19: 2, 24: 2, 8: 7]),
        ChemicalSpecies(id: "NH4NO3", formula: "NH₄NO₃", name: "Ammonium Nitrate", chineseName: "Ammonium nitrate", aliases: ["nh4no3", "ammonium nitrate"], elementCounts: [7: 2, 1: 4, 8: 3]),
        ChemicalSpecies(id: "SiO2", formula: "SiO₂", name: "Silicon Dioxide", chineseName: "Silica / Quartz", aliases: ["sio2", "silicon dioxide", "silica", "quartz"], elementCounts: [14: 1, 8: 2]),
        ChemicalSpecies(id: "Al2O3", formula: "Al₂O₃", name: "Aluminum Oxide", chineseName: "Alumina", aliases: ["al2o3", "aluminum oxide", "aluminium oxide", "alumina"], elementCounts: [13: 2, 8: 3]),
        ChemicalSpecies(id: "K", formula: "K", name: "Potassium", chineseName: "Potassium", aliases: ["k", "potassium"], elementCounts: [19: 1]),
        ChemicalSpecies(id: "Li", formula: "Li", name: "Lithium", chineseName: "Lithium", aliases: ["li", "lithium"], elementCounts: [3: 1]),
        ChemicalSpecies(id: "Ca", formula: "Ca", name: "Calcium", chineseName: "Calcium", aliases: ["ca", "calcium"], elementCounts: [20: 1]),

        // Sugars & Biomolecules
        ChemicalSpecies(
            id: "C6H12O6", formula: "C₆H₁₂O₆", name: "Glucose", chineseName: "Dextrose",
            aliases: ["c6h12o6", "glucose", "d-glucose", "dextrose", "grape sugar", "blood sugar"],
            elementCounts: [6: 6, 1: 12, 8: 6],
            customBonds: { _ in
                // Alpha-D-glucopyranose 6-membered ring: C1(0)-C2(1)-C3(2)-C4(3)-C5(4)-O5(5)-C1(0) + C6(6) + O1(7)..O4(10), O6(11) + H12..H23
                ([6, 6, 6, 6, 6, 8, 6, 8, 8, 8, 8, 8, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .single), (1, 2, .single), (2, 3, .single), (3, 4, .single), (4, 5, .single), (5, 0, .single),
                    (4, 6, .single), (0, 7, .single), (1, 8, .single), (2, 9, .single), (3, 10, .single), (6, 11, .single),
                    (0, 12, .single), (1, 13, .single), (2, 14, .single), (3, 15, .single), (4, 16, .single),
                    (6, 17, .single), (6, 18, .single),
                    (7, 19, .single), (8, 20, .single), (9, 21, .single), (10, 22, .single), (11, 23, .single)
                ])
            }
        ),
        ChemicalSpecies(id: "Fructose", formula: "C₆H₁₂O₆", name: "Fructose", chineseName: "Fruit sugar", aliases: ["fructose", "fruit sugar", "levulose"], elementCounts: [6: 6, 1: 12, 8: 6]),
        ChemicalSpecies(id: "C12H22O11", formula: "C₁₂H₂₂O₁₁", name: "Sucrose", chineseName: "Table sugar", aliases: ["c12h22o11", "sucrose", "cane sugar", "beet sugar"], elementCounts: [6: 12, 1: 22, 8: 11]),
        ChemicalSpecies(id: "Lactose", formula: "C₁₂H₂₂O₁₁", name: "Lactose", chineseName: "Milk sugar", aliases: ["lactose", "milk sugar"], elementCounts: [6: 12, 1: 22, 8: 11]),
        ChemicalSpecies(id: "Maltose", formula: "C₁₂H₂₂O₁₁", name: "Maltose", chineseName: "Malt sugar", aliases: ["maltose", "malt sugar"], elementCounts: [6: 12, 1: 22, 8: 11]),
        ChemicalSpecies(id: "C3H6O3", formula: "C₃H₆O₃", name: "Lactic Acid", chineseName: "2-Hydroxypropanoic acid", aliases: ["c3h6o3", "lactic acid", "2-hydroxypropanoic acid"], elementCounts: [6: 3, 1: 6, 8: 3]),
        ChemicalSpecies(id: "C6H8O7", formula: "C₆H₈O₇", name: "Citric Acid", chineseName: "Citric acid", aliases: ["c6h8o7", "citric acid"], elementCounts: [6: 6, 1: 8, 8: 7]),
        ChemicalSpecies(id: "C6H8O6", formula: "C₆H₈O₆", name: "Ascorbic Acid", chineseName: "Vitamin C", aliases: ["c6h8o6", "ascorbic acid", "vitamin c"], elementCounts: [6: 6, 1: 8, 8: 6]),
        ChemicalSpecies(
            id: "C2H5NO2", formula: "C₂H₅NO₂", name: "Glycine", chineseName: "Aminoacetic acid",
            aliases: ["c2h5no2", "glycine", "aminoacetic acid"], elementCounts: [6: 2, 1: 5, 7: 1, 8: 2],
            customBonds: { _ in IUPACParser.buildAminoAcidGraph("glycine") ?? ([], []) }
        ),
        ChemicalSpecies(
            id: "C3H8O3", formula: "C₃H₈O₃", name: "Glycerol", chineseName: "Glycerin",
            aliases: ["c3h8o3", "glycerol", "glycerin", "propane-1,2,3-triol"], elementCounts: [6: 3, 1: 8, 8: 3],
            customBonds: { _ in
                ([6, 6, 6, 8, 8, 8, 1, 1, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .single), (1, 2, .single), (0, 3, .single), (1, 4, .single), (2, 5, .single),
                    (3, 6, .single), (4, 7, .single), (5, 8, .single),
                    (0, 9, .single), (0, 10, .single), (1, 11, .single), (2, 12, .single), (2, 13, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "C2H6O2", formula: "C₂H₆O₂", name: "Ethylene Glycol", chineseName: "Ethane-1,2-diol",
            aliases: ["c2h6o2", "ethylene glycol", "ethane-1,2-diol", "antifreeze"], elementCounts: [6: 2, 1: 6, 8: 2],
            customBonds: { _ in
                ([6, 6, 8, 8, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .single), (0, 2, .single), (1, 3, .single),
                    (2, 4, .single), (3, 5, .single), (0, 6, .single), (0, 7, .single), (1, 8, .single), (1, 9, .single)
                ])
            }
        ),
        ChemicalSpecies(
            id: "C8H10N4O2", formula: "C₈H₁₀N₄O₂", name: "Caffeine", chineseName: "Caffeine",
            aliases: ["c8h10n4o2", "caffeine"], elementCounts: [6: 8, 1: 10, 7: 4, 8: 2],
            customBonds: { _ in IUPACParser.buildMolecularGraph("caffeine") ?? ([], []) }
        ),

        // Named-Reaction Substrates, Reagents & Products
        ChemicalSpecies(id: "C7H6O3", formula: "C₇H₆O₃", name: "Salicylic Acid", chineseName: "2-Hydroxybenzoic acid", aliases: ["c7h6o3", "salicylic acid", "2-hydroxybenzoic acid"], elementCounts: [6: 7, 1: 6, 8: 3]),
        ChemicalSpecies(id: "C9H8O4", formula: "C₉H₈O₄", name: "Aspirin", chineseName: "Acetylsalicylic acid", aliases: ["c9h8o4", "aspirin", "acetylsalicylic acid"], elementCounts: [6: 9, 1: 8, 8: 4]),
        ChemicalSpecies(id: "C4H6O3", formula: "C₄H₆O₃", name: "Acetic Anhydride", chineseName: "Ethanoic anhydride", aliases: ["c4h6o3", "acetic anhydride", "ethanoic anhydride"], elementCounts: [6: 4, 1: 6, 8: 3]),
        ChemicalSpecies(id: "C6H5CHO", formula: "C₆H₅CHO", name: "Benzaldehyde", chineseName: "Benzenecarbaldehyde", aliases: ["c6h5cho", "c7h6o", "benzaldehyde"], elementCounts: [6: 7, 1: 6, 8: 1]),
        ChemicalSpecies(id: "C8H8O", formula: "C₈H₈O", name: "Acetophenone", chineseName: "1-Phenylethanone", aliases: ["c8h8o", "acetophenone", "methyl phenyl ketone"], elementCounts: [6: 8, 1: 8, 8: 1]),
        ChemicalSpecies(id: "CH3COCl", formula: "CH₃COCl", name: "Acetyl Chloride", chineseName: "Ethanoyl chloride", aliases: ["ch3cocl", "c2h3clo", "acetyl chloride", "ethanoyl chloride"], elementCounts: [6: 2, 1: 3, 17: 1, 8: 1]),
        ChemicalSpecies(id: "C4H6", formula: "C₄H₆", name: "1,3-Butadiene", chineseName: "Buta-1,3-diene", aliases: ["c4h6", "1,3-butadiene", "butadiene", "buta-1,3-diene"], elementCounts: [6: 4, 1: 6]),
        ChemicalSpecies(id: "C6H10", formula: "C₆H₁₀", name: "Cyclohexene", chineseName: "Cyclohexene", aliases: ["c6h10", "cyclohexene"], elementCounts: [6: 6, 1: 10]),
        ChemicalSpecies(id: "C6H5NO2", formula: "C₆H₅NO₂", name: "Nitrobenzene", chineseName: "Nitrobenzene", aliases: ["c6h5no2", "nitrobenzene"], elementCounts: [6: 6, 1: 5, 7: 1, 8: 2]),
        ChemicalSpecies(id: "C6H5Cl", formula: "C₆H₅Cl", name: "Chlorobenzene", chineseName: "Chlorobenzene", aliases: ["c6h5cl", "chlorobenzene"], elementCounts: [6: 6, 1: 5, 17: 1]),
        ChemicalSpecies(id: "C6H5Br", formula: "C₆H₅Br", name: "Bromobenzene", chineseName: "Bromobenzene", aliases: ["c6h5br", "bromobenzene"], elementCounts: [6: 6, 1: 5, 35: 1]),
        ChemicalSpecies(id: "C8H8", formula: "C₈H₈", name: "Styrene", chineseName: "Phenylethene", aliases: ["c8h8", "styrene", "vinylbenzene"], elementCounts: [6: 8, 1: 8]),
        ChemicalSpecies(id: "C5H5N", formula: "C₅H₅N", name: "Pyridine", chineseName: "Azine", aliases: ["c5h5n", "pyridine"], elementCounts: [6: 5, 1: 5, 7: 1]),
        ChemicalSpecies(id: "CH3CN", formula: "CH₃CN", name: "Acetonitrile", chineseName: "Ethanenitrile", aliases: ["ch3cn", "c2h3n", "acetonitrile", "methyl cyanide"], elementCounts: [6: 2, 1: 3, 7: 1]),
        ChemicalSpecies(id: "C4H6O", formula: "C₄H₆O", name: "Crotonaldehyde", chineseName: "But-2-enal", aliases: ["c4h6o", "crotonaldehyde", "but-2-enal"], elementCounts: [6: 4, 1: 6, 8: 1]),
        ChemicalSpecies(id: "HCOONa", formula: "HCOONa", name: "Sodium Formate", chineseName: "Sodium methanoate", aliases: ["hcoona", "chnao2", "sodium formate"], elementCounts: [6: 1, 1: 1, 8: 2, 11: 1]),
        ChemicalSpecies(id: "C6H5ONa", formula: "C₆H₅ONa", name: "Sodium Phenoxide", chineseName: "Sodium phenolate", aliases: ["c6h5ona", "sodium phenoxide", "sodium phenolate"], elementCounts: [6: 6, 1: 5, 8: 1, 11: 1]),
        ChemicalSpecies(id: "C2H5ONa", formula: "C₂H₅ONa", name: "Sodium Ethoxide", chineseName: "Sodium ethoxide", aliases: ["c2h5ona", "naoet", "sodium ethoxide"], elementCounts: [6: 2, 1: 5, 8: 1, 11: 1]),
        ChemicalSpecies(id: "C2H5Br", formula: "C₂H₅Br", name: "Bromoethane", chineseName: "Ethyl bromide", aliases: ["c2h5br", "bromoethane", "ethyl bromide"], elementCounts: [6: 2, 1: 5, 35: 1]),
        ChemicalSpecies(
            id: "C4H10O", formula: "C₄H₁₀O", name: "Diethyl Ether", chineseName: "Ethoxyethane",
            aliases: ["c4h10o", "diethyl ether", "ethoxyethane", "ether"], elementCounts: [6: 4, 1: 10, 8: 1],
            customBonds: { _ in
                ([6, 6, 8, 6, 6, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], [
                    (0, 1, .single), (1, 2, .single), (2, 3, .single), (3, 4, .single),
                    (0, 5, .single), (0, 6, .single), (0, 7, .single), (1, 8, .single), (1, 9, .single),
                    (3, 10, .single), (3, 11, .single), (4, 12, .single), (4, 13, .single), (4, 14, .single)
                ])
            }
        ),
        ChemicalSpecies(id: "CaC2", formula: "CaC₂", name: "Calcium Carbide", chineseName: "Calcium acetylide", aliases: ["cac2", "calcium carbide", "calcium acetylide"], elementCounts: [20: 1, 6: 2]),
        ChemicalSpecies(id: "Pb(NO3)2", formula: "Pb(NO₃)₂", name: "Lead(II) Nitrate", chineseName: "Lead nitrate", aliases: ["pb(no3)2", "pbno32", "lead(ii) nitrate", "lead nitrate"], elementCounts: [82: 1, 7: 2, 8: 6]),
        ChemicalSpecies(id: "KI", formula: "KI", name: "Potassium Iodide", chineseName: "Potassium iodide", aliases: ["ki", "potassium iodide"], elementCounts: [19: 1, 53: 1]),
        ChemicalSpecies(id: "PbI2", formula: "PbI₂", name: "Lead(II) Iodide", chineseName: "Lead iodide", aliases: ["pbi2", "lead(ii) iodide", "lead iodide"], elementCounts: [82: 1, 53: 2]),
        ChemicalSpecies(id: "KNO3", formula: "KNO₃", name: "Potassium Nitrate", chineseName: "Saltpeter", aliases: ["kno3", "potassium nitrate", "saltpeter"], elementCounts: [19: 1, 7: 1, 8: 3]),
        ChemicalSpecies(id: "NaBr", formula: "NaBr", name: "Sodium Bromide", chineseName: "Sodium bromide", aliases: ["nabr", "sodium bromide"], elementCounts: [11: 1, 35: 1]),
        ChemicalSpecies(id: "NaClO", formula: "NaClO", name: "Sodium Hypochlorite", chineseName: "Bleach", aliases: ["naclo", "naocl", "sodium hypochlorite", "bleach"], elementCounts: [11: 1, 17: 1, 8: 1]),
        ChemicalSpecies(id: "NaBH4", formula: "NaBH₄", name: "Sodium Borohydride", chineseName: "Sodium tetrahydridoborate", aliases: ["nabh4", "sodium borohydride"], elementCounts: [11: 1, 5: 1, 1: 4]),
        ChemicalSpecies(id: "I2", formula: "I₂", name: "Iodine", chineseName: "Iodine", aliases: ["i2", "iodine"], elementCounts: [53: 2]),
        ChemicalSpecies(id: "Si", formula: "Si", name: "Silicon", chineseName: "Silicon", aliases: ["si", "silicon"], elementCounts: [14: 1]),
        ChemicalSpecies(id: "Ag", formula: "Ag", name: "Silver", chineseName: "Silver", aliases: ["ag", "silver"], elementCounts: [47: 1]),
        ChemicalSpecies(id: "K2MnO4", formula: "K₂MnO₄", name: "Potassium Manganate", chineseName: "Potassium manganate(VI)", aliases: ["k2mno4", "potassium manganate"], elementCounts: [19: 2, 25: 1, 8: 4]),
        ChemicalSpecies(id: "MnO2", formula: "MnO₂", name: "Manganese(IV) Dioxide", chineseName: "Manganese dioxide", aliases: ["mno2", "manganese dioxide", "manganese(iv) oxide"], elementCounts: [25: 1, 8: 2])
    ]

    private static let hydratePrefixMap: [String: Int] = [
        "": 1, "mono": 1, "di": 2, "tri": 3, "tetra": 4, "penta": 5,
        "hexa": 6, "hepta": 7, "octa": 8, "nona": 9, "deca": 10,
        "undeca": 11, "dodeca": 12, "octadeca": 18
    ]

    private static let hydrateNumToWord: [Int: String] = [
        1: "Monohydrate", 2: "Dihydrate", 3: "Trihydrate", 4: "Tetrahydrate",
        5: "Pentahydrate", 6: "Hexahydrate", 7: "Heptahydrate", 8: "Octahydrate",
        9: "Nonahydrate", 10: "Decahydrate", 11: "Undecahydrate", 12: "Dodecahydrate",
        18: "Octadecahydrate"
    ]

    private static let hydrateTrivial: [String: (formula: String, waters: Int, title: String)] = [
        "blue vitriol": ("CuSO4", 5, "Copper(II) Sulfate Pentahydrate"),
        "bluestone": ("CuSO4", 5, "Copper(II) Sulfate Pentahydrate"),
        "gypsum": ("CaSO4", 2, "Calcium Sulfate Dihydrate"),
        "epsom salt": ("MgSO4", 7, "Magnesium Sulfate Heptahydrate"),
        "epsom": ("MgSO4", 7, "Magnesium Sulfate Heptahydrate"),
        "washing soda": ("Na2CO3", 10, "Sodium Carbonate Decahydrate"),
        "sal soda": ("Na2CO3", 10, "Sodium Carbonate Decahydrate"),
        "green vitriol": ("FeSO4", 7, "Iron(II) Sulfate Heptahydrate"),
        "copperas": ("FeSO4", 7, "Iron(II) Sulfate Heptahydrate"),
        "white vitriol": ("ZnSO4", 7, "Zinc Sulfate Heptahydrate"),
        "glauber's salt": ("Na2SO4", 10, "Sodium Sulfate Decahydrate"),
        "glaubers salt": ("Na2SO4", 10, "Sodium Sulfate Decahydrate"),
        "borax": ("Na2B4O7", 10, "Sodium Tetraborate Decahydrate"),
        "alum": ("KAl(SO4)2", 12, "Potassium Aluminum Sulfate Dodecahydrate"),
        "potash alum": ("KAl(SO4)2", 12, "Potassium Aluminum Sulfate Dodecahydrate")
    ]

    static let commonHydrates: [(query: String, title: String)] = [
        ("CuSO4·5H2O", "Copper(II) Sulfate Pentahydrate"),
        ("CaSO4·2H2O", "Calcium Sulfate Dihydrate"),
        ("MgSO4·7H2O", "Magnesium Sulfate Heptahydrate"),
        ("Na2CO3·10H2O", "Sodium Carbonate Decahydrate"),
        ("CoCl2·6H2O", "Cobalt(II) Chloride Hexahydrate"),
        ("FeSO4·7H2O", "Iron(II) Sulfate Heptahydrate"),
        ("BaCl2·2H2O", "Barium Chloride Dihydrate"),
        ("CaCl2·6H2O", "Calcium Chloride Hexahydrate"),
        ("Na2SO4·10H2O", "Sodium Sulfate Decahydrate"),
        ("Na2B4O7·10H2O", "Sodium Tetraborate Decahydrate"),
        ("KAl(SO4)2·12H2O", "Potassium Aluminum Sulfate Dodecahydrate"),
        ("H2C2O4·2H2O", "Oxalic Acid Dihydrate")
    ]

    static func parseHydrateName(_ raw: String, originalRaw: String? = nil) -> ChemicalSpecies? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let lower = trimmed.lowercased()
        if let trivial = hydrateTrivial[lower], let base = resolve(trivial.formula) {
            return buildHydrateSpecies(base: base, waterCount: trivial.waters, customTitle: trivial.title)
        }
        let pattern = #"^(.+?)\s+(mono|di|tri|tetra|penta|hexa|hepta|octa|nona|deca|undeca|dodeca|octadeca)?hydrate$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
              let baseRange = Range(match.range(at: 1), in: trimmed) else {
            return nil
        }
        let baseStr = String(trimmed[baseRange]).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !baseStr.isEmpty, !baseStr.lowercased().contains("hydrate") else { return nil }
        var prefix = ""
        if let prefixRange = Range(match.range(at: 2), in: trimmed) {
            prefix = String(trimmed[prefixRange]).lowercased()
        }
        guard let waters = hydratePrefixMap[prefix], let base = resolve(baseStr) else { return nil }
        return buildHydrateSpecies(base: base, waterCount: waters, customTitle: originalRaw ?? trimmed)
    }

    static func buildHydrateSpecies(base: ChemicalSpecies, waterCount n: Int, customTitle: String? = nil) -> ChemicalSpecies {
        let waterPrefix = n > 1 ? "\(n)" : ""
        let formula = "\(base.formula)·\(waterPrefix)H₂O"
        let suffixWord = hydrateNumToWord[n] ?? "\(n)-Hydrate"
        let title = customTitle ?? "\(base.name) \(suffixWord)"
        var counts = base.elementCounts
        counts[1, default: 0] += 2 * n
        counts[8, default: 0] += n
        return ChemicalSpecies(
            id: "hydrate_\(base.id)_\(n)",
            formula: formula,
            name: title,
            chineseName: title,
            aliases: [formula.lowercased(), title.lowercased()],
            elementCounts: counts,
            customBonds: { _ in
                var atoms: [Int]
                var bonds: [(Int, Int, BondOrder)]
                if let cb = base.customBonds {
                    let built = cb([])
                    atoms = built.atoms
                    bonds = built.bonds
                } else {
                    let store = base.makeBuilderStore(displayMode: .ballAndStick, isAutoRotating: false)
                    atoms = store.atoms.map { $0.atomicNumber }
                    let indexByID = Dictionary(uniqueKeysWithValues: store.atoms.enumerated().map { ($1.id, $0) })
                    bonds = store.bonds.compactMap { b in
                        guard let u = indexByID[b.fromAtomID], let v = indexByID[b.toAtomID] else { return nil }
                        return (u, v, b.order)
                    }
                }
                let nonMetalOrLigand: Set<Int> = [1, 5, 6, 7, 8, 9, 14, 15, 16, 17, 33, 34, 35, 52, 53]
                var anchors = atoms.indices.filter { !nonMetalOrLigand.contains(atoms[$0]) }
                if anchors.isEmpty {
                    anchors = atoms.indices.filter { atoms[$0] == 8 || atoms[$0] == 7 }
                }
                if anchors.isEmpty {
                    anchors = Array(atoms.indices)
                }
                for i in 0..<n {
                    let oIdx = atoms.count; atoms.append(8)
                    let h1Idx = atoms.count; atoms.append(1)
                    let h2Idx = atoms.count; atoms.append(1)
                    bonds.append((oIdx, h1Idx, .single))
                    bonds.append((oIdx, h2Idx, .single))
                    if !anchors.isEmpty {
                        bonds.append((anchors[i % anchors.count], oIdx, .coordination))
                    }
                }
                return (atoms, bonds)
            }
        )
    }

    /// Resolves any IUPAC name, common name, formula, or structural formula into a ChemicalSpecies
    static func resolve(_ rawInput: String) -> ChemicalSpecies? {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let combined = all + extendedHidden

        // Preserve case-sensitive element symbols like "Co" (Cobalt vs "CO"), "Hf" (Hafnium vs "HF"), "No" (Nobelium vs "NO")
        if trimmed.count == 2,
           let first = trimmed.first, first.isUppercase,
           let second = trimmed.last, second.isLowercase,
           let exactElem = ElementData.all.first(where: { $0.symbol == trimmed }) {
            let elemCounts: [Int: Int] = [exactElem.atomicNumber: 1]
            if let existing = combined.first(where: { $0.elementCounts == elemCounts }) {
                return existing
            }
            return ChemicalSpecies(
                id: exactElem.symbol,
                formula: exactElem.symbol,
                name: exactElem.name,
                chineseName: exactElem.name,
                aliases: [exactElem.symbol.lowercased(), exactElem.name.lowercased()],
                elementCounts: elemCounts
            )
        }

        if let trivial = hydrateTrivial[trimmed.lowercased()], let base = resolve(trivial.formula) {
            return buildHydrateSpecies(base: base, waterCount: trivial.waters, customTitle: trivial.title)
        }

        let normalizedAlias = normalizeForAlias(trimmed)
        if let exact = combined.first(where: { species in
            species.aliases.contains(where: { normalizeForAlias($0) == normalizedAlias }) ||
            species.id.lowercased() == normalizedAlias ||
            species.name.lowercased() == trimmed.lowercased()
        }) {
            return exact
        }

        // Hydrate formula notation (e.g. CuSO4·5H2O, Na2CO3.10H2O)
        let subMap: [Character: Character] = [
            "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4",
            "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9"
        ]
        let hydNorm = String(trimmed.map { subMap[$0] ?? $0 }).replacingOccurrences(of: " ", with: "")
        if let hydRegex = try? NSRegularExpression(pattern: #"^(.+?)[·.](\d*)H2O$"#, options: [.caseInsensitive]),
           let m = hydRegex.firstMatch(in: hydNorm, range: NSRange(hydNorm.startIndex..., in: hydNorm)),
           let baseRange = Range(m.range(at: 1), in: hydNorm) {
            let basePart = String(hydNorm[baseRange])
            var n = 1
            if let numRange = Range(m.range(at: 2), in: hydNorm), !hydNorm[numRange].isEmpty {
                n = Int(hydNorm[numRange]) ?? 1
            }
            if n >= 1, let base = resolve(basePart) {
                return buildHydrateSpecies(base: base, waterCount: n)
            }
        }

        // Systematic Organic & Inorganic IUPAC name parser
        if let iupacSpecies = resolveSystematicIUPAC(trimmed) {
            return iupacSpecies
        }

        // Parse as formula or condensed structural formula (e.g. Ag, CH3-CH2-OH, SF6, PCl5, H2SO4) BEFORE partial name matching
        if let counts = parseFormulaCounts(trimmed), !counts.isEmpty {
            if let matchedByCounts = combined.first(where: { $0.elementCounts == counts }) {
                return matchedByCounts
            }
            let pretty = formatFormula(from: counts)
            return ChemicalSpecies(
                id: "custom_\(pretty)",
                formula: pretty,
                name: pretty,
                chineseName: pretty,
                aliases: [trimmed.lowercased()],
                elementCounts: counts
            )
        }

        // Partial match on names/aliases only for longer descriptive phrases (>= 4 chars)
        if normalizedAlias.count >= 4,
           trimmed.contains(where: { $0.isLetter }),
           let partial = combined.first(where: { species in
               species.name.lowercased().contains(trimmed.lowercased())
           }) {
            return partial
        }

        return nil
    }

    static func suggestions(for query: String) -> [ChemicalSpecies] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let lower = trimmed.lowercased()
        let norm = normalizeForAlias(trimmed)
        let combined = all + extendedHidden
        var matches = combined.filter { species in
            species.formula.lowercased().contains(lower) ||
            species.name.lowercased().contains(lower) ||
            species.aliases.contains(where: { $0.contains(norm) })
        }
        for h in commonHydrates {
            if (h.query.lowercased().contains(lower) || h.title.lowercased().contains(lower) || "hydrate".contains(lower)),
               let sp = resolve(h.query),
               !matches.contains(where: { $0.id == sp.id }) {
                matches.append(sp)
            }
        }
        if let resolved = resolve(trimmed),
           !matches.contains(where: { $0.elementCounts == resolved.elementCounts }) {
            matches.insert(resolved, at: 0)
        }
        return Array(matches.prefix(8))
    }

    // MARK: - Systematic IUPAC Name Parser (delegated to IUPACParser)

    static func resolveSystematicIUPAC(_ raw: String) -> ChemicalSpecies? {
        guard let parsed = IUPACParser.parse(raw) else { return nil }
        let combined = all + extendedHidden
        if let existing = combined.first(where: { $0.elementCounts == parsed.elementCounts }) {
            return existing
        }
        return parsed
    }

    private static func normalizeForAlias(_ text: String) -> String {
        let subMap: [Character: Character] = [
            "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4",
            "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9"
        ]
        let mapped = String(text.map { subMap[$0] ?? $0 })
        return mapped
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "–", with: "-")
    }

    private static func stripIonCharge(_ s: String) -> String {
        var t = s.replacingOccurrences(of: #"[⁰¹²³⁴⁵⁶⁷⁸⁹]*[⁺⁻]+$"#, with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: #"\^\d*[+-]$"#, with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: #"^([A-Z][a-z]?)[1-8][+-]$"#, with: "$1", options: .regularExpression)
        t = t.replacingOccurrences(of: #"[+-]+$"#, with: "", options: .regularExpression)
        return t
    }

    static func parseFormulaCounts(_ raw: String) -> [Int: Int]? {
        let subMap: [Character: Character] = [
            "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4",
            "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9"
        ]
        let pre = stripIonCharge(String(raw.map { subMap[$0] ?? $0 }).replacingOccurrences(of: " ", with: ""))
            .replacingOccurrences(of: "=", with: "")
            .replacingOccurrences(of: "≡", with: "")
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: #"(?<=\S)-(?=\S)"#, with: "", options: .regularExpression)

        guard !pre.isEmpty else { return nil }
        let parts = pre.split(whereSeparator: { $0 == "·" || $0 == "." }).map(String.init).filter { !$0.isEmpty }
        guard !parts.isEmpty else { return nil }
        let symbolToZ = Dictionary(uniqueKeysWithValues: ElementData.all.map { ($0.symbol, $0.atomicNumber) })
        var total: [Int: Int] = [:]

        for (pi, rawPart) in parts.enumerated() {
            var part = stripIonCharge(rawPart)
            guard !part.isEmpty else { return nil }
            var partMult = 1
            if pi > 0 {
                let digits = String(part.prefix(while: { $0.isNumber }))
                if !digits.isEmpty, let m = Int(digits), part.count > digits.count {
                    partMult = m
                    part = String(part.dropFirst(digits.count))
                }
            }
            let chars = Array(part)
            var index = 0

            func parseNumber() -> Int {
                var numStr = ""
                while index < chars.count && chars[index].isNumber {
                    numStr.append(chars[index])
                    index += 1
                }
                return Int(numStr) ?? 1
            }

            func parseGroup(_ expectClose: Character?) -> [Int: Int]? {
                var counts: [Int: Int] = [:]
                var closed = false
                while index < chars.count {
                    let c = chars[index]
                    if c == ")" || c == "]" {
                        guard let exp = expectClose, c == exp else { return nil }
                        index += 1
                        closed = true
                        break
                    }
                    if c == "(" || c == "[" {
                        index += 1
                        guard let inner = parseGroup(c == "(" ? ")" : "]") else { return nil }
                        let mult = parseNumber()
                        for (z, cnt) in inner {
                            counts[z, default: 0] += cnt * mult
                        }
                        continue
                    }
                    guard c.isUppercase else { return nil }
                    var sym = String(c)
                    index += 1
                    if index < chars.count && chars[index].isLowercase {
                        sym.append(chars[index])
                        index += 1
                    }
                    guard let z = symbolToZ[sym] else { return nil }
                    let count = parseNumber()
                    counts[z, default: 0] += count
                }
                if expectClose != nil && !closed { return nil }
                return counts
            }

            guard let res = parseGroup(nil), index == chars.count, !res.isEmpty else {
                return nil
            }
            for (z, cnt) in res {
                total[z, default: 0] += cnt * partMult
            }
        }
        return total.isEmpty ? nil : total
    }

    static func formatFormula(from counts: [Int: Int]) -> String {
        let elementsByNumber = Dictionary(uniqueKeysWithValues: ElementData.all.map { ($0.atomicNumber, $0) })
        let subDigits: [Character: Character] = [
            "0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄",
            "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉"
        ]
        let ordered = counts.keys.sorted { a, b in
            if a == 6 { return true }
            if b == 6 { return false }
            if a == 1 && counts[6] != nil { return true }
            if b == 1 && counts[6] != nil { return false }
            return (elementsByNumber[a]?.symbol ?? "") < (elementsByNumber[b]?.symbol ?? "")
        }
        return ordered.compactMap { z in
            guard let sym = elementsByNumber[z]?.symbol else { return nil }
            let c = counts[z] ?? 1
            if c == 1 { return sym }
            return sym + String(String(c).map { subDigits[$0] ?? $0 })
        }.joined()
    }
}

@MainActor
enum ReactionEngine {
    struct CuratedReaction {
        let reactantIDs: Set<String>
        let outcome: ReactionOutcome
    }

    static let curated: [CuratedReaction] = [
        // Combustion
        CuratedReaction(
            reactantIDs: ["CH4", "O2"],
            outcome: ReactionOutcome(
                equation: "CH₄ + 2 O₂ → CO₂ + 2 H₂O",
                reactionType: "Complete Combustion",
                conditions: "Ignition / Spark",
                notes: "Exothermic oxidation of methane producing carbon dioxide and water vapor.",
                reactantCoefficients: ["CH4": 1, "O2": 2],
                products: [(s("CO2"), 1), (s("H2O"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["H2", "O2"],
            outcome: ReactionOutcome(
                equation: "2 H₂ + O₂ → 2 H₂O",
                reactionType: "Synthesis / Combustion",
                conditions: "Spark / Pt Catalyst",
                notes: "Hydrogen burns cleanly in oxygen to form water.",
                reactantCoefficients: ["H2": 2, "O2": 1],
                products: [(s("H2O"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H4", "O2"],
            outcome: ReactionOutcome(
                equation: "C₂H₄ + 3 O₂ → 2 CO₂ + 2 H₂O",
                reactionType: "Complete Combustion",
                conditions: "Ignition",
                notes: "Ethylene combusts completely with oxygen to yield CO₂ and H₂O.",
                reactantCoefficients: ["C2H4": 1, "O2": 3],
                products: [(s("CO2"), 2), (s("H2O"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H2", "O2"],
            outcome: ReactionOutcome(
                equation: "2 C₂H₂ + 5 O₂ → 4 CO₂ + 2 H₂O",
                reactionType: "Complete Combustion",
                conditions: "Ignition (Oxyacetylene)",
                notes: "High-temperature oxyacetylene combustion.",
                reactantCoefficients: ["C2H2": 2, "O2": 5],
                products: [(s("CO2"), 4), (s("H2O"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H5OH", "O2"],
            outcome: ReactionOutcome(
                equation: "C₂H₅OH + 3 O₂ → 2 CO₂ + 3 H₂O",
                reactionType: "Complete Combustion",
                conditions: "Ignition",
                notes: "Ethanol burns with a pale blue flame to form carbon dioxide and water.",
                reactantCoefficients: ["C2H5OH": 1, "O2": 3],
                products: [(s("CO2"), 2), (s("H2O"), 3)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CH3OH", "O2"],
            outcome: ReactionOutcome(
                equation: "2 CH₃OH + 3 O₂ → 2 CO₂ + 4 H₂O",
                reactionType: "Complete Combustion",
                conditions: "Ignition",
                notes: "Methanol undergoes complete combustion in excess oxygen.",
                reactantCoefficients: ["CH3OH": 2, "O2": 3],
                products: [(s("CO2"), 2), (s("H2O"), 4)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C", "O2"],
            outcome: ReactionOutcome(
                equation: "C + O₂ → CO₂",
                reactionType: "Combustion / Synthesis",
                conditions: "Heat (Δ)",
                notes: "Carbon burns in excess oxygen to form carbon dioxide.",
                reactantCoefficients: ["C": 1, "O2": 1],
                products: [(s("CO2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CO", "O2"],
            outcome: ReactionOutcome(
                equation: "2 CO + O₂ → 2 CO₂",
                reactionType: "Oxidation",
                conditions: "Ignition",
                notes: "Carbon monoxide burns with a blue flame to form carbon dioxide.",
                reactantCoefficients: ["CO": 2, "O2": 1],
                products: [(s("CO2"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["S", "O2"],
            outcome: ReactionOutcome(
                equation: "S + O₂ → SO₂",
                reactionType: "Combustion / Synthesis",
                conditions: "Ignition",
                notes: "Sulfur burns in oxygen to produce pungent sulfur dioxide gas.",
                reactantCoefficients: ["S": 1, "O2": 1],
                products: [(s("SO2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["P", "O2"],
            outcome: ReactionOutcome(
                equation: "4 P + 5 O₂ → P₄O₁₀",
                reactionType: "Combustion / Synthesis",
                conditions: "Ignition",
                notes: "Phosphorus burns in excess oxygen forming white phosphorus pentoxide smoke.",
                reactantCoefficients: ["P": 4, "O2": 5],
                products: [(s("P4O10"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Mg", "O2"],
            outcome: ReactionOutcome(
                equation: "2 Mg + O₂ → 2 MgO",
                reactionType: "Combustion / Redox",
                conditions: "Ignition",
                notes: "Magnesium burns with a dazzling white flame to form magnesium oxide.",
                reactantCoefficients: ["Mg": 2, "O2": 1],
                products: [(s("MgO"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Cu", "O2"],
            outcome: ReactionOutcome(
                equation: "2 Cu + O₂ → 2 CuO",
                reactionType: "Oxidation",
                conditions: "Heat (Δ)",
                notes: "Copper oxidizes on heating to form black copper(II) oxide.",
                reactantCoefficients: ["Cu": 2, "O2": 1],
                products: [(s("CuO"), 2)]
            )
        ),

        // Synthesis
        CuratedReaction(
            reactantIDs: ["N2", "H2"],
            outcome: ReactionOutcome(
                equation: "N₂ + 3 H₂ ⇌ 2 NH₃",
                reactionType: "Haber–Bosch Synthesis",
                conditions: "Fe Catalyst, 450 °C, 200 atm",
                notes: "Industrial synthesis of ammonia from nitrogen and hydrogen.",
                reactantCoefficients: ["N2": 1, "H2": 3],
                products: [(s("NH3"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["H2", "Cl2"],
            outcome: ReactionOutcome(
                equation: "H₂ + Cl₂ → 2 HCl",
                reactionType: "Photochemical Synthesis",
                conditions: "UV Light / Ignition",
                notes: "Hydrogen and chlorine react vigorously to form hydrogen chloride.",
                reactantCoefficients: ["H2": 1, "Cl2": 1],
                products: [(s("HCl"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Na", "Cl2"],
            outcome: ReactionOutcome(
                equation: "2 Na + Cl₂ → 2 NaCl",
                reactionType: "Synthesis / Redox",
                conditions: "Heat",
                notes: "Sodium reacts vigorously with chlorine gas to form sodium chloride.",
                reactantCoefficients: ["Na": 2, "Cl2": 1],
                products: [(s("NaCl"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["NH3", "HCl"],
            outcome: ReactionOutcome(
                equation: "NH₃ + HCl → NH₄Cl",
                reactionType: "Acid–Base Synthesis",
                conditions: "Room Temperature",
                notes: "Ammonia and HCl gas combine immediately to form white NH₄Cl smoke.",
                reactantCoefficients: ["NH3": 1, "HCl": 1],
                products: [(s("NH4Cl"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CaO", "H2O"],
            outcome: ReactionOutcome(
                equation: "CaO + H₂O → Ca(OH)₂",
                reactionType: "Hydration / Synthesis",
                conditions: "Room Temperature (Exothermic)",
                notes: "Quicklime reacts exothermically with water to form slaked lime.",
                reactantCoefficients: ["CaO": 1, "H2O": 1],
                products: [(s("Ca(OH)2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["SO3", "H2O"],
            outcome: ReactionOutcome(
                equation: "SO₃ + H₂O → H₂SO₄",
                reactionType: "Hydration / Synthesis",
                conditions: "Room Temperature",
                notes: "Sulfur trioxide reacts with water to produce sulfuric acid.",
                reactantCoefficients: ["SO3": 1, "H2O": 1],
                products: [(s("H2SO4"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CO2", "H2O"],
            outcome: ReactionOutcome(
                equation: "CO₂ + H₂O ⇌ H₂CO₃",
                reactionType: "Hydration Equilibrium",
                conditions: "Room Temperature",
                notes: "Carbon dioxide dissolves in water to form weak carbonic acid.",
                reactantCoefficients: ["CO2": 1, "H2O": 1],
                products: [(s("H2CO3"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["P4O10", "H2O"],
            outcome: ReactionOutcome(
                equation: "P₄O₁₀ + 6 H₂O → 4 H₃PO₄",
                reactionType: "Hydrolysis / Synthesis",
                conditions: "Warm Water",
                notes: "Phosphorus pentoxide reacts vigorously with water to form phosphoric acid.",
                reactantCoefficients: ["P4O10": 1, "H2O": 6],
                products: [(s("H3PO4"), 4)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["NO", "O2"],
            outcome: ReactionOutcome(
                equation: "2 NO + O₂ → 2 NO₂",
                reactionType: "Oxidation",
                conditions: "Room Temperature",
                notes: "Colorless nitric oxide rapidly oxidizes in air to reddish-brown NO₂.",
                reactantCoefficients: ["NO": 2, "O2": 1],
                products: [(s("NO2"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Xe", "F2"],
            outcome: ReactionOutcome(
                equation: "Xe + 3 F₂ → XeF₆",
                reactionType: "Noble Gas Fluorination",
                conditions: "300 °C, 60 atm",
                notes: "Xenon reacts with excess fluorine under pressure to form XeF₆.",
                reactantCoefficients: ["Xe": 1, "F2": 3],
                products: [(s("XeF6"), 1)]
            )
        ),

        // Decomposition (single reactant)
        CuratedReaction(
            reactantIDs: ["H2O2"],
            outcome: ReactionOutcome(
                equation: "2 H₂O₂ → 2 H₂O + O₂↑",
                reactionType: "Decomposition",
                conditions: "MnO₂ Catalyst / Light",
                notes: "Hydrogen peroxide decomposes into water and oxygen gas.",
                reactantCoefficients: ["H2O2": 2],
                products: [(s("H2O"), 2), (s("O2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CaCO3"],
            outcome: ReactionOutcome(
                equation: "CaCO₃ → CaO + CO₂↑",
                reactionType: "Thermal Decomposition",
                conditions: "High Heat (~900 °C)",
                notes: "Calcination of limestone produces quicklime and carbon dioxide.",
                reactantCoefficients: ["CaCO3": 1],
                products: [(s("CaO"), 1), (s("CO2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["NaHCO3"],
            outcome: ReactionOutcome(
                equation: "2 NaHCO₃ → Na₂CO₃ + H₂O + CO₂↑",
                reactionType: "Thermal Decomposition",
                conditions: "Heat (> 80 °C)",
                notes: "Baking soda decomposes on heating, releasing CO₂ gas.",
                reactantCoefficients: ["NaHCO3": 2],
                products: [(s("Na2CO3"), 1), (s("H2O"), 1), (s("CO2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["O3"],
            outcome: ReactionOutcome(
                equation: "2 O₃ → 3 O₂",
                reactionType: "Decomposition",
                conditions: "UV / Catalyst",
                notes: "Ozone spontaneously decomposes into diatomic oxygen.",
                reactantCoefficients: ["O3": 2],
                products: [(s("O2"), 3)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["NH4Cl"],
            outcome: ReactionOutcome(
                equation: "NH₄Cl → NH₃↑ + HCl↑",
                reactionType: "Thermal Dissociation",
                conditions: "Heat (Δ)",
                notes: "Ammonium chloride sublimes/dissociates into ammonia and HCl gas.",
                reactantCoefficients: ["NH4Cl": 1],
                products: [(s("NH3"), 1), (s("HCl"), 1)]
            )
        ),

        // Acid-Base & Carbonate
        CuratedReaction(
            reactantIDs: ["HCl", "NaOH"],
            outcome: ReactionOutcome(
                equation: "HCl + NaOH → NaCl + H₂O",
                reactionType: "Acid–Base Neutralization",
                conditions: "Aqueous, Room Temp",
                notes: "Strong acid and strong base neutralize to form table salt and water.",
                reactantCoefficients: ["HCl": 1, "NaOH": 1],
                products: [(s("NaCl"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["H2SO4", "NaOH"],
            outcome: ReactionOutcome(
                equation: "H₂SO₄ + 2 NaOH → Na₂SO₄ + 2 H₂O",
                reactionType: "Acid–Base Neutralization",
                conditions: "Aqueous, Room Temp",
                notes: "Complete neutralization of sulfuric acid by sodium hydroxide.",
                reactantCoefficients: ["H2SO4": 1, "NaOH": 2],
                products: [(s("Na2SO4"), 1), (s("H2O"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["HNO3", "NaOH"],
            outcome: ReactionOutcome(
                equation: "HNO₃ + NaOH → NaNO₃ + H₂O",
                reactionType: "Acid–Base Neutralization",
                conditions: "Aqueous, Room Temp",
                notes: "Nitric acid neutralizes sodium hydroxide to yield sodium nitrate and water.",
                reactantCoefficients: ["HNO3": 1, "NaOH": 1],
                products: [(s("NaNO3"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CH3COOH", "NaOH"],
            outcome: ReactionOutcome(
                equation: "CH₃COOH + NaOH → CH₃COONa + H₂O",
                reactionType: "Acid–Base Neutralization",
                conditions: "Aqueous, Room Temp",
                notes: "Acetic acid reacts with sodium hydroxide to form sodium acetate and water.",
                reactantCoefficients: ["CH3COOH": 1, "NaOH": 1],
                products: [(s("CH3COONa"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Ca(OH)2", "CO2"],
            outcome: ReactionOutcome(
                equation: "Ca(OH)₂ + CO₂ → CaCO₃↓ + H₂O",
                reactionType: "Precipitation / Acid–Base",
                conditions: "Room Temperature",
                notes: "Classic limewater test: CO₂ turns clear limewater milky with CaCO₃ precipitate.",
                reactantCoefficients: ["Ca(OH)2": 1, "CO2": 1],
                products: [(s("CaCO3"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CaCO3", "HCl"],
            outcome: ReactionOutcome(
                equation: "CaCO₃ + 2 HCl → CaCl₂ + H₂O + CO₂↑",
                reactionType: "Carbonate–Acid Reaction",
                conditions: "Room Temperature",
                notes: "Limestone effervesces in hydrochloric acid, releasing CO₂ gas.",
                reactantCoefficients: ["CaCO3": 1, "HCl": 2],
                products: [(s("CaCl2"), 1), (s("H2O"), 1), (s("CO2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Na2CO3", "HCl"],
            outcome: ReactionOutcome(
                equation: "Na₂CO₃ + 2 HCl → 2 NaCl + H₂O + CO₂↑",
                reactionType: "Carbonate–Acid Reaction",
                conditions: "Room Temperature",
                notes: "Sodium carbonate reacts vigorously with HCl releasing CO₂ bubbles.",
                reactantCoefficients: ["Na2CO3": 1, "HCl": 2],
                products: [(s("NaCl"), 2), (s("H2O"), 1), (s("CO2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["NaHCO3", "HCl"],
            outcome: ReactionOutcome(
                equation: "NaHCO₃ + HCl → NaCl + H₂O + CO₂↑",
                reactionType: "Bicarbonate–Acid Reaction",
                conditions: "Room Temperature",
                notes: "Baking soda reacts with acid to rapidly evolve CO₂ gas.",
                reactantCoefficients: ["NaHCO3": 1, "HCl": 1],
                products: [(s("NaCl"), 1), (s("H2O"), 1), (s("CO2"), 1)]
            )
        ),

        // Single Replacement & Redox
        CuratedReaction(
            reactantIDs: ["Na", "H2O"],
            outcome: ReactionOutcome(
                equation: "2 Na + 2 H₂O → 2 NaOH + H₂↑",
                reactionType: "Redox / Single Replacement",
                conditions: "Room Temperature (Vigorous)",
                notes: "Sodium floats and reacts vigorously with water, releasing hydrogen gas.",
                reactantCoefficients: ["Na": 2, "H2O": 2],
                products: [(s("NaOH"), 2), (s("H2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Zn", "HCl"],
            outcome: ReactionOutcome(
                equation: "Zn + 2 HCl → ZnCl₂ + H₂↑",
                reactionType: "Single Replacement / Redox",
                conditions: "Room Temperature",
                notes: "Zinc dissolves in hydrochloric acid to generate hydrogen gas.",
                reactantCoefficients: ["Zn": 1, "HCl": 2],
                products: [(s("ZnCl2"), 1), (s("H2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Fe", "HCl"],
            outcome: ReactionOutcome(
                equation: "Fe + 2 HCl → FeCl₂ + H₂↑",
                reactionType: "Single Replacement / Redox",
                conditions: "Room Temperature",
                notes: "Iron reacts with HCl to form pale-green FeCl₂ solution and H₂ gas.",
                reactantCoefficients: ["Fe": 1, "HCl": 2],
                products: [(s("FeCl2"), 1), (s("H2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Mg", "HCl"],
            outcome: ReactionOutcome(
                equation: "Mg + 2 HCl → MgCl₂ + H₂↑",
                reactionType: "Single Replacement / Redox",
                conditions: "Room Temperature",
                notes: "Magnesium reacts rapidly with HCl producing hydrogen gas.",
                reactantCoefficients: ["Mg": 1, "HCl": 2],
                products: [(s("MgCl2"), 1), (s("H2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Al", "HCl"],
            outcome: ReactionOutcome(
                equation: "2 Al + 6 HCl → 2 AlCl₃ + 3 H₂↑",
                reactionType: "Single Replacement / Redox",
                conditions: "Room Temperature",
                notes: "Aluminum reacts with hydrochloric acid to yield AlCl₃ and hydrogen.",
                reactantCoefficients: ["Al": 2, "HCl": 6],
                products: [(s("AlCl3"), 2), (s("H2"), 3)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Zn", "H2SO4"],
            outcome: ReactionOutcome(
                equation: "Zn + H₂SO₄ → ZnSO₄ + H₂↑",
                reactionType: "Single Replacement / Redox",
                conditions: "Dilute Acid, Room Temp",
                notes: "Laboratory preparation of hydrogen gas from zinc and dilute sulfuric acid.",
                reactantCoefficients: ["Zn": 1, "H2SO4": 1],
                products: [(s("ZnSO4"), 1), (s("H2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Fe", "CuSO4"],
            outcome: ReactionOutcome(
                equation: "Fe + CuSO₄ → FeSO₄ + Cu",
                reactionType: "Single Replacement / Redox",
                conditions: "Aqueous, Room Temp",
                notes: "Iron displaces copper from CuSO₄, turning the blue solution pale green.",
                reactantCoefficients: ["Fe": 1, "CuSO4": 1],
                products: [(s("FeSO4"), 1), (s("Cu"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Zn", "CuSO4"],
            outcome: ReactionOutcome(
                equation: "Zn + CuSO₄ → ZnSO₄ + Cu",
                reactionType: "Single Replacement / Redox",
                conditions: "Aqueous, Room Temp",
                notes: "Zinc displaces metallic copper from copper(II) sulfate solution.",
                reactantCoefficients: ["Zn": 1, "CuSO4": 1],
                products: [(s("ZnSO4"), 1), (s("Cu"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CuO", "H2"],
            outcome: ReactionOutcome(
                equation: "CuO + H₂ → Cu + H₂O",
                reactionType: "Reduction / Redox",
                conditions: "Heat (Δ)",
                notes: "Hydrogen reduces black copper(II) oxide to metallic copper and water.",
                reactantCoefficients: ["CuO": 1, "H2": 1],
                products: [(s("Cu"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Fe2O3", "CO"],
            outcome: ReactionOutcome(
                equation: "Fe₂O₃ + 3 CO → 2 Fe + 3 CO₂",
                reactionType: "Blast Furnace Reduction",
                conditions: "High Heat (Δ)",
                notes: "Carbon monoxide reduces iron(III) oxide to molten iron and CO₂.",
                reactantCoefficients: ["Fe2O3": 1, "CO": 3],
                products: [(s("Fe"), 2), (s("CO2"), 3)]
            )
        ),

        // Precipitation
        CuratedReaction(
            reactantIDs: ["AgNO3", "NaCl"],
            outcome: ReactionOutcome(
                equation: "AgNO₃ + NaCl → AgCl↓ + NaNO₃",
                reactionType: "Double Displacement / Precipitation",
                conditions: "Aqueous, Room Temp",
                notes: "Forms a dense white precipitate of insoluble silver chloride.",
                reactantCoefficients: ["AgNO3": 1, "NaCl": 1],
                products: [(s("AgCl"), 1), (s("NaNO3"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["BaCl2", "H2SO4"],
            outcome: ReactionOutcome(
                equation: "BaCl₂ + H₂SO₄ → BaSO₄↓ + 2 HCl",
                reactionType: "Double Displacement / Precipitation",
                conditions: "Aqueous, Room Temp",
                notes: "Forms a white, acid-insoluble precipitate of barium sulfate.",
                reactantCoefficients: ["BaCl2": 1, "H2SO4": 1],
                products: [(s("BaSO4"), 1), (s("HCl"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["BaCl2", "Na2SO4"],
            outcome: ReactionOutcome(
                equation: "BaCl₂ + Na₂SO₄ → BaSO₄↓ + 2 NaCl",
                reactionType: "Double Displacement / Precipitation",
                conditions: "Aqueous, Room Temp",
                notes: "Barium sulfate precipitates immediately from aqueous solution.",
                reactantCoefficients: ["BaCl2": 1, "Na2SO4": 1],
                products: [(s("BaSO4"), 1), (s("NaCl"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CuSO4", "NaOH"],
            outcome: ReactionOutcome(
                equation: "CuSO₄ + 2 NaOH → Cu(OH)₂↓ + Na₂SO₄",
                reactionType: "Double Displacement / Precipitation",
                conditions: "Aqueous, Room Temp",
                notes: "Produces a characteristic sky-blue precipitate of copper(II) hydroxide.",
                reactantCoefficients: ["CuSO4": 1, "NaOH": 2],
                products: [(s("Cu(OH)2"), 1), (s("Na2SO4"), 1)]
            )
        ),

        // Organic Reactions
        CuratedReaction(
            reactantIDs: ["CH3COOH", "C2H5OH"],
            outcome: ReactionOutcome(
                equation: "CH₃COOH + C₂H₅OH ⇌ CH₃COOC₂H₅ + H₂O",
                reactionType: "Fischer Esterification",
                conditions: "Conc. H₂SO₄ Catalyst, Heat (Δ)",
                notes: "Acetic acid and ethanol condense to form fruity-smelling ethyl acetate and water.",
                reactantCoefficients: ["CH3COOH": 1, "C2H5OH": 1],
                products: [(s("CH3COOC2H5"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H4", "H2"],
            outcome: ReactionOutcome(
                equation: "C₂H₄ + H₂ → C₂H₆",
                reactionType: "Catalytic Hydrogenation (Addition)",
                conditions: "Ni / Pd / Pt Catalyst",
                notes: "Hydrogen adds across the C=C double bond of ethene to yield ethane.",
                reactantCoefficients: ["C2H4": 1, "H2": 1],
                products: [(s("C2H6"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H4", "H2O"],
            outcome: ReactionOutcome(
                equation: "C₂H₄ + H₂O → C₂H₅OH",
                reactionType: "Electrophilic Hydration (Addition)",
                conditions: "H₃PO₄ Catalyst, 300 °C, 60 atm",
                notes: "Industrial hydration of ethylene to produce ethanol.",
                reactantCoefficients: ["C2H4": 1, "H2O": 1],
                products: [(s("C2H5OH"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H4", "Cl2"],
            outcome: ReactionOutcome(
                equation: "C₂H₄ + Cl₂ → C₂H₄Cl₂",
                reactionType: "Halogen Addition",
                conditions: "Room Temperature",
                notes: "Chlorine adds across the double bond of ethene to form 1,2-dichloroethane.",
                reactantCoefficients: ["C2H4": 1, "Cl2": 1],
                products: [(s("C2H4Cl2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H4", "Br2"],
            outcome: ReactionOutcome(
                equation: "C₂H₄ + Br₂ → C₂H₄Br₂",
                reactionType: "Electrophilic Addition (Halogenation)",
                conditions: "Room Temperature (Bromine Water Test)",
                notes: "Bromine adds across the C=C double bond of ethene, decolorizing orange-brown bromine water.",
                reactantCoefficients: ["C2H4": 1, "Br2": 1],
                products: [(ChemicalSpeciesCatalog.resolve("1,2-dibromoethane") ?? s("C2H4Cl2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H4", "HCl"],
            outcome: ReactionOutcome(
                equation: "C₂H₄ + HCl → C₂H₅Cl",
                reactionType: "Electrophilic Addition (Hydrohalogenation)",
                conditions: "Room Temperature",
                notes: "Hydrogen chloride adds across the C=C double bond of ethene to form chloroethane.",
                reactantCoefficients: ["C2H4": 1, "HCl": 1],
                products: [(ChemicalSpeciesCatalog.resolve("chloroethane") ?? s("C2H4Cl2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["H2CO3"],
            outcome: ReactionOutcome(
                equation: "H₂CO₃ → H₂O + CO₂↑",
                reactionType: "Decomposition",
                conditions: "Room Temperature (Spontaneous in Aqueous Solution)",
                notes: "Carbonic acid is unstable and spontaneously decomposes into water and carbon dioxide gas.",
                reactantCoefficients: ["H2CO3": 1],
                products: [(s("H2O"), 1), (s("CO2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H2", "H2"],
            outcome: ReactionOutcome(
                equation: "C₂H₂ + H₂ → C₂H₄",
                reactionType: "Partial Hydrogenation (Addition)",
                conditions: "Lindlar Catalyst",
                notes: "Selective hydrogenation of acetylene stops at ethene (C₂H₄).",
                reactantCoefficients: ["C2H2": 1, "H2": 1],
                products: [(s("C2H4"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CH4", "Cl2"],
            outcome: ReactionOutcome(
                equation: "CH₄ + Cl₂ → CH₃Cl + HCl",
                reactionType: "Free-Radical Substitution",
                conditions: "UV Light (hν)",
                notes: "Chlorine substitutes one hydrogen on methane under UV light.",
                reactantCoefficients: ["CH4": 1, "Cl2": 1],
                products: [(s("CH3Cl"), 1), (s("HCl"), 1)]
            )
        ),

        // Named Reactions & Classic Processes
        CuratedReaction(
            reactantIDs: ["SO2", "O2"],
            outcome: ReactionOutcome(
                equation: "2 SO₂ + O₂ ⇌ 2 SO₃",
                reactionType: "Contact Process",
                conditions: "V₂O₅ Catalyst, 450 °C",
                notes: "Key industrial oxidation step in sulfuric acid manufacturing.",
                reactantCoefficients: ["SO2": 2, "O2": 1],
                products: [(s("SO3"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["NH3", "O2"],
            outcome: ReactionOutcome(
                equation: "4 NH₃ + 5 O₂ → 4 NO + 6 H₂O",
                reactionType: "Ostwald Process",
                conditions: "Pt–Rh Catalyst, 850 °C",
                notes: "Catalytic oxidation of ammonia to nitric oxide for nitric acid production.",
                reactantCoefficients: ["NH3": 4, "O2": 5],
                products: [(s("NO"), 4), (s("H2O"), 6)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CO2", "NH3"],
            outcome: ReactionOutcome(
                equation: "CO₂ + 2 NH₃ → CO(NH₂)₂ + H₂O",
                reactionType: "Bosch–Meiser Urea Synthesis",
                conditions: "180–200 °C, 150 atm",
                notes: "Industrial synthesis of urea from ammonia and carbon dioxide.",
                reactantCoefficients: ["CO2": 1, "NH3": 2],
                products: [(s("CO(NH2)2"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CH3COOC2H5", "NaOH"],
            outcome: ReactionOutcome(
                equation: "CH₃COOC₂H₅ + NaOH → CH₃COONa + C₂H₅OH",
                reactionType: "Saponification (Ester Hydrolysis)",
                conditions: "Aqueous Base, Heat (Δ)",
                notes: "Irreversible alkaline hydrolysis of ethyl acetate into sodium acetate and ethanol.",
                reactantCoefficients: ["CH3COOC2H5": 1, "NaOH": 1],
                products: [(s("CH3COONa"), 1), (s("C2H5OH"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C7H6O3", "C4H6O3"],
            outcome: ReactionOutcome(
                equation: "C₇H₆O₃ + C₄H₆O₃ → C₉H₈O₄ + CH₃COOH",
                reactionType: "Aspirin Synthesis (Acetylation)",
                conditions: "H₃PO₄ / H₂SO₄ Catalyst, 85 °C",
                notes: "Salicylic acid is acetylated by acetic anhydride to form aspirin and acetic acid.",
                reactantCoefficients: ["C7H6O3": 1, "C4H6O3": 1],
                products: [(s("C9H8O4"), 1), (s("CH3COOH"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C6H6", "CH3Cl"],
            outcome: ReactionOutcome(
                equation: "C₆H₆ + CH₃Cl → C₇H₈ + HCl",
                reactionType: "Friedel–Crafts Alkylation",
                conditions: "Anhydrous AlCl₃ Catalyst",
                notes: "Electrophilic aromatic substitution of benzene with chloromethane to yield toluene.",
                reactantCoefficients: ["C6H6": 1, "CH3Cl": 1],
                products: [(s("C7H8"), 1), (s("HCl"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C6H6", "CH3COCl"],
            outcome: ReactionOutcome(
                equation: "C₆H₆ + CH₃COCl → C₈H₈O + HCl",
                reactionType: "Friedel–Crafts Acylation",
                conditions: "Anhydrous AlCl₃ Catalyst",
                notes: "Benzene reacts with acetyl chloride to form acetophenone and HCl.",
                reactantCoefficients: ["C6H6": 1, "CH3COCl": 1],
                products: [(s("C8H8O"), 1), (s("HCl"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C6H6", "HNO3"],
            outcome: ReactionOutcome(
                equation: "C₆H₆ + HNO₃ → C₆H₅NO₂ + H₂O",
                reactionType: "Aromatic Nitration",
                conditions: "Conc. H₂SO₄, 50–60 °C",
                notes: "Mixed-acid nitration of benzene yielding pale-yellow nitrobenzene.",
                reactantCoefficients: ["C6H6": 1, "HNO3": 1],
                products: [(s("C6H5NO2"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C6H6", "Cl2"],
            outcome: ReactionOutcome(
                equation: "C₆H₆ + Cl₂ → C₆H₅Cl + HCl",
                reactionType: "Aromatic Halogenation",
                conditions: "FeCl₃ / AlCl₃ Catalyst",
                notes: "Lewis-acid catalyzed chlorination of benzene to chlorobenzene.",
                reactantCoefficients: ["C6H6": 1, "Cl2": 1],
                products: [(s("C6H5Cl"), 1), (s("HCl"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C6H6", "Br2"],
            outcome: ReactionOutcome(
                equation: "C₆H₆ + Br₂ → C₆H₅Br + HBr",
                reactionType: "Aromatic Bromination",
                conditions: "FeBr₃ / Fe Catalyst",
                notes: "Electrophilic bromination of benzene yielding bromobenzene.",
                reactantCoefficients: ["C6H6": 1, "Br2": 1],
                products: [(s("C6H5Br"), 1), (s("HBr"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CH3Cl", "Na"],
            outcome: ReactionOutcome(
                equation: "2 CH₃Cl + 2 Na → C₂H₆ + 2 NaCl",
                reactionType: "Wurtz Coupling Reaction",
                conditions: "Dry Ether",
                notes: "Sodium couples two methyl chloride molecules to form ethane.",
                reactantCoefficients: ["CH3Cl": 2, "Na": 2],
                products: [(s("C2H6"), 1), (s("NaCl"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C2H5ONa", "C2H5Br"],
            outcome: ReactionOutcome(
                equation: "C₂H₅ONa + C₂H₅Br → C₄H₁₀O + NaBr",
                reactionType: "Williamson Ether Synthesis",
                conditions: "Ethanol, Heat (Δ)",
                notes: "SN2 nucleophilic substitution forming diethyl ether and sodium bromide.",
                reactantCoefficients: ["C2H5ONa": 1, "C2H5Br": 1],
                products: [(s("C4H10O"), 1), (s("NaBr"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CH3CHO"],
            outcome: ReactionOutcome(
                equation: "2 CH₃CHO → C₄H₆O + H₂O",
                reactionType: "Aldol Condensation",
                conditions: "Dilute NaOH, Heat (Δ)",
                notes: "Acetaldehyde undergoes self-condensation and dehydration to crotonaldehyde.",
                reactantCoefficients: ["CH3CHO": 2],
                products: [(s("C4H6O"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["HCHO", "NaOH"],
            outcome: ReactionOutcome(
                equation: "2 HCHO + NaOH → CH₃OH + HCOONa",
                reactionType: "Cannizzaro Reaction",
                conditions: "Conc. NaOH, Room Temp",
                notes: "Base-induced disproportionation of non-enolizable formaldehyde into methanol and formate.",
                reactantCoefficients: ["HCHO": 2, "NaOH": 1],
                products: [(s("CH3OH"), 1), (s("HCOONa"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C4H6", "C2H4"],
            outcome: ReactionOutcome(
                equation: "C₄H₆ + C₂H₄ → C₆H₁₀",
                reactionType: "Diels–Alder Cycloaddition",
                conditions: "Heat (Δ)",
                notes: "Concerted [4+2] cycloaddition of 1,3-butadiene and ethene forming cyclohexene.",
                reactantCoefficients: ["C4H6": 1, "C2H4": 1],
                products: [(s("C6H10"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C6H5OH", "NaOH"],
            outcome: ReactionOutcome(
                equation: "C₆H₅OH + NaOH → C₆H₅ONa + H₂O",
                reactionType: "Phenoxide Formation",
                conditions: "Aqueous NaOH, Room Temp",
                notes: "Weakly acidic phenol neutralizes NaOH to form soluble sodium phenoxide.",
                reactantCoefficients: ["C6H5OH": 1, "NaOH": 1],
                products: [(s("C6H5ONa"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CO2", "H2"],
            outcome: ReactionOutcome(
                equation: "CO₂ + 4 H₂ → CH₄ + 2 H₂O",
                reactionType: "Sabatier Methanation",
                conditions: "Ni / Ru Catalyst, 300–400 °C",
                notes: "Catalytic hydrogenation of carbon dioxide into methane and water.",
                reactantCoefficients: ["CO2": 1, "H2": 4],
                products: [(s("CH4"), 1), (s("H2O"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CO", "H2O"],
            outcome: ReactionOutcome(
                equation: "CO + H₂O ⇌ CO₂ + H₂",
                reactionType: "Water–Gas Shift Reaction",
                conditions: "Fe₃O₄ / Cu–ZnO Catalyst",
                notes: "Industrial reaction converting carbon monoxide and steam into hydrogen.",
                reactantCoefficients: ["CO": 1, "H2O": 1],
                products: [(s("CO2"), 1), (s("H2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Fe2O3", "Al"],
            outcome: ReactionOutcome(
                equation: "Fe₂O₃ + 2 Al → 2 Fe + Al₂O₃",
                reactionType: "Thermite Reaction",
                conditions: "High Ignition Temp (Mg Fuse)",
                notes: "Highly exothermic aluminothermic reduction producing molten iron.",
                reactantCoefficients: ["Fe2O3": 1, "Al": 2],
                products: [(s("Fe"), 2), (s("Al2O3"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C", "CO2"],
            outcome: ReactionOutcome(
                equation: "C + CO₂ ⇌ 2 CO",
                reactionType: "Boudouard Reaction",
                conditions: "High Heat (> 800 °C)",
                notes: "Redox equilibrium between carbon, carbon dioxide, and carbon monoxide.",
                reactantCoefficients: ["C": 1, "CO2": 1],
                products: [(s("CO"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C6H12O6"],
            outcome: ReactionOutcome(
                equation: "C₆H₁₂O₆ → 2 C₂H₅OH + 2 CO₂↑",
                reactionType: "Alcoholic Fermentation",
                conditions: "Zymase (Yeast), 30–35 °C",
                notes: "Anaerobic fermentation of glucose into ethanol and carbon dioxide.",
                reactantCoefficients: ["C6H12O6": 1],
                products: [(s("C2H5OH"), 2), (s("CO2"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CaC2", "H2O"],
            outcome: ReactionOutcome(
                equation: "CaC₂ + 2 H₂O → Ca(OH)₂ + C₂H₂↑",
                reactionType: "Carbide Hydrolysis",
                conditions: "Room Temperature",
                notes: "Classic laboratory generation of acetylene gas from calcium carbide.",
                reactantCoefficients: ["CaC2": 1, "H2O": 2],
                products: [(s("Ca(OH)2"), 1), (s("C2H2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Pb(NO3)2", "KI"],
            outcome: ReactionOutcome(
                equation: "Pb(NO₃)₂ + 2 KI → PbI₂↓ + 2 KNO₃",
                reactionType: "Golden Rain Precipitation",
                conditions: "Aqueous, Room Temp",
                notes: "Produces shimmering golden-yellow hexagonal crystals of lead(II) iodide.",
                reactantCoefficients: ["Pb(NO3)2": 1, "KI": 2],
                products: [(s("PbI2"), 1), (s("KNO3"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Mg", "CO2"],
            outcome: ReactionOutcome(
                equation: "2 Mg + CO₂ → 2 MgO + C",
                reactionType: "Combustion / Redox",
                conditions: "Ignition / Burning Mg in CO₂",
                notes: "Burning magnesium is hot enough to strip oxygen from carbon dioxide, leaving white magnesium oxide and black soot.",
                reactantCoefficients: ["Mg": 2, "CO2": 1],
                products: [(s("MgO"), 2), (s("C"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["C", "H2O"],
            outcome: ReactionOutcome(
                equation: "C + H₂O → CO↑ + H₂↑",
                reactionType: "Water–Gas Reaction",
                conditions: "Red-hot Carbon (>800 °C) / Steam",
                notes: "Steam reacts with incandescent carbon to produce synthesis gas (carbon monoxide and hydrogen).",
                reactantCoefficients: ["C": 1, "H2O": 1],
                products: [(s("CO"), 1), (s("H2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["SiO2", "C"],
            outcome: ReactionOutcome(
                equation: "SiO₂ + 2 C → Si + 2 CO↑",
                reactionType: "Carbothermal Reduction",
                conditions: "Electric Arc Furnace (~1900 °C)",
                notes: "Industrial reduction of quartz silica with carbon to produce metallurgical-grade silicon.",
                reactantCoefficients: ["SiO2": 1, "C": 2],
                products: [(s("Si"), 1), (s("CO"), 2)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Fe2O3", "H2"],
            outcome: ReactionOutcome(
                equation: "Fe₂O₃ + 3 H₂ → 2 Fe + 3 H₂O",
                reactionType: "Oxide Reduction",
                conditions: "Heat (400–600 °C)",
                notes: "Hydrogen reduces iron(III) oxide to metallic iron and steam.",
                reactantCoefficients: ["Fe2O3": 1, "H2": 3],
                products: [(s("Fe"), 2), (s("H2O"), 3)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["CuO", "CO"],
            outcome: ReactionOutcome(
                equation: "CuO + CO → Cu + CO₂↑",
                reactionType: "Oxide Reduction",
                conditions: "Heat (Δ)",
                notes: "Carbon monoxide reduces black copper(II) oxide to reddish-brown metallic copper.",
                reactantCoefficients: ["CuO": 1, "CO": 1],
                products: [(s("Cu"), 1), (s("CO2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["Cl2", "NaOH"],
            outcome: ReactionOutcome(
                equation: "Cl₂ + 2 NaOH → NaCl + NaClO + H₂O",
                reactionType: "Disproportionation",
                conditions: "Cold Aqueous",
                notes: "Chlorine undergoes disproportionation in cold sodium hydroxide to form chloride and hypochlorite (bleach).",
                reactantCoefficients: ["Cl2": 1, "NaOH": 2],
                products: [(s("NaCl"), 1), (s("NaClO"), 1), (s("H2O"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["KMnO4"],
            outcome: ReactionOutcome(
                equation: "2 KMnO₄ → K₂MnO₄ + MnO₂ + O₂↑",
                reactionType: "Thermal Decomposition",
                conditions: "Heat (>240 °C)",
                notes: "Laboratory preparation of oxygen gas by heating potassium permanganate.",
                reactantCoefficients: ["KMnO4": 2],
                products: [(s("K2MnO4"), 1), (s("MnO2"), 1), (s("O2"), 1)]
            )
        ),
        CuratedReaction(
            reactantIDs: ["NH4NO3"],
            outcome: ReactionOutcome(
                equation: "NH₄NO₃ → N₂O↑ + 2 H₂O",
                reactionType: "Thermal Decomposition",
                conditions: "Gentle Heat (~200 °C)",
                notes: "Ammonium nitrate decomposes on gentle heating to nitrous oxide (laughing gas) and steam.",
                reactantCoefficients: ["NH4NO3": 1],
                products: [(s("N2O"), 1), (s("H2O"), 2)]
            )
        )
    ]

    private static func s(_ id: String) -> ChemicalSpecies {
        if let found = ChemicalSpeciesCatalog.byID[id] { return found }
        if let resolved = ChemicalSpeciesCatalog.resolve(id) { return resolved }
        return ChemicalSpecies(id: id, formula: id, name: id, chineseName: id, aliases: [], elementCounts: [:])
    }

    static func predict(reactants: [ChemicalSpecies]) -> ReactionOutcome? {
        guard !reactants.isEmpty else { return nil }
        let idSet = Set(reactants.map { $0.id })

        if let match = curated.first(where: { $0.reactantIDs == idSet }) {
            return match.outcome
        }

        // Single-reactant thermal decompositions
        if reactants.count == 1 {
            let r0 = reactants[0]
            if r0.elementCounts == [19: 1, 17: 1, 8: 3] {
                return ReactionOutcome(equation: "2 KClO₃ → 2 KCl + 3 O₂↑", reactionType: "Thermal Decomposition", conditions: "MnO₂ Catalyst, Heat (Δ)", notes: "Potassium chlorate decomposes on heating to produce potassium chloride and oxygen gas.", reactantCoefficients: [r0.id: 2], products: [(s("KCl"), 2), (s("O2"), 3)])
            }
            if r0.elementCounts == [7: 2, 1: 8, 24: 2, 8: 7] {
                return ReactionOutcome(equation: "(NH₄)₂Cr₂O₇ → Cr₂O₃ + N₂↑ + 4 H₂O", reactionType: "Thermal Decomposition (Volcano Reaction)", conditions: "Ignition / Heat (Δ)", notes: "Ammonium dichromate decomposes exothermically into green chromium(III) oxide, nitrogen gas, and steam.", reactantCoefficients: [r0.id: 1], products: [(s("Cr2O3"), 1), (s("N2"), 1), (s("H2O"), 4)])
            }
            if r0.elementCounts == [26: 1, 8: 3, 1: 3] {
                return ReactionOutcome(equation: "2 Fe(OH)₃ → Fe₂O₃ + 3 H₂O", reactionType: "Thermal Decomposition", conditions: "Heat (Δ)", notes: "Iron(III) hydroxide dehydrates upon heating to form iron(III) oxide and water.", reactantCoefficients: [r0.id: 2], products: [(s("Fe2O3"), 1), (s("H2O"), 3)])
            }
            if r0.elementCounts == [29: 1, 8: 2, 1: 2] {
                return ReactionOutcome(equation: "Cu(OH)₂ → CuO + H₂O", reactionType: "Thermal Decomposition", conditions: "Heat (Δ)", notes: "Blue copper(II) hydroxide decomposes upon heating into black copper(II) oxide and water.", reactantCoefficients: [r0.id: 1], products: [(s("CuO"), 1), (s("H2O"), 1)])
            }
            if r0.elementCounts == [7: 1, 1: 5, 6: 1, 8: 3] {
                return ReactionOutcome(equation: "NH₄HCO₃ → NH₃↑ + H₂O + CO₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (> 60 °C)", notes: "Ammonium bicarbonate decomposes completely into ammonia, water vapor, and carbon dioxide.", reactantCoefficients: [r0.id: 1], products: [(s("NH3"), 1), (s("H2O"), 1), (s("CO2"), 1)])
            }
            if r0.elementCounts == [47: 1, 7: 1, 8: 3] {
                return ReactionOutcome(equation: "2 AgNO₃ → 2 Ag + 2 NO₂↑ + O₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (> 440 °C)", notes: "Silver nitrate decomposes on heating to metallic silver, nitrogen dioxide, and oxygen gas.", reactantCoefficients: [r0.id: 2], products: [(s("Ag"), 2), (s("NO2"), 2), (s("O2"), 1)])
            }
            if r0.elementCounts == [29: 1, 7: 2, 8: 6] {
                return ReactionOutcome(equation: "2 Cu(NO₃)₂ → 2 CuO + 4 NO₂↑ + O₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (Δ)", notes: "Copper(II) nitrate decomposes into black copper(II) oxide, brown NO₂ gas, and oxygen.", reactantCoefficients: [r0.id: 2], products: [(s("CuO"), 2), (s("NO2"), 4), (s("O2"), 1)])
            }
            if r0.elementCounts == [82: 1, 7: 2, 8: 6] {
                return ReactionOutcome(equation: "2 Pb(NO₃)₂ → 2 PbO + 4 NO₂↑ + O₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (Δ)", notes: "Lead(II) nitrate crackles on heating to yield lead(II) oxide, nitrogen dioxide, and oxygen.", reactantCoefficients: [r0.id: 2], products: [(s("PbO"), 2), (s("NO2"), 4), (s("O2"), 1)])
            }
            if r0.elementCounts == [19: 1, 7: 1, 8: 3] {
                return ReactionOutcome(equation: "2 KNO₃ → 2 KNO₂ + O₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (> 400 °C)", notes: "Potassium nitrate decomposes on strong heating to potassium nitrite and oxygen gas.", reactantCoefficients: [r0.id: 2], products: [(s("KNO2"), 2), (s("O2"), 1)])
            }
            if r0.elementCounts == [11: 1, 7: 1, 8: 3] {
                return ReactionOutcome(equation: "2 NaNO₃ → 2 NaNO₂ + O₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (> 380 °C)", notes: "Sodium nitrate decomposes on heating to sodium nitrite and oxygen gas.", reactantCoefficients: [r0.id: 2], products: [(s("NaNO2"), 2), (s("O2"), 1)])
            }
            if r0.elementCounts == [12: 1, 6: 1, 8: 3] {
                return ReactionOutcome(equation: "MgCO₃ → MgO + CO₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (> 350 °C)", notes: "Magnesium carbonate decomposes upon heating into magnesium oxide and carbon dioxide.", reactantCoefficients: [r0.id: 1], products: [(s("MgO"), 1), (s("CO2"), 1)])
            }
            if r0.elementCounts == [12: 1, 8: 2, 1: 2] {
                return ReactionOutcome(equation: "Mg(OH)₂ → MgO + H₂O", reactionType: "Thermal Decomposition", conditions: "Heat (> 350 °C)", notes: "Magnesium hydroxide dehydrates on heating to form magnesium oxide and steam.", reactantCoefficients: [r0.id: 1], products: [(s("MgO"), 1), (s("H2O"), 1)])
            }
            if r0.elementCounts == [13: 1, 8: 3, 1: 3] {
                return ReactionOutcome(equation: "2 Al(OH)₃ → Al₂O₃ + 3 H₂O", reactionType: "Thermal Decomposition", conditions: "Calcination (Heat Δ)", notes: "Aluminium hydroxide dehydrates upon heating to form alumina and water.", reactantCoefficients: [r0.id: 2], products: [(s("Al2O3"), 1), (s("H2O"), 3)])
            }
            if r0.elementCounts == [7: 2, 1: 8, 6: 1, 8: 3] {
                return ReactionOutcome(equation: "(NH₄)₂CO₃ → 2 NH₃↑ + H₂O + CO₂↑", reactionType: "Thermal Decomposition", conditions: "Gentle Heat (> 60 °C)", notes: "Ammonium carbonate decomposes completely into ammonia, water, and carbon dioxide.", reactantCoefficients: [r0.id: 1], products: [(s("NH3"), 2), (s("H2O"), 1), (s("CO2"), 1)])
            }
            if r0.elementCounts == [20: 1, 1: 2, 6: 2, 8: 6] {
                return ReactionOutcome(equation: "Ca(HCO₃)₂ → CaCO₃↓ + H₂O + CO₂↑", reactionType: "Thermal Decomposition", conditions: "Boiling / Heat (Δ)", notes: "Calcium bicarbonate decomposes on heating to precipitate calcium carbonate (temporary hardness scale).", reactantCoefficients: [r0.id: 1], products: [(s("CaCO3"), 1), (s("H2O"), 1), (s("CO2"), 1)])
            }
            if r0.elementCounts == [29: 2, 8: 5, 1: 2, 6: 1] {
                return ReactionOutcome(equation: "Cu₂(OH)₂CO₃ → 2 CuO + H₂O + CO₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (Δ)", notes: "Basic copper(II) carbonate (malachite) decomposes on heating into black copper(II) oxide, steam, and CO₂.", reactantCoefficients: [r0.id: 1], products: [(s("CuO"), 2), (s("H2O"), 1), (s("CO2"), 1)])
            }
            if r0.elementCounts == [26: 1, 16: 1, 8: 4] {
                return ReactionOutcome(equation: "2 FeSO₄ → Fe₂O₃ + SO₂↑ + SO₃↑", reactionType: "Thermal Decomposition", conditions: "Strong Heat (Δ)", notes: "Anhydrous iron(II) sulfate decomposes on strong heating into iron(III) oxide, sulfur dioxide, and sulfur trioxide.", reactantCoefficients: [r0.id: 2], products: [(s("Fe2O3"), 1), (s("SO2"), 1), (s("SO3"), 1)])
            }
            if r0.elementCounts == [7: 2, 1: 4, 8: 2] {
                return ReactionOutcome(equation: "NH₄NO₂ → N₂↑ + 2 H₂O", reactionType: "Thermal Decomposition (Redox)", conditions: "Gentle Heat (~70 °C)", notes: "Ammonium nitrite decomposes cleanly into nitrogen gas and water.", reactantCoefficients: [r0.id: 1], products: [(s("N2"), 1), (s("H2O"), 2)])
            }
            if r0.elementCounts == [47: 2, 8: 1] {
                return ReactionOutcome(equation: "2 Ag₂O → 4 Ag + O₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (> 200 °C)", notes: "Silver(I) oxide decomposes on gentle heating to metallic silver and oxygen gas.", reactantCoefficients: [r0.id: 2], products: [(s("Ag"), 4), (s("O2"), 1)])
            }
            if r0.elementCounts == [80: 1, 8: 1] {
                return ReactionOutcome(equation: "2 HgO → 2 Hg + O₂↑", reactionType: "Thermal Decomposition", conditions: "Heat (> 400 °C)", notes: "Mercury(II) oxide decomposes on heating into liquid mercury and oxygen gas (Priestley's experiment).", reactantCoefficients: [r0.id: 2], products: [(s("Hg"), 2), (s("O2"), 1)])
            }
        }

        // General hydrocarbon / alcohol complete combustion: CxHy(Oz) + O2 -> CO2 + H2O
        if reactants.count == 2, let o2Idx = reactants.firstIndex(where: { $0.id == "O2" }) {
            let fuel = reactants[1 - o2Idx]
            let c = fuel.elementCounts[6] ?? 0
            let h = fuel.elementCounts[1] ?? 0
            let o = fuel.elementCounts[8] ?? 0
            let onlyCHO = fuel.elementCounts.keys.allSatisfy { $0 == 6 || $0 == 1 || $0 == 8 }
            if onlyCHO && c >= 1 && h >= 2 {
                let fourO2Needed = 4 * c + h - 2 * o
                if fourO2Needed > 0 {
                    var fuelCoeff = 4
                    var o2Coeff = fourO2Needed
                    var co2Coeff = 4 * c
                    var h2oCoeff = 2 * h
                    let g = gcd(gcd(fuelCoeff, o2Coeff), gcd(co2Coeff, h2oCoeff))
                    fuelCoeff /= g; o2Coeff /= g; co2Coeff /= g; h2oCoeff /= g
                    let fStr = fuelCoeff > 1 ? "\(fuelCoeff) \(fuel.formula)" : fuel.formula
                    let oStr = o2Coeff > 1 ? "\(o2Coeff) O₂" : "O₂"
                    let cStr = co2Coeff > 1 ? "\(co2Coeff) CO₂" : "CO₂"
                    let wStr = h2oCoeff > 1 ? "\(h2oCoeff) H₂O" : "H₂O"
                    return ReactionOutcome(
                        equation: "\(fStr) + \(oStr) → \(cStr) + \(wStr)",
                        reactionType: "Complete Combustion",
                        conditions: "Ignition / Excess O₂",
                        notes: "Balanced complete combustion of \(fuel.name) producing carbon dioxide and water.",
                        reactantCoefficients: [fuel.id: fuelCoeff, "O2": o2Coeff],
                        products: [(s("CO2"), co2Coeff), (s("H2O"), h2oCoeff)]
                    )
                }
            }
        }

        // General Fischer Esterification: Carboxylic Acid (CnH2nO2) + Alcohol (CmH2m+2O) -> Ester + H2O
        if reactants.count == 2, let esterOutcome = tryEsterification(reactants[0], reactants[1]) {
            return esterOutcome
        }

        // Essential Oxide + Acid/Base/Water, Peroxide, Sulfide/Sulfite + Acid, & Organic Additions
        if reactants.count == 2 {
            func findC(_ c: [Int: Int]) -> ChemicalSpecies? { reactants.first(where: { $0.elementCounts == c }) }
            let hasWater = findC([1: 2, 8: 1])
            let hasHCl = findC([1: 1, 17: 1])
            let hasNaOH = findC([11: 1, 8: 1, 1: 1])
            let hasCO2 = findC([6: 1, 8: 2])
            let hasSO2 = findC([16: 1, 8: 2])
            if let al2o3 = findC([13: 2, 8: 3]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(al2o3.formula) + 6 \(hcl.formula) → 2 AlCl₃ + 3 H₂O", reactionType: "Amphoteric Oxide + Acid", conditions: "Aqueous", notes: "Aluminium oxide reacts with hydrochloric acid to form aluminium chloride and water.", reactantCoefficients: [al2o3.id: 1, hcl.id: 6], products: [(s("AlCl3"), 2), (s("H2O"), 3)])
            }
            if let al2o3 = findC([13: 2, 8: 3]), let naoh = hasNaOH {
                let naalo2 = ChemicalSpeciesCatalog.resolve("NaAlO2") ?? ChemicalSpecies(id: "NaAlO2", formula: "NaAlO₂", name: "Sodium Aluminate", chineseName: "偏铝酸钠", aliases: [], elementCounts: [11: 1, 13: 1, 8: 2])
                return ReactionOutcome(equation: "\(al2o3.formula) + 2 \(naoh.formula) → 2 NaAlO₂ + H₂O", reactionType: "Amphoteric Oxide + Strong Base", conditions: "Concentrated NaOH, Heat", notes: "Amphoteric aluminium oxide dissolves in strong base to form sodium aluminate and water.", reactantCoefficients: [al2o3.id: 1, naoh.id: 2], products: [(naalo2, 2), (s("H2O"), 1)])
            }
            if let zno = findC([30: 1, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(zno.formula) + 2 \(hcl.formula) → ZnCl₂ + H₂O", reactionType: "Acid–Base (Oxide + Acid)", conditions: "Aqueous", notes: "Zinc oxide reacts with hydrochloric acid to yield zinc chloride and water.", reactantCoefficients: [zno.id: 1, hcl.id: 2], products: [(s("ZnCl2"), 1), (s("H2O"), 1)])
            }
            if let co2 = hasCO2, let naoh = hasNaOH {
                return ReactionOutcome(equation: "\(co2.formula) + 2 \(naoh.formula) → Na₂CO₃ + H₂O", reactionType: "Acidic Oxide + Base", conditions: "Aqueous", notes: "Carbon dioxide is absorbed by sodium hydroxide solution to form sodium carbonate.", reactantCoefficients: [co2.id: 1, naoh.id: 2], products: [(s("Na2CO3"), 1), (s("H2O"), 1)])
            }
            if let so2 = hasSO2, let naoh = hasNaOH {
                let na2so3 = ChemicalSpeciesCatalog.resolve("Na2SO3") ?? ChemicalSpecies(id: "Na2SO3", formula: "Na₂SO₃", name: "Sodium Sulfite", chineseName: "亚硫酸钠", aliases: [], elementCounts: [11: 2, 16: 1, 8: 3])
                return ReactionOutcome(equation: "\(so2.formula) + 2 \(naoh.formula) → Na₂SO₃ + H₂O", reactionType: "Acidic Oxide + Base", conditions: "Aqueous", notes: "Sulfur dioxide reacts with sodium hydroxide to form sodium sulfite and water.", reactantCoefficients: [so2.id: 1, naoh.id: 2], products: [(na2so3, 1), (s("H2O"), 1)])
            }
            if let no2 = findC([7: 1, 8: 2]), let w = hasWater {
                return ReactionOutcome(equation: "3 \(no2.formula) + \(w.formula) → 2 HNO₃ + NO", reactionType: "Disproportionation (Redox)", conditions: "Room Temperature", notes: "Nitrogen dioxide disproportionates in water to form nitric acid and nitric oxide.", reactantCoefficients: [no2.id: 3, w.id: 1], products: [(s("HNO3"), 2), (s("NO"), 1)])
            }
            if let na2o = findC([11: 2, 8: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(na2o.formula) + \(w.formula) → 2 NaOH", reactionType: "Basic Oxide + Water", conditions: "Exothermic", notes: "Sodium oxide reacts vigorously with water to form sodium hydroxide.", reactantCoefficients: [na2o.id: 1, w.id: 1], products: [(s("NaOH"), 2)])
            }
            if let na2o2 = findC([11: 2, 8: 2]), let w = hasWater {
                return ReactionOutcome(equation: "2 \(na2o2.formula) + 2 \(w.formula) → 4 NaOH + O₂↑", reactionType: "Peroxide + Water (Redox)", conditions: "Room Temperature", notes: "Sodium peroxide reacts with water to produce sodium hydroxide and oxygen gas.", reactantCoefficients: [na2o2.id: 2, w.id: 2], products: [(s("NaOH"), 4), (s("O2"), 1)])
            }
            if let na2o2 = findC([11: 2, 8: 2]), let co2 = hasCO2 {
                return ReactionOutcome(equation: "2 \(na2o2.formula) + 2 \(co2.formula) → 2 Na₂CO₃ + O₂↑", reactionType: "Peroxide + CO₂ (Redox)", conditions: "Room Temperature", notes: "Sodium peroxide absorbs CO₂ and releases O₂.", reactantCoefficients: [na2o2.id: 2, co2.id: 2], products: [(s("Na2CO3"), 2), (s("O2"), 1)])
            }
            if let fes = findC([26: 1, 16: 1]), let hcl = hasHCl {
                let h2s = ChemicalSpeciesCatalog.resolve("H2S") ?? ChemicalSpecies(id: "H2S", formula: "H₂S", name: "Hydrogen Sulfide", chineseName: "硫化氢", aliases: [], elementCounts: [1: 2, 16: 1])
                return ReactionOutcome(equation: "\(fes.formula) + 2 \(hcl.formula) → FeCl₂ + H₂S↑", reactionType: "Double Displacement / Gas Evolution", conditions: "Aqueous", notes: "Iron(II) sulfide reacts with hydrochloric acid to evolve hydrogen sulfide gas.", reactantCoefficients: [fes.id: 1, hcl.id: 2], products: [(s("FeCl2"), 1), (h2s, 1)])
            }
            if let na2so3 = findC([11: 2, 16: 1, 8: 3]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(na2so3.formula) + 2 \(hcl.formula) → 2 NaCl + H₂O + SO₂↑", reactionType: "Double Displacement / Gas Evolution", conditions: "Aqueous", notes: "Sodium sulfite reacts with hydrochloric acid to evolve sulfur dioxide gas.", reactantCoefficients: [na2so3.id: 1, hcl.id: 2], products: [(s("NaCl"), 2), (s("H2O"), 1), (s("SO2"), 1)])
            }
            if let etoh = findC([6: 2, 1: 6, 8: 1]), let na = findC([11: 1]) {
                let etona = ChemicalSpecies(id: "C2H5ONa", formula: "C₂H₅ONa", name: "Sodium Ethoxide", chineseName: "乙醇钠", aliases: [], elementCounts: [6: 2, 1: 5, 8: 1, 11: 1])
                return ReactionOutcome(equation: "2 \(etoh.formula) + 2 \(na.formula) → 2 C₂H₅ONa + H₂↑", reactionType: "Alcohol + Alkali Metal (Redox)", conditions: "Room Temperature", notes: "Sodium reacts with ethanol to form sodium ethoxide and hydrogen gas.", reactantCoefficients: [etoh.id: 2, na.id: 2], products: [(etona, 2), (s("H2"), 1)])
            }
            if let c2h2 = findC([6: 2, 1: 2]), let br2 = findC([35: 2]) {
                let prod = ChemicalSpeciesCatalog.resolve("1,1,2,2-tetrabromoethane") ?? ChemicalSpecies(id: "C2H2Br4", formula: "C₂H₂Br₄", name: "1,1,2,2-Tetrabromoethane", chineseName: "1,1,2,2-四溴乙烷", aliases: [], elementCounts: [6: 2, 1: 2, 35: 4])
                return ReactionOutcome(equation: "\(c2h2.formula) + 2 \(br2.formula) → C₂H₂Br₄", reactionType: "Electrophilic Addition (Alkyne Bromination)", conditions: "Room Temperature", notes: "Ethyne adds two equivalents of bromine across its triple bond.", reactantCoefficients: [c2h2.id: 1, br2.id: 2], products: [(prod, 1)])
            }
            if let zno = findC([30: 1, 8: 1]), let naoh = hasNaOH {
                let na2zno2 = ChemicalSpecies(id: "Na2ZnO2", formula: "Na₂ZnO₂", name: "Sodium Zincate", chineseName: "锌酸钠", aliases: [], elementCounts: [11: 2, 30: 1, 8: 2])
                return ReactionOutcome(equation: "\(zno.formula) + 2 \(naoh.formula) → Na₂ZnO₂ + H₂O", reactionType: "Amphoteric Oxide + Strong Base", conditions: "Concentrated NaOH, Heat", notes: "Amphoteric zinc oxide dissolves in strong base to form sodium zincate and water.", reactantCoefficients: [zno.id: 1, naoh.id: 2], products: [(na2zno2, 1), (s("H2O"), 1)])
            }
            if let fe = findC([26: 1]), let fecl3 = findC([26: 1, 17: 3]) {
                return ReactionOutcome(equation: "\(fe.formula) + 2 \(fecl3.formula) → 3 FeCl₂", reactionType: "Redox (Comproportionation)", conditions: "Aqueous", notes: "Iron reduces iron(III) chloride to iron(II) chloride.", reactantCoefficients: [fe.id: 1, fecl3.id: 2], products: [(s("FeCl2"), 3)])
            }
            if let cu = findC([29: 1]), let fecl3 = findC([26: 1, 17: 3]) {
                let cucl2 = ChemicalSpeciesCatalog.resolve("CuCl2") ?? ChemicalSpecies(id: "CuCl2", formula: "CuCl₂", name: "Copper(II) Chloride", chineseName: "氯化铜", aliases: [], elementCounts: [29: 1, 17: 2])
                return ReactionOutcome(equation: "\(cu.formula) + 2 \(fecl3.formula) → CuCl₂ + 2 FeCl₂", reactionType: "Redox (Copper Etching)", conditions: "Aqueous", notes: "Iron(III) chloride oxidizes metallic copper to copper(II) chloride.", reactantCoefficients: [cu.id: 1, fecl3.id: 2], products: [(cucl2, 1), (s("FeCl2"), 2)])
            }
            if let fecl2 = findC([26: 1, 17: 2]), let cl2 = findC([17: 2]) {
                let fecl3Prod = ChemicalSpeciesCatalog.resolve("FeCl3") ?? ChemicalSpecies(id: "FeCl3", formula: "FeCl₃", name: "Iron(III) Chloride", chineseName: "氯化铁", aliases: [], elementCounts: [26: 1, 17: 3])
                return ReactionOutcome(equation: "2 \(fecl2.formula) + \(cl2.formula) → 2 FeCl₃", reactionType: "Redox (Oxidation)", conditions: "Aqueous / Gas Bubbling", notes: "Chlorine gas oxidizes iron(II) chloride to iron(III) chloride.", reactantCoefficients: [fecl2.id: 2, cl2.id: 1], products: [(fecl3Prod, 2)])
            }
            if let nahco3 = findC([11: 1, 1: 1, 6: 1, 8: 3]), let naoh = hasNaOH {
                return ReactionOutcome(equation: "\(nahco3.formula) + \(naoh.formula) → Na₂CO₃ + H₂O", reactionType: "Acid–Base Neutralization", conditions: "Aqueous", notes: "Sodium hydrogen carbonate reacts with sodium hydroxide to form sodium carbonate and water.", reactantCoefficients: [nahco3.id: 1, naoh.id: 1], products: [(s("Na2CO3"), 1), (s("H2O"), 1)])
            }
            if let lih = findC([3: 1, 1: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(lih.formula) + \(w.formula) → LiOH + H₂↑", reactionType: "Hydride Hydrolysis (Redox)", conditions: "Room Temperature", notes: "Lithium hydride reacts vigorously with water to produce lithium hydroxide and hydrogen gas.", reactantCoefficients: [lih.id: 1, w.id: 1], products: [(s("LiOH"), 1), (s("H2"), 1)])
            }
            if let nah = findC([11: 1, 1: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(nah.formula) + \(w.formula) → NaOH + H₂↑", reactionType: "Hydride Hydrolysis (Redox)", conditions: "Room Temperature", notes: "Sodium hydride reacts vigorously with water to produce sodium hydroxide and hydrogen gas.", reactantCoefficients: [nah.id: 1, w.id: 1], products: [(s("NaOH"), 1), (s("H2"), 1)])
            }
            if let kh = findC([19: 1, 1: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(kh.formula) + \(w.formula) → KOH + H₂↑", reactionType: "Hydride Hydrolysis (Redox)", conditions: "Room Temperature", notes: "Potassium hydride reacts violently with water to produce potassium hydroxide and hydrogen gas.", reactantCoefficients: [kh.id: 1, w.id: 1], products: [(s("KOH"), 1), (s("H2"), 1)])
            }
            if let cah2 = findC([20: 1, 1: 2]), let w = hasWater {
                return ReactionOutcome(equation: "\(cah2.formula) + 2 \(w.formula) → Ca(OH)₂ + 2 H₂↑", reactionType: "Hydride Hydrolysis (Redox)", conditions: "Room Temperature", notes: "Calcium hydride reacts with water to produce calcium hydroxide and hydrogen gas.", reactantCoefficients: [cah2.id: 1, w.id: 2], products: [(s("Ca(OH)2"), 1), (s("H2"), 2)])
            }
            if let li2o = findC([3: 2, 8: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(li2o.formula) + \(w.formula) → 2 LiOH", reactionType: "Basic Oxide + Water", conditions: "Exothermic", notes: "Lithium oxide reacts with water to form lithium hydroxide.", reactantCoefficients: [li2o.id: 1, w.id: 1], products: [(s("LiOH"), 2)])
            }
            if let li2o = findC([3: 2, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(li2o.formula) + 2 \(hcl.formula) → 2 LiCl + H₂O", reactionType: "Acid–Base (Basic Oxide + Acid)", conditions: "Aqueous", notes: "Lithium oxide reacts with hydrochloric acid to form lithium chloride and water.", reactantCoefficients: [li2o.id: 1, hcl.id: 2], products: [(s("LiCl"), 2), (s("H2O"), 1)])
            }
            if let k2o = findC([19: 2, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(k2o.formula) + 2 \(hcl.formula) → 2 KCl + H₂O", reactionType: "Acid–Base (Basic Oxide + Acid)", conditions: "Aqueous", notes: "Potassium oxide reacts with hydrochloric acid to form potassium chloride and water.", reactantCoefficients: [k2o.id: 1, hcl.id: 2], products: [(s("KCl"), 2), (s("H2O"), 1)])
            }
            if let bao = findC([56: 1, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(bao.formula) + 2 \(hcl.formula) → BaCl₂ + H₂O", reactionType: "Acid–Base (Basic Oxide + Acid)", conditions: "Aqueous", notes: "Barium oxide reacts with hydrochloric acid to form barium chloride and water.", reactantCoefficients: [bao.id: 1, hcl.id: 2], products: [(s("BaCl2"), 1), (s("H2O"), 1)])
            }
            if let feo = findC([26: 1, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(feo.formula) + 2 \(hcl.formula) → FeCl₂ + H₂O", reactionType: "Acid–Base (Basic Oxide + Acid)", conditions: "Aqueous", notes: "Iron(II) oxide dissolves in hydrochloric acid to form iron(II) chloride and water.", reactantCoefficients: [feo.id: 1, hcl.id: 2], products: [(s("FeCl2"), 1), (s("H2O"), 1)])
            }
            if let n2o5 = findC([7: 2, 8: 5]), let w = hasWater {
                return ReactionOutcome(equation: "\(n2o5.formula) + \(w.formula) → 2 HNO₃", reactionType: "Acidic Oxide + Water", conditions: "Room Temperature", notes: "Dinitrogen pentoxide reacts with water to form nitric acid.", reactantCoefficients: [n2o5.id: 1, w.id: 1], products: [(s("HNO3"), 2)])
            }
            if let kmno4 = findC([19: 1, 25: 1, 8: 4]), let hcl = hasHCl {
                return ReactionOutcome(equation: "2 \(kmno4.formula) + 16 \(hcl.formula) → 2 KCl + 2 MnCl₂ + 5 Cl₂↑ + 8 H₂O", reactionType: "Redox (Chlorine Gas Preparation)", conditions: "Conc. HCl, Room Temp", notes: "Potassium permanganate oxidizes concentrated hydrochloric acid to evolve chlorine gas.", reactantCoefficients: [kmno4.id: 2, hcl.id: 16], products: [(s("KCl"), 2), (s("MnCl2"), 2), (s("Cl2"), 5), (s("H2O"), 8)])
            }
            if let cu = findC([29: 1]), let hno3 = findC([1: 1, 7: 1, 8: 3]) {
                return ReactionOutcome(equation: "\(cu.formula) + 4 \(hno3.formula) → Cu(NO₃)₂ + 2 NO₂↑ + 2 H₂O", reactionType: "Redox (Oxidizing Acid)", conditions: "Conc. HNO₃", notes: "Copper reacts with concentrated nitric acid to form copper(II) nitrate, brown NO₂ gas, and water.", reactantCoefficients: [cu.id: 1, hno3.id: 4], products: [(s("Cu(NO3)2"), 1), (s("NO2"), 2), (s("H2O"), 2)])
            }
            if let cuo = findC([29: 1, 8: 1]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "\(cuo.formula) + \(h2so4.formula) → CuSO₄ + H₂O", reactionType: "Acid–Base (Oxide + Acid)", conditions: "Warm Aqueous", notes: "Copper(II) oxide dissolves in sulfuric acid to form blue copper(II) sulfate solution.", reactantCoefficients: [cuo.id: 1, h2so4.id: 1], products: [(s("CuSO4"), 1), (s("H2O"), 1)])
            }
            if let fe2o3 = findC([26: 2, 8: 3]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(fe2o3.formula) + 6 \(hcl.formula) → 2 FeCl₃ + 3 H₂O", reactionType: "Acid–Base (Rust Removal)", conditions: "Aqueous", notes: "Iron(III) oxide reacts with hydrochloric acid to form yellow-brown iron(III) chloride solution.", reactantCoefficients: [fe2o3.id: 1, hcl.id: 6], products: [(s("FeCl3"), 2), (s("H2O"), 3)])
            }
            if let nh3 = findC([7: 1, 1: 3]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "2 \(nh3.formula) + \(h2so4.formula) → (NH₄)₂SO₄", reactionType: "Acid–Base Neutralization (Synthesis)", conditions: "Aqueous / Gas", notes: "Ammonia reacts with sulfuric acid to form ammonium sulfate fertilizer.", reactantCoefficients: [nh3.id: 2, h2so4.id: 1], products: [(s("(NH4)2SO4"), 1)])
            }
            if let nh3 = findC([7: 1, 1: 3]), let hno3 = findC([1: 1, 7: 1, 8: 3]) {
                return ReactionOutcome(equation: "\(nh3.formula) + \(hno3.formula) → NH₄NO₃", reactionType: "Acid–Base Neutralization (Synthesis)", conditions: "Aqueous / Gas", notes: "Ammonia reacts with nitric acid to form ammonium nitrate.", reactantCoefficients: [nh3.id: 1, hno3.id: 1], products: [(s("NH4NO3"), 1)])
            }
            if let mno2 = findC([25: 1, 8: 2]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(mno2.formula) + 4 \(hcl.formula) → MnCl₂ + Cl₂↑ + 2 H₂O", reactionType: "Redox (Chlorine Gas Preparation)", conditions: "Conc. HCl, Heat (Δ)", notes: "Manganese(IV) dioxide oxidizes concentrated hydrochloric acid to produce chlorine gas.", reactantCoefficients: [mno2.id: 1, hcl.id: 4], products: [(s("MnCl2"), 1), (s("Cl2"), 1), (s("H2O"), 2)])
            }
            if let k2cr2o7 = findC([19: 2, 24: 2, 8: 7]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(k2cr2o7.formula) + 14 \(hcl.formula) → 2 KCl + 2 CrCl₃ + 3 Cl₂↑ + 7 H₂O", reactionType: "Redox (Oxidizing Agent)", conditions: "Conc. HCl, Heat", notes: "Potassium dichromate oxidizes concentrated hydrochloric acid to chromium(III) chloride and chlorine gas.", reactantCoefficients: [k2cr2o7.id: 1, hcl.id: 14], products: [(s("KCl"), 2), (s("CrCl3"), 2), (s("Cl2"), 3), (s("H2O"), 7)])
            }
            if let aloh3 = findC([13: 1, 8: 3, 1: 3]), let naoh = hasNaOH {
                return ReactionOutcome(equation: "\(aloh3.formula) + \(naoh.formula) → NaAlO₂ + 2 H₂O", reactionType: "Amphoteric Hydroxide + Strong Base", conditions: "Aqueous", notes: "Amphoteric aluminium hydroxide dissolves in sodium hydroxide to form sodium aluminate and water.", reactantCoefficients: [aloh3.id: 1, naoh.id: 1], products: [(s("NaAlO2"), 1), (s("H2O"), 2)])
            }
            if let na2s2o3 = findC([11: 2, 16: 2, 8: 3]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(na2s2o3.formula) + 2 \(hcl.formula) → 2 NaCl + SO₂↑ + S↓ + H₂O", reactionType: "Disproportionation / Clock Reaction", conditions: "Aqueous", notes: "Sodium thiosulfate reacts with acid to precipitate colloidal sulfur and evolve sulfur dioxide.", reactantCoefficients: [na2s2o3.id: 1, hcl.id: 2], products: [(s("NaCl"), 2), (s("SO2"), 1), (s("S"), 1), (s("H2O"), 1)])
            }
            if let h2s = findC([1: 2, 16: 1]), let so2 = hasSO2 {
                return ReactionOutcome(equation: "2 \(h2s.formula) + \(so2.formula) → 3 S↓ + 2 H₂O", reactionType: "Comproportionation (Redox)", conditions: "Room Temperature", notes: "Hydrogen sulfide and sulfur dioxide undergo redox comproportionation to form elemental sulfur and water.", reactantCoefficients: [h2s.id: 2, so2.id: 1], products: [(s("S"), 3), (s("H2O"), 2)])
            }
            if let h2s = findC([1: 2, 16: 1]), let o2 = findC([8: 2]) {
                return ReactionOutcome(equation: "2 \(h2s.formula) + 3 \(o2.formula) → 2 SO₂↑ + 2 H₂O", reactionType: "Complete Combustion", conditions: "Ignition", notes: "Hydrogen sulfide burns in excess oxygen to form sulfur dioxide and water.", reactantCoefficients: [h2s.id: 2, o2.id: 3], products: [(s("SO2"), 2), (s("H2O"), 2)])
            }
            if let cao = findC([20: 1, 8: 1]), let co2 = hasCO2 {
                return ReactionOutcome(equation: "\(cao.formula) + \(co2.formula) → CaCO₃", reactionType: "Basic Oxide + Acidic Oxide", conditions: "Heat / Carbonation", notes: "Calcium oxide absorbs carbon dioxide to form calcium carbonate.", reactantCoefficients: [cao.id: 1, co2.id: 1], products: [(s("CaCO3"), 1)])
            }
            if let so2 = hasSO2, let w = hasWater {
                return ReactionOutcome(equation: "\(so2.formula) + \(w.formula) → H₂SO₃", reactionType: "Acidic Oxide + Water", conditions: "Aqueous", notes: "Sulfur dioxide dissolves in water to form weak sulfurous acid.", reactantCoefficients: [so2.id: 1, w.id: 1], products: [(s("H2SO3"), 1)])
            }
            if let fes2 = findC([26: 1, 16: 2]), let o2 = findC([8: 2]) {
                return ReactionOutcome(equation: "4 \(fes2.formula) + 11 \(o2.formula) → 2 Fe₂O₃ + 8 SO₂↑", reactionType: "Sulfide Roasting (Contact Process)", conditions: "High Heat (Δ)", notes: "Pyrite is roasted in air to produce iron(III) oxide and sulfur dioxide for sulfuric acid production.", reactantCoefficients: [fes2.id: 4, o2.id: 11], products: [(s("Fe2O3"), 2), (s("SO2"), 8)])
            }
            if let naclo = findC([11: 1, 17: 1, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(naclo.formula) + 2 \(hcl.formula) → NaCl + Cl₂↑ + H₂O", reactionType: "Comproportionation (Redox)", conditions: "Room Temperature", notes: "Sodium hypochlorite reacts with hydrochloric acid to release toxic chlorine gas.", reactantCoefficients: [naclo.id: 1, hcl.id: 2], products: [(s("NaCl"), 1), (s("Cl2"), 1), (s("H2O"), 1)])
            }
            if let na2o = findC([11: 2, 8: 1]), let co2 = hasCO2 {
                return ReactionOutcome(equation: "\(na2o.formula) + \(co2.formula) → Na₂CO₃", reactionType: "Basic Oxide + Acidic Oxide", conditions: "Room Temperature / Heat", notes: "Sodium oxide reacts with carbon dioxide to form sodium carbonate.", reactantCoefficients: [na2o.id: 1, co2.id: 1], products: [(s("Na2CO3"), 1)])
            }
            if let baoh2 = findC([56: 1, 8: 2, 1: 2]), let co2 = hasCO2 {
                return ReactionOutcome(equation: "\(baoh2.formula) + \(co2.formula) → BaCO₃↓ + H₂O", reactionType: "Precipitation / Acid–Base", conditions: "Aqueous", notes: "Carbon dioxide turns barium hydroxide solution cloudy by precipitating barium carbonate.", reactantCoefficients: [baoh2.id: 1, co2.id: 1], products: [(s("BaCO3"), 1), (s("H2O"), 1)])
            }
            if let cu = findC([29: 1]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "\(cu.formula) + 2 \(h2so4.formula) → CuSO₄ + SO₂↑ + 2 H₂O", reactionType: "Redox (Oxidizing Acid)", conditions: "Conc. H₂SO₄, Heat (Δ)", notes: "Copper reduces hot concentrated sulfuric acid to sulfur dioxide gas.", reactantCoefficients: [cu.id: 1, h2so4.id: 2], products: [(s("CuSO4"), 1), (s("SO2"), 1), (s("H2O"), 2)])
            }
            if let c = findC([6: 1]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "\(c.formula) + 2 \(h2so4.formula) → CO₂↑ + 2 SO₂↑ + 2 H₂O", reactionType: "Redox (Oxidizing Acid)", conditions: "Conc. H₂SO₄, Heat (Δ)", notes: "Carbon is oxidized by hot concentrated sulfuric acid to carbon dioxide and sulfur dioxide.", reactantCoefficients: [c.id: 1, h2so4.id: 2], products: [(s("CO2"), 1), (s("SO2"), 2), (s("H2O"), 2)])
            }
            if let c = findC([6: 1]), let hno3 = findC([1: 1, 7: 1, 8: 3]) {
                return ReactionOutcome(equation: "\(c.formula) + 4 \(hno3.formula) → CO₂↑ + 4 NO₂↑ + 2 H₂O", reactionType: "Redox (Oxidizing Acid)", conditions: "Conc. HNO₃, Heat (Δ)", notes: "Hot concentrated nitric acid oxidizes carbon to carbon dioxide and nitrogen dioxide.", reactantCoefficients: [c.id: 1, hno3.id: 4], products: [(s("CO2"), 1), (s("NO2"), 4), (s("H2O"), 2)])
            }
            if let sElem = findC([16: 1]), let hno3 = findC([1: 1, 7: 1, 8: 3]) {
                return ReactionOutcome(equation: "\(sElem.formula) + 6 \(hno3.formula) → H₂SO₄ + 6 NO₂↑ + 2 H₂O", reactionType: "Redox (Oxidizing Acid)", conditions: "Conc. HNO₃, Heat (Δ)", notes: "Concentrated nitric acid oxidizes sulfur to sulfuric acid and brown NO₂ gas.", reactantCoefficients: [sElem.id: 1, hno3.id: 6], products: [(s("H2SO4"), 1), (s("NO2"), 6), (s("H2O"), 2)])
            }
            if let ag = findC([47: 1]), let hno3 = findC([1: 1, 7: 1, 8: 3]) {
                return ReactionOutcome(equation: "\(ag.formula) + 2 \(hno3.formula) → AgNO₃ + NO₂↑ + H₂O", reactionType: "Redox (Oxidizing Acid)", conditions: "Conc. HNO₃", notes: "Silver dissolves in concentrated nitric acid to form silver nitrate, nitrogen dioxide, and water.", reactantCoefficients: [ag.id: 1, hno3.id: 2], products: [(s("AgNO3"), 1), (s("NO2"), 1), (s("H2O"), 1)])
            }
            if let zn = findC([30: 1]), let hno3 = findC([1: 1, 7: 1, 8: 3]) {
                return ReactionOutcome(equation: "\(zn.formula) + 4 \(hno3.formula) → Zn(NO₃)₂ + 2 NO₂↑ + 2 H₂O", reactionType: "Redox (Oxidizing Acid)", conditions: "Conc. HNO₃", notes: "Zinc reacts with concentrated nitric acid to form zinc nitrate, nitrogen dioxide, and water.", reactantCoefficients: [zn.id: 1, hno3.id: 4], products: [(s("Zn(NO3)2"), 1), (s("NO2"), 2), (s("H2O"), 2)])
            }
            if let na2sio3 = findC([11: 2, 14: 1, 8: 3]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(na2sio3.formula) + 2 \(hcl.formula) → 2 NaCl + H₂SiO₃↓", reactionType: "Double Displacement / Precipitation", conditions: "Aqueous", notes: "Sodium silicate reacts with hydrochloric acid to precipitate gelatinous silicic acid.", reactantCoefficients: [na2sio3.id: 1, hcl.id: 2], products: [(s("NaCl"), 2), (s("H2SiO3"), 1)])
            }
            if let na2o2 = findC([11: 2, 8: 2]), let hcl = hasHCl {
                return ReactionOutcome(equation: "2 \(na2o2.formula) + 4 \(hcl.formula) → 4 NaCl + 2 H₂O + O₂↑", reactionType: "Peroxide + Acid (Redox)", conditions: "Room Temperature", notes: "Sodium peroxide reacts with hydrochloric acid to form sodium chloride, water, and oxygen gas.", reactantCoefficients: [na2o2.id: 2, hcl.id: 4], products: [(s("NaCl"), 4), (s("H2O"), 2), (s("O2"), 1)])
            }
            if let caclo2 = findC([20: 1, 17: 2, 8: 2]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(caclo2.formula) + 4 \(hcl.formula) → CaCl₂ + 2 Cl₂↑ + 2 H₂O", reactionType: "Comproportionation (Redox)", conditions: "Room Temperature", notes: "Bleaching powder reacts with hydrochloric acid to release chlorine gas.", reactantCoefficients: [caclo2.id: 1, hcl.id: 4], products: [(s("CaCl2"), 1), (s("Cl2"), 2), (s("H2O"), 2)])
            }
            if let na2co3 = findC([11: 2, 6: 1, 8: 3]), let sio2 = findC([14: 1, 8: 2]) {
                return ReactionOutcome(equation: "\(na2co3.formula) + \(sio2.formula) → Na₂SiO₃ + CO₂↑", reactionType: "Silicate Glass Synthesis (High-Temp)", conditions: "High Heat (> 1000 °C)", notes: "Silicon dioxide displaces carbon dioxide from molten sodium carbonate to form sodium silicate.", reactantCoefficients: [na2co3.id: 1, sio2.id: 1], products: [(s("Na2SiO3"), 1), (s("CO2"), 1)])
            }
            if let caco3 = findC([20: 1, 6: 1, 8: 3]), let sio2 = findC([14: 1, 8: 2]) {
                return ReactionOutcome(equation: "\(caco3.formula) + \(sio2.formula) → CaSiO₃ + CO₂↑", reactionType: "Silicate Slag / Glass Synthesis", conditions: "High Heat (> 1000 °C)", notes: "Calcium carbonate reacts with silica at high temperature to form calcium silicate and carbon dioxide.", reactantCoefficients: [caco3.id: 1, sio2.id: 1], products: [(s("CaSiO3"), 1), (s("CO2"), 1)])
            }
            if let no2 = findC([7: 1, 8: 2]), let naoh = hasNaOH {
                return ReactionOutcome(equation: "2 \(no2.formula) + 2 \(naoh.formula) → NaNO₃ + NaNO₂ + H₂O", reactionType: "Disproportionation (Redox)", conditions: "Aqueous", notes: "Nitrogen dioxide disproportionates in sodium hydroxide solution to form sodium nitrate and sodium nitrite.", reactantCoefficients: [no2.id: 2, naoh.id: 2], products: [(s("NaNO3"), 1), (s("NaNO2"), 1), (s("H2O"), 1)])
            }
            if let si = findC([14: 1]), let naoh = hasNaOH {
                let na4sio4 = ChemicalSpeciesCatalog.resolve("Na4SiO4") ?? ChemicalSpecies(id: "Na4SiO4", formula: "Na₄SiO₄", name: "Sodium Orthosilicate", chineseName: "Sodium Orthosilicate", aliases: [], elementCounts: [11: 4, 14: 1, 8: 4])
                return ReactionOutcome(equation: "\(si.formula) + 4 \(naoh.formula) → Na₄SiO₄ + 2 H₂↑", reactionType: "Metalloid + Molten Base (Redox)", conditions: "Molten NaOH, Heat (Δ)", notes: "Silicon reacts with molten sodium hydroxide to form sodium orthosilicate and hydrogen gas.", reactantCoefficients: [si.id: 1, naoh.id: 4], products: [(na4sio4, 1), (s("H2"), 2)])
            }
            if let sio2 = findC([14: 1, 8: 2]), let hf = findC([1: 1, 9: 1]) {
                return ReactionOutcome(equation: "\(sio2.formula) + 4 \(hf.formula) → SiF₄↑ + 2 H₂O", reactionType: "Glass Etching (Oxide + HF)", conditions: "Room Temperature", notes: "Hydrofluoric acid attacks silicon dioxide to form volatile silicon tetrafluoride gas and water.", reactantCoefficients: [sio2.id: 1, hf.id: 4], products: [(s("SiF4"), 1), (s("H2O"), 2)])
            }
            if let sio2 = findC([14: 1, 8: 2]), let naoh = hasNaOH {
                return ReactionOutcome(equation: "\(sio2.formula) + 2 \(naoh.formula) → Na₂SiO₃ + H₂O", reactionType: "Acidic Oxide + Strong Base", conditions: "Concentrated NaOH, Heat", notes: "Silicon dioxide slowly dissolves in hot concentrated sodium hydroxide to form sodium silicate.", reactantCoefficients: [sio2.id: 1, naoh.id: 2], products: [(s("Na2SiO3"), 1), (s("H2O"), 1)])
            }
            if let fe3o4 = findC([26: 3, 8: 4]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(fe3o4.formula) + 8 \(hcl.formula) → FeCl₂ + 2 FeCl₃ + 4 H₂O", reactionType: "Mixed-Valence Oxide + Acid", conditions: "Warm Aqueous", notes: "Magnetite dissolves in hydrochloric acid to form both iron(II) and iron(III) chlorides.", reactantCoefficients: [fe3o4.id: 1, hcl.id: 8], products: [(s("FeCl2"), 1), (s("FeCl3"), 2), (s("H2O"), 4)])
            }
            if let fe3o4 = findC([26: 3, 8: 4]), let co = findC([6: 1, 8: 1]) {
                return ReactionOutcome(equation: "\(fe3o4.formula) + 4 \(co.formula) → 3 Fe + 4 CO₂↑", reactionType: "Blast Furnace Reduction", conditions: "High Heat (Δ)", notes: "Carbon monoxide reduces magnetite to metallic iron and carbon dioxide.", reactantCoefficients: [fe3o4.id: 1, co.id: 4], products: [(s("Fe"), 3), (s("CO2"), 4)])
            }
            if let cr2o3 = findC([24: 2, 8: 3]), let al = findC([13: 1]) {
                return ReactionOutcome(equation: "\(cr2o3.formula) + 2 \(al.formula) → 2 Cr + Al₂O₃", reactionType: "Aluminothermic Reduction (Thermite)", conditions: "Ignition", notes: "Aluminium reduces chromium(III) oxide to metallic chromium and alumina.", reactantCoefficients: [cr2o3.id: 1, al.id: 2], products: [(s("Cr"), 2), (s("Al2O3"), 1)])
            }
            if let na2o2 = findC([11: 2, 8: 2]), let so2 = hasSO2 {
                return ReactionOutcome(equation: "\(na2o2.formula) + \(so2.formula) → Na₂SO₄", reactionType: "Peroxide + SO₂ (Redox)", conditions: "Room Temperature", notes: "Sodium peroxide oxidizes sulfur dioxide to sodium sulfate.", reactantCoefficients: [na2o2.id: 1, so2.id: 1], products: [(s("Na2SO4"), 1)])
            }
            if let cao = findC([20: 1, 8: 1]), let so2 = hasSO2 {
                return ReactionOutcome(equation: "\(cao.formula) + \(so2.formula) → CaSO₃", reactionType: "Flue-Gas Desulfurization", conditions: "Heat", notes: "Calcium oxide scrubs sulfur dioxide gas to form calcium sulfite.", reactantCoefficients: [cao.id: 1, so2.id: 1], products: [(s("CaSO3"), 1)])
            }
            if let caoh2 = findC([20: 1, 8: 2, 1: 2]), let cl2 = findC([17: 2]) {
                return ReactionOutcome(equation: "2 \(caoh2.formula) + 2 \(cl2.formula) → CaCl₂ + Ca(ClO)₂ + 2 H₂O", reactionType: "Disproportionation (Bleaching Powder)", conditions: "Room Temperature", notes: "Chlorine reacts with slaked lime to produce bleaching powder (calcium hypochlorite and chloride).", reactantCoefficients: [caoh2.id: 2, cl2.id: 2], products: [(s("CaCl2"), 1), (s("Ca(ClO)2"), 1), (s("H2O"), 2)])
            }
            if let cl2 = findC([17: 2]), let koh = findC([19: 1, 8: 1, 1: 1]) {
                return ReactionOutcome(equation: "\(cl2.formula) + 2 \(koh.formula) → KCl + KClO + H₂O", reactionType: "Disproportionation (Redox)", conditions: "Cold Aqueous", notes: "Chlorine disproportionates in cold potassium hydroxide to form potassium chloride and hypochlorite.", reactantCoefficients: [cl2.id: 1, koh.id: 2], products: [(s("KCl"), 1), (s("KClO"), 1), (s("H2O"), 1)])
            }
            if let nh3 = findC([7: 1, 1: 3]), let h3po4 = findC([1: 3, 15: 1, 8: 4]) {
                return ReactionOutcome(equation: "3 \(nh3.formula) + \(h3po4.formula) → (NH₄)₃PO₄", reactionType: "Acid–Base Neutralization (Synthesis)", conditions: "Aqueous", notes: "Ammonia neutralizes phosphoric acid to form ammonium phosphate.", reactantCoefficients: [nh3.id: 3, h3po4.id: 1], products: [(s("(NH4)3PO4"), 1)])
            }
            if let h2s = findC([1: 2, 16: 1]), let cl2 = findC([17: 2]) {
                return ReactionOutcome(equation: "\(h2s.formula) + \(cl2.formula) → 2 HCl + S↓", reactionType: "Redox (Halogen Oxidation)", conditions: "Room Temperature", notes: "Chlorine oxidizes hydrogen sulfide to precipitate elemental sulfur and form HCl.", reactantCoefficients: [h2s.id: 1, cl2.id: 1], products: [(s("HCl"), 2), (s("S"), 1)])
            }
            if let ki = findC([19: 1, 53: 1]), let fecl3 = findC([26: 1, 17: 3]) {
                return ReactionOutcome(equation: "2 \(ki.formula) + 2 \(fecl3.formula) → 2 FeCl₂ + I₂ + 2 KCl", reactionType: "Redox (Iodide Oxidation)", conditions: "Aqueous", notes: "Iron(III) chloride oxidizes iodide ions to iodine while reducing to iron(II) chloride.", reactantCoefficients: [ki.id: 2, fecl3.id: 2], products: [(s("FeCl2"), 2), (s("I2"), 1), (s("KCl"), 2)])
            }
            if let no = findC([7: 1, 8: 1]), let co = findC([6: 1, 8: 1]) {
                return ReactionOutcome(equation: "2 \(no.formula) + 2 \(co.formula) → N₂↑ + 2 CO₂↑", reactionType: "Catalytic Converter Redox", conditions: "Pt / Rh Catalyst, Heat", notes: "Nitric oxide and carbon monoxide react over a catalytic converter to form nitrogen and carbon dioxide.", reactantCoefficients: [no.id: 2, co.id: 2], products: [(s("N2"), 1), (s("CO2"), 2)])
            }
            if let ch4 = findC([6: 1, 1: 4]), let w = hasWater {
                return ReactionOutcome(equation: "\(ch4.formula) + \(w.formula) → CO↑ + 3 H₂↑", reactionType: "Steam Methane Reforming", conditions: "Ni Catalyst, 800 °C", notes: "Methane reacts with steam at high temperature to produce synthesis gas (CO and H₂).", reactantCoefficients: [ch4.id: 1, w.id: 1], products: [(s("CO"), 1), (s("H2"), 3)])
            }
            if let nacl = findC([11: 1, 17: 1]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "2 \(nacl.formula) + \(h2so4.formula) → Na₂SO₄ + 2 HCl↑", reactionType: "Acid–Salt Gas Evolution", conditions: "Conc. H₂SO₄, Heat (Δ)", notes: "Concentrated sulfuric acid displaces volatile hydrogen chloride gas from sodium chloride.", reactantCoefficients: [nacl.id: 2, h2so4.id: 1], products: [(s("Na2SO4"), 1), (s("HCl"), 2)])
            }
            if let mg3n2 = findC([12: 3, 7: 2]), let w = hasWater {
                return ReactionOutcome(equation: "\(mg3n2.formula) + 6 \(w.formula) → 3 Mg(OH)₂↓ + 2 NH₃↑", reactionType: "Nitride Hydrolysis", conditions: "Warm Water", notes: "Magnesium nitride hydrolyzes in water to form magnesium hydroxide and ammonia gas.", reactantCoefficients: [mg3n2.id: 1, w.id: 6], products: [(s("Mg(OH)2"), 3), (s("NH3"), 2)])
            }
            if let li3n = findC([3: 3, 7: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(li3n.formula) + 3 \(w.formula) → 3 LiOH + NH₃↑", reactionType: "Nitride Hydrolysis", conditions: "Room Temperature (Vigorous)", notes: "Lithium nitride hydrolyzes vigorously in water to form lithium hydroxide and ammonia gas.", reactantCoefficients: [li3n.id: 1, w.id: 3], products: [(s("LiOH"), 3), (s("NH3"), 1)])
            }
            if let li3n = findC([3: 3, 7: 1]), let h2 = findC([1: 2]) {
                let linh2 = ChemicalSpecies(id: "LiNH2", formula: "LiNH₂", name: "Lithium Amide", chineseName: "氨基锂", aliases: ["linh2", "lithium amide"], elementCounts: [3: 1, 7: 1, 1: 2], customBonds: { _ in ([3, 7, 1, 1], [(0, 1, .single), (1, 2, .single), (1, 3, .single)]) })
                return ReactionOutcome(equation: "\(li3n.formula) + 2 \(h2.formula) → LiNH₂ + 2 LiH", reactionType: "Nitride Hydrogenation (Hydrogen Storage)", conditions: "170–250 °C, H₂ Pressure", notes: "Lithium nitride absorbs hydrogen reversibly to form lithium amide and lithium hydride.", reactantCoefficients: [li3n.id: 1, h2.id: 2], products: [(linh2, 1), (s("LiH"), 2)])
            }
            if let na3n = findC([11: 3, 7: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(na3n.formula) + 3 \(w.formula) → 3 NaOH + NH₃↑", reactionType: "Nitride Hydrolysis", conditions: "Room Temperature (Vigorous)", notes: "Sodium nitride hydrolyzes vigorously in water to form sodium hydroxide and ammonia gas.", reactantCoefficients: [na3n.id: 1, w.id: 3], products: [(s("NaOH"), 3), (s("NH3"), 1)])
            }
            if let k3n = findC([19: 3, 7: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(k3n.formula) + 3 \(w.formula) → 3 KOH + NH₃↑", reactionType: "Nitride Hydrolysis", conditions: "Room Temperature (Vigorous)", notes: "Potassium nitride hydrolyzes vigorously in water to form potassium hydroxide and ammonia gas.", reactantCoefficients: [k3n.id: 1, w.id: 3], products: [(s("KOH"), 3), (s("NH3"), 1)])
            }
            if let ca3n2 = findC([20: 3, 7: 2]), let w = hasWater {
                return ReactionOutcome(equation: "\(ca3n2.formula) + 6 \(w.formula) → 3 Ca(OH)₂↓ + 2 NH₃↑", reactionType: "Nitride Hydrolysis", conditions: "Room Temperature", notes: "Calcium nitride hydrolyzes in water to form calcium hydroxide and ammonia gas.", reactantCoefficients: [ca3n2.id: 1, w.id: 6], products: [(s("Ca(OH)2"), 3), (s("NH3"), 2)])
            }
            if let aln = findC([13: 1, 7: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(aln.formula) + 3 \(w.formula) → Al(OH)₃↓ + NH₃↑", reactionType: "Nitride Hydrolysis", conditions: "Warm Water", notes: "Aluminium nitride slowly hydrolyzes in warm water to form aluminium hydroxide and ammonia gas.", reactantCoefficients: [aln.id: 1, w.id: 3], products: [(s("Al(OH)3"), 1), (s("NH3"), 1)])
            }
            if let al4c3 = findC([13: 4, 6: 3]), let w = hasWater {
                return ReactionOutcome(equation: "\(al4c3.formula) + 12 \(w.formula) → 4 Al(OH)₃↓ + 3 CH₄↑", reactionType: "Carbide Hydrolysis", conditions: "Room Temperature", notes: "Aluminium carbide hydrolyzes in water to produce aluminium hydroxide and methane gas.", reactantCoefficients: [al4c3.id: 1, w.id: 12], products: [(s("Al(OH)3"), 4), (s("CH4"), 3)])
            }
            if let pcl3 = findC([15: 1, 17: 3]), let w = hasWater {
                return ReactionOutcome(equation: "\(pcl3.formula) + 3 \(w.formula) → H₃PO₃ + 3 HCl", reactionType: "Halide Hydrolysis", conditions: "Room Temperature", notes: "Phosphorus trichloride hydrolyzes vigorously in water to form phosphorous acid and HCl.", reactantCoefficients: [pcl3.id: 1, w.id: 3], products: [(s("H3PO3"), 1), (s("HCl"), 3)])
            }
            if let pcl5 = findC([15: 1, 17: 5]), let w = hasWater {
                return ReactionOutcome(equation: "\(pcl5.formula) + 4 \(w.formula) → H₃PO₄ + 5 HCl", reactionType: "Halide Hydrolysis", conditions: "Room Temperature", notes: "Phosphorus pentachloride hydrolyzes completely in excess water to phosphoric acid and HCl.", reactantCoefficients: [pcl5.id: 1, w.id: 4], products: [(s("H3PO4"), 1), (s("HCl"), 5)])
            }
            if let socl2 = findC([16: 1, 8: 1, 17: 2]), let w = hasWater {
                return ReactionOutcome(equation: "\(socl2.formula) + \(w.formula) → SO₂↑ + 2 HCl↑", reactionType: "Acyl Halide Hydrolysis", conditions: "Room Temperature", notes: "Thionyl chloride reacts vigorously with water to yield sulfur dioxide and hydrogen chloride gases.", reactantCoefficients: [socl2.id: 1, w.id: 1], products: [(s("SO2"), 1), (s("HCl"), 2)])
            }
            if let sicl4 = findC([14: 1, 17: 4]), let w = hasWater {
                return ReactionOutcome(equation: "\(sicl4.formula) + 2 \(w.formula) → SiO₂↓ + 4 HCl", reactionType: "Halide Hydrolysis", conditions: "Room Temperature", notes: "Silicon tetrachloride fumes in moist air and hydrolyzes to silica and hydrochloric acid.", reactantCoefficients: [sicl4.id: 1, w.id: 2], products: [(s("SiO2"), 1), (s("HCl"), 4)])
            }
            if let na2so3 = findC([11: 2, 16: 1, 8: 3]), let o2 = findC([8: 2]) {
                return ReactionOutcome(equation: "2 \(na2so3.formula) + \(o2.formula) → 2 Na₂SO₄", reactionType: "Oxidation (Redox)", conditions: "Aqueous / Air", notes: "Sodium sulfite is slowly oxidized by oxygen to sodium sulfate.", reactantCoefficients: [na2so3.id: 2, o2.id: 1], products: [(s("Na2SO4"), 2)])
            }
            if let h2o2 = findC([1: 2, 8: 2]), let so2 = hasSO2 {
                return ReactionOutcome(equation: "\(h2o2.formula) + \(so2.formula) → H₂SO₄", reactionType: "Peroxide Oxidation (Redox)", conditions: "Aqueous", notes: "Hydrogen peroxide oxidizes sulfur dioxide directly to sulfuric acid.", reactantCoefficients: [h2o2.id: 1, so2.id: 1], products: [(s("H2SO4"), 1)])
            }
            if let h2o2 = findC([1: 2, 8: 2]), let h2s = findC([1: 2, 16: 1]) {
                return ReactionOutcome(equation: "\(h2o2.formula) + \(h2s.formula) → S↓ + 2 H₂O", reactionType: "Peroxide Oxidation (Redox)", conditions: "Aqueous", notes: "Hydrogen peroxide oxidizes hydrogen sulfide to precipitate elemental sulfur.", reactantCoefficients: [h2o2.id: 1, h2s.id: 1], products: [(s("S"), 1), (s("H2O"), 2)])
            }
            if let cu2s = findC([29: 2, 16: 1]), let o2 = findC([8: 2]) {
                return ReactionOutcome(equation: "2 \(cu2s.formula) + 3 \(o2.formula) → 2 Cu₂O + 2 SO₂↑", reactionType: "Sulfide Roasting (Metallurgy)", conditions: "High Heat (Δ)", notes: "Copper(I) sulfide is roasted in air to copper(I) oxide and sulfur dioxide.", reactantCoefficients: [cu2s.id: 2, o2.id: 3], products: [(s("Cu2O"), 2), (s("SO2"), 2)])
            }
            if let zns = findC([30: 1, 16: 1]), let o2 = findC([8: 2]) {
                return ReactionOutcome(equation: "2 \(zns.formula) + 3 \(o2.formula) → 2 ZnO + 2 SO₂↑", reactionType: "Sulfide Roasting (Metallurgy)", conditions: "High Heat (Δ)", notes: "Zinc blende is roasted in oxygen to zinc oxide and sulfur dioxide.", reactantCoefficients: [zns.id: 2, o2.id: 3], products: [(s("ZnO"), 2), (s("SO2"), 2)])
            }
            if let pbs = findC([82: 1, 16: 1]), let o2 = findC([8: 2]) {
                return ReactionOutcome(equation: "2 \(pbs.formula) + 3 \(o2.formula) → 2 PbO + 2 SO₂↑", reactionType: "Sulfide Roasting (Metallurgy)", conditions: "High Heat (Δ)", notes: "Galena is roasted in air to lead(II) oxide and sulfur dioxide.", reactantCoefficients: [pbs.id: 2, o2.id: 3], products: [(s("PbO"), 2), (s("SO2"), 2)])
            }
            if let fes = findC([26: 1, 16: 1]), let o2 = findC([8: 2]) {
                return ReactionOutcome(equation: "4 \(fes.formula) + 7 \(o2.formula) → 2 Fe₂O₃ + 4 SO₂↑", reactionType: "Sulfide Roasting", conditions: "High Heat (Δ)", notes: "Iron(II) sulfide is roasted in excess oxygen to iron(III) oxide and sulfur dioxide.", reactantCoefficients: [fes.id: 4, o2.id: 7], products: [(s("Fe2O3"), 2), (s("SO2"), 4)])
            }
            if let nh3 = findC([7: 1, 1: 3]), let cuo = findC([29: 1, 8: 1]) {
                return ReactionOutcome(equation: "2 \(nh3.formula) + 3 \(cuo.formula) → 3 Cu + N₂↑ + 3 H₂O", reactionType: "Oxide Reduction by Ammonia", conditions: "Heat (Δ)", notes: "Ammonia reduces hot copper(II) oxide to metallic copper, nitrogen gas, and steam.", reactantCoefficients: [nh3.id: 2, cuo.id: 3], products: [(s("Cu"), 3), (s("N2"), 1), (s("H2O"), 3)])
            }
            if let nh3 = findC([7: 1, 1: 3]), let cl2 = findC([17: 2]) {
                return ReactionOutcome(equation: "8 \(nh3.formula) + 3 \(cl2.formula) → N₂↑ + 6 NH₄Cl", reactionType: "Redox (Ammonia + Chlorine)", conditions: "Room Temperature", notes: "Excess ammonia reacts with chlorine gas to form nitrogen and white ammonium chloride smoke.", reactantCoefficients: [nh3.id: 8, cl2.id: 3], products: [(s("N2"), 1), (s("NH4Cl"), 6)])
            }
            if let kclo3 = findC([19: 1, 17: 1, 8: 3]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(kclo3.formula) + 6 \(hcl.formula) → KCl + 3 Cl₂↑ + 3 H₂O", reactionType: "Comproportionation (Redox)", conditions: "Conc. HCl", notes: "Potassium chlorate oxidizes hydrochloric acid to evolve chlorine gas.", reactantCoefficients: [kclo3.id: 1, hcl.id: 6], products: [(s("KCl"), 1), (s("Cl2"), 3), (s("H2O"), 3)])
            }
            if let kbro3 = findC([19: 1, 35: 1, 8: 3]), let hbr = findC([1: 1, 35: 1]) {
                return ReactionOutcome(equation: "\(kbro3.formula) + 6 \(hbr.formula) → KBr + 3 Br₂ + 3 H₂O", reactionType: "Comproportionation (Redox)", conditions: "Aqueous", notes: "Potassium bromate oxidizes hydrobromic acid to elemental bromine.", reactantCoefficients: [kbro3.id: 1, hbr.id: 6], products: [(s("KBr"), 1), (s("Br2"), 3), (s("H2O"), 3)])
            }
            if let i2 = findC([53: 2]), let na2s2o3 = findC([11: 2, 16: 2, 8: 3]) {
                return ReactionOutcome(equation: "\(i2.formula) + 2 \(na2s2o3.formula) → 2 NaI + Na₂S₄O₆", reactionType: "Iodometric Titration (Redox)", conditions: "Aqueous", notes: "Iodine is reduced by thiosulfate to iodide while forming sodium tetrathionate.", reactantCoefficients: [i2.id: 1, na2s2o3.id: 2], products: [(s("NaI"), 2), (s("Na2S4O6"), 1)])
            }
            if let cuso4 = findC([29: 1, 16: 1, 8: 4]), let ki = findC([19: 1, 53: 1]) {
                return ReactionOutcome(equation: "2 \(cuso4.formula) + 4 \(ki.formula) → 2 CuI↓ + I₂ + 2 K₂SO₄", reactionType: "Redox / Precipitation", conditions: "Aqueous", notes: "Copper(II) sulfate oxidizes iodide to iodine and precipitates white copper(I) iodide.", reactantCoefficients: [cuso4.id: 2, ki.id: 4], products: [(s("CuI"), 2), (s("I2"), 1), (s("K2SO4"), 2)])
            }
            if let bao2 = findC([56: 1, 8: 2]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "\(bao2.formula) + \(h2so4.formula) → BaSO₄↓ + H₂O₂", reactionType: "Peroxide Preparation", conditions: "Cold Aqueous", notes: "Barium peroxide reacts with sulfuric acid to precipitate barium sulfate and yield hydrogen peroxide.", reactantCoefficients: [bao2.id: 1, h2so4.id: 1], products: [(s("BaSO4"), 1), (s("H2O2"), 1)])
            }
            if let cao = findC([20: 1, 8: 1]), let p4o10 = findC([15: 4, 8: 10]) {
                return ReactionOutcome(equation: "6 \(cao.formula) + \(p4o10.formula) → 2 Ca₃(PO₄)₂", reactionType: "Basic Oxide + Acidic Oxide", conditions: "High Heat (Δ)", notes: "Calcium oxide reacts with phosphorus pentoxide to form calcium phosphate.", reactantCoefficients: [cao.id: 6, p4o10.id: 1], products: [(s("Ca3(PO4)2"), 2)])
            }
            if let cao = findC([20: 1, 8: 1]), let sio2 = findC([14: 1, 8: 2]) {
                return ReactionOutcome(equation: "\(cao.formula) + \(sio2.formula) → CaSiO₃", reactionType: "Blast Furnace Slag Formation", conditions: "High Heat (> 1200 °C)", notes: "Lime flux combines with silica impurity to form molten calcium silicate slag.", reactantCoefficients: [cao.id: 1, sio2.id: 1], products: [(s("CaSiO3"), 1)])
            }
            if let etoh = findC([6: 2, 1: 6, 8: 1]), let hbr = findC([1: 1, 35: 1]) {
                return ReactionOutcome(equation: "\(etoh.formula) + \(hbr.formula) → C₂H₅Br + H₂O", reactionType: "Nucleophilic Substitution (SN2)", conditions: "H₂SO₄ Catalyst, Heat (Δ)", notes: "Ethanol reacts with hydrobromic acid to form bromoethane and water.", reactantCoefficients: [etoh.id: 1, hbr.id: 1], products: [(s("C2H5Br"), 1), (s("H2O"), 1)])
            }
            if let meoh = findC([6: 1, 1: 4, 8: 1]), let hbr = findC([1: 1, 35: 1]) {
                return ReactionOutcome(equation: "\(meoh.formula) + \(hbr.formula) → CH₃Br + H₂O", reactionType: "Nucleophilic Substitution (SN2)", conditions: "Heat (Δ)", notes: "Methanol reacts with hydrobromic acid to form bromomethane and water.", reactantCoefficients: [meoh.id: 1, hbr.id: 1], products: [(s("CH3Br"), 1), (s("H2O"), 1)])
            }
            if let meoh = findC([6: 1, 1: 4, 8: 1]), let co = findC([6: 1, 8: 1]) {
                return ReactionOutcome(equation: "\(meoh.formula) + \(co.formula) → CH₃COOH", reactionType: "Monsanto Acetic Acid Process", conditions: "Rh / I⁻ Catalyst, 180 °C, 30 atm", notes: "Carbonylation of methanol yields acetic acid.", reactantCoefficients: [meoh.id: 1, co.id: 1], products: [(s("CH3COOH"), 1)])
            }
            if let c2h2 = findC([6: 2, 1: 2]), let w = hasWater {
                return ReactionOutcome(equation: "\(c2h2.formula) + \(w.formula) → CH₃CHO", reactionType: "Kucherov Alkyne Hydration", conditions: "HgSO₄ / H₂SO₄ Catalyst, 60 °C", notes: "Ethyne hydrates via vinyl alcohol tautomerization to acetaldehyde.", reactantCoefficients: [c2h2.id: 1, w.id: 1], products: [(s("CH3CHO"), 1)])
            }
            if let c2h2 = findC([6: 2, 1: 2]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(c2h2.formula) + \(hcl.formula) → C₂H₃Cl", reactionType: "Alkyne Hydrochlorination", conditions: "HgCl₂ Catalyst, 150 °C", notes: "Hydrogen chloride adds across acetylene to produce vinyl chloride monomer.", reactantCoefficients: [c2h2.id: 1, hcl.id: 1], products: [(s("C2H3Cl"), 1)])
            }
            if let c6h6 = findC([6: 6, 1: 6]), let h2 = findC([1: 2]) {
                return ReactionOutcome(equation: "\(c6h6.formula) + 3 \(h2.formula) → C₆H₁₂", reactionType: "Catalytic Hydrogenation", conditions: "Ni / Pt Catalyst, 150 °C, High Pressure", notes: "Benzene is fully hydrogenated to cyclohexane.", reactantCoefficients: [c6h6.id: 1, h2.id: 3], products: [(s("cyclohexane"), 1)])
            }
            if let phoh = findC([6: 6, 1: 6, 8: 1]), let br2 = findC([35: 2]) {
                return ReactionOutcome(equation: "\(phoh.formula) + 3 \(br2.formula) → C₆H₂Br₃OH↓ + 3 HBr", reactionType: "Electrophilic Aromatic Bromination", conditions: "Aqueous Bromine Water", notes: "Phenol rapidly reacts with bromine water to form a white precipitate of 2,4,6-tribromophenol.", reactantCoefficients: [phoh.id: 1, br2.id: 3], products: [(s("C6H3Br3O"), 1), (s("HBr"), 3)])
            }
            if let h2s = findC([1: 2, 16: 1]), let i2 = findC([53: 2]) {
                return ReactionOutcome(equation: "\(h2s.formula) + \(i2.formula) → 2 HI + S↓", reactionType: "Redox (Iodine Oxidation)", conditions: "Aqueous", notes: "Iodine oxidizes hydrogen sulfide to elemental sulfur and hydroiodic acid.", reactantCoefficients: [h2s.id: 1, i2.id: 1], products: [(s("HI"), 2), (s("S"), 1)])
            }
            if let al = findC([13: 1]), let naoh = hasNaOH {
                let na3alo3 = ChemicalSpeciesCatalog.resolve("Na3AlO3") ?? ChemicalSpecies(id: "Na3AlO3", formula: "Na₃AlO₃", name: "Sodium Aluminate", chineseName: "Sodium Aluminate", aliases: [], elementCounts: [11: 3, 13: 1, 8: 3])
                return ReactionOutcome(equation: "2 \(al.formula) + 6 \(naoh.formula) → 2 Na₃AlO₃ + 3 H₂↑", reactionType: "Amphoteric Metal + Molten Base", conditions: "Molten NaOH, Heat (Δ)", notes: "Aluminium reacts with molten sodium hydroxide to produce sodium aluminate and hydrogen gas.", reactantCoefficients: [al.id: 2, naoh.id: 6], products: [(na3alo3, 2), (s("H2"), 3)])
            }
            if let benzAcid = findC([6: 7, 1: 6, 8: 2]), let meoh = findC([6: 1, 1: 4, 8: 1]) {
                let meBenz = ChemicalSpecies(id: "C8H8O2", formula: "C₆H₅COOCH₃", name: "Methyl Benzoate", chineseName: "苯甲酸甲酯", aliases: [], elementCounts: [6: 8, 1: 8, 8: 2])
                return ReactionOutcome(equation: "\(benzAcid.formula) + \(meoh.formula) ⇌ C₆H₅COOCH₃ + H₂O", reactionType: "Fischer Esterification", conditions: "Conc. H₂SO₄ Catalyst, Heat (Δ)", notes: "Benzoic acid and methanol condense to form methyl benzoate and water.", reactantCoefficients: [benzAcid.id: 1, meoh.id: 1], products: [(meBenz, 1), (s("H2O"), 1)])
            }
            if let benzAcid = findC([6: 7, 1: 6, 8: 2]), let naoh = hasNaOH {
                return ReactionOutcome(equation: "\(benzAcid.formula) + \(naoh.formula) → C₆H₅COONa + H₂O", reactionType: "Acid–Base Neutralization", conditions: "Aqueous", notes: "Benzoic acid is neutralized by sodium hydroxide to form soluble sodium benzoate.", reactantCoefficients: [benzAcid.id: 1, naoh.id: 1], products: [(s("sodium benzoate"), 1), (s("H2O"), 1)])
            }
            if let formAcid = findC([6: 1, 1: 2, 8: 2]), let naoh = hasNaOH {
                return ReactionOutcome(equation: "\(formAcid.formula) + \(naoh.formula) → HCOONa + H₂O", reactionType: "Acid–Base Neutralization", conditions: "Aqueous", notes: "Formic acid reacts with sodium hydroxide to form sodium formate and water.", reactantCoefficients: [formAcid.id: 1, naoh.id: 1], products: [(s("HCOONa"), 1), (s("H2O"), 1)])
            }
            if let oxAcid = findC([1: 2, 6: 2, 8: 4]), let naoh = hasNaOH {
                return ReactionOutcome(equation: "\(oxAcid.formula) + 2 \(naoh.formula) → Na₂C₂O₄ + 2 H₂O", reactionType: "Acid–Base Neutralization", conditions: "Aqueous", notes: "Oxalic acid neutralizes sodium hydroxide to form sodium oxalate and water.", reactantCoefficients: [oxAcid.id: 1, naoh.id: 2], products: [(s("Na2C2O4"), 1), (s("H2O"), 2)])
            }
            if let acetone = findC([6: 3, 1: 6, 8: 1]), let h2 = findC([1: 2]) {
                return ReactionOutcome(equation: "\(acetone.formula) + \(h2.formula) → C₃H₇OH", reactionType: "Catalytic Hydrogenation (Ketone Reduction)", conditions: "Ni / Pt Catalyst, Heat", notes: "Acetone is hydrogenated to isopropanol (2-propanol).", reactantCoefficients: [acetone.id: 1, h2.id: 1], products: [(s("isopropanol"), 1)])
            }
            if let acetald = findC([6: 2, 1: 4, 8: 1]), let h2 = findC([1: 2]) {
                return ReactionOutcome(equation: "\(acetald.formula) + \(h2.formula) → C₂H₅OH", reactionType: "Catalytic Hydrogenation (Aldehyde Reduction)", conditions: "Ni / Pt Catalyst", notes: "Acetaldehyde is reduced by hydrogen to ethanol.", reactantCoefficients: [acetald.id: 1, h2.id: 1], products: [(s("C2H5OH"), 1)])
            }
            if let pcl3 = findC([15: 1, 17: 3]), let cl2 = findC([17: 2]) {
                return ReactionOutcome(equation: "\(pcl3.formula) + \(cl2.formula) ⇌ PCl₅", reactionType: "Synthesis (Halogenation)", conditions: "Room Temp / Dry Cl₂", notes: "Phosphorus trichloride reacts with chlorine to form phosphorus pentachloride.", reactantCoefficients: [pcl3.id: 1, cl2.id: 1], products: [(s("PCl5"), 1)])
            }
            if let cao = findC([20: 1, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(cao.formula) + 2 \(hcl.formula) → CaCl₂ + H₂O", reactionType: "Acid–Base (Basic Oxide + Acid)", conditions: "Aqueous", notes: "Calcium oxide dissolves in hydrochloric acid to form calcium chloride and water.", reactantCoefficients: [cao.id: 1, hcl.id: 2], products: [(s("CaCl2"), 1), (s("H2O"), 1)])
            }
            if let mgo = findC([12: 1, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(mgo.formula) + 2 \(hcl.formula) → MgCl₂ + H₂O", reactionType: "Acid–Base (Basic Oxide + Acid)", conditions: "Aqueous", notes: "Magnesium oxide reacts with hydrochloric acid to form magnesium chloride and water.", reactantCoefficients: [mgo.id: 1, hcl.id: 2], products: [(s("MgCl2"), 1), (s("H2O"), 1)])
            }
            if let na2o = findC([11: 2, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(na2o.formula) + 2 \(hcl.formula) → 2 NaCl + H₂O", reactionType: "Acid–Base (Basic Oxide + Acid)", conditions: "Aqueous", notes: "Sodium oxide reacts with hydrochloric acid to form sodium chloride and water.", reactantCoefficients: [na2o.id: 1, hcl.id: 2], products: [(s("NaCl"), 2), (s("H2O"), 1)])
            }
            if let cuo = findC([29: 1, 8: 1]), let hcl = hasHCl {
                return ReactionOutcome(equation: "\(cuo.formula) + 2 \(hcl.formula) → CuCl₂ + H₂O", reactionType: "Acid–Base (Basic Oxide + Acid)", conditions: "Warm Aqueous", notes: "Black copper(II) oxide dissolves in hydrochloric acid to form green-blue copper(II) chloride.", reactantCoefficients: [cuo.id: 1, hcl.id: 2], products: [(s("CuCl2"), 1), (s("H2O"), 1)])
            }
            if let k2o = findC([19: 2, 8: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(k2o.formula) + \(w.formula) → 2 KOH", reactionType: "Basic Oxide + Water", conditions: "Exothermic", notes: "Potassium oxide reacts vigorously with water to form potassium hydroxide.", reactantCoefficients: [k2o.id: 1, w.id: 1], products: [(s("KOH"), 2)])
            }
            if let bao = findC([56: 1, 8: 1]), let w = hasWater {
                return ReactionOutcome(equation: "\(bao.formula) + \(w.formula) → Ba(OH)₂", reactionType: "Basic Oxide + Water", conditions: "Exothermic", notes: "Barium oxide reacts with water to form barium hydroxide.", reactantCoefficients: [bao.id: 1, w.id: 1], products: [(s("Ba(OH)2"), 1)])
            }
            if let co = findC([6: 1, 8: 1]), let cl2 = findC([17: 2]) {
                return ReactionOutcome(equation: "\(co.formula) + \(cl2.formula) → COCl₂", reactionType: "Photochemical Synthesis", conditions: "Activated Carbon Catalyst / UV", notes: "Carbon monoxide and chlorine combine to form phosgene.", reactantCoefficients: [co.id: 1, cl2.id: 1], products: [(s("COCl2"), 1)])
            }
            if let so2 = hasSO2, let cl2 = findC([17: 2]) {
                return ReactionOutcome(equation: "\(so2.formula) + \(cl2.formula) → SO₂Cl₂", reactionType: "Synthesis (Chlorination)", conditions: "Camphor / Activated Carbon Catalyst", notes: "Sulfur dioxide and chlorine combine to form sulfuryl chloride.", reactantCoefficients: [so2.id: 1, cl2.id: 1], products: [(s("SO2Cl2"), 1)])
            }
            if let fe = findC([26: 1]), let cl2 = findC([17: 2]) {
                return ReactionOutcome(equation: "2 \(fe.formula) + 3 \(cl2.formula) → 2 FeCl₃", reactionType: "Direct Redox Synthesis", conditions: "Heat (Δ)", notes: "Iron burns in chlorine gas to form iron(III) chloride.", reactantCoefficients: [fe.id: 2, cl2.id: 3], products: [(s("FeCl3"), 2)])
            }
            if let fe = findC([26: 1]), let br2 = findC([35: 2]) {
                return ReactionOutcome(equation: "2 \(fe.formula) + 3 \(br2.formula) → 2 FeBr₃", reactionType: "Direct Redox Synthesis", conditions: "Warm / Liquid Br₂", notes: "Iron reacts with bromine to form iron(III) bromide.", reactantCoefficients: [fe.id: 2, br2.id: 3], products: [(s("FeBr3"), 2)])
            }
            if let fe2o3 = findC([26: 2, 8: 3]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "\(fe2o3.formula) + 3 \(h2so4.formula) → Fe₂(SO₄)₃ + 3 H₂O", reactionType: "Acid–Base (Oxide + Acid)", conditions: "Warm Aqueous", notes: "Iron(III) oxide dissolves in sulfuric acid to form iron(III) sulfate and water.", reactantCoefficients: [fe2o3.id: 1, h2so4.id: 3], products: [(s("Fe2(SO4)3"), 1), (s("H2O"), 3)])
            }
            if let nh3 = findC([7: 1, 1: 3]), let acAcid = findC([6: 2, 1: 4, 8: 2]) {
                return ReactionOutcome(equation: "\(nh3.formula) + \(acAcid.formula) → CH₃COONH₄", reactionType: "Acid–Base Neutralization (Synthesis)", conditions: "Aqueous / Gas", notes: "Ammonia neutralizes acetic acid to form ammonium acetate.", reactantCoefficients: [nh3.id: 1, acAcid.id: 1], products: [(s("CH3COONH4"), 1)])
            }
        }
        if reactants.count == 3 {
            func findC(_ c: [Int: Int]) -> ChemicalSpecies? { reactants.first(where: { $0.elementCounts == c }) }
            if let al = findC([13: 1]), let naoh = findC([11: 1, 8: 1, 1: 1]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "2 \(al.formula) + 2 \(naoh.formula) + 2 \(w.formula) → 2 NaAlO₂ + 3 H₂↑", reactionType: "Amphoteric Metal + Strong Base", conditions: "Aqueous NaOH", notes: "Aluminium dissolves in aqueous sodium hydroxide, producing sodium aluminate and hydrogen gas.", reactantCoefficients: [al.id: 2, naoh.id: 2, w.id: 2], products: [(s("NaAlO2"), 2), (s("H2"), 3)])
            }
            if let si = findC([14: 1]), let naoh = findC([11: 1, 8: 1, 1: 1]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "\(si.formula) + 2 \(naoh.formula) + \(w.formula) → Na₂SiO₃ + 2 H₂↑", reactionType: "Metalloid + Strong Base (Redox)", conditions: "Warm Aqueous NaOH", notes: "Silicon dissolves in aqueous sodium hydroxide to form sodium silicate and hydrogen gas.", reactantCoefficients: [si.id: 1, naoh.id: 2, w.id: 1], products: [(s("Na2SiO3"), 1), (s("H2"), 2)])
            }
            if let nh3 = findC([7: 1, 1: 3]), let co2 = findC([6: 1, 8: 2]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "\(nh3.formula) + \(co2.formula) + \(w.formula) → NH₄HCO₃", reactionType: "Solvay Process Step (Synthesis)", conditions: "Aqueous, Room Temp", notes: "Ammonia, carbon dioxide, and water combine to form ammonium bicarbonate.", reactantCoefficients: [nh3.id: 1, co2.id: 1, w.id: 1], products: [(s("NH4HCO3"), 1)])
            }
            if let kmno4 = findC([19: 1, 25: 1, 8: 4]), let h2o2 = findC([1: 2, 8: 2]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "2 \(kmno4.formula) + 5 \(h2o2.formula) + 3 \(h2so4.formula) → K₂SO₄ + 2 MnSO₄ + 5 O₂↑ + 8 H₂O", reactionType: "Redox Titration (Permanganate + Peroxide)", conditions: "Acidic Aqueous, Room Temp", notes: "Acidified potassium permanganate oxidizes hydrogen peroxide to oxygen gas, losing its purple color.", reactantCoefficients: [kmno4.id: 2, h2o2.id: 5, h2so4.id: 3], products: [(s("K2SO4"), 1), (s("MnSO4"), 2), (s("O2"), 5), (s("H2O"), 8)])
            }
            if let k2cr2o7 = findC([19: 2, 24: 2, 8: 7]), let feso4 = findC([26: 1, 16: 1, 8: 4]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "\(k2cr2o7.formula) + 6 \(feso4.formula) + 7 \(h2so4.formula) → K₂SO₄ + Cr₂(SO₄)₃ + 3 Fe₂(SO₄)₃ + 7 H₂O", reactionType: "Redox Titration (Dichromate + Iron(II))", conditions: "Acidic Aqueous", notes: "Orange dichromate oxidizes iron(II) to iron(III) while reducing to green chromium(III) sulfate.", reactantCoefficients: [k2cr2o7.id: 1, feso4.id: 6, h2so4.id: 7], products: [(s("K2SO4"), 1), (s("Cr2(SO4)3"), 1), (s("Fe2(SO4)3"), 3), (s("H2O"), 7)])
            }
            if let feoh2 = findC([26: 1, 8: 2, 1: 2]), let o2 = findC([8: 2]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "4 \(feoh2.formula) + \(o2.formula) + 2 \(w.formula) → 4 Fe(OH)₃↓", reactionType: "Air Oxidation (Hydroxide)", conditions: "Aqueous / Air", notes: "Pale-green iron(II) hydroxide rapidly oxidizes in air and water to reddish-brown iron(III) hydroxide.", reactantCoefficients: [feoh2.id: 4, o2.id: 1, w.id: 2], products: [(s("Fe(OH)3"), 4)])
            }
            if let cl2 = findC([17: 2]), let so2 = findC([16: 1, 8: 2]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "\(cl2.formula) + \(so2.formula) + 2 \(w.formula) → H₂SO₄ + 2 HCl", reactionType: "Redox (Halogen + SO₂ in Water)", conditions: "Aqueous", notes: "Chlorine oxidizes sulfur dioxide in aqueous solution to sulfuric acid and hydrochloric acid.", reactantCoefficients: [cl2.id: 1, so2.id: 1, w.id: 2], products: [(s("H2SO4"), 1), (s("HCl"), 2)])
            }
            if let no2 = findC([7: 1, 8: 2]), let o2 = findC([8: 2]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "4 \(no2.formula) + \(o2.formula) + 2 \(w.formula) → 4 HNO₃", reactionType: "Ostwald Absorption (Redox)", conditions: "Aqueous", notes: "Nitrogen dioxide and oxygen are absorbed in water to produce nitric acid cleanly.", reactantCoefficients: [no2.id: 4, o2.id: 1, w.id: 2], products: [(s("HNO3"), 4)])
            }
            if let no = findC([7: 1, 8: 1]), let o2 = findC([8: 2]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "4 \(no.formula) + 3 \(o2.formula) + 2 \(w.formula) → 4 HNO₃", reactionType: "Ostwald Oxidation & Absorption", conditions: "Aqueous", notes: "Nitric oxide is oxidized by oxygen in water to form nitric acid.", reactantCoefficients: [no.id: 4, o2.id: 3, w.id: 2], products: [(s("HNO3"), 4)])
            }
            if let so2 = findC([16: 1, 8: 2]), let kmno4 = findC([19: 1, 25: 1, 8: 4]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "5 \(so2.formula) + 2 \(kmno4.formula) + 2 \(w.formula) → K₂SO₄ + 2 MnSO₄ + 2 H₂SO₄", reactionType: "Redox (Permanganate + SO₂)", conditions: "Aqueous", notes: "Sulfur dioxide decolorizes purple potassium permanganate solution.", reactantCoefficients: [so2.id: 5, kmno4.id: 2, w.id: 2], products: [(s("K2SO4"), 1), (s("MnSO4"), 2), (s("H2SO4"), 2)])
            }
            if let h2s = findC([1: 2, 16: 1]), let kmno4 = findC([19: 1, 25: 1, 8: 4]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "5 \(h2s.formula) + 2 \(kmno4.formula) + 3 \(h2so4.formula) → K₂SO₄ + 2 MnSO₄ + 5 S↓ + 8 H₂O", reactionType: "Redox (Permanganate + H₂S)", conditions: "Acidic Aqueous", notes: "Acidified permanganate oxidizes hydrogen sulfide to elemental sulfur.", reactantCoefficients: [h2s.id: 5, kmno4.id: 2, h2so4.id: 3], products: [(s("K2SO4"), 1), (s("MnSO4"), 2), (s("S"), 5), (s("H2O"), 8)])
            }
            if let ki = findC([19: 1, 53: 1]), let kmno4 = findC([19: 1, 25: 1, 8: 4]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "10 \(ki.formula) + 2 \(kmno4.formula) + 8 \(h2so4.formula) → 6 K₂SO₄ + 2 MnSO₄ + 5 I₂ + 8 H₂O", reactionType: "Redox Titration (Permanganate + Iodide)", conditions: "Acidic Aqueous", notes: "Acidified permanganate oxidizes iodide to iodine.", reactantCoefficients: [ki.id: 10, kmno4.id: 2, h2so4.id: 8], products: [(s("K2SO4"), 6), (s("MnSO4"), 2), (s("I2"), 5), (s("H2O"), 8)])
            }
            if let feso4 = findC([26: 1, 16: 1, 8: 4]), let kmno4 = findC([19: 1, 25: 1, 8: 4]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "10 \(feso4.formula) + 2 \(kmno4.formula) + 8 \(h2so4.formula) → K₂SO₄ + 2 MnSO₄ + 5 Fe₂(SO₄)₃ + 8 H₂O", reactionType: "Redox Titration (Permanganate + Iron(II))", conditions: "Acidic Aqueous", notes: "Classic permanganatometric titration of iron(II) sulfate to iron(III) sulfate.", reactantCoefficients: [feso4.id: 10, kmno4.id: 2, h2so4.id: 8], products: [(s("K2SO4"), 1), (s("MnSO4"), 2), (s("Fe2(SO4)3"), 5), (s("H2O"), 8)])
            }
            if let h2c2o4 = findC([1: 2, 6: 2, 8: 4]), let kmno4 = findC([19: 1, 25: 1, 8: 4]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "5 \(h2c2o4.formula) + 2 \(kmno4.formula) + 3 \(h2so4.formula) → K₂SO₄ + 2 MnSO₄ + 10 CO₂↑ + 8 H₂O", reactionType: "Redox Titration (Permanganate + Oxalic Acid)", conditions: "Acidic Aqueous, Warm (60 °C)", notes: "Autocatalytic redox titration of oxalic acid by permanganate.", reactantCoefficients: [h2c2o4.id: 5, kmno4.id: 2, h2so4.id: 3], products: [(s("K2SO4"), 1), (s("MnSO4"), 2), (s("CO2"), 10), (s("H2O"), 8)])
            }
            if let na2so3 = findC([11: 2, 16: 1, 8: 3]), let kmno4 = findC([19: 1, 25: 1, 8: 4]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "5 \(na2so3.formula) + 2 \(kmno4.formula) + 3 \(h2so4.formula) → 5 Na₂SO₄ + K₂SO₄ + 2 MnSO₄ + 3 H₂O", reactionType: "Redox (Permanganate + Sulfite)", conditions: "Acidic Aqueous", notes: "Acidified permanganate oxidizes sulfite ions to sulfate.", reactantCoefficients: [na2so3.id: 5, kmno4.id: 2, h2so4.id: 3], products: [(s("Na2SO4"), 5), (s("K2SO4"), 1), (s("MnSO4"), 2), (s("H2O"), 3)])
            }
            if let kio3 = findC([19: 1, 53: 1, 8: 3]), let ki = findC([19: 1, 53: 1]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "\(kio3.formula) + 5 \(ki.formula) + 3 \(h2so4.formula) → 3 K₂SO₄ + 3 I₂ + 3 H₂O", reactionType: "Comproportionation (Iodate + Iodide)", conditions: "Acidic Aqueous", notes: "Iodate and iodide comproportionate in acid to liberate iodine.", reactantCoefficients: [kio3.id: 1, ki.id: 5, h2so4.id: 3], products: [(s("K2SO4"), 3), (s("I2"), 3), (s("H2O"), 3)])
            }
            if let sio2 = findC([14: 1, 8: 2]), let c = findC([6: 1]), let cl2 = findC([17: 2]) {
                return ReactionOutcome(equation: "\(sio2.formula) + 2 \(c.formula) + 2 \(cl2.formula) → SiCl₄ + 2 CO↑", reactionType: "Carbochlorination", conditions: "High Heat (~1000 °C)", notes: "Silica reacts with carbon and chlorine at high temperature to form silicon tetrachloride.", reactantCoefficients: [sio2.id: 1, c.id: 2, cl2.id: 2], products: [(s("SiCl4"), 1), (s("CO"), 2)])
            }
            if let tio2 = findC([22: 1, 8: 2]), let c = findC([6: 1]), let cl2 = findC([17: 2]) {
                return ReactionOutcome(equation: "\(tio2.formula) + 2 \(c.formula) + 2 \(cl2.formula) → TiCl₄ + 2 CO↑", reactionType: "Kroll Process (Carbochlorination)", conditions: "~900 °C", notes: "Titanium dioxide is chlorinated with carbon and chlorine to titanium tetrachloride.", reactantCoefficients: [tio2.id: 1, c.id: 2, cl2.id: 2], products: [(s("TiCl4"), 1), (s("CO"), 2)])
            }
            if let so2 = findC([16: 1, 8: 2]), let i2 = findC([53: 2]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "\(so2.formula) + \(i2.formula) + 2 \(w.formula) → H₂SO₄ + 2 HI", reactionType: "Bunsen Reaction (Redox)", conditions: "Aqueous", notes: "Sulfur dioxide reduces iodine in water to form sulfuric and hydroiodic acids.", reactantCoefficients: [so2.id: 1, i2.id: 1, w.id: 2], products: [(s("H2SO4"), 1), (s("HI"), 2)])
            }
            if let h2o2 = findC([1: 2, 8: 2]), let ki = findC([19: 1, 53: 1]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "\(h2o2.formula) + 2 \(ki.formula) + \(h2so4.formula) → K₂SO₄ + I₂ + 2 H₂O", reactionType: "Peroxide Oxidation (Redox)", conditions: "Acidic Aqueous", notes: "Acidified hydrogen peroxide oxidizes iodide to brown iodine.", reactantCoefficients: [h2o2.id: 1, ki.id: 2, h2so4.id: 1], products: [(s("K2SO4"), 1), (s("I2"), 1), (s("H2O"), 2)])
            }
            if let h2o2 = findC([1: 2, 8: 2]), let feso4 = findC([26: 1, 16: 1, 8: 4]), let h2so4 = findC([1: 2, 16: 1, 8: 4]) {
                return ReactionOutcome(equation: "\(h2o2.formula) + 2 \(feso4.formula) + \(h2so4.formula) → Fe₂(SO₄)₃ + 2 H₂O", reactionType: "Fenton / Iron(II) Oxidation", conditions: "Acidic Aqueous", notes: "Hydrogen peroxide oxidizes iron(II) sulfate to iron(III) sulfate in acid.", reactantCoefficients: [h2o2.id: 1, feso4.id: 2, h2so4.id: 1], products: [(s("Fe2(SO4)3"), 1), (s("H2O"), 2)])
            }
            if let naclo = findC([11: 1, 17: 1, 8: 1]), let co2 = findC([6: 1, 8: 2]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "\(naclo.formula) + \(co2.formula) + \(w.formula) → NaHCO₃ + HClO", reactionType: "Weak Acid Displacement", conditions: "Aqueous", notes: "Carbonic acid displaces hypochlorous acid from sodium hypochlorite, activating bleach.", reactantCoefficients: [naclo.id: 1, co2.id: 1, w.id: 1], products: [(s("NaHCO3"), 1), (s("HClO"), 1)])
            }
            if let caclo2 = findC([20: 1, 17: 2, 8: 2]), let co2 = findC([6: 1, 8: 2]), let w = findC([1: 2, 8: 1]) {
                return ReactionOutcome(equation: "\(caclo2.formula) + \(co2.formula) + \(w.formula) → CaCO₃↓ + 2 HClO", reactionType: "Bleaching Powder Activation", conditions: "Moist Air / Aqueous", notes: "Atmospheric CO₂ reacts with bleaching powder to release hypochlorous acid.", reactantCoefficients: [caclo2.id: 1, co2.id: 1, w.id: 1], products: [(s("CaCO3"), 1), (s("HClO"), 2)])
            }
        }

        // General Double Displacement (Metathesis): C1A1 + C2A2 -> C1A2 + C2A1
        if reactants.count == 2, let metathesisOutcome = tryDoubleDisplacement(reactants[0], reactants[1]) {
            return metathesisOutcome
        }

        // General Metal + Water: M + H2O -> M(OH)v + H2↑
        if reactants.count == 2, let waterOutcome = tryMetalWater(reactants[0], reactants[1]) {
            return waterOutcome
        }

        // General Metal + Acid: M + H_a A -> M_x A_y + H2↑
        if reactants.count == 2, let acidOutcome = tryMetalAcidReplacement(reactants[0], reactants[1]) {
            return acidOutcome
        }

        // General Halogen Displacement: X2 + M Y_v -> M X_v + Y2
        if reactants.count == 2, let halogenOutcome = tryHalogenDisplacement(reactants[0], reactants[1]) {
            return halogenOutcome
        }

        // General Metal + Salt Single Displacement: M1 + M2A -> M1A + M2
        if reactants.count == 2, let metalSaltOutcome = tryMetalSaltReplacement(reactants[0], reactants[1]) {
            return metalSaltOutcome
        }

        // General Oxide Reduction by Active Metal: M + E_a O_b -> M_x O_y + E
        if reactants.count == 2, let oxideOutcome = tryOxideReduction(reactants[0], reactants[1]) {
            return oxideOutcome
        }

        // Synthesize binary compound only when 2 elements are reactive (no noble gases, at least one reactive nonmetal)
        if reactants.count == 2 {
            let r1 = reactants[0]
            let r2 = reactants[1]
            let reactiveNonmetals: Set<Int> = [1, 6, 7, 8, 9, 15, 16, 17, 35, 53]
            let nobleMetals: Set<Int> = [44, 45, 46, 47, 76, 77, 78, 79, 80]
            if r1.elementCounts.count == 1 && r2.elementCounts.count == 1,
               let (z1, c1) = r1.elementCounts.first,
               let (z2, c2) = r2.elementCounts.first,
               z1 != z2,
               !((z1 == 8 && nobleMetals.contains(z2)) || (z2 == 8 && nobleMetals.contains(z1))),
               let v1 = ElementData.all.first(where: { $0.atomicNumber == z1 })?.typicalValence, v1 > 0,
               let v2 = ElementData.all.first(where: { $0.atomicNumber == z2 })?.typicalValence, v2 > 0,
               (reactiveNonmetals.contains(z1) || reactiveNonmetals.contains(z2)) {
                let g = gcd(v1, v2)
                let sub1 = v2 / g
                let sub2 = v1 / g
                let prodCounts: [Int: Int] = [z1: sub1, z2: sub2]
                let prodFormula = ChemicalSpeciesCatalog.formatFormula(from: prodCounts)
                let prodSpecies = ChemicalSpeciesCatalog.all.first(where: { $0.elementCounts == prodCounts }) ?? ChemicalSpecies(
                    id: "synth_\(prodFormula)",
                    formula: prodFormula,
                    name: prodFormula,
                    chineseName: prodFormula,
                    aliases: [],
                    elementCounts: prodCounts
                )

                // Balance: a*(c1) = k*sub1, b*(c2) = k*sub2 -> choose smallest integer k
                let l1 = lcm(c1, sub1) / c1
                let k1 = (l1 * c1) / sub1
                let l2 = lcm(c2, sub2) / c2
                let k2 = (l2 * c2) / sub2
                let k = lcm(k1, k2)
                let aCoeff = (k * sub1) / c1
                let bCoeff = (k * sub2) / c2
                let lhs1 = aCoeff > 1 ? "\(aCoeff) \(r1.formula)" : r1.formula
                let lhs2 = bCoeff > 1 ? "\(bCoeff) \(r2.formula)" : r2.formula
                let rhs = k > 1 ? "\(k) \(prodSpecies.formula)" : prodSpecies.formula

                return ReactionOutcome(
                    equation: "\(lhs1) + \(lhs2) → \(rhs)",
                    reactionType: "Direct Binary Synthesis",
                    conditions: "Heat / Catalyst",
                    notes: "Stoichiometric combination based on typical valences (\(v1) and \(v2)).",
                    reactantCoefficients: [r1.id: aCoeff, r2.id: bCoeff],
                    products: [(prodSpecies, k)]
                )
            }
        }

        // Unreactive / incompatible combination: report No Reaction instead of fabricating a product
        let lhs = reactants.map { $0.formula }.joined(separator: " + ")
        return ReactionOutcome(
            equation: "\(lhs) → No Reaction",
            reactionType: "No Reaction",
            conditions: "Unreactive Under Standard Conditions",
            notes: "No chemical reaction occurs between these substances under standard conditions.",
            reactantCoefficients: Dictionary(uniqueKeysWithValues: reactants.map { ($0.id, 1) }),
            products: []
        )
    }

    // MARK: - General Fischer Esterification Solver

    private static func tryEsterification(_ r1: ChemicalSpecies, _ r2: ChemicalSpecies) -> ReactionOutcome? {
        func isCarboxylicAcid(_ sp: ChemicalSpecies) -> Int? {
            let c = sp.elementCounts[6] ?? 0
            let h = sp.elementCounts[1] ?? 0
            let o = sp.elementCounts[8] ?? 0
            let onlyCHO = sp.elementCounts.keys.allSatisfy { $0 == 6 || $0 == 1 || $0 == 8 }
            guard onlyCHO, c >= 1, o == 2, h == 2 * c else { return nil }
            let lowerName = sp.name.lowercased()
            let lowerID = sp.id.lowercased()
            if lowerName.contains("acid") || lowerID.contains("cooh") || sp.aliases.contains(where: { $0.contains("acid") || $0.contains("cooh") }) {
                return c
            }
            return nil
        }

        func isAlcohol(_ sp: ChemicalSpecies) -> Int? {
            let c = sp.elementCounts[6] ?? 0
            let h = sp.elementCounts[1] ?? 0
            let o = sp.elementCounts[8] ?? 0
            let onlyCHO = sp.elementCounts.keys.allSatisfy { $0 == 6 || $0 == 1 || $0 == 8 }
            guard onlyCHO, c >= 1, o == 1, h == 2 * c + 2 else { return nil }
            let lowerName = sp.name.lowercased()
            let lowerID = sp.id.lowercased()
            if lowerName.hasSuffix("ol") || lowerName.contains("alcohol") || lowerID.contains("oh") || sp.aliases.contains(where: { $0.hasSuffix("ol") || $0.contains("oh") }) {
                return c
            }
            return nil
        }

        let acid: ChemicalSpecies
        let alcohol: ChemicalSpecies
        let acidC: Int
        let alcC: Int
        if let ac = isCarboxylicAcid(r1), let al = isAlcohol(r2) {
            acid = r1; alcohol = r2; acidC = ac; alcC = al
        } else if let ac = isCarboxylicAcid(r2), let al = isAlcohol(r1) {
            acid = r2; alcohol = r1; acidC = ac; alcC = al
        } else {
            return nil
        }

        let esterC = acidC + alcC
        let esterH = 2 * esterC
        let esterCounts: [Int: Int] = [6: esterC, 1: esterH, 8: 2]

        let alkylNames = ["", "Methyl", "Ethyl", "Propyl", "Butyl", "Pentyl", "Hexyl"]
        let alkanoateNames = ["", "Formate", "Acetate", "Propanoate", "Butanoate", "Pentanoate", "Hexanoate"]
        let alkyl = alcC < alkylNames.count ? alkylNames[alcC] : "C\(alcC)H\(2 * alcC + 1)"
        let alkanoate = acidC < alkanoateNames.count ? alkanoateNames[acidC] : "C\(acidC)-oate"
        let esterName = "\(alkyl) \(alkanoate)"

        let subDigits: [Character: Character] = [
            "0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄",
            "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉"
        ]
        func sub(_ n: Int) -> String {
            n == 1 ? "" : String(String(n).map { subDigits[$0] ?? $0 })
        }
        let acidPrefix = acidC == 1 ? "H" : (acidC == 2 ? "CH₃" : "C\(sub(acidC - 1))H\(sub(2 * acidC - 1))")
        let alcSuffix = alcC == 1 ? "CH₃" : "C\(sub(alcC))H\(sub(2 * alcC + 1))"
        let esterFormula = "\(acidPrefix)COO\(alcSuffix)"

        let esterSpecies = ChemicalSpecies(
            id: "ester_\(acidC)_\(alcC)",
            formula: esterFormula,
            name: esterName,
            chineseName: esterName,
            aliases: [],
            elementCounts: esterCounts,
            customBonds: { _ in
                // Build explicit R-C(=O)-O-R' ester graph!
                var atoms: [Int] = []
                var bonds: [(Int, Int, BondOrder)] = []
                // 1. Acid alkyl chain (acidC - 1 carbons)
                for i in 0..<(acidC - 1) {
                    atoms.append(6)
                    if i > 0 { bonds.append((i - 1, i, .single)) }
                }
                // 2. Carbonyl C, =O, -O-
                let cCarb = atoms.count; atoms.append(6)
                if acidC > 1 { bonds.append((acidC - 2, cCarb, .single)) }
                let oDbl = atoms.count; atoms.append(8)
                bonds.append((cCarb, oDbl, .double))
                let oBridge = atoms.count; atoms.append(8)
                bonds.append((cCarb, oBridge, .single))

                // 3. Alcohol alkyl chain (alcC carbons)
                var alcIndices: [Int] = []
                for i in 0..<alcC {
                    let idx = atoms.count; atoms.append(6)
                    alcIndices.append(idx)
                    if i == 0 {
                        bonds.append((oBridge, idx, .single))
                    } else {
                        bonds.append((alcIndices[i - 1], idx, .single))
                    }
                }

                // 4. Fill remaining valences with H
                func attachH(_ cIdx: Int, count: Int) {
                    for _ in 0..<count {
                        let hIdx = atoms.count; atoms.append(1)
                        bonds.append((cIdx, hIdx, .single))
                    }
                }
                if acidC == 1 {
                    attachH(cCarb, count: 1) // Formate H-C(=O)-O-R
                } else {
                    for i in 0..<(acidC - 1) {
                        attachH(i, count: i == 0 ? 3 : 2)
                    }
                }
                for (i, cIdx) in alcIndices.enumerated() {
                    if alcC == 1 {
                        attachH(cIdx, count: 3)
                    } else {
                        attachH(cIdx, count: i == alcIndices.count - 1 ? 3 : 2)
                    }
                }
                return (atoms, bonds)
            }
        )

        return ReactionOutcome(
            equation: "\(acid.formula) + \(alcohol.formula) ⇌ \(esterSpecies.formula) + H₂O",
            reactionType: "Fischer Esterification",
            conditions: "Conc. H₂SO₄ Catalyst, Heat (Δ)",
            notes: "\(acid.name) and \(alcohol.name) condense to form \(esterName) and water.",
            reactantCoefficients: [acid.id: 1, alcohol.id: 1],
            products: [(esterSpecies, 1), (s("H2O"), 1)]
        )
    }

    // MARK: - General Double Displacement (Metathesis) Solver

    private struct IonPart {
        let key: String
        let formula: String
        let name: String
        let charge: Int
        let elementCounts: [Int: Int]
    }

    private static func decomposeIonic(_ sp: ChemicalSpecies) -> (cation: IonPart, catCount: Int, anion: IonPart, anCount: Int)? {
        let cations: [IonPart] = [
            IonPart(key: "NH4", formula: "NH₄", name: "Ammonium", charge: 1, elementCounts: [7: 1, 1: 4]),
            IonPart(key: "H", formula: "H", name: "Hydrogen", charge: 1, elementCounts: [1: 1]),
            IonPart(key: "Li", formula: "Li", name: "Lithium", charge: 1, elementCounts: [3: 1]),
            IonPart(key: "Na", formula: "Na", name: "Sodium", charge: 1, elementCounts: [11: 1]),
            IonPart(key: "K", formula: "K", name: "Potassium", charge: 1, elementCounts: [19: 1]),
            IonPart(key: "Rb", formula: "Rb", name: "Rubidium", charge: 1, elementCounts: [37: 1]),
            IonPart(key: "Cs", formula: "Cs", name: "Cesium", charge: 1, elementCounts: [55: 1]),
            IonPart(key: "Ag", formula: "Ag", name: "Silver", charge: 1, elementCounts: [47: 1]),
            IonPart(key: "Be", formula: "Be", name: "Beryllium", charge: 2, elementCounts: [4: 1]),
            IonPart(key: "Mg", formula: "Mg", name: "Magnesium", charge: 2, elementCounts: [12: 1]),
            IonPart(key: "Ca", formula: "Ca", name: "Calcium", charge: 2, elementCounts: [20: 1]),
            IonPart(key: "Sr", formula: "Sr", name: "Strontium", charge: 2, elementCounts: [38: 1]),
            IonPart(key: "Ba", formula: "Ba", name: "Barium", charge: 2, elementCounts: [56: 1]),
            IonPart(key: "Mn", formula: "Mn", name: "Manganese(II)", charge: 2, elementCounts: [25: 1]),
            IonPart(key: "Zn", formula: "Zn", name: "Zinc", charge: 2, elementCounts: [30: 1]),
            IonPart(key: "Co", formula: "Co", name: "Cobalt(II)", charge: 2, elementCounts: [27: 1]),
            IonPart(key: "Ni", formula: "Ni", name: "Nickel(II)", charge: 2, elementCounts: [28: 1]),
            IonPart(key: "Sn", formula: "Sn", name: "Tin(II)", charge: 2, elementCounts: [50: 1]),
            IonPart(key: "Cu", formula: "Cu", name: "Copper(II)", charge: 2, elementCounts: [29: 1]),
            IonPart(key: "Pb", formula: "Pb", name: "Lead(II)", charge: 2, elementCounts: [82: 1]),
            IonPart(key: "Fe", formula: "Fe", name: "Iron", charge: 2, elementCounts: [26: 1]),
            IonPart(key: "Cr", formula: "Cr", name: "Chromium(III)", charge: 3, elementCounts: [24: 1]),
            IonPart(key: "Al", formula: "Al", name: "Aluminum", charge: 3, elementCounts: [13: 1])
        ]
        let anions: [IonPart] = [
            IonPart(key: "CH3COO", formula: "CH₃COO", name: "Acetate", charge: 1, elementCounts: [6: 2, 1: 3, 8: 2]),
            IonPart(key: "HCO3", formula: "HCO₃", name: "Bicarbonate", charge: 1, elementCounts: [1: 1, 6: 1, 8: 3]),
            IonPart(key: "OH", formula: "OH", name: "Hydroxide", charge: 1, elementCounts: [8: 1, 1: 1]),
            IonPart(key: "NO3", formula: "NO₃", name: "Nitrate", charge: 1, elementCounts: [7: 1, 8: 3]),
            IonPart(key: "SO4", formula: "SO₄", name: "Sulfate", charge: 2, elementCounts: [16: 1, 8: 4]),
            IonPart(key: "CO3", formula: "CO₃", name: "Carbonate", charge: 2, elementCounts: [6: 1, 8: 3]),
            IonPart(key: "PO4", formula: "PO₄", name: "Phosphate", charge: 3, elementCounts: [15: 1, 8: 4]),
            IonPart(key: "Cl", formula: "Cl", name: "Chloride", charge: 1, elementCounts: [17: 1]),
            IonPart(key: "Br", formula: "Br", name: "Bromide", charge: 1, elementCounts: [35: 1]),
            IonPart(key: "I", formula: "I", name: "Iodide", charge: 1, elementCounts: [53: 1]),
            IonPart(key: "F", formula: "F", name: "Fluoride", charge: 1, elementCounts: [9: 1]),
            IonPart(key: "S", formula: "S", name: "Sulfide", charge: 2, elementCounts: [16: 1])
        ]

        // Special case: Fe3+ if FeCl3 / Fe(OH)3 / Fe(NO3)3
        for cat in cations {
            for an in anions {
                let catOx = (cat.key == "Fe" && (sp.elementCounts[17] == 3 || sp.elementCounts[8] == 3 || sp.elementCounts[8] == 9)) ? 3 : cat.charge
                let g = gcd(catOx, an.charge)
                let cCount = an.charge / g
                let aCount = catOx / g
                var expected: [Int: Int] = [:]
                for (z, cnt) in cat.elementCounts { expected[z, default: 0] += cnt * cCount }
                for (z, cnt) in an.elementCounts { expected[z, default: 0] += cnt * aCount }
                if expected == sp.elementCounts {
                    let resolvedCat = catOx == 3 && cat.key == "Fe"
                        ? IonPart(key: "Fe3", formula: "Fe", name: "Iron(III)", charge: 3, elementCounts: [26: 1])
                        : cat
                    return (resolvedCat, cCount, an, aCount)
                }
            }
        }
        return nil
    }

    private static func makeIonicSpecies(cation: IonPart, anion: IonPart) -> (species: ChemicalSpecies, isPrecipitate: Bool) {
        let g = gcd(cation.charge, anion.charge)
        let cCount = anion.charge / g
        let aCount = cation.charge / g
        var counts: [Int: Int] = [:]
        for (z, cnt) in cation.elementCounts { counts[z, default: 0] += cnt * cCount }
        for (z, cnt) in anion.elementCounts { counts[z, default: 0] += cnt * aCount }

        if let existing = (ChemicalSpeciesCatalog.all + ChemicalSpeciesCatalog.extendedHidden).first(where: { $0.elementCounts == counts }) {
            let precip = isInsolubleSalt(catKey: cation.key, anKey: anion.key)
            return (existing, precip)
        }

        let subDigits: [Character: Character] = [
            "0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄",
            "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉"
        ]
        func sub(_ n: Int) -> String { n == 1 ? "" : String(String(n).map { subDigits[$0] ?? $0 }) }
        let catNeedsParen = cation.elementCounts.count > 1 && cCount > 1
        let anNeedsParen = anion.elementCounts.count > 1 && aCount > 1
        let catStr = catNeedsParen ? "(\(cation.formula))\(sub(cCount))" : "\(cation.formula)\(sub(cCount))"
        let anStr = anNeedsParen ? "(\(anion.formula))\(sub(aCount))" : "\(anion.formula)\(sub(aCount))"
        let formula = (cation.key == "H" && anion.key == "CH3COO") ? "CH₃COOH" : "\(catStr)\(anStr)"
        let name = (cation.key == "H" && anion.key == "OH") ? "Water" : "\(cation.name) \(anion.name)"

        let sp = ChemicalSpecies(
            id: "ionic_\(cation.key)_\(anion.key)",
            formula: formula,
            name: name,
            chineseName: name,
            aliases: [],
            elementCounts: counts,
            customBonds: { _ in
                // Build explicit polyatomic ion connectivity so 3D structure is always chemically valid!
                var atoms: [Int] = []
                var bonds: [(Int, Int, BondOrder)] = []
                var catCenters: [Int] = []
                for _ in 0..<cCount {
                    if cation.key == "NH4" {
                        let n = atoms.count; atoms.append(7)
                        for _ in 0..<4 { let h = atoms.count; atoms.append(1); bonds.append((n, h, .single)) }
                        catCenters.append(n)
                    } else if let z = cation.elementCounts.keys.first {
                        let m = atoms.count; atoms.append(z)
                        catCenters.append(m)
                    }
                }
                for idx in 0..<aCount {
                    let catTarget = catCenters[idx % catCenters.count]
                    switch anion.key {
                    case "OH":
                        let o = atoms.count; atoms.append(8)
                        let h = atoms.count; atoms.append(1)
                        bonds.append((catTarget, o, .single))
                        bonds.append((o, h, .single))
                    case "NO3":
                        let n = atoms.count; atoms.append(7)
                        let o1 = atoms.count; atoms.append(8)
                        let o2 = atoms.count; atoms.append(8)
                        let o3 = atoms.count; atoms.append(8)
                        bonds.append((n, o1, .double)); bonds.append((n, o2, .single)); bonds.append((n, o3, .single))
                        bonds.append((o3, catTarget, .single))
                    case "CO3":
                        let c = atoms.count; atoms.append(6)
                        let o1 = atoms.count; atoms.append(8)
                        let o2 = atoms.count; atoms.append(8)
                        let o3 = atoms.count; atoms.append(8)
                        bonds.append((c, o1, .double)); bonds.append((c, o2, .single)); bonds.append((c, o3, .single))
                        bonds.append((o2, catTarget, .single))
                        if catCenters.count > 1 { bonds.append((o3, catCenters[1], .single)) }
                    case "SO4":
                        let s = atoms.count; atoms.append(16)
                        let o1 = atoms.count; atoms.append(8)
                        let o2 = atoms.count; atoms.append(8)
                        let o3 = atoms.count; atoms.append(8)
                        let o4 = atoms.count; atoms.append(8)
                        bonds.append((s, o1, .double)); bonds.append((s, o2, .double))
                        bonds.append((s, o3, .single)); bonds.append((s, o4, .single))
                        bonds.append((o3, catTarget, .single))
                        if catCenters.count > 1 { bonds.append((o4, catCenters[1], .single)) }
                    case "PO4":
                        let p = atoms.count; atoms.append(15)
                        let o1 = atoms.count; atoms.append(8)
                        let o2 = atoms.count; atoms.append(8)
                        let o3 = atoms.count; atoms.append(8)
                        let o4 = atoms.count; atoms.append(8)
                        bonds.append((p, o1, .double)); bonds.append((p, o2, .single))
                        bonds.append((p, o3, .single)); bonds.append((p, o4, .single))
                        bonds.append((o2, catTarget, .single))
                    default:
                        if let z = anion.elementCounts.keys.first {
                            let a = atoms.count; atoms.append(z)
                            bonds.append((catTarget, a, .single))
                        }
                    }
                }
                return (atoms, bonds)
            }
        )
        return (sp, isInsolubleSalt(catKey: cation.key, anKey: anion.key))
    }

    private static func isInsolubleSalt(catKey: String, anKey: String) -> Bool {
        let alk = ["Li", "Na", "K", "Rb", "Cs", "Fr", "NH4", "H"]
        if anKey == "OH" && !(alk + ["Ba", "Sr", "Ca", "Ra"]).contains(catKey) { return true }
        if anKey == "CO3" && !alk.contains(catKey) { return true }
        if anKey == "PO4" && !alk.contains(catKey) { return true }
        if anKey == "S" && !(alk + ["Ca", "Sr", "Ba", "Mg"]).contains(catKey) { return true }
        if ["Cl", "Br", "I"].contains(anKey) && ["Ag", "Pb", "Hg"].contains(catKey) { return true }
        if anKey == "SO4" && ["Ba", "Sr", "Ra", "Pb", "Ca", "Ag"].contains(catKey) { return true }
        return false
    }

    private static func tryDoubleDisplacement(_ r1: ChemicalSpecies, _ r2: ChemicalSpecies) -> ReactionOutcome? {
        let waterCounts: [Int: Int] = [1: 2, 8: 1]
        guard r1.elementCounts != waterCounts && r2.elementCounts != waterCounts else { return nil }
        guard let d1 = decomposeIonic(r1), let d2 = decomposeIonic(r2) else { return nil }
        guard d1.cation.key != d2.cation.key, d1.anion.key != d2.anion.key else { return nil }

        let (p1Base, p1Precip) = makeIonicSpecies(cation: d1.cation, anion: d2.anion)
        let (p2Base, p2Precip) = makeIonicSpecies(cation: d2.cation, anion: d1.anion)

        // Balance charges: total positive charge exchanged = lcm of total cation charge of r1 and r2
        let q1 = d1.catCount * d1.cation.charge
        let q2 = d2.catCount * d2.cation.charge
        let totalCharge = lcm(q1, q2)
        var c1 = totalCharge / q1
        var c2 = totalCharge / q2

        let p1ChargeUnit = (d1.cation.charge * d2.anion.charge) / gcd(d1.cation.charge, d2.anion.charge)
        let p2ChargeUnit = (d2.cation.charge * d1.anion.charge) / gcd(d2.cation.charge, d1.anion.charge)
        var k1 = totalCharge / p1ChargeUnit
        var k2 = totalCharge / p2ChargeUnit

        let gAll = gcd(gcd(c1, c2), gcd(k1, k2))
        c1 /= gAll; c2 /= gAll; k1 /= gAll; k2 /= gAll

        var productList: [(species: ChemicalSpecies, coefficient: Int, suffix: String)] = []
        func expandProduct(_ sp: ChemicalSpecies, _ coeff: Int, _ isPrecip: Bool, _ catKey: String, _ anKey: String) {
            if catKey == "H" && anKey == "CO3" {
                productList.append((s("H2O"), coeff, ""))
                productList.append((s("CO2"), coeff, "↑"))
            } else if catKey == "H" && anKey == "HCO3" {
                productList.append((s("H2O"), coeff, ""))
                productList.append((s("CO2"), coeff, "↑"))
            } else if catKey == "NH4" && anKey == "OH" {
                productList.append((s("NH3"), coeff, "↑"))
                productList.append((s("H2O"), coeff, ""))
            } else if catKey == "H" && anKey == "S" {
                productList.append((s("H2S"), coeff, "↑"))
            } else {
                productList.append((sp, coeff, isPrecip ? "↓" : ""))
            }
        }

        expandProduct(p1Base, k1, p1Precip, d1.cation.key, d2.anion.key)
        expandProduct(p2Base, k2, p2Precip, d2.cation.key, d1.anion.key)

        let lhs1 = c1 > 1 ? "\(c1) \(r1.formula)" : r1.formula
        let lhs2 = c2 > 1 ? "\(c2) \(r2.formula)" : r2.formula
        let rhs = productList.map { item in
            let prefix = item.coefficient > 1 ? "\(item.coefficient) " : ""
            return "\(prefix)\(item.species.formula)\(item.suffix)"
        }.joined(separator: " + ")

        let isNeutralization = (d1.cation.key == "H" && d2.anion.key == "OH") || (d2.cation.key == "H" && d1.anion.key == "OH")
        let weakAnions: Set<String> = ["CH3COO", "F", "PO4", "SO3"]
        let formsWeak = (d1.cation.key == "H" && weakAnions.contains(d2.anion.key)) || (d2.cation.key == "H" && weakAnions.contains(d1.anion.key))
        let hasGas = productList.contains(where: { $0.suffix == "↑" })
        let hasPrecip = productList.contains(where: { $0.suffix == "↓" })
        guard isNeutralization || formsWeak || hasGas || hasPrecip else { return nil }
        let rType = isNeutralization
            ? "Acid–Base Neutralization"
            : (hasPrecip ? "Double Displacement / Precipitation" : (hasGas ? "Double Displacement / Gas Evolution" : "Double Displacement"))

        return ReactionOutcome(
            equation: "\(lhs1) + \(lhs2) → \(rhs)",
            reactionType: rType,
            conditions: "Aqueous, Room Temp",
            notes: "Ion-exchange reaction swapping \(d1.cation.name) and \(d2.cation.name) partners.",
            reactantCoefficients: [r1.id: c1, r2.id: c2],
            products: productList.map { ($0.species, $0.coefficient) }
        )
    }

    // MARK: - General Single-Displacement & Redox Solvers

    private static let metalActivityRank: [Int: (ion: IonPart, rank: Double)] = [
        87: (IonPart(key: "Fr", formula: "Fr", name: "Francium", charge: 1, elementCounts: [87: 1]), 14),
        55: (IonPart(key: "Cs", formula: "Cs", name: "Cesium", charge: 1, elementCounts: [55: 1]), 13),
        37: (IonPart(key: "Rb", formula: "Rb", name: "Rubidium", charge: 1, elementCounts: [37: 1]), 12),
        19: (IonPart(key: "K", formula: "K", name: "Potassium", charge: 1, elementCounts: [19: 1]), 11),
        11: (IonPart(key: "Na", formula: "Na", name: "Sodium", charge: 1, elementCounts: [11: 1]), 10),
        3:  (IonPart(key: "Li", formula: "Li", name: "Lithium", charge: 1, elementCounts: [3: 1]), 9),
        88: (IonPart(key: "Ra", formula: "Ra", name: "Radium", charge: 2, elementCounts: [88: 1]), 8.5),
        56: (IonPart(key: "Ba", formula: "Ba", name: "Barium", charge: 2, elementCounts: [56: 1]), 8),
        38: (IonPart(key: "Sr", formula: "Sr", name: "Strontium", charge: 2, elementCounts: [38: 1]), 8),
        20: (IonPart(key: "Ca", formula: "Ca", name: "Calcium", charge: 2, elementCounts: [20: 1]), 8),
        12: (IonPart(key: "Mg", formula: "Mg", name: "Magnesium", charge: 2, elementCounts: [12: 1]), 7),
        4:  (IonPart(key: "Be", formula: "Be", name: "Beryllium", charge: 2, elementCounts: [4: 1]), 6.5),
        13: (IonPart(key: "Al", formula: "Al", name: "Aluminum", charge: 3, elementCounts: [13: 1]), 6),
        25: (IonPart(key: "Mn", formula: "Mn", name: "Manganese(II)", charge: 2, elementCounts: [25: 1]), 5.5),
        30: (IonPart(key: "Zn", formula: "Zn", name: "Zinc", charge: 2, elementCounts: [30: 1]), 5),
        24: (IonPart(key: "Cr", formula: "Cr", name: "Chromium(III)", charge: 3, elementCounts: [24: 1]), 4.5),
        26: (IonPart(key: "Fe", formula: "Fe", name: "Iron(II)", charge: 2, elementCounts: [26: 1]), 4),
        27: (IonPart(key: "Co", formula: "Co", name: "Cobalt(II)", charge: 2, elementCounts: [27: 1]), 3.6),
        28: (IonPart(key: "Ni", formula: "Ni", name: "Nickel(II)", charge: 2, elementCounts: [28: 1]), 3.4),
        50: (IonPart(key: "Sn", formula: "Sn", name: "Tin(II)", charge: 2, elementCounts: [50: 1]), 3.2),
        82: (IonPart(key: "Pb", formula: "Pb", name: "Lead(II)", charge: 2, elementCounts: [82: 1]), 3),
        29: (IonPart(key: "Cu", formula: "Cu", name: "Copper(II)", charge: 2, elementCounts: [29: 1]), 1),
        80: (IonPart(key: "Hg", formula: "Hg", name: "Mercury(II)", charge: 2, elementCounts: [80: 1]), 0.5),
        47: (IonPart(key: "Ag", formula: "Ag", name: "Silver", charge: 1, elementCounts: [47: 1]), 0),
        78: (IonPart(key: "Pt", formula: "Pt", name: "Platinum(II)", charge: 2, elementCounts: [78: 1]), -1),
        79: (IonPart(key: "Au", formula: "Au", name: "Gold(III)", charge: 3, elementCounts: [79: 1]), -2)
    ]

    private static func rankForIonKey(_ key: String) -> Double? {
        switch key {
        case "Fr": return 14
        case "Cs": return 13
        case "Rb": return 12
        case "K": return 11
        case "Na": return 10
        case "Li": return 9
        case "Ra": return 8.5
        case "Ba", "Sr", "Ca": return 8
        case "Mg": return 7
        case "Be": return 6.5
        case "Al": return 6
        case "Mn": return 5.5
        case "Zn": return 5
        case "Cr": return 4.5
        case "Fe": return 4
        case "Co": return 3.6
        case "Ni": return 3.4
        case "Sn": return 3.2
        case "Pb": return 3
        case "H": return 2
        case "Cu": return 1
        case "Hg": return 0.5
        case "Ag": return 0
        case "Pt": return -1
        case "Au": return -2
        default: return nil
        }
    }

    private static func singleElementSpecies(atomicNumber z: Int) -> ChemicalSpecies {
        let counts: [Int: Int] = [z: 1]
        if let existing = (ChemicalSpeciesCatalog.all + ChemicalSpeciesCatalog.extendedHidden).first(where: { $0.elementCounts == counts }) {
            return existing
        }
        let el = ElementData.all.first { $0.atomicNumber == z }
        let sym = el?.symbol ?? "X\(z)"
        let name = el?.name ?? sym
        return ChemicalSpecies(id: "elem_\(sym)", formula: sym, name: name, chineseName: name, aliases: [], elementCounts: counts)
    }

    private static func tryMetalWater(_ r1: ChemicalSpecies, _ r2: ChemicalSpecies) -> ReactionOutcome? {
        let waterCounts: [Int: Int] = [1: 2, 8: 1]
        let metal: ChemicalSpecies
        let water: ChemicalSpecies
        if r1.elementCounts == waterCounts && r2.elementCounts.count == 1 {
            water = r1; metal = r2
        } else if r2.elementCounts == waterCounts && r1.elementCounts.count == 1 {
            water = r2; metal = r1
        } else {
            return nil
        }
        guard let (z, cnt) = metal.elementCounts.first, cnt == 1,
              let entry = metalActivityRank[z], entry.rank >= 8 else { return nil }

        let v = entry.ion.charge
        let ohIon = IonPart(key: "OH", formula: "OH", name: "Hydroxide", charge: 1, elementCounts: [8: 1, 1: 1])
        let (hydroxide, _) = makeIonicSpecies(cation: entry.ion, anion: ohIon)

        var mCoeff = 2
        var wCoeff = 2 * v
        var hydCoeff = 2
        var h2Coeff = v
        let g = gcd(gcd(mCoeff, wCoeff), gcd(hydCoeff, h2Coeff))
        mCoeff /= g; wCoeff /= g; hydCoeff /= g; h2Coeff /= g

        let mStr = mCoeff > 1 ? "\(mCoeff) \(metal.formula)" : metal.formula
        let wStr = wCoeff > 1 ? "\(wCoeff) H₂O" : "H₂O"
        let hydStr = hydCoeff > 1 ? "\(hydCoeff) \(hydroxide.formula)" : hydroxide.formula
        let h2Str = h2Coeff > 1 ? "\(h2Coeff) H₂↑" : "H₂↑"

        return ReactionOutcome(
            equation: "\(mStr) + \(wStr) → \(hydStr) + \(h2Str)",
            reactionType: "Single Displacement (Metal + Water)",
            conditions: "Room Temp (Exothermic)",
            notes: "\(metal.name) reacts vigorously with water to form \(hydroxide.name.lowercased()) and hydrogen gas.",
            reactantCoefficients: [metal.id: mCoeff, water.id: wCoeff],
            products: [(hydroxide, hydCoeff), (s("H2"), h2Coeff)]
        )
    }

    private static func tryMetalAcidReplacement(_ r1: ChemicalSpecies, _ r2: ChemicalSpecies) -> ReactionOutcome? {
        func match(_ m: ChemicalSpecies, _ acid: ChemicalSpecies) -> ReactionOutcome? {
            guard m.elementCounts.count == 1, let (z, cnt) = m.elementCounts.first, cnt == 1,
                  let entry = metalActivityRank[z], entry.rank > 2,
                  let d = decomposeIonic(acid), d.cation.key == "H", d.anion.key != "OH", d.anion.key != "NO3" else {
                return nil
            }
            let vM = entry.ion.charge
            let vA = d.anion.charge
            let gVal = gcd(vM, vA)
            let x = vA / gVal
            let y = vM / gVal

            var saltCoeff = (y * vA) % 2 == 0 ? 1 : 2
            var mCoeff = saltCoeff * x
            var acidCoeff = saltCoeff * y
            var h2Coeff = (saltCoeff * y * vA) / 2
            let gAll = gcd(gcd(mCoeff, acidCoeff), gcd(saltCoeff, h2Coeff))
            mCoeff /= gAll; acidCoeff /= gAll; saltCoeff /= gAll; h2Coeff /= gAll

            let (salt, isPrecip) = makeIonicSpecies(cation: entry.ion, anion: d.anion)
            let mStr = mCoeff > 1 ? "\(mCoeff) \(m.formula)" : m.formula
            let aStr = acidCoeff > 1 ? "\(acidCoeff) \(acid.formula)" : acid.formula
            let sStr = (saltCoeff > 1 ? "\(saltCoeff) \(salt.formula)" : salt.formula) + (isPrecip ? "↓" : "")
            let hStr = h2Coeff > 1 ? "\(h2Coeff) H₂↑" : "H₂↑"

            return ReactionOutcome(
                equation: "\(mStr) + \(aStr) → \(sStr) + \(hStr)",
                reactionType: "Single Displacement (Metal + Acid)",
                conditions: "Aqueous",
                notes: "\(m.name) is above hydrogen in the activity series and displaces H₂ from \(acid.name.lowercased()).",
                reactantCoefficients: [m.id: mCoeff, acid.id: acidCoeff],
                products: [(salt, saltCoeff), (s("H2"), h2Coeff)]
            )
        }
        return match(r1, r2) ?? match(r2, r1)
    }

    private static func tryHalogenDisplacement(_ r1: ChemicalSpecies, _ r2: ChemicalSpecies) -> ReactionOutcome? {
        let halogenInfo: [Int: (ion: IonPart, rank: Int)] = [
            9:  (IonPart(key: "F", formula: "F", name: "Fluoride", charge: 1, elementCounts: [9: 1]), 4),
            17: (IonPart(key: "Cl", formula: "Cl", name: "Chloride", charge: 1, elementCounts: [17: 1]), 3),
            35: (IonPart(key: "Br", formula: "Br", name: "Bromide", charge: 1, elementCounts: [35: 1]), 2),
            53: (IonPart(key: "I", formula: "I", name: "Iodide", charge: 1, elementCounts: [53: 1]), 1)
        ]
        func match(_ hal: ChemicalSpecies, _ salt: ChemicalSpecies) -> ReactionOutcome? {
            guard hal.elementCounts.count == 1, let (zX, cnt) = hal.elementCounts.first, cnt == 2,
                  let xInfo = halogenInfo[zX],
                  let d = decomposeIonic(salt), d.cation.key != "H",
                  let yZ = d.anion.elementCounts.keys.first, d.anion.elementCounts.count == 1,
                  let yInfo = halogenInfo[yZ], xInfo.rank > yInfo.rank else {
                return nil
            }
            let v = d.cation.charge
            var halCoeff = v % 2 == 0 ? v / 2 : v
            var saltCoeff = v % 2 == 0 ? 1 : 2
            var prodSaltCoeff = saltCoeff
            var y2Coeff = halCoeff
            let g = gcd(halCoeff, saltCoeff)
            halCoeff /= g; saltCoeff /= g; prodSaltCoeff /= g; y2Coeff /= g

            let (newSalt, isPrecip) = makeIonicSpecies(cation: d.cation, anion: xInfo.ion)
            let y2Counts: [Int: Int] = [yZ: 2]
            let y2Species = (ChemicalSpeciesCatalog.all + ChemicalSpeciesCatalog.extendedHidden).first(where: { $0.elementCounts == y2Counts }) ?? s("I2")

            let hStr = halCoeff > 1 ? "\(halCoeff) \(hal.formula)" : hal.formula
            let sStr = saltCoeff > 1 ? "\(saltCoeff) \(salt.formula)" : salt.formula
            let nsStr = (prodSaltCoeff > 1 ? "\(prodSaltCoeff) \(newSalt.formula)" : newSalt.formula) + (isPrecip ? "↓" : "")
            let yStr = y2Coeff > 1 ? "\(y2Coeff) \(y2Species.formula)" : y2Species.formula

            return ReactionOutcome(
                equation: "\(hStr) + \(sStr) → \(nsStr) + \(yStr)",
                reactionType: "Halogen Single Displacement",
                conditions: "Aqueous, Room Temp",
                notes: "More reactive \(hal.name.lowercased()) oxidizes \(d.anion.name.lowercased()) to elemental \(y2Species.name.lowercased()).",
                reactantCoefficients: [hal.id: halCoeff, salt.id: saltCoeff],
                products: [(newSalt, prodSaltCoeff), (y2Species, y2Coeff)]
            )
        }
        return match(r1, r2) ?? match(r2, r1)
    }

    private static func tryMetalSaltReplacement(_ r1: ChemicalSpecies, _ r2: ChemicalSpecies) -> ReactionOutcome? {
        func match(_ m1: ChemicalSpecies, _ salt: ChemicalSpecies) -> ReactionOutcome? {
            guard m1.elementCounts.count == 1, let (z1, cnt1) = m1.elementCounts.first, cnt1 == 1,
                  let entry1 = metalActivityRank[z1],
                  let d = decomposeIonic(salt), d.cation.key != "H", d.cation.key != "NH4",
                  let rank2 = rankForIonKey(d.cation.key), entry1.rank > rank2,
                  let z2 = d.cation.elementCounts.keys.first else {
                return nil
            }
            let (newSalt, isPrecip) = makeIonicSpecies(cation: entry1.ion, anion: d.anion)
            let displacedMetal = singleElementSpecies(atomicNumber: z2)

            let g1 = gcd(entry1.ion.charge, d.anion.charge)
            let c1 = d.anion.charge / g1
            let a1 = entry1.ion.charge / g1
            let c2 = d.catCount
            let a2 = d.anCount

            let totalA = lcm(a1, a2)
            var saltCoeff = totalA / a2
            var newSaltCoeff = totalA / a1
            var m1Coeff = newSaltCoeff * c1
            var m2Coeff = saltCoeff * c2
            let gAll = gcd(gcd(m1Coeff, saltCoeff), gcd(newSaltCoeff, m2Coeff))
            m1Coeff /= gAll; saltCoeff /= gAll; newSaltCoeff /= gAll; m2Coeff /= gAll

            let m1Str = m1Coeff > 1 ? "\(m1Coeff) \(m1.formula)" : m1.formula
            let sStr = saltCoeff > 1 ? "\(saltCoeff) \(salt.formula)" : salt.formula
            let nsStr = (newSaltCoeff > 1 ? "\(newSaltCoeff) \(newSalt.formula)" : newSalt.formula) + (isPrecip ? "↓" : "")
            let m2Str = m2Coeff > 1 ? "\(m2Coeff) \(displacedMetal.formula)" : displacedMetal.formula

            return ReactionOutcome(
                equation: "\(m1Str) + \(sStr) → \(nsStr) + \(m2Str)",
                reactionType: "Single Displacement (Redox)",
                conditions: "Aqueous",
                notes: "\(m1.name) is more reactive than \(displacedMetal.name.lowercased()) and displaces it from solution.",
                reactantCoefficients: [m1.id: m1Coeff, salt.id: saltCoeff],
                products: [(newSalt, newSaltCoeff), (displacedMetal, m2Coeff)]
            )
        }
        return match(r1, r2) ?? match(r2, r1)
    }

    private static func tryOxideReduction(_ r1: ChemicalSpecies, _ r2: ChemicalSpecies) -> ReactionOutcome? {
        let targetRanks: [Int: Int] = [6: 2, 14: 2, 25: 3, 26: 4, 30: 5, 82: 3, 29: 1, 47: 0]
        func match(_ metal: ChemicalSpecies, _ oxide: ChemicalSpecies) -> ReactionOutcome? {
            guard metal.elementCounts.count == 1, let (zM, cntM) = metal.elementCounts.first, cntM == 1,
                  let entryM = metalActivityRank[zM], entryM.rank >= 6,
                  oxide.elementCounts.count == 2, let q = oxide.elementCounts[8], q >= 1,
                  let (zE, p) = oxide.elementCounts.first(where: { $0.key != 8 }),
                  let rankE = targetRanks[zE], entryM.rank > Double(rankE) else {
                return nil
            }
            let vM = entryM.ion.charge
            let gVal = gcd(vM, 2)
            let x = 2 / gVal
            let y = vM / gVal
            let metalOxideCounts: [Int: Int] = [zM: x, 8: y]
            let metalOxideFormula = ChemicalSpeciesCatalog.formatFormula(from: metalOxideCounts)
            let metalOxide = (ChemicalSpeciesCatalog.all + ChemicalSpeciesCatalog.extendedHidden).first(where: { $0.elementCounts == metalOxideCounts })
                ?? ChemicalSpecies(id: "oxide_\(metalOxideFormula)", formula: metalOxideFormula, name: "\(metal.name) Oxide", chineseName: "\(metal.name) Oxide", aliases: [], elementCounts: metalOxideCounts)
            let reducedElem = singleElementSpecies(atomicNumber: zE)

            let totalO = lcm(q, y)
            var oxideCoeff = totalO / q
            var mOxideCoeff = totalO / y
            var mCoeff = mOxideCoeff * x
            var eCoeff = oxideCoeff * p
            let gAll = gcd(gcd(mCoeff, oxideCoeff), gcd(mOxideCoeff, eCoeff))
            mCoeff /= gAll; oxideCoeff /= gAll; mOxideCoeff /= gAll; eCoeff /= gAll

            let mStr = mCoeff > 1 ? "\(mCoeff) \(metal.formula)" : metal.formula
            let oStr = oxideCoeff > 1 ? "\(oxideCoeff) \(oxide.formula)" : oxide.formula
            let moStr = mOxideCoeff > 1 ? "\(mOxideCoeff) \(metalOxide.formula)" : metalOxide.formula
            let eStr = eCoeff > 1 ? "\(eCoeff) \(reducedElem.formula)" : reducedElem.formula

            return ReactionOutcome(
                equation: "\(mStr) + \(oStr) → \(moStr) + \(eStr)",
                reactionType: "Oxide Reduction (Redox)",
                conditions: "Ignition / High Temperature (Δ)",
                notes: "\(metal.name) reduces \(oxide.name.lowercased()) to elemental \(reducedElem.name.lowercased()) and \(metalOxide.name.lowercased()).",
                reactantCoefficients: [metal.id: mCoeff, oxide.id: oxideCoeff],
                products: [(metalOxide, mOxideCoeff), (reducedElem, eCoeff)]
            )
        }
        return match(r1, r2) ?? match(r2, r1)
    }

    private static func gcd(_ a: Int, _ b: Int) -> Int {
        b == 0 ? a : gcd(b, a % b)
    }

    private static func lcm(_ a: Int, _ b: Int) -> Int {
        (a / gcd(a, b)) * b
    }
}

@MainActor
final class ReactionStore: ObservableObject {
    @Published var reactants: [ReactantEntry] = []
    @Published var products: [ProductEntry] = []
    @Published var inputText: String = ""
    @Published var searchPaletteText: String = ""
    @Published var displayMode: MoleculeDisplayMode = .ballAndStick {
        didSet { syncDisplayMode() }
    }
    @Published var isAutoRotating: Bool = true {
        didSet { syncAutoRotate() }
    }
    @Published var lastOutcome: ReactionOutcome?
    @Published var statusMessage: String?
    @Published var isDropTargeted: Bool = false
    @Published var isPaletteCollapsed: Bool = false
    @Published var showBalancer: Bool = false
    @Published var showTitration: Bool = false
    @Published var simulationStartTime: Date = Date()

    struct ReactionPreset: Identifiable {
        let id: String
        let title: String
        let reactantIDs: [String]
    }

    let presets: [ReactionPreset] = [
        ReactionPreset(id: "combust_ch4", title: "CH₄ + O₂ (Combustion)", reactantIDs: ["CH4", "O2"]),
        ReactionPreset(id: "neutralize", title: "HCl + NaOH (Neutralization)", reactantIDs: ["HCl", "NaOH"]),
        ReactionPreset(id: "ester", title: "CH₃COOH + C₂H₅OH (Fischer Esterification)", reactantIDs: ["CH3COOH", "C2H5OH"]),
        ReactionPreset(id: "saponification", title: "CH₃COOC₂H₅ + NaOH (Saponification)", reactantIDs: ["CH3COOC2H5", "NaOH"]),
        ReactionPreset(id: "friedel_crafts", title: "C₆H₆ + CH₃Cl (Friedel–Crafts)", reactantIDs: ["C6H6", "CH3Cl"]),
        ReactionPreset(id: "diels_alder", title: "1,3-Butadiene + Ethene (Diels–Alder)", reactantIDs: ["C4H6", "C2H4"]),
        ReactionPreset(id: "thermite", title: "Fe₂O₃ + Al (Thermite)", reactantIDs: ["Fe2O3", "Al"]),
        ReactionPreset(id: "fermentation", title: "Glucose (Fermentation)", reactantIDs: ["C6H12O6"]),
        ReactionPreset(id: "golden_rain", title: "Pb(NO₃)₂ + KI (Golden Rain)", reactantIDs: ["Pb(NO3)2", "KI"]),
        ReactionPreset(id: "carbonate", title: "CaCO₃ + HCl (Carbonate)", reactantIDs: ["CaCO3", "HCl"]),
        ReactionPreset(id: "peroxide", title: "2 H₂O₂ (Decomposition)", reactantIDs: ["H2O2"])
    ]

    init() {
        loadPreset(presets[0])
    }

    func addReactant(fromInput raw: String) {
        statusMessage = nil
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // Support entering multiple reactants separated by "+" (e.g. "CH4 + O2" or "盐酸 + 烧碱")
        let parts = trimmed.components(separatedBy: "+").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        var addedAny = false
        for part in parts {
            if let species = ChemicalSpeciesCatalog.resolve(part) {
                appendReactant(species)
                addedAny = true
            } else {
                statusMessage = "Unrecognized substance or formula: \"\(part)\""
            }
        }
        if addedAny {
            inputText = ""
            products.removeAll()
            lastOutcome = nil
        }
    }

    func addReactant(species: ChemicalSpecies) {
        statusMessage = nil
        appendReactant(species)
        products.removeAll()
        lastOutcome = nil
    }

    func addReactant(fromMoleculeStore sourceStore: MoleculeBuilderStore) {
        guard !sourceStore.atoms.isEmpty else {
            statusMessage = "Molecule Builder canvas is empty"
            return
        }
        statusMessage = nil
        var counts: [Int: Int] = [:]
        for a in sourceStore.atoms { counts[a.atomicNumber, default: 0] += 1 }
        let formula = sourceStore.molecularFormula

        let clonedStore = MoleculeBuilderStore()
        clonedStore.clear()
        clonedStore.displayMode = displayMode
        clonedStore.isAutoRotating = isAutoRotating
        clonedStore.canvasSize = CGSize(width: 280, height: 220)

        var idMap: [UUID: UUID] = [:]
        let srcCx = max(sourceStore.canvasSize.width * 0.5, 260)
        let srcCy = max(sourceStore.canvasSize.height * 0.5, 220)
        for atom in sourceStore.atoms {
            let newAtom = MoleculeAtom(
                atomicNumber: atom.atomicNumber,
                position: CGPoint(x: 140 + (atom.position.x - srcCx), y: 110 + (atom.position.y - srcCy)),
                z: atom.z
            )
            idMap[atom.id] = newAtom.id
            clonedStore.atoms.append(newAtom)
        }
        for bond in sourceStore.bonds {
            if let u = idMap[bond.fromAtomID], let v = idMap[bond.toAtomID] {
                clonedStore.bonds.append(MoleculeBond(fromAtomID: u, toAtomID: v, order: bond.order))
            }
        }

        let matched = ChemicalSpeciesCatalog.all.first(where: { $0.elementCounts == counts })
        let species = matched ?? ChemicalSpecies(
            id: "builder_\(formula)",
            formula: formula,
            name: formula,
            chineseName: formula,
            aliases: [],
            elementCounts: counts
        )
        reactants.append(ReactantEntry(species: species, store: clonedStore))
        products.removeAll()
        lastOutcome = nil
    }

    private func appendReactant(_ species: ChemicalSpecies) {
        if reactants.contains(where: { $0.species.id == species.id }) {
            return
        }
        let store = species.makeBuilderStore(displayMode: displayMode, isAutoRotating: isAutoRotating)
        reactants.append(ReactantEntry(species: species, store: store))
    }

    func removeReactant(_ id: UUID) {
        reactants.removeAll { $0.id == id }
        products.removeAll()
        lastOutcome = nil
        statusMessage = nil
    }

    func clearAll() {
        reactants.removeAll()
        products.removeAll()
        lastOutcome = nil
        statusMessage = nil
    }

    func generateProducts() {
        statusMessage = nil
        guard !reactants.isEmpty else {
            statusMessage = "Add at least one reactant first"
            return
        }
        let speciesList = reactants.map { $0.species }
        guard let outcome = ReactionEngine.predict(reactants: speciesList) else {
            statusMessage = "Could not predict products for these reactants"
            return
        }
        lastOutcome = outcome
        simulationStartTime = Date()
        products = outcome.products.map { item in
            let store = item.species.makeBuilderStore(displayMode: displayMode, isAutoRotating: isAutoRotating)
            return ProductEntry(species: item.species, coefficient: item.coefficient, store: store)
        }
    }

    func replaySimulation() {
        simulationStartTime = Date()
    }

    func loadPreset(_ preset: ReactionPreset) {
        clearAll()
        for id in preset.reactantIDs {
            if let species = ChemicalSpeciesCatalog.byID[id] {
                appendReactant(species)
            }
        }
        generateProducts()
    }

    private func syncDisplayMode() {
        for r in reactants { r.store.displayMode = displayMode }
        for p in products { p.store.displayMode = displayMode }
    }

    private func syncAutoRotate() {
        for r in reactants { r.store.isAutoRotating = isAutoRotating }
        for p in products { p.store.isAutoRotating = isAutoRotating }
    }
}
