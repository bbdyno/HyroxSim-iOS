//
//  HomeViewController.swift
//  HyroxSim
//
//  Created by bbdyno on 4/7/26.
//

import UIKit
import HyroxCore

@MainActor
protocol HomeViewControllerDelegate: AnyObject {
    func homeDidSelectTemplate(_ template: WorkoutTemplate)
    func homeDidTapStart(_ template: WorkoutTemplate)
    func homeDidRequestDeleteTemplate(_ template: WorkoutTemplate)
    func homeDidTapNewWorkout()
    func homeDidTapHistory()
    /// 진척 추적 화면.
    func homeDidTapProgress()
    /// 대회 당일 도구 — 페이스 카드와 룰북 체크리스트.
    func homeDidTapRaceDay()
    func homeDidSelectRecent(_ workout: CompletedWorkout)
    /// 내 대회 카드 탭 — 등록된 대회가 있으면 그 대회를, 없으면 새 대회 작성 화면을 연다.
    func homeDidTapRaceTarget(_ target: RaceTarget?)
    /// 훈련 세션 탭. `index` 는 목록에서의 순서 — 무료 범위 판단에 쓴다.
    func homeDidSelectTrainingSession(_ template: WorkoutTemplate, at index: Int)
    /// 내 수준 — 가장 최근 공식 코스 기록을 대회 기록과 비교한다.
    func homeDidTapLevel()
    /// 대회 기록 보관함 — 실제 대회에서 받은 공식 기록.
    func homeDidTapRaceArchive()
    /// 시즌 리포트 — 한 해의 훈련과 대회 요약.
    func homeDidTapSeasonReport()
    /// 3.0 아레나 시뮬레이터 진입.
    func homeDidTapVenueSim(for template: WorkoutTemplate?)
}

final class HomeViewController: UIViewController {

    weak var delegate: HomeViewControllerDelegate?
    private let viewModel: HomeViewModel

    /// Unified horizontal margin for all sections
    private let hMargin: CGFloat = DivisionPageCell.horizontalInset

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private var pagerCollectionView: UICollectionView!
    private let pageBadge = TacticalPillBadge()
    private let dDayHeaderBadge = TacticalPillBadge()
    private let lastRaceLabel = UILabel()
    private let lastRaceDeltaLabel = UILabel()
    private let lastRaceDeltaPill = UIControl()
    private let goalValueLabel = UILabel()
    private let stripView = SegmentStripView(cellHeight: 12)
    private let legendBarView = SegmentLegendBarView()
    private let planScrollView = UIScrollView()
    private let planStack = UIStackView()
    /// 홈 칩 스트립에 미리 보여줄 구간 수. 나머지는 상세 화면에서 본다.
    private let planPreviewCount = 4
    private let historyCountLabel = UILabel()
    private let savedTemplatesStack = UIStackView()
    private var currentPage = 0
    private let venueBanner = TacticalHeroBannerControl()
    private let raceTargetContainer = UIView()
    private let levelTile = TacticalBentoTile()
    private let archiveTile = TacticalBentoTile()
    private let raceDayTile = TacticalBentoTile()
    private let seasonTile = TacticalBentoTile()
    private let trainingSessionsStack = UIStackView()
    private var progressRow: UIView?

    private var isKoreanLocale: Bool {
        Bundle.main.preferredLocalizations.first?.hasPrefix("ko") == true
            || HyroxSimStrings.Localizable.Button.startWorkout == "운동 시작"
    }

