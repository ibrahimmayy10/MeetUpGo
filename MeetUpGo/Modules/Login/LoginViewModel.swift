//
//  LoginViewModel.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 3.09.2025.
//

import Foundation
import Firebase

enum LoginError: Error, LocalizedError {
    case invalidEmail
    case wrongPassword
    case userNotFound
    case networkError
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidEmail:
            return NSLocalizedString("invalid_email_error", comment: "Invalid email error")
        case .wrongPassword:
            return NSLocalizedString("wrong_password_error", comment: "Wrong password error")
        case .userNotFound:
            return NSLocalizedString("user_not_found_error", comment: "User not found error")
        case .networkError:
            return NSLocalizedString("network_error", comment: "Network error")
        case .unknownError(let message):
            return message
        }
    }
}

protocol LoginViewModelProtocol {
    func login(email: String, password: String, completion: @escaping (Result<Void, LoginError>) -> Void)
    func validateEmail(_ email: String) -> Bool
    func validatePassword(_ password: String) -> Bool
}

final class LoginViewModel: LoginViewModelProtocol {
    private enum Constants {
        static let minimumPasswordLength = 6
    }
    
    func login(email: String, password: String, completion: @escaping (Result<Void, LoginError>) -> Void) {
        guard validateEmail(email) else {
            completion(.failure(.invalidEmail))
            return
        }
        
        guard validatePassword(password) else {
            completion(.failure(.unknownError(String(format: NSLocalizedString("password_too_short", comment: "Password too short error"), Constants.minimumPasswordLength))))
            return
        }
        
        Auth.auth().signIn(withEmail: email, password: password) { [weak self] authResult, error in
            self?.handleAuthResult(authResult: authResult, error: error, completion: completion)
        }
    }
    
    func validateEmail(_ email: String) -> Bool {
        let emailRegex = "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    func validatePassword(_ password: String) -> Bool {
        return password.count >= Constants.minimumPasswordLength
    }
    
    private func handleAuthResult(authResult: AuthDataResult?, error: Error?, completion: @escaping (Result<Void, LoginError>) -> Void) {
        if let error = error {
            let loginError = mapFirebaseError(error)
            completion(.failure(loginError))
        } else if authResult != nil {
            completion(.success(()))
        } else {
            completion(.failure(.unknownError(NSLocalizedString("unknown_login_error", comment: "Unknown login error"))))
        }
    }
    
    private func mapFirebaseError(_ error: Error) -> LoginError {
        let nsError = error as NSError
        
        guard let errorCode = AuthErrorCode(rawValue: nsError.code) else {
            return .unknownError(error.localizedDescription)
        }
        
        switch errorCode {
        case .invalidEmail:
            return .invalidEmail
        case .wrongPassword:
            return .wrongPassword
        case .userNotFound:
            return .userNotFound
        case .networkError:
            return .networkError
        default:
            return .unknownError(error.localizedDescription)
        }
    }
}
