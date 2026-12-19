import Combine
import SwiftUI

struct SpectralLine: Decodable, Identifiable, Hashable {
    let nm: Double
    let intensity: Double?
    let n: Int?
    let lowerCm: Double?
    let upperCm: Double?
    var id: Double { nm }

    // NIST lists air wavelengths. Use vacuum wavelength for E = hc/λ.
    // Peck & Reeder (1972), with wavenumber in inverse micrometres.
    var photonEnergyEV: Double {
        var vacuum = nm
        for _ in 0..<3 {
            let s = pow(1000 / vacuum, 2)
            let refractivity = 8060.51 + 2480990 / (132.274 - s) + 17455.7 / (39.32957 - s)
            vacuum = nm * (1 + 1e-8 * refractivity)
        }
        return 1239.841984332 / vacuum
    }

    private func label(_ value: Double) -> String {
        value.formatted(.number.locale(Locale(identifier: "en_US_POSIX"))
            .grouping(.never).precision(.fractionLength(0...6)))
    }
    var wavelength: String { label(nm) + " nm" }
    var lowerLevel: String {
        if n != nil { return "n = 2" }
        return lowerCm.map { label($0) + " cm⁻¹" } ?? "Lower level"
    }
    var upperLevel: String {
        if let n { return "n = \(n)" }
        return upperCm.map { label($0) + " cm⁻¹" } ?? "Upper level"
    }
    var color: Color { SpectrumDataProvider.wavelengthToColor(nm) }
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
        case 420...700:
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

    static func lines(for element: ChemicalElement) -> [SpectralLine] {
        SpectrumCatalog.lines[element.symbol] ?? []
    }
}

final class SpectrumStore: ObservableObject {
    @Published var searchQuery = ""
    @Published var selectedElement: ChemicalElement {
        didSet { resetSelection() }
    }
    @Published private(set) var selectedLineIndex = 0
    @Published private(set) var absorption = false
    @Published private(set) var isAnimating = true
    private var start = Date()
    private var frozen: TimeInterval = 0

    init() {
        selectedElement = ElementData.all.first(where: { $0.atomicNumber == 1 }) ?? ElementData.all[0]
        resetSelection()
    }

    var currentLines: [SpectralLine] { SpectrumDataProvider.lines(for: selectedElement) }
    var activeLine: SpectralLine? {
        let lines = currentLines
        return lines.indices.contains(selectedLineIndex) ? lines[selectedLineIndex] : nil
    }

    private func resetSelection() {
        let lines = currentLines
        let index = lines.indices.max { (lines[$0].intensity ?? 1) < (lines[$1].intensity ?? 1) }
        choose(index ?? 0, absorption: false)
    }

    func choose(_ index: Int, absorption: Bool) {
        start = Date()
        frozen = 0
        self.absorption = absorption
        selectedLineIndex = index
    }

    func toggleAnimation() {
        if isAnimating { frozen = Date().timeIntervalSince(start) }
        else { start = Date().addingTimeInterval(-frozen) }
        isAnimating.toggle()
    }

    func progress(at date: Date) -> Double {
        let elapsed = isAnimating ? date.timeIntervalSince(start) : frozen
        return max(elapsed, 0).truncatingRemainder(dividingBy: 4) / 4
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