    init(viewModel: HomeViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = DesignTokens.Color.background
        navigationItem.title = "HYROX"
        setupScrollView()
        buildContent()
        // 페이스 플래너/워치에서 목표가 바뀌면 프리셋 카드의 예상 시간도 같이 갱신한다.
        viewModel.onDataChanged = { [weak self] in self?.refreshSections() }
        NotificationCenter.default.addObserver(self, selector: #selector(handleSyncUpdate), name: .syncDataUpdated, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        reload()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Only restore the bar when another screen is pushed; a full-screen modal
        // (active workout) would otherwise flash the large title over the home screen.
        if let nav = navigationController, nav.topViewController !== self {
            nav.setNavigationBarHidden(false, animated: animated)
        }
    }

    @objc private func handleSyncUpdate() {
        reload()
    }

    private func reload() {
        viewModel.load()
        refreshSections()
    }

    /// 이미 불러온 뷰모델 상태를 화면에 다시 그린다.
    private func refreshSections() {
        pagerCollectionView.reloadData()
        currentPage = min(currentPage, max(viewModel.presets.count - 1, 0))
        updateSelection()
        rebuildRaceTargetCard()
        rebuildTrainingSessions()
        rebuildSavedTemplates()
        refreshProgressRow()
    }

    private var selectedPreset: WorkoutTemplate? {
        viewModel.presets.indices.contains(currentPage) ? viewModel.presets[currentPage] : nil
    }

    // MARK: - Scroll View

    private func setupScrollView() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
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
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 12),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -32)
        ])
    }

    // MARK: - Build Content

    private func buildContent() {
        let header = makeHeaderRow()
        contentStack.addArrangedSubview(inset(header))
        contentStack.setCustomSpacing(12, after: contentStack.arrangedSubviews.last!)

        contentStack.addArrangedSubview(makePager())
        contentStack.setCustomSpacing(12, after: pagerCollectionView)

        contentStack.addArrangedSubview(inset(makeHeroTelemetryCard()))
        contentStack.setCustomSpacing(14, after: contentStack.arrangedSubviews.last!)

        venueBanner.configure(
            badgeText: HyroxSimStrings.Localizable.Venue.Badge.liveSim,
            title: HyroxSimStrings.Localizable.Venue.Home.bannerTitle,
            subtitle: HyroxSimStrings.Localizable.Venue.Home.bannerSubtitle,
            ctaText: HyroxSimStrings.Localizable.Venue.Home.bannerCta
        )
        venueBanner.addTarget(self, action: #selector(venueSimTapped), for: .touchUpInside)
        contentStack.addArrangedSubview(inset(venueBanner))
        contentStack.setCustomSpacing(14, after: contentStack.arrangedSubviews.last!)

        // 내 대회 (D-day)
        contentStack.addArrangedSubview(inset(raceTargetContainer))
        contentStack.setCustomSpacing(22, after: contentStack.arrangedSubviews.last!)

        // 2x2 + Quick Row Race Intelligence Bento Grid
        contentStack.addArrangedSubview(inset(makeBentoSection()))

        // 훈련 세션
        trainingSessionsStack.axis = .vertical
        trainingSessionsStack.spacing = 10
        trainingSessionsStack.isHidden = true
        contentStack.addArrangedSubview(inset(trainingSessionsStack))

        // 저장된 커스텀 템플릿
        savedTemplatesStack.axis = .vertical
        savedTemplatesStack.spacing = 10
        savedTemplatesStack.isHidden = true
        contentStack.addArrangedSubview(inset(savedTemplatesStack))
    }

    /// 기록이 하나도 없으면 진척 화면은 빈 안내밖에 못 한다 — 그때는 줄을 감춘다.
    private func refreshProgressRow() {
        progressRow?.isHidden = !viewModel.showsProgressEntry
    }

    private func makeHeaderRow() -> UIView {
        let brandLabel = UILabel()
        let wordmark = NSMutableAttributedString(
            string: "Hyrox",
            attributes: [
                .font: UIFont.systemFont(ofSize: 22, weight: .heavy),
                .foregroundColor: UIColor.white,
                .kern: -0.4
            ]
        )
        wordmark.append(NSAttributedString(
            string: "Sim",
            attributes: [
                .font: UIFont.systemFont(ofSize: 22, weight: .heavy),
                .foregroundColor: DesignTokens.Color.accent,
                .kern: -0.4
            ]
        ))
        brandLabel.attributedText = wordmark

        dDayHeaderBadge.isHidden = true

        let badgeCluster = UIStackView(arrangedSubviews: [dDayHeaderBadge, pageBadge])
        badgeCluster.axis = .horizontal
        badgeCluster.alignment = .center
        badgeCluster.spacing = 6

        let row = UIStackView(arrangedSubviews: [brandLabel, UIView(), badgeCluster])
        row.axis = .horizontal
        row.alignment = .center
        return row
    }

    // MARK: - Pager

    private func makePager() -> UIView {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0

        pagerCollectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        pagerCollectionView.translatesAutoresizingMaskIntoConstraints = false
        pagerCollectionView.backgroundColor = .clear
        pagerCollectionView.showsHorizontalScrollIndicator = false
        pagerCollectionView.isPagingEnabled = true
        pagerCollectionView.dataSource = self
        pagerCollectionView.delegate = self
        pagerCollectionView.register(DivisionPageCell.self, forCellWithReuseIdentifier: DivisionPageCell.reuseId)
        pagerCollectionView.heightAnchor.constraint(equalToConstant: pagerHeight).isActive = true
        return pagerCollectionView
    }

    // MARK: - Race Target Card

    private func rebuildRaceTargetCard() {
        raceTargetContainer.subviews.forEach { $0.removeFromSuperview() }

        let card = RaceTargetCardView()
        card.translatesAutoresizingMaskIntoConstraints = false
        if let countdown = viewModel.raceCountdown {
            card.configure(with: countdown)
        } else {
            card.configureEmpty()
        }
        card.addTarget(self, action: #selector(raceTargetTapped), for: .touchUpInside)
        raceTargetContainer.addSubview(card)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: raceTargetContainer.topAnchor),
            card.leadingAnchor.constraint(equalTo: raceTargetContainer.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: raceTargetContainer.trailingAnchor),
            card.bottomAnchor.constraint(equalTo: raceTargetContainer.bottomAnchor)
        ])
    }

    @objc private func raceTargetTapped() {
        delegate?.homeDidTapRaceTarget(viewModel.raceCountdown?.target)
    }

    // MARK: - Training Sessions

    private func rebuildTrainingSessions() {
        trainingSessionsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        trainingSessionsStack.isHidden = viewModel.trainingSessions.isEmpty
        guard !viewModel.trainingSessions.isEmpty else { return }

        let caption = makeSectionCaption(HyroxSimStrings.Localizable.Home.Section.trainingSessions)
        trainingSessionsStack.addArrangedSubview(caption)
        trainingSessionsStack.setCustomSpacing(10, after: caption)

        for (index, item) in viewModel.trainingSessions.enumerated() {
            let card = TrainingSessionCardView()
            card.configure(with: item)
            card.tag = index
            card.addTarget(self, action: #selector(trainingSessionTapped(_:)), for: .touchUpInside)
            trainingSessionsStack.addArrangedSubview(card)
        }
    }

    @objc private func trainingSessionTapped(_ sender: UIControl) {
        guard sender.tag < viewModel.trainingSessions.count else { return }
        delegate?.homeDidSelectTrainingSession(viewModel.trainingSessions[sender.tag].template, at: sender.tag)
    }

    private var pagerHeight: CGFloat { DivisionPageCell.height }

    private func updateSelection() {
        let total = viewModel.presets.count
        let pageText = total > 0 ? "\(currentPage + 1) / \(total)" : "0 / 0"
        pageBadge.configure(
            text: pageText,
            foreground: DesignTokens.Color.textSecondary,
            background: DesignTokens.Color.surfaceElevated,
            border: nil
        )

        if let countdown = viewModel.raceCountdown {
            dDayHeaderBadge.isHidden = false
            dDayHeaderBadge.configure(
                text: countdown.dDayText,
                symbolName: "flag.fill",
                foreground: DesignTokens.Color.accent,
                background: DesignTokens.Color.accentGlow,
                border: nil
            )
        } else {
            dDayHeaderBadge.isHidden = true
        }

        historyCountLabel.text = "\(viewModel.recentWorkouts.count)"

        let preset = selectedPreset
        let goalText = preset.map { DurationFormatter.hms($0.estimatedDurationSeconds) } ?? "—"
        goalValueLabel.attributedText = NSAttributedString(
            string: goalText,
            attributes: [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 56, weight: .heavy),
                .foregroundColor: DesignTokens.Color.textPrimary,
                .kern: -1.2
            ]
        )
        let blocks = preset?.planBlocks ?? []
        rebuildPlanRows(blocks)

        // 지난 기록이 지금 고른 디비전의 것일 때만 띠에 색을 입힌다. 다른 코스의 기록이면 계획만 보여준다.
        let recent = viewModel.mostRecentWorkout
        if let recent {
            lastRaceLabel.text = "LAST \(DurationFormatter.hms(recent.totalDuration))"
        } else {
            lastRaceLabel.text = nil
        }

        if let recent, let division = preset?.division, recent.division == division {
            let summary = WorkoutSummaryViewModel(workout: recent)
            stripView.cells = SegmentStripView.cells(for: recent)
            let hasGoal = summary.totalGoalText != "—"
            if hasGoal {
                let isBehind = summary.totalDelta.tone == .behind
                let toneColor = isBehind ? DesignTokens.Color.overGoal : DesignTokens.Color.success
                lastRaceDeltaLabel.text = summary.totalDelta.text
                lastRaceDeltaLabel.textColor = toneColor
                lastRaceDeltaPill.backgroundColor = toneColor.withAlphaComponent(0.14)
                lastRaceDeltaPill.isHidden = false
            } else {
                lastRaceDeltaLabel.text = DurationFormatter.hms(recent.totalDuration)
                lastRaceDeltaLabel.textColor = DesignTokens.Color.textSecondary
                lastRaceDeltaPill.backgroundColor = DesignTokens.Color.surfaceElevated
                lastRaceDeltaPill.isHidden = false
            }
        } else {
            stripView.cells = Array(repeating: .upcoming, count: blocks.count)
            if let recent {
                lastRaceDeltaLabel.text = DurationFormatter.hms(recent.totalDuration)
                lastRaceDeltaLabel.textColor = DesignTokens.Color.textSecondary
                lastRaceDeltaPill.backgroundColor = DesignTokens.Color.surfaceElevated
                lastRaceDeltaPill.isHidden = false
            } else {
                lastRaceDeltaPill.isHidden = true
            }
        }
    }

    // MARK: - Hero Telemetry Card

    private func makeHeroTelemetryCard() -> UIView {
        let card = TacticalCardView()
        card.showsCornerBrackets = true

        let caption = UILabel()
        caption.font = .systemFont(ofSize: 12, weight: .semibold)
        caption.textColor = DesignTokens.Color.textSecondary
        caption.text = isKoreanLocale ? "목표 기록" : "TARGET FINISH"

        var editConfig = UIButton.Configuration.filled()
        editConfig.baseBackgroundColor = DesignTokens.Color.surfaceElevated
        editConfig.baseForegroundColor = DesignTokens.Color.textPrimary
        editConfig.cornerStyle = .capsule
        editConfig.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
        var editTitle = AttributedString(isKoreanLocale ? "페이스 설계 ›" : "EDIT PLAN ›")
        editTitle.font = .systemFont(ofSize: 11.5, weight: .bold)
        editConfig.attributedTitle = editTitle
        let editButton = UIButton(configuration: editConfig)
        editButton.addTarget(self, action: #selector(editPlanTapped), for: .touchUpInside)
        editButton.accessibilityLabel = HyroxSimStrings.Localizable.Button.editSegmentTargets

        let captionRow = UIStackView(arrangedSubviews: [caption, UIView(), editButton])
        captionRow.axis = .horizontal
        captionRow.alignment = .center

        goalValueLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 56, weight: .heavy)
        goalValueLabel.textColor = DesignTokens.Color.textPrimary
        goalValueLabel.adjustsFontSizeToFitWidth = true
        goalValueLabel.minimumScaleFactor = 0.55

        lastRaceLabel.font = DesignTokens.Font.number(10, weight: .semibold)
        lastRaceLabel.textColor = DesignTokens.Color.textTertiary
        lastRaceDeltaLabel.font = DesignTokens.Font.number(12, weight: .bold)
        lastRaceDeltaLabel.textAlignment = .center
        lastRaceDeltaLabel.translatesAutoresizingMaskIntoConstraints = false

        lastRaceDeltaPill.backgroundColor = DesignTokens.Color.surfaceElevated
        lastRaceDeltaPill.layer.cornerRadius = 13
        lastRaceDeltaPill.layer.cornerCurve = .continuous
        lastRaceDeltaPill.clipsToBounds = true
        lastRaceDeltaPill.isHidden = true
        lastRaceDeltaPill.addTarget(self, action: #selector(recentTapped), for: .touchUpInside)
        lastRaceDeltaPill.isAccessibilityElement = true
        lastRaceDeltaPill.accessibilityTraits = .button
        lastRaceDeltaPill.accessibilityLabel = "Last race"
        lastRaceDeltaPill.setContentHuggingPriority(.required, for: .horizontal)
        lastRaceDeltaPill.setContentCompressionResistancePriority(.required, for: .horizontal)
        lastRaceDeltaPill.addSubview(lastRaceDeltaLabel)
        NSLayoutConstraint.activate([
            lastRaceDeltaLabel.topAnchor.constraint(equalTo: lastRaceDeltaPill.topAnchor, constant: 5),
            lastRaceDeltaLabel.bottomAnchor.constraint(equalTo: lastRaceDeltaPill.bottomAnchor, constant: -5),
            lastRaceDeltaLabel.leadingAnchor.constraint(equalTo: lastRaceDeltaPill.leadingAnchor, constant: 10),
            lastRaceDeltaLabel.trailingAnchor.constraint(equalTo: lastRaceDeltaPill.trailingAnchor, constant: -10)
        ])

        let goalRow = UIStackView(arrangedSubviews: [goalValueLabel, UIView(), lastRaceDeltaPill])
        goalRow.axis = .horizontal
        goalRow.alignment = .center
        goalRow.spacing = 8

        planScrollView.showsHorizontalScrollIndicator = false
        planScrollView.alwaysBounceHorizontal = true
        planScrollView.translatesAutoresizingMaskIntoConstraints = false

        planStack.axis = .horizontal
        planStack.alignment = .center
        planStack.spacing = 6
        planStack.translatesAutoresizingMaskIntoConstraints = false
        planScrollView.addSubview(planStack)
        NSLayoutConstraint.activate([
            planStack.topAnchor.constraint(equalTo: planScrollView.contentLayoutGuide.topAnchor),
            planStack.leadingAnchor.constraint(equalTo: planScrollView.contentLayoutGuide.leadingAnchor),
            planStack.trailingAnchor.constraint(equalTo: planScrollView.contentLayoutGuide.trailingAnchor),
            planStack.bottomAnchor.constraint(equalTo: planScrollView.contentLayoutGuide.bottomAnchor),
            planStack.heightAnchor.constraint(equalTo: planScrollView.frameLayoutGuide.heightAnchor),
            planScrollView.heightAnchor.constraint(equalToConstant: 30)
        ])

        let actionRow = UIStackView(arrangedSubviews: [makeStartButton(), makeCreateCustomButton()])
        actionRow.axis = .horizontal
        actionRow.alignment = .fill
        actionRow.spacing = 10

        let stack = UIStackView(arrangedSubviews: [
            captionRow,
            goalRow,
            stripView,
            legendBarView,
            planScrollView,
            actionRow
        ])
        stack.axis = .vertical
        stack.spacing = 8
        stack.setCustomSpacing(4, after: captionRow)
        stack.setCustomSpacing(10, after: goalRow)
        stack.setCustomSpacing(8, after: stripView)
        stack.setCustomSpacing(12, after: legendBarView)
        stack.setCustomSpacing(14, after: planScrollView)
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16)
        ])

        return card
    }

    // MARK: - Race Intelligence Bento Grid

    private func makeBentoSection() -> UIView {
        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 10

        let sectionLabel = UILabel()
        sectionLabel.font = .systemFont(ofSize: 10, weight: .bold)
        sectionLabel.textColor = DesignTokens.Color.textSecondary
        sectionLabel.setTracked(HyroxSimStrings.Localizable.Home.Bento.section.uppercased(), kern: 1.5)
        container.addArrangedSubview(sectionLabel)

        levelTile.configure(
            symbolName: "chart.bar.fill",
            symbolTint: DesignTokens.Color.accent,
            title: HyroxSimStrings.Localizable.Home.Action.level,
            subtitle: HyroxSimStrings.Localizable.Home.Bento.levelSubtitle
        )
        levelTile.accessibilityIdentifier = "home.level"
        levelTile.addTarget(self, action: #selector(levelTapped), for: .touchUpInside)

        archiveTile.configure(
            symbolName: "medal.fill",
            symbolTint: DesignTokens.Color.runAccent,
            title: HyroxSimStrings.Localizable.Home.Action.raceArchive,
            subtitle: HyroxSimStrings.Localizable.Home.Bento.archiveSubtitle,
            badge: "OCR"
        )
        archiveTile.accessibilityIdentifier = "home.raceArchive"
        archiveTile.addTarget(self, action: #selector(raceArchiveTapped), for: .touchUpInside)

        let row1 = UIStackView(arrangedSubviews: [levelTile, archiveTile])
        row1.axis = .horizontal
        row1.distribution = .fillEqually
        row1.spacing = 10
        row1.heightAnchor.constraint(greaterThanOrEqualToConstant: 108).isActive = true
        container.addArrangedSubview(row1)

        raceDayTile.configure(
            symbolName: "flag.checkered",
            symbolTint: DesignTokens.Color.success,
            title: HyroxSimStrings.Localizable.Home.Action.raceDay,
            subtitle: HyroxSimStrings.Localizable.Home.Bento.racedaySubtitle
        )
        raceDayTile.addTarget(self, action: #selector(raceDayTapped), for: .touchUpInside)

        seasonTile.configure(
            symbolName: "flame.fill",
            symbolTint: DesignTokens.Color.roxZoneAccent,
            title: HyroxSimStrings.Localizable.Home.Action.seasonReport,
            subtitle: HyroxSimStrings.Localizable.Home.Bento.seasonSubtitle
        )
        seasonTile.accessibilityIdentifier = "home.seasonReport"
        seasonTile.addTarget(self, action: #selector(seasonReportTapped), for: .touchUpInside)

        let row2 = UIStackView(arrangedSubviews: [raceDayTile, seasonTile])
        row2.axis = .horizontal
        row2.distribution = .fillEqually
        row2.spacing = 10
        row2.heightAnchor.constraint(greaterThanOrEqualToConstant: 108).isActive = true
        container.addArrangedSubview(row2)

        // Compact tactical rows for History & Progress
        historyCountLabel.font = DesignTokens.Font.number(13, weight: .bold)
        historyCountLabel.textColor = DesignTokens.Color.runAccent

        let quickCard = TacticalCardView()
        quickCard.layer.cornerRadius = 20
        let quickStack = UIStackView()
        quickStack.axis = .vertical
        quickStack.spacing = 0
        quickStack.translatesAutoresizingMaskIntoConstraints = false

        let historyRow = makeCompactCardRow(
            symbolName: "clock.arrow.circlepath",
            symbolTint: DesignTokens.Color.runAccent,
            title: HyroxSimStrings.Localizable.Home.Action.history,
            accessory: historyCountLabel,
            action: #selector(historyTapped)
        )
        quickStack.addArrangedSubview(historyRow)

        let progressContainer = UIStackView()
        progressContainer.axis = .vertical
        progressContainer.spacing = 0
        progressContainer.addArrangedSubview(makeHairline())
        progressContainer.addArrangedSubview(makeCompactCardRow(
            symbolName: "chart.xyaxis.line",
            symbolTint: DesignTokens.Color.success,
            title: HyroxSimStrings.Localizable.Home.Action.progress,
            accessory: makeRowArrow(),
            action: #selector(progressTapped)
        ))
        progressContainer.isHidden = true
        progressRow = progressContainer
        quickStack.addArrangedSubview(progressContainer)

        quickCard.addSubview(quickStack)
        NSLayoutConstraint.activate([
            quickStack.topAnchor.constraint(equalTo: quickCard.topAnchor),
            quickStack.leadingAnchor.constraint(equalTo: quickCard.leadingAnchor),
            quickStack.trailingAnchor.constraint(equalTo: quickCard.trailingAnchor),
            quickStack.bottomAnchor.constraint(equalTo: quickCard.bottomAnchor)
        ])
        container.addArrangedSubview(quickCard)

        return container
    }

    private func makeCompactCardRow(
        symbolName: String,
        symbolTint: UIColor = DesignTokens.Color.accent,
        title: String,
        accessory: UIView,
        action: Selector
    ) -> UIButton {
        let button = UIButton(type: .custom)

        let iconPod = UIView()
        iconPod.backgroundColor = symbolTint.withAlphaComponent(0.14)
        iconPod.layer.cornerRadius = 11
        iconPod.layer.cornerCurve = .continuous
        iconPod.clipsToBounds = true
        iconPod.isUserInteractionEnabled = false
        iconPod.translatesAutoresizingMaskIntoConstraints = false

        let icon = UIImageView(image: UIImage(
            systemName: symbolName,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        ))
        icon.tintColor = symbolTint
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        iconPod.addSubview(icon)

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 14, weight: .bold)
        titleLabel.textColor = DesignTokens.Color.textPrimary
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.75

        accessory.setContentHuggingPriority(.required, for: .horizontal)
        accessory.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [iconPod, titleLabel, accessory])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.isUserInteractionEnabled = false
        row.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(row)

        NSLayoutConstraint.activate([
            button.heightAnchor.constraint(equalToConstant: 58),
            iconPod.widthAnchor.constraint(equalToConstant: 36),
            iconPod.heightAnchor.constraint(equalToConstant: 36),
            icon.centerXAnchor.constraint(equalTo: iconPod.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: iconPod.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 17),
            icon.heightAnchor.constraint(equalToConstant: 17),
            row.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -14),
            row.centerYAnchor.constraint(equalTo: button.centerYAnchor)
        ])

        button.accessibilityLabel = title
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    private func makeCaptionLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.font = .systemFont(ofSize: 10, weight: .bold)
        label.textColor = DesignTokens.Color.textSecondary
        label.setTracked(text, kern: 1.5)
        return label
    }

    /// 구간별 목표 칩 스트립. 앞의 몇 개만 보여주고 나머지는 상세 화면으로 넘긴다.
    private func rebuildPlanRows(_ blocks: [PlanBlock]) {
        planStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        planScrollView.isHidden = blocks.isEmpty
        guard !blocks.isEmpty else { return }

        for block in blocks.prefix(planPreviewCount) {
            planStack.addArrangedSubview(makeSegmentChip(block))
        }

        let remaining = blocks.count - planPreviewCount
        if remaining > 0 {
            var moreConfig = UIButton.Configuration.filled()
            moreConfig.baseBackgroundColor = DesignTokens.Color.surfaceElevated
            moreConfig.baseForegroundColor = DesignTokens.Color.textSecondary
            moreConfig.cornerStyle = .capsule
            moreConfig.contentInsets = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 10)
            let moreText = isKoreanLocale ? "+\(remaining) 구간 ›" : "+\(remaining) more ›"
            var attr = AttributedString(moreText)
            attr.font = .systemFont(ofSize: 11, weight: .semibold)
            moreConfig.attributedTitle = attr
            let moreButton = UIButton(configuration: moreConfig)
            moreButton.addTarget(self, action: #selector(editPlanTapped), for: .touchUpInside)
            moreButton.heightAnchor.constraint(equalToConstant: 28).isActive = true
            planStack.addArrangedSubview(moreButton)
        }
    }

    private func makeSegmentChip(_ block: PlanBlock) -> UIView {
        let chip = UIView()
        chip.backgroundColor = DesignTokens.Color.surfaceDeep
        chip.layer.cornerRadius = 14
        chip.layer.cornerCurve = .continuous
        chip.layer.borderWidth = 0.5
        chip.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        chip.clipsToBounds = true
        chip.translatesAutoresizingMaskIntoConstraints = false

        let tagLabel = UILabel()
        tagLabel.text = block.tag
        tagLabel.font = DesignTokens.Font.number(10, weight: .heavy)
        tagLabel.textColor = block.isStation ? DesignTokens.Color.accent : DesignTokens.Color.runAccent

        let titleLabel = UILabel()
        titleLabel.text = block.title
        titleLabel.font = .systemFont(ofSize: 10.5, weight: .bold)
        titleLabel.textColor = DesignTokens.Color.textPrimary

        let timeLabel = UILabel()
        timeLabel.text = DurationFormatter.ms(block.goalSeconds)
        timeLabel.font = DesignTokens.Font.number(10.5, weight: .semibold)
        timeLabel.textColor = DesignTokens.Color.textSecondary

        let arranged: [UIView] = block.isStation
            ? [tagLabel, titleLabel, timeLabel]
            : [tagLabel, timeLabel]
        let row = UIStackView(arrangedSubviews: arranged)
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 5
        row.translatesAutoresizingMaskIntoConstraints = false
        chip.addSubview(row)

        NSLayoutConstraint.activate([
            chip.heightAnchor.constraint(equalToConstant: 28),
            row.leadingAnchor.constraint(equalTo: chip.leadingAnchor, constant: 10),
            row.trailingAnchor.constraint(equalTo: chip.trailingAnchor, constant: -10),
            row.centerYAnchor.constraint(equalTo: chip.centerYAnchor)
        ])
        return chip
    }

    private func makeStartButton() -> UIView {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = DesignTokens.Color.accent
        config.baseForegroundColor = .black
        config.cornerStyle = .capsule
        config.image = UIImage(
            systemName: "bolt.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .black)
        )
        config.imagePlacement = .leading
        config.imagePadding = 6
        var title = AttributedString(HyroxSimStrings.Localizable.Button.startWorkout)
        title.font = .systemFont(ofSize: 15.5, weight: .heavy)
        config.attributedTitle = title

        let button = UIButton(configuration: config)
        button.layer.cornerRadius = 26
        button.layer.cornerCurve = .continuous
        button.layer.shadowColor = DesignTokens.Color.accent.cgColor
        button.layer.shadowOpacity = 0.25
        button.layer.shadowRadius = 14
        button.layer.shadowOffset = CGSize(width: 0, height: 5)
        button.accessibilityLabel = HyroxSimStrings.Localizable.Button.startWorkout
        button.addTarget(self, action: #selector(startTapped), for: .touchUpInside)
        button.heightAnchor.constraint(equalToConstant: 52).isActive = true
        return button
    }

    private func makeCreateCustomButton() -> UIView {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = DesignTokens.Color.surfaceElevated
        config.baseForegroundColor = DesignTokens.Color.textPrimary
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
        config.image = UIImage(
            systemName: "plus",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        )
        config.imagePlacement = .leading
        config.imagePadding = 5
        var title = AttributedString(isKoreanLocale ? "커스텀" : "Custom")
        title.font = .systemFont(ofSize: 13.5, weight: .semibold)
        config.attributedTitle = title

        let button = UIButton(configuration: config)
        button.layer.cornerRadius = 26
        button.layer.cornerCurve = .continuous
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.accessibilityLabel = HyroxSimStrings.Localizable.Home.Action.createCustom
        button.addTarget(self, action: #selector(newWorkoutTapped), for: .touchUpInside)
        button.heightAnchor.constraint(equalToConstant: 52).isActive = true
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 102).isActive = true
        return button
    }

    // MARK: - Saved templates

    private func rebuildSavedTemplates() {
        savedTemplatesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        savedTemplatesStack.isHidden = viewModel.customTemplates.isEmpty
        guard !viewModel.customTemplates.isEmpty else { return }

        let headerContainer = makeSectionCaption("SAVED TEMPLATES")
        savedTemplatesStack.addArrangedSubview(headerContainer)
        savedTemplatesStack.setCustomSpacing(10, after: headerContainer)

        for (index, template) in viewModel.customTemplates.enumerated() {
            savedTemplatesStack.addArrangedSubview(makeCustomTemplateCard(template: template, index: index))
        }
    }

    // MARK: - Components

    private func inset(_ content: UIView) -> UIView {
        let container = UIView()
        content.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: container.topAnchor),
            content.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: hMargin),
            content.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -hMargin),
            content.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        return container
    }

    private func makeRowArrow() -> UIView {
        let label = UILabel()
        label.text = "→"
        label.font = .systemFont(ofSize: 15, weight: .bold)
        label.textColor = DesignTokens.Color.textSecondary
        return label
    }

    private func makeSectionCaption(_ text: String) -> UIView {
        let label = UILabel()
        label.font = .systemFont(ofSize: 10, weight: .bold)
        label.textColor = DesignTokens.Color.textSecondary
        label.setTracked(text.uppercased(), kern: 1.5)
        label.translatesAutoresizingMaskIntoConstraints = false

        let container = UIView()
        container.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 28),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10)
        ])
        return container
    }

    private func makeHairline() -> UIView {
        let line = UIView()
        line.backgroundColor = DesignTokens.Color.hairline
        line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return line
    }

    private func makeCustomTemplateCard(template: WorkoutTemplate, index: Int) -> UIView {
        let button = UIButton(type: .custom)
        button.backgroundColor = DesignTokens.Color.surface
        button.layer.cornerRadius = 20
        button.layer.cornerCurve = .continuous
        button.clipsToBounds = true
        button.layer.borderWidth = 0.5
        button.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        button.tag = index
        button.addTarget(self, action: #selector(customTemplateTapped(_:)), for: .touchUpInside)
        button.addInteraction(UIContextMenuInteraction(delegate: self))
        button.accessibilityLabel = template.name

        let iconPod = UIView()
        iconPod.backgroundColor = DesignTokens.Color.runAccent.withAlphaComponent(0.14)
        iconPod.layer.cornerRadius = 11
        iconPod.layer.cornerCurve = .continuous
        iconPod.clipsToBounds = true
        iconPod.isUserInteractionEnabled = false
        iconPod.translatesAutoresizingMaskIntoConstraints = false

        let icon = UIImageView(image: UIImage(
            systemName: "slider.horizontal.3",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        ))
        icon.tintColor = DesignTokens.Color.runAccent
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        iconPod.addSubview(icon)

        let titleLabel = UILabel()
        titleLabel.text = template.name.uppercased()
        titleLabel.font = .systemFont(ofSize: 14.5, weight: .bold)
        titleLabel.textColor = DesignTokens.Color.textPrimary
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.75

        let subtitleLabel = UILabel()
        subtitleLabel.text = customTemplateSummary(for: template)
        subtitleLabel.font = DesignTokens.Font.number(12, weight: .medium)
        subtitleLabel.textColor = DesignTokens.Color.textSecondary

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 3

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        chevron.tintColor = DesignTokens.Color.textTertiary
        chevron.contentMode = .scaleAspectFit
        chevron.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [iconPod, textStack, chevron])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.isUserInteractionEnabled = false
        row.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(row)

        NSLayoutConstraint.activate([
            iconPod.widthAnchor.constraint(equalToConstant: 36),
            iconPod.heightAnchor.constraint(equalToConstant: 36),
            icon.centerXAnchor.constraint(equalTo: iconPod.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: iconPod.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 17),
            icon.heightAnchor.constraint(equalToConstant: 17),

            row.topAnchor.constraint(equalTo: button.topAnchor, constant: 14),
            row.bottomAnchor.constraint(equalTo: button.bottomAnchor, constant: -14),
            row.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -14)
        ])

        return button
    }

    private func confirmDeleteCustomTemplate(_ template: WorkoutTemplate) {
        let alert = DarkAlertController(
            title: HyroxSimStrings.Localizable.Alert.DeleteTemplate.title,
            message: HyroxSimStrings.Localizable.Alert.DeleteTemplate.message(template.name)
        )
        alert.addAction(.init(
            title: HyroxSimStrings.Localizable.Button.cancel,
            style: .cancel,
            handler: nil
        ))
        alert.addAction(.init(
            title: HyroxSimStrings.Localizable.Button.delete,
            style: .destructive,
            handler: { [weak self] in
                self?.delegate?.homeDidRequestDeleteTemplate(template)
            }
        ))
        present(alert, animated: true)
    }

    private func customTemplateSummary(for template: WorkoutTemplate) -> String {
        let stations = template.segments.filter { $0.type == .station }.count
        let mins = Int(template.estimatedDurationSeconds / 60)
        let roxLabel = template.usesRoxZone ? "ROX ON" : "ROX OFF"
        return "\(roxLabel)  ·  \(stations) stations  ·  ~\(mins) min"
    }

    // MARK: - Actions

    @objc private func editPlanTapped() {
        guard let preset = selectedPreset else { return }
        delegate?.homeDidSelectTemplate(preset)
    }

    @objc private func startTapped() {
        guard let preset = selectedPreset else { return }
        delegate?.homeDidTapStart(preset)
    }

    @objc private func recentTapped() {
        guard let workout = viewModel.mostRecentWorkout else { return }
        delegate?.homeDidSelectRecent(workout)
    }

    @objc private func newWorkoutTapped() { delegate?.homeDidTapNewWorkout() }
    @objc private func historyTapped() { delegate?.homeDidTapHistory() }
    @objc private func progressTapped() { delegate?.homeDidTapProgress() }
    @objc private func customTemplateTapped(_ sender: UIButton) {
        guard sender.tag < viewModel.customTemplates.count else { return }
        delegate?.homeDidSelectTemplate(viewModel.customTemplates[sender.tag])
    }

    @objc private func raceDayTapped() { delegate?.homeDidTapRaceDay() }
    @objc private func levelTapped() { delegate?.homeDidTapLevel() }
    @objc private func raceArchiveTapped() { delegate?.homeDidTapRaceArchive() }
    @objc private func seasonReportTapped() { delegate?.homeDidTapSeasonReport() }
    @objc private func venueSimTapped() { delegate?.homeDidTapVenueSim(for: selectedPreset) }
}

