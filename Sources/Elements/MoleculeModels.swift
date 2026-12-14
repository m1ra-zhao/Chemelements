import Combine
import Foundation
import simd
import SwiftUI

struct MoleculeAtom: Identifiable, Hashable {
    let id: UUID
    let atomicNumber: Int
    var position: CGPoint
    var z: CGFloat

    init(id: UUID = UUID(), atomicNumber: Int, position: CGPoint, z: CGFloat = 0) {
        self.id = id
        self.atomicNumber = atomicNumber
        self.position = position
        self.z = z
    }

    var element: ChemicalElement? {
        ElementData.all.first { $0.atomicNumber == atomicNumber }
    }
}

enum BondOrder: Int, CaseIterable, Hashable {
    case coordination = 0
    case single = 1
    case double = 2
    case triple = 3

    var next: BondOrder? {
        switch self {
        case .coordination: return nil
        case .single: return .double
        case .double: return .triple
        case .triple: return nil
        }
    }

    var label: String {
        switch self {
        case .coordination: return "Coordination"
        case .single: return "Single"
        case .double: return "Double"
        case .triple: return "Triple"
        }
    }
}

struct MoleculeBond: Identifiable, Hashable {
    let id: UUID
    let fromAtomID: UUID
    let toAtomID: UUID
    var order: BondOrder

    init(id: UUID = UUID(), fromAtomID: UUID, toAtomID: UUID, order: BondOrder = .single) {
        self.id = id
        self.fromAtomID = fromAtomID
        self.toAtomID = toAtomID
        self.order = order
    }

    func connects(_ a: UUID, _ b: UUID) -> Bool {
        (fromAtomID == a && toAtomID == b) || (fromAtomID == b && toAtomID == a)
    }
}

enum MoleculePreset: String, CaseIterable, Identifiable {
    case water = "H₂O (Water)"
    case carbonDioxide = "CO₂ (Carbon Dioxide)"
    case methane = "CH₄ (Methane)"
    case ammonia = "NH₃ (Ammonia)"
    case ethene = "C₂H₄ (Ethene)"
    case ethanol = "C₂H₅OH (Ethanol)"
    case benzene = "C₆H₆ (Benzene)"
    case glucose = "C₆H₁₂O₆ (Glucose)"
    case xenonHexafluoride = "XeF₆ (Xenon Hexafluoride)"
    case phosphorusPentoxide = "P₄O₁₀ (Phosphorus Pentoxide)"
    case copperSulfatePentahydrate = "CuSO₄·5H₂O (Blue Vitriol)"
    case gypsum = "CaSO₄·2H₂O (Gypsum)"
    case epsomSalt = "MgSO₄·7H₂O (Epsom Salt)"
    case washingSoda = "Na₂CO₃·10H₂O (Washing Soda)"
    case cobaltChlorideHexahydrate = "CoCl₂·6H₂O (Cobalt(II) Chloride Hexahydrate)"

    var id: String { rawValue }
}

@MainActor
final class MoleculeBuilderStore: ObservableObject {
    private struct Snapshot {
        let atoms: [MoleculeAtom]
        let bonds: [MoleculeBond]
        let activeIsomerName: String?
    }

    @Published var atoms: [MoleculeAtom] = []
    @Published var bonds: [MoleculeBond] = []
    @Published var selectedAtomID: UUID?
    @Published var bondSourceAtomID: UUID?
    @Published var isBondingMode: Bool = false
    @Published var isMeasuringMode: Bool = false
    @Published var measuredAtomIDs: [UUID] = []
    @Published var showDipole: Bool = false
    @Published var displayMode: MoleculeDisplayMode = .ballAndStick
    @Published var canvasSize: CGSize = CGSize(width: 680, height: 540)
    @Published var isDropTargeted: Bool = false
    @Published var isAutoRotating: Bool = true
    @Published var cameraResetCounter: Int = 0
    @Published var validationMessage: String?
    @Published var activeIsomerName: String?
    @Published var searchQuery: String = ""
    @Published var isExportingXYZ: Bool = false
    @Published private(set) var canUndo: Bool = false
    @Published private(set) var canRedo: Bool = false

    private var undoStack: [Snapshot] = []
    private var redoStack: [Snapshot] = []

    func pushUndoSnapshot() {
        undoStack.append(Snapshot(atoms: atoms, bonds: bonds, activeIsomerName: activeIsomerName))
        if undoStack.count > 40 { undoStack.removeFirst() }
        redoStack.removeAll()
        canUndo = !undoStack.isEmpty
        canRedo = false
    }

    func undo() {
        guard let prev = undoStack.popLast() else { return }
        redoStack.append(Snapshot(atoms: atoms, bonds: bonds, activeIsomerName: activeIsomerName))
        atoms = prev.atoms
        bonds = prev.bonds
        activeIsomerName = prev.activeIsomerName
        selectedAtomID = nil
        bondSourceAtomID = nil
        measuredAtomIDs.removeAll()
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(Snapshot(atoms: atoms, bonds: bonds, activeIsomerName: activeIsomerName))
        atoms = next.atoms
        bonds = next.bonds
        activeIsomerName = next.activeIsomerName
        selectedAtomID = nil
        bondSourceAtomID = nil
        measuredAtomIDs.removeAll()
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
    }

    var molarMass: Double {
        atoms.reduce(0.0) { $0 + ($1.element?.atomicMass ?? 0.0) }
    }

    var elementMassBreakdown: [(symbol: String, percent: Double)] {
        let total = molarMass
        guard total > 0 else { return [] }
        var masses: [Int: Double] = [:]
        for a in atoms {
            masses[a.atomicNumber, default: 0.0] += (a.element?.atomicMass ?? 0.0)
        }
        return masses.sorted { $0.value > $1.value }.compactMap { z, m in
            guard let sym = ElementData.all.first(where: { $0.atomicNumber == z })?.symbol else { return nil }
            return (sym, (m / total) * 100.0)
        }
    }

    var molecularPropertiesSummary: (vsepr: String?, hybridization: String?, polarity: String, dipoleDebye: Double) {
        guard !atoms.isEmpty else { return (nil, nil, "Nonpolar", 0.0) }
        var netDipole = SIMD3<Double>(0, 0, 0)
        for b in bonds {
            guard let a1 = atoms.first(where: { $0.id == b.fromAtomID }),
                  let a2 = atoms.first(where: { $0.id == b.toAtomID }) else { continue }
            let en1 = a1.element?.properties?.electronegativity ?? 2.2
            let en2 = a2.element?.properties?.electronegativity ?? 2.2
            let diff = en2 - en1
            let v = SIMD3<Double>(Double(a2.position.x - a1.position.x), Double(a2.position.y - a1.position.y), Double(a2.z - a1.z))
            let len = simd_length(v)
            if len > 1e-4 {
                netDipole += (v / len) * diff
            }
        }
        let dipoleD = simd_length(netDipole) * 1.45
        let polarity = dipoleD > 0.25 ? String(format: "Polar (μ ≈ %.2f D)", dipoleD) : "Nonpolar (μ ≈ 0.00 D)"

        var bestAtom: MoleculeAtom?
        var bestDeg = 0
        for a in atoms where a.atomicNumber != 1 {
            let deg = bonds.filter { $0.fromAtomID == a.id || $0.toAtomID == a.id }.count
            if deg > bestDeg {
                bestDeg = deg
                bestAtom = a
            }
        }
        guard let center = bestAtom, bestDeg >= 1 else {
            return (nil, nil, polarity, dipoleD)
        }
        let totalOrder = bondOrderSum(for: center.id)
        let ve = center.element?.valenceElectrons ?? 4
        let lp = max(0, (ve - totalOrder) / 2)
        let steric = bestDeg + lp
        let hyb: String? = {
            switch steric {
            case 2: return "sp"
            case 3: return "sp²"
            case 4: return "sp³"
            case 5: return "sp³d"
            case 6: return "sp³d²"
            default: return nil
            }
        }()
        let vsepr: String? = {
            switch (bestDeg, lp) {
            case (2, 0), (2, 3): return "AX₂ • Linear (180°)"
            case (2, 1): return "AX₂E • Bent (~119°)"
            case (2, 2): return "AX₂E₂ • Bent (104.5°)"
            case (3, 0): return "AX₃ • Trigonal Planar (120°)"
            case (3, 1): return "AX₃E • Trigonal Pyramidal (107°)"
            case (3, 2): return "AX₃E₂ • T-shaped (90°)"
            case (4, 0): return "AX₄ • Tetrahedral (109.5°)"
            case (4, 1): return "AX₄E • Seesaw"
            case (4, 2): return "AX₄E₂ • Square Planar (90°)"
            case (5, 0): return "AX₅ • Trigonal Bipyramidal"
            case (5, 1): return "AX₅E • Square Pyramidal"
            case (6, 0): return "AX₆ • Octahedral (90°)"
            case (6, _): return "AX₆E • Distorted Octahedral"
            default: return nil
            }
        }()
        return (vsepr, hyb, polarity, dipoleD)
    }

    var measurementReadout: String? {
        guard isMeasuringMode else { return nil }
        if measuredAtomIDs.isEmpty {
            return "Measure: Click 2 atoms for bond length (Å) or 3 atoms for angle (°)"
        }
        if measuredAtomIDs.count == 1 {
            let sym = atoms.first(where: { $0.id == measuredAtomIDs[0] })?.element?.symbol ?? "?"
            return "Measure: Selected \(sym) — click 2nd atom for distance"
        }
        if measuredAtomIDs.count == 2,
           let a = atoms.first(where: { $0.id == measuredAtomIDs[0] }),
           let b = atoms.first(where: { $0.id == measuredAtomIDs[1] }) {
            let dx = Double(b.position.x - a.position.x)
            let dy = Double(b.position.y - a.position.y)
            let dz = Double(b.z - a.z)
            let distA = sqrt(dx*dx + dy*dy + dz*dz) / 72.0 * 1.54
            let sA = a.element?.symbol ?? "?"
            let sB = b.element?.symbol ?? "?"
            return String(format: "Distance %@–%@ = %.2f Å (click 3rd atom for angle)", sA, sB, distA)
        }
        if measuredAtomIDs.count >= 3,
           let a = atoms.first(where: { $0.id == measuredAtomIDs[0] }),
           let b = atoms.first(where: { $0.id == measuredAtomIDs[1] }),
           let c = atoms.first(where: { $0.id == measuredAtomIDs[2] }) {
            let v1 = SIMD3<Double>(Double(a.position.x - b.position.x), Double(a.position.y - b.position.y), Double(a.z - b.z))
            let v2 = SIMD3<Double>(Double(c.position.x - b.position.x), Double(c.position.y - b.position.y), Double(c.z - b.z))
            let l1 = simd_length(v1), l2 = simd_length(v2)
            guard l1 > 1e-4 && l2 > 1e-4 else { return nil }
            let cosT = min(max(simd_dot(v1, v2) / (l1 * l2), -1.0), 1.0)
            let deg = acos(cosT) * 180.0 / .pi
            return String(format: "Angle ∠(%@–%@–%@) = %.1f°", a.element?.symbol ?? "?", b.element?.symbol ?? "?", c.element?.symbol ?? "?", deg)
        }
        return nil
    }

