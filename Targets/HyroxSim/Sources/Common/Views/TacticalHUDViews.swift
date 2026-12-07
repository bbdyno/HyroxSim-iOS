//
//  TacticalHUDViews.swift
//  HyroxSim
//
//  Created by bbdyno on 12/7/26.
//

import UIKit

// MARK: - TacticalCardView

/// Smooth APEX CARBON card container with whisper-subtle specular rim and optional hero atmospheric sheen.
final class TacticalCardView: UIView {

    /// Retained for source compatibility only; vertical left bars are intentionally never drawn.
    var accentBarColor: UIColor?

    var showsCornerBrackets: Bool = false {
        didSet {
            if showsCornerBrackets != oldValue {
                setNeedsLayout()
            }
        }
    }

    var bracketColor: UIColor = DesignTokens.Color.accentBorder {
        didSet { updateTopGlowColors() }
    }

    private let topGlowLayer = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayers()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func setupLayers() {
        backgroundColor = DesignTokens.Color.surface
        layer.cornerRadius = DesignTokens.Radius.card
        layer.cornerCurve = .continuous
        clipsToBounds = true
        layer.borderWidth = 0.5
        layer.borderColor = DesignTokens.Color.borderSubtle.cgColor

        topGlowLayer.startPoint = CGPoint(x: 0.2, y: 0.0)
        topGlowLayer.endPoint = CGPoint(x: 0.8, y: 0.55)
        topGlowLayer.locations = [0.0, 0.35, 1.0]
        topGlowLayer.isHidden = true
        topGlowLayer.zPosition = 0
        updateTopGlowColors()
        layer.addSublayer(topGlowLayer)
    }

    private func updateTopGlowColors() {
        let specularSheen = UIColor(white: 1.0, alpha: 0.045)
        let accentSheen = DesignTokens.Color.accent.withAlphaComponent(0.06)
        topGlowLayer.colors = [accentSheen.cgColor, specularSheen.cgColor, UIColor.clear.cgColor]
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        if showsCornerBrackets {
            topGlowLayer.frame = bounds
            topGlowLayer.isHidden = false
        } else {
            topGlowLayer.isHidden = true
        }

        CATransaction.commit()
    }
}

// MARK: - TacticalPillBadge

/// Clean borderless frosted capsule telemetry badge with optional SF Symbol icon.
final class TacticalPillBadge: UIView {

    private(set) var iconName: String?
    private(set) var text: String = ""
    private(set) var fgColor: UIColor = DesignTokens.Color.accent
    private(set) var bgColor: UIColor = DesignTokens.Color.accentGlow
    private(set) var borderColor: UIColor?

    private let stackView = UIStackView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func setupUI() {
        isUserInteractionEnabled = false
        layer.cornerCurve = .continuous
        clipsToBounds = true

        setContentHuggingPriority(.required, for: .horizontal)
        setContentHuggingPriority(.required, for: .vertical)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .vertical)

        iconView.contentMode = .scaleAspectFit
        iconView.isHidden = true
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.setContentCompressionResistancePriority(.required, for: .horizontal)

        titleLabel.font = DesignTokens.Font.wide(9.5, weight: .heavy)
        titleLabel.numberOfLines = 1
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)
        titleLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 4
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.addArrangedSubview(iconView)
        stackView.addArrangedSubview(titleLabel)
        addSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 9),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -9),
            iconView.widthAnchor.constraint(equalToConstant: 10),
            iconView.heightAnchor.constraint(equalToConstant: 10)
        ])

        configure(text: "")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    func configure(
        text: String,
        symbolName: String? = nil,
        foreground: UIColor = DesignTokens.Color.accent,
        background: UIColor = DesignTokens.Color.accentGlow,
        border: UIColor? = nil
    ) {
        self.iconName = symbolName
        self.text = text
        self.fgColor = foreground
        self.bgColor = background
        self.borderColor = border

        backgroundColor = background
        if let border {
            layer.borderWidth = 0.5
            layer.borderColor = border.cgColor
        } else {
            layer.borderWidth = 0
            layer.borderColor = nil
        }

        if let symbolName, !symbolName.isEmpty {
            let config = UIImage.SymbolConfiguration(pointSize: 9, weight: .bold)
            iconView.image = UIImage(systemName: symbolName, withConfiguration: config)
            iconView.tintColor = foreground
            iconView.isHidden = false
        } else {
            iconView.image = nil
            iconView.isHidden = true
        }

        titleLabel.font = DesignTokens.Font.wide(9.5, weight: .heavy)
        titleLabel.textColor = foreground
        titleLabel.setTracked(text.uppercased(), kern: 1.1)
    }
}

