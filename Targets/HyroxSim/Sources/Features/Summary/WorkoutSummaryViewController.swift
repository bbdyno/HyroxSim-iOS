//
//  WorkoutSummaryViewController.swift
//  HyroxSim
//
//  Created by bbdyno on 4/7/26.
//

import StoreKit
import UIKit
import HyroxCore

@MainActor
protocol WorkoutSummaryViewControllerDelegate: AnyObject {
    func summaryDidTapDone()
    /// 이 기록을 실제 대회 기록과 비교해 보기.
    func summaryDidTapLevel(for workout: CompletedWorkout)
    /// 이 기록을 아레나 맵 위에서 재생해 보기.
    func summaryDidTapVenueReplay(for workout: CompletedWorkout)
}

extension WorkoutSummaryViewControllerDelegate {
    func summaryDidTapVenueReplay(for workout: CompletedWorkout) {}
}

final class WorkoutSummaryViewController: UIViewController {

    private enum Layout {
        static let badgeWidth: CGFloat = 30
        static let timeWidth: CGFloat = 68
        static let deltaWidth: CGFloat = 52
        static let chevronWidth: CGFloat = 12
        static let rowSpacing: CGFloat = 8
    }

    weak var delegate: WorkoutSummaryViewControllerDelegate?
    /// 공유 카드에 넣을 "상위 몇 %". 공식 코스가 아니거나 데이터가 없으면 nil 을 돌려준다.
    var levelTopPercentProvider: ((CompletedWorkout) -> Double?)?

    private let viewModel: WorkoutSummaryViewModel
    private let reviewGate: ReviewRequestGate
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private var expandedRunGroups: Set<String> = []
    private var detailContainers: [String: UIView] = [:]
    private var chevronViews: [String: UIImageView] = [:]

    init(viewModel: WorkoutSummaryViewModel, reviewGate: ReviewRequestGate? = nil) {
        self.viewModel = viewModel
        self.reviewGate = reviewGate ?? ReviewRequestGate()
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = HyroxSimStrings.Localizable.Nav.summary
        view.backgroundColor = DesignTokens.Color.background
        navigationItem.largeTitleDisplayMode = .never
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        let doneItem = UIBarButtonItem(
            image: UIImage(systemName: "xmark", withConfiguration: symbolConfig),
            style: .plain,
            target: self,
            action: #selector(doneTapped)
        )
        doneItem.tintColor = DesignTokens.Color.textPrimary
        navigationItem.leftBarButtonItem = doneItem

        let actionItem = UIBarButtonItem(
            image: UIImage(systemName: "square.and.arrow.up", withConfiguration: symbolConfig),
            style: .plain,
            target: self,
            action: #selector(shareTapped)
        )
        actionItem.tintColor = DesignTokens.Color.accent
        navigationItem.rightBarButtonItem = actionItem

        applyDarkNavigationStyle()
        setupScrollView()
        rebuildContent()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        requestReviewIfEarned()
    }

    @objc private func doneTapped() {
        delegate?.summaryDidTapDone()
    }

    /// 방금 끝난 운동이 조건을 만족할 때만 스토어 리뷰 시트를 띄운다.
    ///
    /// 조건 판단은 `ReviewRequestGate` 가 한다. 시트를 실제로 띄울 수 없으면(씬이 없으면)
    /// 아무 기록도 남기지 않아서, 다음 기회에 다시 판단된다.
    private func requestReviewIfEarned() {
        guard let scene = view.window?.windowScene else { return }
        guard reviewGate.evaluate(viewModel.workout) else { return }

        SKStoreReviewController.requestReview(in: scene)
        reviewGate.markRequested()
    }

    /// 공유 레이아웃을 고르는 화면을 띄운다. 이미지는 여기서 한 번만 그린다.
    @objc private func shareTapped() {
        let workout = viewModel.workout
        let data = ShareCardData(workout: workout, topPercent: levelTopPercentProvider?(workout))
        let renderer = ShareTemplateRenderer(data: data)
        let images: [ShareTemplate: UIImage] = [
            .classic: SummaryShareCardRenderer(content: viewModel.shareCardContent).makeImage(),
            .bigNumber: renderer.makeImage(.bigNumber),
            .splits: renderer.makeImage(.splits)
        ]
        let picker = ShareTemplatePickerViewController(images: images, shareText: viewModel.shareText)
        let nav = UINavigationController(rootViewController: picker)
        nav.applyDarkTheme()
        if let sheet = nav.sheetPresentationController { sheet.detents = [.large()] }
        present(nav, animated: true)
    }

