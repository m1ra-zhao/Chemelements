import Foundation
import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

// MARK: - 1. Chemical Equation Balancer & Limiting Reagent Card

private struct ExactFraction {
    var num: Int
    var den: Int

    init(_ n: Int, _ d: Int = 1) {
        if d < 0 {
            num = -n
            den = -d
        } else {
            num = n
            den = d
        }
        let g = Self.gcd(abs(num), abs(den))
        if g > 1 {
            num /= g
            den /= g
        }
    }

    static func gcd(_ a: Int, _ b: Int) -> Int {
        var x = a, y = b
        while y != 0 { let t = x % y; x = y; y = t }
        return max(1, x)
    }

    static func lcm(_ a: Int, _ b: Int) -> Int {
        (a / gcd(a, b)) * b
    }

    static func + (lhs: ExactFraction, rhs: ExactFraction) -> ExactFraction {
        ExactFraction(lhs.num * rhs.den + rhs.num * lhs.den, lhs.den * rhs.den)
    }

    static func - (lhs: ExactFraction, rhs: ExactFraction) -> ExactFraction {
        ExactFraction(lhs.num * rhs.den - rhs.num * lhs.den, lhs.den * rhs.den)
    }

    static func * (lhs: ExactFraction, rhs: ExactFraction) -> ExactFraction {
        ExactFraction(lhs.num * rhs.num, lhs.den * rhs.den)
    }

    static func / (lhs: ExactFraction, rhs: ExactFraction) -> ExactFraction {
        ExactFraction(lhs.num * rhs.den, lhs.den * rhs.num)
    }

    var isZero: Bool { num == 0 }
}

private enum EquationBalancerEngine {
    struct BalancedResult {
        let equation: String
        let reactants: [(formula: String, coeff: Int, molarMass: Double)]
        let products: [(formula: String, coeff: Int, molarMass: Double)]
    }

