//
//  EventAnnotationView.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 16.09.2025.
//

import UIKit
import MapKit

class EventAnnotationView: MKAnnotationView {
    static let identifier = "EventAnnotation"
    
    private let containerView: UIView = {
        let view = UIView()
        view.backgroundColor = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        view.layer.cornerRadius = 20
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowRadius = 4
        view.layer.shadowOpacity = 0.3
        return view
    }()
    
    private let emojiLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 16)
        return label
    }()
    
    private let countLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 10, weight: .bold)
        label.textColor = .white
        label.backgroundColor = UIColor.systemRed
        label.layer.cornerRadius = 8
        label.layer.masksToBounds = true
        label.isHidden = true
        return label
    }()
    
    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        setupView()
    }
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setupView()
    }
    
    private func setupView() {
        frame = CGRect(x: 0, y: 0, width: 40, height: 40)
        centerOffset = CGPoint(x: 0, y: -frame.size.height / 2)
        canShowCallout = true
        
        addSubview(containerView)
        containerView.addSubview(emojiLabel)
        addSubview(countLabel)
        
        containerView.frame = bounds
        emojiLabel.frame = containerView.bounds
        countLabel.frame = CGRect(x: 28, y: -2, width: 16, height: 16)
    }
    
    func configure(with event: EventModel, count: Int = 1) {
        let categoryEmoji = getCategoryEmoji(for: event.eventCategory)
        emojiLabel.text = categoryEmoji
        
        if count > 1 {
            countLabel.text = "\(count)"
            countLabel.isHidden = false
        } else {
            countLabel.isHidden = true
        }
    }
    
    private func getCategoryEmoji(for category: String) -> String {
        switch category {
        case "music": return "🎵"
        case "meal": return "🍕"
        case "sports": return "⚽"
        case "art": return "🎨"
        case "job": return "💼"
        case "travel": return "🌍"
        case "education": return "📚"
        case "entertainment": return "🎬"
        case "fitness": return "💪"
        case "gaming": return "🎮"
        default: return "📍"
        }
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        
        UIView.animate(withDuration: 0.3) {
            self.transform = selected ? CGAffineTransform(scaleX: 1.2, y: 1.2) : .identity
            self.containerView.backgroundColor = selected ?
                UIColor.systemBlue : UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        }
    }
}
