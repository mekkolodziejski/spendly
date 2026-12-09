import SwiftUI
import SwiftData

@main
struct SpendlyApp: App {
    @State private var settings = SettingsStore()
    private let bootstrap = AppBootstrap()

    var body: some Scene {
        WindowGroup {
            Group {
                if let container = bootstrap.container {
                    RootView()
                        .environment(settings)
                        .modelContainer(container)
                        .task {
                            SampleDataService.seedIfNeeded(
                                context: container.mainContext,
                                currencyCode: settings.currencyCode
                            )
                        }
                } else {
                    LaunchFailureView(error: bootstrap.failureReason)
                }
            }
            .preferredColorScheme(settings.appearance.colorScheme)
        }
    }
}

/// Creates the persistent model container, capturing failures for graceful UI.
struct AppBootstrap {
    let container: ModelContainer?
    let failureReason: String?

    init() {
        do {
            container = try ModelContainerFactory.makeContainer()
            failureReason = nil
        } catch {
            container = nil
            failureReason = error.localizedDescription
        }
    }
}

struct LaunchFailureView: View {
    let error: String?

    var body: some View {
        ContentUnavailableView(
            "Storage Unavailable",
            systemImage: "externaldrive.badge.exclamationmark",
            description: Text(error ?? "Spendly could not open its local database.")
        )
    }
}