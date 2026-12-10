import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

enum ReactionPhaseMode: String {
    case aqueous = "Aqueous"
    case liquid = "Liquid"
    case gasPhase = "Gas Phase"
    case solidState = "Solid / Thermal"
}

struct ReactionPhenomenon {
    let phaseMode: ReactionPhaseMode
    let initialSolutionColor: Color
    let finalSolutionColor: Color
    let initialSolidColor: Color?
    let finalSolidColor: Color?
    let gasFillColor: Color?
    let precipitateColor: Color?
    let precipitateLabel: String?
    let gasColor: Color?
    let gasLabel: String?
    let isExothermic: Bool
    let isHeated: Bool
    let hasSparks: Bool
    let flameColor: Color?
    let observations: [String]
    let summary: String

    static func analyze(reactants: [ChemicalSpecies], outcome: ReactionOutcome?) -> ReactionPhenomenon {
        guard let outcome else {
            let guessPhase = inferPreReactionPhase(reactants: reactants)
            let initialLiq = solutionColor(for: reactants) ?? Color(red: 0.78, green: 0.90, blue: 0.98).opacity(0.42)
            let initialSol = solidColor(for: reactants)
            let gasTint = gasContainerTint(for: reactants)
            return ReactionPhenomenon(
                phaseMode: guessPhase,
                initialSolutionColor: initialLiq,
                finalSolutionColor: initialLiq,
                initialSolidColor: initialSol,
                finalSolidColor: initialSol,
                gasFillColor: gasTint,
                precipitateColor: nil,
                precipitateLabel: nil,
                gasColor: nil,
                gasLabel: nil,
                isExothermic: false,
                isHeated: false,
                hasSparks: false,
                flameColor: nil,
                observations: reactants.isEmpty ? [] : [guessPhase.rawValue, "Ready to React"],
                summary: reactants.isEmpty
                    ? "Add reactants and click React to simulate the reaction vessel."
                    : "Click React to simulate phase behavior, color changes, precipitates, or gas evolution."
            )
        }

        let eq = outcome.equation
        let typeLower = outcome.reactionType.lowercased()
        let condLower = outcome.conditions.lowercased()
        let productSpecies = outcome.products.map { $0.species }

        if typeLower.contains("no reaction") || productSpecies.isEmpty {
            let phaseMode = inferPreReactionPhase(reactants: reactants)
            let initialLiq = solutionColor(for: reactants) ?? Color(red: 0.78, green: 0.90, blue: 0.98).opacity(0.42)
            let initialSol = solidColor(for: reactants)
            let gasTint = gasContainerTint(for: reactants)
            return ReactionPhenomenon(
                phaseMode: phaseMode,
                initialSolutionColor: initialLiq,
                finalSolutionColor: initialLiq,
                initialSolidColor: initialSol,
                finalSolidColor: initialSol,
                gasFillColor: gasTint,
                precipitateColor: nil,
                precipitateLabel: nil,
                gasColor: nil,
                gasLabel: nil,
                isExothermic: false,
                isHeated: false,
                hasSparks: false,
                flameColor: nil,
                observations: [phaseMode.rawValue, "No Reaction"],
                summary: outcome.notes
            )
        }

        // 1. Determine Phase Mode
        let phaseMode = determinePhaseMode(
            reactants: reactants,
            products: productSpecies,
            typeLower: typeLower,
            condLower: condLower
        )

        // 2. Solution / Gas / Solid Colors
        let initialColor = solutionColor(for: reactants) ?? Color(red: 0.78, green: 0.90, blue: 0.98).opacity(0.42)
        let finalColor = solutionColor(for: productSpecies) ?? initialColor
        let initSolid = solidColor(for: reactants)
        let finalSolid = solidColor(for: productSpecies) ?? (phaseMode == .solidState ? initSolid : nil)
        let gasTint = gasContainerTint(for: reactants + productSpecies)

        // 3. Precipitate / Solid Product
        var precipColor: Color?
        var precipLabel: String?
        if phaseMode == .aqueous || phaseMode == .liquid {
            if eq.contains("↓") || productSpecies.contains(where: { isSolidDeposit($0, in: outcome) }) {
                let match = detectPrecipitate(in: productSpecies, equation: eq)
                precipColor = match.0
                precipLabel = match.1
            }
        }

        // 4. Gas Evolution
        var gasColor: Color?
        var gasLabel: String?
        if eq.contains("↑") || productSpecies.contains(where: { isGasSpecies($0) }) {
            let match = detectGas(in: productSpecies)
            gasColor = match.0
            gasLabel = match.1
        }

        // 5. Heat / Combustion / Exothermic / Sparks
        let isCombustion = typeLower.contains("combustion") || typeLower.contains("thermite")
        let hasAlkaliWater = typeLower.contains("metal + water")
        let isNeutralization = typeLower.contains("neutralization")
        let isHeated = condLower.contains("heat") || condLower.contains("Δ") || condLower.contains("furnace") || condLower.contains("800") || condLower.contains("240") || condLower.contains("400")
        let isExothermic = isCombustion || hasAlkaliWater || isNeutralization || condLower.contains("exothermic") || condLower.contains("spark")
        let hasSparks = typeLower.contains("thermite")
            || (isCombustion && reactants.contains(where: { $0.id == "Mg" || $0.id == "Fe" || $0.id == "Na" || $0.id == "Al" }))
            || hasAlkaliWater

        var flameColor: Color?
        if isCombustion || hasAlkaliWater {
            if reactants.contains(where: { $0.id == "Mg" }) || typeLower.contains("thermite") {
                flameColor = Color.white
            } else if reactants.contains(where: { $0.id == "K" }) {
                flameColor = Color(red: 0.78, green: 0.48, blue: 0.96)
            } else if reactants.contains(where: { $0.id == "Cs" }) {
                flameColor = Color(red: 0.62, green: 0.48, blue: 1.0)
            } else if reactants.contains(where: { $0.id == "Rb" }) {
                flameColor = Color(red: 0.85, green: 0.27, blue: 0.94)
            } else if reactants.contains(where: { $0.id == "Li" || $0.id == "Sr" }) {
                flameColor = Color(red: 0.94, green: 0.27, blue: 0.27)
            } else if reactants.contains(where: { $0.id == "Ca" }) {
                flameColor = Color(red: 0.98, green: 0.45, blue: 0.09)
            } else if reactants.contains(where: { $0.id == "Na" }) {
                flameColor = Color(red: 1.0, green: 0.78, blue: 0.16)
            } else if reactants.contains(where: { $0.id == "Cu" || $0.id == "Ba" }) {
                flameColor = Color(red: 0.22, green: 0.85, blue: 0.45)
            } else {
                flameColor = Color(red: 1.0, green: 0.52, blue: 0.14)
            }
        }

        // 6. Observation Pills
        var obs: [String] = [phaseMode.rawValue]
        if (phaseMode == .aqueous || phaseMode == .liquid) && initialColor != finalColor {
            obs.append("Color Change")
        }
        if phaseMode == .solidState, let isc = initSolid, let fsc = finalSolid, isc != fsc {
            obs.append("Solid Color Shift")
        }
        if let p = precipLabel {
            obs.append("Precipitate (\(p))")
        }
        if let g = gasLabel {
            obs.append(phaseMode == .aqueous || phaseMode == .liquid ? "Gas Bubbles (\(g))" : "Gas Evolved (\(g))")
        }
        if isExothermic {
            obs.append(isCombustion ? "Exothermic / Flame" : "Exothermic (ΔH < 0)")
        } else if isHeated {
            obs.append("Heated (Δ)")
        }
        if obs.count == 1 {
            obs.append(phaseMode == .gasPhase ? "Gas Mixture" : "Reaction Complete")
        }

        return ReactionPhenomenon(
            phaseMode: phaseMode,
            initialSolutionColor: initialColor,
            finalSolutionColor: finalColor,
            initialSolidColor: initSolid,
            finalSolidColor: finalSolid,
            gasFillColor: gasTint,
            precipitateColor: precipColor,
            precipitateLabel: precipLabel,
            gasColor: gasColor,
            gasLabel: gasLabel,
            isExothermic: isExothermic,
            isHeated: isHeated,
            hasSparks: hasSparks,
            flameColor: flameColor,
            observations: obs,
            summary: outcome.notes
        )
    }

