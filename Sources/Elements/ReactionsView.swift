import SwiftUI
import UniformTypeIdentifiers

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

func formattedFormulaText(_ raw: String, size: CGFloat, weight: Font.Weight = .bold) -> Text {
    let subMap: [Character: String] = [
        "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4",
        "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9"
    ]
    var result = Text("")
    var buffer = ""
    func flushBuffer() {
        if !buffer.isEmpty {
            result = result + Text(buffer).font(graphik(size, weight: weight))
            buffer = ""
        }
    }
    for ch in raw {
        if let digit = subMap[ch] {
            flushBuffer()
            result = result + Text(digit)
                .font(graphik(size * 0.72, weight: weight))
                .baselineOffset(-size * 0.15)
        } else {
            buffer.append(ch)
        }
    }
    flushBuffer()
    return result
}

struct ReactionsView: View {
    @ObservedObject var store: ReactionStore
    @ObservedObject var moleculeStore: MoleculeBuilderStore
    var onOpenInBuilder: ((MoleculeBuilderStore) -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var displayModeNamespace

    private var paletteSpecies: [ChemicalSpecies] {
        let q = store.searchPaletteText.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty {
            return ChemicalSpeciesCatalog.all
        }
        return ChemicalSpeciesCatalog.suggestions(for: q)
    }

    private var inputSuggestions: [ChemicalSpecies] {
        ChemicalSpeciesCatalog.suggestions(for: store.inputText)
    }

    var body: some View {
        HStack(spacing: 14) {
            if !store.isPaletteCollapsed {
                structurePalettePanel
                    .frame(width: 260)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            reactionWorkspacePanel
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            ReactionBeakerPanel(store: store)
                .frame(width: 268)
        }
        .animation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.24), value: store.isPaletteCollapsed)
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 16)
    }

    // MARK: - Left Panel: Draggable Structure Palette

    private var structurePalettePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Structure Palette")
                        .font(graphik(15, weight: .bold))
                        .foregroundStyle(Color.black.opacity(0.88))
                    Text("Drag or click to add")
                        .font(graphik(11, weight: .regular))
                        .foregroundStyle(Color.black.opacity(0.55))
                }
                Spacer()
                Button {
                    withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.24)) {
                        store.isPaletteCollapsed = true
                    }
                } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.68))
                        .padding(6)
                        .contentShape(Circle())
                        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.04), shape: Circle(), interactive: true))
                }
                .buttonStyle(.plain)
                .help("Collapse Structure Palette")
            }
            .padding(.horizontal, 4)

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color.black.opacity(0.45))
                TextField("Filter name, common name, or formula...", text: $store.searchPaletteText)
                    .textFieldStyle(.plain)
                    .font(graphik(11.5))
                if !store.searchPaletteText.isEmpty {
                    Button {
                        store.searchPaletteText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Color.black.opacity(0.35))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.black.opacity(0.04)))

            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(paletteSpecies) { species in
                        DraggableSpeciesRow(species: species) {
                            store.addReactant(species: species)
                        }
                    }
                }
                .padding(8)
            }
            .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.025), shape: RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: false))
        }
    }

    // MARK: - Right Panel: Input + Reactants -> Products 3D Showcase

    private var reactionWorkspacePanel: some View {
        VStack(spacing: 10) {
            topInputAndControlsBar

            if let status = store.statusMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color.orange)
                    Text(status)
                        .font(graphik(11.5, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.75))
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.orange.opacity(0.10)))
            }

            ScrollView {
                VStack(spacing: 12) {
                    if store.showBalancer {
                        ReactionBalancerCard {
                            withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.22)) {
                                store.showBalancer = false
                            }
                        }
                    }

                    if store.showTitration {
                        TitrationSimulatorCard {
                            withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.22)) {
                                store.showTitration = false
                            }
                        }
                    }

                    reactantsSection

                    if let outcome = store.lastOutcome {
                        reactionEquationBanner(outcome: outcome)
                        productsSection(outcome: outcome)
                    } else if !store.reactants.isEmpty {
                        generatePromptCard
                    }
                }
                .padding(4)
            }
        }
    }

    // MARK: - Top Input & Display Mode Bar

    private var topInputAndControlsBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                if store.isPaletteCollapsed {
                    Button {
                        withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.24)) {
                            store.isPaletteCollapsed = false
                        }
                    } label: {
                        Label("Palette", systemImage: "sidebar.left")
                            .font(graphik(11.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .contentShape(Capsule())
                            .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.14), shape: Capsule(), interactive: true))
                    }
                    .buttonStyle(.plain)
                    .help("Show Structure Palette")
                }
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) {
                        Image(systemName: "flask")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 0.0, green: 0.45, blue: 0.72))

                        TextField("Enter name, common name (e.g. baking soda, lye), or formula (CH3-CH2-OH)...", text: $store.inputText)
                            .textFieldStyle(.plain)
                            .font(graphik(12.5))
                            .onSubmit {
                                store.addReactant(fromInput: store.inputText)
                            }

                        if !store.inputText.isEmpty {
                            Button {
                                store.inputText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.black.opacity(0.35))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.black.opacity(0.045)))
                    .overlay(Capsule().strokeBorder(Color.black.opacity(0.09), lineWidth: 0.8))
                }

                Button {
                    store.addReactant(fromInput: store.inputText)
                } label: {
                    Label("Add", systemImage: "plus")
                        .font(graphik(12, weight: .semibold))
                        .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .contentShape(Capsule())
                        .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.16), shape: Capsule(), interactive: true))
                }
                .buttonStyle(.plain)
                .disabled(store.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button {
                    store.addReactant(fromMoleculeStore: moleculeStore)
                } label: {
                    Label("From Builder", systemImage: "atom")
                        .font(graphik(11.5, weight: .medium))
                        .lineLimit(1)
                        .foregroundStyle(Color.black.opacity(0.78))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .contentShape(Capsule())
                        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.04), shape: Capsule(), interactive: true))
                }
                .buttonStyle(.plain)
                .help("Import the current molecule from Molecule Builder as a reactant")

                Button {
                    store.generateProducts()
                } label: {
                    Label("React", systemImage: "sparkles")
                        .font(graphik(12, weight: .bold))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .contentShape(Capsule())
                        .modifier(LiquidGlassTileModifier(tint: Color(red: 0.0, green: 0.48, blue: 0.78).opacity(0.82), shape: Capsule(), interactive: true))
                }
                .buttonStyle(.plain)
                .disabled(store.reactants.isEmpty)
            }

            // Autocomplete quick pills when typing
            if !inputSuggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(inputSuggestions) { suggestion in
                            Button {
                                store.addReactant(species: suggestion)
                                store.inputText = ""
                            } label: {
                                HStack(spacing: 4) {
                                    formattedFormulaText(suggestion.formula, size: 11, weight: .bold)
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

            // Row 2: Shared 3D Mode Switcher (same 3 modes as Molecule Builder) + Presets + Clear
            HStack(spacing: 8) {
                HStack(spacing: 2) {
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
                                                    id: "reactionModeScroller",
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
                .background(Capsule().fill(Color.black.opacity(0.045)))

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

                Spacer()

                Button {
                    withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.22)) {
                        store.showBalancer.toggle()
                    }
                } label: {
                    Label("Balancer", systemImage: "scalemass")
                        .font(graphik(11.5, weight: store.showBalancer ? .semibold : .medium))
                        .foregroundStyle(store.showBalancer ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.78))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .contentShape(Capsule())
                        .modifier(LiquidGlassTileModifier(tint: store.showBalancer ? Color.cyan.opacity(0.18) : Color.black.opacity(0.03), shape: Capsule(), interactive: true))
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.22)) {
                        store.showTitration.toggle()
                    }
                } label: {
                    Label("Titration", systemImage: "chart.xyaxis.line")
                        .font(graphik(11.5, weight: store.showTitration ? .semibold : .medium))
                        .foregroundStyle(store.showTitration ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.78))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .contentShape(Capsule())
                        .modifier(LiquidGlassTileModifier(tint: store.showTitration ? Color.cyan.opacity(0.18) : Color.black.opacity(0.03), shape: Capsule(), interactive: true))
                }
                .buttonStyle(.plain)

                Menu {
                    ForEach(store.presets) { preset in
                        Button(preset.title) {
                            store.loadPreset(preset)
                        }
                    }
                } label: {
                    Label("Examples", systemImage: "text.book.closed")
                        .font(graphik(11.5, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.78))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .contentShape(Capsule())
                        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.03), shape: Capsule(), interactive: true))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button {
                    store.clearAll()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.red.opacity(0.80))
                        .padding(7)
                        .contentShape(Circle())
                        .modifier(LiquidGlassTileModifier(tint: Color.red.opacity(0.06), shape: Circle(), interactive: true))
                }
                .buttonStyle(.plain)
                .disabled(store.reactants.isEmpty && store.products.isEmpty)
                .help("Clear Reactants & Products")
            }
        }
    }

    // MARK: - Reactants Drop Zone

    private var reactantsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Reactants")
                    .font(graphik(13.5, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.85))
                Spacer()
                Text("Drop structures here or type above")
                    .font(graphik(11))
                    .foregroundStyle(Color.black.opacity(0.48))
            }

            if store.reactants.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "arrow.down.doc")
                        .font(.system(size: 24, weight: .light))
                        .foregroundStyle(Color.cyan.opacity(0.75))
                    Text("Drag a structure from the left palette or enter a substance above")
                        .font(graphik(12.5, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.65))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 150)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 230, maximum: 320), spacing: 10)], spacing: 10) {
                    ForEach(store.reactants) { entry in
                        let coeff = store.lastOutcome?.reactantCoefficients[entry.species.id] ?? 1
                        Molecule3DCard(
                            species: entry.species,
                            coefficient: coeff,
                            store: entry.store,
                            accentColor: Color.cyan,
                            onRemove: { store.removeReactant(entry.id) },
                            onSendToBuilder: onOpenInBuilder.map { callback in
                                { callback(entry.store) }
                            }
                        )
                    }
                }
            }
        }
        .padding(12)
        .modifier(LiquidGlassTileModifier(tint: store.isDropTargeted ? Color.cyan.opacity(0.08) : Color.black.opacity(0.02), shape: RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: false))
        .onDrop(of: [UTType.utf8PlainText, UTType.plainText], isTargeted: $store.isDropTargeted) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: String.self) { item, _ in
                if let text = item {
                    DispatchQueue.main.async {
                        store.addReactant(fromInput: text)
                    }
                }
            }
            return true
        }
    }

    private var generatePromptCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Ready to react")
                    .font(graphik(13, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.85))
                Text("Click Generate Products to balance the reaction and render 3D product structures.")
                    .font(graphik(11.5))
                    .foregroundStyle(Color.black.opacity(0.55))
            }
            Spacer()
            Button {
                store.generateProducts()
            } label: {
                Label("Generate Products", systemImage: "arrow.right.circle.fill")
                    .font(graphik(12.5, weight: .bold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .contentShape(Capsule())
                    .modifier(LiquidGlassTileModifier(tint: Color(red: 0.0, green: 0.48, blue: 0.78).opacity(0.82), shape: Capsule(), interactive: true))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.08), shape: RoundedRectangle(cornerRadius: 14, style: .continuous), interactive: false))
    }

    // MARK: - Reaction Arrow & Equation Banner

    private func reactionEquationBanner(outcome: ReactionOutcome) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color(red: 0.0, green: 0.48, blue: 0.78))

                formattedFormulaText(outcome.equation, size: 15.5, weight: .bold)
                    .foregroundStyle(Color.black.opacity(0.90))

                Spacer()

                Text(outcome.reactionType)
                    .font(graphik(11, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.cyan.opacity(0.14)))

                Text(outcome.conditions)
                    .font(graphik(11, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.68))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.black.opacity(0.05)))
            }

            Text(outcome.notes)
                .font(graphik(11.5))
                .foregroundStyle(Color.black.opacity(0.62))
        }
        .padding(12)
        .modifier(LiquidGlassTileModifier(tint: Color.cyan.opacity(0.06), shape: RoundedRectangle(cornerRadius: 14, style: .continuous), interactive: false))
    }

    // MARK: - Products 3D Showcase

    private func productsSection(outcome: ReactionOutcome) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Products")
                    .font(graphik(13.5, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.85))
                Spacer()
                Text("\(store.displayMode.title) • Drag to orbit 3D")
                    .font(graphik(11))
                    .foregroundStyle(Color.black.opacity(0.48))
            }

            if store.products.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "nosign")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.45))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("No Reaction")
                            .font(graphik(13.5, weight: .bold))
                            .foregroundStyle(Color.black.opacity(0.85))
                        Text(outcome.notes)
                            .font(graphik(11.5))
                            .foregroundStyle(Color.black.opacity(0.58))
                    }
                    Spacer()
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.03)))
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 230, maximum: 320), spacing: 10)], spacing: 10) {
                    ForEach(store.products) { entry in
                        Molecule3DCard(
                            species: entry.species,
                            coefficient: entry.coefficient,
                            store: entry.store,
                            accentColor: Color.green,
                            onRemove: nil,
                            onSendToBuilder: onOpenInBuilder.map { callback in
                                { callback(entry.store) }
                            }
                        )
                    }
                }
            }
        }
        .padding(12)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.02), shape: RoundedRectangle(cornerRadius: 16, style: .continuous), interactive: false))
    }
}

