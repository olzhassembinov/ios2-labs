import UIKit

// MARK: - ModuleRouter
// Singleton that owns the module registry and handles all navigation.
// Nothing outside this class decides "which VC to show" — that logic lives here alone.
final class ModuleRouter {

    static let shared = ModuleRouter()
    private init() {}

    // The registry: moduleID string → module instance.
    // Dictionary gives O(1) lookup when routing a deep link.
    private var registry: [String: any AppModule] = [:]

    // Weak reference to the app's root navigation controller.
    // Weak to avoid a retain cycle — the router doesn't own the window hierarchy.
    weak var navigationController: UINavigationController?

    // MARK: - Register a module
    // Called once per module at app startup (in AppDelegate or a bootstrapper).
    func register(_ module: any AppModule) {
        // Add to registry so deep links can find it later.
        registry[module.moduleID] = module
        // Let the module wire up its own services.
        module.register(in: DIContainer.shared)
    }

    // MARK: - Navigate by moduleID
    // Used by the home grid when the user taps a tile.
    func open(moduleID: String, context: ModuleContext = ModuleContext(url: nil, metadata: [:])) {
        guard let module = registry[moduleID] else {
            print("ModuleRouter: unknown moduleID '\(moduleID)'")
            return
        }
        module.moduleWillAppear()
        let vc = module.rootViewController(context: context)
        navigationController?.pushViewController(vc, animated: true)
    }

    // MARK: - Handle deep links / universal links
    // Called from SceneDelegate.scene(_:openURLContexts:)
    // Example URL: superapp://payments?amount=99&currency=USD
    @discardableResult
    func open(url: URL) -> Bool {
        // The URL host maps directly to a moduleID.
        // superapp://payments  →  host = "payments"
        // We look up "com.superapp.payments" by scanning for a suffix match,
        // or use a dedicated URL-to-moduleID mapping dictionary.
        guard let host = url.host,
              let module = registry.values.first(where: { $0.moduleID.hasSuffix(host) }) else {
            return false  // URL not handled — return false so the system tries other handlers
        }

        // Parse query parameters into the context metadata dict.
        var metadata: [String: Any] = [:]
        if let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems {
            items.forEach { metadata[$0.name] = $0.value }
        }

        let context = ModuleContext(url: url, metadata: metadata)
        open(moduleID: module.moduleID, context: context)
        return true
    }

    // Convenience: all registered modules (used by the home grid to build tiles).
    var allModules: [any AppModule] {
        Array(registry.values)
    }
}