    private static func inferPreReactionPhase(reactants: [ChemicalSpecies]) -> ReactionPhaseMode {
        guard !reactants.isEmpty else { return .aqueous }
        let ids = Set(reactants.map { $0.id })
        if ids.contains("H2O") || ids.contains("HCl") || ids.contains("NaOH") || ids.contains("H2SO4") || ids.contains("AgNO3") || ids.contains("CuSO4") || ids.contains("KI") {
            return .aqueous
        }
        if reactants.allSatisfy({ isGasSpecies($0) || ["CH4", "C2H6", "C3H8", "C2H4", "C2H2", "O2", "F2", "Br2"].contains($0.id) }) {
            return .gasPhase
        }
        if reactants.contains(where: { solidColor(for: [$0]) != nil }) && !ids.contains("H2O") {
            return .solidState
        }
        return .aqueous
    }

    private static func determinePhaseMode(
        reactants: [ChemicalSpecies],
        products: [ChemicalSpecies],
        typeLower: String,
        condLower: String
    ) -> ReactionPhaseMode {
        if condLower.contains("aqueous") || typeLower.contains("metal + water") || typeLower.contains("neutralization") || typeLower.contains("precipitation") || typeLower.contains("fermentation") || typeLower.contains("disproportionation") || typeLower.contains("halogen") {
            return .aqueous
        }
        if typeLower.contains("esterification") || typeLower.contains("saponification") || reactants.contains(where: { $0.id == "H2O2" || $0.id == "C2H5OH" || $0.id == "CH3COOH" }) {
            return .liquid
        }
        let hasSolidReactant = reactants.contains(where: { solidColor(for: [$0]) != nil })
        if typeLower.contains("thermite") || typeLower.contains("carbothermal") || typeLower.contains("oxide reduction") || typeLower.contains("thermal decomposition") || typeLower.contains("water–gas") {
            return .solidState
        }
        if typeLower.contains("combustion") {
            return hasSolidReactant ? .solidState : .gasPhase
        }
        if typeLower.contains("binary synthesis") && hasSolidReactant {
            return .solidState
        }
        if reactants.allSatisfy({ isGasSpecies($0) || ["CH4", "C2H6", "C3H8", "C4H10", "C2H4", "C2H2", "C4H6", "O2", "F2", "CH3Cl"].contains($0.id) }) {
            return .gasPhase
        }
        if hasSolidReactant && !reactants.contains(where: { $0.id == "H2O" || $0.id == "HCl" || $0.id == "H2SO4" || $0.id == "NaOH" }) {
            return .solidState
        }
        return .aqueous
    }

