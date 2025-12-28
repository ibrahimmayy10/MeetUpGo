//
//  CircularProgressView.swift
//  MeetUpGo
//
//  Created by İbrahim Ay on 4.10.2025.
//

import UIKit

class CircularProgressView: UIView {
    
    private let trackLayer = CAShapeLayer()
    private let progressLayer = CAShapeLayer()
    
    private lazy var percentageLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 32, weight: .bold)
        label.textAlignment = .center
        label.textColor = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1)
        return label
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textAlignment = .center
        label.textColor = .darkGray
        label.numberOfLines = 2
        return label
    }()
    
    private lazy var subtitleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 10, weight: .regular)
        label.textAlignment = .center
        label.textColor = .gray
        return label
    }()
    
    private var lineWidth: CGFloat = 12
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayers()
        setupLabels()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayers()
        setupLabels()
    }
    
    private func setupLayers() {
        trackLayer.fillColor = UIColor.clear.cgColor
        trackLayer.strokeColor = UIColor.systemGray5.cgColor
        trackLayer.lineWidth = lineWidth
        trackLayer.lineCap = .round
        layer.addSublayer(trackLayer)
        
        progressLayer.fillColor = UIColor.clear.cgColor
        progressLayer.strokeColor = UIColor(red: 26/255, green: 41/255, blue: 69/255, alpha: 1).cgColor
        progressLayer.lineWidth = lineWidth
        progressLayer.lineCap = .round
        progressLayer.strokeEnd = 0
        layer.addSublayer(progressLayer)
    }
    
    private func setupLabels() {
        addSubview(percentageLabel)
        addSubview(titleLabel)
        addSubview(subtitleLabel)
        
        percentageLabel.anchor(
            centerX: centerXAnchor,
            centerY: centerYAnchor,
            paddingTop: -10
        )
        
        titleLabel.anchor(
            top: percentageLabel.bottomAnchor,
            left: leftAnchor,
            right: rightAnchor,
            paddingTop: 2,
            paddingLeft: 8,
            paddingRight: 8
        )
        
        subtitleLabel.anchor(
            top: titleLabel.bottomAnchor,
            left: leftAnchor,
            right: rightAnchor,
            paddingTop: 2,
            paddingLeft: 8,
            paddingRight: 8
        )
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = (min(bounds.width, bounds.height) - lineWidth) / 2
        let startAngle = -CGFloat.pi / 2
        let endAngle = 2 * CGFloat.pi + startAngle
        
        let circularPath = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: startAngle,
            endAngle: endAngle,
            clockwise: true
        )
        
        trackLayer.path = circularPath.cgPath
        progressLayer.path = circularPath.cgPath
    }
    
    func configure(current: Int, total: Int?, title: String, color: UIColor) {
        titleLabel.text = title
        progressLayer.strokeColor = color.cgColor
        
        if let total = total, total > 0 {
            let percentage = min(Double(current) / Double(total), 1.0)
            percentageLabel.text = "\(current)/\(total)"
            subtitleLabel.text = String(
                format: NSLocalizedString("progress_filled_percentage", comment: "Percentage filled"),
                percentage * 100
            )
            
            let animation = CABasicAnimation(keyPath: "strokeEnd")
            animation.fromValue = 0
            animation.toValue = percentage
            animation.duration = 1.0
            animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            animation.fillMode = .forwards
            animation.isRemovedOnCompletion = false
            progressLayer.add(animation, forKey: "progressAnimation")
            progressLayer.strokeEnd = CGFloat(percentage)
            
            if percentage >= 0.8 {
                progressLayer.strokeColor = UIColor.systemRed.cgColor
            }
        } else {
            percentageLabel.text = "\(current)"
            subtitleLabel.text = NSLocalizedString("progress_unlimited", comment: "Unlimited progress")
            
            let animation = CABasicAnimation(keyPath: "strokeEnd")
            animation.fromValue = 0
            animation.toValue = 0.75
            animation.duration = 1.0
            animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            animation.fillMode = .forwards
            animation.isRemovedOnCompletion = false
            progressLayer.add(animation, forKey: "progressAnimation")
            progressLayer.strokeEnd = 0.75
        }
    }
}
