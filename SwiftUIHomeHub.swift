import SwiftUI
import UIKit

// MARK: - SuperappHomeView
// The main home screen of the superapp shell.
// Renders a grid of mini-program tiles entirely from the router's registry —
// so adding a new module at startup automatically adds it to the grid.
struct SuperappHomeView: View {

    // The router is an ObservableObject so adding/removing modules
    // at runtime (e.g. via feature flags) automatically refreshes the grid.
    @StateObject private var router = ModuleRouter.shared

    // Track which module is currently being presented as a sheet.
    @State private var activeModuleID: String? = nil

    // 3-column adaptive grid — scales across iPhone and iPad screen sizes.
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 16), count: 3)

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    // LazyVGrid only renders tiles that are on screen —
                    // critical for performance when you have 20+ modules.
                    ForEach(router.allModules, id: \.moduleID) { module in
                        ModuleTileView(module: module)
                            .onTapGesture {
                                // Store the tapped moduleID; the .sheet modifier picks it up.
                                activeModuleID = module.moduleID
                            }
                    }
                }
                .padding(16)
            }
            .navigationTitle("SuperApp")
            // Present the selected mini-program as a full-screen modal sheet.
            // Using .sheet(item:) means SwiftUI automatically handles dismissal.
            .sheet(item: $activeModuleID) { moduleID in
                // UIViewControllerRepresentable bridges the module's UIKit VC
                // into the SwiftUI view hierarchy.
                ModuleSheetView(moduleID: moduleID)
                    .ignoresSafeArea()
            }
        }
    }
}

// MARK: - ModuleTileView
// A single tile in the home grid. Knows nothing about the module's internals —
// it only uses the displayName from the AppModule protocol.
struct ModuleTileView: View {
    let module: any AppModule

    var body: some View {
        VStack(spacing: 8) {
            // In a real app, each module exposes an `iconName` property
            // and you'd load an asset. Using systemImage here for simplicity.
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 32))
                .foregroundStyle(.blue)
                .frame(width: 60, height: 60)
                .background(Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))

            Text(module.displayName)
                .font(.caption)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - ModuleSheetView
// Bridges a UIKit-based module ViewController into SwiftUI.
// UIViewControllerRepresentable is the standard iOS pattern for this —
// SwiftUI calls makeUIViewController once, then updateUIViewController on state changes.
struct ModuleSheetView: UIViewControllerRepresentable {
    let moduleID: String

    func makeUIViewController(context: Context) -> UIViewController {
        // Ask the router to produce the VC — same path as deep link navigation.
        let ctx = ModuleContext(url: nil, metadata: [:])
        ModuleRouter.shared.open(moduleID: moduleID, context: ctx)

        // In practice the router would return the VC rather than push it.
        // This simplified version returns a placeholder.
        return UIViewController()
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        // Called when SwiftUI state changes — nothing to update here.
    }
}

// MARK: - Make String Identifiable so .sheet(item:) works
// SwiftUI's sheet(item:) requires the item to be Identifiable.
// Extending String is the simplest approach for moduleID.
extension String: @retroactive Identifiable {
    public var id: String { self }
}