    private static func solidColor(for list: [ChemicalSpecies]) -> Color? {
        for sp in list {
            switch sp.id {
            case "Fe2O3", "Fe(OH)3": return Color(red: 0.68, green: 0.25, blue: 0.14)
            case "CuO", "C", "MnO2": return Color(red: 0.18, green: 0.19, blue: 0.22)
            case "KMnO4": return Color(red: 0.42, green: 0.10, blue: 0.52)
            case "K2MnO4": return Color(red: 0.14, green: 0.42, blue: 0.26)
            case "Cu": return Color(red: 0.80, green: 0.43, blue: 0.20)
            case "Mg", "Al", "Zn", "Na", "K", "Ca", "Ag", "Fe", "Pb", "Si":
                return sp.id == "Fe" ? Color(red: 0.48, green: 0.51, blue: 0.56) : Color(red: 0.78, green: 0.81, blue: 0.86)
            case "S": return Color(red: 0.92, green: 0.82, blue: 0.18)
            case "MgO", "Al2O3", "SiO2", "CaCO3", "CaO", "NH4NO3", "NaCl":
                return Color(red: 0.94, green: 0.95, blue: 0.97)
            case "PbI2": return Color(red: 0.96, green: 0.80, blue: 0.12)
            default: continue
            }
        }
        return nil
    }

