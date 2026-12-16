import SwiftUI
import Capacitor

@main
struct CapacitorApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            // Oben bleibt die Statusleiste (Uhr, Akku) frei und bekommt die Jet-Farbe,
            // unten darf die Seite bis zum Rand gehen.
            CapacitorView()
                .ignoresSafeArea(edges: .bottom)
                .background(Color(red: 0.94, green: 0.72, blue: 0.23).ignoresSafeArea())
                .onOpenURL { url in
                    SceneDelegateProxy.shared.handle(openURL: url)
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    SceneDelegateProxy.shared.handle(userActivity: activity)
                }
        }
    }
}