    var xyzString: String {
        var lines: [String] = ["\(atoms.count)", activeIsomerName ?? molecularFormula]
        let scale = 1.54 / 72.0
        let cx = atoms.map { Double($0.position.x) }.reduce(0, +) / Double(max(atoms.count, 1))
        let cy = atoms.map { Double($0.position.y) }.reduce(0, +) / Double(max(atoms.count, 1))
        let cz = atoms.map { Double($0.z) }.reduce(0, +) / Double(max(atoms.count, 1))
        for a in atoms {
            let sym = a.element?.symbol ?? "X"
            let x = (Double(a.position.x) - cx) * scale
            let y = (Double(a.position.y) - cy) * scale
            let z = (Double(a.z) - cz) * scale
            lines.append(String(format: "%-3s %10.5f %10.5f %10.5f", (sym as NSString).utf8String!, x, y, z))
        }
        return lines.joined(separator: "\n")
    }

    init() {
        loadPreset(.methane, in: CGSize(width: 680, height: 520))
    }

    var molecularFormula: String {
        guard !atoms.isEmpty else { return "Empty Canvas" }
        var counts: [Int: Int] = [:]
        for atom in atoms {
            counts[atom.atomicNumber, default: 0] += 1
        }

        let elementsByNumber = Dictionary(uniqueKeysWithValues: ElementData.all.map { ($0.atomicNumber, $0) })
        let orderedNumbers: [Int]

        if counts[6] != nil {
            // Hill system for carbon-containing molecules: C first, H second, then alphabetical
            var list: [Int] = [6]
            if counts[1] != nil { list.append(1) }
            let rest = counts.keys
                .filter { $0 != 6 && $0 != 1 }
                .sorted { (elementsByNumber[$0]?.symbol ?? "") < (elementsByNumber[$1]?.symbol ?? "") }
            list.append(contentsOf: rest)
            orderedNumbers = list
        } else {
            // Inorganic IUPAC-style ordering:
            // Central / less electronegative / non-terminal element first, O & halogens last.
            // Special hydride convention: NH3, PH3, AsH3, BH3, SiH4 put central element before H,
            // while H2O, H2S, HF, HCl, HBr, HI put H before chalcogens/halogens.
            let hydridesCentralBeforeH: Set<Int> = [5, 13, 14, 7, 15, 31, 32, 33, 49, 50, 51, 83]
            let hasOnlyCentralAndH = counts.count == 2 && counts[1] != nil
            let nonHNumbers = counts.keys.filter { $0 != 1 }

            if hasOnlyCentralAndH, let other = nonHNumbers.first, hydridesCentralBeforeH.contains(other) {
                orderedNumbers = [other, 1]
            } else {
                orderedNumbers = counts.keys.sorted { a, b in
                    formulaSortRank(a, counts: counts, elements: elementsByNumber) < formulaSortRank(b, counts: counts, elements: elementsByNumber)
                }
            }
        }

        let subscriptDigits: [Character: Character] = [
            "0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄",
            "5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉"
        ]

        return orderedNumbers.compactMap { num in
            guard let symbol = elementsByNumber[num]?.symbol else { return nil }
            let count = counts[num] ?? 1
            if count == 1 { return symbol }
            let sub = String(String(count).map { subscriptDigits[$0] ?? $0 })
            return symbol + sub
        }.joined()
    }

    private func formulaSortRank(
        _ atomicNumber: Int,
        counts: [Int: Int],
        elements: [Int: ChemicalElement]
    ) -> (Int, Double, String) {
        let el = elements[atomicNumber]
        let en = el?.properties?.electronegativity ?? 2.0
        let symbol = el?.symbol ?? ""

        // Halogens & Oxygen always go toward the end (unless there are only halogens/oxygen, in which case lower EN goes first, e.g. ClF3, OF2)
        let isHalogen = [9, 17, 35, 53, 85].contains(atomicNumber)
        let isOxygen = atomicNumber == 8
        let isHydrogen = atomicNumber == 1
        let isNobleGas = el?.category == .nobleGas

        if isNobleGas {
            // Noble gases like Xe in XeF6 / XeO3 are always the central atom (first)
            return (0, 0.0, symbol)
        }
        if isHydrogen {
            // H before O and halogens (H2O, HCl, HF)
            return (1, 2.2, symbol)
        }
        if isOxygen {
            return (3, en, symbol)
        }
        if isHalogen {
            // In oxoacids like HClO4, HBrO3, HIO4, the central halogen precedes O
            if counts[1] != nil && counts[8] != nil && atomicNumber != 9 {
                return (2, en, symbol)
            }
            return (4, en, symbol)
        }
        // Metals, metalloids, B, Si, P, S, N, etc.
        return (1, en, symbol)
    }

    @discardableResult
    func addAtom(atomicNumber: Int, at point: CGPoint, z: CGFloat = 0, autoBond: Bool = true) -> MoleculeAtom {
        var finalPoint = point
        var finalZ = z
        var nearestNeighbor: MoleculeAtom?

        if autoBond, !atoms.isEmpty {
            let maxBondDistance: CGFloat = 190
            let sortedNeighbors = atoms
                .map { atom -> (MoleculeAtom, CGFloat) in
                    let dx = atom.position.x - point.x
                    let dy = atom.position.y - point.y
                    let dz = atom.z - z
                    return (atom, sqrt(dx * dx + dy * dy + dz * dz))
                }
                .filter { $0.1 <= maxBondDistance }
                .sorted { $0.1 < $1.1 }

            if let nearest = sortedNeighbors.first?.0 {
                nearestNeighbor = nearest
                let r1 = nearest.element?.visualAtomRadius ?? 22
                let r2 = ElementData.all.first(where: { $0.atomicNumber == atomicNumber })?.visualAtomRadius ?? 22
                let minDist = (r1 + r2) * 1.45 + 36
                let dx = point.x - nearest.position.x
                let dy = point.y - nearest.position.y
                let dz = z - nearest.z
                let dist = sqrt(dx * dx + dy * dy + dz * dz)
                if dist < minDist {
                    if dist > 0.01 {
                        let scale = minDist / dist
                        finalPoint = CGPoint(
                            x: nearest.position.x + dx * scale,
                            y: nearest.position.y + dy * scale
                        )
                        finalZ = nearest.z + dz * scale
                    } else {
                        let angle = CGFloat.random(in: 0..<(2 * .pi))
                        finalPoint = CGPoint(
                            x: nearest.position.x + cos(angle) * minDist,
                            y: nearest.position.y + sin(angle) * minDist
                        )
                        finalZ = nearest.z + CGFloat.random(in: -24...24)
                    }
                }
            }
        }

        let newAtom = MoleculeAtom(atomicNumber: atomicNumber, position: finalPoint, z: finalZ)
        if let nearest = nearestNeighbor {
            let remVal = remainingRealValence(for: nearest.id)
            let bondOrder: BondOrder = ((atomicNumber == 8 && [6, 7, 15, 16].contains(nearest.atomicNumber) && remVal >= 2) ||
                                        (nearest.atomicNumber == 8 && [6, 7, 15, 16].contains(atomicNumber) && remVal >= 2)) ? .double : .single
            bonds.append(MoleculeBond(fromAtomID: nearest.id, toAtomID: newAtom.id, order: bondOrder))
        }

        atoms.append(newAtom)
        selectedAtomID = newAtom.id
        return newAtom
    }

    /// Adds an atom from the Periodic Table Palette and automatically arranges the molecule into its 3D VSEPR geometry
    func addAtomWithVSEPR(atomicNumber: Int) {
        pushUndoSnapshot()
        validationMessage = nil
        activeIsomerName = nil
        let cx = max(canvasSize.width * 0.5, 260)
        let cy = max(canvasSize.height * 0.5, 220)
        let newAtom = MoleculeAtom(atomicNumber: atomicNumber, position: CGPoint(x: cx, y: cy), z: 0)
        atoms.append(newAtom)
        selectedAtomID = newAtom.id
        arrangeVSEPR(preserveExistingBonds: false)
    }

    /// Arranges all atoms using 3D VSEPR geometry. When `preserveExistingBonds` is true and
    /// the current bond graph is already connected and chemically valid, preserves user-edited connectivity.
    func arrangeVSEPR(preserveExistingBonds: Bool = false) {
        guard !atoms.isEmpty else { return }
        validationMessage = nil
        let cx = max(canvasSize.width * 0.5, 260)
        let cy = max(canvasSize.height * 0.5, 220)

        if atoms.count == 1 {
            atoms[0].position = CGPoint(x: cx, y: cy)
            atoms[0].z = 0
            bonds.removeAll()
            return
        }

        if preserveExistingBonds && isCurrentGraphValidAndConnected {
            embedCurrentBondsIn3D(cx: cx, cy: cy)
            return
        }

        if atoms.count == 2 {
            let r1 = atoms[0].element?.visualAtomRadius ?? 22
            let r2 = atoms[1].element?.visualAtomRadius ?? 22
            let bondLen = max(92, (r1 + r2) * 1.45 + 38)
            atoms[0].position = CGPoint(x: cx - bondLen * 0.5, y: cy)
            atoms[0].z = 0
            atoms[1].position = CGPoint(x: cx + bondLen * 0.5, y: cy)
            atoms[1].z = 0
            let order = inferredDiatomicBondOrder(atoms[0].atomicNumber, atoms[1].atomicNumber)
            bonds = [MoleculeBond(fromAtomID: atoms[0].id, toAtomID: atoms[1].id, order: order)]
            return
        }

        // Check for P4O10 / P4O6 adamantane-like cage geometry
        let pIndices = atoms.indices.filter { atoms[$0].atomicNumber == 15 }
        let oIndices = atoms.indices.filter { atoms[$0].atomicNumber == 8 }
        if pIndices.count == 4 && (oIndices.count == 10 || oIndices.count == 6) && atoms.count == pIndices.count + oIndices.count {
            arrangePhosphorusOxideCage(pIndices: pIndices, oIndices: oIndices, cx: cx, cy: cy)
            return
        }

        // Check for single-center inorganic oxoacids (e.g. H2SO4, H3PO4, HNO3, HClO4, H2SO3, H2CO3)
        if arrangeInorganicOxoacidIfApplicable(cx: cx, cy: cy) {
            return
        }

        // Check for binary inorganic compounds with >= 2 cation/metal centers (e.g. Al2O3, Fe2O3, V2O5, Fe3O4, N2O4, Na2O, Mg3N2)
        if arrangeInorganicBinaryIfApplicable(cx: cx, cy: cy) {
            return
        }

        // Use valence-aware organic / multi-center builder whenever there are >= 2 multivalent centers
        // (excluding noble-gas compounds and simple single-center oxo/chalcogen species like CO2, SO2, SO3, CH2O).
        if shouldUseMultiCenterOrganicBuilder() {
            arrangeOrganicAndMultiCenterMolecule(cx: cx, cy: cy)
            return
        }

        // Single-center VSEPR: prefer multivalent/less-electronegative/heavier non-H, non-F atom
        let centralIndex = chooseCentralAtomIndex()
        let centralAtom = atoms[centralIndex]
        let terminalIndices = atoms.indices.filter { $0 != centralIndex }
        let terminalCount = terminalIndices.count

        // Place central atom at origin
        atoms[centralIndex].position = CGPoint(x: cx, y: cy)
        atoms[centralIndex].z = 0

        // Estimate lone pairs on central atom for VSEPR steric number
        let centralVE = centralAtom.element?.valenceElectrons ?? 4
        let neededElectrons = terminalIndices.reduce(0) { sum, idx in
            sum + terminalElectronsNeeded(atoms[idx].atomicNumber, centralIsCarbonOrNitrogen: centralAtom.atomicNumber == 6 || centralAtom.atomicNumber == 7)
        }
        let lonePairs = max(0, (centralVE - neededElectrons) / 2)

        let unitVectors = vseprUnitVectors(bondedCount: terminalCount, lonePairs: lonePairs)
        let rCentral = centralAtom.element?.visualAtomRadius ?? 24

        var newBonds: [MoleculeBond] = []
        for (i, termIdx) in terminalIndices.enumerated() {
            let dir = unitVectors[i]
            let rTerm = atoms[termIdx].element?.visualAtomRadius ?? 18
            let order = inferredCentralBondOrder(
                central: centralAtom.atomicNumber,
                terminal: atoms[termIdx].atomicNumber,
                bondedCount: terminalCount
            )
            let bondScale: CGFloat = order == .double ? 0.90 : (order == .triple ? 0.84 : 1.0)
            let bondLen = max(92, ((rCentral + rTerm) * 1.50 + 38) * bondScale)

            atoms[termIdx].position = CGPoint(
                x: cx + CGFloat(dir.x) * bondLen,
                y: cy + CGFloat(dir.y) * bondLen
            )
            atoms[termIdx].z = CGFloat(dir.z) * bondLen

            newBonds.append(MoleculeBond(fromAtomID: centralAtom.id, toAtomID: atoms[termIdx].id, order: order))
        }
        bonds = newBonds
    }

