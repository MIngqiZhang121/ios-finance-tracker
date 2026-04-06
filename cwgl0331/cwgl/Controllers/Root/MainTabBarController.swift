//
//  MainTabBarController.swift
//  cwgl
//
//  Created by Mingqi Zhang on 2026/03/25.
//

import UIKit

class MainTabBarController: UITabBarController {

    static let storyboardIdentifier = "MainTabBarController"
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupTabBar()
        configureNavigationControllers()
    }
    
    private func setupTabBar() {
        // Configure the tab bar
        tabBar.backgroundColor = UIColor.systemBackground
        tabBar.tintColor = UIColor(red: 0.4, green: 0.49, blue: 0.92, alpha: 1.0) // #667eea
        tabBar.unselectedItemTintColor = UIColor.systemGray
        
        // Add a shadow
        tabBar.layer.shadowColor = UIColor.black.cgColor
        tabBar.layer.shadowOpacity = 0.1
        tabBar.layer.shadowOffset = CGSize(width: 0, height: -2)
        tabBar.layer.shadowRadius = 4
    }

    private func configureNavigationControllers() {
        let navigationControllers = viewControllers?.compactMap { $0 as? UINavigationController } ?? []

        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor.systemBackground
        appearance.titleTextAttributes = [.foregroundColor: UIColor.label]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.label]

        navigationControllers.forEach { navigationController in
            navigationController.navigationBar.standardAppearance = appearance
            navigationController.navigationBar.scrollEdgeAppearance = appearance
            navigationController.navigationBar.compactAppearance = appearance
            navigationController.navigationBar.prefersLargeTitles = true
        }
    }
}
