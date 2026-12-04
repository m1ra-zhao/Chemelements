import Combine
import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

/// Renders chemical/math strings with crisp SwiftUI baseline-offset subscripts & superscripts
/// so Graphik never clips Unicode subscript/superscript glyphs like ₁₀, ₃, or ⊖.
private func richChemText(_ raw: String, size: CGFloat, weight: Font.Weight = .semibold) -> Text {
    let subMap: [Character: String] = [
        "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4",
        "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9",
        "ₐ": "a", "ₑ": "e", "ₚ": "p", "ₙ": "n", "ₘ": "m",
        "f": "f", "c": "c", "w": "w", "A": "A"
    ]
    let unicodeSubs: Set<Character> = ["₀", "₁", "₂", "₃", "₄", "₅", "₆", "₇", "₈", "₉", "ₐ", "ₑ", "ₚ", "ₙ", "ₘ"]
    let supMap: [Character: String] = [
        "⁰": "0", "¹": "1", "²": "2", "³": "3", "⁴": "4",
        "⁵": "5", "⁶": "6", "⁷": "7", "⁸": "8", "⁹": "9",
        "⁺": "+", "⁻": "−", "ⁿ": "n", "⊖": "⊖"
    ]

    var result = Text("")
    var normalBuf = ""
    let chars = Array(raw)
    var i = 0

    func flushNormal() {
        if !normalBuf.isEmpty {
            result = result + Text(normalBuf).font(graphik(size, weight: weight))
            normalBuf = ""
        }
    }

    while i < chars.count {
        let ch = chars[i]
        // Explicit "_" marker for subscripts like K_w, c_w, ΔH_f, ΔH_c, N_A
        if ch == "_" && i + 1 < chars.count {
            flushNormal()
            let next = String(chars[i + 1])
            result = result + Text(next)
                .font(graphik(max(8.5, size * 0.70), weight: weight))
                .baselineOffset(-size * 0.20)
            i += 2
            continue
        }
        if unicodeSubs.contains(ch), let mapped = subMap[ch] {
            flushNormal()
            result = result + Text(mapped)
                .font(graphik(max(8.5, size * 0.70), weight: weight))
                .baselineOffset(-size * 0.20)
            i += 1
            continue
        }
        if let mapped = supMap[ch] {
            flushNormal()
            result = result + Text(mapped)
                .font(graphik(max(8.5, size * 0.68), weight: weight))
                .baselineOffset(size * 0.34)
            i += 1
            continue
        }
        normalBuf.append(ch)
        i += 1
    }
    flushNormal()
    return result
}

final class FormulasConstantsStore: ObservableObject {
    @Published var searchQuery: String = ""
    @Published var showSIMultipliers: Bool = true
    @Published var selectedTab: DataBookletTab = .formulasConstants
}

// MARK: - Models (IB Chemistry Data Booklet 2025, Version 1.1)

private enum EquationDisplay {
    case inline(String)
    case fraction(lhs: String, num: String, den: String, suffix: String = "")
    case doubleFraction(num1: String, den1: String, op: String, num2: String, den2: String)
    case arrheniusExp
    case arrheniusLn
    case phPair
    case uncertaintySum
    case uncertaintyProduct
    case uncertaintyPower
}

private struct FormulaItem: Identifiable {
    let id = UUID()
    let title: String
    let category: String
    let display: EquationDisplay
    let copyText: String
    let searchKeywords: String
}

private struct ConstantItem: Identifiable {
    let id = UUID()
    let quantity: String
    let symbol: String
    let value: String
}

private struct SIMultiplierItem: Identifiable {
    let id = UUID()
    let prefix: String
    let abbreviation: String
    let value: String
}

