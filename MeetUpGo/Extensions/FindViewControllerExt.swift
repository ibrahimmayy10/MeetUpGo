//
//  FindViewControllerExt.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 9.09.2025.
//

import UIKit

extension UIView {
    func findViewController() -> UIViewController? {
        if let nextResponder = self.next as? UIViewController {
            return nextResponder
        } else if let nextResponder = self.next as? UIView {
            return nextResponder.findViewController()
        } else {
            return nil
        }
    }
}
