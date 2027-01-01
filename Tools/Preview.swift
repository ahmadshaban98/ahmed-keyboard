import UIKit

// Shows the keyboard by itself, so the automatic check can take pictures of it. Not part of the app.
@main
final class PreviewDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let host = UIViewController()
        host.view.backgroundColor = .systemBackground
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = host
        window.makeKeyAndVisible()
        self.window = window

        let keyboard = KeyboardViewController()
        host.addChild(keyboard)
        keyboard.view.translatesAutoresizingMaskIntoConstraints = false
        host.view.addSubview(keyboard.view)
        NSLayoutConstraint.activate([
            keyboard.view.leftAnchor.constraint(equalTo: host.view.leftAnchor),
            keyboard.view.rightAnchor.constraint(equalTo: host.view.rightAnchor),
            keyboard.view.bottomAnchor.constraint(equalTo: host.view.safeAreaLayoutGuide.bottomAnchor),
        ])
        keyboard.didMove(toParent: host)

        // "-press <accessibility name>" taps a button, to open its panel.
        if let name = UserDefaults.standard.string(forKey: "press") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.find(name, in: keyboard.view)?.sendActions(for: .touchUpInside)
            }
        }
        if UserDefaults.standard.string(forKey: "ask") != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { keyboard.askForKey() }
        }
        return true
    }

    private func find(_ name: String, in view: UIView) -> UIControl? {
        if let control = view as? UIControl, control.accessibilityLabel == name || control.accessibilityHint == name { return control }
        for child in view.subviews { if let found = find(name, in: child) { return found } }
        return nil
    }
}
