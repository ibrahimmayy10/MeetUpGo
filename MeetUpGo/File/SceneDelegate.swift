//
//  SceneDelegate.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 11.08.2025.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?
    private var authStateHandle: AuthStateDidChangeListenerHandle?
    
    private var isSignUpInProgress = false

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        let window = UIWindow(windowScene: windowScene)
        window.makeKeyAndVisible()
        window.overrideUserInterfaceStyle = .light
        
        setupAuthStateListener(window: window)
        
        self.window = window
    }
    
    private func setupAuthStateListener(window: UIWindow) {
        authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] auth, user in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                if self.isSignUpInProgress {
                    return
                }
                
                if let user = user {
                    self.checkUserProfileCompletion(user: user, window: window)
                } else {
                    self.navigateToLogin(window: window)
                }
            }
        }
    }
    
    private func checkUserProfileCompletion(user: User, window: UIWindow) {
        let userRef = Firestore.firestore().collection("Users").document(user.uid)
        
        userRef.getDocument { [weak self] document, error in
            DispatchQueue.main.async {
                if let document = document, document.exists {
                    self?.navigateToMainApp(window: window)
                } else {
                    do {
                        try Auth.auth().signOut()
                    } catch {
                        print("Error signing out incomplete user: \(error.localizedDescription)")
                    }
                    self?.navigateToLogin(window: window)
                }
            }
        }
    }
    
    private func navigateToMainApp(window: UIWindow) {
        let tabBarController = TabBarController()
        
        if window.rootViewController is TabBarController {
            return
        }
        
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: {
            window.rootViewController = tabBarController
        }, completion: nil)
    }
    
    private func navigateToLogin(window: UIWindow) {
        let loginViewController = UINavigationController(rootViewController: LoginViewController())
        
        if window.rootViewController is UINavigationController, let navController = window.rootViewController as? UINavigationController, navController.topViewController is LoginViewController {
            return
        }
        
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: {
            window.rootViewController = loginViewController
        }, completion: nil)
    }
    
    func setSignUpInProgress(_ inProgress: Bool) {
        isSignUpInProgress = inProgress
    }
    
    @available(*, deprecated, message: "Use Firebase Auth state listener instead")
    private func isUserLoggedIn() -> Bool {
        return Auth.auth().currentUser != nil
    }
    
    func switchToTabBar() {
        guard let window = window else { return }
        navigateToMainApp(window: window)
    }
    
    func switchToLogin() {
        do {
            try Auth.auth().signOut()
        } catch let signOutError as NSError {
            print("Error signing out: \(signOutError.localizedDescription)")
            
            guard let window = window else { return }
            navigateToLogin(window: window)
        }
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        if let handle = authStateHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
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

extension SceneDelegate {
    static var shared: SceneDelegate? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let delegate = windowScene.delegate as? SceneDelegate else { return nil }
        return delegate
    }
}

extension SceneDelegate {
    var currentUser: User? {
        return Auth.auth().currentUser
    }
    
    var isAuthenticated: Bool {
        return Auth.auth().currentUser != nil
    }
    
    func refreshUserSession(completion: @escaping (Bool) -> Void) {
        guard let user = Auth.auth().currentUser else {
            completion(false)
            return
        }
        
        user.getIDTokenForcingRefresh(true) { token, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(false)
                } else {
                    completion(true)
                }
            }
        }
    }
}
