import Combine
import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.system(size: size, weight: weight)
}

final class AppNavigationStore: ObservableObject {
    @Published var activeSection: AppSection = .dataTables
}

struct MainContentView: View {
    @ObservedObject var navStore: AppNavigationStore
    @ObservedObject var tableStore: PeriodicTableStore
    @ObservedObject var formulasConstantsStore: FormulasConstantsStore
    @ObservedObject var atomicStructureStore: AtomicStructureStore
    @ObservedObject var moleculeStore: MoleculeBuilderStore
    @ObservedObject var reactionStore: ReactionStore
    @ObservedObject var spectrumStore: SpectrumStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var sectionNamespace

    var body: some View {
        ZStack {
            Color.white
                .ignoresSafeArea()

            VStack(spacing: 0) {
                sectionSwitcherBar

                switch navStore.activeSection {
                case .dataTables:
                    PeriodicTableView(store: tableStore)
                case .formulasConstants:
                    FormulasConstantsView(store: formulasConstantsStore)
                case .calculators:
                    CalculatorsView()
                case .moleculeBuilder:
                    MoleculeBuilderView(store: moleculeStore, atomicStore: atomicStructureStore)
                case .reactions:
                    ReactionsView(
                        store: reactionStore,
                        moleculeStore: moleculeStore,
                        onOpenInBuilder: { sourceStore in
                            loadIntoMoleculeBuilder(from: sourceStore)
                        }
                    )
                case .spectrum:
                    SpectrumView(store: spectrumStore)
                }
            }
        }
        .preferredColorScheme(.light)
        .frame(minWidth: 1180, minHeight: 760)
    }

    private func loadIntoMoleculeBuilder(from source: MoleculeBuilderStore) {
        moleculeStore.clear()
        let srcCx = max(source.canvasSize.width * 0.5, 260)
        let srcCy = max(source.canvasSize.height * 0.5, 220)
        let dstCx = max(moleculeStore.canvasSize.width * 0.5, 260)
        let dstCy = max(moleculeStore.canvasSize.height * 0.5, 220)
        var idMap: [UUID: UUID] = [:]
        for atom in source.atoms {
            let newAtom = MoleculeAtom(
                atomicNumber: atom.atomicNumber,
                position: CGPoint(x: dstCx + (atom.position.x - srcCx), y: dstCy + (atom.position.y - srcCy)),
                z: atom.z
            )
            idMap[atom.id] = newAtom.id
            moleculeStore.atoms.append(newAtom)
        }
        for bond in source.bonds {
            if let u = idMap[bond.fromAtomID], let v = idMap[bond.toAtomID] {
                moleculeStore.bonds.append(MoleculeBond(fromAtomID: u, toAtomID: v, order: bond.order))
            }
        }
        moleculeStore.displayMode = reactionStore.displayMode
        moleculeStore.cameraResetCounter += 1
        navStore.activeSection = .moleculeBuilder
    }

    private let feedbackURL = "https://v.wjx.cn/vm/PpDDBSx.aspx#"

    private var sectionSwitcherBar: some View {
        HStack {
            Spacer()
            HStack(spacing: 2) {
                ForEach(AppSection.allCases) { section in
                    let isActive = navStore.activeSection == section
                    Button {
                        withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .smooth(duration: 0.24)) {
                            navStore.activeSection = section
                        }
                    } label: {
                        Label(section.title, systemImage: section.systemImage)
                            .font(graphik(12.5, weight: isActive ? .semibold : .medium))
                            .foregroundStyle(isActive ? Color(red: 0.0, green: 0.42, blue: 0.68) : Color.black.opacity(0.68))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background {
                                if isActive {
                                    Capsule()
                                        .fill(Color.clear)
                                        .modifier(
                                            LiquidGlassScrollerPillModifier(
                                                tint: Color.cyan.opacity(0.20),
                                                id: "sectionScroller",
                                                namespace: sectionNamespace
                                            )
                                        )
                                }
                            }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background {
                Capsule().fill(Color.black.opacity(0.045))
            }
            Spacer()
            if let url = URL(string: feedbackURL) {
                Link(destination: url) {
                    Label("Feedback", systemImage: "bubble.left")
                        .font(graphik(12.5, weight: .semibold))
                        .foregroundStyle(Color(red: 0, green: 0.42, blue: 0.68))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.cyan.opacity(0.10)))
                }
                .buttonStyle(.plain)
                .help("Open the feedback survey on Wenjuanxing")
                .padding(.trailing, 16)
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
    }
}

#if canImport(PreviewsMacros)
#Preview {
    MainContentView(
        navStore: AppNavigationStore(),
        tableStore: PeriodicTableStore(),
        formulasConstantsStore: FormulasConstantsStore(),
        atomicStructureStore: AtomicStructureStore(),
        moleculeStore: MoleculeBuilderStore(),
        reactionStore: ReactionStore(),
        spectrumStore: SpectrumStore()
    )
}
#endif
