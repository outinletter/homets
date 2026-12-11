import SwiftUI
import UserNotifications
import CoreText
import AppIntents
import Observation

enum AppRoute: String, AppEnum {
    case workout, history, stats, settings
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "화면"
    static let caseDisplayRepresentations: [AppRoute: DisplayRepresentation] = [.workout: "오늘의 운동", .history: "기록", .stats: "통계", .settings: "설정"]
}

@MainActor @Observable
final class AppRouter {
    static let shared = AppRouter()
    var route: AppRoute?
}

struct OpenWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "오늘의 운동 열기"
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult { AppRouter.shared.route = .workout; return .result() }
}
struct OpenHistoryIntent: AppIntent {
    static let title: LocalizedStringResource = "운동 기록 보기"
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult { AppRouter.shared.route = .history; return .result() }
}
struct OpenStatsIntent: AppIntent {
    static let title: LocalizedStringResource = "운동 통계 보기"
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult { AppRouter.shared.route = .stats; return .result() }
}

struct HometsShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenWorkoutIntent(), phrases: ["\(.applicationName) 운동 시작", "Start workout in \(.applicationName)"], shortTitle: "오늘의 운동", systemImageName: "dumbbell")
        AppShortcut(intent: OpenHistoryIntent(), phrases: ["\(.applicationName) 기록 보기", "Show \(.applicationName) history"], shortTitle: "기록", systemImageName: "calendar")
        AppShortcut(intent: OpenStatsIntent(), phrases: ["\(.applicationName) 통계 보기", "Show \(.applicationName) stats"], shortTitle: "통계", systemImageName: "chart.bar")
    }
}

/// 홈 화면 빠른 동작(앱 아이콘 길게 누르기).
@MainActor private func updateQuickActions() {
    UIApplication.shared.shortcutItems = [(AppRoute.workout, "오늘의 운동 열기", "dumbbell"), (.history, "기록 보기", "calendar"), (.stats, "통계 보기", "chart.bar")].map {
        UIApplicationShortcutItem(type: $0.0.rawValue, localizedTitle: tr($0.1), localizedSubtitle: nil, icon: UIApplicationShortcutIcon(systemImageName: $0.2))
    }
}

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        if let item = connectionOptions.shortcutItem { AppRouter.shared.route = AppRoute(rawValue: item.type) }
    }
    func windowScene(_ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) {
        AppRouter.shared.route = AppRoute(rawValue: shortcutItem.type)
        completionHandler(true)
    }
    func sceneWillResignActive(_ scene: UIScene) { updateQuickActions() }
}

@main
struct HometsApp: App {
    @UIApplicationDelegateAdaptor(NotificationDelegate.self) private var notificationDelegate
    @State private var store = WorkoutStore()
    @State private var purchases = PurchaseService()

    var body: some Scene {
        WindowGroup { RootView(store: store, purchases: purchases).task { WatchSync.shared.start(store: store); store.startCloudSync(); updateQuickActions(); await purchases.refresh() } }
    }
}

final class NotificationDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        ["Barlow-Regular", "Barlow-SemiBold", "Barlow-ExtraBold"].forEach { name in
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { return }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler(notification.request.identifier == "homets-rest" ? [.banner] : [.banner, .sound])
    }
}
