//
//  DivisionPageCell.swift
//  HyroxSim
//
//  Created by bbdyno on 10/12/26.
//

import UIKit
import HyroxCore

/// 홈 디비전 페이저의 한 페이지: 디비전 이름과 구성 한 줄.
final class DivisionPageCell: UICollectionViewCell {

    static let reuseId = "DivisionPageCell"
    static let horizontalInset: CGFloat = 24
    static let height: CGFloat = 74

    private let cardView = TacticalCardView()
    private let categoryBadge = TacticalPillBadge()
    private let tierBadge = TacticalPillBadge()
    private let titleLabel = UILabel()
    private let metaLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)

        cardView.backgroundColor = UIColor(red: 0.086, green: 0.102, blue: 0.149, alpha: 1) // #161A26
        cardView.layer.cornerRadius = 20
        cardView.layer.cornerCurve = .continuous
        cardView.layer.borderWidth = 0.5
        cardView.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        cardView.showsCornerBrackets = false
        cardView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(cardView)

        titleLabel.font = .systemFont(ofSize: 22, weight: .heavy)
        titleLabel.textColor = DesignTokens.Color.textPrimary
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.65

        metaLabel.font = .systemFont(ofSize: 12, weight: .medium)
        metaLabel.textColor = DesignTokens.Color.textSecondary
        metaLabel.adjustsFontSizeToFitWidth = true
        metaLabel.minimumScaleFactor = 0.7

        let leftStack = UIStackView(arrangedSubviews: [titleLabel, metaLabel])
        leftStack.axis = .vertical
        leftStack.alignment = .leading
        leftStack.spacing = 3

        let badgeCluster = UIStackView(arrangedSubviews: [categoryBadge, tierBadge])
        badgeCluster.axis = .horizontal
        badgeCluster.alignment = .center
        badgeCluster.spacing = 6
        badgeCluster.setContentHuggingPriority(.required, for: .horizontal)
        badgeCluster.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [leftStack, badgeCluster])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(row)

        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Self.horizontalInset),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Self.horizontalInset),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            row.topAnchor.constraint(greaterThanOrEqualTo: cardView.topAnchor, constant: 10),
            row.bottomAnchor.constraint(lessThanOrEqualTo: cardView.bottomAnchor, constant: -10),
            row.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            row.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 18),
            row.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func configure(with template: WorkoutTemplate) {
        let stations = template.segments.filter { $0.type == .station }.count
        let runs = template.segments.filter { $0.type == .run }.count
        let mins = Int(template.estimatedDurationSeconds / 60)

        var title = template.name.uppercased()
        let meta = runs > 0
            ? "\(runs)km 러닝 · \(stations)개 스테이션 · ~\(mins)분"
            : "\(stations)개 스테이션 · ~\(mins)분"

        if let division = template.division {
            let parts = division.displayName.components(separatedBy: " — ")
            title = (parts.first ?? division.displayName).uppercased()

            let isDoubles = division.isDoubles
            let formatText = isDoubles ? "DOUBLES" : "SINGLE"
            categoryBadge.configure(
                text: formatText,
                symbolName: isDoubles ? "person.2.fill" : "person.fill",
                foreground: DesignTokens.Color.accent,
                background: DesignTokens.Color.accentGlow,
                border: nil
            )

            let isPro = division == .menProSingle
                || division == .menProDouble
                || division == .womenProSingle
                || division == .womenProDouble
            if isPro {
                tierBadge.isHidden = false
                tierBadge.configure(
                    text: "PRO",
                    foreground: .black,
                    background: DesignTokens.Color.accent,
                    border: nil
                )
            } else {
                tierBadge.isHidden = true
            }
        } else {
            categoryBadge.configure(
                text: "CUSTOM",
                foreground: DesignTokens.Color.textSecondary,
                background: DesignTokens.Color.surfaceElevated,
                border: nil
            )
            tierBadge.isHidden = true
        }

        titleLabel.text = title
        metaLabel.text = meta

        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = template.division?.displayName ?? template.name
    }
}
