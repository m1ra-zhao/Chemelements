import SwiftUI

enum ElementCategory: String, CaseIterable, Identifiable {
    case alkaliMetal = "Alkali Metal"
    case alkalineEarth = "Alkaline Earth"
    case transitionMetal = "Transition Metal"
    case postTransitionMetal = "Post-Transition"
    case metalloid = "Metalloid"
    case reactiveNonmetal = "Nonmetal"
    case nobleGas = "Noble Gas"
    case lanthanide = "Lanthanide"
    case actinide = "Actinide"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .alkaliMetal:
            return Color(red: 0.90, green: 0.35, blue: 0.35)
        case .alkalineEarth:
            return Color(red: 0.92, green: 0.56, blue: 0.25)
        case .transitionMetal:
            return Color(red: 0.88, green: 0.72, blue: 0.24)
        case .postTransitionMetal:
            return Color(red: 0.35, green: 0.72, blue: 0.56)
        case .metalloid:
            return Color(red: 0.24, green: 0.70, blue: 0.72)
        case .reactiveNonmetal:
            return Color(red: 0.28, green: 0.55, blue: 0.88)
        case .nobleGas:
            return Color(red: 0.62, green: 0.44, blue: 0.86)
        case .lanthanide:
            return Color(red: 0.85, green: 0.45, blue: 0.68)
        case .actinide:
            return Color(red: 0.76, green: 0.40, blue: 0.54)
        }
    }
}

struct ChemicalElement: Identifiable, Hashable {
    let atomicNumber: Int
    let symbol: String
    let name: String
    let atomicMass: Double
    let category: ElementCategory
    /// 1-based grid row (1...7 for main table, 9 for Lanthanides, 10 for Actinides)
    let row: Int
    /// 1-based grid column (1...18)
    let column: Int

    var id: Int { atomicNumber }

    var formattedMass: String {
        String(format: "%.2f", atomicMass)
    }

    var properties: ElementProperties? {
        ElementPropertiesData.byAtomicNumber[atomicNumber]
    }

    /// Covalent atomic radius in pm (10^-12 m), defaulting to 110 pm if unknown
    var covalentRadiusPM: Int {
        properties?.atomicRadius ?? 110
    }

    /// Visual radius in points scaled from real covalent radius (32 pm ... 242 pm -> 15 pt ... 38 pt)
    var visualAtomRadius: CGFloat {
        let minPM: CGFloat = 32
        let maxPM: CGFloat = 242
        let clamped = min(max(CGFloat(covalentRadiusPM), minPM), maxPM)
        let t = (clamped - minPM) / (maxPM - minPM)
        return 15 + t * 23
    }

    /// Typical maximum covalent bond count for auto-bonding heuristics
    var typicalValence: Int {
        switch atomicNumber {
        case 1: return 1
        case 2, 10, 18, 36, 54, 86, 118: return 0
        case 3, 11, 19, 37, 55, 87: return 1
        case 4, 12, 20, 38, 56, 88: return 2
        case 5, 13, 31, 49, 81: return 3
        case 6, 14, 32, 50, 82: return 4
        case 7, 15, 33, 51, 83: return 3
        case 8, 16, 34, 52, 84: return 2
        case 9, 17, 35, 53, 85: return 1
        default: return 4
        }
    }

    /// Typical valence electron count for VSEPR lone-pair estimation
    var valenceElectrons: Int {
        switch column {
        case 1: return 1
        case 2: return 2
        case 13: return 3
        case 14: return 4
        case 15: return 5
        case 16: return 6
        case 17: return 7
        case 18: return atomicNumber == 2 ? 2 : 8
        default: return 4
        }
    }

    /// Highest occupied subshell type ("s", "p", "d", "f") for orbital visualization
    var valenceOrbitalType: String {
        switch column {
        case 1, 2:
            return "s"
        case 13...18:
            return atomicNumber == 2 ? "s" : "p"
        case 3...12:
            return (row == 9 || row == 10) ? "f" : "d"
        default:
            return "s"
        }
    }