// MARK: - Draggable Species Row

private struct DraggableSpeciesRow: View {
    let species: ChemicalSpecies
    let onTap: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            formattedFormulaText(species.formula, size: 12, weight: .bold)
                .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                .frame(width: 78, alignment: .leading)

            VStack(alignment: .leading, spacing: 1) {
                Text(species.name)
                    .font(graphik(11.5, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.85))
                    .lineLimit(1)
                if !species.englishCommonSubtitle.isEmpty {
                    Text(species.englishCommonSubtitle)
                        .font(graphik(10.5))
                        .foregroundStyle(Color.black.opacity(0.52))
                        .lineLimit(1)
                }
            }

            Spacer()

            Image(systemName: "plus.circle")
                .font(.system(size: 13))
                .foregroundStyle(Color.black.opacity(0.35))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .modifier(LiquidGlassTileModifier(tint: Color.white.opacity(0.35), shape: RoundedRectangle(cornerRadius: 10, style: .continuous), interactive: true))
        .onTapGesture(perform: onTap)
        .draggable(species.id) {
            HStack(spacing: 6) {
                Image(systemName: "atom")
                Text("\(species.formula) (\(species.name))")
                    .font(graphik(12, weight: .bold))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.white))
            .overlay(Capsule().strokeBorder(Color.cyan, lineWidth: 1))
        }
    }
}

