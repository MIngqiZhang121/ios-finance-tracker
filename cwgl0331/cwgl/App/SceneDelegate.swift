//
//  SceneDelegate.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit
import FirebaseAuth

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?
    private let mainStoryboard = UIStoryboard(name: "Main", bundle: nil)

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        
        window = UIWindow(windowScene: windowScene)
        
        // Check auth state and set the root view controller
        setupRootViewController()
        
        window?.makeKeyAndVisible()
        
        // Watch auth state changes
        setupAuthStateListener()
    }
    
    private func setupRootViewController() {
        if Auth.auth().currentUser != nil {
            // Show the main interface for signed-in users
            showMainInterface()
        } else {
            // Show the login interface for signed-out users
            showLoginInterface()
        }
    }
    
    private func showMainInterface() {
        guard let mainTabBarController = mainStoryboard.instantiateViewController(
            withIdentifier: MainTabBarController.storyboardIdentifier
        ) as? MainTabBarController else {
            assertionFailure("MainTabBarController is not configured in Main.storyboard.")
            return
        }

        window?.rootViewController = mainTabBarController
    }
    
    private func showLoginInterface() {
        guard let navigationController = mainStoryboard.instantiateViewController(
            withIdentifier: "AuthNavigationController"
        ) as? UINavigationController else {
            assertionFailure("AuthNavigationController is not configured in Main.storyboard.")
            return
        }

        window?.rootViewController = navigationController
    }
    
    private func setupAuthStateListener() {
        // Watch the login notification
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(userDidLogin),
            name: .userDidLogin,
            object: nil
        )
        
        // Watch the logout notification
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(userDidLogout),
            name: .userDidLogout,
            object: nil
        )
    }
    
    @objc private func userDidLogin() {
        DispatchQueue.main.async { [weak self] in
            self?.showMainInterface()
        }
    }
    
    @objc private func userDidLogout() {
        DispatchQueue.main.async { [weak self] in
            self?.showLoginInterface()
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }


}