private enum IBDataBookletContent {
    static let formulas: [FormulaItem] = [
        FormulaItem(
            title: "Wave Equation",
            category: "Waves & Photons",
            display: .inline("c = fλ"),
            copyText: "c = fλ",
            searchKeywords: "speed light frequency wavelength c f lambda"
        ),
        FormulaItem(
            title: "Photon Energy",
            category: "Waves & Photons",
            display: .inline("E = hf"),
            copyText: "E = hf",
            searchKeywords: "energy planck frequency photon E h f"
        ),
        FormulaItem(
            title: "Moles from Mass",
            category: "Stoichiometry",
            display: .fraction(lhs: "n =", num: "m", den: "M"),
            copyText: "n = m / M",
            searchKeywords: "moles mass molar mass n m M"
        ),
        FormulaItem(
            title: "Moles from Concentration",
            category: "Stoichiometry",
            display: .inline("n = CV"),
            copyText: "n = CV",
            searchKeywords: "moles concentration volume n C V"
        ),
        FormulaItem(
            title: "Ideal Gas Law",
            category: "Gases",
            display: .inline("PV = nRT"),
            copyText: "PV = nRT",
            searchKeywords: "ideal gas law pressure volume temperature PV nRT"
        ),
        FormulaItem(
            title: "Combined Gas Law",
            category: "Gases",
            display: .doubleFraction(num1: "P₁V₁", den1: "T₁", op: "=", num2: "P₂V₂", den2: "T₂"),
            copyText: "(P₁V₁) / T₁ = (P₂V₂) / T₂",
            searchKeywords: "combined gas law pressure volume temperature P1 V1 T1 P2 V2 T2"
        ),
        FormulaItem(
            title: "Heat Energy (Calorimetry)",
            category: "Thermochemistry",
            display: .inline("Q = mcΔT"),
            copyText: "Q = mcΔT",
            searchKeywords: "heat calorimetry specific heat capacity Q m c delta T"
        ),
        FormulaItem(
            title: "Percentage Atom Economy",
            category: "Green Chemistry",
            display: .fraction(lhs: "% atom economy =", num: "molar mass of desired product", den: "molar mass of all reactants", suffix: "× 100"),
            copyText: "% atom economy = (molar mass of desired product / molar mass of all reactants) × 100",
            searchKeywords: "atom economy percentage yield molar mass"
        ),
        FormulaItem(
            title: "Enthalpy from Formation",
            category: "Thermochemistry",
            display: .inline("ΔH⊖ = ∑(ΔH_f⊖ products) − ∑(ΔH_f⊖ reactants)"),
            copyText: "ΔH⊖ = ∑(ΔHf⊖ products) − ∑(ΔHf⊖ reactants)",
            searchKeywords: "enthalpy formation products reactants delta H"
        ),
        FormulaItem(
            title: "Enthalpy from Combustion",
            category: "Thermochemistry",
            display: .inline("ΔH⊖ = ∑(ΔH_c⊖ reactants) − ∑(ΔH_c⊖ products)"),
            copyText: "ΔH⊖ = ∑(ΔHc⊖ reactants) − ∑(ΔHc⊖ products)",
            searchKeywords: "enthalpy combustion reactants products delta H"
        ),
        FormulaItem(
            title: "Gibbs Free Energy",
            category: "Thermodynamics",
            display: .inline("ΔG⊖ = ΔH⊖ − TΔS⊖"),
            copyText: "ΔG⊖ = ΔH⊖ − TΔS⊖",
            searchKeywords: "gibbs free energy enthalpy entropy delta G H S T"
        ),
        FormulaItem(
            title: "Non-Standard Gibbs Energy",
            category: "Thermodynamics",
            display: .inline("ΔG = ΔG⊖ + RT ln Q"),
            copyText: "ΔG = ΔG⊖ + RT ln Q",
            searchKeywords: "gibbs free energy reaction quotient Q R T"
        ),
        FormulaItem(
            title: "Gibbs Energy & Equilibrium",
            category: "Thermodynamics",
            display: .inline("ΔG⊖ = −RT ln K"),
            copyText: "ΔG⊖ = −RT ln K",
            searchKeywords: "gibbs equilibrium constant K R T"
        ),
        FormulaItem(
            title: "Gibbs Energy & Cell Potential",
            category: "Electrochemistry",
            display: .inline("ΔG⊖ = −nFE⊖"),
            copyText: "ΔG⊖ = −nFE⊖",
            searchKeywords: "gibbs faraday cell potential electrochemistry n F E"
        ),
        FormulaItem(
            title: "Arrhenius Equation",
            category: "Kinetics",
            display: .arrheniusExp,
            copyText: "k = A e^(-Ea / RT)",
            searchKeywords: "arrhenius rate constant activation energy Ea R T A"
        ),
        FormulaItem(
            title: "Arrhenius Equation (Linear)",
            category: "Kinetics",
            display: .arrheniusLn,
            copyText: "ln k = (−Ea / RT) + ln A",
            searchKeywords: "arrhenius ln k activation energy linear Ea R T A"
        ),
        FormulaItem(
            title: "pH Definition",
            category: "Acids & Bases",
            display: .phPair,
            copyText: "pH = −log₁₀[H₃O⁺]  or  pH = −log₁₀[H⁺]",
            searchKeywords: "pH hydronium hydrogen ion log acid base"
        ),
        FormulaItem(
            title: "Ionic Product of Water",
            category: "Acids & Bases",
            display: .inline("K_w = [H⁺][OH⁻]"),
            copyText: "Kw = [H⁺][OH⁻]",
            searchKeywords: "Kw water ionic product H+ OH- acid base"
        ),
        FormulaItem(
            title: "pOH Definition",
            category: "Acids & Bases",
            display: .inline("pOH = −log₁₀[OH⁻]"),
            copyText: "pOH = −log₁₀[OH⁻]",
            searchKeywords: "pOH hydroxide log acid base"
        ),
        FormulaItem(
            title: "Uncertainty (Addition / Subtraction)",
            category: "Uncertainties",
            display: .uncertaintySum,
            copyText: "If y = a ± b, then Δy = Δa + Δb",
            searchKeywords: "uncertainty error propagation addition subtraction"
        ),
        FormulaItem(
            title: "Uncertainty (Multiplication / Division)",
            category: "Uncertainties",
            display: .uncertaintyProduct,
            copyText: "If y = ab/c, then Δy/y = Δa/a + Δb/b + Δc/c",
            searchKeywords: "uncertainty error propagation multiplication division fractional"
        ),
        FormulaItem(
            title: "Uncertainty (Powers)",
            category: "Uncertainties",
            display: .uncertaintyPower,
            copyText: "If y = aⁿ, then Δy/y = |n (Δa/a)|",
            searchKeywords: "uncertainty error propagation power exponent"
        )
    ]