    static func parseFormulaCounts(_ raw: String) -> [String: Int] {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "·", with: ".")
        if s.contains(".") {
            let parts = s.split(separator: ".").map(String.init)
            var total: [String: Int] = [:]
            for part in parts {
                var mult = 1
                var body = part
                if let range = part.range(of: #"^\d+"#, options: .regularExpression) {
                    mult = Int(part[range]) ?? 1
                    body = String(part[range.upperBound...])
                }
                let sub = parseSingleFormula(body)
                for (el, cnt) in sub { total[el, default: 0] += cnt * mult }
            }
            return total
        }
        return parseSingleFormula(s)
    }

    private static func parseSingleFormula(_ s: String) -> [String: Int] {
        let chars = Array(s)
        var stack: [[String: Int]] = [[:]]
        var i = 0

        func readNumber() -> Int {
            var numStr = ""
            while i < chars.count, chars[i].isNumber {
                numStr.append(chars[i])
                i += 1
            }
            return Int(numStr) ?? 1
        }

        while i < chars.count {
            let ch = chars[i]
            if ch == "(" || ch == "[" {
                stack.append([:])
                i += 1
            } else if ch == ")" || ch == "]" {
                i += 1
                let mult = readNumber()
                let top = stack.removeLast()
                if stack.isEmpty { stack.append([:]) }
                for (el, cnt) in top {
                    stack[stack.count - 1][el, default: 0] += cnt * mult
                }
            } else if ch.isUppercase {
                var sym = String(ch)
                i += 1
                while i < chars.count, chars[i].isLowercase {
                    sym.append(chars[i])
                    i += 1
                }
                let mult = readNumber()
                stack[stack.count - 1][sym, default: 0] += mult
            } else {
                i += 1
            }
        }
        return stack.last ?? [:]
    }

    static func molarMass(of counts: [String: Int]) -> Double {
        counts.reduce(0.0) { sum, pair in
            let mass = ElementData.all.first(where: { $0.symbol == pair.key })?.atomicMass ?? 0.0
            return sum + mass * Double(pair.value)
        }
    }

    static func balance(_ input: String) -> Result<BalancedResult, Error> {
        let normalized = input
            .replacingOccurrences(of: "→", with: "->")
            .replacingOccurrences(of: "=", with: "->")
        let sides = normalized.components(separatedBy: "->")
        guard sides.count == 2 else {
            return .failure(NSError(domain: "Balancer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Use '->' or '=' to separate reactants and products."]))
        }

        let rRaw = sides[0].split(separator: "+").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let pRaw = sides[1].split(separator: "+").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !rRaw.isEmpty, !pRaw.isEmpty else {
            return .failure(NSError(domain: "Balancer", code: 2, userInfo: [NSLocalizedDescriptionKey: "Enter both reactants and products."]))
        }

        let allSpecies = rRaw + pRaw
        let parsed = allSpecies.map { parseFormulaCounts($0) }
        let elements = Array(Set(parsed.flatMap { $0.keys })).sorted()
        guard !elements.isEmpty else {
            return .failure(NSError(domain: "Balancer", code: 3, userInfo: [NSLocalizedDescriptionKey: "No valid chemical elements detected."]))
        }

        let rows = elements.count
        let cols = allSpecies.count
        var mat: [[ExactFraction]] = Array(repeating: Array(repeating: ExactFraction(0), count: cols), count: rows)
        for r in 0..<rows {
            let el = elements[r]
            for c in 0..<cols {
                let sign = c < rRaw.count ? 1 : -1
                mat[r][c] = ExactFraction(sign * (parsed[c][el] ?? 0))
            }
        }

        // RREF
        var pivotRow = 0
        var pivotCols: [Int] = []
        for c in 0..<cols where pivotRow < rows {
            guard let found = (pivotRow..<rows).first(where: { !mat[$0][c].isZero }) else { continue }
            mat.swapAt(pivotRow, found)
            let piv = mat[pivotRow][c]
            for j in c..<cols { mat[pivotRow][j] = mat[pivotRow][j] / piv }
            for r in 0..<rows where r != pivotRow && !mat[r][c].isZero {
                let factor = mat[r][c]
                for j in c..<cols {
                    mat[r][j] = mat[r][j] - factor * mat[pivotRow][j]
                }
            }
            pivotCols.append(c)
            pivotRow += 1
        }

        let freeCols = (0..<cols).filter { !pivotCols.contains($0) }
        guard freeCols.count == 1, let freeCol = freeCols.first else {
            return .failure(NSError(domain: "Balancer", code: 4, userInfo: [NSLocalizedDescriptionKey: "Cannot uniquely balance this equation."]))
        }

        var sol = Array(repeating: ExactFraction(0), count: cols)
        sol[freeCol] = ExactFraction(1)
        for (idx, pCol) in pivotCols.enumerated() {
            sol[pCol] = ExactFraction(0) - mat[idx][freeCol]
        }

        var commonDen = 1
        for f in sol { commonDen = ExactFraction.lcm(commonDen, f.den) }
        var ints = sol.map { $0.num * (commonDen / $0.den) }
        if ints.allSatisfy({ $0 < 0 }) { ints = ints.map { -$0 } }
        guard ints.allSatisfy({ $0 > 0 }) else {
            return .failure(NSError(domain: "Balancer", code: 5, userInfo: [NSLocalizedDescriptionKey: "No positive integer coefficients exist."]))
        }
        var g = ints[0]
        for v in ints.dropFirst() { g = ExactFraction.gcd(g, v) }
        ints = ints.map { $0 / max(1, g) }

        let rList = rRaw.enumerated().map { (i, f) in (f, ints[i], molarMass(of: parsed[i])) }
        let pList = pRaw.enumerated().map { (i, f) in (f, ints[rRaw.count + i], molarMass(of: parsed[rRaw.count + i])) }
        let lhsStr = rList.map { $0.1 == 1 ? $0.0 : "\($0.1) \($0.0)" }.joined(separator: " + ")
        let rhsStr = pList.map { $0.1 == 1 ? $0.0 : "\($0.1) \($0.0)" }.joined(separator: " + ")
        return .success(BalancedResult(equation: "\(lhsStr) → \(rhsStr)", reactants: rList, products: pList))
    }
}

private final class ReactionBalancerState: ObservableObject {
    @Published var inputText: String = "Fe + O2 -> Fe2O3"
    @Published var reactantMoles: [String: Double] = [:]
}

