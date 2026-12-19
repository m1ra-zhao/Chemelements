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

    private var leftSpectraPanel: some View {
        let lines = store.currentLines
        let element = store.selectedElement
        let address = "https://physics.nist.gov/PhysRefData/Handbook/"
        let path = element.atomicNumber <= 99 ? "Tables/\(element.name.lowercased())table2.htm" : "periodictable.htm"
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Atomic Line Spectra").font(graphik(15, weight: .semibold))
                    Spacer()
                    Text(lines.count == 1 ? "1 line" : "\(lines.count) lines")
                }
                HStack(spacing: 5) {
                    if let url = URL(string: address + path) {
                        Link("NIST strong lines", destination: url)
                    }
                    Text("· Neutral atoms · 380–750 nm in air")
                }
                .font(graphik(11.5))
                if let line = store.activeLine {
                    spectrumBar(lines, absorption: false)
                    spectrumBar(lines, absorption: true)
                    wavelengthRuler
                    Text("\(line.wavelength) · ΔE = \(String(format: "%.3f", line.photonEnergyEV)) eV")
                        .font(graphik(14, weight: .semibold).monospacedDigit())
                    Text(store.absorption ? "\(line.lowerLevel) → \(line.upperLevel)" : "\(line.upperLevel) → \(line.lowerLevel)")
                        .font(graphik(12.5, weight: .medium))
                    HStack {
                        Picker("Wavelength", selection: Binding(
                            get: { store.selectedLineIndex },
                            set: { store.choose($0, absorption: store.absorption) }
                        )) {
                            ForEach(lines.indices, id: \.self) { i in
                                Text(lines[i].wavelength).tag(i)
                            }
                        }.labelsHidden().accessibilityLabel("Wavelength in air")
                        Picker("Transition", selection: Binding(
                            get: { store.absorption },
                            set: { store.choose(store.selectedLineIndex, absorption: $0) }
                        )) {
                            Text("Emission").tag(false)
                            Text("Absorption").tag(true)
                        }.labelsHidden().pickerStyle(.segmented)
                    }
                    Text("Emission brightness is qualitative. Absorption marks possible reverse transitions when the lower level is populated. Use the list for overlapping lines.")
                        .font(graphik(11.5)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("No neutral \(element.symbol) lines in this 380–750 nm dataset.")
                        .frame(maxWidth: .infinity, minHeight: 120)
                        .foregroundStyle(.secondary)
                }
                Divider()
                IRPeakMatcherSection()
            }.padding(18)
        }
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 18), interactive: false))
    }

    private func spectrumBar(_ lines: [SpectralLine], absorption: Bool) -> some View {
        let maxIntensity = max(1, lines.compactMap(\.intensity).max() ?? 1)
        return VStack(spacing: 6) {
            HStack {
                Text(absorption ? "Absorption Spectrum" : "Emission Spectrum").font(graphik(12.5, weight: .semibold))
                Spacer()
                Text(absorption ? "Lower → Upper" : "Upper → Lower").font(graphik(11)).foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                ZStack {
                    if absorption {
                        let colors = stride(from: 380.0, through: 750.0, by: 5.0).map(SpectrumDataProvider.wavelengthToColor)
                        LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                    } else {
                        Color(red: 0.04, green: 0.05, blue: 0.08)
                    }
                    ForEach(lines.indices, id: \.self) { i in
                        let line = lines[i]
                        let selected = i == store.selectedLineIndex
                        let x = CGFloat((line.nm - 380) / 370) * w
                        let brightness = sqrt((line.intensity ?? 1) / maxIntensity)
                        Button {
                            store.choose(i, absorption: absorption)
                        } label: {
                            Rectangle()
                                .fill(absorption ? Color.black : line.color)
                                .opacity(absorption || selected ? 1 : 0.38 + 0.62 * brightness)
                                .frame(width: selected ? 2.5 : 1.25, height: h)
                                .shadow(color: absorption ? .clear : line.color, radius: selected ? 4 : 1)
                                .frame(width: 5, height: h)
                                .overlay(alignment: .top) {
                                    if selected {
                                        Image(systemName: "arrowtriangle.down.fill")
                                            .font(.system(size: 8)).foregroundStyle(.white).shadow(radius: 1)
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .position(x: x, y: h / 2)
                        .zIndex(selected ? 1 : 0)
                        .accessibilityLabel(line.wavelength)
                        .help(line.wavelength)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }.frame(height: 68)
        }
    }

    private var wavelengthRuler: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Rectangle().fill(Color.secondary.opacity(0.4)).frame(height: 1)
                ForEach([380, 450, 520, 590, 660, 750], id: \.self) { nm in
                    let x = CGFloat(nm - 380) / 370 * geo.size.width
                    Rectangle().fill(Color.secondary).frame(width: 1, height: 5).position(x: x, y: 2.5)
                    Text("\(nm) nm").font(graphik(9.5))
                        .position(x: min(max(x, 20), geo.size.width - 20), y: 13)
                }
            }
        }.frame(height: 21)
    }

    private var rightElectronTransitionPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Energy Levels & Photons").font(graphik(15, weight: .semibold))
                    Text("Two-level schematic · Energy from vacuum wavelength").font(graphik(11.5)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { store.toggleAnimation() } label: {
                    Label(store.isAnimating ? "Pause" : "Play", systemImage: store.isAnimating ? "pause.fill" : "play.fill")
                }.disabled(store.activeLine == nil || reduceMotion)
            }
            if let line = store.activeLine {
                let mode = store.absorption ? "Absorption" : "Emission"
                Text("\(mode) · \(store.selectedElement.symbol) I · \(line.wavelength) · \(String(format: "%.3f", line.photonEnergyEV)) eV")
                    .font(graphik(12, weight: .semibold))
                    .padding(9).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !store.isAnimating || reduceMotion)) { clock in
                    let t = reduceMotion ? (store.absorption ? 0.2 : 0.8) : store.progress(at: clock.date)
                    Canvas { context, size in
                        drawLevels(context: &context, size: size, line: line, absorption: store.absorption, t: t)
                    }
                }
                .frame(minHeight: 180)
                .background(Color(red: 0.05, green: 0.07, blue: 0.11), in: RoundedRectangle(cornerRadius: 14))
            } else {
                Text("No transition data available for this selection.").foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(18)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 18), interactive: false))
    }

    private func drawLevels(context: inout GraphicsContext, size: CGSize, line: SpectralLine, absorption: Bool, t: Double) {
        let w = size.width, h = size.height
        let low = h * 0.78, high = low - h * 0.56 * CGFloat(line.photonEnergyEV / 3.27)
        let x = w * 0.32, start = absorption ? low : high, end = absorption ? high : low
        let sign: CGFloat = absorption ? 1 : -1
        let u = CGFloat(min(1, max(0, (t - 0.36) / 0.22)))
        let y = start + (end - start) * u * u * (3 - 2 * u)
        func label(_ text: String, _ color: Color) -> Text {
            Text(text).font(graphik(12, weight: .medium)).foregroundColor(color)
        }
        for (level, title, color, offset) in [(low, line.lowerLevel, Color.cyan, 18.0), (high, line.upperLevel, .orange, -14.0)] {
            context.fill(Path(CGRect(x: 0.08 * w, y: level, width: 0.52 * w, height: 2)), with: .color(color))
            context.draw(label(title, color), at: CGPoint(x: w * 0.08, y: level + offset), anchor: .leading)
        }
        var arrow = Path()
        arrow.move(to: CGPoint(x: x, y: start))
        arrow.addLine(to: CGPoint(x: x, y: end))
        arrow.addLine(to: CGPoint(x: x - 5, y: end + sign * 9))
        arrow.move(to: CGPoint(x: x, y: end))
        arrow.addLine(to: CGPoint(x: x + 5, y: end + sign * 9))
        context.stroke(arrow, with: .color(.white.opacity(0.66)), lineWidth: 1.5)
        context.fill(Path(ellipseIn: CGRect(x: x - 7, y: y - 7, width: 14, height: 14)), with: .color(.cyan))
        let energy = String(format: "%.3f eV", line.photonEnergyEV)
        context.draw(label(energy, .white), at: CGPoint(x: 0.47 * w, y: (high + low) / 2))
        let f = absorption ? 1 - t / 0.40 : (t - 0.55) / 0.45
        if (0...1).contains(f) {
            var wave = Path()
            for i in 0...64 {
                let wx = w * (0.33 + 0.46 * CGFloat(f) + 0.15 * CGFloat(i) / 64)
                let wy = low - 9 + 6 * sin(Double(i) * .pi / 10 * 550 / line.nm)
                let point = CGPoint(x: wx, y: wy)
                if i == 0 { wave.move(to: point) } else { wave.addLine(to: point) }
            }
            context.stroke(wave, with: .color(line.color), lineWidth: 3)
        }
        context.draw(label(absorption ? "← Photon in" : "Photon out →", .white),
                     at: CGPoint(x: w * 0.79, y: low + 18))
    }
}
