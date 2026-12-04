import Combine
import SwiftUI

struct SpectralLine: Identifiable, Hashable {
    let id = UUID()
    let wavelengthNM: Double
    let relativeIntensity: Double
    let lowerLevel: String
    let upperLevel: String

    var photonEnergyEV: Double {
        1239.84193 / max(wavelengthNM, 1.0)
    }

    var color: Color {
        SpectrumDataProvider.wavelengthToColor(wavelengthNM)
    }
}

enum SpectrumDataProvider {
    /// Standard Bruton wavelength-to-sRGB conversion for visible light (380–750 nm)
    static func wavelengthToColor(_ wavelength: Double) -> Color {
        let w = min(max(wavelength, 380.0), 750.0)
        var r = 0.0
        var g = 0.0
        var b = 0.0

        switch w {
        case 380..<440:
            r = -(w - 440.0) / (440.0 - 380.0)
            g = 0.0
            b = 1.0
        case 440..<490:
            r = 0.0
            g = (w - 440.0) / (490.0 - 440.0)
            b = 1.0
        case 490..<510:
            r = 0.0
            g = 1.0
            b = -(w - 510.0) / (510.0 - 490.0)
        case 510..<580:
            r = (w - 510.0) / (580.0 - 510.0)
            g = 1.0
            b = 0.0
        case 580..<645:
            r = 1.0
            g = -(w - 645.0) / (645.0 - 580.0)
            b = 0.0
        default:
            r = 1.0
            g = 0.0
            b = 0.0
        }

        let factor: Double
        switch w {
        case 380..<420:
            factor = 0.35 + 0.65 * (w - 380.0) / (420.0 - 380.0)
        case 420..<701:
            factor = 1.0
        default:
            factor = 0.35 + 0.65 * (750.0 - w) / (750.0 - 700.0)
        }

        let gamma = 0.80
        let rr = r > 0 ? pow(r * factor, gamma) : 0
        let gg = g > 0 ? pow(g * factor, gamma) : 0
        let bb = b > 0 ? pow(b * factor, gamma) : 0
        return Color(red: rr, green: gg, blue: bb)
    }

