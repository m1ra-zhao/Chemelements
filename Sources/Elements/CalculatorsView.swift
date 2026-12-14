import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

private final class CalculatorsState: ObservableObject {
    // 1. Ideal Gas
    @Published var gasSolve: String = "P"
    @Published var gasP: Double = 101.3
    @Published var gasV: Double = 22.4
    @Published var gasN: Double = 1.0
    @Published var gasT: Double = 273.15

    // 2. Gibbs Free Energy
    @Published var gibbsSolve: String = "G"
    @Published var gibbsG: Double = -32.96
    @Published var gibbsH: Double = -92.2
    @Published var gibbsS: Double = -198.7
    @Published var gibbsT: Double = 298.15

    // 3. Dilution
    @Published var dilSolve: String = "c2"
    @Published var dilC1: Double = 2.0
    @Published var dilV1: Double = 25.0
    @Published var dilC2: Double = 0.5
    @Published var dilV2: Double = 100.0

    // 4. pH / pOH
    @Published var phMode: String = "pH"
    @Published var phVal: Double = 7.0

    // 5. Galvanic Cell
    @Published var selectedAnodeID: String = "Zn"
    @Published var selectedCathodeID: String = "Cu"
}

struct CalculatorsView: View {
    @StateObject private var state = CalculatorsState()

    private struct HalfCell: Identifiable, Hashable {
        let id: String
        let label: String
        let e0: Double
        let n: Int
    }

    private let anodeCells: [HalfCell] = [
        HalfCell(id: "Li", label: "Li⁺ / Li (−3.04 V)", e0: -3.04, n: 1),
        HalfCell(id: "K", label: "K⁺ / K (−2.93 V)", e0: -2.93, n: 1),
        HalfCell(id: "Mg", label: "Mg²⁺ / Mg (−2.37 V)", e0: -2.37, n: 2),
        HalfCell(id: "Al", label: "Al³⁺ / Al (−1.66 V)", e0: -1.66, n: 3),
        HalfCell(id: "Zn", label: "Zn²⁺ / Zn (−0.76 V)", e0: -0.76, n: 2),
        HalfCell(id: "Fe", label: "Fe²⁺ / Fe (−0.44 V)", e0: -0.44, n: 2),
        HalfCell(id: "Ni", label: "Ni²⁺ / Ni (−0.26 V)", e0: -0.26, n: 2),
        HalfCell(id: "Sn", label: "Sn²⁺ / Sn (−0.14 V)", e0: -0.14, n: 2),
        HalfCell(id: "Pb", label: "Pb²⁺ / Pb (−0.13 V)", e0: -0.13, n: 2),
        HalfCell(id: "H2", label: "2H⁺ / H₂ (0.00 V)", e0: 0.00, n: 2),
        HalfCell(id: "Cu", label: "Cu²⁺ / Cu (+0.34 V)", e0: 0.34, n: 2),
        HalfCell(id: "I2", label: "I₂ / I⁻ (+0.54 V)", e0: 0.54, n: 2),
        HalfCell(id: "Fe3", label: "Fe³⁺ / Fe²⁺ (+0.77 V)", e0: 0.77, n: 1),
        HalfCell(id: "Ag", label: "Ag⁺ / Ag (+0.80 V)", e0: 0.80, n: 1),
        HalfCell(id: "Br2", label: "Br₂ / Br⁻ (+1.07 V)", e0: 1.07, n: 2),
        HalfCell(id: "Cl2", label: "Cl₂ / Cl⁻ (+1.36 V)", e0: 1.36, n: 2),
        HalfCell(id: "MnO4", label: "MnO₄⁻ / Mn²⁺ (+1.51 V)", e0: 1.51, n: 5)
    ]