    private static func gasContainerTint(for list: [ChemicalSpecies]) -> Color? {
        for sp in list {
            switch sp.id {
            case "Cl2": return Color(red: 0.76, green: 0.90, blue: 0.38).opacity(0.28)
            case "NO2": return Color(red: 0.74, green: 0.34, blue: 0.12).opacity(0.32)
            case "Br2": return Color(red: 0.72, green: 0.26, blue: 0.08).opacity(0.32)
            default: continue
            }
        }
        return Color(red: 0.85, green: 0.92, blue: 0.98).opacity(0.16)
    }

    private static func solutionColor(for speciesList: [ChemicalSpecies]) -> Color? {
        for sp in speciesList {
            let f = sp.formula
            let id = sp.id
            if id == "KMnO4" || f.contains("MnO₄") {
                return Color(red: 0.56, green: 0.14, blue: 0.68).opacity(0.68)
            }
            if id == "K2MnO4" {
                return Color(red: 0.14, green: 0.54, blue: 0.34).opacity(0.62)
            }
            if f.contains("Cr₂O₇") {
                return Color(red: 0.96, green: 0.48, blue: 0.10).opacity(0.66)
            }
            if (sp.elementCounts[29] ?? 0) > 0 && sp.elementCounts.count > 1 && id != "CuO" && id != "Cu(OH)2" {
                return Color(red: 0.16, green: 0.62, blue: 0.94).opacity(0.55)
            }
            if id == "FeCl3" || id == "Fe(NO3)3" || ((sp.elementCounts[26] ?? 0) > 0 && (sp.elementCounts[17] ?? 0) == 3) {
                return Color(red: 0.86, green: 0.58, blue: 0.16).opacity(0.55)
            }
            if id == "FeSO4" || id == "FeCl2" || ((sp.elementCounts[26] ?? 0) > 0 && sp.elementCounts.count > 1 && id != "Fe2O3" && id != "Fe(OH)3") {
                return Color(red: 0.52, green: 0.82, blue: 0.62).opacity(0.50)
            }
            if id == "Br2" {
                return Color(red: 0.72, green: 0.24, blue: 0.08).opacity(0.65)
            }
            if id == "I2" {
                return Color(red: 0.64, green: 0.36, blue: 0.10).opacity(0.65)
            }
            if id == "Cl2" {
                return Color(red: 0.78, green: 0.90, blue: 0.42).opacity(0.45)
            }
        }
        return nil
    }

    private static func isSolidDeposit(_ sp: ChemicalSpecies, in outcome: ReactionOutcome) -> Bool {
        if ["C", "Si", "Fe", "Cu", "Ag", "Pb", "Zn", "MgO", "Al2O3", "MnO2"].contains(sp.id) {
            return true
        }
        return outcome.equation.contains("\(sp.formula)↓")
    }

    private static func detectPrecipitate(in products: [ChemicalSpecies], equation: String) -> (Color, String) {
        for sp in products {
            if sp.id == "PbI2" { return (Color(red: 0.96, green: 0.80, blue: 0.12), "PbI₂") }
            if sp.id == "Cu(OH)2" || (sp.elementCounts[29] != nil && sp.elementCounts[8] != nil && sp.elementCounts[1] != nil) {
                return (Color(red: 0.18, green: 0.62, blue: 0.96), sp.formula)
            }
            if sp.id == "Fe(OH)3" || (sp.elementCounts[26] == 1 && sp.elementCounts[8] == 3 && sp.elementCounts[1] == 3) {
                return (Color(red: 0.68, green: 0.26, blue: 0.12), sp.formula)
            }
            if sp.id == "Cu" { return (Color(red: 0.82, green: 0.44, blue: 0.20), "Cu") }
            if sp.id == "Ag" { return (Color(red: 0.78, green: 0.82, blue: 0.88), "Ag") }
            if sp.id == "Fe" { return (Color(red: 0.42, green: 0.45, blue: 0.50), "Fe") }
            if sp.id == "C" { return (Color(red: 0.16, green: 0.18, blue: 0.22), "C") }
            if sp.id == "MnO2" { return (Color(red: 0.24, green: 0.22, blue: 0.20), "MnO₂") }
            if equation.contains("\(sp.formula)↓") || ["MgO", "Al2O3", "AgCl", "BaSO4", "CaCO3"].contains(sp.id) {
                return (Color(red: 0.95, green: 0.96, blue: 0.98), sp.formula)
            }
        }
        return (Color(red: 0.92, green: 0.94, blue: 0.97), "Solid")
    }