// MARK: - UIContextMenuInteractionDelegate

extension HomeViewController: UIContextMenuInteractionDelegate {

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        configurationForMenuAtLocation location: CGPoint
    ) -> UIContextMenuConfiguration? {
        // 길게 누른 행에 대응하는 템플릿을 그 시점의 viewModel snapshot에서 캡처.
        // 메뉴가 떠 있는 동안 customTemplates가 갱신되어 인덱스가 어긋나도
        // 캡처된 값으로 동작하므로 안전.
        guard
            let button = interaction.view as? UIButton,
            button.tag >= 0,
            button.tag < viewModel.customTemplates.count
        else { return nil }
        let template = viewModel.customTemplates[button.tag]
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { [weak self] _ in
            let delete = UIAction(
                title: HyroxSimStrings.Localizable.Button.delete,
                image: UIImage(systemName: "trash"),
                attributes: .destructive
            ) { _ in
                self?.confirmDeleteCustomTemplate(template)
            }
            return UIMenu(title: template.name, children: [delete])
        }
    }
}

// MARK: - UICollectionViewDataSource

extension HomeViewController: UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        viewModel.presets.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: DivisionPageCell.reuseId, for: indexPath) as! DivisionPageCell
        cell.configure(with: viewModel.presets[indexPath.item])
        return cell
    }
}

// MARK: - UICollectionViewDelegateFlowLayout

extension HomeViewController: UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        CGSize(width: collectionView.bounds.width, height: collectionView.bounds.height)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        delegate?.homeDidSelectTemplate(viewModel.presets[indexPath.item])
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView == pagerCollectionView, scrollView.bounds.width > 0 else { return }
        let page = Int((scrollView.contentOffset.x / scrollView.bounds.width).rounded())
        let clamped = max(0, min(page, viewModel.presets.count - 1))
        guard clamped != currentPage else { return }
        currentPage = clamped
        updateSelection()
    }
}
