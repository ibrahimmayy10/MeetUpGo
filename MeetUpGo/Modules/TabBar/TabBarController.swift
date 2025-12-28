//
//  TabBarController.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 20.09.2025.
//

import UIKit

class TabBarController: UITabBarController {
    
    private enum Colors {
        static let primary = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        static let secondary = UIColor(red: 217/255, green: 234/255, blue: 247/255, alpha: 1)
        static let white = UIColor.white
    }
    
    private let notificationsTabIndex = 2
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupViewControllers()
        customizeTabBarAppearance()
        setupBadgeObserver()
        
        loadInitialBadgeCount()
        
        NotificationBadgeManager.shared.startListeningForBadgeUpdates()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        refreshBadgeCount()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        NotificationBadgeManager.shared.stopListening()
    }
    
    private func setupViewControllers() {
        let homeVC = UINavigationController(rootViewController: HomeViewController())
        homeVC.tabBarItem = UITabBarItem(title: NSLocalizedString("home_tab", comment: ""),
                                         image: UIImage(systemName: "house"),
                                         selectedImage: UIImage(systemName: "house.fill"))
        
        let createdEventsVC = UINavigationController(rootViewController: ParticipatedEventsViewController())
        createdEventsVC.tabBarItem = UITabBarItem(
            title: NSLocalizedString("joined_tab", comment: ""),
            image: UIImage(systemName: "calendar.badge.checkmark"),
            selectedImage: UIImage(systemName: "calendar.badge.checkmark.fill"))
        
        let notificationVC = UINavigationController(rootViewController: NotificationsViewController())
        notificationVC.tabBarItem = UITabBarItem(title: NSLocalizedString("notifications_tab", comment: ""),
                                           image: UIImage(systemName: "bell"),
                                           selectedImage: UIImage(systemName: "bell.fill"))
        
        let profileVC = UINavigationController(rootViewController: AccountViewController())
        profileVC.tabBarItem = UITabBarItem(title: NSLocalizedString("profile_tab", comment: ""),
                                            image: UIImage(systemName: "person"),
                                            selectedImage: UIImage(systemName: "person.fill"))
        
        viewControllers = [homeVC, createdEventsVC, notificationVC, profileVC]
        selectedIndex = 0
    }
    
    private func customizeTabBarAppearance() {
        tabBar.tintColor = Colors.primary
        tabBar.unselectedItemTintColor = .systemGray
        tabBar.backgroundColor = Colors.white
        tabBar.isTranslucent = false
        
        tabBar.layer.shadowColor = UIColor.black.cgColor
        tabBar.layer.shadowOffset = CGSize(width: 0, height: -1)
        tabBar.layer.shadowRadius = 8
        tabBar.layer.shadowOpacity = 0.1
        tabBar.layer.masksToBounds = false
        
        if #available(iOS 15.0, *) {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = Colors.white
            appearance.shadowColor = .black.withAlphaComponent(0.1)
            
            appearance.stackedLayoutAppearance.normal.iconColor = .systemGray
            appearance.stackedLayoutAppearance.normal.titleTextAttributes = [
                .foregroundColor: Colors.primary,
                .font: UIFont.systemFont(ofSize: 10, weight: .medium)
            ]
            
            appearance.stackedLayoutAppearance.selected.iconColor = Colors.primary
            appearance.stackedLayoutAppearance.selected.titleTextAttributes = [
                .foregroundColor: Colors.primary,
                .font: UIFont.systemFont(ofSize: 10, weight: .semibold)
            ]
            
            tabBar.standardAppearance = appearance
            tabBar.scrollEdgeAppearance = appearance
        }
    }
        
    private func setupBadgeObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleBadgeUpdate(_:)),
            name: NotificationBadgeManager.badgeUpdateNotification,
            object: nil
        )
    }
    
    private func loadInitialBadgeCount() {
        NotificationBadgeManager.shared.fetchUnreadCount { [weak self] count in
            DispatchQueue.main.async {
                self?.updateNotificationBadge(count: count)
            }
        }
    }
    
    private func refreshBadgeCount() {
        NotificationBadgeManager.shared.fetchUnreadCount { [weak self] count in
            DispatchQueue.main.async {
                self?.updateNotificationBadge(count: count)
            }
        }
    }
    
    @objc private func handleBadgeUpdate(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let count = userInfo[NotificationBadgeManager.badgeCountKey] as? Int else {
            return
        }
        
        updateNotificationBadge(count: count)
    }
    
    private func updateNotificationBadge(count: Int) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self,
                  let items = self.tabBar.items,
                  items.count > self.notificationsTabIndex else {
                return
            }
            
            let notificationItem = items[self.notificationsTabIndex]
            
            if count > 0 {
                notificationItem.badgeValue = count > 99 ? "99+" : "\(count)"
                
                if #available(iOS 13.0, *) {
                    notificationItem.badgeColor = .systemRed
                }
            } else {
                notificationItem.badgeValue = nil
            }
            
            self.animateBadgeUpdate(at: self.notificationsTabIndex)
        }
    }
    
    private func animateBadgeUpdate(at index: Int) {
        let tabBarItems = tabBar.subviews.filter({ $0.isKind(of: NSClassFromString("UITabBarButton")!) })
        guard index < tabBarItems.count else { return }
        
        let tabBarButton = tabBarItems[index]
        
        UIView.animate(withDuration: 0.2, animations: {
            tabBarButton.transform = CGAffineTransform(scaleX: 1.1, y: 1.1)
        }) { _ in
            UIView.animate(withDuration: 0.2) {
                tabBarButton.transform = CGAffineTransform.identity
            }
        }
    }
    
    override func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
        
        if let index = tabBar.items?.firstIndex(of: item) {
            animateTabSelection(at: index)
        }
    }
    
    private func animateTabSelection(at index: Int) {
        let tabBarItems = tabBar.subviews.filter({ $0.isKind(of: NSClassFromString("UITabBarButton")!) })
        guard index < tabBarItems.count else { return }
        
        let selectedTab = tabBarItems[index]
        
        UIView.animate(withDuration: 0.1, animations: {
            selectedTab.transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
        }) { _ in
            UIView.animate(withDuration: 0.1) {
                selectedTab.transform = CGAffineTransform.identity
            }
        }
    }
}