// MARK: - TacticalBentoTile

/// Interactive Bento grid tile for Home and Analytics Hub.
final class TacticalBentoTile: UIControl {

    private let topRow = UIStackView()
    private let iconContainer = UIView()
    private let iconView = UIImageView()
    private let badgeContainer = UIView()
    private let badgeLabel = UILabel()
    private let bottomStack = UIStackView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let metricLabel = UILabel()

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
                    ? CGAffineTransform(scaleX: 0.97, y: 0.97)
                    : .identity
                self.backgroundColor = self.isHighlighted
                    ? DesignTokens.Color.surfaceHighlight
                    : DesignTokens.Color.surface
                self.layer.borderColor = (self.isHighlighted
                    ? DesignTokens.Color.borderStrong
                    : DesignTokens.Color.borderSubtle).cgColor
            }
        }
    }

    private func setupUI() {
        backgroundColor = DesignTokens.Color.surface
        layer.cornerRadius = 20
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.5
        layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        clipsToBounds = true

        isAccessibilityElement = true
        accessibilityTraits = .button

        iconContainer.backgroundColor = DesignTokens.Color.accent.withAlphaComponent(0.14)
        iconContainer.layer.cornerRadius = 11
        iconContainer.layer.cornerCurve = .continuous
        iconContainer.clipsToBounds = true
        iconContainer.translatesAutoresizingMaskIntoConstraints = false

        iconView.contentMode = .scaleAspectFit
        iconView.tintColor = DesignTokens.Color.accent
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.addSubview(iconView)

        badgeContainer.layer.cornerCurve = .continuous
        badgeContainer.clipsToBounds = true
        badgeContainer.isHidden = true
        badgeContainer.translatesAutoresizingMaskIntoConstraints = false

        badgeLabel.font = DesignTokens.Font.wide(9, weight: .heavy)
        badgeLabel.textColor = DesignTokens.Color.accent
        badgeLabel.textAlignment = .center
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        badgeContainer.addSubview(badgeLabel)

        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.distribution = .fill
        topRow.isUserInteractionEnabled = false
        topRow.translatesAutoresizingMaskIntoConstraints = false
        topRow.addArrangedSubview(iconContainer)
        topRow.addArrangedSubview(UIView())
        topRow.addArrangedSubview(badgeContainer)
        addSubview(topRow)

        titleLabel.font = .systemFont(ofSize: 15, weight: .bold)
        titleLabel.textColor = DesignTokens.Color.textPrimary
        titleLabel.numberOfLines = 2

        subtitleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        subtitleLabel.textColor = DesignTokens.Color.textSecondary
        subtitleLabel.numberOfLines = 2

        metricLabel.font = DesignTokens.Font.number(18, weight: .bold)
        metricLabel.textColor = DesignTokens.Color.accent
        metricLabel.numberOfLines = 1
        metricLabel.adjustsFontSizeToFitWidth = true
        metricLabel.minimumScaleFactor = 0.75
        metricLabel.isHidden = true

        bottomStack.axis = .vertical
        bottomStack.spacing = 3
        bottomStack.alignment = .leading
        bottomStack.isUserInteractionEnabled = false
        bottomStack.translatesAutoresizingMaskIntoConstraints = false
        bottomStack.addArrangedSubview(titleLabel)
        bottomStack.addArrangedSubview(subtitleLabel)
        bottomStack.addArrangedSubview(metricLabel)
        bottomStack.setCustomSpacing(6, after: subtitleLabel)
        addSubview(bottomStack)

        NSLayoutConstraint.activate([
            iconContainer.widthAnchor.constraint(equalToConstant: 38),
            iconContainer.heightAnchor.constraint(equalToConstant: 38),
            iconView.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconContainer.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18),

            badgeLabel.topAnchor.constraint(equalTo: badgeContainer.topAnchor, constant: 3),
            badgeLabel.bottomAnchor.constraint(equalTo: badgeContainer.bottomAnchor, constant: -3),
            badgeLabel.leadingAnchor.constraint(equalTo: badgeContainer.leadingAnchor, constant: 8),
            badgeLabel.trailingAnchor.constraint(equalTo: badgeContainer.trailingAnchor, constant: -8),

            topRow.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            topRow.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            topRow.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),

            bottomStack.topAnchor.constraint(greaterThanOrEqualTo: topRow.bottomAnchor, constant: 12),
            bottomStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            bottomStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            bottomStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14)
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        badgeContainer.layer.cornerRadius = badgeContainer.bounds.height / 2
    }

    func configure(
        symbolName: String,
        symbolTint: UIColor = DesignTokens.Color.accent,
        title: String,
        subtitle: String,
        metric: String? = nil,
        badge: String? = nil
    ) {
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        iconView.image = UIImage(systemName: symbolName, withConfiguration: symbolConfig)
        iconView.tintColor = symbolTint
        iconContainer.backgroundColor = symbolTint.withAlphaComponent(0.14)

        titleLabel.text = title
        subtitleLabel.text = subtitle

        if let metric, !metric.isEmpty {
            metricLabel.text = metric
            metricLabel.isHidden = false
        } else {
            metricLabel.text = nil
            metricLabel.isHidden = true
        }

        if let badge, !badge.isEmpty {
            badgeLabel.font = DesignTokens.Font.wide(9, weight: .heavy)
            badgeLabel.textColor = symbolTint
            badgeLabel.setTracked(badge.uppercased(), kern: 1.0)
            badgeContainer.backgroundColor = symbolTint.withAlphaComponent(0.14)
            badgeContainer.isHidden = false
        } else {
            badgeLabel.attributedText = nil
            badgeContainer.isHidden = true
        }

        accessibilityLabel = [title, metric, subtitle, badge]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}

