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
    case single = 1
    case double = 2
    case triple = 3

    var next: BondOrder? {
        switch self {
        case .single: return .double
        case .double: return .triple
        case .triple: return nil
        }
    }

    var label: String {
        switch self {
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
    case benzene = "C₆H₆ (Benzene)"
    case xenonHexafluoride = "XeF₆ (Xenon Hexafluoride)"
    case phosphorusPentoxide = "P₄O₁₀ (Phosphorus Pentoxide)"

    var id: String { rawValue }
}

final class MoleculeBuilderStore: ObservableObject {
    @Published var atoms: [MoleculeAtom] = []
    @Published var bonds: [MoleculeBond] = []
    @Published var selectedAtomID: UUID?
    @Published var bondSourceAtomID: UUID?
    @Published var isBondingMode: Bool = false
    @Published var displayMode: MoleculeDisplayMode = .ballAndStick
    @Published var canvasSize: CGSize = CGSize(width: 680, height: 540)
    @Published var isDropTargeted: Bool = false
    @Published var isAutoRotating: Bool = true
    @Published var cameraResetCounter: Int = 0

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
            bonds.append(MoleculeBond(fromAtomID: nearest.id, toAtomID: newAtom.id, order: .single))
        }

        atoms.append(newAtom)
        selectedAtomID = newAtom.id
        return newAtom
    }

    /// Adds an atom from the Periodic Table Palette and automatically arranges the molecule into its 3D VSEPR geometry
    func addAtomWithVSEPR(atomicNumber: Int) {
        let cx = max(canvasSize.width * 0.5, 260)
        let cy = max(canvasSize.height * 0.5, 220)
        let newAtom = MoleculeAtom(atomicNumber: atomicNumber, position: CGPoint(x: cx, y: cy), z: 0)
        atoms.append(newAtom)
        selectedAtomID = newAtom.id
        arrangeVSEPR()
    }

    /// Rebuilds bonds around the central atom(s) and positions all atoms using 3D VSEPR geometry
    func arrangeVSEPR() {
        guard !atoms.isEmpty else { return }
        let cx = max(canvasSize.width * 0.5, 260)
        let cy = max(canvasSize.height * 0.5, 220)

        if atoms.count == 1 {
            atoms[0].position = CGPoint(x: cx, y: cy)
            atoms[0].z = 0
            bonds.removeAll()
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

        // For larger molecules with multiple multivalent centers (e.g. chains, rings, clusters),
        // distribute terminal atoms across centers instead of piling 10+ bonds onto 1 atom.
        let multivalentIndices = atoms.indices.filter { idx in
            let z = atoms[idx].atomicNumber
            return z != 1 && z != 9 && z != 17 && z != 35 && z != 53 && z != 85 && (atoms[idx].element?.typicalValence ?? 1) >= 2
        }
        if atoms.count > 6 && multivalentIndices.count >= 2 && !(atoms.contains { $0.element?.category == .nobleGas }) {
            arrangeMultiCenterMolecule(centers: multivalentIndices, cx: cx, cy: cy)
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
            let bondLen = max(96, (rCentral + rTerm) * 1.50 + 38)

            atoms[termIdx].position = CGPoint(
                x: cx + CGFloat(dir.x) * bondLen,
                y: cy + CGFloat(dir.y) * bondLen
            )
            atoms[termIdx].z = CGFloat(dir.z) * bondLen

            let order = inferredCentralBondOrder(
                central: centralAtom.atomicNumber,
                terminal: atoms[termIdx].atomicNumber,
                bondedCount: terminalCount
            )
            newBonds.append(MoleculeBond(fromAtomID: centralAtom.id, toAtomID: atoms[termIdx].id, order: order))
        }
        bonds = newBonds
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

    /// Distributes terminal atoms across multiple multivalent centers in 3D so no single atom gets overloaded
    private func arrangeMultiCenterMolecule(centers: [Int], cx: CGFloat, cy: CGFloat) {
        let centerSet = Set(centers)
        let terminals = atoms.indices.filter { !centerSet.contains($0) }

        var centerVecs: [SIMD3<Double>] = []
        let step = 112.0
        if centers.count == 2 {
            centerVecs = [SIMD3(-step * 0.5, 0, 0), SIMD3(step * 0.5, 0, 0)]
        } else {
            let radius = max(92.0, Double(centers.count) * 24.0)
            for i in 0..<centers.count {
                let angle = Double(i) * (2.0 * .pi / Double(centers.count))
                let zJitter = (i % 2 == 0 ? 1.0 : -1.0) * 22.0
                centerVecs.append(SIMD3(cos(angle) * radius, sin(angle) * radius, zJitter))
            }
        }

        for (i, cIdx) in centers.enumerated() {
            let v = centerVecs[i]
            atoms[cIdx].position = CGPoint(x: cx + CGFloat(v.x), y: cy + CGFloat(v.y))
            atoms[cIdx].z = CGFloat(v.z)
        }

        var newBonds: [MoleculeBond] = []
        if centers.count == 2 {
            newBonds.append(MoleculeBond(fromAtomID: atoms[centers[0]].id, toAtomID: atoms[centers[1]].id, order: .single))
        } else {
            for i in 0..<centers.count {
                let next = (i + 1) % centers.count
                newBonds.append(MoleculeBond(fromAtomID: atoms[centers[i]].id, toAtomID: atoms[centers[next]].id, order: .single))
            }
        }

        var attachedPerCenter: [Int: [Int]] = [:]
        for (idx, tIdx) in terminals.enumerated() {
            let cPos = idx % centers.count
            attachedPerCenter[cPos, default: []].append(tIdx)
        }

        for (cPos, termList) in attachedPerCenter {
            let cIdx = centers[cPos]
            let cVec = centerVecs[cPos]
            let radial = simd_length(cVec) > 0.01 ? simd_normalize(cVec) : SIMD3<Double>(0, 1, 0)
            let ortho1 = simd_normalize(simd_cross(radial, abs(radial.z) < 0.9 ? SIMD3(0, 0, 1) : SIMD3(1, 0, 0)))
            let ortho2 = simd_cross(radial, ortho1)

            for (j, tIdx) in termList.enumerated() {
                let spreadAngle = Double(j) * (2.0 * .pi / Double(max(termList.count, 1)))
                let dir = termList.count == 1
                    ? radial
                    : simd_normalize(radial * 0.72 + (ortho1 * cos(spreadAngle) + ortho2 * sin(spreadAngle)) * 0.68)
                let rC = atoms[cIdx].element?.visualAtomRadius ?? 22
                let rT = atoms[tIdx].element?.visualAtomRadius ?? 18
                let bondLen = max(90.0, Double(rC + rT) * 1.45 + 34.0)
                let tVec = cVec + dir * bondLen
                atoms[tIdx].position = CGPoint(x: cx + CGFloat(tVec.x), y: cy + CGFloat(tVec.y))
                atoms[tIdx].z = CGFloat(tVec.z)
                newBonds.append(MoleculeBond(fromAtomID: atoms[cIdx].id, toAtomID: atoms[tIdx].id, order: .single))
            }
        }

        bonds = newBonds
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
        // CO2 (O=C=O), CS2 (S=C=S), SO2, SO3, etc.
        if (central == 6 || central == 14) && (terminal == 8 || terminal == 16) && bondedCount <= 2 {
            return .double
        }
        if central == 16 && terminal == 8 && bondedCount <= 3 {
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

    func addOrCycleBond(from a: UUID, to b: UUID) {
        guard a != b else { return }
        if let index = bonds.firstIndex(where: { $0.connects(a, b) }) {
            if let nextOrder = bonds[index].order.next {
                bonds[index].order = nextOrder
            } else {
                bonds.remove(at: index)
            }
        } else {
            bonds.append(MoleculeBond(fromAtomID: a, toAtomID: b, order: .single))
        }
    }

    func cycleBondOrder(_ bondID: UUID) {
        guard let index = bonds.firstIndex(where: { $0.id == bondID }) else { return }
        if let nextOrder = bonds[index].order.next {
            bonds[index].order = nextOrder
        } else {
            bonds.remove(at: index)
        }
    }

    func removeBond(_ bondID: UUID) {
        bonds.removeAll { $0.id == bondID }
    }

    func removeAtom(_ atomID: UUID) {
        atoms.removeAll { $0.id == atomID }
        bonds.removeAll { $0.fromAtomID == atomID || $0.toAtomID == atomID }
        if selectedAtomID == atomID { selectedAtomID = nil }
        if bondSourceAtomID == atomID { bondSourceAtomID = nil }
    }

    func clear() {
        atoms.removeAll()
        bonds.removeAll()
        selectedAtomID = nil
        bondSourceAtomID = nil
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
        }
        selectedAtomID = nil
        bondSourceAtomID = nil
    }
}