    /// Determines whether the molecule should use the valence-aware organic/multi-center builder
    /// instead of single-center VSEPR.
    private func shouldUseMultiCenterOrganicBuilder() -> Bool {
        if atoms.contains(where: { $0.element?.category == .nobleGas }) {
            return false
        }

        let multivalent = atoms.indices.filter { isMultivalentCenter($0) }
        guard multivalent.count >= 2 else { return false }

        let carbonCount = atoms.filter { $0.atomicNumber == 6 }.count
        if carbonCount >= 2 {
            return true
        }

        // Single-center inorganic/simple species (e.g. CO2, SO2, SO3, CH2O, COCl2, POCl3, SOCl2, SO2Cl2):
        // If there is 1 non-oxygen center and no H, check against its real hypervalent capacity.
        let nonOCenters = atoms.indices.filter { isMultivalentCenter($0) && atoms[$0].atomicNumber != 8 }
        let hCount = atoms.filter { $0.atomicNumber == 1 }.count
        let monovalentCount = atoms.filter { isMonovalentTerminal($0.atomicNumber) }.count
        let divalentChalcogenCount = atoms.filter { $0.atomicNumber == 8 || $0.atomicNumber == 16 }.count

        if nonOCenters.count == 1 && carbonCount <= 1 && hCount == 0 {
            let centerAtom = atoms[nonOCenters[0]]
            let oCount = atoms.filter { $0.atomicNumber == 8 }.count
            let sOtherCount = (centerAtom.atomicNumber == 16) ? 0 : atoms.filter { $0.atomicNumber == 16 }.count
            let maxCap = maxRealValence(for: centerAtom)
            if monovalentCount + (oCount + sOtherCount) * 2 <= maxCap {
                return false
            }
        }

        let highValenceCenters = atoms.indices.filter { (atoms[$0].element?.typicalValence ?? 1) >= 3 }
        if highValenceCenters.count == 1 && carbonCount <= 1 {
            let centerValence = atoms[highValenceCenters[0]].element?.typicalValence ?? 4
            if monovalentCount == 0 && divalentChalcogenCount >= 1 {
                return false
            }
            if monovalentCount + divalentChalcogenCount * 2 <= centerValence {
                return false
            }
        }

        return true
    }

    /// Arranges single-center inorganic oxoacids (H2SO4, H3PO4, HNO3, HClO4, H2CO3, etc.)
    private func arrangeInorganicOxoacidIfApplicable(cx: CGFloat, cy: CGFloat) -> Bool {
        let hIndices = atoms.indices.filter { atoms[$0].atomicNumber == 1 }
        let oIndices = atoms.indices.filter { atoms[$0].atomicNumber == 8 }
        let otherIndices = atoms.indices.filter { atoms[$0].atomicNumber != 1 && atoms[$0].atomicNumber != 8 }
        guard otherIndices.count == 1,
              oIndices.count >= 2,
              !hIndices.isEmpty,
              hIndices.count <= oIndices.count else {
            return false
        }

        let centralIdx = otherIndices[0]
        let centralZ = atoms[centralIdx].atomicNumber
        let allowedCenters: Set<Int> = [5, 6, 7, 14, 15, 16, 17, 24, 25, 33, 34, 35, 51, 52, 53]
        guard allowedCenters.contains(centralZ) else { return false }

        var adj: [Int: [(Int, BondOrder)]] = [:]
        var remaining = maxRealValence(for: atoms[centralIdx])

        func addEdge(_ a: Int, _ b: Int, _ order: BondOrder) {
            adj[a, default: []].append((b, order))
            adj[b, default: []].append((a, order))
        }

        // Attach H atoms to separate O atoms first (OH groups)
        let ohCount = hIndices.count
        for i in 0..<ohCount {
            let oIdx = oIndices[i]
            let hIdx = hIndices[i]
            addEdge(centralIdx, oIdx, .single)
            addEdge(oIdx, hIdx, .single)
            remaining -= 1
        }

        // Attach remaining unprotonated O atoms as =O when valence allows, else -O
        let oxoStart = ohCount
        for i in oxoStart..<oIndices.count {
            let oIdx = oIndices[i]
            let remainingOxos = oIndices.count - i - 1
            let order: BondOrder = (remaining - 2 >= remainingOxos) ? .double : .single
            addEdge(centralIdx, oIdx, order)
            remaining -= order.rawValue
        }

        var newBonds: [MoleculeBond] = []
        for (u, neighbors) in adj {
            for (v, order) in neighbors where u < v {
                newBonds.append(MoleculeBond(fromAtomID: atoms[u].id, toAtomID: atoms[v].id, order: order))
            }
        }
        bonds = newBonds
        embedGraphIn3D(adj: adj, root: centralIdx, cx: cx, cy: cy)
        return true
    }

    /// Arranges binary inorganic compounds with >= 2 electropositive centers (e.g. Al2O3, Fe2O3, V2O5, Fe3O4, N2O4, Na2O, Mg3N2)
    /// so oxygens/chalcogens/nitrides bridge metal centers instead of forming erroneous M-M or O-O bonds.
    private func arrangeInorganicBinaryIfApplicable(cx: CGFloat, cy: CGFloat) -> Bool {
        let distinctZ = Set(atoms.map { $0.atomicNumber })
        guard distinctZ.count == 2, !distinctZ.contains(6) else { return false }
        if distinctZ.contains(1) { return false }

        let chalcogens: Set<Int> = [8, 16, 34, 52]
        let pnictogens: Set<Int> = [7, 15, 33]
        let halogens: Set<Int> = [9, 17, 35, 53]

        let sortedZ = distinctZ.sorted { z1, z2 in
            let h1 = halogens.contains(z1) ? 1 : 0
            let h2 = halogens.contains(z2) ? 1 : 0
            if h1 != h2 { return h1 < h2 }
            let en1 = ElementData.all.first(where: { $0.atomicNumber == z1 })?.properties?.electronegativity ?? 2.0
            let en2 = ElementData.all.first(where: { $0.atomicNumber == z2 })?.properties?.electronegativity ?? 2.0
            return en1 < en2
        }
        let catZ = sortedZ[0]
        let anZ = sortedZ[1]
        let catIndices = atoms.indices.filter { atoms[$0].atomicNumber == catZ }
        let anIndices = atoms.indices.filter { atoms[$0].atomicNumber == anZ }

        guard catIndices.count >= 2, !anIndices.isEmpty else { return false }

        var adj: [Int: [(Int, BondOrder)]] = [:]
        func addEdge(_ a: Int, _ b: Int, _ order: BondOrder) {
            adj[a, default: []].append((b, order))
            adj[b, default: []].append((a, order))
        }

        if chalcogens.contains(anZ) {
            if catZ == 7 && catIndices.count == 2 && anIndices.count == 4 {
                addEdge(catIndices[0], catIndices[1], .single)
                addEdge(catIndices[0], anIndices[0], .double)
                addEdge(catIndices[0], anIndices[1], .double)
                addEdge(catIndices[1], anIndices[2], .double)
                addEdge(catIndices[1], anIndices[3], .double)
            } else {
                let bridgesNeeded = min(catIndices.count - 1, anIndices.count)
                for i in 0..<bridgesNeeded {
                    let bridgeO = anIndices[i]
                    addEdge(catIndices[i], bridgeO, .single)
                    addEdge(bridgeO, catIndices[i + 1], .single)
                }
                if bridgesNeeded < catIndices.count - 1, let firstO = anIndices.first {
                    for i in (bridgesNeeded + 1)..<catIndices.count {
                        addEdge(catIndices[i], firstO, .single)
                    }
                }
                let remainingOs = Array(anIndices.dropFirst(bridgesNeeded))
                let orderedCats: [Int] = catIndices.count > 2
                    ? ([catIndices.first!, catIndices.last!] + Array(catIndices.dropFirst().dropLast()))
                    : catIndices
                for (idx, termO) in remainingOs.enumerated() {
                    let host = orderedCats[idx % orderedCats.count]
                    addEdge(host, termO, .double)
                }
            }
        } else if pnictogens.contains(anZ) {
            let bridges = min(catIndices.count - 1, anIndices.count)
            for i in 0..<bridges {
                addEdge(catIndices[i], anIndices[i], .single)
                addEdge(anIndices[i], catIndices[i + 1], .single)
            }
            if bridges < catIndices.count - 1, let firstAn = anIndices.first {
                for i in (bridges + 1)..<catIndices.count {
                    addEdge(catIndices[i], firstAn, .single)
                }
            }
            for i in bridges..<anIndices.count {
                addEdge(catIndices[i % catIndices.count], anIndices[i], .single)
            }
        } else if halogens.contains(anZ) {
            if catIndices.count == 2 && anIndices.count >= 4 {
                addEdge(catIndices[0], anIndices[0], .single)
                addEdge(catIndices[1], anIndices[0], .single)
                addEdge(catIndices[0], anIndices[1], .single)
                addEdge(catIndices[1], anIndices[1], .single)
                for (idx, hal) in anIndices.dropFirst(2).enumerated() {
                    addEdge(catIndices[idx % 2], hal, .single)
                }
            } else {
                for i in 0..<(catIndices.count - 1) {
                    addEdge(catIndices[i], catIndices[i + 1], .single)
                }
                for (idx, hal) in anIndices.enumerated() {
                    addEdge(catIndices[idx % catIndices.count], hal, .single)
                }
            }
        } else {
            return false
        }

        var newBonds: [MoleculeBond] = []
        for (u, neighbors) in adj {
            for (v, order) in neighbors where u < v {
                newBonds.append(MoleculeBond(fromAtomID: atoms[u].id, toAtomID: atoms[v].id, order: order))
            }
        }
        bonds = newBonds
        embedGraphIn3D(adj: adj, root: catIndices[0], cx: cx, cy: cy)
        return true
    }

    private func isMonovalentTerminal(_ atomicNumber: Int) -> Bool {
        [1, 9, 17, 35, 53, 85].contains(atomicNumber)
    }