    static let constants: [ConstantItem] = [
        ConstantItem(quantity: "Elementary charge", symbol: "e", value: "1.602177 × 10⁻¹⁹ C"),
        ConstantItem(quantity: "Electron rest mass", symbol: "mₑ", value: "9.109384 × 10⁻³¹ kg"),
        ConstantItem(quantity: "Proton rest mass", symbol: "mₚ", value: "1.672622 × 10⁻²⁷ kg"),
        ConstantItem(quantity: "Neutron rest mass", symbol: "mₙ", value: "1.674927 × 10⁻²⁷ kg"),
        ConstantItem(quantity: "Speed of light in vacuum", symbol: "c", value: "3.00 × 10⁸ m s⁻¹"),
        ConstantItem(quantity: "Planck constant", symbol: "h", value: "6.63 × 10⁻³⁴ J s"),
        ConstantItem(quantity: "Avogadro constant", symbol: "N_A", value: "6.02 × 10²³ mol⁻¹"),
        ConstantItem(quantity: "Gas constant", symbol: "R", value: "8.31 J K⁻¹ mol⁻¹"),
        ConstantItem(quantity: "Molar volume of an ideal gas at STP", symbol: "Vₘ", value: "2.27 × 10⁻² m³ mol⁻¹ = 22.7 dm³ mol⁻¹"),
        ConstantItem(quantity: "Specific heat capacity of water", symbol: "c_w", value: "4.18 kJ kg⁻¹ K⁻¹ = 4.18 J g⁻¹ K⁻¹"),
        ConstantItem(quantity: "Ionic product constant for water at 298.15 K", symbol: "K_w", value: "1.00 × 10⁻¹⁴ mol² dm⁻⁶"),
        ConstantItem(quantity: "Faraday constant", symbol: "F", value: "9.65 × 10⁴ C mol⁻¹")
    ]

    static let standardConditions: [(String, String)] = [
        ("Temperature conversion", "Temperature (K) = temperature (°C) + 273.15"),
        ("Volume conversion", "1 dm³ = 1 litre = 1 × 10⁻³ m³ = 1 × 10³ cm³"),
        ("STP conditions", "273.15 K and 100 kPa"),
        ("SATP conditions", "298.15 K and 100 kPa")
    ]

