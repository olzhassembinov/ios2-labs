import Foundation

// MARK: - DIContainer
// A lightweight service locator / dependency injection container.
// Modules register their dependencies here at startup; other modules resolve them.
// Using ObjectIdentifier as the key gives us type-safe lookup with zero reflection overhead.
final class DIContainer {

    // Shared instance — one container for the whole app.
    static let shared = DIContainer()
    private init() {}

    // The registry: maps a Swift type's identity → a factory closure.
    // The closure is stored as `Any` because we can't store typed generics in a plain dict.
    private var factories: [ObjectIdentifier: () -> Any] = [:]

    // MARK: Register
    // Store a factory that produces instances of type T.
    // The factory is a closure so construction is LAZY —
    // heavy objects (e.g. database clients) are only built when first needed.
    func register<T>(_ type: T.Type, factory: @escaping () -> T) {
        let key = ObjectIdentifier(type)  // unique token per Swift type
        factories[key] = factory
    }

    // MARK: Resolve
    // Retrieve an instance of T. Crashes with a clear message if not registered —
    // fail-fast beats a silent nil that causes a confusing crash later.
    func resolve<T>(_ type: T.Type) -> T {
        let key = ObjectIdentifier(type)
        guard let factory = factories[key] as? () -> T else {
            fatalError("DIContainer: \(T.self) has not been registered.")
        }
        return factory()  // each call produces a fresh instance (stateless services)
    }

    // MARK: Resolve as singleton
    // For services that must be shared (e.g. a single URLSession), cache the first result.
    private var singletons: [ObjectIdentifier: Any] = [:]

    func singleton<T>(_ type: T.Type, factory: @escaping () -> T) -> T {
        let key = ObjectIdentifier(type)
        if let existing = singletons[key] as? T {
            return existing   // return cached instance
        }
        let instance = factory()
        singletons[key] = instance
        return instance
    }
}

// MARK: - Usage example (in PaymentsModule.register)
// container.register(PaymentService.self) { StripePaymentService() }
// container.register(AuthService.self)    { JWTAuthService() }
//
// Later, inside PaymentViewController:
// let auth = DIContainer.shared.resolve(AuthService.self)