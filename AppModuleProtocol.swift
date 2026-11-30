import UIKit

// MARK: - ModuleContext
// Passed into every module when it's presented.
// Carries the originating URL (for deep links) and any extra metadata.
struct ModuleContext {
    let url: URL?                        // e.g. superapp://payments?amount=50
    let metadata: [String: Any]          // arbitrary key-value payload
}

// MARK: - AppModule
// The core protocol every mini-program must conform to.
// The host app depends ONLY on this protocol — never on concrete types.
// This is the Dependency Inversion Principle in action.
protocol AppModule: AnyObject {

    // Reverse-DNS identifier, e.g. "com.superapp.payments"
    // Used by the router to look up the correct module from a deep link.
    var moduleID: String { get }

    // Human-readable name shown in the home grid tile.
    var displayName: String { get }

    // Called ONCE at app launch so the module can register
    // its own services into the shared DI container.
    func register(in container: DIContainer)

    // Factory method: returns the root ViewController for this module.
    // The host app calls this and presents/pushes whatever comes back —
    // it doesn't care about the internals at all.
    func rootViewController(context: ModuleContext) -> UIViewController

    // Lifecycle hooks — mirror UIViewController so modules can
    // start/pause background work at the right time.
    func moduleWillAppear()
    func moduleDidDisappear()
}

// MARK: - Default implementations
// Lifecycle hooks are optional — modules that don't need them skip the boilerplate.
extension AppModule {
    func moduleWillAppear() {}
    func moduleDidDisappear() {}
}