    private func isMultivalentCenter(_ idx: Int) -> Bool {
        let z = atoms[idx].atomicNumber
        return !isMonovalentTerminal(z) && (atoms[idx].element?.typicalValence ?? 1) >= 2
    }

    /// Arranges P₄O₁₀ or P₄O₆ in its true 3D tetrahedral-cage (adamantane-like Td) geometry
    private func arrangePhosphorusOxideCage(pIndices: [Int], oIndices: [Int], cx: CGFloat, cy: CGFloat) {
        let s = 1.0 / sqrt(3.0)
        let pDirs: [SIMD3<Double>] = [
            SIMD3(s, s, s),
            SIMD3(s, -s, -s),
            SIMD3(-s, s, -s),
            SIMD3(-s, -s, s)
        ]
        let rP = 114.0
        for (k, pIdx) in pIndices.enumerated() {
            let v = pDirs[k] * rP
            atoms[pIdx].position = CGPoint(x: cx + CGFloat(v.x), y: cy + CGFloat(v.y))
            atoms[pIdx].z = CGFloat(v.z)
        }

        var newBonds: [MoleculeBond] = []
        let edges: [(Int, Int)] = [(0, 1), (0, 2), (0, 3), (1, 2), (1, 3), (2, 3)]
        let rBridge = 114.0

        for (edgeIdx, (a, b)) in edges.enumerated() where edgeIdx < oIndices.count {
            let oIdx = oIndices[edgeIdx]
            let midDir = simd_normalize(pDirs[a] + pDirs[b])
            let v = midDir * rBridge
            atoms[oIdx].position = CGPoint(x: cx + CGFloat(v.x), y: cy + CGFloat(v.y))
            atoms[oIdx].z = CGFloat(v.z)

            newBonds.append(MoleculeBond(fromAtomID: atoms[pIndices[a]].id, toAtomID: atoms[oIdx].id, order: .single))
            newBonds.append(MoleculeBond(fromAtomID: atoms[pIndices[b]].id, toAtomID: atoms[oIdx].id, order: .single))
        }

        let rTerm = rP + 96.0
        for k in 0..<4 {
            let oListIdx = 6 + k
            guard oListIdx < oIndices.count else { break }
            let oIdx = oIndices[oListIdx]
            let v = pDirs[k] * rTerm
            atoms[oIdx].position = CGPoint(x: cx + CGFloat(v.x), y: cy + CGFloat(v.y))
            atoms[oIdx].z = CGFloat(v.z)

            newBonds.append(MoleculeBond(fromAtomID: atoms[pIndices[k]].id, toAtomID: atoms[oIdx].id, order: .double))
        }

        bonds = newBonds
    }

    /// Builds a chemically valid valence-aware covalent graph (open chains, carbonyls, alcohols,
    /// multiple bonds, and aromatic rings when appropriate) and embeds it in 3D using local VSEPR geometry.
    private func arrangeOrganicAndMultiCenterMolecule(cx: CGFloat, cy: CGFloat) {
        let heavyIndices = atoms.indices.filter { isMultivalentCenter($0) }
        let terminalIndices = atoms.indices.filter { !isMultivalentCenter($0) }
        guard !heavyIndices.isEmpty else { return }

        let skeleton = heavyIndices.filter {
            let z = atoms[$0].atomicNumber
            return z != 8 && z != 16 && z != 34 && z != 52
        }.sorted { backbonePriority(atoms[$0].atomicNumber) < backbonePriority(atoms[$1].atomicNumber) }

        let chalcogens = heavyIndices.filter {
            let z = atoms[$0].atomicNumber
            return z == 8 || z == 16 || z == 34 || z == 52
        }

        var remainingValence: [Int: Int] = [:]
        for idx in atoms.indices {
            remainingValence[idx] = max(1, atoms[idx].element?.typicalValence ?? 1)
        }

        var adj: [Int: [(Int, BondOrder)]] = [:]
        func addEdge(_ a: Int, _ b: Int, _ order: BondOrder = .single) {
            adj[a, default: []].append((b, order))
            adj[b, default: []].append((a, order))
            remainingValence[a, default: 0] -= order.rawValue
            remainingValence[b, default: 0] -= order.rawValue
        }

        let totalHeavyValence = heavyIndices.reduce(0) { $0 + (atoms[$1].element?.typicalValence ?? 2) }
        let treeRemaining = totalHeavyValence - 2 * (heavyIndices.count - 1)
        let dou = max(0, (treeRemaining - terminalIndices.count) / 2)

        if skeleton.count == 6 && chalcogens.isEmpty && dou >= 4 && terminalIndices.count <= 6 {
            arrangeAromaticRing(ringIndices: skeleton, terminalIndices: terminalIndices, cx: cx, cy: cy)
            return
        }

        // 1. Build primary skeleton chain (C-C-...-N-...)
        var placedHeavy: [Int] = []
        if !skeleton.isEmpty {
            placedHeavy.append(skeleton[0])
            for i in 1..<skeleton.count {
                let prev = skeleton[i - 1]
                let curr = skeleton[i]
                addEdge(prev, curr, .single)
                placedHeavy.append(curr)
            }
        }

        // 2. Attach chalcogens (O, S) to skeleton atoms with available valence (preferring terminal C first,
        //    so ethanol becomes CH3-CH2-OH and acetic acid becomes CH3-C(=O)-OH instead of O-O peroxides).
        for ch in chalcogens {
            if placedHeavy.isEmpty {
                placedHeavy.append(ch)
            } else {
                let host = placedHeavy.reversed().first(where: { atoms[$0].atomicNumber == 6 && (remainingValence[$0] ?? 0) >= 2 })
                    ?? placedHeavy.reversed().first(where: { atoms[$0].atomicNumber == 6 && (remainingValence[$0] ?? 0) >= 1 })
                    ?? placedHeavy.reversed().first(where: { (remainingValence[$0] ?? 0) >= 2 && skeleton.contains($0) })
                    ?? placedHeavy.reversed().first(where: { (remainingValence[$0] ?? 0) >= 1 && skeleton.contains($0) })
                    ?? placedHeavy.reversed().first(where: { (remainingValence[$0] ?? 0) >= 1 })
                    ?? placedHeavy.last!
                addEdge(host, ch, .single)
                placedHeavy.append(ch)
            }
        }

        // 3. Upgrade single bonds to double/triple bonds when the molecule is unsaturated
        var currentRemaining = heavyIndices.reduce(0) { $0 + max(0, remainingValence[$1] ?? 0) }
        var safety = 0
        while currentRemaining - terminalIndices.count >= 2 && safety < 20 {
            safety += 1
            var bestEdge: (Int, Int, Int)? = nil

            for u in heavyIndices {
                guard (remainingValence[u] ?? 0) >= 1, let neighbors = adj[u] else { continue }
                for (nIdx, (v, order)) in neighbors.enumerated() where u < v && order != .triple {
                    guard (remainingValence[v] ?? 0) >= 1 else { continue }
                    let zU = atoms[u].atomicNumber
                    let zV = atoms[v].atomicNumber
                    var prio = 10
                    if (zU == 6 && zV == 8) || (zU == 8 && zV == 6) {
                        prio = 100
                    } else if (zU == 6 && zV == 7) || (zU == 7 && zV == 6) {
                        prio = 80
                    } else if zU == 6 && zV == 6 {
                        prio = 60
                    }
                    if order == .single { prio += 15 }

                    if bestEdge == nil || prio > bestEdge!.2 {
                        bestEdge = (u, nIdx, prio)
                    }
                }
            }

            guard let (u, nIdx, _) = bestEdge,
                  let (v, oldOrder) = adj[u]?[nIdx],
                  let nextOrder = oldOrder.next else {
                break
            }

            adj[u]?[nIdx].1 = nextOrder
            if let revIdx = adj[v]?.firstIndex(where: { $0.0 == u }) {
                adj[v]?[revIdx].1 = nextOrder
            }
            remainingValence[u, default: 0] -= 1
            remainingValence[v, default: 0] -= 1
            currentRemaining -= 2
        }

        // 4. Attach monovalent terminal atoms (H, F, Cl, Br, I) strictly respecting remainingValence
        for tIdx in terminalIndices {
            let host = heavyIndices.first(where: { (remainingValence[$0] ?? 0) > 0 && atoms[$0].atomicNumber == 6 })
                ?? heavyIndices.first(where: { (remainingValence[$0] ?? 0) > 0 })
                ?? heavyIndices.min(by: { (adj[$0]?.count ?? 0) < (adj[$1]?.count ?? 0) })!
            addEdge(host, tIdx, .single)
        }

        // 5. Convert adjacency list into MoleculeBond array
        var newBonds: [MoleculeBond] = []
        for (u, neighbors) in adj {
            for (v, order) in neighbors where u < v {
                newBonds.append(MoleculeBond(fromAtomID: atoms[u].id, toAtomID: atoms[v].id, order: order))
            }
        }
        bonds = newBonds

        // 6. Embed the molecular graph in 3D using local VSEPR geometry + BFS tree traversal
        embedGraphIn3D(adj: adj, root: placedHeavy.first ?? heavyIndices[0], cx: cx, cy: cy)
    }

    private func backbonePriority(_ atomicNumber: Int) -> Int {
        switch atomicNumber {
        case 6: return 0
        case 14: return 1
        case 5: return 2
        case 7: return 3
        case 15: return 4
        default: return 5
        }
    }

    /// Arranges a 6-membered planar aromatic ring (e.g. Benzene C6H6) with alternating double/single bonds
    private func arrangeAromaticRing(ringIndices: [Int], terminalIndices: [Int], cx: CGFloat, cy: CGFloat) {
        let ringRadius: CGFloat = 94
        let hRadius: CGFloat = 172

        for (i, atomIdx) in ringIndices.enumerated() {
            let angle = CGFloat(i) * (.pi / 3) - (.pi / 2)
            atoms[atomIdx].position = CGPoint(x: cx + cos(angle) * ringRadius, y: cy + sin(angle) * ringRadius)
            atoms[atomIdx].z = 0
        }

        var newBonds: [MoleculeBond] = []
        for i in 0..<ringIndices.count {
            let next = (i + 1) % ringIndices.count
            let order: BondOrder = (i % 2 == 0) ? .double : .single
            newBonds.append(MoleculeBond(fromAtomID: atoms[ringIndices[i]].id, toAtomID: atoms[ringIndices[next]].id, order: order))
        }

        for (i, tIdx) in terminalIndices.enumerated() where i < ringIndices.count {
            let angle = CGFloat(i) * (.pi / 3) - (.pi / 2)
            atoms[tIdx].position = CGPoint(x: cx + cos(angle) * hRadius, y: cy + sin(angle) * hRadius)
            atoms[tIdx].z = 0
            newBonds.append(MoleculeBond(fromAtomID: atoms[ringIndices[i]].id, toAtomID: atoms[tIdx].id, order: .single))
        }

        bonds = newBonds
    }