    /// Standard CPK (Corey–Pauling–Koltun) 3D atom color so different elements are visually distinct
    var cpkColor: Color {
        switch atomicNumber {
        case 1:  return Color(red: 0.94, green: 0.95, blue: 0.97) // H - Pearl White
        case 2:  return Color(red: 0.85, green: 1.00, blue: 1.00) // He - Pale Cyan
        case 3:  return Color(red: 0.80, green: 0.50, blue: 1.00) // Li - Violet
        case 4:  return Color(red: 0.76, green: 1.00, blue: 0.00) // Be - Lime
        case 5:  return Color(red: 1.00, green: 0.71, blue: 0.71) // B - Salmon
        case 6:  return Color(red: 0.24, green: 0.27, blue: 0.31) // C - Charcoal
        case 7:  return Color(red: 0.19, green: 0.31, blue: 0.97) // N - Royal Blue
        case 8:  return Color(red: 0.90, green: 0.16, blue: 0.16) // O - Crimson Red
        case 9:  return Color(red: 0.45, green: 0.82, blue: 0.38) // F - Mint Green
        case 10: return Color(red: 0.70, green: 0.89, blue: 0.96) // Ne - Sky Blue
        case 11: return Color(red: 0.67, green: 0.36, blue: 0.95) // Na - Purple
        case 12: return Color(red: 0.54, green: 1.00, blue: 0.00) // Mg - Bright Green
        case 13: return Color(red: 0.75, green: 0.65, blue: 0.65) // Al - Warm Silver
        case 14: return Color(red: 0.85, green: 0.70, blue: 0.50) // Si - Tan
        case 15: return Color(red: 1.00, green: 0.50, blue: 0.00) // P - Vivid Orange
        case 16: return Color(red: 0.98, green: 0.84, blue: 0.18) // S - Golden Yellow
        case 17: return Color(red: 0.12, green: 0.78, blue: 0.25) // Cl - Emerald Green
        case 18: return Color(red: 0.50, green: 0.82, blue: 0.89) // Ar - Cyan
        case 26: return Color(red: 0.88, green: 0.40, blue: 0.20) // Fe - Rust Orange
        case 29: return Color(red: 0.78, green: 0.50, blue: 0.20) // Cu - Copper
        case 35: return Color(red: 0.65, green: 0.16, blue: 0.16) // Br - Dark Red
        case 53: return Color(red: 0.58, green: 0.12, blue: 0.78) // I - Deep Violet
        case 54: return Color(red: 0.26, green: 0.62, blue: 0.72) // Xe - Teal Blue
        case 79: return Color(red: 1.00, green: 0.82, blue: 0.14) // Au - Gold
        default: return category.color
        }
    }

    var prefersLightLabelOnCPK: Bool {
        switch atomicNumber {
        case 6, 7, 8, 26, 35, 53:
            return true
        default:
            return false
        }
    }
}

enum AppSection: String, CaseIterable, Identifiable {
    case dataTables
    case formulasConstants
    case atomicStructure
    case moleculeBuilder
    case reactions
    case spectrum

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dataTables:
            return "Data Tables"
        case .formulasConstants:
            return "Formulas & Constants"
        case .atomicStructure:
            return "Atomic Structure"
        case .moleculeBuilder:
            return "Molecule Builder"
        case .reactions:
            return "Reactions"
        case .spectrum:
            return "Spectrum"
        }
    }

    var systemImage: String {
        switch self {
        case .dataTables:
            return "tablecells"
        case .formulasConstants:
            return "function"
        case .atomicStructure:
            return "circle.dotted.and.circle"
        case .moleculeBuilder:
            return "atom"
        case .reactions:
            return "flask"
        case .spectrum:
            return "rainbow"
        }
    }
}

enum MoleculeDisplayMode: String, CaseIterable, Identifiable {
    case ballAndStick
    case orbitals
    case electronCloud

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ballAndStick:
            return "Bonds & Radii"
        case .orbitals:
            return "Orbitals"
        case .electronCloud:
            return "Electron Cloud"
        }
    }

    var systemImage: String {
        switch self {
        case .ballAndStick:
            return "circle.grid.cross"
        case .orbitals:
            return "infinity"
        case .electronCloud:
            return "aqi.medium"
        }
    }
}

enum TableMode: String, CaseIterable, Identifiable {
    case periodic
    case electronegativity
    case meltingBoiling
    case ionizationAffinityEN
    case radii

    var id: String { rawValue }

    var shortTitle: String {
        switch self {
        case .periodic:
            return "Periodic Table"
        case .electronegativity:
            return "Electronegativity"
        case .meltingBoiling:
            return "Melting & Boiling"
        case .ionizationAffinityEN:
            return "IE, EA & EN"
        case .radii:
            return "Atomic & Ionic Radii"
        }
    }

    var title: String {
        switch self {
        case .periodic:
            return "Periodic Table of Elements"
        case .electronegativity:
            return "Electronegativity of the Elements"
        case .meltingBoiling:
            return "Melting & Boiling Points at 101.325 kPa"
        case .ionizationAffinityEN:
            return "First Ionization Energy, Electron Affinity & Electronegativity"
        case .radii:
            return "Atomic and Ionic Radii of the Elements"
        }
    }

    var subtitle: String {
        switch self {
        case .periodic:
            return "Atomic number, symbol, name, and relative atomic mass"
        case .electronegativity:
            return "Pauling electronegativity values — click any element for full data"
        case .meltingBoiling:
            return "Melting point (top) and boiling point (bottom) in °C at 101.325 kPa"
        case .ionizationAffinityEN:
            return "First ionization energy (kJ mol⁻¹), electron affinity (kJ mol⁻¹), and electronegativity"
        case .radii:
            return "Covalent atomic radius (top) and ionic radii with charge (bottom) in 10⁻¹² m"
        }
    }
}
