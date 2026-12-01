import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let arguments = ProcessInfo.processInfo.arguments
        let host = PagingController(
            collection: !arguments.contains("--scroll"),
            refresh: arguments.contains("--refresh"),
            manualInsets: arguments.contains("--manual")
        )
        host.enablesTabBarScrollEdge = !arguments.contains("--baseline")
        let navigation = UINavigationController(rootViewController: host)
        navigation.tabBarItem = UITabBarItem(title: "Paging", image: UIImage(systemName: "list.bullet"), tag: 0)
        let other = UIViewController()
        other.view.backgroundColor = .systemBackground
        other.tabBarItem = UITabBarItem(title: "Other", image: UIImage(systemName: "square"), tag: 1)
        let tabs = UITabBarController()
        tabs.viewControllers = [navigation, other]
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = tabs
        window.makeKeyAndVisible()
        self.window = window
    }
}