    /// Embeds a connected molecular graph in 3D by walking a BFS spanning tree and applying
    /// local VSEPR bond angles & staggered/coplanar dihedral orientation at each multivalent center.
    private func embedGraphIn3D(adj: [Int: [(Int, BondOrder)]], root: Int, cx: CGFloat, cy: CGFloat) {
        var coords: [Int: SIMD3<Double>] = [root: SIMD3<Double>(0, 0, 0)]
        var parentMap: [Int: Int] = [:]
        var queue: [Int] = [root]
        var visited: Set<Int> = [root]

        func bondLength(_ a: Int, _ b: Int, _ order: BondOrder) -> Double {
            let rA = Double(atoms[a].element?.visualAtomRadius ?? 22)
            let rB = Double(atoms[b].element?.visualAtomRadius ?? 18)
            if order == .coordination {
                return max(115.0, (rA + rB) * 1.65 + 48.0)
            }
            let scale = order == .double ? 0.90 : (order == .triple ? 0.84 : 1.0)
            return max(84.0, ((rA + rB) * 1.45 + 34.0) * scale)
        }

        while !queue.isEmpty {
            let u = queue.removeFirst()
            let neighbors = adj[u] ?? []
            guard !neighbors.isEmpty else { continue }

            let totalOrder = neighbors.reduce(0) { $0 + $1.1.rawValue }
            let ve = atoms[u].element?.valenceElectrons ?? 4
            let lonePairs = max(0, (ve - totalOrder) / 2)
            let vseprDirs = vseprUnitVectors(bondedCount: neighbors.count, lonePairs: lonePairs)

            if let parent = parentMap[u] {
                let incoming = simd_normalize(coords[parent]! - coords[u]!)
                let children = neighbors.filter { $0.0 != parent }
                let sortedChildren = children.sorted { a, b in
                    isMultivalentCenter(a.0) && !isMultivalentCenter(b.0)
                }

                let refAxis: SIMD3<Double>
                if let gp = parentMap[parent], let gpPos = coords[gp] {
                    let prevDir = coords[parent]! - gpPos
                    let perp = prevDir - incoming * simd_dot(prevDir, incoming)
                    if simd_length(perp) > 0.01 {
                        refAxis = simd_normalize(perp)
                    } else {
                        refAxis = arbitraryPerp(to: incoming)
                    }
                } else {
                    refAxis = arbitraryPerp(to: incoming)
                }

                let alignedDirs = alignVSEPRVectors(vseprDirs, toIncoming: incoming, refPerp: refAxis)
                for (i, (childIdx, order)) in sortedChildren.enumerated() {
                    guard !visited.contains(childIdx) else { continue }
                    visited.insert(childIdx)
                    let dir = i + 1 < alignedDirs.count ? alignedDirs[i + 1] : arbitraryPerp(to: incoming)
                    let len = bondLength(u, childIdx, order)
                    coords[childIdx] = coords[u]! + dir * len
                    parentMap[childIdx] = u
                    queue.append(childIdx)
                }
            } else {
                let sortedNeighbors = neighbors.sorted { a, b in
                    isMultivalentCenter(a.0) && !isMultivalentCenter(b.0)
                }
                for (i, (childIdx, order)) in sortedNeighbors.enumerated() {
                    guard !visited.contains(childIdx) else { continue }
                    visited.insert(childIdx)
                    let dir = i < vseprDirs.count ? vseprDirs[i] : SIMD3<Double>(1, 0, 0)
                    let len = bondLength(u, childIdx, order)
                    coords[childIdx] = coords[u]! + dir * len
                    parentMap[childIdx] = u
                    queue.append(childIdx)
                }
            }
        }

        // Run a 3D bond-length + non-bonded steric repulsion relaxation for cyclic molecules
        // or larger acyclic molecules (>= 5 atoms) so chains/branches never fold onto each other.
        var edgeCount = 0
        for (u, neighbors) in adj { edgeCount += neighbors.filter { $0.0 > u }.count }
        let isCyclic = edgeCount >= coords.count
        if isCyclic || coords.count >= 5 {
            var edges: [(Int, Int, Double)] = []
            var bondedPairs: Set<Int> = []
            let nCount = max(atoms.count, 1)
            for (u, neighbors) in adj {
                for (v, order) in neighbors where u < v {
                    edges.append((u, v, bondLength(u, v, order)))
                    bondedPairs.insert(u * nCount + v)
                }
            }
            let indices = Array(coords.keys)
            let iterations = isCyclic ? 110 : 60
            let minNonBonded = isCyclic ? 110.0 : 98.0
            for _ in 0..<iterations {
                var forces: [Int: SIMD3<Double>] = [:]
                for (u, v, targetLen) in edges {
                    guard let pu = coords[u], let pv = coords[v] else { continue }
                    var diff = pv - pu
                    var dist = simd_length(diff)
                    if dist < 1e-4 {
                        let angle = Double((u * 7 + v * 13) % 360) * .pi / 180.0
                        diff = SIMD3<Double>(cos(angle), sin(angle), 0.35)
                        dist = simd_length(diff)
                    }
                    let f = (diff / dist) * ((dist - targetLen) * 0.25)
                    forces[u, default: .zero] += f
                    forces[v, default: .zero] -= f
                }
                for i in 0..<indices.count {
                    for j in (i + 1)..<indices.count {
                        let u = min(indices[i], indices[j])
                        let v = max(indices[i], indices[j])
                        if !isCyclic && bondedPairs.contains(u * nCount + v) { continue }
                        guard let pu = coords[u], let pv = coords[v] else { continue }
                        var diff = pv - pu
                        var dist = simd_length(diff)
                        if dist < 1e-4 {
                            let angle = Double((u * 17 + v * 31) % 360) * .pi / 180.0
                            diff = SIMD3<Double>(cos(angle), sin(angle), 0.45)
                            dist = simd_length(diff)
                        }
                        if dist < minNonBonded {
                            let push = (diff / dist) * ((minNonBonded - dist) * 0.14)
                            forces[u, default: .zero] -= push
                            forces[v, default: .zero] += push
                        }
                    }
                }
                for idx in indices {
                    if let f = forces[idx] { coords[idx]! += f }
                }
            }
        }

        if !coords.isEmpty {
            let sum = coords.values.reduce(SIMD3<Double>(0, 0, 0), +)
            let center = sum / Double(coords.count)
            for (idx, pos) in coords {
                let shifted = pos - center
                atoms[idx].position = CGPoint(x: cx + CGFloat(shifted.x), y: cy + CGFloat(shifted.y))
                atoms[idx].z = CGFloat(shifted.z)
            }
        }
    }

    private func arbitraryPerp(to v: SIMD3<Double>) -> SIMD3<Double> {
        let up = abs(v.z) < 0.9 ? SIMD3<Double>(0, 0, 1) : SIMD3<Double>(1, 0, 0)
        return simd_normalize(simd_cross(v, up))
    }

    private func alignVSEPRVectors(
        _ vectors: [SIMD3<Double>],
        toIncoming incoming: SIMD3<Double>,
        refPerp: SIMD3<Double>
    ) -> [SIMD3<Double>] {
        guard let v0 = vectors.first else { return [] }
        let d0 = simd_normalize(v0)

        let rot1: simd_quatd
        let dot0 = simd_dot(d0, incoming)
        if dot0 > 0.9999 {
            rot1 = simd_quatd(ix: 0, iy: 0, iz: 0, r: 1)
        } else if dot0 < -0.9999 {
            rot1 = simd_quatd(angle: .pi, axis: arbitraryPerp(to: d0))
        } else {
            rot1 = simd_quatd(from: d0, to: incoming)
        }

        var rotated = vectors.map { simd_normalize(rot1.act($0)) }

        if rotated.count >= 2 {
            let v1 = rotated[1]
            let v1Perp = v1 - incoming * simd_dot(v1, incoming)
            if simd_length(v1Perp) > 0.01 {
                let currPerp = simd_normalize(v1Perp)
                let targetPerp = -refPerp
                let cosA = min(max(simd_dot(currPerp, targetPerp), -1.0), 1.0)
                let sinA = simd_dot(incoming, simd_cross(currPerp, targetPerp))
                let twistAngle = atan2(sinA, cosA)
                let rot2 = simd_quatd(angle: twistAngle, axis: incoming)
                rotated = rotated.map { simd_normalize(rot2.act($0)) }
            }
        }

        return rotated
    }

    private func chooseCentralAtomIndex() -> Int {
        var bestIdx = 0
        var bestScore = -Double.infinity

        for (idx, atom) in atoms.enumerated() {
            guard let el = atom.element else { continue }
            var score = 0.0

            // Hydrogen is never central when any other atom exists
            if atom.atomicNumber == 1 {
                score -= 1000
            }
            // Fluorine is almost never central when another non-F/non-H atom exists
            if atom.atomicNumber == 9 {
                score -= 500
            }
            // Count how many times this element appears; unique atoms (count == 1) are usually central
            let sameCount = atoms.filter { $0.atomicNumber == atom.atomicNumber }.count
            if sameCount == 1 {
                score += 200
            } else {
                score -= Double(sameCount) * 15
            }

            // Higher typical valence & lower electronegativity favor being central
            score += Double(el.typicalValence) * 30
            if el.category == .nobleGas {
                // Noble gas paired with F/O (e.g. XeF6, XeF4, XeO3) is central
                score += 250
            }
            let en = el.properties?.electronegativity ?? 2.2
            score -= en * 20

            if score > bestScore {
                bestScore = score
                bestIdx = idx
            }
        }
        return bestIdx
    }

    private func terminalElectronsNeeded(_ atomicNumber: Int, centralIsCarbonOrNitrogen: Bool) -> Int {
        switch atomicNumber {
        case 1, 9, 17, 35, 53, 85:
            return 1
        case 8, 16, 34, 52:
            return 2
        case 7, 15, 33:
            return centralIsCarbonOrNitrogen ? 3 : 1
        default:
            return 1
        }
    }

    private func inferredDiatomicBondOrder(_ a: Int, _ b: Int) -> BondOrder {
        if a == 7 && b == 7 { return .triple } // N2
        if (a == 6 && b == 8) || (a == 8 && b == 6) { return .triple } // CO
        if a == 8 && b == 8 { return .double } // O2
        return .single
    }

    private func inferredCentralBondOrder(central: Int, terminal: Int, bondedCount: Int) -> BondOrder {
        // CO2 (O=C=O), CS2 (S=C=S), CH2O (H2C=O), COCl2 (Cl2C=O), SO2, SO3, POCl3, SO2Cl2, XeO3, XeOF4
        if (central == 6 || central == 14) && (terminal == 8 || terminal == 16) && bondedCount <= 3 {
            return .double
        }
        if (central == 15 || central == 16 || central == 24) && terminal == 8 && bondedCount <= 4 {
            return .double
        }
        if central == 54 && terminal == 8 && bondedCount <= 5 {
            return .double
        }
        return .single
    }