// MARK: - TacticalHeroBannerControl

/// Featured horizontal modern card launching the Arena Venue Simulator.
final class TacticalHeroBannerControl: UIControl {

    private let gradientLayer = CAGradientLayer()
    private let badgeView = TacticalPillBadge()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let ctaPill = UIView()
    private let ctaLabel = UILabel()
    private let textStack = UIStackView()
    private let arenaPreview = MiniArenaPreviewView()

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
                self.alpha = self.isHighlighted ? 0.94 : 1.0
            }
        }
    }

    private func setupUI() {
        backgroundColor = DesignTokens.Color.surface
        layer.cornerRadius = DesignTokens.Radius.card
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.5
        layer.borderColor = UIColor(white: 1.0, alpha: 0.08).cgColor
        clipsToBounds = true

        isAccessibilityElement = true
        accessibilityTraits = .button

        gradientLayer.colors = [
            UIColor(red: 0.078, green: 0.098, blue: 0.149, alpha: 1).cgColor, // #141926
            UIColor(red: 0.071, green: 0.082, blue: 0.118, alpha: 1).cgColor  // #12151E
        ]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        gradientLayer.zPosition = 0
        layer.insertSublayer(gradientLayer, at: 0)

        titleLabel.font = DesignTokens.Font.wide(17, weight: .heavy)
        titleLabel.textColor = DesignTokens.Color.textPrimary
        titleLabel.numberOfLines = 2

        subtitleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        subtitleLabel.textColor = DesignTokens.Color.textSecondary
        subtitleLabel.numberOfLines = 2

        ctaPill.backgroundColor = DesignTokens.Color.accentGlow
        ctaPill.layer.cornerCurve = .continuous
        ctaPill.clipsToBounds = true
        ctaPill.isUserInteractionEnabled = false

        ctaLabel.font = DesignTokens.Font.wide(10, weight: .heavy)
        ctaLabel.textColor = DesignTokens.Color.accent
        ctaLabel.numberOfLines = 1
        ctaLabel.translatesAutoresizingMaskIntoConstraints = false
        ctaPill.addSubview(ctaLabel)
        NSLayoutConstraint.activate([
            ctaLabel.topAnchor.constraint(equalTo: ctaPill.topAnchor, constant: 6),
            ctaLabel.bottomAnchor.constraint(equalTo: ctaPill.bottomAnchor, constant: -6),
            ctaLabel.leadingAnchor.constraint(equalTo: ctaPill.leadingAnchor, constant: 12),
            ctaLabel.trailingAnchor.constraint(equalTo: ctaPill.trailingAnchor, constant: -12)
        ])

        textStack.axis = .vertical
        textStack.alignment = .leading
        textStack.spacing = 6
        textStack.isUserInteractionEnabled = false
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.addArrangedSubview(badgeView)
        textStack.addArrangedSubview(titleLabel)
        textStack.addArrangedSubview(subtitleLabel)
        textStack.addArrangedSubview(ctaPill)
        textStack.setCustomSpacing(8, after: badgeView)
        textStack.setCustomSpacing(10, after: subtitleLabel)
        addSubview(textStack)

        arenaPreview.isUserInteractionEnabled = false
        arenaPreview.translatesAutoresizingMaskIntoConstraints = false
        addSubview(arenaPreview)

        NSLayoutConstraint.activate([
            textStack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            textStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            textStack.trailingAnchor.constraint(equalTo: arenaPreview.leadingAnchor, constant: -14),
            textStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),

            arenaPreview.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            arenaPreview.centerYAnchor.constraint(equalTo: centerYAnchor),
            arenaPreview.widthAnchor.constraint(equalToConstant: 96),
            arenaPreview.heightAnchor.constraint(equalToConstant: 88)
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradientLayer.frame = bounds
        ctaPill.layer.cornerRadius = ctaPill.bounds.height / 2
        CATransaction.commit()
    }

    func configure(badgeText: String, title: String, subtitle: String, ctaText: String) {
        badgeView.configure(
            text: badgeText,
            symbolName: "checkmark.circle.fill",
            foreground: DesignTokens.Color.success,
            background: DesignTokens.Color.success.withAlphaComponent(0.14),
            border: nil
        )
        titleLabel.text = title
        subtitleLabel.text = subtitle
        ctaLabel.font = DesignTokens.Font.wide(10, weight: .heavy)
        ctaLabel.textColor = DesignTokens.Color.accent
        ctaLabel.setTracked(ctaText.uppercased(), kern: 1.1)

        accessibilityLabel = [badgeText, title, subtitle, ctaText]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}

/// CoreGraphics mini-stadium preview rendered inside `TacticalHeroBannerControl`.
private final class MiniArenaPreviewView: UIView {

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        backgroundColor = .clear
        contentMode = .redraw
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext(), bounds.width > 20, bounds.height > 20 else { return }

        // Stadium floor backdrop
        let floorPath = UIBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 12)
        DesignTokens.Color.surfaceDeep.setFill()
        floorPath.fill()
        DesignTokens.Color.borderSubtle.setStroke()
        floorPath.lineWidth = 1
        floorPath.stroke()

        // Outer blue running track loop
        let trackRect = bounds.insetBy(dx: 10, dy: 10)
        let trackPath = UIBezierPath(roundedRect: trackRect, cornerRadius: min(trackRect.width, trackRect.height) * 0.36)

        DesignTokens.Color.runAccent.withAlphaComponent(0.18).setStroke()
        trackPath.lineWidth = 8
        trackPath.stroke()

        DesignTokens.Color.runAccent.withAlphaComponent(0.9).setStroke()
        trackPath.lineWidth = 2.5
        trackPath.stroke()

        // Central orange RoxZone corridor
        let roxRect = trackRect.insetBy(dx: 14, dy: 18)
        let roxCorridorRect = CGRect(x: roxRect.minX, y: roxRect.midY - 5, width: roxRect.width, height: 10)
        let roxPath = UIBezierPath(roundedRect: roxCorridorRect, cornerRadius: 4)
        DesignTokens.Color.roxZoneAccent.withAlphaComponent(0.28).setFill()
        roxPath.fill()
        DesignTokens.Color.roxZoneAccent.withAlphaComponent(0.85).setStroke()
        roxPath.lineWidth = 1
        roxPath.stroke()

        // IN / OUT arch indicators
        let inGate = UIBezierPath(roundedRect: CGRect(x: roxRect.minX - 3, y: trackRect.minY - 2, width: 6, height: 4), cornerRadius: 2)
        DesignTokens.Color.accent.setFill()
        inGate.fill()
        let outGate = UIBezierPath(roundedRect: CGRect(x: roxRect.maxX - 3, y: trackRect.maxY - 2, width: 6, height: 4), cornerRadius: 2)
        DesignTokens.Color.accent.setFill()
        outGate.fill()

        // 2x4 gold station dots
        let dotSize: CGFloat = 4
        let cols = 4
        let stepX = roxRect.width / CGFloat(cols)
        let topRowY = roxCorridorRect.minY - 7
        let bottomRowY = roxCorridorRect.maxY + 3

        ctx.setFillColor(DesignTokens.Color.accent.cgColor)
        for col in 0..<cols {
            let dotX = roxRect.minX + stepX * (CGFloat(col) + 0.5) - dotSize * 0.5
            ctx.fillEllipse(in: CGRect(x: dotX, y: topRowY, width: dotSize, height: dotSize))
            ctx.fillEllipse(in: CGRect(x: dotX, y: bottomRowY, width: dotSize, height: dotSize))
        }

        // Glowing white/gold athlete dot on the upper-right track curve
        let athleteCenter = CGPoint(x: trackRect.maxX - 6, y: trackRect.minY + 11)
        let glowRect = CGRect(x: athleteCenter.x - 6, y: athleteCenter.y - 6, width: 12, height: 12)
        ctx.setFillColor(DesignTokens.Color.accent.withAlphaComponent(0.32).cgColor)
        ctx.fillEllipse(in: glowRect)

        let ringRect = CGRect(x: athleteCenter.x - 3.5, y: athleteCenter.y - 3.5, width: 7, height: 7)
        ctx.setFillColor(DesignTokens.Color.accent.cgColor)
        ctx.fillEllipse(in: ringRect)

        let coreRect = CGRect(x: athleteCenter.x - 2, y: athleteCenter.y - 2, width: 4, height: 4)
        ctx.setFillColor(UIColor.white.cgColor)
        ctx.fillEllipse(in: coreRect)
    }
}