    private func applyDarkNavigationStyle() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = DesignTokens.Color.background
        appearance.shadowColor = .clear
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.buttonAppearance.normal.titleTextAttributes = [.foregroundColor: DesignTokens.Color.accent]
        appearance.doneButtonAppearance.normal.titleTextAttributes = [.foregroundColor: DesignTokens.Color.accent]
        navigationItem.standardAppearance = appearance
        navigationItem.scrollEdgeAppearance = appearance
        navigationItem.compactAppearance = appearance
        navigationController?.navigationBar.tintColor = DesignTokens.Color.accent
    }

    private func setupScrollView() {
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 0
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        let margin: CGFloat = 24
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: margin),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: margin),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -margin),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -margin)
        ])
    }

    private func rebuildContent() {
        contentStack.arrangedSubviews.forEach { view in
            contentStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        detailContainers.removeAll()
        chevronViews.removeAll()

        buildContent()
    }

    private func buildContent() {
        addHeroHeaderCard()
        addSpacer(14)
        addGapCard()
        addActionBentoRow()

        let splitsCard = TacticalCardView()
        splitsCard.backgroundColor = Self.cardSurfaceColor
        splitsCard.layer.cornerRadius = 22
        splitsCard.layer.borderWidth = 0.5
        splitsCard.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        let splitsStack = UIStackView()
        splitsStack.axis = .vertical
        splitsStack.spacing = 4
        splitsStack.translatesAutoresizingMaskIntoConstraints = false
        splitsCard.addSubview(splitsStack)
        NSLayoutConstraint.activate([
            splitsStack.topAnchor.constraint(equalTo: splitsCard.topAnchor, constant: 14),
            splitsStack.leadingAnchor.constraint(equalTo: splitsCard.leadingAnchor, constant: 14),
            splitsStack.trailingAnchor.constraint(equalTo: splitsCard.trailingAnchor, constant: -14),
            splitsStack.bottomAnchor.constraint(equalTo: splitsCard.bottomAnchor, constant: -14)
        ])

        splitsStack.addArrangedSubview(makeTableHeader(["Split", "Time", "Delta"]))
        splitsStack.addArrangedSubview(makeSeparatorView())
        splitsStack.setCustomSpacing(8, after: splitsStack.arrangedSubviews.last!)

        for section in viewModel.sections {
            if let runGroup = section.runGroup {
                let isExpandable = runGroup.detailItems.count > 1
                let isExpanded = expandedRunGroups.contains(runGroup.id)
                splitsStack.addArrangedSubview(makeRunGroupSection(runGroup, expandable: isExpandable, expanded: isExpanded))
            }

            if let station = section.station {
                splitsStack.addArrangedSubview(makeStationRow(station))
            }
        }
        contentStack.addArrangedSubview(splitsCard)
        addSpacer(14)

        let totalsCard = TacticalCardView()
        totalsCard.backgroundColor = Self.cardSurfaceColor
        totalsCard.layer.cornerRadius = 22
        totalsCard.layer.borderWidth = 0.5
        totalsCard.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        let totalsStack = UIStackView()
        totalsStack.axis = .vertical
        totalsStack.spacing = 6
        totalsStack.translatesAutoresizingMaskIntoConstraints = false
        totalsCard.addSubview(totalsStack)
        NSLayoutConstraint.activate([
            totalsStack.topAnchor.constraint(equalTo: totalsCard.topAnchor, constant: 14),
            totalsStack.leadingAnchor.constraint(equalTo: totalsCard.leadingAnchor, constant: 14),
            totalsStack.trailingAnchor.constraint(equalTo: totalsCard.trailingAnchor, constant: -14),
            totalsStack.bottomAnchor.constraint(equalTo: totalsCard.bottomAnchor, constant: -14)
        ])

        totalsStack.addArrangedSubview(makeSummaryRow("Roxzone Time", viewModel.totalRoxZoneTimeText, highlighted: true))
        totalsStack.addArrangedSubview(makeSummaryRow("Run Total", viewModel.totalRunTimeText, highlighted: true))
        totalsStack.addArrangedSubview(makeSummaryRow("Avg Pace", viewModel.averagePaceText))
        totalsStack.setCustomSpacing(10, after: totalsStack.arrangedSubviews.last!)
        totalsStack.addArrangedSubview(makeHeartRateRow())
        if let zonesSection = makeHeartRateZonesSection() {
            totalsStack.setCustomSpacing(12, after: totalsStack.arrangedSubviews.last!)
            totalsStack.addArrangedSubview(zonesSection)
        }
        contentStack.addArrangedSubview(totalsCard)
        addSpacer(12)
    }

    private static let cardSurfaceColor = UIColor(red: 0.075, green: 0.086, blue: 0.125, alpha: 1) // #131620
    private static let bentoTileSurfaceColor = UIColor(red: 0.078, green: 0.094, blue: 0.141, alpha: 1) // #141824

    // MARK: - 액션 벤토

    /// 공식 코스 기록일 때만 "내 수준 보기"를 함께 표시하고, 아니면 경기장 맵 리플레이만 전체 폭으로 표시한다.
    private func addActionBentoRow() {
        let row = UIStackView()
        row.axis = .horizontal
        row.distribution = .fillEqually
        row.spacing = 10

        let showsLevelEntry = viewModel.workout.isStandardHyroxCourse && viewModel.workout.division != nil
        if showsLevelEntry {
            let levelTile = makeActionBentoTile(
                identifier: "summary.level",
                symbolName: "chart.bar.fill",
                symbolTint: DesignTokens.Color.accent,
                title: HyroxSimStrings.Localizable.Summary.Action.level
            ) { [weak self] in
                guard let self else { return }
                self.delegate?.summaryDidTapLevel(for: self.viewModel.workout)
            }
            row.addArrangedSubview(levelTile)
        }

        let venueTile = makeActionBentoTile(
            identifier: "summary.venueReplay",
            symbolName: "map.fill",
            symbolTint: DesignTokens.Color.runAccent,
            title: HyroxSimStrings.Localizable.Summary.Action.venueReplay
        ) { [weak self] in
            guard let self else { return }
            self.delegate?.summaryDidTapVenueReplay(for: self.viewModel.workout)
        }
        row.addArrangedSubview(venueTile)

        contentStack.addArrangedSubview(row)
        addSpacer(14)
    }

    private func makeActionBentoTile(
        identifier: String,
        symbolName: String,
        symbolTint: UIColor,
        title: String,
        handler: @escaping () -> Void
    ) -> UIButton {
        let button = UIButton(type: .custom)
        button.backgroundColor = Self.bentoTileSurfaceColor
        button.layer.cornerRadius = 18
        button.layer.cornerCurve = .continuous
        button.layer.borderWidth = 0.5
        button.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        button.clipsToBounds = true
        button.accessibilityIdentifier = identifier
        button.accessibilityLabel = title

        let iconPod = UIView()
        iconPod.backgroundColor = symbolTint.withAlphaComponent(0.14)
        iconPod.layer.cornerRadius = 10
        iconPod.layer.cornerCurve = .continuous
        iconPod.clipsToBounds = true
        iconPod.isUserInteractionEnabled = false
        iconPod.translatesAutoresizingMaskIntoConstraints = false

        let icon = UIImageView(image: UIImage(
            systemName: symbolName,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
        ))
        icon.tintColor = symbolTint
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        iconPod.addSubview(icon)

        let chevron = UIImageView(image: UIImage(
            systemName: "chevron.right",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        ))
        chevron.tintColor = DesignTokens.Color.textTertiary
        chevron.contentMode = .scaleAspectFit
        chevron.setContentHuggingPriority(.required, for: .horizontal)

        let topRow = UIStackView(arrangedSubviews: [iconPod, UIView(), chevron])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 8

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 14, weight: .bold)
        titleLabel.textColor = DesignTokens.Color.textPrimary
        titleLabel.numberOfLines = 2
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.8

        let stack = UIStackView(arrangedSubviews: [topRow, titleLabel])
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 12
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(stack)

        NSLayoutConstraint.activate([
            iconPod.widthAnchor.constraint(equalToConstant: 36),
            iconPod.heightAnchor.constraint(equalToConstant: 36),
            icon.centerXAnchor.constraint(equalTo: iconPod.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: iconPod.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 18),
            icon.heightAnchor.constraint(equalToConstant: 18),

            stack.topAnchor.constraint(equalTo: button.topAnchor, constant: 14),
            stack.bottomAnchor.constraint(equalTo: button.bottomAnchor, constant: -14),
            stack.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -14)
        ])

        button.addAction(UIAction { _ in handler() }, for: .touchUpInside)
        return button
    }

    // MARK: - 격차 분석 카드

    private func addGapCard() {
        let card = viewModel.gapCard
        guard card.isVisible else { return }

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6

        let titleLabel = makeLabel(
            card.title.uppercased(),
            font: .systemFont(ofSize: 12, weight: .black),
            color: DesignTokens.Color.accent
        )
        stack.addArrangedSubview(titleLabel)

        if let subtitle = card.subtitle {
            stack.addArrangedSubview(
                makeLabel(subtitle, font: .systemFont(ofSize: 11, weight: .medium), color: DesignTokens.Color.textTertiary)
            )
        }

        if let message = card.message {
            let messageLabel = makeLabel(
                message,
                font: .systemFont(ofSize: 13, weight: card.status == .gaps ? .bold : .medium),
                color: card.status == .gaps ? DesignTokens.Color.textPrimary : DesignTokens.Color.textSecondary
            )
            messageLabel.numberOfLines = 0
            stack.addArrangedSubview(messageLabel)
        }

        if !card.rows.isEmpty {
            stack.addArrangedSubview(makeSpacerView(4))
            for row in card.rows {
                stack.addArrangedSubview(makeGapRow(row))
            }
        }

        if let remainderText = card.remainderText {
            stack.addArrangedSubview(
                makeLabel(remainderText, font: .systemFont(ofSize: 11, weight: .medium), color: DesignTokens.Color.textTertiary)
            )
        }

        let container = UIView()
        container.backgroundColor = Self.cardSurfaceColor
        container.layer.cornerRadius = 22
        container.layer.cornerCurve = .continuous
        container.layer.borderWidth = 0.5
        container.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        container.clipsToBounds = true
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -16)
        ])

        contentStack.addArrangedSubview(container)
        addSpacer(12)
    }

    private func makeGapRow(_ row: WorkoutSummaryViewModel.GapRow) -> UIView {
        let titleLabel = makeLabel(row.title, font: .systemFont(ofSize: 13, weight: .semibold), color: DesignTokens.Color.textPrimary)
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let deltaLabel = makeLabel(
            row.deltaText,
            font: .monospacedDigitSystemFont(ofSize: 14, weight: .black),
            color: accentColor(for: row.accent)
        )
        deltaLabel.textAlignment = .right
        deltaLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let headerRow = UIStackView(arrangedSubviews: [titleLabel, deltaLabel])
        headerRow.axis = .horizontal
        headerRow.alignment = .firstBaseline
        headerRow.spacing = Layout.rowSpacing

        let shareLabel = makeLabel(row.shareText, font: .systemFont(ofSize: 10, weight: .medium), color: DesignTokens.Color.textTertiary)

        let stack = UIStackView(arrangedSubviews: [headerRow, makeGapBar(ratio: row.barRatio, accent: row.accent), shareLabel])
        stack.axis = .vertical
        stack.spacing = 4

        let container = UIView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 5),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -5)
        ])
        return container
    }

    private func makeGapBar(ratio: Double, accent: WorkoutSummaryViewModel.AccentKind) -> UIView {
        let track = UIView()
        track.backgroundColor = DesignTokens.Color.surfaceElevated
        track.layer.cornerRadius = 3
        track.layer.cornerCurve = .continuous
        track.clipsToBounds = true
        track.translatesAutoresizingMaskIntoConstraints = false
        track.heightAnchor.constraint(equalToConstant: 6).isActive = true

        let fill = UIView()
        fill.backgroundColor = accentColor(for: accent)
        fill.layer.cornerRadius = 3
        fill.layer.cornerCurve = .continuous
        fill.translatesAutoresizingMaskIntoConstraints = false
        track.addSubview(fill)

        // multiplier 는 0 이 될 수 없다. 아주 작은 격차도 막대가 보이도록 최소 폭을 준다.
        let clamped = ratio.isFinite ? min(1, max(0.04, ratio)) : 0.04
        NSLayoutConstraint.activate([
            fill.topAnchor.constraint(equalTo: track.topAnchor),
            fill.bottomAnchor.constraint(equalTo: track.bottomAnchor),
            fill.leadingAnchor.constraint(equalTo: track.leadingAnchor),
            fill.widthAnchor.constraint(equalTo: track.widthAnchor, multiplier: CGFloat(clamped))
        ])
        return track
    }

    private func accentColor(for accent: WorkoutSummaryViewModel.AccentKind) -> UIColor {
        switch accent {
        case .run:
            return DesignTokens.Color.runAccent
        case .roxZone:
            return DesignTokens.Color.roxZoneAccent
        case .station:
            return DesignTokens.Color.stationAccent
        }
    }

    // MARK: - 심박 존

    /// 최대 심박을 알 때만 존 분포를 그린다. 뷰모델이 빈 배열을 주면 섹션 자체를 만들지 않는다.
    private func makeHeartRateZonesSection() -> UIView? {
        let zones = viewModel.heartRateZoneDistribution.filter { $0.ratio > 0 }
        guard !zones.isEmpty else { return nil }

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8

        stack.addArrangedSubview(
            makeLabel(
                HyroxSimStrings.Localizable.Summary.Zones.title.uppercased(),
                font: .systemFont(ofSize: 11, weight: .black),
                color: DesignTokens.Color.accent
            )
        )

        let barView = StackedZoneBarView()
        barView.layer.cornerRadius = 6
        barView.layer.cornerCurve = .continuous
        barView.zones = zones.map {
            StackedZoneBarView.ZoneData(
                zone: $0.zone,
                ratio: $0.ratio,
                durationText: $0.durationText
            )
        }
        stack.addArrangedSubview(barView)
        return stack
    }

    private func makeSpacerView(_ height: CGFloat) -> UIView {
        let spacer = UIView()
        spacer.heightAnchor.constraint(equalToConstant: height).isActive = true
        return spacer
    }

    private func addHeroHeaderCard() {
        let card = TacticalCardView()
        card.backgroundColor = Self.cardSurfaceColor
        card.layer.cornerRadius = 22
        card.layer.borderWidth = 0.5
        card.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        card.showsCornerBrackets = true

        let finishBadge = TacticalPillBadge()
        finishBadge.configure(
            text: "FINISH · \(viewModel.titleText.uppercased())",
            foreground: DesignTokens.Color.accent,
            background: UIColor(white: 1.0, alpha: 0.08),
            border: DesignTokens.Color.borderSubtle
        )

        let dateLabel = UILabel()
        dateLabel.text = viewModel.dateText
        dateLabel.font = .systemFont(ofSize: 11.5, weight: .medium)
        dateLabel.textColor = DesignTokens.Color.textTertiary
        dateLabel.textAlignment = .right
        dateLabel.setContentHuggingPriority(.required, for: .horizontal)

        let topRow = UIStackView(arrangedSubviews: [finishBadge, UIView()])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 8

        let totalLabel = UILabel()
        totalLabel.text = viewModel.totalTimeText
        totalLabel.font = DesignTokens.Font.number(58)
        totalLabel.textColor = DesignTokens.Color.textPrimary
        totalLabel.adjustsFontSizeToFitWidth = true
        totalLabel.minimumScaleFactor = 0.5

        let hasGoal = viewModel.totalGoalText != "—"

        let goalLabel = UILabel()
        goalLabel.font = .systemFont(ofSize: 12, weight: .bold)
        goalLabel.textColor = DesignTokens.Color.textSecondary
        goalLabel.setTracked(
            hasGoal ? HyroxSimStrings.Localizable.Summary.goalFormat(viewModel.totalGoalText).uppercased() : "",
            kern: 0.8
        )
        goalLabel.isHidden = !hasGoal

        let deltaPill = TacticalPillBadge()
        let deltaToneColor = color(for: viewModel.totalDelta.tone)
        deltaPill.configure(
            text: viewModel.totalDelta.text,
            foreground: deltaToneColor,
            background: deltaToneColor.withAlphaComponent(0.14),
            border: nil
        )
        deltaPill.isHidden = !hasGoal

        let goalRow = UIStackView(arrangedSubviews: [goalLabel, deltaPill, UIView(), dateLabel])
        goalRow.axis = .horizontal
        goalRow.alignment = .center
        goalRow.spacing = 8

        let stack = UIStackView(arrangedSubviews: [topRow, totalLabel, goalRow])
        stack.axis = .vertical
        stack.spacing = 6
        stack.setCustomSpacing(10, after: topRow)

        let cells = SegmentStripView.cells(for: viewModel.workout)
        if !cells.isEmpty {
            let strip = SegmentStripView(cellHeight: 12)
            strip.cells = cells
            stack.setCustomSpacing(14, after: hasGoal ? goalRow : totalLabel)
            stack.addArrangedSubview(strip)

            let judged = cells.filter { $0 != .neutral }
            if !judged.isEmpty {
                let ahead = judged.filter { $0 == .ahead }.count
                let caption = UILabel()
                caption.font = .systemFont(ofSize: 10, weight: .bold)
                caption.textColor = DesignTokens.Color.textSecondary
                caption.setTracked("\(ahead) OF \(judged.count) SEGMENTS AHEAD OF GOAL", kern: 1)
                stack.setCustomSpacing(8, after: strip)
                stack.addArrangedSubview(caption)
            }
        }

        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 18),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -18),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18)
        ])

        contentStack.addArrangedSubview(card)
    }

    private func makeTableHeader(_ columns: [String]) -> UIView {
        let row = UIStackView()
        row.alignment = .center
        row.spacing = Layout.rowSpacing

        let leadSpacer = UIView()
        leadSpacer.translatesAutoresizingMaskIntoConstraints = false
        leadSpacer.widthAnchor.constraint(equalToConstant: Layout.badgeWidth).isActive = true
        row.addArrangedSubview(leadSpacer)

        let splitLabel = makeLabel(columns[0].uppercased(), font: .systemFont(ofSize: 10, weight: .bold), color: DesignTokens.Color.textSecondary)
        row.addArrangedSubview(splitLabel)

        let timeLabel = makeLabel(columns[1].uppercased(), font: .systemFont(ofSize: 10, weight: .bold), color: DesignTokens.Color.textSecondary)
        timeLabel.textAlignment = .right
        timeLabel.widthAnchor.constraint(equalToConstant: Layout.timeWidth).isActive = true
        row.addArrangedSubview(timeLabel)

        let deltaLabel = makeLabel(columns[2].uppercased(), font: .systemFont(ofSize: 10, weight: .bold), color: DesignTokens.Color.textSecondary)
        deltaLabel.textAlignment = .right
        deltaLabel.widthAnchor.constraint(equalToConstant: Layout.deltaWidth).isActive = true
        row.addArrangedSubview(deltaLabel)

        let trailingSpacer = UIView()
        trailingSpacer.translatesAutoresizingMaskIntoConstraints = false
        trailingSpacer.widthAnchor.constraint(equalToConstant: Layout.chevronWidth).isActive = true
        row.addArrangedSubview(trailingSpacer)

        return row
    }

    private func addRunGroupRow(
        _ runGroup: WorkoutSummaryViewModel.RunGroupItem,
        expandable: Bool,
        expanded: Bool
    ) -> UIView {
        let row = UIStackView()
        row.alignment = .center
        row.spacing = Layout.rowSpacing

        let leadSpacer = UIView()
        leadSpacer.translatesAutoresizingMaskIntoConstraints = false
        leadSpacer.widthAnchor.constraint(equalToConstant: Layout.badgeWidth).isActive = true
        leadSpacer.heightAnchor.constraint(equalToConstant: 18).isActive = true
        row.addArrangedSubview(leadSpacer)

        let titleLabel = makeLabel(
            runGroupDisplayTitle(runGroup),
            font: .systemFont(ofSize: 14, weight: .semibold),
            color: DesignTokens.Color.textPrimary
        )
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(titleLabel)

        let timeLabel = makeLabel(
            runGroup.durationText,
            font: .monospacedDigitSystemFont(ofSize: 14, weight: .medium),
            color: DesignTokens.Color.textPrimary
        )
        timeLabel.textAlignment = .right
        timeLabel.widthAnchor.constraint(equalToConstant: Layout.timeWidth).isActive = true
        row.addArrangedSubview(timeLabel)

        let deltaLabel = makeLabel(
            runGroup.delta.text,
            font: .monospacedDigitSystemFont(ofSize: 12, weight: .bold),
            color: color(for: runGroup.delta.tone)
        )
        deltaLabel.textAlignment = .right
        styleDeltaChip(deltaLabel, tone: runGroup.delta.tone)
        deltaLabel.widthAnchor.constraint(equalToConstant: Layout.deltaWidth).isActive = true
        row.addArrangedSubview(deltaLabel)

        if expandable {
            let chevron = UIImageView(image: UIImage(systemName: expanded ? "chevron.down" : "chevron.right"))
            chevron.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 11, weight: .bold)
            chevron.tintColor = DesignTokens.Color.textSecondary
            chevron.contentMode = .scaleAspectFit
            chevron.translatesAutoresizingMaskIntoConstraints = false
            chevron.widthAnchor.constraint(equalToConstant: Layout.chevronWidth).isActive = true
            row.addArrangedSubview(chevron)
            chevronViews[runGroup.id] = chevron
        } else {
            let spacer = UIView()
            spacer.translatesAutoresizingMaskIntoConstraints = false
            spacer.widthAnchor.constraint(equalToConstant: Layout.chevronWidth).isActive = true
            row.addArrangedSubview(spacer)
        }

        let container = UIView()
        container.isUserInteractionEnabled = expandable
        container.accessibilityIdentifier = runGroup.id
        if expandable {
            let tap = UITapGestureRecognizer(target: self, action: #selector(runGroupTapped(_:)))
            container.addGestureRecognizer(tap)
        }

        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 5),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -5)
        ])
        return container
    }

    private func makeRunGroupSection(
        _ runGroup: WorkoutSummaryViewModel.RunGroupItem,
        expandable: Bool,
        expanded: Bool
    ) -> UIView {
        let sectionStack = UIStackView()
        sectionStack.axis = .vertical
        sectionStack.spacing = 0

        let mainRow = addRunGroupRow(runGroup, expandable: expandable, expanded: expanded)
        sectionStack.addArrangedSubview(mainRow)

        let detailsContainer = UIStackView()
        detailsContainer.axis = .vertical
        detailsContainer.spacing = 0
        detailsContainer.isHidden = !expanded

        for detail in runGroup.detailItems {
            detailsContainer.addArrangedSubview(makeDetailRow(detail))
        }

        if expandable {
            detailContainers[runGroup.id] = detailsContainer
            sectionStack.addArrangedSubview(detailsContainer)
        }

        return sectionStack
    }

    private func makeDetailRow(_ detail: WorkoutSummaryViewModel.DetailItem) -> UIView {
        let row = UIStackView()
        row.alignment = .center
        row.spacing = Layout.rowSpacing

        let leadSpacer = UIView()
        leadSpacer.translatesAutoresizingMaskIntoConstraints = false
        leadSpacer.widthAnchor.constraint(equalToConstant: Layout.badgeWidth).isActive = true
        row.addArrangedSubview(leadSpacer)

        let titleLabel = makeLabel(detail.title, font: .systemFont(ofSize: 13, weight: .medium), color: detailTitleColor(for: detail.accent))
        row.addArrangedSubview(titleLabel)

        let timeLabel = makeLabel(
            detail.durationText,
            font: .monospacedDigitSystemFont(ofSize: 13, weight: .medium),
            color: DesignTokens.Color.textPrimary
        )
        timeLabel.textAlignment = .right
        timeLabel.widthAnchor.constraint(equalToConstant: Layout.timeWidth).isActive = true
        row.addArrangedSubview(timeLabel)

        let deltaLabel = makeLabel(
            detail.delta.text,
            font: .monospacedDigitSystemFont(ofSize: 11, weight: .bold),
            color: color(for: detail.delta.tone)
        )
        deltaLabel.textAlignment = .right
        deltaLabel.widthAnchor.constraint(equalToConstant: Layout.deltaWidth).isActive = true
        row.addArrangedSubview(deltaLabel)

        let chevronSpacer = UIView()
        chevronSpacer.translatesAutoresizingMaskIntoConstraints = false
        chevronSpacer.widthAnchor.constraint(equalToConstant: Layout.chevronWidth).isActive = true
        row.addArrangedSubview(chevronSpacer)

        let container = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 3),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -3)
        ])
        return container
    }

    private func makeStationRow(_ station: WorkoutSummaryViewModel.SectionStationItem) -> UIView {
        let row = UIStackView()
        row.alignment = .center
        row.spacing = Layout.rowSpacing

        row.addArrangedSubview(makeBadge(text: String(format: "%02d", station.index)))

        let titleLabel = makeLabel(station.title, font: .systemFont(ofSize: 15, weight: .bold), color: DesignTokens.Color.textPrimary)
        row.addArrangedSubview(titleLabel)

        let timeLabel = makeLabel(
            station.durationText,
            font: .monospacedDigitSystemFont(ofSize: 14, weight: .semibold),
            color: DesignTokens.Color.textPrimary
        )
        timeLabel.textAlignment = .right
        timeLabel.widthAnchor.constraint(equalToConstant: Layout.timeWidth).isActive = true
        row.addArrangedSubview(timeLabel)

        let deltaLabel = makeLabel(
            station.delta.text,
            font: .monospacedDigitSystemFont(ofSize: 12, weight: .bold),
            color: color(for: station.delta.tone)
        )
        deltaLabel.textAlignment = .right
        styleDeltaChip(deltaLabel, tone: station.delta.tone)
        deltaLabel.widthAnchor.constraint(equalToConstant: Layout.deltaWidth).isActive = true
        row.addArrangedSubview(deltaLabel)

        let chevronSpacer = UIView()
        chevronSpacer.translatesAutoresizingMaskIntoConstraints = false
        chevronSpacer.widthAnchor.constraint(equalToConstant: Layout.chevronWidth).isActive = true
        row.addArrangedSubview(chevronSpacer)

        let container = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 5),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -5)
        ])
        return container
    }

    private func makeSummaryRow(_ label: String, _ value: String, highlighted: Bool = false) -> UIView {
        let row = UIStackView()
        row.distribution = .fill

        let labelColor = highlighted ? DesignTokens.Color.accent : DesignTokens.Color.textSecondary
        let valueColor = highlighted ? DesignTokens.Color.accent : DesignTokens.Color.textPrimary

        let labelView = makeLabel(
            label,
            font: .systemFont(ofSize: 13, weight: highlighted ? .bold : .medium),
            color: labelColor
        )
        row.addArrangedSubview(labelView)

        let valueView = makeLabel(
            value,
            font: .monospacedDigitSystemFont(ofSize: 13, weight: .semibold),
            color: valueColor
        )
        valueView.textAlignment = .right
        row.addArrangedSubview(valueView)

        let container = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 3),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -3)
        ])
        return container
    }

    private func makeHeartRateRow() -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 10
        row.distribution = .fillEqually

        row.addArrangedSubview(
            makeHeartMetricCell(
                symbolName: "heart",
                title: "Avg HR",
                value: viewModel.averageHeartRateText
            )
        )
        row.addArrangedSubview(
            makeHeartMetricCell(
                symbolName: "heart.fill",
                title: "Max HR",
                value: viewModel.maxHeartRateText
            )
        )

        return row
    }

    private func makeHeartMetricCell(symbolName: String, title: String, value: String) -> UIView {
        let icon = UIImageView(image: UIImage(systemName: symbolName))
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 11, weight: .bold)
        icon.tintColor = DesignTokens.Color.accent
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 12).isActive = true

        let titleLabel = makeLabel(title, font: .systemFont(ofSize: 12.5, weight: .medium), color: DesignTokens.Color.textSecondary)

        let leading = UIStackView(arrangedSubviews: [icon, titleLabel])
        leading.axis = .horizontal
        leading.spacing = 6
        leading.alignment = .center

        let valueLabel = makeLabel(
            value,
            font: .monospacedDigitSystemFont(ofSize: 13, weight: .semibold),
            color: DesignTokens.Color.textPrimary
        )
        valueLabel.textAlignment = .right

        let row = UIStackView(arrangedSubviews: [leading, valueLabel])
        row.axis = .horizontal
        row.alignment = .center
        row.distribution = .fill

        let container = UIView()
        container.backgroundColor = Self.bentoTileSurfaceColor
        container.layer.cornerRadius = 14
        container.layer.cornerCurve = .continuous
        container.layer.borderWidth = 0.5
        container.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        container.clipsToBounds = true
        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10)
        ])
        return container
    }

    private func makeBadge(text: String) -> UIView {
        let container = UIView()
        container.backgroundColor = DesignTokens.Color.accent
        container.layer.cornerRadius = 6
        container.layer.cornerCurve = .continuous
        container.clipsToBounds = true
        container.translatesAutoresizingMaskIntoConstraints = false
        container.widthAnchor.constraint(equalToConstant: 30).isActive = true
        container.heightAnchor.constraint(equalToConstant: 18).isActive = true

        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 10, weight: .black)
        label.textColor = .black
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)

        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])

        return container
    }

    private func runGroupDisplayTitle(_ runGroup: WorkoutSummaryViewModel.RunGroupItem) -> String {
        let hasRox = runGroup.detailItems.contains { $0.accent == .roxZone }
        return hasRox ? "Running \(runGroup.index) + Rox Zone" : "Running \(runGroup.index)"
    }

    private func detailTitleColor(for accent: WorkoutSummaryViewModel.DetailItem.Accent) -> UIColor {
        switch accent {
        case .run:
            return DesignTokens.Color.textSecondary
        case .roxZone:
            return DesignTokens.Color.textSecondary
        case .station:
            return DesignTokens.Color.textPrimary
        }
    }

    @objc private func runGroupTapped(_ gesture: UITapGestureRecognizer) {
        guard
            let id = gesture.view?.accessibilityIdentifier,
            !id.isEmpty,
            let detailContainer = detailContainers[id]
        else { return }

        let willExpand = !expandedRunGroups.contains(id)
        if willExpand {
            expandedRunGroups.insert(id)
        } else {
            expandedRunGroups.remove(id)
        }

        chevronViews[id]?.image = UIImage(
            systemName: willExpand ? "chevron.down" : "chevron.right"
        )
        chevronViews[id]?.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: 11,
            weight: .bold
        )

        if willExpand {
            detailContainer.alpha = 0
        }

        view.layoutIfNeeded()
        UIView.animate(withDuration: 0.22, delay: 0, options: [.curveEaseInOut]) {
            detailContainer.isHidden = !willExpand
            detailContainer.alpha = willExpand ? 1 : 0
            self.view.layoutIfNeeded()
        } completion: { _ in
            if !willExpand {
                detailContainer.alpha = 1
            }
        }
    }

    private func color(for tone: WorkoutSummaryViewModel.DeltaTone) -> UIColor {
        switch tone {
        case .ahead:
            return DesignTokens.Color.accent
        case .behind:
            return DesignTokens.Color.overGoal
        case .neutral:
            return DesignTokens.Color.textSecondary
        }
    }

    /// 타이밍 표의 차이 칸: 앞섬/뒤짐 색을 옅게 깐 칩.
    private func styleDeltaChip(_ label: UILabel, tone: WorkoutSummaryViewModel.DeltaTone) {
        guard tone != .neutral else { return }
        label.textAlignment = .center
        label.backgroundColor = color(for: tone).withAlphaComponent(0.18)
        label.layer.cornerRadius = 6
        label.layer.cornerCurve = .continuous
        label.clipsToBounds = true
        label.heightAnchor.constraint(equalToConstant: 20).isActive = true
    }

    private func makeLabel(_ text: String, font: UIFont, color: UIColor) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = font
        label.textColor = color
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.75
        return label
    }

    private func addSpacer(_ height: CGFloat) {
        let spacer = UIView()
        spacer.heightAnchor.constraint(equalToConstant: height).isActive = true
        contentStack.addArrangedSubview(spacer)
    }

    private func makeSeparatorView(color: UIColor = DesignTokens.Color.hairline) -> UIView {
        let separator = UIView()
        separator.backgroundColor = color
        separator.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
        return separator
    }
}