    /// Returns 3D unit vectors for `bondedCount` ligands with `lonePairs` lone pairs under VSEPR
    private func vseprUnitVectors(bondedCount: Int, lonePairs: Int) -> [SIMD3<Double>] {
        switch (bondedCount, lonePairs) {
        case (1, _):
            return [SIMD3(1, 0, 0)]

        case (2, 0):
            // Linear (180°)
            return [SIMD3(-1, 0, 0), SIMD3(1, 0, 0)]

        case (2, 1):
            // Bent (~119°)
            let half = 59.5 * .pi / 180.0
            return [
                SIMD3(-sin(half), cos(half), 0),
                SIMD3(sin(half), cos(half), 0)
            ]

        case (2, 2):
            // Bent (104.5°, e.g. H2O)
            let half = 52.25 * .pi / 180.0
            return [
                SIMD3(-sin(half), cos(half), 0),
                SIMD3(sin(half), cos(half), 0)
            ]

        case (2, 3):
            // Linear (180°, e.g. XeF2)
            return [SIMD3(-1, 0, 0), SIMD3(1, 0, 0)]

        case (3, 0):
            // Trigonal planar (120°)
            return (0..<3).map { i in
                let a = Double(i) * (2 * .pi / 3) - (.pi / 2)
                return SIMD3(cos(a), sin(a), 0)
            }

        case (3, 1):
            // Trigonal pyramidal (~107°, e.g. NH3)
            let tilt = 107.0 * .pi / 180.0
            let coneAngle = .pi - tilt
            let yDown = cos(coneAngle)
            let rHoriz = sin(coneAngle)
            return (0..<3).map { i in
                let a = Double(i) * (2 * .pi / 3) - (.pi / 6)
                return simd_normalize(SIMD3(cos(a) * rHoriz, yDown, sin(a) * rHoriz))
            }

        case (3, 2):
            // T-shaped (90°, e.g. ClF3)
            return [
                SIMD3(0, -1, 0),
                SIMD3(0, 1, 0),
                SIMD3(1, 0, 0)
            ]

        case (4, 0):
            // Tetrahedral (109.5°, e.g. CH4)
            let s = 1.0 / sqrt(3.0)
            return [
                SIMD3(s, s, s),
                SIMD3(s, -s, -s),
                SIMD3(-s, s, -s),
                SIMD3(-s, -s, s)
            ]

        case (4, 1):
            // Seesaw (e.g. SF4)
            let eqAngle = 51.0 * .pi / 180.0
            return [
                SIMD3(0, -1, 0),
                SIMD3(0, 1, 0),
                SIMD3(cos(eqAngle), 0, sin(eqAngle)),
                SIMD3(cos(eqAngle), 0, -sin(eqAngle))
            ]

        case (4, 2):
            // Square planar (90°, e.g. XeF4)
            return [
                SIMD3(1, 0, 0),
                SIMD3(-1, 0, 0),
                SIMD3(0, 0, 1),
                SIMD3(0, 0, -1)
            ]

        case (5, 0):
            // Trigonal bipyramidal (e.g. PCl5)
            var vecs = [SIMD3<Double>(0, -1, 0), SIMD3<Double>(0, 1, 0)]
            for i in 0..<3 {
                let a = Double(i) * (2 * .pi / 3)
                vecs.append(SIMD3(cos(a), 0, sin(a)))
            }
            return vecs

        case (5, 1):
            // Square pyramidal (~85°, e.g. BrF5)
            var vecs = [SIMD3<Double>(0, -1, 0)]
            let tilt = 0.08
            for i in 0..<4 {
                let a = Double(i) * (.pi / 2) + (.pi / 4)
                vecs.append(simd_normalize(SIMD3(cos(a), tilt, sin(a))))
            }
            return vecs

        case (6, 0):
            // Octahedral (90°, e.g. SF6)
            return [
                SIMD3(1, 0, 0), SIMD3(-1, 0, 0),
                SIMD3(0, 1, 0), SIMD3(0, -1, 0),
                SIMD3(0, 0, 1), SIMD3(0, 0, -1)
            ]

        case (6, _):
            // Distorted octahedral / capped octahedral (e.g. XeF6 with 1 lone pair)
            let base: [SIMD3<Double>] = [
                simd_normalize(SIMD3(1.0, -0.18, 0.18)),
                simd_normalize(SIMD3(-1.0, -0.18, 0.18)),
                simd_normalize(SIMD3(0.18, 1.0, 0.18)),
                simd_normalize(SIMD3(0.0, -1.0, 0.0)),
                simd_normalize(SIMD3(0.18, -0.18, 1.0)),
                simd_normalize(SIMD3(0.0, 0.0, -1.0))
            ]
            return base

        default:
            // General Fibonacci sphere distribution for steric >= 7
            let n = max(bondedCount, 1)
            let goldenAngle = .pi * (3.0 - sqrt(5.0))
            return (0..<n).map { i in
                let y = 1.0 - (Double(i) / Double(max(n - 1, 1))) * 2.0
                let r = sqrt(max(0.0, 1.0 - y * y))
                let theta = goldenAngle * Double(i)
                return simd_normalize(SIMD3(cos(theta) * r, y, sin(theta) * r))
            }
        }
    }

    func moveAtom(_ id: UUID, to point: CGPoint) {
        guard let index = atoms.firstIndex(where: { $0.id == id }) else { return }
        atoms[index].position = point
    }

    func handleAtomTap(_ atom: MoleculeAtom) {
        if isMeasuringMode {
            if measuredAtomIDs.count >= 3 {
                measuredAtomIDs = [atom.id]
            } else if !measuredAtomIDs.contains(atom.id) {
                measuredAtomIDs.append(atom.id)
            }
            selectedAtomID = atom.id
            return
        }
        if isBondingMode {
            if let sourceID = bondSourceAtomID {
                if sourceID == atom.id {
                    bondSourceAtomID = nil
                } else {
                    addOrCycleBond(from: sourceID, to: atom.id)
                    bondSourceAtomID = nil
                }
            } else {
                bondSourceAtomID = atom.id
                selectedAtomID = atom.id
            }
        } else {
            selectedAtomID = atom.id
        }
    }

    func startBond(from atomID: UUID) {
        isBondingMode = true
        bondSourceAtomID = atomID
        selectedAtomID = atomID
    }

    // MARK: - Real-World Valence Validation & In-Window Editing

    func maxRealValence(for atom: MoleculeAtom) -> Int {
        switch atom.atomicNumber {
        case 1: return 1
        case 2, 10, 18, 36, 86, 118: return 0
        case 3, 11, 19, 37, 55, 87: return 1
        case 4, 12, 20, 38, 56, 88: return 2
        case 5, 13, 31, 49, 81: return 4
        case 6, 14, 32, 50, 82: return 4
        case 7: return 4
        case 15, 33, 51: return 5
        case 8: return 2
        case 16, 34, 52: return 6
        case 9: return 1
        case 17, 35, 53: return 7
        case 54: return 8
        default:
            if let el = atom.element, el.category == .transitionMetal {
                switch el.column {
                case 5: return 5
                case 6: return 6
                case 7: return 7
                case 8: return 8
                default: return 6
                }
            }
            return max(1, atom.element?.typicalValence ?? 4)
        }
    }

    func bondOrderSum(for atomID: UUID) -> Int {
        bonds.reduce(0) { sum, bond in
            (bond.fromAtomID == atomID || bond.toAtomID == atomID) ? sum + bond.order.rawValue : sum
        }
    }

    func remainingRealValence(for atomID: UUID) -> Int {
        guard let atom = atoms.first(where: { $0.id == atomID }) else { return 0 }
        return maxRealValence(for: atom) - bondOrderSum(for: atomID)
    }

    var unsatisfiedValenceTotal: Int {
        atoms.reduce(0) { sum, atom in
            let typical = atom.element?.typicalValence ?? 1
            return sum + max(0, typical - bondOrderSum(for: atom.id))
        }
    }

    var isCurrentGraphValidAndConnected: Bool {
        guard !atoms.isEmpty else { return false }
        for atom in atoms {
            if bondOrderSum(for: atom.id) > maxRealValence(for: atom) {
                return false
            }
        }
        if atoms.count == 1 { return true }
        var adj: [UUID: [UUID]] = [:]
        for b in bonds {
            adj[b.fromAtomID, default: []].append(b.toAtomID)
            adj[b.toAtomID, default: []].append(b.fromAtomID)
        }
        var visited: Set<UUID> = [atoms[0].id]
        var queue: [UUID] = [atoms[0].id]
        while !queue.isEmpty {
            let u = queue.removeFirst()
            for v in adj[u] ?? [] where !visited.contains(v) {
                visited.insert(v)
                queue.append(v)
            }
        }
        return visited.count == atoms.count
    }

    private func embedCurrentBondsIn3D(cx: CGFloat, cy: CGFloat) {
        guard !atoms.isEmpty else { return }
        let indexByID = Dictionary(uniqueKeysWithValues: atoms.enumerated().map { ($0.element.id, $0.offset) })
        var adj: [Int: [(Int, BondOrder)]] = [:]
        for b in bonds {
            guard let u = indexByID[b.fromAtomID], let v = indexByID[b.toAtomID] else { continue }
            adj[u, default: []].append((v, b.order))
            adj[v, default: []].append((u, b.order))
        }
        let root = atoms.indices.first(where: { isMultivalentCenter($0) }) ?? 0
        embedGraphIn3D(adj: adj, root: root, cx: cx, cy: cy)
    }

    /// Automatically frees 1 valence slot on `atomID` by downgrading a multiple bond (3×→2×→1×)
    /// or removing one monovalent terminal atom (e.g. H) bonded to it.
    @discardableResult
    private func freeOneValenceSlot(on atomID: UUID, excluding excludedID: UUID? = nil) -> Bool {
        // 1. Prefer downgrading an existing multiple bond (triple -> double -> single)
        if let multiIdx = bonds.firstIndex(where: {
            ($0.fromAtomID == atomID || $0.toAtomID == atomID) &&
            $0.order != .single &&
            $0.fromAtomID != excludedID && $0.toAtomID != excludedID
        }) {
            let curr = bonds[multiIdx].order
            bonds[multiIdx].order = (curr == .triple) ? .double : .single
            return true
        }

        // 2. Otherwise remove one bonded monovalent terminal atom (H, F, Cl, Br, I)
        for bond in bonds where (bond.fromAtomID == atomID || bond.toAtomID == atomID) {
            let neighborID = (bond.fromAtomID == atomID) ? bond.toAtomID : bond.fromAtomID
            if neighborID == excludedID { continue }
            if let neighbor = atoms.first(where: { $0.id == neighborID }),
               isMonovalentTerminal(neighbor.atomicNumber) {
                atoms.removeAll { $0.id == neighborID }
                bonds.removeAll { $0.fromAtomID == neighborID || $0.toAtomID == neighborID }
                return true
            }
        }

        // 3. Otherwise remove a single bond to any other neighbor
        let candidateBonds = bonds.filter {
            ($0.fromAtomID == atomID || $0.toAtomID == atomID) &&
            $0.fromAtomID != excludedID && $0.toAtomID != excludedID
        }
        if let bondToRemove = candidateBonds.first {
            bonds.removeAll { $0.id == bondToRemove.id }
            return true
        }
        return false
    }

    func addBondedAtom(_ atomicNumber: Int, to targetID: UUID) {
        pushUndoSnapshot()
        validationMessage = nil
        activeIsomerName = nil
        guard let target = atoms.first(where: { $0.id == targetID }) else { return }
        let maxV = maxRealValence(for: target)
        guard maxV >= 1 else {
            validationMessage = "\(target.element?.symbol ?? "Atom") cannot form covalent bonds"
            return
        }
        var effectiveTargetID = targetID
        var effectiveTarget = target
        if remainingRealValence(for: targetID) < 1 {
            if atomicNumber == 1,
               let delegateID = bonds.compactMap({ bond -> UUID? in
                   guard bond.order == .single, bond.fromAtomID == targetID || bond.toAtomID == targetID else { return nil }
                   let nbID = (bond.fromAtomID == targetID) ? bond.toAtomID : bond.fromAtomID
                   guard let nb = atoms.first(where: { $0.id == nbID }),
                         [8, 7, 16].contains(nb.atomicNumber),
                         remainingRealValence(for: nbID) >= 1 else { return nil }
                   return nbID
               }).first,
               let delegateAtom = atoms.first(where: { $0.id == delegateID }) {
                effectiveTargetID = delegateID
                effectiveTarget = delegateAtom
            } else {
                guard freeOneValenceSlot(on: targetID) else { return }
            }
        }
        let remVal = remainingRealValence(for: effectiveTargetID)
        let bondOrder: BondOrder = ((atomicNumber == 8 && [6, 7, 15, 16].contains(effectiveTarget.atomicNumber) && remVal >= 2) ||
                                    (effectiveTarget.atomicNumber == 8 && [6, 7, 15, 16].contains(atomicNumber) && remVal >= 2)) ? .double : .single
        let newAtom = MoleculeAtom(atomicNumber: atomicNumber, position: effectiveTarget.position, z: effectiveTarget.z)
        atoms.append(newAtom)
        bonds.append(MoleculeBond(fromAtomID: effectiveTargetID, toAtomID: newAtom.id, order: bondOrder))
        selectedAtomID = targetID
        arrangeVSEPR(preserveExistingBonds: true)
    }

