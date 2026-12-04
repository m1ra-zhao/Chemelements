import Combine
import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

final class PeriodicTableStore: ObservableObject {
    @Published var selectedElement: ChemicalElement?
    @Published var selectedMode: TableMode = .periodic
}

struct PeriodicTableView: View {
    @ObservedObject var store: PeriodicTableStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var modeNamespace

    private let columns = 18
    private let tileSpacing: CGFloat = 4

    private var tableSwitchAnimation: Animation {
        reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.28)
    }

    var body: some View {
        VStack(spacing: 0) {
            floatingChromeHeader

            GeometryReader { geometry in
                scrollContent(geometry: geometry)
            }
        }
        .sheet(item: $store.selectedElement) { element in
            ElementDetailSheet(element: element) {
                store.selectedElement = nil
            }
        }
    }

    private func selectMode(_ mode: TableMode) {
        guard store.selectedMode != mode else { return }
        withAnimation(tableSwitchAnimation) {
            store.selectedMode = mode
        }
    }

    private func scrollContent(geometry: GeometryProxy) -> some View {
        ScrollView([.horizontal, .vertical]) {
            VStack(alignment: .center, spacing: 14) {
                legendBar
                    .frame(minHeight: 30)

                tableGrid
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 20)
            .frame(
                minWidth: geometry.size.width,
                alignment: .center
            )
        }
    }

    private var ambientBackground: some View {
        Color.white
    }

    private var floatingChromeHeader: some View {
        VStack(spacing: 10) {
            headerBar
            modePickerBar
        }
        .padding(.top, 14)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity)
    }

    private var headerBar: some View {
        VStack(spacing: 4) {
            Text(store.selectedMode.title)
                .font(graphik(25, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.88))

            if let selected = store.selectedElement {
                Text("Selected: \(selected.atomicNumber) \(selected.name) (\(selected.symbol))")
                    .font(graphik(13, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.75))
            } else {
                Text(store.selectedMode.subtitle)
                    .font(graphik(12.5, weight: .regular))
                    .foregroundStyle(Color.black.opacity(0.55))
            }
        }
        .multilineTextAlignment(.center)
    }

    private var modePickerBar: some View {
        HStack(spacing: 2) {
            ForEach(Array(TableMode.allCases.enumerated()), id: \.element.id) { index, mode in
                let isActive = store.selectedMode == mode
                Button {
                    selectMode(mode)
                } label: {
                    Text(mode.shortTitle)
                        .font(graphik(12, weight: isActive ? .semibold : .medium))
                        .foregroundStyle(isActive ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.68))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background {
                            if isActive {
                                Capsule()
                                    .fill(Color.clear)
                                    .modifier(
                                        LiquidGlassScrollerPillModifier(
                                            tint: Color.cyan.opacity(0.18),
                                            id: "tableModeScroller",
                                            namespace: modeNamespace
                                        )
                                    )
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
            }
        }
        .padding(4)
        .background {
            Capsule().fill(Color.black.opacity(0.045))
        }
    }

    @ViewBuilder
    private var legendBar: some View {
        Group {
            switch store.selectedMode {
            case .periodic:
                categoryLegendBar
            case .electronegativity:
                electronegativityLegendBar
            case .meltingBoiling:
                tileKeyBar(items: [
                    ("Top", "Melting point / °C"),
                    ("Center", "Element symbol"),
                    ("Bottom", "Boiling point / °C"),
                    ("Note", "( ) = approximate")
                ])
            case .ionizationAffinityEN:
                tileKeyBar(items: [
                    ("Top-Left", "1st IE / kJ mol⁻¹"),
                    ("Top-Right", "EA / kJ mol⁻¹ (2nd EA)"),
                    ("Center", "Element symbol"),
                    ("Bottom", "Electronegativity")
                ])
            case .radii:
                tileKeyBar(items: [
                    ("Top", "Atomic (covalent) radius / 10⁻¹² m"),
                    ("Center", "Element symbol"),
                    ("Bottom", "Ionic radius / 10⁻¹² m (charge)")
                ])
            }
        }
        .id("legend-\(store.selectedMode.rawValue)")
        .transition(.opacity)
    }

    @ViewBuilder
    private var categoryLegendBar: some View {
        let pills = HStack(spacing: 8) {
            ForEach(ElementCategory.allCases) { category in
                HStack(spacing: 5) {
                    Circle()
                        .fill(category.color)
                        .frame(width: 9, height: 9)
                    Text(category.rawValue)
                        .font(graphik(11, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.82))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .modifier(LiquidGlassTileModifier(tint: category.color.opacity(0.08), shape: Capsule(), interactive: false))
            }
        }
        if #available(iOS 26.0, macOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                pills
            }
        } else {
            pills
        }
    }

    private var electronegativityLegendBar: some View {
        HStack(spacing: 12) {
            Text("Low (0.7)")
                .font(graphik(11, weight: .medium).monospacedDigit())
                .foregroundStyle(Color.black.opacity(0.75))

            LinearGradient(
                colors: [
                    electronegativityColor(0.7),
                    electronegativityColor(1.5),
                    electronegativityColor(2.4),
                    electronegativityColor(3.2),
                    electronegativityColor(4.0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 220, height: 10)
            .clipShape(Capsule())
            .overlay {
                Capsule().strokeBorder(Color.black.opacity(0.15), lineWidth: 0.6)
            }

            Text("High (4.0)")
                .font(graphik(11, weight: .medium).monospacedDigit())
                .foregroundStyle(Color.black.opacity(0.75))

            Divider()
                .frame(height: 14)

            HStack(spacing: 5) {
                Circle()
                    .fill(Color.gray.opacity(0.4))
                    .frame(width: 9, height: 9)
                Text("No value")
                    .font(graphik(11, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.65))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.03), shape: Capsule(), interactive: false))
    }

    private func tileKeyBar(items: [(String, String)]) -> some View {
        HStack(spacing: 14) {
            ForEach(items, id: \.0) { label, desc in
                HStack(spacing: 5) {
                    Text(label + ":")
                        .font(graphik(11, weight: .semibold))
                        .foregroundStyle(Color(red: 0.0, green: 0.45, blue: 0.72))
                    Text(desc)
                        .font(graphik(11, weight: .regular))
                        .foregroundStyle(Color.black.opacity(0.78))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.03), shape: Capsule(), interactive: false))
    }

    @ViewBuilder
    private var tableGrid: some View {
        let grid = VStack(alignment: .center, spacing: tileSpacing) {
            // Main periods 1–7
            ForEach(1...7, id: \.self) { row in
                HStack(spacing: tileSpacing) {
                    ForEach(1...columns, id: \.self) { col in
                        cellView(row: row, column: col)
                    }
                }
            }

            Spacer().frame(height: 10)

            // Lanthanides (row 9) & Actinides (row 10)
            ForEach([9, 10], id: \.self) { row in
                HStack(spacing: tileSpacing) {
                    ForEach(1...columns, id: \.self) { col in
                        cellView(row: row, column: col)
                    }
                }
            }
        }

        if #available(iOS 26.0, macOS 26.0, *) {
            // spacing: 0 batches glass tiles cleanly without expensive per-frame inter-tile merge checks
            GlassEffectContainer(spacing: 0) {
                grid
            }
            .overlay(alignment: .top) {
                tableKeyBox
                    .offset(x: -62, y: 4)
            }
        } else {
            grid
                .overlay(alignment: .top) {
                    tableKeyBox
                        .offset(x: -62, y: 4)
                }
        }
    }

    private var tableKeyBox: some View {
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        return VStack(spacing: 2) {
            switch store.selectedMode {
            case .periodic:
                Text("Atomic number")
                    .font(graphik(10.5, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.72))
                Spacer(minLength: 2)
                Text("Element")
                    .font(graphik(16, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.90))
                Spacer(minLength: 2)
                Text("Relative atomic mass")
                    .font(graphik(10, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.65))
                    .multilineTextAlignment(.center)

            case .electronegativity:
                HStack {
                    Text("Atomic number")
                        .font(graphik(9.5, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.65))
                    Spacer()
                }
                Spacer(minLength: 1)
                Text("Element")
                    .font(graphik(15.5, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.90))
                Text("Name")
                    .font(graphik(9.5, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.65))
                Spacer(minLength: 1)
                Text("Electronegativity")
                    .font(graphik(10.5, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.85))

            case .meltingBoiling:
                Text("Melting point / °C")
                    .font(graphik(10.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.45, blue: 0.72))
                Spacer(minLength: 2)
                Text("Element")
                    .font(graphik(16, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.90))
                Spacer(minLength: 2)
                Text("Boiling point / °C")
                    .font(graphik(10.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.78, green: 0.36, blue: 0.05))

            case .ionizationAffinityEN:
                HStack(alignment: .top, spacing: 4) {
                    Text("1st IE /\nkJ mol⁻¹")
                        .font(graphik(8.5, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.78))
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 2)
                    Text("EA / kJ mol⁻¹\n(2nd EA)")
                        .font(graphik(8.5, weight: .medium))
                        .foregroundStyle(Color(red: 0.06, green: 0.50, blue: 0.34))
                        .multilineTextAlignment(.trailing)
                }
                Spacer(minLength: 1)
                Text("Element")
                    .font(graphik(15.5, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.90))
                Spacer(minLength: 1)
                Text("Electronegativity")
                    .font(graphik(10, weight: .semibold))
                    .foregroundStyle(Color(red: 0.68, green: 0.44, blue: 0.0))

            case .radii:
                Text("Atomic radius / 10⁻¹² m")
                    .font(graphik(9.5, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.78))
                    .multilineTextAlignment(.center)
                Spacer(minLength: 1)
                Text("Element")
                    .font(graphik(15.5, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.90))
                Spacer(minLength: 1)
                Text("Ionic radius /\n10⁻¹² m (charge)")
                    .font(graphik(9.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.0, green: 0.45, blue: 0.72))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(width: 174, height: 108)
        .modifier(LiquidGlassTileModifier(tint: Color.black.opacity(0.03), shape: shape, interactive: false))
    }

    @ViewBuilder
    private func cellView(row: Int, column: Int) -> some View {
        if let element = ElementData.element(atRow: row, column: column) {
            ElementTileView(
                element: element,
                mode: store.selectedMode,
                isSelected: store.selectedElement?.id == element.id,
                reduceMotion: reduceMotion
            ) {
                store.selectedElement = element
            }
        } else if row == 6 && column == 3 {
            seriesMarkerTile(range: "57–71", label: "Lanthanides", color: ElementCategory.lanthanide.color)
        } else if row == 7 && column == 3 {
            seriesMarkerTile(range: "89–103", label: "Actinides", color: ElementCategory.actinide.color)
        } else if row == 9 && column == 3 {
            seriesLabelCell(text: "57–71")
        } else if row == 10 && column == 3 {
            seriesLabelCell(text: "89–103")
        } else {
            Color.clear
                .frame(width: ElementTileView.width, height: ElementTileView.height)
        }
    }

    private func seriesMarkerTile(range: String, label: String, color: Color) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return VStack(spacing: 2) {
            Text(range)
                .font(graphik(10, weight: .semibold).monospacedDigit())
            Text(label)
                .font(graphik(8.5, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .foregroundStyle(color.opacity(0.95))
        .frame(width: ElementTileView.width, height: ElementTileView.height)
        .modifier(LiquidGlassTileModifier(tint: color.opacity(0.06), shape: shape, interactive: false))
    }

    private func seriesLabelCell(text: String) -> some View {
        Text(text)
            .font(graphik(10, weight: .semibold).monospacedDigit())
            .foregroundStyle(Color.black.opacity(0.5))
            .frame(width: ElementTileView.width, height: ElementTileView.height, alignment: .trailing)
            .padding(.trailing, 2)
    }
}

private func electronegativityColor(_ value: Double) -> Color {
    // Map Pauling scale 0.7...4.0 from cool blue -> teal -> amber -> coral-red
    let t = min(max((value - 0.7) / (4.0 - 0.7), 0.0), 1.0)
    let hue = 0.58 * (1.0 - t)
    return Color(hue: hue, saturation: 0.72, brightness: 0.90)
}

final class TileHoverModel: ObservableObject {
    @Published var isHovered = false
}

struct ElementTileView: View {
    static let width: CGFloat = 58
    static let height: CGFloat = 58

    let element: ChemicalElement
    let mode: TableMode
    let isSelected: Bool
    let reduceMotion: Bool
    let onSelect: () -> Void

    @StateObject private var hover = TileHoverModel()
    private let tileShape = RoundedRectangle(cornerRadius: 9, style: .continuous)

    var body: some View {
        let baseOpacity: Double = hasDataForCurrentMode
            ? (isSelected ? 0.28 : (hover.isHovered ? 0.18 : 0.10))
            : (hover.isHovered ? 0.08 : 0.03)

        Button(action: onSelect) {
            tileContent
                .padding(.horizontal, 3)
                .padding(.vertical, 3)
                .frame(width: Self.width, height: Self.height)
                .modifier(
                    LiquidGlassTileModifier(
                        tint: tileTintColor.opacity(baseOpacity),
                        shape: tileShape,
                        interactive: false
                    )
                )
                .background {
                    Color.white.opacity(0.001)
                }
                .contentShape(tileShape)
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: hover.isHovered)
        .onHover { hovering in
            hover.isHovered = hovering
        }
        .accessibilityLabel("\(element.atomicNumber), \(element.name), \(element.symbol)")
    }

    private var tileTintColor: Color {
        switch mode {
        case .periodic:
            return element.category.color
        case .electronegativity:
            if let en = element.properties?.electronegativity {
                return electronegativityColor(en)
            }
            return Color.gray
        case .meltingBoiling:
            let hasData = element.properties?.meltingPoint != nil || element.properties?.boilingPoint != nil
            return hasData ? element.category.color : Color.gray
        case .ionizationAffinityEN:
            let p = element.properties
            let hasData = p?.firstIonizationEnergy != nil || p?.electronAffinity != nil || p?.electronegativity != nil
            return hasData ? element.category.color : Color.gray
        case .radii:
            let p = element.properties
            let hasData = p?.atomicRadius != nil || !(p?.ionicRadii.isEmpty ?? true)
            return hasData ? element.category.color : Color.gray
        }
    }

    private var hasDataForCurrentMode: Bool {
        guard mode != .periodic else { return true }
        guard let p = element.properties else { return false }
        switch mode {
        case .periodic:
            return true
        case .electronegativity:
            return p.electronegativity != nil
        case .meltingBoiling:
            return p.meltingPoint != nil || p.boilingPoint != nil
        case .ionizationAffinityEN:
            return p.firstIonizationEnergy != nil || p.electronAffinity != nil || p.electronegativity != nil
        case .radii:
            return p.atomicRadius != nil || !p.ionicRadii.isEmpty
        }
    }

    // Pre-computed display slots so SwiftUI updates text in-place without tearing down 118 subtrees on tab switch
    private var topLeftText: String {
        switch mode {
        case .periodic, .electronegativity:
            return "\(element.atomicNumber)"
        case .meltingBoiling:
            return ""
        case .ionizationAffinityEN:
            return element.properties?.firstIonizationEnergy.map { "\($0)" } ?? ""
        case .radii:
            return ""
        }
    }

    private var topCenterText: String {
        switch mode {
        case .meltingBoiling:
            return element.properties?.meltingPoint ?? "—"
        case .radii:
            return element.properties?.atomicRadius.map { "\($0)" } ?? "—"
        default:
            return ""
        }
    }

    private var topRightText: String {
        guard mode == .ionizationAffinityEN else { return "" }
        return element.properties?.electronAffinity ?? ""
    }

    private var topRightSubText: String {
        guard mode == .ionizationAffinityEN else { return "" }
        return element.properties?.secondElectronAffinity ?? ""
    }

    private var middleSubText: String {
        switch mode {
        case .periodic, .electronegativity:
            return element.name
        default:
            return ""
        }
    }

    private var bottomLine1: String {
        let p = element.properties
        switch mode {
        case .periodic:
            return element.formattedMass
        case .electronegativity:
            return p?.electronegativity.map { String(format: "%.1f", $0) } ?? "—"
        case .meltingBoiling:
            return p?.boilingPoint ?? "—"
        case .ionizationAffinityEN:
            return p?.electronegativity.map { String(format: "%.1f", $0) } ?? " "
        case .radii:
            return p?.ionicRadii.first ?? " "
        }
    }

    private var bottomLine2: String {
        guard mode == .radii, let radii = element.properties?.ionicRadii, radii.count > 1 else {
            return ""
        }
        return radii[1]
    }

    private var tileContent: some View {
        VStack(spacing: 0) {
            ZStack {
                HStack(spacing: 2) {
                    Text(topLeftText)
                        .font(graphik(mode == .ionizationAffinityEN ? 7.5 : 8.5, weight: mode == .ionizationAffinityEN ? .medium : .semibold).monospacedDigit())
                        .foregroundStyle(Color.black.opacity(mode == .ionizationAffinityEN ? 0.78 : 0.60))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Spacer(minLength: 1)
                    Text(topRightText)
                        .font(graphik(7.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(Color(red: 0.06, green: 0.50, blue: 0.34))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }

                if !topCenterText.isEmpty {
                    Text(topCenterText)
                        .font(graphik(8, weight: mode == .radii ? .semibold : .medium).monospacedDigit())
                        .foregroundStyle(
                            mode == .meltingBoiling
                            ? (element.properties?.meltingPoint != nil ? Color(red: 0.0, green: 0.45, blue: 0.72) : Color.black.opacity(0.24))
                            : (element.properties?.atomicRadius != nil ? Color.black.opacity(0.78) : Color.black.opacity(0.24))
                        )
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }

            if !topRightSubText.isEmpty {
                HStack {
                    Spacer()
                    Text(topRightSubText)
                        .font(graphik(6.5, weight: .regular).monospacedDigit())
                        .foregroundStyle(Color(red: 0.06, green: 0.50, blue: 0.34).opacity(0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
            }

            Spacer(minLength: 0)

            Text(element.symbol)
                .font(graphik(mode == .periodic || mode == .electronegativity ? 16.5 : 15, weight: .bold))
                .foregroundStyle(hasDataForCurrentMode ? Color.black.opacity(0.88) : Color.black.opacity(0.35))
                .lineLimit(1)

            if !middleSubText.isEmpty {
                Text(middleSubText)
                    .font(graphik(7.5, weight: .medium))
                    .foregroundStyle(Color.black.opacity(hasDataForCurrentMode ? 0.72 : 0.30))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }

            Spacer(minLength: 0)

            Text(bottomLine1)
                .font(graphik(mode == .electronegativity ? 10.5 : (mode == .radii ? 7 : 8), weight: mode == .electronegativity ? .bold : .semibold).monospacedDigit())
                .foregroundStyle(bottomLine1Color)
                .lineLimit(1)
                .minimumScaleFactor(0.65)

            if !bottomLine2.isEmpty {
                Text(bottomLine2)
                    .font(graphik(7, weight: .medium).monospacedDigit())
                    .foregroundStyle(Color(red: 0.0, green: 0.45, blue: 0.72))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
        }
    }

    private var bottomLine1Color: Color {
        switch mode {
        case .periodic:
            return Color.black.opacity(0.55)
        case .electronegativity:
            return element.properties?.electronegativity != nil ? Color.black.opacity(0.88) : Color.black.opacity(0.28)
        case .meltingBoiling:
            return element.properties?.boilingPoint != nil ? Color(red: 0.78, green: 0.36, blue: 0.05) : Color.black.opacity(0.24)
        case .ionizationAffinityEN:
            return Color(red: 0.68, green: 0.44, blue: 0.0)
        case .radii:
            return Color(red: 0.0, green: 0.45, blue: 0.72)
        }
    }
}

struct ElementGlassButtonStyle<S: Shape>: ButtonStyle {
    let tint: Color
    let shape: S
    let width: CGFloat
    let height: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 4)
            .padding(.vertical, 4)
            .frame(width: width, height: height)
            .modifier(
                LiquidGlassTileModifier(
                    tint: configuration.isPressed ? tint.opacity(1.8) : tint,
                    shape: shape,
                    interactive: false
                )
            )
            .contentShape(shape)
    }
}

struct LiquidGlassTileModifier<S: Shape>: ViewModifier {
    let tint: Color
    let shape: S
    let interactive: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .glassEffect(
                    interactive ? .regular.tint(tint).interactive() : .regular.tint(tint),
                    in: shape
                )
        } else {
            content
                .background {
                    shape.fill(.ultraThinMaterial)
                }
                .background {
                    shape.fill(tint)
                }
        }
    }
}

struct LiquidGlassScrollerPillModifier: ViewModifier {
    let tint: Color
    let id: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .glassEffect(.clear.tint(tint).interactive(), in: Capsule())
                .matchedGeometryEffect(id: id, in: namespace)
        } else {
            content
                .background {
                    Capsule().fill(tint)
                }
                .matchedGeometryEffect(id: id, in: namespace)
        }
    }
}

struct LiquidGlassModeButtonModifier: ViewModifier {
    let isActive: Bool
    let tint: Color

    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .glassEffect(
                    isActive ? .clear.tint(tint).interactive() : .clear.interactive(),
                    in: Capsule()
                )
        } else {
            content
                .background {
                    if isActive {
                        Capsule().fill(tint)
                    }
                }
        }
    }
}

struct LiquidGlassSelectionLensModifier: ViewModifier {
    let tint: Color
    let id: String
    let namespace: Namespace.ID
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .glassEffect(.regular.tint(tint).interactive(), in: Capsule())
                .glassEffectID(id, in: namespace)
                .glassEffectTransition(reduceMotion ? .materialize : .matchedGeometry)
        } else {
            content
                .background {
                    Capsule().fill(tint)
                }
                .matchedGeometryEffect(id: id, in: namespace)
        }
    }
}

struct TopScrollEdgeEffectModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            content
        }
    }
}

struct GlassProminentButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .buttonStyle(.glassProminent)
        } else {
            content
                .buttonStyle(.borderedProminent)
        }
    }
}

struct ElementDetailSheet: View {
    let element: ChemicalElement
    let onClose: () -> Void

    var body: some View {
        let p = element.properties

        VStack(spacing: 16) {
            HStack {
                Text("#\(element.atomicNumber)")
                    .font(graphik(14, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                Text(element.category.rawValue)
                    .font(graphik(11, weight: .medium))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(element.category.color.opacity(0.22))
                    .clipShape(Capsule())
            }

            VStack(spacing: 4) {
                Text(element.symbol)
                    .font(graphik(48, weight: .bold))
                    .foregroundStyle(element.category.color)

                Text(element.name)
                    .font(graphik(22, weight: .semibold))

                Text("Relative Atomic Mass: \(element.formattedMass)")
                    .font(graphik(13, weight: .regular).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Divider()

            VStack(spacing: 8) {
                propertyRow("Melting Point (101.325 kPa)", value: p?.meltingPoint.map { "\($0) °C" } ?? "—")
                propertyRow("Boiling Point (101.325 kPa)", value: p?.boilingPoint.map { "\($0) °C" } ?? "—")
                propertyRow("First Ionization Energy", value: p?.firstIonizationEnergy.map { "\($0) kJ mol⁻¹" } ?? "—")
                propertyRow("Electron Affinity", value: formattedEA(p))
                propertyRow("Electronegativity", value: p?.electronegativity.map { String(format: "%.1f", $0) } ?? "—")
                propertyRow("Atomic (Covalent) Radius", value: p?.atomicRadius.map { "\($0) × 10⁻¹² m" } ?? "—")
                propertyRow("Ionic Radii", value: p?.ionicRadii.isEmpty == false ? p!.ionicRadii.map { "\($0) × 10⁻¹² m" }.joined(separator: ", ") : "—")
            }

            Button("Close") {
                onClose()
            }
            .font(graphik(13, weight: .medium))
            .modifier(GlassProminentButtonModifier())
            .keyboardShortcut(.cancelAction)
            .padding(.top, 4)
        }
        .padding(24)
        .frame(width: 380)
    }

    private func formattedEA(_ p: ElementProperties?) -> String {
        guard let ea = p?.electronAffinity else { return "—" }
        if let ea2 = p?.secondElectronAffinity {
            return "\(ea) kJ mol⁻¹ (2nd: \(ea2))"
        }
        return "\(ea) kJ mol⁻¹"
    }

    private func propertyRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(graphik(12, weight: .medium))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(graphik(12.5, weight: .semibold).monospacedDigit())
                .multilineTextAlignment(.trailing)
        }
    }
}