    private static func isGasSpecies(_ sp: ChemicalSpecies) -> Bool {
        ["H2", "O2", "N2", "CO2", "CO", "NH3", "Cl2", "NO2", "N2O", "C2H2", "SO2", "H2S"].contains(sp.id)
    }

    private static func detectGas(in products: [ChemicalSpecies]) -> (Color, String) {
        for sp in products where isGasSpecies(sp) {
            switch sp.id {
            case "NO2":
                return (Color(red: 0.72, green: 0.34, blue: 0.12), "NO₂")
            case "Cl2":
                return (Color(red: 0.72, green: 0.88, blue: 0.36), "Cl₂")
            default:
                return (Color.white, sp.formula)
            }
        }
        return (Color.white, "Gas")
    }
}

struct ReactionBeakerPanel: View {
    @ObservedObject var store: ReactionStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let phenomenon = ReactionPhenomenon.analyze(
            reactants: store.reactants.map { $0.species },
            outcome: store.lastOutcome
        )

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Beaker Simulation")
                        .font(graphik(15, weight: .bold))
                        .foregroundStyle(Color.black.opacity(0.88))
                    Text("Phase, color, precipitate & gas preview")
                        .font(graphik(11))
                        .foregroundStyle(Color.black.opacity(0.52))
                }
                Spacer()
            }
            .padding(.horizontal, 4)

            VStack(spacing: 12) {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: reduceMotion)) { timeline in
                    let elapsed = max(0.0, timeline.date.timeIntervalSince(store.simulationStartTime))
                    Canvas { context, size in
                        drawBeaker(
                            context: &context,
                            size: size,
                            elapsed: reduceMotion ? 3.5 : elapsed,
                            phenomenon: phenomenon,
                            hasOutcome: store.lastOutcome != nil
                        )
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 270)

                FlowTagsView(tags: phenomenon.observations)

                if store.lastOutcome != nil {
                    Text(phenomenon.summary)
                        .font(graphik(11))
                        .foregroundStyle(Color.black.opacity(0.62))
                        .lineLimit(3)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        store.replaySimulation()
                    } label: {
                        Label("Replay Reaction", systemImage: "arrow.counterclockwise")
                            .font(graphik(11.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .contentShape(Capsule())
                            .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.14), shape: Capsule(), interactive: true))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .frame(maxHeight: .infinity, alignment: .top)
            .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: false))
        }
    }

    private func drawBeaker(
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        phenomenon: ReactionPhenomenon,
        hasOutcome: Bool
    ) {
        let w = size.width
        let h = size.height
        let beakerW = min(w * 0.66, 152.0)
        let beakerH = min(h * 0.66, 170.0)
        let left = (w - beakerW) / 2
        let right = left + beakerW
        let top = h * 0.22
        let bottom = top + beakerH
        let corner: CGFloat = 14
        let progress = hasOutcome ? min(1.0, elapsed / 2.0) : 0.0

        // 1. Exothermic Glow / Flame / Burner Heat
        if hasOutcome, let flame = phenomenon.flameColor {
            let flicker = 0.85 + 0.15 * sin(elapsed * 11.0)
            let glowRect = CGRect(x: left - 20, y: top - 28, width: beakerW + 40, height: beakerH + 40)
            context.fill(Path(ellipseIn: glowRect), with: .color(flame.opacity(0.18 * flicker * progress)))

            let reactionCenterY = phenomenon.phaseMode == .solidState ? (bottom - 26) : (top + beakerH * 0.34)
            for i in 0..<3 {
                let fx = w * 0.5 + CGFloat(i - 1) * 18
                let fh = (28 + CGFloat((i + 1) % 2) * 12) * CGFloat(flicker) * CGFloat(progress)
                var flamePath = Path()
                flamePath.move(to: CGPoint(x: fx - 9, y: reactionCenterY))
                flamePath.addQuadCurve(to: CGPoint(x: fx, y: reactionCenterY - fh), control: CGPoint(x: fx - 12, y: reactionCenterY - fh * 0.55))
                flamePath.addQuadCurve(to: CGPoint(x: fx + 9, y: reactionCenterY), control: CGPoint(x: fx + 12, y: reactionCenterY - fh * 0.55))
                flamePath.closeSubpath()
                context.fill(flamePath, with: .color(flame.opacity(0.68)))
            }
        } else if hasOutcome && phenomenon.isHeated {
            // Subtle thermal heating arc under beaker
            let pulse = 0.7 + 0.3 * sin(elapsed * 4.0)
            let heatRect = CGRect(x: left + 16, y: bottom + 4, width: beakerW - 32, height: 6)
            context.fill(Path(roundedRect: heatRect, cornerRadius: 3), with: .color(Color.orange.opacity(0.55 * pulse)))
        }

        // 2. Phase-Specific Vessel Interior
        switch phenomenon.phaseMode {
        case .aqueous, .liquid:
            let liquidTop = top + beakerH * 0.34
            let liquidRect = CGRect(x: left + 3, y: liquidTop, width: beakerW - 6, height: bottom - liquidTop - 3)
            let liquidPath = Path(roundedRect: liquidRect, cornerRadius: corner - 3)
            let blended = interpolateColor(from: phenomenon.initialSolutionColor, to: phenomenon.finalSolutionColor, t: progress)
            context.fill(liquidPath, with: .color(blended))

            var meniscus = Path()
            meniscus.move(to: CGPoint(x: left + 4, y: liquidTop))
            meniscus.addQuadCurve(to: CGPoint(x: right - 4, y: liquidTop), control: CGPoint(x: w / 2, y: liquidTop + 6))
            context.stroke(meniscus, with: .color(Color.white.opacity(0.65)), lineWidth: 1.8)

            // Settling precipitate
            if hasOutcome, let precipColor = phenomenon.precipitateColor {
                let settleProgress = min(1.0, elapsed / 2.6)
                let layerHeight = CGFloat(14.0 * settleProgress)
                let sedimentRect = CGRect(x: left + 6, y: bottom - 5 - layerHeight, width: beakerW - 12, height: layerHeight)
                context.fill(Path(roundedRect: sedimentRect, cornerRadius: 5), with: .color(precipColor.opacity(0.90)))

                for i in 0..<24 {
                    let seed = Double(i) * 0.6180339
                    let px = left + 12 + CGFloat(seed.truncatingRemainder(dividingBy: 1.0)) * (beakerW - 24)
                    let fallOffset = (elapsed * (26 + Double(i % 5) * 7) + Double(i) * 19).truncatingRemainder(dividingBy: Double(bottom - liquidTop - 16))
                    let py = liquidTop + 8 + CGFloat(fallOffset)
                    let r: CGFloat = CGFloat(2.0 + Double(i % 3) * 0.7)
                    context.fill(Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)), with: .color(precipColor.opacity(settleProgress < 1.0 ? 0.9 : 0.45)))
                }
            }

            // Rising gas bubbles in liquid
            if hasOutcome, let gasColor = phenomenon.gasColor {
                for i in 0..<18 {
                    let seed = Double(i) * 0.381966
                    let travel = Double(bottom - liquidTop + 28)
                    let pos = (elapsed * (38.0 + Double(i % 4) * 12.0) + Double(i) * 14.0).truncatingRemainder(dividingBy: travel)
                    let py = bottom - 10 - CGFloat(pos)
                    let px = left + 14 + CGFloat(seed.truncatingRemainder(dividingBy: 1.0)) * (beakerW - 28) + CGFloat(sin(elapsed * 4.5 + Double(i)) * 3.5)
                    let r: CGFloat = CGFloat(2.4 + Double(i % 3) * 1.1)
                    let alpha = py < liquidTop ? max(0.0, Double(1.0 - (liquidTop - py) / 26.0)) : 0.78
                    let bubbleRect = CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)
                    context.fill(Path(ellipseIn: bubbleRect), with: .color(gasColor.opacity(alpha * 0.45)))
                    context.stroke(Path(ellipseIn: bubbleRect), with: .color(gasColor.opacity(alpha * 0.90)), lineWidth: 1.0)
                }
            }

        case .gasPhase:
            let interiorRect = CGRect(x: left + 3, y: top + 12, width: beakerW - 6, height: beakerH - 15)
            let gasTint = phenomenon.gasFillColor ?? Color.cyan.opacity(0.10)
            context.fill(Path(roundedRect: interiorRect, cornerRadius: corner - 3), with: .color(gasTint))

            // Drifting gas molecules / vapor wisps
            for i in 0..<16 {
                let seed = Double(i) * 0.517
                let gx = left + 18 + CGFloat(((seed + elapsed * 0.08 * (i % 2 == 0 ? 1 : -1)).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * (beakerW - 36)
                let gy = top + 24 + CGFloat(((Double(i) * 0.29 + elapsed * 0.14).truncatingRemainder(dividingBy: 1.0))) * (beakerH - 40)
                let r: CGFloat = CGFloat(3.0 + Double(i % 3) * 1.5)
                let dotColor = (hasOutcome ? (phenomenon.gasColor ?? Color.cyan) : Color.cyan).opacity(0.35)
                context.fill(Path(ellipseIn: CGRect(x: gx - r, y: gy - r, width: r * 2, height: r * 2)), with: .color(dotColor))
            }

        case .solidState:
            // Dry solid bed at bottom of beaker (no water)
            let solidTop = bottom - 34
            let initCol = phenomenon.initialSolidColor ?? Color.gray.opacity(0.65)
            let finalCol = phenomenon.finalSolidColor ?? initCol
            let solidBlended = interpolateColor(from: initCol, to: finalCol, t: progress)

            let bedRect = CGRect(x: left + 8, y: solidTop, width: beakerW - 16, height: 28)
            context.fill(Path(roundedRect: bedRect, cornerRadius: 8), with: .color(solidBlended))
            context.stroke(Path(roundedRect: bedRect, cornerRadius: 8), with: .color(Color.black.opacity(0.18)), lineWidth: 0.8)

            // Granular texture
            for i in 0..<18 {
                let gx = left + 14 + CGFloat((Double(i) * 0.618).truncatingRemainder(dividingBy: 1.0)) * (beakerW - 28)
                let gy = solidTop + 5 + CGFloat((Double(i) * 0.382).truncatingRemainder(dividingBy: 1.0)) * 18
                context.fill(Path(ellipseIn: CGRect(x: gx - 2, y: gy - 2, width: 4, height: 4)), with: .color(Color.white.opacity(0.28)))
            }

            // Sparks for vigorous solid-state / thermite / Mg reactions
            if hasOutcome && phenomenon.hasSparks {
                for i in 0..<14 {
                    let life = (elapsed * 1.6 + Double(i) * 0.23).truncatingRemainder(dividingBy: 1.0)
                    let angle = -Double.pi * (0.2 + 0.6 * ((Double(i) * 0.41).truncatingRemainder(dividingBy: 1.0)))
                    let dist = CGFloat(life * 75.0)
                    let sx = w * 0.5 + cos(angle) * dist
                    let sy = solidTop + sin(angle) * dist
                    let sparkColor = phenomenon.flameColor ?? Color.orange
                    context.fill(Path(ellipseIn: CGRect(x: sx - 2, y: sy - 2, width: 4, height: 4)), with: .color(sparkColor.opacity(1.0 - life)))
                }
            }

            // Rising gas / vapor wisps if gas is evolved
            if hasOutcome, let gasColor = phenomenon.gasColor {
                for i in 0..<12 {
                    let travel = Double(solidTop - top)
                    let pos = (elapsed * (30.0 + Double(i % 3) * 10.0) + Double(i) * 15.0).truncatingRemainder(dividingBy: max(20.0, travel))
                    let py = solidTop - CGFloat(pos)
                    let px = left + 18 + CGFloat((Double(i) * 0.47).truncatingRemainder(dividingBy: 1.0)) * (beakerW - 36) + CGFloat(sin(elapsed * 3.5 + Double(i)) * 4.0)
                    let r: CGFloat = 3.2
                    let alpha = max(0.0, Double(1.0 - pos / max(20.0, travel))) * 0.75
                    context.stroke(Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)), with: .color(gasColor == .white ? Color.gray.opacity(alpha) : gasColor.opacity(alpha)), lineWidth: 1.2)
                }
            }
        }

        // 3. Glass Beaker Outline & Spout + Volume Ticks
        var beakerPath = Path()
        beakerPath.move(to: CGPoint(x: left - 6, y: top))
        beakerPath.addLine(to: CGPoint(x: left, y: top + 10))
        beakerPath.addLine(to: CGPoint(x: left, y: bottom - corner))
        beakerPath.addQuadCurve(to: CGPoint(x: left + corner, y: bottom), control: CGPoint(x: left, y: bottom))
        beakerPath.addLine(to: CGPoint(x: right - corner, y: bottom))
        beakerPath.addQuadCurve(to: CGPoint(x: right, y: bottom - corner), control: CGPoint(x: right, y: bottom))
        beakerPath.addLine(to: CGPoint(x: right, y: top + 10))
        beakerPath.addLine(to: CGPoint(x: right + 6, y: top))
        context.stroke(beakerPath, with: .color(Color.black.opacity(0.45)), lineWidth: 2.2)

        for idx in 1...3 {
            let y = bottom - CGFloat(idx) * (beakerH * 0.24)
            var tick = Path()
            tick.move(to: CGPoint(x: right - 14, y: y))
            tick.addLine(to: CGPoint(x: right - 3, y: y))
            context.stroke(tick, with: .color(Color.black.opacity(0.30)), lineWidth: 1.1)
        }

        if hasOutcome && phenomenon.isExothermic {
            let badge = Text("ΔH < 0 (Exothermic)")
                .font(graphik(9.5, weight: .semibold))
                .foregroundColor(Color(red: 0.82, green: 0.34, blue: 0.08))
            context.draw(badge, at: CGPoint(x: w / 2, y: bottom + 17), anchor: .center)
        } else if hasOutcome && phenomenon.isHeated {
            let badge = Text("Heat Applied (Δ)")
                .font(graphik(9.5, weight: .semibold))
                .foregroundColor(Color.orange)
            context.draw(badge, at: CGPoint(x: w / 2, y: bottom + 17), anchor: .center)
        }
    }

    private func interpolateColor(from: Color, to: Color, t: Double) -> Color {
        let clamped = min(max(t, 0.0), 1.0)
        let f = NSColor(from).usingColorSpace(.sRGB) ?? NSColor.systemBlue
        let s = NSColor(to).usingColorSpace(.sRGB) ?? NSColor.systemBlue
        let r = f.redComponent + (s.redComponent - f.redComponent) * clamped
        let g = f.greenComponent + (s.greenComponent - f.greenComponent) * clamped
        let b = f.blueComponent + (s.blueComponent - f.blueComponent) * clamped
        let a = f.alphaComponent + (s.alphaComponent - f.alphaComponent) * clamped
        return Color(red: r, green: g, blue: b).opacity(a)
    }
}

private struct FlowTagsView: View {
    let tags: [String]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 6)], spacing: 6) {
            ForEach(tags, id: \.self) { tag in
                Text(tag)
                    .font(graphik(10.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity)
                    .background(Capsule().fill(Color.cyan.opacity(0.11)))
            }
        }
    }
}