    private let cathodeCells: [HalfCell] = [
        HalfCell(id: "Mg", label: "Mg²⁺ / Mg (−2.37 V)", e0: -2.37, n: 2),
        HalfCell(id: "Zn", label: "Zn²⁺ / Zn (−0.76 V)", e0: -0.76, n: 2),
        HalfCell(id: "Fe", label: "Fe²⁺ / Fe (−0.44 V)", e0: -0.44, n: 2),
        HalfCell(id: "H2", label: "2H⁺ / H₂ (0.00 V)", e0: 0.00, n: 2),
        HalfCell(id: "Cu", label: "Cu²⁺ / Cu (+0.34 V)", e0: 0.34, n: 2),
        HalfCell(id: "I2", label: "I₂ / I⁻ (+0.54 V)", e0: 0.54, n: 2),
        HalfCell(id: "Fe3", label: "Fe³⁺ / Fe²⁺ (+0.77 V)", e0: 0.77, n: 1),
        HalfCell(id: "Ag", label: "Ag⁺ / Ag (+0.80 V)", e0: 0.80, n: 1),
        HalfCell(id: "Br2", label: "Br₂ / Br⁻ (+1.07 V)", e0: 1.07, n: 2),
        HalfCell(id: "Cl2", label: "Cl₂ / Cl⁻ (+1.36 V)", e0: 1.36, n: 2),
        HalfCell(id: "MnO4", label: "MnO₄⁻ / Mn²⁺ (+1.51 V)", e0: 1.51, n: 5),
        HalfCell(id: "F2", label: "F₂ / F⁻ (+2.87 V)", e0: 2.87, n: 2)
    ]

