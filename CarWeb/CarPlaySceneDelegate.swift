import UIKit

final class CarPlaySceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let carWindow = UIWindow(windowScene: windowScene)
        carWindow.overrideUserInterfaceStyle = .dark
        carWindow.rootViewController = CarPlayWebViewController()
        carWindow.makeKeyAndVisible()
        self.window = carWindow
        WebSessionManager.shared.setCarPlayConnected(true)
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        WebSessionManager.shared.setCarPlayConnected(false)
        WebSessionManager.shared.onCarPlayCommand = nil
        window?.rootViewController = nil
        window = nil
    }
}