    static let siMultipliers: [SIMultiplierItem] = [
        SIMultiplierItem(prefix: "peta", abbreviation: "P", value: "10¹⁵"),
        SIMultiplierItem(prefix: "tera", abbreviation: "T", value: "10¹²"),
        SIMultiplierItem(prefix: "giga", abbreviation: "G", value: "10⁹"),
        SIMultiplierItem(prefix: "mega", abbreviation: "M", value: "10⁶"),
        SIMultiplierItem(prefix: "kilo", abbreviation: "k", value: "10³"),
        SIMultiplierItem(prefix: "hecto", abbreviation: "h", value: "10²"),
        SIMultiplierItem(prefix: "deca", abbreviation: "da", value: "10¹"),
        SIMultiplierItem(prefix: "deci", abbreviation: "d", value: "10⁻¹"),
        SIMultiplierItem(prefix: "centi", abbreviation: "c", value: "10⁻²"),
        SIMultiplierItem(prefix: "milli", abbreviation: "m", value: "10⁻³"),
        SIMultiplierItem(prefix: "micro", abbreviation: "μ", value: "10⁻⁶"),
        SIMultiplierItem(prefix: "nano", abbreviation: "n", value: "10⁻⁹"),
        SIMultiplierItem(prefix: "pico", abbreviation: "p", value: "10⁻¹²"),
        SIMultiplierItem(prefix: "femto", abbreviation: "f", value: "10⁻¹⁵")
    ]
}

// MARK: - Main View

struct FormulasConstantsView: View {
    @ObservedObject var store: FormulasConstantsStore

