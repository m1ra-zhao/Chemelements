import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

struct MoleculeBuilderView: View {
    @ObservedObject var store: MoleculeBuilderStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var displayModeNamespace

    var body: some View {
        HStack(spacing: 14) {
            periodicPalettePanel
                .frame(minWidth: 590, idealWidth: 592, maxWidth: 596, maxHeight: .infinity)

            moleculeWindowPanel
                .frame(minWidth: 460, maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 16)
    }

    // MARK: - Left Pane: Draggable Liquid Glass Periodic Table Palette

    private var periodicPalettePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Periodic Table Palette")
                    .font(graphik(15, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.88))
                Text("Drag any element into the 3D Molecule Window, or click to add")
                    .font(graphik(11.5, weight: .regular))
                    .foregroundStyle(Color.black.opacity(0.55))
            }
            .padding(.horizontal, 4)

            ScrollView([.horizontal, .vertical]) {
                CompactPeriodicPalette(
                    onQuickAdd: { element in
                        store.addAtomWithVSEPR(atomicNumber: element.atomicNumber)
                    }
                )
                .padding(10)
            }
            .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: false))
        }
    }

    // MARK: - Right Pane: 3D Molecule Construction Window

    private var searchSuggestions: [ChemicalSpecies] {
        ChemicalSpeciesCatalog.suggestions(for: store.searchQuery)
    }

    private var moleculeWindowPanel: some View {
        VStack(spacing: 8) {
            compoundSearchBar
            moleculeToolbar
            moleculeCanvasArea
        }
    }

    private var compoundSearchBar: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color(red: 0.0, green: 0.45, blue: 0.72))

                    TextField("Search IUPAC name, common name, or formula (e.g. glucose, H2SO4)...", text: $store.searchQuery)
                        .textFieldStyle(.plain)
                        .font(graphik(12))
                        .onSubmit {
                            store.loadFromSearch(store.searchQuery)
                        }

                    if !store.searchQuery.isEmpty {
                        Button {
                            store.searchQuery = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Color.black.opacity(0.35))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color.black.opacity(0.045)))
                .overlay(Capsule().strokeBorder(Color.black.opacity(0.09), lineWidth: 0.8))

                Button {
                    store.loadFromSearch(store.searchQuery)
                } label: {
                    Label("Load", systemImage: "arrow.down.circle")
                        .font(graphik(11.5, weight: .semibold))
                        .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .contentShape(Capsule())
                        .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.16), shape: Capsule(), interactive: true))
                }
                .buttonStyle(.plain)
                .disabled(store.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if !searchSuggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(searchSuggestions) { suggestion in
                            Button {
                                store.loadSpecies(suggestion)
                            } label: {
                                HStack(spacing: 4) {
                                    formattedFormulaText(suggestion.formula, size: 11, weight: .bold)
                                        .padding(.bottom, 1)
                                    Text("(\(suggestion.name))")
                                        .font(graphik(10.5))
                                        .foregroundStyle(Color.black.opacity(0.60))
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .contentShape(Capsule())
                                .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.10), shape: Capsule(), interactive: true))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var moleculeCanvasArea: some View {
        ZStack {
            MoleculeScene3DView(store: store)

            if store.atoms.isEmpty {
                emptyCanvasPrompt
            }

            VStack {
                if let selectedID = store.selectedAtomID,
                   let selectedAtom = store.atoms.first(where: { $0.id == selectedID }) {
                    HStack {
                        selectedAtomEditBar(for: selectedAtom)
                        Spacer()
                    }
                }
                Spacer()
                HStack {
                    canvasStatusPill
                        .allowsHitTesting(false)
                    Spacer()
                }
            }
            .padding(12)
        }
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { store.canvasSize = proxy.size }
                    .onChange(of: proxy.size) { _, newSize in
                        store.canvasSize = newSize
                    }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    store.isDropTargeted ? Color.cyan : Color.black.opacity(0.10),
                    lineWidth: store.isDropTargeted ? 2.2 : 1
                )
        }
    }

    @ViewBuilder
    private var moleculeToolbar: some View {
        VStack(spacing: 6) {
            // Row 1: Formula + Action Controls (never wraps vertically in non-fullscreen)
            let actionRow = HStack(spacing: 6) {
                HStack(spacing: 6) {
                    formattedFormulaText(store.molecularFormula, size: 13.5, weight: .bold)
                        .foregroundStyle(Color.black.opacity(0.88))
                        .lineLimit(1)
                        .padding(.bottom, 1.5)
                    Text("• \(store.atoms.count)A / \(store.bonds.count)B")
                        .font(graphik(11, weight: .medium).monospacedDigit())
                        .foregroundStyle(Color.black.opacity(0.55))
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.03), shape: Capsule(), interactive: false))

                Spacer(minLength: 4)

                // Connect Bond toggle
                Button {
                    store.isBondingMode.toggle()
                    if !store.isBondingMode {
                        store.bondSourceAtomID = nil
                    }
                } label: {
                    Label("Bond", systemImage: "link")
                        .font(graphik(11.5, weight: store.isBondingMode ? .semibold : .medium))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(store.isBondingMode ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.75))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .contentShape(Capsule())
                        .modifier(
                            LiquidGlassModeButtonModifier(
                                isActive: store.isBondingMode,
                                tint: Color.cyan.opacity(0.22)
                            )
                        )
                }
                .buttonStyle(.plain)
                .help("Click two atoms in 3D to connect or cycle bond order (Single → Double → Triple)")

                // Auto-rotate 3D toggle
                Button {
                    store.isAutoRotating.toggle()
                } label: {
                    Image(systemName: "rotate.3d")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(store.isAutoRotating ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.70))
                        .padding(7)
                        .contentShape(Circle())
                        .modifier(LiquidGlassModeButtonModifier(isActive: store.isAutoRotating, tint: Color.cyan.opacity(0.20)))
                }
                .buttonStyle(.plain)
                .help("Toggle 3D Auto-Rotation")

                // Auto-Arrange 3D VSEPR Geometry (preserves valid user-edited bonds)
                Button {
                    store.arrangeVSEPR(preserveExistingBonds: true)
                } label: {
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.72))
                        .padding(7)
                        .contentShape(Circle())
                        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.03), shape: Circle(), interactive: true))
                }
                .buttonStyle(.plain)
                .disabled(store.atoms.count < 2)
                .help("Arrange Atoms in 3D VSEPR Geometry")

                // Reset 3D Camera
                Button {
                    store.cameraResetCounter += 1
                } label: {
                    Image(systemName: "scope")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.72))
                        .padding(7)
                        .contentShape(Circle())
                        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.03), shape: Circle(), interactive: true))
                }
                .buttonStyle(.plain)
                .help("Reset 3D Camera")

                // Presets Menu
                Menu {
                    ForEach(MoleculePreset.allCases) { preset in
                        Button(preset.rawValue) {
                            store.loadPreset(preset, in: store.canvasSize)
                        }
                    }
                } label: {
                    Label("Presets", systemImage: "sparkles")
                        .font(graphik(11.5, weight: .medium))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(Color.black.opacity(0.78))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .contentShape(Capsule())
                        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.03), shape: Capsule(), interactive: true))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                // Remove selected atom
                if let selectedID = store.selectedAtomID {
                    Button {
                        store.removeAtom(selectedID)
                    } label: {
                        Image(systemName: "minus.circle")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.orange.opacity(0.90))
                            .padding(7)
                            .contentShape(Circle())
                            .modifier(LiquidGlassTileModifier(tint: Color.orange.opacity(0.08), shape: Circle(), interactive: true))
                    }
                    .buttonStyle(.plain)
                    .help("Remove Selected Atom")
                }

                // Clear button
                Button {
                    store.clear()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.red.opacity(0.80))
                        .padding(7)
                        .contentShape(Circle())
                        .modifier(LiquidGlassTileModifier(tint: Color.red.opacity(0.06), shape: Circle(), interactive: true))
                }
                .buttonStyle(.plain)
                .disabled(store.atoms.isEmpty)
                .help("Clear Molecule Window")
            }

            // Row 2: 3D Visualization Mode Switcher (unified track + sliding Liquid Glass scroller)
            let modeRow = HStack(spacing: 2) {
                ForEach(MoleculeDisplayMode.allCases) { mode in
                    let isActive = store.displayMode == mode
                    Button {
                        withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.24)) {
                            store.displayMode = mode
                        }
                    } label: {
                        Label(mode.title, systemImage: mode.systemImage)
                            .font(graphik(11.5, weight: isActive ? .semibold : .medium))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .foregroundStyle(isActive ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.70))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background {
                                if isActive {
                                    Capsule()
                                        .fill(Color.clear)
                                        .modifier(
                                            LiquidGlassScrollerPillModifier(
                                                tint: Color.cyan.opacity(0.18),
                                                id: "moleculeModeScroller",
                                                namespace: displayModeNamespace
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
            .background {
                Capsule().fill(Color.black.opacity(0.045))
            }

            if #available(iOS 26.0, macOS 26.0, *) {
                GlassEffectContainer(spacing: 6) {
                    actionRow
                }
            } else {
                actionRow
            }

            HStack(spacing: 8) {
                modeRow
                Spacer()

                if !store.availableIsomers.isEmpty {
                    Menu {
                        ForEach(store.availableIsomers) { isomer in
                            Button {
                                store.applyIsomer(isomer)
                            } label: {
                                if store.activeIsomerName == isomer.name {
                                    Label(isomer.name, systemImage: "checkmark")
                                } else {
                                    Text(isomer.name)
                                }
                            }
                        }
                    } label: {
                        Label(store.activeIsomerName ?? "Isomers", systemImage: "arrow.triangle.branch")
                            .font(graphik(11, weight: .medium))
                            .lineLimit(1)
                            .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .contentShape(Capsule())
                            .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.14), shape: Capsule(), interactive: true))
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                    .help("Switch between real-world constitutional isomers for \(store.molecularFormula)")
                }

                if !store.atoms.isEmpty && store.unsatisfiedValenceTotal > 0 {
                    Button {
                        store.saturateWithHydrogen()
                    } label: {
                        Label("+H Saturate", systemImage: "plus.circle")
                            .font(graphik(11, weight: .medium))
                            .lineLimit(1)
                            .foregroundStyle(Color(red: 0.0, green: 0.50, blue: 0.32))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .contentShape(Capsule())
                            .modifier(LiquidGlassTileModifier(tint: Color.green.opacity(0.12), shape: Capsule(), interactive: true))
                    }
                    .buttonStyle(.plain)
                    .help("Automatically add Hydrogen atoms to satisfy open valences")
                }
            }
        }
    }

    @ViewBuilder
    private func selectedAtomEditBar(for atom: MoleculeAtom) -> some View {
        let symbol = atom.element?.symbol ?? "?"
        let used = store.bondOrderSum(for: atom.id)
        let maxV = store.maxRealValence(for: atom)
        let canBond = maxV >= 1
        let quickAddElements: [(Int, String)] = [(1, "H"), (6, "C"), (8, "O"), (7, "N")]

        HStack(spacing: 6) {
            Text("\(symbol) • \(used)/\(maxV) bonds")
                .font(graphik(11, weight: .semibold).monospacedDigit())
                .foregroundStyle(used > maxV ? Color.red : Color.black.opacity(0.82))

            Divider()
                .frame(height: 12)

            ForEach(quickAddElements, id: \.0) { z, label in
                Button {
                    store.addBondedAtom(z, to: atom.id)
                } label: {
                    Text("+\(label)")
                        .font(graphik(10.5, weight: .semibold))
                        .foregroundStyle(canBond ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.30))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .contentShape(Capsule())
                        .modifier(LiquidGlassTileModifier(tint: canBond ? Color.cyan.opacity(0.14) : Color.black.opacity(0.04), shape: Capsule(), interactive: canBond))
                }
                .buttonStyle(.plain)
                .disabled(!canBond)
                .help(used >= maxV ? "Bond a new \(label) atom to \(symbol) (automatically reduces 1 existing bond)" : "Bond a new \(label) atom to selected \(symbol)")
            }

            Button {
                store.removeAtom(atom.id)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.red.opacity(0.80))
                    .padding(4)
            }
            .buttonStyle(.plain)
            .help("Remove selected \(symbol)")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .modifier(LiquidGlassTileModifier(tint: Color.white.opacity(0.35), shape: Capsule(), interactive: false))
    }

    private var emptyCanvasPrompt: some View {
        VStack(spacing: 8) {
            Image(systemName: "atom")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Color.cyan.opacity(0.75))
            Text("Drag elements here to build a 3D molecule")
                .font(graphik(14, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.75))
            Text("Drop near another atom to auto-bond, or use Bond mode to connect atoms manually.")
                .font(graphik(11.5, weight: .regular))
                .foregroundStyle(Color.black.opacity(0.50))
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .allowsHitTesting(false)
    }

    private var canvasStatusPill: some View {
        let isWarning = store.validationMessage != nil
        let message: String = {
            if let warning = store.validationMessage {
                return warning
            }
            if store.isBondingMode {
                return store.bondSourceAtomID == nil
                    ? "Bond mode: Click first 3D atom"
                    : "Bond mode: Click second 3D atom to connect/cycle"
            }
            if let isomerName = store.activeIsomerName {
                return "\(isomerName) • Drag atom onto another atom to move • Click bond to cycle"
            }
            switch store.displayMode {
            case .ballAndStick:
                return "Drag atom onto another atom to re-bond • Drag empty space to orbit • Click bond to cycle"
            case .orbitals:
                return "3D valence orbitals (s sphere, p lobes, d/f shells) • Drag to orbit"
            case .electronCloud:
                return "3D electron probability density & shared bond clouds • Drag to orbit"
            }
        }()

        return Text(message)
            .font(graphik(11, weight: isWarning ? .semibold : .medium))
            .lineLimit(1)
            .foregroundStyle(isWarning ? Color.red.opacity(0.88) : Color.black.opacity(0.68))
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .modifier(LiquidGlassTileModifier(tint: isWarning ? Color.red.opacity(0.10) : Color.black.opacity(0.03), shape: Capsule(), interactive: false))
    }
}

