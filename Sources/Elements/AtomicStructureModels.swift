import Combine
import Foundation
import SwiftUI

enum AtomicViewMode: String, CaseIterable, Identifiable {
    case bohrShells = "Bohr Shells"
    case subshells = "s/p/d/f Orbitals"
    case electronCloud = "Electron Cloud"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .bohrShells: return "circle.dotted.and.circle"
        case .subshells: return "sparkles"
        case .electronCloud: return "cloud"
        }
    }
}

struct SubshellOccupancy: Identifiable, Hashable {
    let n: Int
    let l: Int // 0=s, 1=p, 2=d, 3=f
    let electrons: Int

    var id: String { label }

    var lLetter: String {
        switch l {
        case 0: return "s"
        case 1: return "p"
        case 2: return "d"
        default: return "f"
        }
    }

    var capacity: Int { 2 * (2 * l + 1) }

    var label: String { "\(n)\(lLetter)" }

    var formattedLabel: String {
        let sup: [Character: Character] = [
            "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
            "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹"
        ]
        let s = String(String(electrons).map { sup[$0] ?? $0 })
        return "\(n)\(lLetter)\(s)"
    }

    var color: Color {
        switch l {
        case 0: return Color(red: 0.05, green: 0.62, blue: 0.88) // s: cyan-blue
        case 1: return Color(red: 0.34, green: 0.42, blue: 0.92) // p: indigo
        case 2: return Color(red: 0.92, green: 0.56, blue: 0.16) // d: amber
        default: return Color(red: 0.84, green: 0.30, blue: 0.68) // f: magenta
        }
    }
}

enum AtomicConfigurationCalculator {
    private static let aufbauOrder: [(Int, Int)] = [
        (1, 0),
        (2, 0), (2, 1),
        (3, 0), (3, 1),
        (4, 0), (3, 2), (4, 1),
        (5, 0), (4, 2), (5, 1),
        (6, 0), (4, 3), (5, 2), (6, 1),
        (7, 0), (5, 3), (6, 2), (7, 1)
    ]

    // Ground-state Aufbau exceptions for neutral atoms (Z -> [(n, l, count)])
    private static let exceptions: [Int: [String: Int]] = [
        24: ["4s": 1, "3d": 5],
        29: ["4s": 1, "3d": 10],
        41: ["5s": 1, "4d": 4],
        42: ["5s": 1, "4d": 5],
        44: ["5s": 1, "4d": 7],
        45: ["5s": 1, "4d": 8],
        46: ["5s": 0, "4d": 10],
        47: ["5s": 1, "4d": 10],
        57: ["6s": 2, "4f": 0, "5d": 1],
        58: ["6s": 2, "4f": 1, "5d": 1],
        64: ["6s": 2, "4f": 7, "5d": 1],
        78: ["6s": 1, "5d": 9],
        79: ["6s": 1, "5d": 10],
        89: ["7s": 2, "5f": 0, "6d": 1],
        90: ["7s": 2, "5f": 0, "6d": 2],
        91: ["7s": 2, "5f": 2, "6d": 1],
        92: ["7s": 2, "5f": 3, "6d": 1],
        93: ["7s": 2, "5f": 4, "6d": 1],
        96: ["7s": 2, "5f": 7, "6d": 1],
        103: ["7s": 2, "5f": 14, "6d": 0, "7p": 1]
    ]

    static func subshells(atomicNumber: Int, electronCount: Int) -> [SubshellOccupancy] {
        let clampedE = max(0, min(electronCount, 118))
        guard clampedE > 0 else { return [] }

        var remaining = clampedE
        var map: [String: SubshellOccupancy] = [:]
        var orderKeys: [String] = []

        for (n, l) in aufbauOrder {
            if remaining <= 0 { break }
            let cap = 2 * (2 * l + 1)
            let take = min(remaining, cap)
            let item = SubshellOccupancy(n: n, l: l, electrons: take)
            map[item.label] = item
            orderKeys.append(item.label)
            remaining -= take
        }

        // Apply ground-state exceptions when neutral (electronCount == atomicNumber)
        if electronCount == atomicNumber, let patch = exceptions[atomicNumber] {
            for (lbl, cnt) in patch {
                let n = Int(String(lbl.prefix(1))) ?? 1
                let lChar = String(lbl.dropFirst(1))
                let l = lChar == "s" ? 0 : (lChar == "p" ? 1 : (lChar == "d" ? 2 : 3))
                if cnt == 0 {
                    map.removeValue(forKey: lbl)
                } else {
                    map[lbl] = SubshellOccupancy(n: n, l: l, electrons: cnt)
                    if !orderKeys.contains(lbl) { orderKeys.append(lbl) }
                }
            }
        }

        return orderKeys.compactMap { map[$0] }.sorted {
            if $0.n != $1.n { return $0.n < $1.n }
            return $0.l < $1.l
        }
    }