// MARK: - Interactive 3D Molecule Card (Reuses MoleculeScene3DView)

private struct Molecule3DCard: View {
    let species: ChemicalSpecies
    let coefficient: Int
    @ObservedObject var store: MoleculeBuilderStore
    let accentColor: Color
    let onRemove: (() -> Void)?
    let onSendToBuilder: (() -> Void)?

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                if coefficient > 1 {
                    Text("\(coefficient)×")
                        .font(graphik(11.5, weight: .bold).monospacedDigit())
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(accentColor.opacity(0.85)))
                }

                formattedFormulaText(species.formula, size: 13, weight: .bold)
                    .foregroundStyle(Color.black.opacity(0.88))

                Text(species.name)
                    .font(graphik(11))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .lineLimit(1)

                Spacer()

                if let onSendToBuilder {
                    Button(action: onSendToBuilder) {
                        Image(systemName: "arrow.up.forward.square")
                            .font(.system(size: 12))
                            .foregroundStyle(Color(red: 0.0, green: 0.42, blue: 0.68))
                    }
                    .buttonStyle(.plain)
                    .help("Open in Molecule Builder")
                }

                if let onRemove {
                    Button(action: onRemove) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.black.opacity(0.35))
                    }
                    .buttonStyle(.plain)
                    .help("Remove Reactant")
                }
            }

            MoleculeScene3DView(store: store)
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.black.opacity(0.08), lineWidth: 0.8))
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.black.opacity(0.08), lineWidth: 0.8))
    }
}