    /// Re-attaches an existing atom (e.g. dragged H) onto another atom (e.g. C or O),
    /// automatically freeing 1 bond on the target if its valence is already full.
    func reattachAtom(_ atomID: UUID, to targetID: UUID) {
        validationMessage = nil
        activeIsomerName = nil
        guard atomID != targetID,
              let sourceAtom = atoms.first(where: { $0.id == atomID }),
              let targetAtom = atoms.first(where: { $0.id == targetID }) else { return }

        if bonds.contains(where: { $0.connects(atomID, targetID) }) {
            return
        }

        let targetMax = maxRealValence(for: targetAtom)
        guard targetMax >= 1 else {
            validationMessage = "\(targetAtom.element?.symbol ?? "Atom") cannot form covalent bonds"
            return
        }

        if maxRealValence(for: sourceAtom) == 1 || bonds.filter({ $0.fromAtomID == atomID || $0.toAtomID == atomID }).count <= 1 {
            bonds.removeAll { $0.fromAtomID == atomID || $0.toAtomID == atomID }
        } else if remainingRealValence(for: atomID) < 1 {
            _ = freeOneValenceSlot(on: atomID, excluding: targetID)
        }

        if remainingRealValence(for: targetID) < 1 {
            _ = freeOneValenceSlot(on: targetID, excluding: atomID)
        }

        bonds.append(MoleculeBond(fromAtomID: atomID, toAtomID: targetID, order: .single))
        selectedAtomID = atomID
        if isCurrentGraphValidAndConnected {
            arrangeVSEPR(preserveExistingBonds: true)
        } else {
            let cx = max(canvasSize.width * 0.5, 260)
            let cy = max(canvasSize.height * 0.5, 220)
            embedCurrentBondsIn3D(cx: cx, cy: cy)
        }
    }

    func saturateWithHydrogen() {
        validationMessage = nil
        activeIsomerName = nil
        let currentAtoms = atoms
        var addedAny = false
        for atom in currentAtoms {
            let typical = atom.element?.typicalValence ?? 1
            let needed = typical - bondOrderSum(for: atom.id)
            if needed > 0 {
                for _ in 0..<needed {
                    let h = MoleculeAtom(atomicNumber: 1, position: atom.position, z: atom.z)
                    atoms.append(h)
                    bonds.append(MoleculeBond(fromAtomID: atom.id, toAtomID: h.id, order: .single))
                    addedAny = true
                }
            }
        }
        if addedAny {
            arrangeVSEPR(preserveExistingBonds: true)
        }
    }

    func addOrCycleBond(from a: UUID, to b: UUID) {
        guard a != b else { return }
        validationMessage = nil
        activeIsomerName = nil

        if let index = bonds.firstIndex(where: { $0.connects(a, b) }) {
            if let nextOrder = bonds[index].order.next,
               remainingRealValence(for: a) >= 1,
               remainingRealValence(for: b) >= 1 {
                bonds[index].order = nextOrder
                if isCurrentGraphValidAndConnected {
                    arrangeVSEPR(preserveExistingBonds: true)
                }
            } else {
                bonds.remove(at: index)
            }
        } else {
            guard let atomA = atoms.first(where: { $0.id == a }),
                  let atomB = atoms.first(where: { $0.id == b }) else { return }
            if remainingRealValence(for: a) < 1 {
                validationMessage = "\(atomA.element?.symbol ?? "Atom") already reached max valence (\(maxRealValence(for: atomA)))"
                return
            }
            if remainingRealValence(for: b) < 1 {
                validationMessage = "\(atomB.element?.symbol ?? "Atom") already reached max valence (\(maxRealValence(for: atomB)))"
                return
            }
            bonds.append(MoleculeBond(fromAtomID: a, toAtomID: b, order: .single))
            if isCurrentGraphValidAndConnected {
                arrangeVSEPR(preserveExistingBonds: true)
            }
        }
    }

    func cycleBondOrder(_ bondID: UUID) {
        validationMessage = nil
        activeIsomerName = nil
        guard let index = bonds.firstIndex(where: { $0.id == bondID }) else { return }
        let bond = bonds[index]
        if let nextOrder = bond.order.next {
            let remA = remainingRealValence(for: bond.fromAtomID)
            let remB = remainingRealValence(for: bond.toAtomID)
            if remA >= 1 && remB >= 1 {
                bonds[index].order = nextOrder
                if isCurrentGraphValidAndConnected {
                    arrangeVSEPR(preserveExistingBonds: true)
                }
            } else {
                let blockerID = remA < 1 ? bond.fromAtomID : bond.toAtomID
                if let blocker = atoms.first(where: { $0.id == blockerID }) {
                    validationMessage = "Cannot upgrade bond: \(blocker.element?.symbol ?? "Atom") is at max valence (\(maxRealValence(for: blocker)))"
                }
            }
        } else {
            bonds.remove(at: index)
        }
    }

    func removeBond(_ bondID: UUID) {
        validationMessage = nil
        activeIsomerName = nil
        bonds.removeAll { $0.id == bondID }
    }

    func removeAtom(_ atomID: UUID) {
        pushUndoSnapshot()
        validationMessage = nil
        activeIsomerName = nil
        atoms.removeAll { $0.id == atomID }
        bonds.removeAll { $0.fromAtomID == atomID || $0.toAtomID == atomID }
        if selectedAtomID == atomID { selectedAtomID = nil }
        if bondSourceAtomID == atomID { bondSourceAtomID = nil }
    }

    func clear(recordUndo: Bool = false) {
        if recordUndo && !atoms.isEmpty {
            pushUndoSnapshot()
        }
        atoms.removeAll()
        bonds.removeAll()
        selectedAtomID = nil
        bondSourceAtomID = nil
        measuredAtomIDs.removeAll()
        validationMessage = nil
        activeIsomerName = nil
    }

    // MARK: - Real-World Organic Isomers

    struct OrganicIsomer: Identifiable, Hashable {
        let id: String
        let name: String
        let heavyAtoms: [Int]
        let heavyBonds: [(Int, Int, BondOrder)]
        let terminalAssignments: [(Int, Int)]

        static func == (lhs: OrganicIsomer, rhs: OrganicIsomer) -> Bool { lhs.id == rhs.id }
        func hash(into hasher: inout Hasher) { hasher.combine(id) }
    }