// MARK: - Compact Draggable Liquid Glass Periodic Table

private struct CompactPeriodicPalette: View {
    let onQuickAdd: (ChemicalElement) -> Void

    private let columns = 18
    private let tileSize: CGFloat = 29
    private let spacing: CGFloat = 2.5

    var body: some View {
        let grid = VStack(alignment: .center, spacing: spacing) {
            ForEach(1...7, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(1...columns, id: \.self) { col in
                        paletteCell(row: row, column: col)
                    }
                }
            }

            Spacer().frame(height: 6)

            ForEach([9, 10], id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(1...columns, id: \.self) { col in
                        paletteCell(row: row, column: col)
                    }
                }
            }
        }

        if #available(iOS 26.0, macOS 26.0, *) {
            GlassEffectContainer(spacing: 0) {
                grid
            }
        } else {
            grid
        }
    }

    @ViewBuilder
    private func paletteCell(row: Int, column: Int) -> some View {
        if let element = ElementData.element(atRow: row, column: column) {
            CompactPaletteTile(element: element, size: tileSize) {
                onQuickAdd(element)
            }
        } else if (row == 6 || row == 7) && column == 3 {
            let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
            Text(row == 6 ? "57–71" : "89–103")
                .font(graphik(6.5, weight: .medium).monospacedDigit())
                .foregroundStyle(Color.black.opacity(0.48))
                .frame(width: tileSize, height: tileSize)
                .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.03), shape: shape, interactive: false))
        } else {
            Color.clear
                .frame(width: tileSize, height: tileSize)
        }
    }
}