    static func shells(from subshells: [SubshellOccupancy]) -> [(shell: Int, letter: String, count: Int)] {
        let letters = ["", "K", "L", "M", "N", "O", "P", "Q"]
        var byN: [Int: Int] = [:]
        for s in subshells {
            byN[s.n, default: 0] += s.electrons
        }
        return byN.keys.sorted().map { n in
            (n, n < letters.count ? letters[n] : "n\(n)", byN[n] ?? 0)
        }
    }
}

struct IsotopePreset: Identifiable, Hashable {
    let massNumber: Int
    let name: String
    let note: String
    let isRadioactive: Bool

    var id: Int { massNumber }

    func superscriptLabel(symbol: String) -> String {
        let sup: [Character: Character] = [
            "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
            "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹"
        ]
        let m = String(String(massNumber).map { sup[$0] ?? $0 })
        return "\(m)\(symbol)"
    }
}

enum IsotopeCatalog {
    private static let curated: [Int: [IsotopePreset]] = [
        1: [
            IsotopePreset(massNumber: 1, name: "Protium", note: "99.98% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 2, name: "Deuterium", note: "0.02% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 3, name: "Tritium", note: "Radioactive (t½ 12.3 y)", isRadioactive: true)
        ],
        2: [
            IsotopePreset(massNumber: 3, name: "Helium-3", note: "0.0001% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 4, name: "Helium-4", note: "99.999% • Stable", isRadioactive: false)
        ],
        3: [
            IsotopePreset(massNumber: 6, name: "Lithium-6", note: "7.6% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 7, name: "Lithium-7", note: "92.4% • Stable", isRadioactive: false)
        ],
        5: [
            IsotopePreset(massNumber: 10, name: "Boron-10", note: "19.9% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 11, name: "Boron-11", note: "80.1% • Stable", isRadioactive: false)
        ],
        6: [
            IsotopePreset(massNumber: 12, name: "Carbon-12", note: "98.9% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 13, name: "Carbon-13", note: "1.1% • Stable (NMR)", isRadioactive: false),
            IsotopePreset(massNumber: 14, name: "Carbon-14", note: "Radioactive (t½ 5,730 y)", isRadioactive: true)
        ],
        7: [
            IsotopePreset(massNumber: 14, name: "Nitrogen-14", note: "99.6% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 15, name: "Nitrogen-15", note: "0.4% • Stable", isRadioactive: false)
        ],
        8: [
            IsotopePreset(massNumber: 16, name: "Oxygen-16", note: "99.76% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 17, name: "Oxygen-17", note: "0.04% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 18, name: "Oxygen-18", note: "0.20% • Stable", isRadioactive: false)
        ],
        11: [
            IsotopePreset(massNumber: 22, name: "Sodium-22", note: "Radioactive (t½ 2.6 y)", isRadioactive: true),
            IsotopePreset(massNumber: 23, name: "Sodium-23", note: "100% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 24, name: "Sodium-24", note: "Radioactive (t½ 15 h)", isRadioactive: true)
        ],
        15: [
            IsotopePreset(massNumber: 31, name: "Phosphorus-31", note: "100% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 32, name: "Phosphorus-32", note: "Radioactive (t½ 14.3 d)", isRadioactive: true)
        ],
        17: [
            IsotopePreset(massNumber: 35, name: "Chlorine-35", note: "75.8% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 37, name: "Chlorine-37", note: "24.2% • Stable", isRadioactive: false)
        ],
        19: [
            IsotopePreset(massNumber: 39, name: "Potassium-39", note: "93.3% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 40, name: "Potassium-40", note: "Radioactive (t½ 1.25 Gy)", isRadioactive: true),
            IsotopePreset(massNumber: 41, name: "Potassium-41", note: "6.7% • Stable", isRadioactive: false)
        ],
        26: [
            IsotopePreset(massNumber: 54, name: "Iron-54", note: "5.8% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 56, name: "Iron-56", note: "91.8% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 57, name: "Iron-57", note: "2.1% • Stable", isRadioactive: false)
        ],
        27: [
            IsotopePreset(massNumber: 59, name: "Cobalt-59", note: "100% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 60, name: "Cobalt-60", note: "Radioactive (t½ 5.27 y)", isRadioactive: true)
        ],
        29: [
            IsotopePreset(massNumber: 63, name: "Copper-63", note: "69.2% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 65, name: "Copper-65", note: "30.8% • Stable", isRadioactive: false)
        ],
        35: [
            IsotopePreset(massNumber: 79, name: "Bromine-79", note: "50.7% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 81, name: "Bromine-81", note: "49.3% • Stable", isRadioactive: false)
        ],
        53: [
            IsotopePreset(massNumber: 127, name: "Iodine-127", note: "100% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 131, name: "Iodine-131", note: "Radioactive (t½ 8.0 d)", isRadioactive: true)
        ],
        79: [
            IsotopePreset(massNumber: 197, name: "Gold-197", note: "100% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 198, name: "Gold-198", note: "Radioactive (t½ 2.7 d)", isRadioactive: true)
        ],
        82: [
            IsotopePreset(massNumber: 206, name: "Lead-206", note: "24.1% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 207, name: "Lead-207", note: "22.1% • Stable", isRadioactive: false),
            IsotopePreset(massNumber: 208, name: "Lead-208", note: "52.4% • Stable", isRadioactive: false)
        ],
        92: [
            IsotopePreset(massNumber: 234, name: "Uranium-234", note: "0.005% • Radioactive", isRadioactive: true),
            IsotopePreset(massNumber: 235, name: "Uranium-235", note: "0.72% • Fissile", isRadioactive: true),
            IsotopePreset(massNumber: 238, name: "Uranium-238", note: "99.27% • Radioactive", isRadioactive: true)
        ]
    ]

    static func isotopes(for element: ChemicalElement) -> [IsotopePreset] {
        if let list = curated[element.atomicNumber] {
            return list
        }
        let baseM = max(element.atomicNumber, Int(round(element.atomicMass)))
        let isHeavyRad = element.atomicNumber >= 84 || element.atomicNumber == 43 || element.atomicNumber == 61
        var result: [IsotopePreset] = []
        if baseM - 1 >= element.atomicNumber {
            result.append(IsotopePreset(massNumber: baseM - 1, name: "\(element.name)-\(baseM - 1)", note: isHeavyRad ? "Radioactive" : "Light Isotope", isRadioactive: isHeavyRad))
        }
        result.append(IsotopePreset(massNumber: baseM, name: "\(element.name)-\(baseM)", note: isHeavyRad ? "Most Stable (Radioactive)" : "Primary Isotope", isRadioactive: isHeavyRad))
        result.append(IsotopePreset(massNumber: baseM + 1, name: "\(element.name)-\(baseM + 1)", note: isHeavyRad ? "Radioactive" : "Heavy Isotope", isRadioactive: isHeavyRad))
        return result
    }
}

@MainActor
final class AtomicStructureStore: ObservableObject {
    @Published var selectedAtomicNumber: Int = 6
    @Published var viewMode: AtomicViewMode = .bohrShells
    @Published var isAnimating: Bool = true
    @Published var orbitSpeed: Double = 1.0
    @Published var highlightedSubshell: String? = nil
    @Published var neutronOffset: Int = 0
    @Published var chargeOffset: Int = 0 // +1 = +1 cation (1 fewer electron), -1 = -1 anion (1 extra electron)
    @Published var searchText: String = ""
    @Published var cameraResetCounter: Int = 0

    var element: ChemicalElement {
        ElementData.all.first(where: { $0.atomicNumber == selectedAtomicNumber }) ?? ElementData.all[5]
    }

    var protons: Int { element.atomicNumber }

    var defaultNeutrons: Int {
        max(0, Int(round(element.atomicMass)) - element.atomicNumber)
    }

    var defaultMassNumber: Int { protons + defaultNeutrons }

    var neutrons: Int {
        max(0, defaultNeutrons + neutronOffset)
    }

    var electrons: Int {
        max(0, min(118, protons - chargeOffset))
    }

    var massNumber: Int { protons + neutrons }

    var isotopes: [IsotopePreset] {
        IsotopeCatalog.isotopes(for: element)
    }

    var activeIsotope: IsotopePreset? {
        isotopes.first(where: { $0.massNumber == massNumber })
    }

    var subshells: [SubshellOccupancy] {
        AtomicConfigurationCalculator.subshells(atomicNumber: protons, electronCount: electrons)
    }

    var shells: [(shell: Int, letter: String, count: Int)] {
        AtomicConfigurationCalculator.shells(from: subshells)
    }

    var valenceElectrons: Int {
        shells.last?.count ?? 0
    }

    var chargeLabel: String {
        if chargeOffset == 0 { return "Neutral" }
        let absC = abs(chargeOffset)
        let sign = chargeOffset > 0 ? "+" : "−"
        return absC == 1 ? sign : "\(absC)\(sign)"
    }

    func selectElement(_ z: Int) {
        selectedAtomicNumber = min(max(z, 1), 118)
        neutronOffset = 0
        chargeOffset = 0
        highlightedSubshell = nil
        cameraResetCounter += 1
    }

    func selectIsotope(_ isotope: IsotopePreset) {
        neutronOffset = isotope.massNumber - defaultMassNumber
    }

    func resetIsotopeAndIon() {
        neutronOffset = 0
        chargeOffset = 0
    }
}