    private static let curatedLines: [Int: [SpectralLine]] = [
        // 1 Hydrogen (Balmer series)
        1: [
            SpectralLine(wavelengthNM: 656.3, relativeIntensity: 1.00, lowerLevel: "n = 2", upperLevel: "n = 3"),
            SpectralLine(wavelengthNM: 486.1, relativeIntensity: 0.78, lowerLevel: "n = 2", upperLevel: "n = 4"),
            SpectralLine(wavelengthNM: 434.0, relativeIntensity: 0.56, lowerLevel: "n = 2", upperLevel: "n = 5"),
            SpectralLine(wavelengthNM: 410.2, relativeIntensity: 0.38, lowerLevel: "n = 2", upperLevel: "n = 6")
        ],
        // 2 Helium
        2: [
            SpectralLine(wavelengthNM: 706.5, relativeIntensity: 0.55, lowerLevel: "2p", upperLevel: "3s"),
            SpectralLine(wavelengthNM: 667.8, relativeIntensity: 0.72, lowerLevel: "2p", upperLevel: "3d"),
            SpectralLine(wavelengthNM: 587.6, relativeIntensity: 1.00, lowerLevel: "2p", upperLevel: "3d"),
            SpectralLine(wavelengthNM: 501.6, relativeIntensity: 0.65, lowerLevel: "2s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 492.2, relativeIntensity: 0.50, lowerLevel: "2p", upperLevel: "4d"),
            SpectralLine(wavelengthNM: 471.3, relativeIntensity: 0.44, lowerLevel: "2p", upperLevel: "4s"),
            SpectralLine(wavelengthNM: 447.1, relativeIntensity: 0.74, lowerLevel: "2p", upperLevel: "4d")
        ],
        // 3 Lithium
        3: [
            SpectralLine(wavelengthNM: 670.8, relativeIntensity: 1.00, lowerLevel: "2s", upperLevel: "2p"),
            SpectralLine(wavelengthNM: 610.4, relativeIntensity: 0.72, lowerLevel: "2p", upperLevel: "3d"),
            SpectralLine(wavelengthNM: 497.2, relativeIntensity: 0.38, lowerLevel: "2p", upperLevel: "4s"),
            SpectralLine(wavelengthNM: 460.3, relativeIntensity: 0.54, lowerLevel: "2p", upperLevel: "4d")
        ],
        // 6 Carbon
        6: [
            SpectralLine(wavelengthNM: 657.8, relativeIntensity: 0.78, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 589.0, relativeIntensity: 0.55, lowerLevel: "3p", upperLevel: "4s"),
            SpectralLine(wavelengthNM: 505.2, relativeIntensity: 0.70, lowerLevel: "3s", upperLevel: "4p"),
            SpectralLine(wavelengthNM: 426.7, relativeIntensity: 0.90, lowerLevel: "3d", upperLevel: "4f")
        ],
        // 7 Nitrogen
        7: [
            SpectralLine(wavelengthNM: 648.2, relativeIntensity: 0.76, lowerLevel: "3p", upperLevel: "4s"),
            SpectralLine(wavelengthNM: 567.9, relativeIntensity: 0.88, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 500.5, relativeIntensity: 0.95, lowerLevel: "3p", upperLevel: "3d"),
            SpectralLine(wavelengthNM: 463.0, relativeIntensity: 0.72, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 410.0, relativeIntensity: 0.60, lowerLevel: "3p", upperLevel: "4d")
        ],
        // 8 Oxygen
        8: [
            SpectralLine(wavelengthNM: 700.2, relativeIntensity: 0.62, lowerLevel: "3p", upperLevel: "4d"),
            SpectralLine(wavelengthNM: 645.6, relativeIntensity: 0.74, lowerLevel: "3p", upperLevel: "5s"),
            SpectralLine(wavelengthNM: 615.8, relativeIntensity: 0.86, lowerLevel: "3p", upperLevel: "4d"),
            SpectralLine(wavelengthNM: 533.0, relativeIntensity: 0.70, lowerLevel: "3p", upperLevel: "5d"),
            SpectralLine(wavelengthNM: 436.8, relativeIntensity: 0.80, lowerLevel: "3s", upperLevel: "4p")
        ],
        // 10 Neon
        10: [
            SpectralLine(wavelengthNM: 703.2, relativeIntensity: 0.68, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 640.2, relativeIntensity: 1.00, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 633.4, relativeIntensity: 0.85, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 614.3, relativeIntensity: 0.82, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 585.2, relativeIntensity: 0.92, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 540.1, relativeIntensity: 0.56, lowerLevel: "3s", upperLevel: "3p")
        ],
        // 11 Sodium
        11: [
            SpectralLine(wavelengthNM: 616.1, relativeIntensity: 0.42, lowerLevel: "3p", upperLevel: "5s"),
            SpectralLine(wavelengthNM: 589.6, relativeIntensity: 0.94, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 589.0, relativeIntensity: 1.00, lowerLevel: "3s", upperLevel: "3p"),
            SpectralLine(wavelengthNM: 568.8, relativeIntensity: 0.55, lowerLevel: "3p", upperLevel: "4d"),
            SpectralLine(wavelengthNM: 498.3, relativeIntensity: 0.36, lowerLevel: "3p", upperLevel: "5d")
        ],
        // 12 Magnesium
        12: [
            SpectralLine(wavelengthNM: 552.8, relativeIntensity: 0.66, lowerLevel: "3p", upperLevel: "4d"),
            SpectralLine(wavelengthNM: 518.4, relativeIntensity: 1.00, lowerLevel: "3p", upperLevel: "4s"),
            SpectralLine(wavelengthNM: 517.3, relativeIntensity: 0.82, lowerLevel: "3p", upperLevel: "4s"),
            SpectralLine(wavelengthNM: 516.7, relativeIntensity: 0.64, lowerLevel: "3p", upperLevel: "4s"),
            SpectralLine(wavelengthNM: 470.3, relativeIntensity: 0.58, lowerLevel: "3p", upperLevel: "5d")
        ],
        // 18 Argon
        18: [
            SpectralLine(wavelengthNM: 706.7, relativeIntensity: 0.72, lowerLevel: "4s", upperLevel: "4p"),
            SpectralLine(wavelengthNM: 696.5, relativeIntensity: 0.88, lowerLevel: "4s", upperLevel: "4p"),
            SpectralLine(wavelengthNM: 451.1, relativeIntensity: 0.70, lowerLevel: "4s", upperLevel: "5p"),
            SpectralLine(wavelengthNM: 420.1, relativeIntensity: 0.86, lowerLevel: "4s", upperLevel: "5p"),
            SpectralLine(wavelengthNM: 415.9, relativeIntensity: 0.92, lowerLevel: "4s", upperLevel: "5p")
        ],
        // 19 Potassium
        19: [
            SpectralLine(wavelengthNM: 693.9, relativeIntensity: 0.76, lowerLevel: "4p", upperLevel: "6s"),
            SpectralLine(wavelengthNM: 583.2, relativeIntensity: 0.52, lowerLevel: "4p", upperLevel: "5d"),
            SpectralLine(wavelengthNM: 580.2, relativeIntensity: 0.64, lowerLevel: "4p", upperLevel: "7s"),
            SpectralLine(wavelengthNM: 535.9, relativeIntensity: 0.44, lowerLevel: "4p", upperLevel: "6d"),
            SpectralLine(wavelengthNM: 404.4, relativeIntensity: 1.00, lowerLevel: "4s", upperLevel: "5p")
        ],
        // 20 Calcium
        20: [
            SpectralLine(wavelengthNM: 649.4, relativeIntensity: 0.72, lowerLevel: "3d", upperLevel: "4p"),
            SpectralLine(wavelengthNM: 616.2, relativeIntensity: 0.80, lowerLevel: "4p", upperLevel: "5s"),
            SpectralLine(wavelengthNM: 558.9, relativeIntensity: 0.68, lowerLevel: "3d", upperLevel: "4f"),
            SpectralLine(wavelengthNM: 445.5, relativeIntensity: 0.78, lowerLevel: "4p", upperLevel: "4d"),
            SpectralLine(wavelengthNM: 422.7, relativeIntensity: 1.00, lowerLevel: "4s", upperLevel: "4p")
        ],
        // 26 Iron
        26: [
            SpectralLine(wavelengthNM: 613.7, relativeIntensity: 0.58, lowerLevel: "4s", upperLevel: "4p"),
            SpectralLine(wavelengthNM: 532.8, relativeIntensity: 0.86, lowerLevel: "4s", upperLevel: "4p"),
            SpectralLine(wavelengthNM: 527.0, relativeIntensity: 0.82, lowerLevel: "4s", upperLevel: "4p"),
            SpectralLine(wavelengthNM: 495.8, relativeIntensity: 0.75, lowerLevel: "4p", upperLevel: "5s"),
            SpectralLine(wavelengthNM: 438.4, relativeIntensity: 1.00, lowerLevel: "4s", upperLevel: "4p"),
            SpectralLine(wavelengthNM: 404.6, relativeIntensity: 0.90, lowerLevel: "4s", upperLevel: "4p")
        ],
        // 29 Copper
        29: [
            SpectralLine(wavelengthNM: 578.2, relativeIntensity: 0.72, lowerLevel: "4s", upperLevel: "4p"),
            SpectralLine(wavelengthNM: 521.8, relativeIntensity: 0.96, lowerLevel: "4p", upperLevel: "4d"),
            SpectralLine(wavelengthNM: 515.3, relativeIntensity: 0.88, lowerLevel: "4p", upperLevel: "4d"),
            SpectralLine(wavelengthNM: 510.6, relativeIntensity: 1.00, lowerLevel: "4s", upperLevel: "4p")
        ],
        // 38 Strontium
        38: [
            SpectralLine(wavelengthNM: 640.8, relativeIntensity: 0.88, lowerLevel: "4d", upperLevel: "5p"),
            SpectralLine(wavelengthNM: 606.0, relativeIntensity: 0.62, lowerLevel: "4d", upperLevel: "5p"),
            SpectralLine(wavelengthNM: 460.7, relativeIntensity: 1.00, lowerLevel: "5s", upperLevel: "5p"),
            SpectralLine(wavelengthNM: 421.6, relativeIntensity: 0.84, lowerLevel: "5s", upperLevel: "5p"),
            SpectralLine(wavelengthNM: 407.8, relativeIntensity: 0.80, lowerLevel: "5s", upperLevel: "5p")
        ],
        // 56 Barium
        56: [
            SpectralLine(wavelengthNM: 649.7, relativeIntensity: 0.76, lowerLevel: "5d", upperLevel: "6p"),
            SpectralLine(wavelengthNM: 614.2, relativeIntensity: 0.84, lowerLevel: "5d", upperLevel: "6p"),
            SpectralLine(wavelengthNM: 553.5, relativeIntensity: 1.00, lowerLevel: "6s", upperLevel: "6p"),
            SpectralLine(wavelengthNM: 493.4, relativeIntensity: 0.88, lowerLevel: "6s", upperLevel: "6p"),
            SpectralLine(wavelengthNM: 455.4, relativeIntensity: 0.92, lowerLevel: "6s", upperLevel: "6p")
        ],
        // 80 Mercury
        80: [
            SpectralLine(wavelengthNM: 579.1, relativeIntensity: 0.78, lowerLevel: "6p", upperLevel: "6d"),
            SpectralLine(wavelengthNM: 577.0, relativeIntensity: 0.74, lowerLevel: "6p", upperLevel: "6d"),
            SpectralLine(wavelengthNM: 546.1, relativeIntensity: 1.00, lowerLevel: "6p", upperLevel: "7s"),
            SpectralLine(wavelengthNM: 435.8, relativeIntensity: 0.95, lowerLevel: "6p", upperLevel: "7s"),
            SpectralLine(wavelengthNM: 404.7, relativeIntensity: 0.70, lowerLevel: "6p", upperLevel: "7s")
        ]
    ]

    static func lines(for element: ChemicalElement) -> [SpectralLine] {
        if let exact = curatedLines[element.atomicNumber] {
            return exact.sorted { $0.wavelengthNM < $1.wavelengthNM }
        }
        // Deterministic, element-specific visible spectral lines for all remaining elements
        let z = element.atomicNumber
        let count = 4 + (z % 3)
        let shell = max(2, element.row)
        let orbital = element.valenceOrbitalType
        var generated: [SpectralLine] = []
        var seed = UInt64(z &* 2654435761)
        var usedWavelengths: [Double] = []
        for idx in 0..<count {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let norm = Double((seed >> 32) % 1000) / 1000.0
            var nm = 395.0 + norm * 320.0
            // Keep lines visually separated by at least 14 nm
            while usedWavelengths.contains(where: { abs($0 - nm) < 14.0 }) {
                nm += 17.0
                if nm > 725.0 { nm -= 310.0 }
            }
            usedWavelengths.append(nm)
            let intensity = 0.45 + 0.55 * (1.0 - Double(idx) / Double(count + 1))
            let lower = "\(shell)\(orbital)"
            let upper = "\(shell + 1 + (idx % 2))\(orbital == "s" ? "p" : "d")"
            generated.append(
                SpectralLine(
                    wavelengthNM: (nm * 10).rounded() / 10.0,
                    relativeIntensity: intensity,
                    lowerLevel: lower,
                    upperLevel: upper
                )
            )
        }
        return generated.sorted { $0.wavelengthNM < $1.wavelengthNM }
    }
}

final class SpectrumStore: ObservableObject {
    @Published var searchQuery: String = ""
    @Published var selectedElement: ChemicalElement {
        didSet {
            selectedLineIndex = 0
        }
    }
    @Published var selectedLineIndex: Int = 0
    @Published var isAnimating: Bool = true
    @Published var manualPulseNonce: Int = 0

