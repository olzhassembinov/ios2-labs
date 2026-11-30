import UIKit

// MARK: - AppDelegate
// The bootstrapper: register all modules before the first screen appears.
// This is the only place in the entire app that imports concrete module types.
// Every other file works through protocols.
@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        // Register modules in priority order.
        // The router stores them and each one registers its DI services.
        let router = ModuleRouter.shared
        router.register(PaymentsModule())
        // router.register(ChatModule())
        // router.register(MapsModule())
        // router.register(CommerceModule())

        return true
    }
}

// MARK: - SceneDelegate
// Handles universal links and superapp:// deep links from other apps or push notifications.
class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    func scene(
        _ scene: UIScene,
        openURLContexts URLContexts: Set<UIOpenURLContext>
    ) {
        // Hand every incoming URL to the router.
        // Example: superapp://payments?amount=99
        // The router resolves the module and navigates — SceneDelegate doesn't care which module.
        for context in URLContexts {
            ModuleRouter.shared.open(url: context.url)
        }
    }
}