struct ReactionBalancerCard: View {
    let onClose: () -> Void
    @StateObject private var state = ReactionBalancerState()

    private var balanceOutcome: Result<EquationBalancerEngine.BalancedResult, Error> {
        EquationBalancerEngine.balance(state.inputText)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Equation Balancer & Limiting Reagent", systemImage: "scalemass")
                    .font(graphik(13.5, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.86))
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.black.opacity(0.45))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                TextField("e.g. KMnO4 + HCl -> KCl + MnCl2 + Cl2 + H2O", text: $state.inputText)
                    .textFieldStyle(.roundedBorder)
                    .font(graphik(12))
            }

            switch balanceOutcome {
            case .success(let res):
                Text(res.equation)
                    .font(graphik(14, weight: .bold))
                    .foregroundStyle(Color(red: 0.04, green: 0.48, blue: 0.69))

                VStack(alignment: .leading, spacing: 6) {
                    Text("Limiting Reagent Stoichiometry (enter moles of each reactant):")
                        .font(graphik(11, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.60))

                    HStack(spacing: 10) {
                        ForEach(res.reactants, id: \.formula) { r in
                            HStack(spacing: 4) {
                                Text("\(r.formula) (mol):")
                                    .font(graphik(11, weight: .semibold))
                                TextField("1.0", value: Binding(
                                    get: { state.reactantMoles[r.formula] ?? 1.0 },
                                    set: { state.reactantMoles[r.formula] = max(0, $0) }
                                ), format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 58)
                                .font(graphik(11).monospacedDigit())
                            }
                        }
                    }

                    let extents = res.reactants.map { r -> (String, Double) in
                        let n = state.reactantMoles[r.formula] ?? 1.0
                        return (r.formula, n / Double(r.coeff))
                    }
                    if let limiting = extents.min(by: { $0.1 < $1.1 }) {
                        let yields = res.products.map { p -> String in
                            let mol = limiting.1 * Double(p.coeff)
                            let g = mol * p.molarMass
                            return String(format: "%@: %.3f mol (%.2f g)", p.formula, mol, g)
                        }.joined(separator: "  •  ")

                        Text("Limiting: \(limiting.0)  →  Yield: \(yields)")
                            .font(graphik(11.5, weight: .semibold))
                            .foregroundStyle(Color.black.opacity(0.78))
                    }
                }
            case .failure(let err):
                Text(err.localizedDescription)
                    .font(graphik(11.5, weight: .medium))
                    .foregroundStyle(Color.red.opacity(0.85))
            }
        }
        .padding(14)
        .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.06), shape: RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: false))
    }
}

// MARK: - 2. Acid–Base Titration Curve Simulator Card

struct TitrationSimulatorCard: View {
    let onClose: () -> Void

    enum TitrationType: String, CaseIterable, Identifiable {
        case strong = "Strong Acid + Strong Base"
        case weak = "Weak Acid + Strong Base"
        var id: String { rawValue }
    }

    enum IndicatorChoice: String, CaseIterable, Identifiable {
        case none = "None"
        case phenolphthalein = "Phenolphthalein (8.2–10.0)"
        case bromothymol = "Bromothymol Blue (6.0–7.6)"
        case methylRed = "Methyl Red (4.4–6.2)"
        case methylOrange = "Methyl Orange (3.1–4.4)"
        var id: String { rawValue }

        var range: (Double, Double, Color)? {
            switch self {
            case .none: return nil
            case .phenolphthalein: return (8.2, 10.0, Color.pink)
            case .bromothymol: return (6.0, 7.6, Color.green)
            case .methylRed: return (4.4, 6.2, Color.orange)
            case .methylOrange: return (3.1, 4.4, Color.red)
            }
        }
    }

    private final class TitrationState: ObservableObject {
        @Published var titType: TitrationType = .weak
        @Published var pKa: Double = 4.76
        @Published var ca: Double = 0.10
        @Published var va: Double = 25.0
        @Published var cb: Double = 0.10
        @Published var indicator: IndicatorChoice = .phenolphthalein
    }

    @StateObject private var state = TitrationState()

    private var eqVolume: Double {
        guard state.cb > 0 else { return 25.0 }
        return (state.ca * state.va) / state.cb
    }