    private var filteredFormulas: [FormulaItem] {
        let q = store.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return IBDataBookletContent.formulas }
        return IBDataBookletContent.formulas.filter {
            $0.title.lowercased().contains(q)
                || $0.category.lowercased().contains(q)
                || $0.copyText.lowercased().contains(q)
                || $0.searchKeywords.lowercased().contains(q)
        }
    }

    private var filteredConstants: [ConstantItem] {
        let q = store.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return IBDataBookletContent.constants }
        return IBDataBookletContent.constants.filter {
            $0.quantity.lowercased().contains(q)
                || $0.symbol.lowercased().contains(q)
                || $0.value.lowercased().contains(q)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            headerAndSearchBar

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(DataBookletTab.allCases) { tab in
                        let isSel = store.selectedTab == tab
                        Button {
                            store.selectedTab = tab
                        } label: {
                            Text(tab.rawValue)
                                .font(graphik(11.5, weight: isSel ? .semibold : .medium))
                                .foregroundStyle(isSel ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.68))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .contentShape(Capsule())
                                .modifier(LiquidGlassTileModifier(tint: isSel ? Color.cyan.opacity(0.18) : Color.white.opacity(0.32), shape: Capsule(), interactive: true))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 2)
            }

            if store.selectedTab == .bondLengthsEnthalpies {
                HStack(alignment: .top, spacing: 16) {
                    IBDataTableDetailView(spec: IBDataTablesCatalog.bondLengthsSpec, searchQuery: store.searchQuery)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    IBDataTableDetailView(spec: IBDataTablesCatalog.bondEnthalpiesSpec, searchQuery: store.searchQuery)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxHeight: .infinity)
            } else if store.selectedTab == .spectra {
                HStack(alignment: .top, spacing: 16) {
                    VStack(spacing: 14) {
                        IBDataTableDetailView(spec: IBDataTablesCatalog.infraredSpec, searchQuery: store.searchQuery)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        IBDataTableDetailView(spec: IBDataTablesCatalog.massSpecSpec, searchQuery: store.searchQuery)
                            .frame(maxWidth: .infinity)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    IBDataTableDetailView(spec: IBDataTablesCatalog.nmrSpec, searchQuery: store.searchQuery)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxHeight: .infinity)
            } else if let spec = IBDataTablesCatalog.spec(for: store.selectedTab) {
                if store.selectedTab == .thermodynamic || store.selectedTab == .combustion || store.selectedTab == .lattice {
                    let mid = (spec.rows.count + 1) / 2
                    let leftSpec = IBDataTableSpec(title: spec.title, subtitle: spec.subtitle, columns: spec.columns, rows: Array(spec.rows.prefix(mid)))
                    let rightSpec = IBDataTableSpec(title: "\(spec.title) (cont.)", subtitle: spec.subtitle, columns: spec.columns, rows: Array(spec.rows.dropFirst(mid)))
                    HStack(alignment: .top, spacing: 16) {
                        IBDataTableDetailView(spec: leftSpec, searchQuery: store.searchQuery)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        IBDataTableDetailView(spec: rightSpec, searchQuery: store.searchQuery)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    IBDataTableDetailView(spec: spec, searchQuery: store.searchQuery)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                HStack(alignment: .top, spacing: 16) {
                    formulasBlock
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    constantsBlock
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 18)
    }

    private var headerAndSearchBar: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Formulas & Constants")
                    .font(graphik(20, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.88))
                Text("IB Chemistry Data Booklet (First assessment 2025, Version 1.1)")
                    .font(graphik(12))
                    .foregroundStyle(Color.black.opacity(0.52))
            }

            Spacer()

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.45))

                TextField("Filter equations or constants (e.g. Gibbs, Planck, pH, gas)...", text: $store.searchQuery)
                    .textFieldStyle(.plain)
                    .font(graphik(12.5))

                if !store.searchQuery.isEmpty {
                    Button {
                        store.searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.black.opacity(0.55))
                            .padding(4)
                            .contentShape(Circle())
                            .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.05), shape: Circle(), interactive: true))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(width: 380)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.black.opacity(0.035))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.black.opacity(0.025))
        }
    }

    // MARK: - Block 1: Formulas

    private var formulasBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Formulas", systemImage: "function")
                    .font(graphik(15.5, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.88))
                Spacer()
                Text("\(filteredFormulas.count) equations")
                    .font(graphik(11, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.cyan.opacity(0.12)))
            }

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(filteredFormulas) { item in
                        formulaRow(item)
                    }
                }
                .padding(.trailing, 4)
            }
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.black.opacity(0.025))
        }
    }

    private func formulaRow(_ item: FormulaItem) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(item.category.uppercased())
                    .font(graphik(9.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                Text(item.title)
                    .font(graphik(12, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.75))
            }
            .frame(width: 145, alignment: .leading)

            Spacer(minLength: 4)

            equationView(item.display)
                .foregroundStyle(Color.black.opacity(0.90))
                .padding(.vertical, 4)

            Spacer(minLength: 4)

            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(item.copyText, forType: .string)
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.65))
                    .padding(7)
                    .contentShape(Circle())
                    .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.04), shape: Circle(), interactive: true))
            }
            .buttonStyle(.plain)
            .help("Copy equation")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.82))
        }
    }

    @ViewBuilder
    private func equationView(_ display: EquationDisplay) -> some View {
        switch display {
        case .inline(let text):
            richChemText(text, size: 14, weight: .semibold)
                .multilineTextAlignment(.center)
                .padding(.vertical, 4)

        case .fraction(let lhs, let num, let den, let suffix):
            let isLong = num.count > 16 || den.count > 16
            HStack(spacing: 6) {
                richChemText(lhs, size: isLong ? 12 : 13.5, weight: .semibold)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                fractionStack(num: num, den: den, size: isLong ? 11 : 12.5)
                if !suffix.isEmpty {
                    richChemText(suffix, size: isLong ? 12 : 13.5, weight: .semibold)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }

        case .doubleFraction(let num1, let den1, let op, let num2, let den2):
            HStack(spacing: 8) {
                fractionStack(num: num1, den: den1, size: 13)
                Text(op)
                    .font(graphik(14, weight: .semibold))
                fractionStack(num: num2, den: den2, size: 13)
            }

        case .arrheniusExp:
            HStack(alignment: .center, spacing: 3) {
                Text("k = Ae")
                    .font(graphik(14.5, weight: .semibold))
                fractionStack(num: "−Eₐ", den: "RT", size: 10.5)
                    .padding(.bottom, 10)
            }
            .padding(.top, 4)

        case .arrheniusLn:
            HStack(spacing: 6) {
                Text("ln k =")
                    .font(graphik(14, weight: .semibold))
                fractionStack(num: "−Eₐ", den: "RT", size: 12.5)
                Text("+ ln A")
                    .font(graphik(14, weight: .semibold))
            }

        case .phPair:
            VStack(spacing: 6) {
                richChemText("pH = −log₁₀[H₃O⁺]", size: 13.5, weight: .semibold)
                richChemText("or   pH = −log₁₀[H⁺]", size: 12.5, weight: .medium)
                    .foregroundStyle(Color.black.opacity(0.75))
            }
            .padding(.vertical, 3)

        case .uncertaintySum:
            Text("If  y = a ± b,   then  Δy = Δa + Δb")
                .font(graphik(13, weight: .semibold))

        case .uncertaintyProduct:
            HStack(spacing: 6) {
                Text("If  y =")
                    .font(graphik(12.5, weight: .medium))
                fractionStack(num: "ab", den: "c", size: 11.5)
                Text(",  then")
                    .font(graphik(12.5, weight: .medium))
                fractionStack(num: "Δy", den: "y", size: 11.5)
                Text("=")
                    .font(graphik(12.5, weight: .semibold))
                fractionStack(num: "Δa", den: "a", size: 11.5)
                Text("+")
                    .font(graphik(12.5, weight: .semibold))
                fractionStack(num: "Δb", den: "b", size: 11.5)
                Text("+")
                    .font(graphik(12.5, weight: .semibold))
                fractionStack(num: "Δc", den: "c", size: 11.5)
            }

        case .uncertaintyPower:
            HStack(spacing: 6) {
                richChemText("If  y = aⁿ,  then", size: 12.5, weight: .medium)
                fractionStack(num: "Δy", den: "y", size: 11.5)
                Text("= | n")
                    .font(graphik(13, weight: .semibold))
                fractionStack(num: "Δa", den: "a", size: 11.5)
                Text("|")
                    .font(graphik(13, weight: .semibold))
            }
        }
    }

    private func fractionStack(num: String, den: String, size: CGFloat) -> some View {
        VStack(spacing: 2) {
            richChemText(num, size: size, weight: .semibold)
                .lineLimit(1)
            Rectangle()
                .fill(Color.black.opacity(0.65))
                .frame(height: 1)
            richChemText(den, size: size, weight: .semibold)
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: true)
    }

    // MARK: - Block 2: Constants

    private var constantsBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Constants", systemImage: "number.square")
                    .font(graphik(15.5, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.88))
                Spacer()
                Text("\(filteredConstants.count) physical constants")
                    .font(graphik(11, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.cyan.opacity(0.12)))
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // Physical Constants Table
                    VStack(spacing: 0) {
                        HStack {
                            Text("Quantity")
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("Symbol")
                                .frame(width: 64, alignment: .center)
                            Text("Approximate Value")
                                .frame(width: 240, alignment: .trailing)
                        }
                        .font(graphik(11, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.55))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.04))

                        ForEach(Array(filteredConstants.enumerated()), id: \.element.id) { idx, item in
                            HStack(spacing: 8) {
                                Text(item.quantity)
                                    .font(graphik(12, weight: .medium))
                                    .foregroundStyle(Color.black.opacity(0.84))
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                richChemText(item.symbol, size: 12.5, weight: .bold)
                                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                                    .frame(width: 64, alignment: .center)

                                richChemText(item.value, size: 12, weight: .semibold)
                                    .foregroundStyle(Color.black.opacity(0.88))
                                    .frame(width: 240, alignment: .trailing)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(idx % 2 == 0 ? Color.white.opacity(0.82) : Color.white.opacity(0.55))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Unit Conversions & Standard Conditions
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Unit Conversions & Standard Conditions")
                            .font(graphik(12.5, weight: .semibold))
                            .foregroundStyle(Color.black.opacity(0.82))

                        VStack(spacing: 6) {
                            ForEach(IBDataBookletContent.standardConditions, id: \.0) { label, value in
                                HStack {
                                    Text(label)
                                        .font(graphik(11.5, weight: .medium))
                                        .foregroundStyle(Color.black.opacity(0.58))
                                    Spacer()
                                    richChemText(value, size: 11.5, weight: .semibold)
                                        .foregroundStyle(Color.black.opacity(0.85))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.75)))
                            }
                        }
                    }

                    // Metric (SI) Multipliers
                    VStack(alignment: .leading, spacing: 6) {
                        Button {
                            store.showSIMultipliers.toggle()
                        } label: {
                            HStack {
                                Text("Metric (SI) Multipliers")
                                    .font(graphik(12.5, weight: .semibold))
                                    .foregroundStyle(Color.black.opacity(0.82))
                                Spacer()
                                Image(systemName: store.showSIMultipliers ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.black.opacity(0.55))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .contentShape(Capsule())
                            .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.04), shape: Capsule(), interactive: true))
                        }
                        .buttonStyle(.plain)

                        if store.showSIMultipliers {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 122), spacing: 6)], spacing: 6) {
                                ForEach(IBDataBookletContent.siMultipliers) { si in
                                    HStack(spacing: 4) {
                                        Text(si.prefix)
                                            .font(graphik(11, weight: .medium))
                                            .foregroundStyle(Color.black.opacity(0.65))
                                        Text("(\(si.abbreviation))")
                                            .font(graphik(11, weight: .bold))
                                            .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                                        Spacer()
                                        richChemText(si.value, size: 11, weight: .semibold)
                                            .foregroundStyle(Color.black.opacity(0.85))
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.75)))
                                }
                            }
                        }
                    }
                }
                .padding(.trailing, 4)
            }
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.black.opacity(0.025))
        }
    }
}
