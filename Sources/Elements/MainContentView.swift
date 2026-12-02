import Combine
import SwiftUI

private func graphik(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    Font.custom("Graphik", size: size).weight(weight)
}

final class AppNavigationStore: ObservableObject {
    @Published var activeSection: AppSection = .dataTables
}

struct MainContentView: View {
    @ObservedObject var navStore: AppNavigationStore
    @ObservedObject var tableStore: PeriodicTableStore
    @ObservedObject var moleculeStore: MoleculeBuilderStore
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
                case .moleculeBuilder:
                    MoleculeBuilderView(store: moleculeStore)
                }
            }
        }
        .preferredColorScheme(.light)
        .frame(minWidth: 1180, minHeight: 760)
    }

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
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
    }
}