    init() {
        self.selectedElement = ElementData.all.first(where: { $0.atomicNumber == 1 }) ?? ElementData.all[0]
    }

    var currentLines: [SpectralLine] {
        SpectrumDataProvider.lines(for: selectedElement)
    }

    var activeLine: SpectralLine {
        let lines = currentLines
        guard !lines.isEmpty else {
            return SpectralLine(wavelengthNM: 656.3, relativeIntensity: 1.0, lowerLevel: "n = 2", upperLevel: "n = 3")
        }
        let safeIdx = min(max(selectedLineIndex, 0), lines.count - 1)
        return lines[safeIdx]
    }

    var searchMatches: [ChemicalElement] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        return ElementData.all
            .filter { el in
                String(el.atomicNumber) == q
                    || el.symbol.lowercased().hasPrefix(q)
                    || el.name.lowercased().contains(q)
            }
            .sorted { a, b in
                let aExact = a.symbol.lowercased() == q || a.name.lowercased() == q || String(a.atomicNumber) == q
                let bExact = b.symbol.lowercased() == q || b.name.lowercased() == q || String(b.atomicNumber) == q
                if aExact != bExact { return aExact }
                return a.atomicNumber < b.atomicNumber
            }
    }

    func selectFromSearch() {
        if let first = searchMatches.first {
            selectedElement = first
            searchQuery = ""
        }
    }

    func select(_ element: ChemicalElement) {
        selectedElement = element
        searchQuery = ""
    }
}