    var body: some View {
        VStack(spacing: 14) {
            headerBar

            ScrollView {
                VStack(spacing: 14) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        idealGasCard
                        gibbsCard
                        dilutionCard
                        phCard
                    }

                    galvanicCard
                }
                .padding(2)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 18)
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Chemistry Calculators")
                    .font(graphik(20, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.88))
                Text("Interactive solvers for Ideal Gas, Thermodynamics, Dilution, pH & Galvanic Cells")
                    .font(graphik(12))
                    .foregroundStyle(Color.black.opacity(0.52))
            }
            Spacer()
            Text("5 Interactive Solvers")
                .font(graphik(11, weight: .semibold))
                .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.cyan.opacity(0.14)))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 18, style: .continuous), interactive: false))
    }

    // MARK: - 1. Ideal Gas

    private var idealGasOutput: String {
        let r = 8.31446
        switch state.gasSolve {
        case "P":
            guard state.gasV > 0 else { return "Enter V > 0" }
            return String(format: "P = %.2f kPa", (state.gasN * r * state.gasT) / state.gasV)
        case "V":
            guard state.gasP > 0 else { return "Enter P > 0" }
            return String(format: "V = %.3f L", (state.gasN * r * state.gasT) / state.gasP)
        case "n":
            guard state.gasT > 0 else { return "Enter T > 0" }
            return String(format: "n = %.4f mol", (state.gasP * state.gasV) / (r * state.gasT))
        default:
            guard state.gasN > 0 else { return "Enter n > 0" }
            return String(format: "T = %.2f K (%.2f °C)", (state.gasP * state.gasV) / (state.gasN * r), (state.gasP * state.gasV) / (state.gasN * r) - 273.15)
        }
    }

    private var idealGasCard: some View {
        calcCard(title: "Ideal Gas (PV = nRT)", output: idealGasOutput) {
            HStack(spacing: 8) {
                Text("Solve:")
                    .font(graphik(11.5, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.60))
                Picker("", selection: $state.gasSolve) {
                    Text("P").tag("P")
                    Text("V").tag("V")
                    Text("n").tag("n")
                    Text("T").tag("T")
                }
                .labelsHidden()
                .frame(width: 68)

                numField("P(kPa)", value: $state.gasP, disabled: state.gasSolve == "P")
                numField("V(L)", value: $state.gasV, disabled: state.gasSolve == "V")
                numField("n(mol)", value: $state.gasN, disabled: state.gasSolve == "n")
                numField("T(K)", value: $state.gasT, disabled: state.gasSolve == "T")
            }
        }
    }

    // MARK: - 2. Gibbs Free Energy

    private var gibbsOutput: String {
        switch state.gibbsSolve {
        case "G":
            let g = state.gibbsH - state.gibbsT * (state.gibbsS / 1000.0)
            let status = g < -1e-6 ? "Spontaneous" : (g > 1e-6 ? "Non-spontaneous" : "At Equilibrium")
            return String(format: "ΔG = %.2f kJ/mol (%@)", g, status)
        case "H":
            let h = state.gibbsG + state.gibbsT * (state.gibbsS / 1000.0)
            return String(format: "ΔH = %.2f kJ/mol", h)
        case "S":
            guard abs(state.gibbsT) > 1e-9 else { return "Enter T ≠ 0" }
            let s = ((state.gibbsH - state.gibbsG) / state.gibbsT) * 1000.0
            return String(format: "ΔS = %.2f J/(K·mol)", s)
        default:
            guard abs(state.gibbsS) > 1e-9 else { return "Enter ΔS ≠ 0" }
            let t = (state.gibbsH - state.gibbsG) / (state.gibbsS / 1000.0)
            return String(format: "T = %.2f K (%.2f °C)", t, t - 273.15)
        }
    }

    private var gibbsCard: some View {
        calcCard(title: "Gibbs Free Energy (ΔG = ΔH − TΔS)", output: gibbsOutput) {
            HStack(spacing: 8) {
                Text("Solve:")
                    .font(graphik(11.5, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.60))
                Picker("", selection: $state.gibbsSolve) {
                    Text("ΔG").tag("G")
                    Text("ΔH").tag("H")
                    Text("ΔS").tag("S")
                    Text("T").tag("T")
                }
                .labelsHidden()
                .frame(width: 68)

                numField("ΔG(kJ)", value: $state.gibbsG, disabled: state.gibbsSolve == "G")
                numField("ΔH(kJ)", value: $state.gibbsH, disabled: state.gibbsSolve == "H")
                numField("ΔS(J/K)", value: $state.gibbsS, disabled: state.gibbsSolve == "S")
                numField("T(K)", value: $state.gibbsT, disabled: state.gibbsSolve == "T")
            }
        }
    }

    // MARK: - 3. Dilution

    private var dilutionOutput: String {
        switch state.dilSolve {
        case "c2":
            guard state.dilV2 > 0 else { return "Enter V₂ > 0" }
            return String(format: "c₂ = %.4f M", (state.dilC1 * state.dilV1) / state.dilV2)
        case "V2":
            guard state.dilC2 > 0 else { return "Enter c₂ > 0" }
            return String(format: "V₂ = %.2f mL", (state.dilC1 * state.dilV1) / state.dilC2)
        case "c1":
            guard state.dilV1 > 0 else { return "Enter V₁ > 0" }
            return String(format: "c₁ = %.4f M", (state.dilC2 * state.dilV2) / state.dilV1)
        default:
            guard state.dilC1 > 0 else { return "Enter c₁ > 0" }
            return String(format: "V₁ = %.2f mL", (state.dilC2 * state.dilV2) / state.dilC1)
        }
    }

    private var dilutionCard: some View {
        calcCard(title: "Dilution (c₁V₁ = c₂V₂)", output: dilutionOutput) {
            HStack(spacing: 8) {
                Text("Solve:")
                    .font(graphik(11.5, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.60))
                Picker("", selection: $state.dilSolve) {
                    Text("c₂").tag("c2")
                    Text("V₂").tag("V2")
                    Text("c₁").tag("c1")
                    Text("V₁").tag("V1")
                }
                .labelsHidden()
                .frame(width: 68)

                numField("c₁(M)", value: $state.dilC1, disabled: state.dilSolve == "c1")
                numField("V₁(mL)", value: $state.dilV1, disabled: state.dilSolve == "V1")
                numField("c₂(M)", value: $state.dilC2, disabled: state.dilSolve == "c2")
                numField("V₂(mL)", value: $state.dilV2, disabled: state.dilSolve == "V2")
            }
        }
    }

    // MARK: - 4. pH / pOH

    private var phOutput: String {
        let ph: Double
        switch state.phMode {
        case "pH":
            ph = state.phVal
        case "pOH":
            ph = 14.0 - state.phVal
        case "H":
            guard state.phVal > 0 else { return "Enter [H⁺] > 0" }
            ph = -log10(state.phVal)
        default:
            guard state.phVal > 0 else { return "Enter [OH⁻] > 0" }
            ph = 14.0 + log10(state.phVal)
        }
        let poh = 14.0 - ph
        let hConc = pow(10.0, -ph)
        let ohConc = pow(10.0, -poh)
        return String(format: "pH = %.2f • [H⁺] = %.2e M • pOH = %.2f • [OH⁻] = %.2e M", ph, hConc, poh, ohConc)
    }

    private var phCard: some View {
        calcCard(title: "pH / [H⁺] / pOH / [OH⁻] (25 °C)", output: phOutput) {
            HStack(spacing: 10) {
                Text("Input:")
                    .font(graphik(11.5, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.60))
                Picker("", selection: $state.phMode) {
                    Text("pH").tag("pH")
                    Text("[H⁺] M").tag("H")
                    Text("pOH").tag("pOH")
                    Text("[OH⁻] M").tag("OH")
                }
                .labelsHidden()
                .frame(width: 100)

                numField("Value", value: $state.phVal, disabled: false)
                    .frame(maxWidth: 140)
                Spacer()
            }
        }
    }

    // MARK: - 5. Galvanic Cell

    private func gcd(_ a: Int, _ b: Int) -> Int {
        var x = abs(a), y = abs(b)
        while y != 0 { let t = x % y; x = y; y = t }
        return max(1, x)
    }

    private var galvanicOutput: String {
        let anode = anodeCells.first(where: { $0.id == state.selectedAnodeID }) ?? anodeCells[4]
        let cathode = cathodeCells.first(where: { $0.id == state.selectedCathodeID }) ?? cathodeCells[4]
        let eCell = cathode.e0 - anode.e0
        let n = (anode.n * cathode.n) / gcd(anode.n, cathode.n)
        let dg = -Double(n) * 96.485 * eCell
        let status = eCell > 1e-6 ? "Spontaneous" : (eCell < -1e-6 ? "Non-spontaneous" : "Equilibrium")
        return String(format: "E°cell = %+.2f V • n = %d e⁻ • ΔG° = %.1f kJ/mol (%@)", eCell, n, dg, status)
    }

    private var galvanicCard: some View {
        calcCard(title: "Galvanic Cell (E°cell = E°cathode − E°anode & ΔG° = −nFE°cell)", output: galvanicOutput) {
            HStack(spacing: 16) {
                HStack(spacing: 8) {
                    Text("Anode (Ox):")
                        .font(graphik(12, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.65))
                    Picker("", selection: $state.selectedAnodeID) {
                        ForEach(anodeCells) { cell in
                            Text(cell.label).tag(cell.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 220)
                }

                HStack(spacing: 8) {
                    Text("Cathode (Red):")
                        .font(graphik(12, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.65))
                    Picker("", selection: $state.selectedCathodeID) {
                        ForEach(cathodeCells) { cell in
                            Text(cell.label).tag(cell.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 220)
                }

                Spacer()
            }
        }
    }

    // MARK: - Helpers

    private func calcCard<Content: View>(title: String, output: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(graphik(14, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.88))

            content()

            Text(output)
                .font(graphik(13, weight: .bold).monospacedDigit())
                .foregroundStyle(Color(red: 0.04, green: 0.48, blue: 0.69))
                .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: false))
    }

    private func numField(_ label: String, value: Binding<Double>, disabled: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(graphik(10, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.55))
            TextField("", value: value, format: .number)
                .textFieldStyle(.roundedBorder)
                .font(graphik(12, weight: .medium).monospacedDigit())
                .disabled(disabled)
                .opacity(disabled ? 0.45 : 1.0)
        }
    }
}