    var availableIsomers: [OrganicIsomer] {
        switch molecularFormula {
        case "C₂H₆O":
            return [
                OrganicIsomer(
                    id: "ethanol", name: "Ethanol (CH₃–CH₂–OH)",
                    heavyAtoms: [6, 6, 8],
                    heavyBonds: [(0, 1, .single), (1, 2, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (0, 1), (1, 1), (1, 1), (2, 1)]
                ),
                OrganicIsomer(
                    id: "dimethyl_ether", name: "Dimethyl Ether (CH₃–O–CH₃)",
                    heavyAtoms: [6, 8, 6],
                    heavyBonds: [(0, 1, .single), (1, 2, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (0, 1), (2, 1), (2, 1), (2, 1)]
                )
            ]
        case "C₃H₈O":
            return [
                OrganicIsomer(
                    id: "1_propanol", name: "1-Propanol (CH₃CH₂CH₂OH)",
                    heavyAtoms: [6, 6, 6, 8],
                    heavyBonds: [(0, 1, .single), (1, 2, .single), (2, 3, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (0, 1), (1, 1), (1, 1), (2, 1), (2, 1), (3, 1)]
                ),
                OrganicIsomer(
                    id: "2_propanol", name: "2-Propanol (CH₃CH(OH)CH₃)",
                    heavyAtoms: [6, 6, 6, 8],
                    heavyBonds: [(0, 1, .single), (1, 2, .single), (1, 3, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (0, 1), (1, 1), (2, 1), (2, 1), (2, 1), (3, 1)]
                ),
                OrganicIsomer(
                    id: "methoxyethane", name: "Methoxyethane (CH₃OCH₂CH₃)",
                    heavyAtoms: [6, 8, 6, 6],
                    heavyBonds: [(0, 1, .single), (1, 2, .single), (2, 3, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (0, 1), (2, 1), (2, 1), (3, 1), (3, 1), (3, 1)]
                )
            ]
        case "C₄H₁₀":
            return [
                OrganicIsomer(
                    id: "n_butane", name: "n-Butane (CH₃CH₂CH₂CH₃)",
                    heavyAtoms: [6, 6, 6, 6],
                    heavyBonds: [(0, 1, .single), (1, 2, .single), (2, 3, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (0, 1), (1, 1), (1, 1), (2, 1), (2, 1), (3, 1), (3, 1), (3, 1)]
                ),
                OrganicIsomer(
                    id: "isobutane", name: "Isobutane (CH(CH₃)₃)",
                    heavyAtoms: [6, 6, 6, 6],
                    heavyBonds: [(0, 1, .single), (0, 2, .single), (0, 3, .single)],
                    terminalAssignments: [(0, 1), (1, 1), (1, 1), (1, 1), (2, 1), (2, 1), (2, 1), (3, 1), (3, 1), (3, 1)]
                )
            ]
        case "C₃H₆":
            return [
                OrganicIsomer(
                    id: "propene", name: "Propene (CH₃–CH=CH₂)",
                    heavyAtoms: [6, 6, 6],
                    heavyBonds: [(0, 1, .single), (1, 2, .double)],
                    terminalAssignments: [(0, 1), (0, 1), (0, 1), (1, 1), (2, 1), (2, 1)]
                ),
                OrganicIsomer(
                    id: "cyclopropane", name: "Cyclopropane (3-Ring)",
                    heavyAtoms: [6, 6, 6],
                    heavyBonds: [(0, 1, .single), (1, 2, .single), (2, 0, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (1, 1), (1, 1), (2, 1), (2, 1)]
                )
            ]
        case "C₂H₄O":
            return [
                OrganicIsomer(
                    id: "acetaldehyde", name: "Acetaldehyde (CH₃–CH=O)",
                    heavyAtoms: [6, 6, 8],
                    heavyBonds: [(0, 1, .single), (1, 2, .double)],
                    terminalAssignments: [(0, 1), (0, 1), (0, 1), (1, 1)]
                ),
                OrganicIsomer(
                    id: "oxirane", name: "Ethylene Oxide / Oxirane (3-Ring)",
                    heavyAtoms: [6, 6, 8],
                    heavyBonds: [(0, 1, .single), (1, 2, .single), (2, 0, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (1, 1), (1, 1)]
                ),
                OrganicIsomer(
                    id: "ethenol", name: "Ethenol (CH₂=CH–OH)",
                    heavyAtoms: [6, 6, 8],
                    heavyBonds: [(0, 1, .double), (1, 2, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (1, 1), (2, 1)]
                )
            ]
        case "C₂H₄O₂":
            return [
                OrganicIsomer(
                    id: "acetic_acid", name: "Acetic Acid (CH₃–C(=O)–OH)",
                    heavyAtoms: [6, 6, 8, 8],
                    heavyBonds: [(0, 1, .single), (1, 2, .double), (1, 3, .single)],
                    terminalAssignments: [(0, 1), (0, 1), (0, 1), (3, 1)]
                ),
                OrganicIsomer(
                    id: "methyl_formate", name: "Methyl Formate (H–C(=O)–O–CH₃)",
                    heavyAtoms: [6, 8, 8, 6],
                    heavyBonds: [(0, 1, .double), (0, 2, .single), (2, 3, .single)],
                    terminalAssignments: [(0, 1), (3, 1), (3, 1), (3, 1)]
                )
            ]
        default:
            return []
        }
    }

    func applyIsomer(_ isomer: OrganicIsomer) {
        validationMessage = nil
        let cx = max(canvasSize.width * 0.5, 260)
        let cy = max(canvasSize.height * 0.5, 220)

        var poolByZ: [Int: [MoleculeAtom]] = [:]
        for a in atoms {
            poolByZ[a.atomicNumber, default: []].append(a)
        }

        func takeAtom(_ z: Int) -> MoleculeAtom {
            if var list = poolByZ[z], !list.isEmpty {
                let atom = list.removeFirst()
                poolByZ[z] = list
                return atom
            }
            return MoleculeAtom(atomicNumber: z, position: CGPoint(x: cx, y: cy), z: 0)
        }

        var newAtoms: [MoleculeAtom] = []
        var heavyAtomIDs: [UUID] = []
        for z in isomer.heavyAtoms {
            let a = takeAtom(z)
            newAtoms.append(a)
            heavyAtomIDs.append(a.id)
        }

        var newBonds: [MoleculeBond] = []
        for (i, j, order) in isomer.heavyBonds {
            newBonds.append(MoleculeBond(fromAtomID: heavyAtomIDs[i], toAtomID: heavyAtomIDs[j], order: order))
        }

        for (heavyIdx, termZ) in isomer.terminalAssignments {
            let t = takeAtom(termZ)
            newAtoms.append(t)
            newBonds.append(MoleculeBond(fromAtomID: heavyAtomIDs[heavyIdx], toAtomID: t.id, order: .single))
        }

        atoms = newAtoms
        bonds = newBonds
        activeIsomerName = isomer.name
        selectedAtomID = nil
        bondSourceAtomID = nil
        embedCurrentBondsIn3D(cx: cx, cy: cy)
    }

    func loadPreset(_ preset: MoleculePreset, in size: CGSize) {
        clear()
        let cx = max(size.width * 0.5, 260)
        let cy = max(size.height * 0.5, 220)

        switch preset {
        case .water:
            let o = addAtom(atomicNumber: 8, at: CGPoint(x: cx, y: cy - 18), z: 0, autoBond: false)
            let h1 = addAtom(atomicNumber: 1, at: CGPoint(x: cx - 72, y: cy + 44), z: 0, autoBond: false)
            let h2 = addAtom(atomicNumber: 1, at: CGPoint(x: cx + 72, y: cy + 44), z: 0, autoBond: false)
            bonds = [
                MoleculeBond(fromAtomID: o.id, toAtomID: h1.id, order: .single),
                MoleculeBond(fromAtomID: o.id, toAtomID: h2.id, order: .single)
            ]
        case .carbonDioxide:
            let c = addAtom(atomicNumber: 6, at: CGPoint(x: cx, y: cy), z: 0, autoBond: false)
            let o1 = addAtom(atomicNumber: 8, at: CGPoint(x: cx - 104, y: cy), z: 0, autoBond: false)
            let o2 = addAtom(atomicNumber: 8, at: CGPoint(x: cx + 104, y: cy), z: 0, autoBond: false)
            bonds = [
                MoleculeBond(fromAtomID: c.id, toAtomID: o1.id, order: .double),
                MoleculeBond(fromAtomID: c.id, toAtomID: o2.id, order: .double)
            ]
        case .methane:
            let c = addAtom(atomicNumber: 6, at: CGPoint(x: cx, y: cy), z: 0, autoBond: false)
            let d: CGFloat = 62
            let tetOffsets: [(CGFloat, CGFloat, CGFloat)] = [
                (d, d, d),
                (d, -d, -d),
                (-d, d, -d),
                (-d, -d, d)
            ]
            for (ox, oy, oz) in tetOffsets {
                let h = addAtom(atomicNumber: 1, at: CGPoint(x: cx + ox, y: cy + oy), z: oz, autoBond: false)
                bonds.append(MoleculeBond(fromAtomID: c.id, toAtomID: h.id, order: .single))
            }
        case .ammonia:
            let n = addAtom(atomicNumber: 7, at: CGPoint(x: cx, y: cy - 24), z: 0, autoBond: false)
            let r: CGFloat = 82
            let yBase: CGFloat = cy + 36
            for i in 0..<3 {
                let angle = CGFloat(i) * (2 * .pi / 3) - (.pi / 6)
                let h = addAtom(
                    atomicNumber: 1,
                    at: CGPoint(x: cx + cos(angle) * r, y: yBase),
                    z: sin(angle) * r,
                    autoBond: false
                )
                bonds.append(MoleculeBond(fromAtomID: n.id, toAtomID: h.id, order: .single))
            }
        case .ethene:
            let c1 = addAtom(atomicNumber: 6, at: CGPoint(x: cx - 54, y: cy), z: 0, autoBond: false)
            let c2 = addAtom(atomicNumber: 6, at: CGPoint(x: cx + 54, y: cy), z: 0, autoBond: false)
            let h1 = addAtom(atomicNumber: 1, at: CGPoint(x: cx - 118, y: cy - 62), z: 0, autoBond: false)
            let h2 = addAtom(atomicNumber: 1, at: CGPoint(x: cx - 118, y: cy + 62), z: 0, autoBond: false)
            let h3 = addAtom(atomicNumber: 1, at: CGPoint(x: cx + 118, y: cy - 62), z: 0, autoBond: false)
            let h4 = addAtom(atomicNumber: 1, at: CGPoint(x: cx + 118, y: cy + 62), z: 0, autoBond: false)
            bonds = [
                MoleculeBond(fromAtomID: c1.id, toAtomID: c2.id, order: .double),
                MoleculeBond(fromAtomID: c1.id, toAtomID: h1.id, order: .single),
                MoleculeBond(fromAtomID: c1.id, toAtomID: h2.id, order: .single),
                MoleculeBond(fromAtomID: c2.id, toAtomID: h3.id, order: .single),
                MoleculeBond(fromAtomID: c2.id, toAtomID: h4.id, order: .single)
            ]
        case .benzene:
            let ringRadius: CGFloat = 94
            let hRadius: CGFloat = 172
            var carbons: [MoleculeAtom] = []
            var hydrogens: [MoleculeAtom] = []
            for i in 0..<6 {
                let angle = CGFloat(i) * (.pi / 3) - (.pi / 2)
                let cPos = CGPoint(x: cx + cos(angle) * ringRadius, y: cy + sin(angle) * ringRadius)
                let hPos = CGPoint(x: cx + cos(angle) * hRadius, y: cy + sin(angle) * hRadius)
                carbons.append(addAtom(atomicNumber: 6, at: cPos, z: 0, autoBond: false))
                hydrogens.append(addAtom(atomicNumber: 1, at: hPos, z: 0, autoBond: false))
            }
            for i in 0..<6 {
                let next = (i + 1) % 6
                let order: BondOrder = (i % 2 == 0) ? .double : .single
                bonds.append(MoleculeBond(fromAtomID: carbons[i].id, toAtomID: carbons[next].id, order: order))
                bonds.append(MoleculeBond(fromAtomID: carbons[i].id, toAtomID: hydrogens[i].id, order: .single))
            }
        case .xenonHexafluoride:
            _ = addAtom(atomicNumber: 54, at: CGPoint(x: cx, y: cy), z: 0, autoBond: false)
            for _ in 0..<6 {
                atoms.append(MoleculeAtom(atomicNumber: 9, position: CGPoint(x: cx, y: cy), z: 0))
            }
            arrangeVSEPR()
        case .phosphorusPentoxide:
            for _ in 0..<4 {
                atoms.append(MoleculeAtom(atomicNumber: 15, position: CGPoint(x: cx, y: cy), z: 0))
            }
            for _ in 0..<10 {
                atoms.append(MoleculeAtom(atomicNumber: 8, position: CGPoint(x: cx, y: cy), z: 0))
            }
            arrangeVSEPR()
        case .ethanol:
            if let sp = ChemicalSpeciesCatalog.resolve("ethanol") { loadSpecies(sp) }
            return
        case .glucose:
            if let sp = ChemicalSpeciesCatalog.resolve("glucose") { loadSpecies(sp) }
            return
        case .copperSulfatePentahydrate:
            if let sp = ChemicalSpeciesCatalog.resolve("CuSO4·5H2O") { loadSpecies(sp) }
            return
        case .gypsum:
            if let sp = ChemicalSpeciesCatalog.resolve("CaSO4·2H2O") { loadSpecies(sp) }
            return
        case .epsomSalt:
            if let sp = ChemicalSpeciesCatalog.resolve("MgSO4·7H2O") { loadSpecies(sp) }
            return
        case .washingSoda:
            if let sp = ChemicalSpeciesCatalog.resolve("Na2CO3·10H2O") { loadSpecies(sp) }
            return
        case .cobaltChlorideHexahydrate:
            if let sp = ChemicalSpeciesCatalog.resolve("CoCl2·6H2O") { loadSpecies(sp) }
            return
        }
        selectedAtomID = nil
        bondSourceAtomID = nil
    }

    @MainActor
    func loadSpecies(_ species: ChemicalSpecies) {
        clear()
        let cx = max(canvasSize.width * 0.5, 260)
        let cy = max(canvasSize.height * 0.5, 220)

        if let customBonds = species.customBonds {
            let built = customBonds([])
            for z in built.atoms {
                atoms.append(MoleculeAtom(atomicNumber: z, position: CGPoint(x: cx, y: cy), z: 0))
            }
            for (u, v, order) in built.bonds where u < atoms.count && v < atoms.count {
                bonds.append(MoleculeBond(fromAtomID: atoms[u].id, toAtomID: atoms[v].id, order: order))
            }
            arrangeVSEPR(preserveExistingBonds: true)
        } else {
            for (z, count) in species.elementCounts.sorted(by: { $0.key < $1.key }) {
                for _ in 0..<count {
                    atoms.append(MoleculeAtom(atomicNumber: z, position: CGPoint(x: cx, y: cy), z: 0))
                }
            }
            arrangeVSEPR(preserveExistingBonds: false)
        }

        activeIsomerName = species.name
        searchQuery = ""
        cameraResetCounter += 1
    }

    @MainActor
    func loadFromSearch(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let species = ChemicalSpeciesCatalog.resolve(trimmed) {
            loadSpecies(species)
        } else {
            validationMessage = "Unrecognized compound or IUPAC name: \"\(trimmed)\""
        }
    }
}
