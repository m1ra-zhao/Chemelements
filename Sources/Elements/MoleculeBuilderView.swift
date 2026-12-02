import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.custom("Graphik", size: size).weight(weight)
}

struct MoleculeBuilderView: View {
    @ObservedObject var store: MoleculeBuilderStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var displayModeNamespace

    var body: some View {
        HStack(spacing: 14) {
            periodicPalettePanel
                .frame(minWidth: 520, idealWidth: 580, maxWidth: 610, maxHeight: .infinity)

            moleculeWindowPanel
                .frame(minWidth: 480, maxWidth: .infinity, maxHeight: .infinity)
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
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.black.opacity(0.025))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
            }
        }
    }

    // MARK: - Right Pane: 3D Molecule Construction Window

    private var moleculeWindowPanel: some View {
        VStack(spacing: 8) {
            moleculeToolbar
            moleculeCanvasArea
        }
    }

    private var moleculeCanvasArea: some View {
        ZStack {
            MoleculeScene3DView(store: store)

            if store.atoms.isEmpty {
                emptyCanvasPrompt
            }

            VStack {
                Spacer()
                HStack {
                    canvasStatusPill
                    Spacer()
                }
            }
            .padding(12)
            .allowsHitTesting(false)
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
                    Text(store.molecularFormula)
                        .font(graphik(13.5, weight: .bold))
                        .foregroundStyle(Color.black.opacity(0.88))
                        .lineLimit(1)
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

                // Auto-Arrange 3D VSEPR Geometry
                Button {
                    store.arrangeVSEPR()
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

            HStack {
                modeRow
                Spacer()
            }
        }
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
        let message: String = {
            if store.isBondingMode {
                return store.bondSourceAtomID == nil
                    ? "Bond mode: Click first 3D atom"
                    : "Bond mode: Click second 3D atom to connect/cycle"
            }
            switch store.displayMode {
            case .ballAndStick:
                return "Drag 3D view to orbit • Scroll to zoom • Click bond to cycle 1× / 2× / 3×"
            case .orbitals:
                return "3D valence orbitals (s sphere, p lobes, d/f shells) • Drag to orbit"
            case .electronCloud:
                return "3D electron probability density & shared bond clouds • Drag to orbit"
            }
        }()

        return Text(message)
            .font(graphik(11, weight: .medium))
            .lineLimit(1)
            .foregroundStyle(Color.black.opacity(0.68))
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color.white.opacity(0.85)))
            .overlay {
                Capsule().strokeBorder(Color.black.opacity(0.10), lineWidth: 0.7)
            }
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
