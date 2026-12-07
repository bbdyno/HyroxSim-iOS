//
//  MetricView.swift
//  HyroxSim
//
//  Created by bbdyno on 4/7/26.
//

import UIKit

/// Reusable view displaying a large value with a small caption below.
/// Prevents truncation by using adjustsFontSizeToFitWidth.
final class MetricView: UIView {

    let valueLabel = UILabel()
    let captionLabel = UILabel()

    private var topConstraint: NSLayoutConstraint!
    private var leadingConstraint: NSLayoutConstraint!
    private var trailingConstraint: NSLayoutConstraint!
    private var bottomConstraint: NSLayoutConstraint!

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func setupUI() {
        let stack = UIStackView(arrangedSubviews: [valueLabel, captionLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        topConstraint = stack.topAnchor.constraint(equalTo: topAnchor)
        leadingConstraint = stack.leadingAnchor.constraint(equalTo: leadingAnchor)
        trailingConstraint = stack.trailingAnchor.constraint(equalTo: trailingAnchor)
        bottomConstraint = stack.bottomAnchor.constraint(equalTo: bottomAnchor)

        NSLayoutConstraint.activate([
            topConstraint,
            leadingConstraint,
            trailingConstraint,
            bottomConstraint
        ])

        valueLabel.font = DesignTokens.Font.number(36, weight: .bold)
        valueLabel.textColor = .white
        valueLabel.textAlignment = .center
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.5
        valueLabel.numberOfLines = 1

        captionLabel.font = .systemFont(ofSize: 11, weight: .bold)
        captionLabel.textColor = DesignTokens.Color.textSecondary
        captionLabel.textAlignment = .center
    }

    func applyInstrumentCardStyle(
        cornerRadius: CGFloat = 18,
        insets: UIEdgeInsets = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
    ) {
        backgroundColor = DesignTokens.Color.surface
        layer.cornerRadius = cornerRadius
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.5
        layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        clipsToBounds = true
        topConstraint.constant = insets.top
        leadingConstraint.constant = insets.left
        trailingConstraint.constant = -insets.right
        bottomConstraint.constant = -insets.bottom
    }

    func setValue(_ text: String, caption: String) {
        valueLabel.text = text
        captionLabel.text = caption
    }

    func setValueColor(_ color: UIColor) {
        valueLabel.textColor = color
    }
}
