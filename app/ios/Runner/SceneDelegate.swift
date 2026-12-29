import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  private var cover: UIView?

  // iOS keeps a picture of the app for the app switcher; it must not show
  // health data
  override func sceneDidEnterBackground(_ scene: UIScene) {
    super.sceneDidEnterBackground(scene)
    guard cover == nil, let window = window else { return }
    let logo = UIImageView(image: UIImage(named: "LaunchImage"))
    logo.contentMode = .center
    logo.backgroundColor = .white
    logo.frame = window.bounds
    logo.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(logo)
    cover = logo
  }

  override func sceneWillEnterForeground(_ scene: UIScene) {
    super.sceneWillEnterForeground(scene)
    cover?.removeFromSuperview()
    cover = nil
  }

  // A reminder tapped while the app was closed also comes with the scene's
  // connection options; AppDelegate keeps it for Dart, once.
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    if let response = connectionOptions.notificationResponse {
      (UIApplication.shared.delegate as? AppDelegate)?.keepReminderTap(response)
    }
  }
}