    private func computePH(vb: Double) -> Double {
        let kw = 1e-14
        let na = state.ca * state.va
        let nb = state.cb * vb
        let vTot = max(state.va + vb, 1e-6)
        if state.titType == .strong {
            if abs(na - nb) < 1e-9 { return 7.0 }
            if na > nb {
                let h = (na - nb) / vTot
                return -log10(max(h, 1e-14))
            } else {
                let oh = (nb - na) / vTot
                return 14.0 + log10(max(oh, 1e-14))
            }
        } else {
            let ka = pow(10.0, -state.pKa)
            if vb < 1e-9 {
                let h = (-ka + sqrt(ka * ka + 4 * ka * state.ca)) / 2.0
                return -log10(max(h, 1e-14))
            } else if nb < na - 1e-7 {
                let ha = (na - nb) / vTot
                let aMinus = nb / vTot
                return state.pKa + log10(max(aMinus, 1e-12) / max(ha, 1e-12))
            } else if abs(nb - na) <= 1e-7 {
                let cSalt = na / vTot
                let kb = kw / ka
                let oh = (-kb + sqrt(kb * kb + 4 * kb * cSalt)) / 2.0
                return 14.0 + log10(max(oh, 1e-14))
            } else {
                let oh = (nb - na) / vTot
                return 14.0 + log10(max(oh, 1e-14))
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Acid–Base Titration Curve Simulator", systemImage: "chart.xyaxis.line")
                    .font(graphik(13.5, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.86))
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.black.opacity(0.45))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                Picker("", selection: $state.titType) {
                    ForEach(TitrationType.allCases) { t in Text(t.rawValue).tag(t) }
                }
                .labelsHidden()
                .frame(width: 195)

                if state.titType == .weak {
                    compactNum("pKa", value: $state.pKa)
                }
                compactNum("[Acid] M", value: $state.ca)
                compactNum("V(Acid) mL", value: $state.va)
                compactNum("[Base] M", value: $state.cb)

                Picker("", selection: $state.indicator) {
                    ForEach(IndicatorChoice.allCases) { ind in Text(ind.rawValue).tag(ind) }
                }
                .labelsHidden()
                .frame(width: 190)
            }

            HStack(spacing: 14) {
                Canvas { ctx, size in
                    let padL: CGFloat = 34, padR: CGFloat = 14, padT: CGFloat = 12, padB: CGFloat = 24
                    let w = size.width - padL - padR
                    let h = size.height - padT - padB
                    let maxV = max(eqVolume * 2.0, 10.0)

                    // Indicator band
                    if let (low, high, col) = state.indicator.range {
                        let yTop = padT + h * CGFloat(1.0 - high / 14.0)
                        let yBot = padT + h * CGFloat(1.0 - low / 14.0)
                        ctx.fill(Path(CGRect(x: padL, y: yTop, width: w, height: max(2, yBot - yTop))), with: .color(col.opacity(0.16)))
                    }

                    // Axes
                    var axes = Path()
                    axes.move(to: CGPoint(x: padL, y: padT))
                    axes.addLine(to: CGPoint(x: padL, y: padT + h))
                    axes.addLine(to: CGPoint(x: padL + w, y: padT + h))
                    ctx.stroke(axes, with: .color(Color.black.opacity(0.28)), lineWidth: 1)

                    // pH 7 dashed line
                    let y7 = padT + h * 0.5
                    var p7 = Path()
                    p7.move(to: CGPoint(x: padL, y: y7))
                    p7.addLine(to: CGPoint(x: padL + w, y: y7))
                    ctx.stroke(p7, with: .color(Color.black.opacity(0.14)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                    // Curve
                    var curve = Path()
                    let steps = 120
                    for i in 0...steps {
                        let vb = maxV * Double(i) / Double(steps)
                        let ph = min(max(computePH(vb: vb), 0), 14)
                        let x = padL + w * CGFloat(vb / maxV)
                        let y = padT + h * CGFloat(1.0 - ph / 14.0)
                        if i == 0 { curve.move(to: CGPoint(x: x, y: y)) }
                        else { curve.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    ctx.stroke(curve, with: .color(Color(red: 0.04, green: 0.48, blue: 0.78)), lineWidth: 2.2)

                    // Equivalence point
                    let eqPH = computePH(vb: eqVolume)
                    let eqX = padL + w * CGFloat(eqVolume / maxV)
                    let eqY = padT + h * CGFloat(1.0 - eqPH / 14.0)
                    ctx.fill(Path(ellipseIn: CGRect(x: eqX - 4, y: eqY - 4, width: 8, height: 8)), with: .color(.red))

                    ctx.draw(Text("14").font(graphik(9)).foregroundColor(.secondary), at: CGPoint(x: padL - 14, y: padT + 4))
                    ctx.draw(Text("7").font(graphik(9)).foregroundColor(.secondary), at: CGPoint(x: padL - 12, y: y7))
                    ctx.draw(Text("0").font(graphik(9)).foregroundColor(.secondary), at: CGPoint(x: padL - 12, y: padT + h - 4))
                    ctx.draw(Text(String(format: "%.1f mL", eqVolume)).font(graphik(9, weight: .semibold)).foregroundColor(.red), at: CGPoint(x: eqX, y: padT + h + 12))
                }
                .frame(height: 170)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(0.82)))

                VStack(alignment: .leading, spacing: 6) {
                    Text(String(format: "Equivalence Volume: %.2f mL", eqVolume))
                        .font(graphik(11.5, weight: .bold))
                        .foregroundStyle(Color(red: 0.04, green: 0.48, blue: 0.69))
                    Text(String(format: "Initial pH: %.2f", computePH(vb: 0)))
                        .font(graphik(11.5, weight: .medium))
                    Text(String(format: "Equivalence pH: %.2f", computePH(vb: eqVolume)))
                        .font(graphik(11.5, weight: .medium))
                    if state.titType == .weak {
                        Text(String(format: "Half-Equivalence (%.2f mL): pH = pKa = %.2f", eqVolume * 0.5, state.pKa))
                            .font(graphik(11, weight: .medium))
                            .foregroundStyle(Color.black.opacity(0.65))
                    }
                    Spacer()
                }
                .frame(width: 215, alignment: .leading)
            }
        }
        .padding(14)
        .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.06), shape: RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: false))
    }

    private func compactNum(_ label: String, value: Binding<Double>) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(graphik(10.5, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.60))
            TextField("", value: value, format: .number)
                .textFieldStyle(.roundedBorder)
                .frame(width: 54)
                .font(graphik(11).monospacedDigit())
        }
    }
}

