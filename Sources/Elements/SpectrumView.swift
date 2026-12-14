import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

struct SpectrumView: View {
    @ObservedObject var store: SpectrumStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let quickElementNumbers = [1, 2, 3, 10, 11, 19, 20, 26, 29, 80]

    var body: some View {
        VStack(spacing: 14) {
            topSearchAndElementHeader

            HStack(alignment: .top, spacing: 16) {
                leftSpectraPanel
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                rightElectronTransitionPanel
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 18)
    }

    // MARK: - Top Search + Element Box

    private var topSearchAndElementHeader: some View {
        HStack(alignment: .center, spacing: 16) {
            // Element Box (Atomic number, Symbol, Full name ONLY)
            elementBoxCard

            // Search & Quick Picks
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.45))

                    TextField("Search element by name, symbol, or atomic number (e.g. Sodium, Na, 11)...", text: $store.searchQuery)
                        .textFieldStyle(.plain)
                        .font(graphik(13, weight: .regular))
                        .onSubmit {
                            store.selectFromSearch()
                        }

                    if !store.searchQuery.isEmpty {
                        Button {
                            store.searchQuery = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.black.opacity(0.35))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        store.selectFromSearch()
                    } label: {
                        Text("Select")
                            .font(graphik(12, weight: .semibold))
                            .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.16), shape: Capsule(), interactive: true))
                    }
                    .buttonStyle(.plain)
                    .disabled(store.searchMatches.isEmpty)
                    .opacity(store.searchMatches.isEmpty ? 0.45 : 1.0)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.black.opacity(0.035))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
                        }
                }

                // Live Search Suggestions OR Quick-Pick Elements
                if !store.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    let matches = Array(store.searchMatches.prefix(8))
                    if matches.isEmpty {
                        Text("No matching element found.")
                            .font(graphik(11.5))
                            .foregroundStyle(Color.black.opacity(0.45))
                            .padding(.horizontal, 4)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(matches) { el in
                                    Button {
                                        store.select(el)
                                    } label: {
                                        HStack(spacing: 5) {
                                            Text("\(el.atomicNumber)")
                                                .font(graphik(10.5, weight: .semibold))
                                                .foregroundStyle(el.category.color)
                                            Text(el.symbol)
                                                .font(graphik(12, weight: .bold))
                                            Text(el.name)
                                                .font(graphik(11.5))
                                                .foregroundStyle(Color.black.opacity(0.65))
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .contentShape(Capsule())
                                        .modifier(LiquidGlassTileModifier(tint: el.category.color.opacity(0.12), shape: Capsule(), interactive: true))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            Text("Common Spectra:")
                                .font(graphik(11, weight: .medium))
                                .foregroundStyle(Color.black.opacity(0.45))
                            ForEach(quickElementNumbers, id: \.self) { num in
                                if let el = ElementData.all.first(where: { $0.atomicNumber == num }) {
                                    let isSelected = store.selectedElement.atomicNumber == el.atomicNumber
                                    Button {
                                        store.select(el)
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text("\(el.atomicNumber)")
                                                .font(graphik(10, weight: .medium))
                                                .foregroundStyle(isSelected ? Color.white.opacity(0.85) : Color.black.opacity(0.45))
                                            Text(el.symbol)
                                                .font(graphik(11.5, weight: .bold))
                                        }
                                        .foregroundStyle(isSelected ? Color.white : Color.black.opacity(0.82))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .contentShape(Capsule())
                                        .modifier(LiquidGlassTileModifier(tint: isSelected ? el.category.color.opacity(0.78) : Color.black.opacity(0.045), shape: Capsule(), interactive: true))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 18, style: .continuous), interactive: false))
    }

    /// Clean Element Box showing ONLY Atomic Number, Element Symbol, and Full Name
    private var elementBoxCard: some View {
        let el = store.selectedElement
        return VStack(spacing: 2) {
            Text("\(el.atomicNumber)")
                .font(graphik(13, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.75))

            Spacer(minLength: 2)

            Text(el.symbol)
                .font(graphik(30, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.92))

            Spacer(minLength: 2)

            Text(el.name)
                .font(graphik(11.5, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.78))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(width: 98, height: 94)
        .modifier(LiquidGlassTileModifier(tint: el.category.color.opacity(0.14), shape: RoundedRectangle(cornerRadius: 12, style: .continuous), interactive: false))
    }

    // MARK: - Left Panel: Emission & Absorption (Release) Spectrum

    private var leftSpectraPanel: some View {
        let lines = store.currentLines
        let active = store.activeLine

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Atomic Line Spectra")
                        .font(graphik(15, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.88))
                    Text("Visible range 380 – 750 nm • Click any spectral line to inspect")
                        .font(graphik(11.5))
                        .foregroundStyle(Color.black.opacity(0.5))
                }
                Spacer()
                Text("\(lines.count) lines")
                    .font(graphik(11, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.black.opacity(0.05)))
            }

            // 1. Emission Spectrum (Photon Release)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("Emission Spectrum (Light Released)", systemImage: "sparkles")
                        .font(graphik(12.5, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.82))
                    Spacer()
                    Text("Excited → Ground State")
                        .font(graphik(10.5, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.45))
                }

                spectrumBar(lines: lines, isEmission: true)
                    .frame(height: 82)
            }

            // 2. Absorption Spectrum
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("Absorption Spectrum", systemImage: "line.3.horizontal.decrease")
                        .font(graphik(12.5, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.82))
                    Spacer()
                    Text("Ground → Excited State")
                        .font(graphik(10.5, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.45))
                }

                spectrumBar(lines: lines, isEmission: false)
                    .frame(height: 82)
            }

            // Wavelength Scale Ruler
            wavelengthRuler

            Divider()

            // Selected Transition Summary + Line Selector Pills
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(active.color)
                        .frame(width: 12, height: 12)
                        .shadow(color: active.color.opacity(0.65), radius: 4)

                    Text(String(format: "%.1f nm", active.wavelengthNM))
                        .font(graphik(14, weight: .bold))
                    Text("•")
                        .foregroundStyle(Color.black.opacity(0.3))
                    Text(String(format: "ΔE = %.2f eV", active.photonEnergyEV))
                        .font(graphik(12.5, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.72))
                    Text("•")
                        .foregroundStyle(Color.black.opacity(0.3))
                    Text("\(active.upperLevel) → \(active.lowerLevel)")
                        .font(graphik(12.5, weight: .medium))
                        .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(lines.enumerated()), id: \.element.id) { idx, line in
                            let isSelected = idx == min(store.selectedLineIndex, max(0, lines.count - 1))
                            Button {
                                store.selectedLineIndex = idx
                                store.manualPulseNonce += 1
                            } label: {
                                HStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(line.color)
                                        .frame(width: 4, height: 14)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(String(format: "%.1f nm", line.wavelengthNM))
                                            .font(graphik(11, weight: .semibold))
                                        Text("\(line.upperLevel)→\(line.lowerLevel)")
                                            .font(graphik(9.5))
                                            .foregroundStyle(Color.black.opacity(0.5))
                                    }
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .modifier(LiquidGlassTileModifier(tint: isSelected ? line.color.opacity(0.22) : Color.black.opacity(0.035), shape: RoundedRectangle(cornerRadius: 10, style: .continuous), interactive: true))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Divider()

            IRPeakMatcherSection()

            Spacer(minLength: 0)
        }
        .padding(18)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 18, style: .continuous), interactive: false))
    }

    private func spectrumBar(lines: [SpectralLine], isEmission: Bool) -> some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let minNM = 380.0
            let maxNM = 750.0

            ZStack(alignment: .leading) {
                if isEmission {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(red: 0.04, green: 0.05, blue: 0.08))
                } else {
                    let stops: [Gradient.Stop] = stride(from: 380.0, through: 750.0, by: 15.0).map { nm in
                        Gradient.Stop(color: SpectrumDataProvider.wavelengthToColor(nm), location: (nm - minNM) / (maxNM - minNM))
                    }
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing))
                }

                ForEach(Array(lines.enumerated()), id: \.element.id) { idx, line in
                    let t = min(max((line.wavelengthNM - minNM) / (maxNM - minNM), 0.0), 1.0)
                    let x = CGFloat(t) * w
                    let isSelected = idx == min(store.selectedLineIndex, max(0, lines.count - 1))
                    let lineWidth: CGFloat = isSelected ? 3.5 : 2.2

                    Button {
                        store.selectedLineIndex = idx
                        store.manualPulseNonce += 1
                    } label: {
                        ZStack {
                            if isEmission {
                                // Subtle glow halo
                                Rectangle()
                                    .fill(line.color.opacity(isSelected ? 0.45 : 0.22 * line.relativeIntensity))
                                    .frame(width: isSelected ? 10 : 6, height: h)
                                    .blur(radius: isSelected ? 3 : 1.5)

                                Rectangle()
                                    .fill(line.color.opacity(0.55 + 0.45 * line.relativeIntensity))
                                    .frame(width: lineWidth, height: h)
                            } else {
                                Rectangle()
                                    .fill(Color.black.opacity(0.78 + 0.22 * line.relativeIntensity))
                                    .frame(width: lineWidth, height: h)
                            }

                            if isSelected {
                                VStack {
                                    Image(systemName: "arrowtriangle.down.fill")
                                        .font(.system(size: 7))
                                        .foregroundStyle(isEmission ? Color.white : Color.black)
                                    Spacer()
                                }
                                .padding(.top, 2)
                            }
                        }
                        .frame(width: 14, height: h)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .position(x: x, y: h / 2)
                    .help(String(format: "%.1f nm (%@ → %@)", line.wavelengthNM, line.upperLevel, line.lowerLevel))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.14), lineWidth: 1)
            }
        }
    }

    private var wavelengthRuler: some View {
        let ticks = [380, 450, 520, 590, 660, 750]
        return GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .topLeading) {
                Rectangle()
                    .fill(Color.black.opacity(0.14))
                    .frame(height: 1)

                ForEach(ticks, id: \.self) { nm in
                    let t = CGFloat(Double(nm - 380) / (750.0 - 380.0))
                    let x = t * w
                    VStack(spacing: 2) {
                        Rectangle()
                            .fill(Color.black.opacity(0.35))
                            .frame(width: 1, height: 5)
                        Text("\(nm) nm")
                            .font(graphik(9.5, weight: .medium))
                            .foregroundStyle(Color.black.opacity(0.5))
                    }
                    .position(x: min(max(x, 22), w - 22), y: 11)
                }
            }
        }
        .frame(height: 24)
    }

    // MARK: - Right Panel: Dynamic Electron Transition & Photon Emission

    private var rightElectronTransitionPanel: some View {
        let active = store.activeLine
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Electron Transition & Photon Release")
                        .font(graphik(15, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.88))
                    Text("Quantum jump between Ground State and Excited State")
                        .font(graphik(11.5))
                        .foregroundStyle(Color.black.opacity(0.5))
                }
                Spacer()
                HStack(spacing: 6) {
                    Button {
                        store.isAnimating.toggle()
                    } label: {
                        Label(store.isAnimating ? "Pause" : "Play", systemImage: store.isAnimating ? "pause.fill" : "play.fill")
                            .font(graphik(11.5, weight: .semibold))
                            .foregroundStyle(Color.black.opacity(0.78))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.04), shape: Capsule(), interactive: true))
                    }
                    .buttonStyle(.plain)
                }
            }

            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !store.isAnimating || reduceMotion)) { timeline in
                let cycleDuration = 5.6
                let t = reduceMotion ? 0.78 : (timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycleDuration)) / cycleDuration
                let phaseInfo = transitionPhase(for: t)

                VStack(spacing: 10) {
                    // Phase Status Pill
                    HStack(spacing: 8) {
                        Circle()
                            .fill(phaseInfo.badgeColor)
                            .frame(width: 8, height: 8)
                        Text(phaseInfo.title)
                            .font(graphik(12, weight: .semibold))
                            .foregroundStyle(Color.black.opacity(0.85))
                        Spacer()
                        Text(phaseInfo.detail)
                            .font(graphik(11, weight: .medium))
                            .foregroundStyle(Color.black.opacity(0.52))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(phaseInfo.badgeColor.opacity(0.10))
                    }

                    // Bohr Orbit + Photon Wave Canvas
                    GeometryReader { geo in
                        Canvas { context, size in
                            drawAtomTransition(
                                context: &context,
                                size: size,
                                progress: t,
                                activeLine: active,
                                element: store.selectedElement
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(red: 0.05, green: 0.07, blue: 0.11))
                    }
                    .overlay(alignment: .bottomLeading) {
                        HStack(spacing: 12) {
                            HStack(spacing: 5) {
                                Circle().fill(Color.cyan).frame(width: 7, height: 7)
                                Text("Electron (e⁻)")
                                    .font(graphik(10.5, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.82))
                            }
                            HStack(spacing: 5) {
                                RoundedRectangle(cornerRadius: 2).fill(active.color).frame(width: 12, height: 3)
                                Text(String(format: "Emitted Photon (%.1f nm • %.2f eV)", active.wavelengthNM, active.photonEnergyEV))
                                    .font(graphik(10.5, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.82))
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                    }
                }
            }
        }
        .padding(18)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 18, style: .continuous), interactive: false))
    }

    private struct PhaseInfo {
        let title: String
        let detail: String
        let badgeColor: Color
    }

    private func transitionPhase(for t: Double) -> PhaseInfo {
        switch t {
        case 0.0..<0.22:
            return PhaseInfo(
                title: "1. Ground State (\(store.activeLine.lowerLevel))",
                detail: "Electron orbits in lowest stable energy level",
                badgeColor: Color(red: 0.15, green: 0.52, blue: 0.88)
            )
        case 0.22..<0.44:
            return PhaseInfo(
                title: "2. Excitation (Energy Absorbed)",
                detail: "Electron absorbs ΔE and jumps to \(store.activeLine.upperLevel)",
                badgeColor: Color(red: 0.92, green: 0.52, blue: 0.14)
            )
        case 0.44..<0.66:
            return PhaseInfo(
                title: "3. Excited State (\(store.activeLine.upperLevel))",
                detail: "Higher-energy orbit (unstable)",
                badgeColor: Color(red: 0.85, green: 0.32, blue: 0.45)
            )
        default:
            return PhaseInfo(
                title: "4. Relaxation & Light Emission",
                detail: String(format: "Drops to %@ and releases %.1f nm photon", store.activeLine.lowerLevel, store.activeLine.wavelengthNM),
                badgeColor: store.activeLine.color
            )
        }
    }

    private func drawAtomTransition(
        context: inout GraphicsContext,
        size: CGSize,
        progress t: Double,
        activeLine: SpectralLine,
        element: ChemicalElement
    ) {
        let center = CGPoint(x: size.width * 0.44, y: size.height * 0.48)
        let maxR = min(size.width * 0.36, size.height * 0.39)
        let groundR = maxR * 0.40
        let midR = maxR * 0.68
        let excitedR = maxR * 0.96

        // 1. Draw quantized shells
        func drawShell(radius: CGFloat, color: Color, dashed: Bool, lineWidth: CGFloat = 1.2) {
            let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            let path = Path(ellipseIn: rect)
            if dashed {
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: lineWidth, dash: [5, 5]))
            } else {
                context.stroke(path, with: .color(color), lineWidth: lineWidth)
            }
        }

        drawShell(radius: groundR, color: Color.cyan.opacity(0.45), dashed: false, lineWidth: 1.5)
        drawShell(radius: midR, color: Color.white.opacity(0.12), dashed: true, lineWidth: 1.0)
        drawShell(radius: excitedR, color: Color.orange.opacity(0.45), dashed: true, lineWidth: 1.5)

        // Shell Labels
        let groundLabel = Text("Ground State (\(activeLine.lowerLevel))")
            .font(graphik(10, weight: .semibold))
            .foregroundColor(Color.cyan.opacity(0.85))
        context.draw(groundLabel, at: CGPoint(x: center.x, y: center.y + groundR + 11), anchor: .center)

        let excitedLabel = Text("Excited State (\(activeLine.upperLevel))")
            .font(graphik(10, weight: .semibold))
            .foregroundColor(Color.orange.opacity(0.85))
        context.draw(excitedLabel, at: CGPoint(x: center.x, y: center.y - excitedR - 11), anchor: .center)

        // 2. Nucleus
        let nucR: CGFloat = 18
        let nucRect = CGRect(x: center.x - nucR, y: center.y - nucR, width: nucR * 2, height: nucR * 2)
        context.fill(Path(ellipseIn: nucRect), with: .color(element.category.color.opacity(0.28)))
        context.stroke(Path(ellipseIn: nucRect), with: .color(element.category.color), lineWidth: 1.5)
        let symText = Text(element.symbol)
            .font(graphik(13, weight: .bold))
            .foregroundColor(.white)
        context.draw(symText, at: center, anchor: .center)

        // 3. Electron radius & angle along the 4-phase cycle
        let currentR: CGFloat
        let angle = t * Double.pi * 4.5
        if t < 0.22 {
            currentR = groundR
        } else if t < 0.44 {
            let u = (t - 0.22) / 0.22
            let eased = 1 - pow(1 - u, 3)
            currentR = groundR + (excitedR - groundR) * CGFloat(eased)
        } else if t < 0.66 {
            currentR = excitedR
        } else if t < 0.80 {
            let u = (t - 0.66) / 0.14
            let eased = u * u * (3 - 2 * u)
            currentR = excitedR - (excitedR - groundR) * CGFloat(eased)
        } else {
            currentR = groundR
        }

        let ex = center.x + cos(angle) * currentR
        let ey = center.y + sin(angle) * currentR
        let electronPos = CGPoint(x: ex, y: ey)

        // Transition radial guide during jump/drop
        if (t >= 0.22 && t < 0.44) || (t >= 0.66 && t < 0.80) {
            var jumpPath = Path()
            let innerPt = CGPoint(x: center.x + cos(angle) * groundR, y: center.y + sin(angle) * groundR)
            let outerPt = CGPoint(x: center.x + cos(angle) * excitedR, y: center.y + sin(angle) * excitedR)
            jumpPath.move(to: innerPt)
            jumpPath.addLine(to: outerPt)
            let guideColor = t < 0.5 ? Color.orange.opacity(0.55) : activeLine.color.opacity(0.75)
            context.stroke(jumpPath, with: .color(guideColor), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
        }

        // 4. Incoming Excitation Energy Wave (during 0.20..0.38)
        if t >= 0.20 && t <= 0.38 {
            let u = (t - 0.20) / 0.18
            let startX = max(16.0, center.x - excitedR - 70)
            let endX = electronPos.x - 10
            let headX = startX + (endX - startX) * CGFloat(u)
            var wave = Path()
            let len: CGFloat = 46
            let tailX = max(startX, headX - len)
            wave.move(to: CGPoint(x: tailX, y: electronPos.y))
            let steps = 20
            for i in 0...steps {
                let f = CGFloat(i) / CGFloat(steps)
                let wx = tailX + (headX - tailX) * f
                let wy = electronPos.y + sin(f * .pi * 4) * 5.5
                wave.addLine(to: CGPoint(x: wx, y: wy))
            }
            context.stroke(wave, with: .color(Color.orange.opacity(0.9)), lineWidth: 2.2)
            let absorbLabel = Text("Energy In")
                .font(graphik(9.5, weight: .semibold))
                .foregroundColor(.orange)
            context.draw(absorbLabel, at: CGPoint(x: (tailX + headX) / 2, y: electronPos.y - 14), anchor: .center)
        }

        // 5. Emitted Photon Wave (during 0.72..1.00)
        if t >= 0.72 {
            let u = (t - 0.72) / 0.28
            let origin = CGPoint(x: center.x + groundR * 0.85, y: center.y - groundR * 0.25)
            let travelDist = (size.width - origin.x - 24) * CGFloat(u)
            let head = CGPoint(x: origin.x + travelDist, y: origin.y - travelDist * 0.16)
            let waveLen: CGFloat = min(64, max(16, travelDist))
            let dx = head.x - origin.x
            let dy = head.y - origin.y
            let dist = max(1.0, hypot(dx, dy))
            let ux = dx / dist
            let uy = dy / dist
            let px = -uy
            let py = ux

            let tail = CGPoint(x: head.x - ux * waveLen, y: head.y - uy * waveLen)
            var photonWave = Path()
            let steps = 28
            for i in 0...steps {
                let f = CGFloat(i) / CGFloat(steps)
                let bx = tail.x + (head.x - tail.x) * f
                let by = tail.y + (head.y - tail.y) * f
                let amp = sin(f * .pi * 5) * 6.5
                let pt = CGPoint(x: bx + px * amp, y: by + py * amp)
                if i == 0 { photonWave.move(to: pt) } else { photonWave.addLine(to: pt) }
            }

            let alpha = t > 0.92 ? max(0.0, 1.0 - (t - 0.92) / 0.08) : 1.0
            context.stroke(photonWave, with: .color(activeLine.color.opacity(0.35 * alpha)), lineWidth: 6.5)
            context.stroke(photonWave, with: .color(activeLine.color.opacity(alpha)), lineWidth: 2.4)

            // Photon arrowhead / packet
            let dotRect = CGRect(x: head.x - 4.5, y: head.y - 4.5, width: 9, height: 9)
            context.fill(Path(ellipseIn: dotRect), with: .color(activeLine.color.opacity(alpha)))

            let hvLabel = Text(String(format: "hν (%.1f nm)", activeLine.wavelengthNM))
                .font(graphik(10.5, weight: .bold))
                .foregroundColor(activeLine.color.opacity(alpha))
            context.draw(hvLabel, at: CGPoint(x: head.x, y: head.y - 16), anchor: .center)
        }

        // 6. Electron Glow + Sphere
        let eGlow = CGRect(x: electronPos.x - 11, y: electronPos.y - 11, width: 22, height: 22)
        context.fill(Path(ellipseIn: eGlow), with: .color(Color.cyan.opacity(0.30)))
        let eCore = CGRect(x: electronPos.x - 6, y: electronPos.y - 6, width: 12, height: 12)
        context.fill(Path(ellipseIn: eCore), with: .color(Color.cyan))
        context.stroke(Path(ellipseIn: eCore), with: .color(Color.white.opacity(0.9)), lineWidth: 1.2)
    }
}