// MARK: - SegmentLegendBarView

/// Compact horizontal legend row for segment types and goal deltas.
final class SegmentLegendBarView: UIView {

    private let stackView = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func setupUI() {
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.distribution = .equalSpacing
        stackView.spacing = 10
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)

        stackView.addArrangedSubview(makeItem(colors: [DesignTokens.Color.runAccent], title: "RUN"))
        stackView.addArrangedSubview(makeItem(colors: [DesignTokens.Color.roxZoneAccent], title: "ROXZONE"))
        stackView.addArrangedSubview(makeItem(colors: [DesignTokens.Color.accent], title: "STATION"))
        stackView.addArrangedSubview(makeItem(colors: [DesignTokens.Color.accent, DesignTokens.Color.overGoal], title: "AHEAD / BEHIND"))

        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    private func makeItem(colors: [UIColor], title: String) -> UIView {
        let itemStack = UIStackView()
        itemStack.axis = .horizontal
        itemStack.alignment = .center
        itemStack.spacing = 4

        let swatchStack = UIStackView()
        swatchStack.axis = .horizontal
        swatchStack.alignment = .center
        swatchStack.spacing = 2
        for color in colors {
            let swatch = UIView()
            swatch.backgroundColor = color
            swatch.layer.cornerRadius = 3
            swatch.clipsToBounds = true
            swatch.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                swatch.widthAnchor.constraint(equalToConstant: 6),
                swatch.heightAnchor.constraint(equalToConstant: 6)
            ])
            swatchStack.addArrangedSubview(swatch)
        }

        let label = UILabel()
        label.font = .systemFont(ofSize: 10, weight: .bold)
        label.textColor = DesignTokens.Color.textSecondary
        label.setTracked(title, kern: 0.8)
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.8

        itemStack.addArrangedSubview(swatchStack)
        itemStack.addArrangedSubview(label)
        return itemStack
    }
}
