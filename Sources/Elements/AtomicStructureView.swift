import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

struct AtomicStructureView: View {
    @ObservedObject var store: AtomicStructureStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var modeNamespace

    private let quickAtomicNumbers = [1, 2, 6, 7, 8, 11, 17, 26, 29, 47, 79, 92]

    private var filteredElements: [ChemicalElement] {
        let q = store.searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return ElementData.all }
        return ElementData.all.filter { el in
            el.name.lowercased().contains(q)
                || el.symbol.lowercased() == q
                || el.symbol.lowercased().hasPrefix(q)
                || String(el.atomicNumber) == q
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            leftElementPicker
                .frame(width: 316)

            rightSimulatorPanel
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 16)
    }

    // MARK: - Left Panel: Element Selector

    private var leftElementPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Atomic Structure")
                    .font(graphik(16, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.90))
                Text("Select any element (1–118) to simulate nucleus & orbitals")
                    .font(graphik(11, weight: .regular))
                    .foregroundStyle(Color.black.opacity(0.55))
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.45))
                TextField("Search symbol, name, or Z...", text: $store.searchText)
                    .textFieldStyle(.plain)
                    .font(graphik(12.5))
                if !store.searchText.isEmpty {
                    Button {
                        store.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.black.opacity(0.35))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.black.opacity(0.035))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(Color.black.opacity(0.07), lineWidth: 1)
                    )
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(quickAtomicNumbers, id: \.self) { z in
                        if let el = ElementData.all.first(where: { $0.atomicNumber == z }) {
                            let isSel = store.selectedAtomicNumber == z
                            Button {
                                store.selectElement(z)
                            } label: {
                                Text(el.symbol)
                                    .font(graphik(11.5, weight: .bold))
                                    .foregroundStyle(isSel ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.78))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .modifier(LiquidGlassTileModifier(tint: isSel ? Color.cyan.opacity(0.20) : el.category.color.opacity(0.10), shape: Capsule(), interactive: true))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                    ForEach(filteredElements) { el in
                        let isSel = store.selectedAtomicNumber == el.atomicNumber
                        Button {
                            store.selectElement(el.atomicNumber)
                        } label: {
                            VStack(spacing: 2) {
                                Text("\(el.atomicNumber)")
                                    .font(graphik(9, weight: .semibold))
                                    .foregroundStyle(Color.black.opacity(0.55))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(el.symbol)
                                    .font(graphik(15, weight: .bold))
                                    .foregroundStyle(Color.black.opacity(0.90))
                                Text(el.name)
                                    .font(graphik(8.5, weight: .medium))
                                    .foregroundStyle(Color.black.opacity(0.65))
                                    .lineLimit(1)
                            }
                            .padding(6)
                            .frame(height: 54)
                            .modifier(
                                LiquidGlassTileModifier(
                                    tint: el.category.color.opacity(isSel ? 0.34 : 0.11),
                                    shape: RoundedRectangle(cornerRadius: 10, style: .continuous),
                                    interactive: true
                                )
                            )
                            .scaleEffect(isSel ? 1.035 : 1.0)
                            .shadow(color: isSel ? el.category.color.opacity(0.28) : .clear, radius: 6, y: 2)
                            .animation(reduceMotion ? .easeOut(duration: 0.12) : .smooth(duration: 0.2), value: isSel)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(5)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(red: 0.985, green: 0.988, blue: 0.995))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.black.opacity(0.065), lineWidth: 1)
                )
        )
    }

    // MARK: - Right Panel: 3D Atomic Simulator

    private var rightSimulatorPanel: some View {
        VStack(spacing: 10) {
            topToolbar

            ZStack {
                AtomicScene3DView(store: store)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.black.opacity(0.08), lineWidth: 1)
                    )

                // Floating Top-Left: Nucleus & Ion Controls
                VStack {
                    HStack(alignment: .top) {
                        nucleusControlCard
                        Spacer()
                        speedLegendCard
                    }
                    Spacer()
                    HStack(alignment: .bottom) {
                        electronConfigCard
                        Spacer()
                    }
                }
                .padding(12)

                // Floating Bottom-Center Hint
                VStack {
                    Spacer()
                    Text("Drag to orbit 3D • Scroll to zoom • Click a subshell to highlight")
                        .font(graphik(11, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.62))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .modifier(LiquidGlassTileModifier(tint: Color.white.opacity(0.5), shape: Capsule(), interactive: false))
                }
                .padding(.bottom, 12)
                .allowsHitTesting(false)
            }
        }
    }

    private var topToolbar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Text("\(store.massNumber)")
                    .font(graphik(10, weight: .bold))
                    .baselineOffset(6)
                Text(store.element.symbol)
                    .font(graphik(15, weight: .bold))
                if store.chargeOffset != 0 {
                    Text(store.chargeLabel)
                        .font(graphik(10.5, weight: .bold))
                        .baselineOffset(6)
                        .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                }
                Text("• \(store.element.name)")
                    .font(graphik(12.5, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.72))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .modifier(LiquidGlassTileModifier(tint: store.element.category.color.opacity(0.16), shape: Capsule(), interactive: false))

            HStack(spacing: 2) {
                ForEach(AtomicViewMode.allCases) { mode in
                    let isActive = store.viewMode == mode
                    Button {
                        withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.22)) {
                            store.viewMode = mode
                        }
                    } label: {
                        Label(mode.rawValue, systemImage: mode.systemImage)
                            .font(graphik(11.5, weight: isActive ? .semibold : .medium))
                            .foregroundStyle(isActive ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.68))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background {
                                if isActive {
                                    Capsule()
                                        .fill(Color.clear)
                                        .modifier(
                                            LiquidGlassScrollerPillModifier(
                                                tint: Color.cyan.opacity(0.18),
                                                id: "atomicModePill",
                                                namespace: modeNamespace
                                            )
                                        )
                                }
                            }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Capsule().fill(Color.black.opacity(0.045)))

            Spacer()

            Button {
                store.isAnimating.toggle()
            } label: {
                Label(store.isAnimating ? "Orbiting" : "Paused", systemImage: store.isAnimating ? "pause.circle" : "play.circle")
                    .font(graphik(12, weight: .semibold))
                    .foregroundStyle(store.isAnimating ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.75))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .modifier(LiquidGlassTileModifier(tint: store.isAnimating ? Color.cyan.opacity(0.18) : Color.white.opacity(0.1), shape: Capsule(), interactive: true))
            }
            .buttonStyle(.plain)

            Button {
                store.cameraResetCounter += 1
            } label: {
                Label("Reset View", systemImage: "arrow.counterclockwise")
                    .font(graphik(12, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.75))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .modifier(LiquidGlassTileModifier(tint: Color.white.opacity(0.1), shape: Capsule(), interactive: true))
            }
            .buttonStyle(.plain)
        }
    }

    private var nucleusControlCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("Nucleus & Charge")
                    .font(graphik(12, weight: .bold))
                Spacer()
                if store.neutronOffset != 0 || store.chargeOffset != 0 {
                    Button("Reset") {
                        store.resetIsotopeAndIon()
                    }
                    .font(graphik(10.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 10) {
                Circle().fill(Color(red: 0.90, green: 0.22, blue: 0.27)).frame(width: 9, height: 9)
                Text("Protons (p⁺)")
                    .font(graphik(11, weight: .medium))
                Spacer()
                Text("\(store.protons)")
                    .font(graphik(11.5, weight: .bold))
            }

            HStack(spacing: 8) {
                Circle().fill(Color(red: 0.44, green: 0.51, blue: 0.60)).frame(width: 9, height: 9)
                Text("Neutrons (n⁰)")
                    .font(graphik(11, weight: .medium))
                Spacer()
                Button { store.neutronOffset = max(-store.defaultNeutrons, store.neutronOffset - 1) } label: {
                    Image(systemName: "minus.circle").font(.system(size: 13))
                }.buttonStyle(.plain)
                Text("\(store.neutrons)")
                    .font(graphik(11.5, weight: .bold))
                    .frame(minWidth: 24, alignment: .center)
                Button { store.neutronOffset = min(20, store.neutronOffset + 1) } label: {
                    Image(systemName: "plus.circle").font(.system(size: 13))
                }.buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Circle().fill(Color(red: 0.0, green: 0.72, blue: 0.95)).frame(width: 9, height: 9)
                Text("Electrons (e⁻)")
                    .font(graphik(11, weight: .medium))
                Spacer()
                Button { store.chargeOffset = min(store.protons, store.chargeOffset + 1) } label: {
                    Image(systemName: "minus.circle").font(.system(size: 13))
                }.buttonStyle(.plain)
                Text("\(store.electrons)")
                    .font(graphik(11.5, weight: .bold))
                    .frame(minWidth: 24, alignment: .center)
                Button { store.chargeOffset = max(store.protons - 118, store.chargeOffset - 1) } label: {
                    Image(systemName: "plus.circle").font(.system(size: 13))
                }.buttonStyle(.plain)
            }

            Divider()
                .opacity(0.45)

            VStack(alignment: .leading, spacing: 5) {
                Text("Isotopes")
                    .font(graphik(10.5, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.72))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(store.isotopes) { iso in
                            let isActive = store.massNumber == iso.massNumber
                            Button {
                                store.selectIsotope(iso)
                            } label: {
                                Text(iso.superscriptLabel(symbol: store.element.symbol))
                                    .font(graphik(11, weight: .bold))
                                    .foregroundStyle(
                                        isActive
                                            ? (iso.isRadioactive ? Color(red: 0.78, green: 0.22, blue: 0.12) : Color(red: 0.0, green: 0.42, blue: 0.68))
                                            : Color.black.opacity(0.75)
                                    )
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .modifier(
                                        LiquidGlassTileModifier(
                                            tint: isActive
                                                ? (iso.isRadioactive ? Color.orange.opacity(0.24) : Color.cyan.opacity(0.22))
                                                : Color.white.opacity(0.25),
                                            shape: Capsule(),
                                            interactive: true
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if let activeIso = store.activeIsotope {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(activeIso.isRadioactive ? Color.orange : Color.green)
                            .frame(width: 6, height: 6)
                        Text(activeIso.note)
                            .font(graphik(9.5, weight: .medium))
                            .foregroundStyle(Color.black.opacity(0.62))
                    }
                }
            }
        }
        .padding(11)
        .frame(width: 236)
        .modifier(
            LiquidGlassTileModifier(
                tint: Color.white.opacity(0.65),
                shape: RoundedRectangle(cornerRadius: 14, style: .continuous),
                interactive: false
            )
        )
    }

    private var speedLegendCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Orbit Speed")
                    .font(graphik(11, weight: .bold))
                Spacer()
                Text(String(format: "%.1f×", store.orbitSpeed))
                    .font(graphik(11, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
            }
            Slider(value: $store.orbitSpeed, in: 0.3...2.5, step: 0.1)
                .controlSize(.mini)
            Text("Mass: \(store.massNumber) u • Charge: \(store.chargeLabel)")
                .font(graphik(10, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.62))
        }
        .padding(10)
        .frame(width: 192)
        .modifier(
            LiquidGlassTileModifier(
                tint: Color.white.opacity(0.65),
                shape: RoundedRectangle(cornerRadius: 14, style: .continuous),
                interactive: false
            )
        )
    }

    private var electronConfigCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("Electron Configuration")
                    .font(graphik(11.5, weight: .bold))
                Text("Valence e⁻: \(store.valenceElectrons)")
                    .font(graphik(10.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                if store.highlightedSubshell != nil {
                    Button("Show All") {
                        store.highlightedSubshell = nil
                    }
                    .font(graphik(10.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                    .buttonStyle(.plain)
                }
            }

            // Clickable subshell pills (1s², 2s², 2p²...)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(store.subshells) { sub in
                        let isHL = store.highlightedSubshell == sub.label
                        Button {
                            store.highlightedSubshell = isHL ? nil : sub.label
                        } label: {
                            Text(sub.formattedLabel)
                                .font(graphik(11, weight: .bold))
                                .foregroundStyle(isHL ? .white : Color.black.opacity(0.85))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule().fill(isHL ? sub.color : sub.color.opacity(0.16))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxWidth: 640)

            // Shell breakdown (K:2 L:4 ...)
            HStack(spacing: 8) {
                ForEach(store.shells, id: \.shell) { sh in
                    Text("\(sh.letter): \(sh.count)")
                        .font(graphik(10.5, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.66))
                }
            }
        }
        .padding(11)
        .modifier(
            LiquidGlassTileModifier(
                tint: Color.white.opacity(0.68),
                shape: RoundedRectangle(cornerRadius: 14, style: .continuous),
                interactive: false
            )
        )
    }
}
