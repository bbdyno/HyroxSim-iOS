//
//  RaceTargetCardView.swift
//  HyroxSim
//
//  Created by bbdyno on 9/18/26.
//

import UIKit
import HyroxCore

/// 홈 "내 대회" 카드.
///
/// 대회가 등록돼 있으면 D-day 를 오른쪽에 크게 보여 주고, 없으면 등록을 유도하는
/// 빈 상태 카드로 바뀐다. 두 상태 모두 탭하면 편집 화면으로 간다.
final class RaceTargetCardView: UIControl {

    private let cardBackground = TacticalCardView()
    private let iconContainer = UIView()
    private let iconView = UIImageView()
    private let eventLabel = UILabel()
    private let placeLabel = UILabel()
    private let dDayPill = UIView()
    private let dDayLabel = UILabel()
    private let goalLabel = UILabel()
    private let chevron = UIImageView()
    private let centerStack = UIStackView()
    private let rightStack = UIStackView()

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
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        dDayPill.layer.cornerRadius = dDayPill.bounds.height / 2
    }

    private func setupUI() {
        clipsToBounds = false

        cardBackground.isUserInteractionEnabled = false
        cardBackground.showsCornerBrackets = false
        cardBackground.translatesAutoresizingMaskIntoConstraints = false
        addSubview(cardBackground)

        iconContainer.backgroundColor = DesignTokens.Color.accentGlow
        iconContainer.layer.cornerRadius = 11
        iconContainer.layer.cornerCurve = .continuous
        iconContainer.clipsToBounds = true
        iconContainer.isUserInteractionEnabled = false
        iconContainer.translatesAutoresizingMaskIntoConstraints = false

        iconView.contentMode = .scaleAspectFit
        iconView.tintColor = DesignTokens.Color.accent
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.addSubview(iconView)

        eventLabel.font = .systemFont(ofSize: 15.5, weight: .bold)
        eventLabel.textColor = DesignTokens.Color.textPrimary
        eventLabel.numberOfLines = 2

        placeLabel.font = .systemFont(ofSize: 12, weight: .medium)
        placeLabel.textColor = DesignTokens.Color.textSecondary
        placeLabel.numberOfLines = 1

        centerStack.axis = .vertical
        centerStack.alignment = .leading
        centerStack.spacing = 3
        centerStack.isUserInteractionEnabled = false
        centerStack.addArrangedSubview(eventLabel)
        centerStack.addArrangedSubview(placeLabel)

        dDayPill.backgroundColor = DesignTokens.Color.accentGlow
        dDayPill.layer.cornerCurve = .continuous
        dDayPill.clipsToBounds = true
        dDayPill.isUserInteractionEnabled = false
        dDayPill.layer.shadowColor = DesignTokens.Color.accent.cgColor
        dDayPill.layer.shadowOpacity = 0.25
        dDayPill.layer.shadowRadius = 8
        dDayPill.layer.shadowOffset = .zero

        dDayLabel.font = DesignTokens.Font.number(14, weight: .black)
        dDayLabel.textColor = DesignTokens.Color.accent
        dDayLabel.textAlignment = .center
        dDayLabel.translatesAutoresizingMaskIntoConstraints = false
        dDayPill.addSubview(dDayLabel)
        NSLayoutConstraint.activate([
            dDayLabel.topAnchor.constraint(equalTo: dDayPill.topAnchor, constant: 4),
            dDayLabel.bottomAnchor.constraint(equalTo: dDayPill.bottomAnchor, constant: -4),
            dDayLabel.leadingAnchor.constraint(equalTo: dDayPill.leadingAnchor, constant: 10),
            dDayLabel.trailingAnchor.constraint(equalTo: dDayPill.trailingAnchor, constant: -10)
        ])

        goalLabel.font = DesignTokens.Font.number(11.5, weight: .semibold)
        goalLabel.textColor = DesignTokens.Color.textSecondary
        goalLabel.textAlignment = .right

        rightStack.axis = .vertical
        rightStack.alignment = .trailing
        rightStack.spacing = 4
        rightStack.isUserInteractionEnabled = false
        rightStack.setContentHuggingPriority(.required, for: .horizontal)
        rightStack.setContentCompressionResistancePriority(.required, for: .horizontal)
        rightStack.addArrangedSubview(dDayPill)
        rightStack.addArrangedSubview(goalLabel)

        chevron.image = UIImage(systemName: "chevron.right")
        chevron.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        chevron.tintColor = DesignTokens.Color.textTertiary
        chevron.contentMode = .scaleAspectFit
        chevron.isUserInteractionEnabled = false
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        chevron.setContentCompressionResistancePriority(.required, for: .horizontal)

        let mainRow = UIStackView(arrangedSubviews: [iconContainer, centerStack, rightStack, chevron])
        mainRow.axis = .horizontal
        mainRow.alignment = .center
        mainRow.spacing = 12
        mainRow.isUserInteractionEnabled = false
        mainRow.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mainRow)

        NSLayoutConstraint.activate([
            cardBackground.topAnchor.constraint(equalTo: topAnchor),
            cardBackground.leadingAnchor.constraint(equalTo: leadingAnchor),
            cardBackground.trailingAnchor.constraint(equalTo: trailingAnchor),
            cardBackground.bottomAnchor.constraint(equalTo: bottomAnchor),

            iconContainer.widthAnchor.constraint(equalToConstant: 38),
            iconContainer.heightAnchor.constraint(equalToConstant: 38),
            iconView.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconContainer.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18),

            mainRow.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            mainRow.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            mainRow.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            mainRow.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14),

            chevron.widthAnchor.constraint(equalToConstant: 12)
        ])
    }

    /// 등록된 대회가 있을 때.
    func configure(with countdown: HomeViewModel.RaceCountdown) {
        let target = countdown.target
        cardBackground.showsCornerBrackets = true
        cardBackground.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor

        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        iconView.image = UIImage(systemName: "flag.fill", withConfiguration: symbolConfig)
        iconView.tintColor = DesignTokens.Color.accent
        iconContainer.backgroundColor = DesignTokens.Color.accentGlow

        eventLabel.text = target.eventName

        let place = [target.city, target.division?.shortName]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "  ·  ")
        placeLabel.text = place
        placeLabel.isHidden = place.isEmpty

        dDayLabel.text = countdown.dDayText
        dDayPill.isHidden = false

        if let goalText = countdown.goalText {
            goalLabel.text = HyroxSimStrings.Localizable.Home.RaceTarget.goalFormat(goalText)
        } else {
            goalLabel.text = HyroxSimStrings.Localizable.Home.RaceTarget.noGoal
        }
        goalLabel.isHidden = false
        rightStack.isHidden = false

        accessibilityLabel = "\(countdown.dDayText). \(target.eventName)"
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    /// 등록된 대회가 없을 때 — 추가를 유도한다.
    func configureEmpty() {
        cardBackground.showsCornerBrackets = false
        cardBackground.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor

        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        iconView.image = UIImage(systemName: "calendar.badge.plus", withConfiguration: symbolConfig)
        iconView.tintColor = DesignTokens.Color.runAccent
        iconContainer.backgroundColor = DesignTokens.Color.runAccent.withAlphaComponent(0.14)

        eventLabel.text = HyroxSimStrings.Localizable.Home.RaceTarget.Empty.title
        placeLabel.text = HyroxSimStrings.Localizable.Home.RaceTarget.Empty.subtitle
        placeLabel.isHidden = false
        dDayPill.isHidden = true
        goalLabel.isHidden = true
        rightStack.isHidden = true

        accessibilityLabel = HyroxSimStrings.Localizable.Home.RaceTarget.Empty.title
        isAccessibilityElement = true
        accessibilityTraits = .button
    }
}