// MARK: - 3. IR Functional Group Peak Matcher Card (for SpectrumView)

struct IRPeakMatcherSection: View {
    struct IRPeak: Identifiable {
        let id = UUID()
        let group: String
        let wavenumber: Double
        let intensity: String
        let note: String
    }

    private final class IRState: ObservableObject {
        @Published var query: String = "acetic acid"
    }

    @StateObject private var state = IRState()

    private var matchedPeaks: [IRPeak] {
        let q = state.query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var peaks: [IRPeak] = []
        if q.contains("acetic") || q.contains("ethanoic") || q.contains("carboxylic") || q.contains("cooh") || q.contains("benzoic") {
            peaks.append(IRPeak(group: "O–H (Acid)", wavenumber: 3000, intensity: "broad", note: "2500–3300 cm⁻¹"))
            peaks.append(IRPeak(group: "C=O", wavenumber: 1715, intensity: "strong", note: "1700–1750 cm⁻¹"))
            peaks.append(IRPeak(group: "C–O", wavenumber: 1280, intensity: "strong", note: "1210–1320 cm⁻¹"))
        } else if q.contains("ethanol") || q.contains("alcohol") || q.contains("methanol") || q.contains("propanol") || q.contains("phenol") || q.contains("oh") {
            peaks.append(IRPeak(group: "O–H (Alcohol)", wavenumber: 3350, intensity: "broad", note: "3200–3600 cm⁻¹"))
            peaks.append(IRPeak(group: "C–H", wavenumber: 2940, intensity: "medium", note: "2850–3000 cm⁻¹"))
            peaks.append(IRPeak(group: "C–O", wavenumber: 1050, intensity: "strong", note: "1050–1150 cm⁻¹"))
        } else if q.contains("acetone") || q.contains("ketone") || q.contains("propanone") || q.contains("aldehyde") || q.contains("ester") || q.contains("acetate") {
            peaks.append(IRPeak(group: "C–H", wavenumber: 2960, intensity: "medium", note: "2850–3000 cm⁻¹"))
            peaks.append(IRPeak(group: "C=O", wavenumber: 1718, intensity: "strong", note: "1705–1750 cm⁻¹"))
        } else if q.contains("acetonitrile") || q.contains("nitrile") || q.contains("cyanide") || q.contains("cn") {
            peaks.append(IRPeak(group: "C–H", wavenumber: 2940, intensity: "weak", note: "2850–3000 cm⁻¹"))
            peaks.append(IRPeak(group: "C≡N", wavenumber: 2252, intensity: "medium", note: "2210–2260 cm⁻¹"))
        } else if q.contains("amine") || q.contains("amide") || q.contains("nh") || q.contains("ammonia") {
            peaks.append(IRPeak(group: "N–H", wavenumber: 3360, intensity: "medium", note: "3300–3500 cm⁻¹"))
            if q.contains("amide") {
                peaks.append(IRPeak(group: "C=O (Amide)", wavenumber: 1665, intensity: "strong", note: "1630–1690 cm⁻¹"))
            }
        } else if q.contains("alkene") || q.contains("ethene") || q.contains("benzene") || q.contains("aromatic") {
            peaks.append(IRPeak(group: "=C–H", wavenumber: 3060, intensity: "medium", note: "3000–3100 cm⁻¹"))
            peaks.append(IRPeak(group: "C=C", wavenumber: 1640, intensity: "medium", note: "1600–1680 cm⁻¹"))
        } else if !q.isEmpty {
            peaks.append(IRPeak(group: "C–H", wavenumber: 2930, intensity: "medium", note: "2850–3000 cm⁻¹"))
            peaks.append(IRPeak(group: "Fingerprint", wavenumber: 1450, intensity: "medium", note: "1350–1500 cm⁻¹"))
        }
        return peaks
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("IR Functional Group Peak Matcher")
                    .font(graphik(12.5, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.84))
                TextField("e.g. acetic acid, ethanol, acetone, acetonitrile", text: $state.query)
                    .textFieldStyle(.roundedBorder)
                    .font(graphik(11.5))
            }

