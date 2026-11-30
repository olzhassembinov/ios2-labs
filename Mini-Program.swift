import UIKit

// MARK: - PaymentsModule
// A self-contained mini-program for the payments feature.
// This class is the ONLY public surface of the entire payments feature.
// The host app (and all other modules) see nothing else.
final class PaymentsModule: AppModule {

    // Reverse-DNS id — must match the deep link host used in URLs.
    // superapp://payments → host "payments" → suffix-matched to this id.
    let moduleID = "com.superapp.payments"
    let displayName = "Payments"

    // MARK: - DI Registration
    // Called once at startup. Wire up everything this module needs.
    // By registering behind protocols, tests can inject mocks without touching production code.
    func register(in container: DIContainer) {
        // Register the real Stripe-backed payment service.
        // In unit tests, swap this for MockPaymentService.
        container.register(PaymentServiceProtocol.self) {
            StripePaymentService(apiKey: "pk_live_...")
        }

        // The payments module also needs network access — resolve the shared client.
        // It was registered by the host app at startup, so it's already in the container.
        // No need to re-register; just resolve when needed.
    }

    // MARK: - Root ViewController factory
    // The host app calls this and knows nothing about PaymentViewController.
    // Dependency injection happens here: we pull services from the container
    // and hand them to the ViewModel, keeping the VC free of container knowledge.
    func rootViewController(context: ModuleContext) -> UIViewController {

        // Parse a pre-filled amount from the deep link, e.g. ?amount=50
        let amount = (context.metadata["amount"] as? String).flatMap(Double.init)

        // Resolve the payment service from the shared container.
        let service = DIContainer.shared.resolve(PaymentServiceProtocol.self)

        // Build the ViewModel with injected dependencies.
        let viewModel = PaymentViewModel(service: service, prefilledAmount: amount)

        // Return the root VC — wrapped in a nav controller so the module
        // can push its own internal screens (confirmation, receipt, etc.)
        // without involving the host navigation stack.
        return UINavigationController(
            rootViewController: PaymentViewController(viewModel: viewModel)
        )
    }

    // MARK: - Lifecycle
    func moduleWillAppear() {
        // Prefetch the user's wallet balance so the UI shows it immediately.
        let service = DIContainer.shared.resolve(PaymentServiceProtocol.self)
        service.prefetchBalance()
    }

    func moduleDidDisappear() {
        // Security: clear any card numbers or CVVs held in memory.
        // This runs even if the user swipes the app to the background mid-payment.
        let service = DIContainer.shared.resolve(PaymentServiceProtocol.self)
        service.clearSensitiveData()
    }
}

// MARK: - Service protocol (defined in shared framework, not in this module)
// PaymentsModule depends on this protocol, NOT on StripePaymentService directly.
// This is what makes the module unit-testable and swappable.
protocol PaymentServiceProtocol {
    func prefetchBalance()
    func clearSensitiveData()
    func charge(amount: Double, currency: String) async throws -> PaymentResult
}

struct PaymentResult {
    let transactionID: String
    let status: String
}