private struct CompactPaletteTile: View {
    let element: ChemicalElement
    let size: CGFloat
    let onTap: () -> Void

    private let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)

    var body: some View {
        VStack(spacing: 0) {
            Text("\(element.atomicNumber)")
                .font(graphik(6.5, weight: .medium).monospacedDigit())
                .foregroundStyle(Color.black.opacity(0.58))
            Text(element.symbol)
                .font(graphik(10.5, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.88))
                .lineLimit(1)
        }
        .frame(width: size, height: size)
        .modifier(
            LiquidGlassTileModifier(
                tint: element.category.color.opacity(0.16),
                shape: shape,
                interactive: false
            )
        )
        .background {
            Color.white.opacity(0.001)
        }
        .contentShape(shape)
        .onTapGesture {
            onTap()
        }
        .draggable(String(element.atomicNumber)) {
            ZStack {
                Circle()
                    .fill(element.category.color.opacity(0.28))
                    .frame(width: element.visualAtomRadius * 2, height: element.visualAtomRadius * 2)
                Circle()
                    .strokeBorder(element.category.color, lineWidth: 1.5)
                    .frame(width: element.visualAtomRadius * 2, height: element.visualAtomRadius * 2)
                Text(element.symbol)
                    .font(graphik(14, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.9))
            }
        }
        .help("\(element.name) (\(element.symbol)) — Radius: \(element.covalentRadiusPM) pm • Drag to 3D Window or click")
    }
}