            if !matchedPeaks.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(matchedPeaks) { p in
                            Text("\(p.group) • \(p.note) (\(p.intensity))")
                                .font(graphik(10.5, weight: .semibold))
                                .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.cyan.opacity(0.12)))
                        }
                    }
                }
            }

            Canvas { ctx, size in
                let padL: CGFloat = 10, padR: CGFloat = 10, padT: CGFloat = 8, padB: CGFloat = 18
                let w = size.width - padL - padR
                let h = size.height - padT - padB

                var path = Path()
                let steps = 180
                for i in 0...steps {
                    let wn = 4000.0 - (3500.0 * Double(i) / Double(steps))
                    var transmittance = 0.94
                    for p in matchedPeaks {
                        let width = p.intensity == "broad" ? 210.0 : 55.0
                        let depth = p.intensity == "strong" ? 0.76 : (p.intensity == "broad" ? 0.58 : 0.48)
                        let d = (wn - p.wavenumber) / width
                        transmittance -= depth * exp(-d * d)
                    }
                    transmittance = max(0.08, min(0.96, transmittance))
                    let x = padL + w * CGFloat(i) / CGFloat(steps)
                    let y = padT + h * CGFloat(1.0 - transmittance)
                    if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
                ctx.stroke(path, with: .color(Color(red: 0.04, green: 0.48, blue: 0.78)), lineWidth: 1.8)

                for wn in [4000, 3000, 2000, 1500, 1000, 500] {
                    let x = padL + w * CGFloat((4000.0 - Double(wn)) / 3500.0)
                    ctx.draw(Text("\(wn)").font(graphik(8.5)).foregroundColor(.secondary), at: CGPoint(x: x, y: padT + h + 9))
                }
            }
            .frame(height: 92)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(0.80)))
        }
        .padding(.top, 4)
    }
}
