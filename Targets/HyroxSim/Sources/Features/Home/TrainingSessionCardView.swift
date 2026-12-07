//
//  TrainingSessionCardView.swift
//  HyroxSim
//
//  Created by bbdyno on 9/18/26.
//

import UIKit
import HyroxCore

/// 홈의 훈련 세션 카드.
/// `20pt` `.continuous` squircle surface + soft tinted category capsule + 셰브런.
final class TrainingSessionCardView: UIControl {

    private let cardBackground = TacticalCardView()
    private let badgeView = UIView()
    private let badgeLabel = UILabel()
    private let titleLabel = UILabel()
    private let summaryLabel = UILabel()
    private let detailLabel = UILabel()
    private let chevronView = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(
                withDuration: 0.15,
                delay: 0,
                usingSpringWithDamping: 0.85,
                initialSpringVelocity: 0.5,
                options: [.allowUserInteraction, .beginFromCurrentState]
            ) {
                self.transform = self.isHighlighted
                    ? CGAffineTransform(scaleX: 0.985, y: 0.985)
                    : .identity
                self.cardBackground.backgroundColor = self.isHighlighted
                    ? DesignTokens.Color.surfaceHighlight
                    : DesignTokens.Color.surface
                self.cardBackground.layer.borderColor = (self.isHighlighted
                    ? DesignTokens.Color.borderStrong
                    : DesignTokens.Color.borderSubtle).cgColor
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        badgeView.layer.cornerRadius = badgeView.bounds.height / 2
    }

    private func setupUI() {
        clipsToBounds = false

        cardBackground.isUserInteractionEnabled = false
        cardBackground.layer.cornerRadius = 20
        cardBackground.translatesAutoresizingMaskIntoConstraints = false
        addSubview(cardBackground)

        badgeView.translatesAutoresizingMaskIntoConstraints = false
        badgeView.backgroundColor = DesignTokens.Color.accentGlow
        badgeView.layer.cornerCurve = .continuous
        badgeView.clipsToBounds = true
        badgeView.isUserInteractionEnabled = false
        addSubview(badgeView)

        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        badgeLabel.font = .systemFont(ofSize: 10, weight: .black)
        badgeLabel.textColor = DesignTokens.Color.accent
        badgeLabel.textAlignment = .center
        badgeView.addSubview(badgeLabel)

        titleLabel.font = .systemFont(ofSize: 14.5, weight: .bold)
        titleLabel.textColor = DesignTokens.Color.textPrimary
        titleLabel.numberOfLines = 2

        summaryLabel.font = .systemFont(ofSize: 12, weight: .medium)
        summaryLabel.textColor = DesignTokens.Color.textSecondary
        summaryLabel.numberOfLines = 3

        detailLabel.font = DesignTokens.Font.number(11.5, weight: .semibold)
        detailLabel.textColor = DesignTokens.Color.textTertiary

        let textStack = UIStackView(arrangedSubviews: [titleLabel, summaryLabel, detailLabel])
        textStack.axis = .vertical
        textStack.spacing = 4
        textStack.setCustomSpacing(7, after: summaryLabel)
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.isUserInteractionEnabled = false
        addSubview(textStack)

        chevronView.image = UIImage(systemName: "chevron.right")
        chevronView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        chevronView.tintColor = DesignTokens.Color.textTertiary
        chevronView.contentMode = .scaleAspectFit
        chevronView.isUserInteractionEnabled = false
        chevronView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(chevronView)

        NSLayoutConstraint.activate([
            cardBackground.topAnchor.constraint(equalTo: topAnchor),
            cardBackground.leadingAnchor.constraint(equalTo: leadingAnchor),
            cardBackground.trailingAnchor.constraint(equalTo: trailingAnchor),
            cardBackground.bottomAnchor.constraint(equalTo: bottomAnchor),

            badgeView.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            badgeView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            badgeView.widthAnchor.constraint(equalToConstant: 42),
            badgeView.heightAnchor.constraint(equalToConstant: 22),
            badgeLabel.centerXAnchor.constraint(equalTo: badgeView.centerXAnchor),
            badgeLabel.centerYAnchor.constraint(equalTo: badgeView.centerYAnchor),

            chevronView.centerYAnchor.constraint(equalTo: centerYAnchor),
            chevronView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            chevronView.widthAnchor.constraint(equalToConstant: 12),

            textStack.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            textStack.leadingAnchor.constraint(equalTo: badgeView.trailingAnchor, constant: 12),
            textStack.trailingAnchor.constraint(equalTo: chevronView.leadingAnchor, constant: -10),
            textStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14)
        ])
    }

    func configure(with item: HomeViewModel.TrainingSessionItem) {
        let template = item.template
        let tint = Self.tintColor(for: item.kind)
        badgeView.backgroundColor = tint.withAlphaComponent(0.15)
        badgeLabel.textColor = tint
        badgeLabel.text = TrainingSessionLocalization.badge(for: item.kind)
        titleLabel.text = template.name.uppercased()
        summaryLabel.text = TrainingSessionLocalization.summary(for: item.kind)

        let stations = template.segments.filter { $0.type == .station }.count
        let runs = template.segments.filter { $0.type == .run }.count
        let minutes = Int(template.estimatedDurationSeconds / 60)
        var parts = ["\(stations) stations"]
        if runs > 0 { parts.append("\(runs) runs") }
        parts.append("~\(minutes) min")
        detailLabel.text = parts.joined(separator: "  ·  ")

        accessibilityLabel = "\(template.name). \(summaryLabel.text ?? "")"
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    private static func tintColor(for kind: TrainingSessionKind) -> UIColor {
        switch kind {
        case .compromisedRun, .pftBenchmark:
            return DesignTokens.Color.runAccent
        case .roxZoneDrill:
            return DesignTokens.Color.roxZoneAccent
        case .wallBallLadder:
            return DesignTokens.Color.success
        case .halfSimulation, .stationIntervals:
            return DesignTokens.Color.accent
        }
    }
}
