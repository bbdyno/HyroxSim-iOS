//
//  AnalyticsHubViewController.swift
//  HyroxSim
//
//  Created by bbdyno on 12/7/26.
//

import UIKit
import HyroxCore
import HyroxPersistenceApple

@MainActor
protocol AnalyticsHubViewControllerDelegate: AnyObject {
    func analyticsDidTapLevel()
    func analyticsDidTapHistory()
    func analyticsDidTapRaceArchive()
    func analyticsDidTapProgress()
    func analyticsDidTapSeasonReport()
    func analyticsDidTapTeamSplit()
    func analyticsDidTapTrainingPlan()
    func analyticsDidTapRaceDay()
    func analyticsDidSelectWorkout(_ workout: CompletedWorkout)
}

final class AnalyticsHubViewController: UIViewController {

    weak var delegate: AnalyticsHubViewControllerDelegate?

    private let persistence: PersistenceController
    private let paceData: PaceDataRepository
    private let raceResultStore: RaceResultStore

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    // Hero card views
    private let heroCard = HighlightableCardControl()
    private let heroCardBackground = TacticalCardView()
    private let heroBadge = TacticalPillBadge()
    private let heroCaptionLabel = UILabel()
    private let heroValueLabel = UILabel()
    private let heroMetaLabel = UILabel()
    private let heroEmptyLabel = UILabel()
    private let heroStrip = SegmentStripView(cellHeight: 6)

    // Bento tiles
    private let historyTile = TacticalBentoTile()
    private let archiveTile = TacticalBentoTile()
    private let progressTile = TacticalBentoTile()
    private let seasonTile = TacticalBentoTile()
    private let teamSplitTile = TacticalBentoTile()
    private let trainingPlanTile = TacticalBentoTile()
    private let levelTile = TacticalBentoTile()
    private let raceDayTile = TacticalBentoTile()

    // Recent feed
    private let recentFeedStack = UIStackView()
    private var recentWorkouts: [CompletedWorkout] = []

    init(
        persistence: PersistenceController,
        paceData: PaceDataRepository,
        raceResultStore: RaceResultStore
    ) {
        self.persistence = persistence
        self.paceData = paceData
        self.raceResultStore = raceResultStore
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = HyroxSimStrings.Localizable.Analytics.Nav.title
        view.backgroundColor = DesignTokens.Color.background
        view.accessibilityIdentifier = "analytics.view"
        navigationItem.largeTitleDisplayMode = .always

        setupLayout()
        buildContent()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleDataUpdated),
            name: .syncDataUpdated,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleDataUpdated),
            name: RaceResultStore.didChangeNotification,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadData()
    }

    @objc private func handleDataUpdated() {
        reloadData()
    }

    // MARK: - Layout

    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = 18
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        let margin = DesignTokens.Spacing.l
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 12),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: margin),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -margin),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -32)
        ])
    }

    private func buildContent() {
        contentStack.addArrangedSubview(makeHeroCard())
        contentStack.addArrangedSubview(makeToolsGridSection())
        contentStack.addArrangedSubview(makeRecentFeedSection())
    }

    // MARK: - Hero Card

    private func makeHeroCard() -> UIView {
        heroCard.clipsToBounds = true
        heroCard.isAccessibilityElement = true
        heroCard.accessibilityTraits = .button
        heroCard.accessibilityIdentifier = "analytics.heroLevel"
        heroCard.addTarget(self, action: #selector(levelTapped), for: .touchUpInside)

        heroCardBackground.isUserInteractionEnabled = false
        heroCardBackground.backgroundColor = UIColor(red: 0.075, green: 0.086, blue: 0.125, alpha: 1) // #131620
        heroCardBackground.layer.cornerRadius = 22
        heroCardBackground.layer.borderWidth = 0.5
        heroCardBackground.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        heroCardBackground.showsCornerBrackets = true
        heroCardBackground.translatesAutoresizingMaskIntoConstraints = false
        heroCard.addSubview(heroCardBackground)

        heroBadge.configure(
            text: HyroxSimStrings.Localizable.Analytics.Hero.caption,
            symbolName: "waveform.path.ecg"
        )

        let arrowIcon = UIImageView(image: UIImage(
            systemName: "arrow.up.right",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        ))
        arrowIcon.tintColor = DesignTokens.Color.accent
        arrowIcon.contentMode = .scaleAspectFit
        arrowIcon.setContentHuggingPriority(.required, for: .horizontal)

        let topRow = UIStackView(arrangedSubviews: [heroBadge, UIView(), arrowIcon])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.isUserInteractionEnabled = false

        heroCaptionLabel.font = .systemFont(ofSize: 10, weight: .bold)
        heroCaptionLabel.textColor = DesignTokens.Color.textSecondary
        heroCaptionLabel.setTracked(HyroxSimStrings.Localizable.Analytics.Hero.predicted.uppercased(), kern: 1.4)

        heroValueLabel.font = DesignTokens.Font.number(46, weight: .black)
        heroValueLabel.textColor = DesignTokens.Color.textPrimary
        heroValueLabel.adjustsFontSizeToFitWidth = true
        heroValueLabel.minimumScaleFactor = 0.65

        heroMetaLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        heroMetaLabel.textColor = DesignTokens.Color.accent
        heroMetaLabel.numberOfLines = 2

        heroEmptyLabel.font = .systemFont(ofSize: 13.5, weight: .medium)
        heroEmptyLabel.textColor = DesignTokens.Color.textSecondary
        heroEmptyLabel.numberOfLines = 2
        heroEmptyLabel.text = HyroxSimStrings.Localizable.Analytics.Hero.noPrediction
        heroEmptyLabel.isHidden = true

        let stack = UIStackView(arrangedSubviews: [
            topRow,
            heroCaptionLabel,
            heroValueLabel,
            heroEmptyLabel,
            heroMetaLabel,
            heroStrip
        ])
        stack.axis = .vertical
        stack.spacing = 6
        stack.setCustomSpacing(10, after: topRow)
        stack.setCustomSpacing(2, after: heroCaptionLabel)
        stack.setCustomSpacing(10, after: heroMetaLabel)
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        heroCard.addSubview(stack)

        NSLayoutConstraint.activate([
            heroCardBackground.topAnchor.constraint(equalTo: heroCard.topAnchor),
            heroCardBackground.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor),
            heroCardBackground.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor),
            heroCardBackground.bottomAnchor.constraint(equalTo: heroCard.bottomAnchor),

            stack.topAnchor.constraint(equalTo: heroCard.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: heroCard.bottomAnchor, constant: -16)
        ])

        return heroCard
    }

    // MARK: - Bento Tools Grid

    private func makeToolsGridSection() -> UIView {
        let section = UIStackView()
        section.axis = .vertical
        section.spacing = 10

        section.addArrangedSubview(makeSectionHeader(HyroxSimStrings.Localizable.Analytics.Section.tools))

        historyTile.addTarget(self, action: #selector(historyTapped), for: .touchUpInside)
        archiveTile.addTarget(self, action: #selector(raceArchiveTapped), for: .touchUpInside)
        progressTile.addTarget(self, action: #selector(progressTapped), for: .touchUpInside)
        seasonTile.addTarget(self, action: #selector(seasonReportTapped), for: .touchUpInside)
        teamSplitTile.addTarget(self, action: #selector(teamSplitTapped), for: .touchUpInside)
        trainingPlanTile.addTarget(self, action: #selector(trainingPlanTapped), for: .touchUpInside)
        levelTile.addTarget(self, action: #selector(levelTapped), for: .touchUpInside)
        raceDayTile.addTarget(self, action: #selector(raceDayTapped), for: .touchUpInside)

        for pair in [
            (historyTile, archiveTile),
            (progressTile, seasonTile),
            (teamSplitTile, trainingPlanTile),
            (levelTile, raceDayTile)
        ] {
            let row = UIStackView(arrangedSubviews: [pair.0, pair.1])
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 10
            row.heightAnchor.constraint(greaterThanOrEqualToConstant: 112).isActive = true
            section.addArrangedSubview(row)
        }

        return section
    }

    // MARK: - Recent Feed

    private func makeRecentFeedSection() -> UIView {
        let section = UIStackView()
        section.axis = .vertical
        section.spacing = 10

        section.addArrangedSubview(makeSectionHeader(HyroxSimStrings.Localizable.Analytics.Section.recent))

        recentFeedStack.axis = .vertical
        recentFeedStack.spacing = 8
        section.addArrangedSubview(recentFeedStack)

        return section
    }

    private func makeSectionHeader(_ text: String) -> UILabel {
        let label = UILabel()
        label.font = .systemFont(ofSize: 10, weight: .bold)
        label.textColor = DesignTokens.Color.textSecondary
        label.setTracked(text.uppercased(), kern: 1.5)
        return label
    }

    // MARK: - Data Loading

    func reloadData() {
        let workouts = (try? persistence.fetchAllCompletedWorkouts()) ?? []
        let races = raceResultStore.all()
        let upcomingRace = try? persistence.fetchUpcomingRaceTarget()

        updateHeroCard(workouts: workouts, races: races, upcomingRace: upcomingRace)
        updateToolsGrid(workouts: workouts, races: races, upcomingRace: upcomingRace)
        rebuildRecentFeed(workouts: workouts)
    }

    private func updateHeroCard(
        workouts: [CompletedWorkout],
        races: [RaceResult],
        upcomingRace: RaceTarget?
    ) {
        var combinedHistory = workouts
        for race in races.compactMap({ $0.asCompletedWorkout() })
        where !combinedHistory.contains(where: { $0.id == race.id }) {
            combinedHistory.append(race)
        }

        let standardWorkouts = workouts.filter {
            $0.isStandardHyroxCourse
                && $0.division != nil
                && RacePlausibility.isPlausible(finishSeconds: $0.totalActiveDuration)
        }

        let division = upcomingRace?.division
            ?? standardWorkouts.first?.division
            ?? races.first?.division
            ?? .menOpenSingle

        let dataset = paceData.dataset(for: division)
        let goalSeconds: TimeInterval? = (upcomingRace?.division == nil || upcomingRace?.division == division)
            ? upcomingRace?.goalDurationSeconds
            : nil

        let prediction = FinishPredictor.predict(
            from: combinedHistory,
            division: division,
            dataset: dataset,
            goalSeconds: goalSeconds
        )

        if let prediction {
            heroCaptionLabel.isHidden = false
            heroValueLabel.isHidden = false
            heroEmptyLabel.isHidden = true
            heroValueLabel.text = DurationFormatter.hms(prediction.seconds)

            var metaParts: [String] = [division.shortName.uppercased()]
            if let top = prediction.topPercent {
                metaParts.append(HyroxSimStrings.Localizable.Level.topFormat(
                    LevelViewModel.percentText(top, clamped: false)
                ).uppercased())
            }
            if let gap = prediction.gapToGoalSeconds {
                let formatted = DurationFormatter.ms(abs(gap))
                metaParts.append(gap <= 0 ? "−\(formatted) VS GOAL" : "+\(formatted) VS GOAL")
            }
            heroMetaLabel.text = metaParts.joined(separator: "  ·  ")
            heroMetaLabel.isHidden = false
            heroCard.accessibilityLabel = "\(HyroxSimStrings.Localizable.Analytics.Hero.predicted), \(DurationFormatter.hms(prediction.seconds))"
        } else if let latest = standardWorkouts.first {
            heroCaptionLabel.isHidden = false
            heroValueLabel.isHidden = false
            heroEmptyLabel.isHidden = true
            heroValueLabel.text = DurationFormatter.hms(latest.totalActiveDuration)
            heroMetaLabel.text = "\((latest.division ?? division).shortName.uppercased())  ·  LATEST SIMULATION"
            heroMetaLabel.isHidden = false
            heroCard.accessibilityLabel = DurationFormatter.hms(latest.totalActiveDuration)
        } else {
            heroCaptionLabel.isHidden = false
            heroValueLabel.isHidden = true
            heroEmptyLabel.isHidden = false
            heroMetaLabel.isHidden = true
            heroCard.accessibilityLabel = HyroxSimStrings.Localizable.Analytics.Hero.noPrediction
        }

        if let latestStandard = standardWorkouts.first {
            heroStrip.cells = SegmentStripView.cells(for: latestStandard)
            heroStrip.isHidden = false
        } else {
            heroStrip.isHidden = true
        }
    }

    private func updateToolsGrid(
        workouts: [CompletedWorkout],
        races: [RaceResult],
        upcomingRace: RaceTarget?
    ) {
        let indigoViolet = UIColor(red: 0.65, green: 0.55, blue: 0.98, alpha: 1)

        historyTile.configure(
            symbolName: "clock.arrow.circlepath",
            symbolTint: DesignTokens.Color.runAccent,
            title: HyroxSimStrings.Localizable.Nav.history,
            subtitle: HyroxSimStrings.Localizable.Home.Action.history,
            metric: "\(workouts.count)"
        )

        archiveTile.configure(
            symbolName: "medal.fill",
            symbolTint: DesignTokens.Color.accent,
            title: HyroxSimStrings.Localizable.Home.Action.raceArchive,
            subtitle: HyroxSimStrings.Localizable.Home.Bento.archiveSubtitle,
            metric: "\(races.count)",
            badge: "OCR"
        )

        progressTile.configure(
            symbolName: "chart.xyaxis.line",
            symbolTint: DesignTokens.Color.success,
            title: HyroxSimStrings.Localizable.Home.Action.progress,
            subtitle: HyroxSimStrings.Localizable.Home.Bento.progressSubtitle
        )

        seasonTile.configure(
            symbolName: "calendar.badge.clock",
            symbolTint: DesignTokens.Color.roxZoneAccent,
            title: HyroxSimStrings.Localizable.Home.Action.seasonReport,
            subtitle: HyroxSimStrings.Localizable.Home.Bento.seasonSubtitle
        )

        teamSplitTile.configure(
            symbolName: "person.2.fill",
            symbolTint: indigoViolet,
            title: HyroxSimStrings.Localizable.Analytics.Tool.teamSplit,
            subtitle: HyroxSimStrings.Localizable.Analytics.Tool.teamSplitSub
        )

        let dDayBadge: String? = upcomingRace.map { target in
            let days = target.daysRemaining()
            return days == 0 ? HyroxSimStrings.Localizable.Home.RaceTarget.dday : "D-\(days)"
        }
        trainingPlanTile.configure(
            symbolName: "figure.run.square.stack",
            symbolTint: DesignTokens.Color.success,
            title: HyroxSimStrings.Localizable.Analytics.Tool.trainingPlan,
            subtitle: HyroxSimStrings.Localizable.Analytics.Tool.trainingPlanSub,
            badge: dDayBadge
        )

        levelTile.configure(
            symbolName: "chart.bar.fill",
            symbolTint: DesignTokens.Color.accent,
            title: HyroxSimStrings.Localizable.Home.Action.level,
            subtitle: HyroxSimStrings.Localizable.Home.Bento.levelSubtitle
        )

        raceDayTile.configure(
            symbolName: "flag.checkered",
            symbolTint: DesignTokens.Color.roxZoneAccent,
            title: HyroxSimStrings.Localizable.Home.Action.raceDay,
            subtitle: HyroxSimStrings.Localizable.Home.Bento.racedaySubtitle
        )
    }

    private func rebuildRecentFeed(workouts: [CompletedWorkout]) {
        recentFeedStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        recentWorkouts = Array(workouts.prefix(5))

        guard !recentWorkouts.isEmpty else {
            let emptyCard = TacticalCardView()
            emptyCard.backgroundColor = UIColor(red: 0.075, green: 0.086, blue: 0.125, alpha: 1) // #131620
            emptyCard.layer.cornerRadius = 18
            emptyCard.layer.borderWidth = 0.5
            emptyCard.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
            let emptyLabel = UILabel()
            emptyLabel.text = HyroxSimStrings.Localizable.History.empty
            emptyLabel.font = .systemFont(ofSize: 13, weight: .medium)
            emptyLabel.textColor = DesignTokens.Color.textSecondary
            emptyLabel.numberOfLines = 0
            emptyLabel.textAlignment = .center
            emptyLabel.translatesAutoresizingMaskIntoConstraints = false
            emptyCard.addSubview(emptyLabel)
            NSLayoutConstraint.activate([
                emptyLabel.topAnchor.constraint(equalTo: emptyCard.topAnchor, constant: 20),
                emptyLabel.leadingAnchor.constraint(equalTo: emptyCard.leadingAnchor, constant: 16),
                emptyLabel.trailingAnchor.constraint(equalTo: emptyCard.trailingAnchor, constant: -16),
                emptyLabel.bottomAnchor.constraint(equalTo: emptyCard.bottomAnchor, constant: -20)
            ])
            recentFeedStack.addArrangedSubview(emptyCard)
            return
        }

        for (index, workout) in recentWorkouts.enumerated() {
            let row = RecentWorkoutRowControl(workout: workout)
            row.tag = index
            row.addTarget(self, action: #selector(recentWorkoutTapped(_:)), for: .touchUpInside)
            recentFeedStack.addArrangedSubview(row)
        }
    }

    // MARK: - Actions

    @objc private func levelTapped() { delegate?.analyticsDidTapLevel() }
    @objc private func historyTapped() { delegate?.analyticsDidTapHistory() }
    @objc private func raceArchiveTapped() { delegate?.analyticsDidTapRaceArchive() }
    @objc private func progressTapped() { delegate?.analyticsDidTapProgress() }
    @objc private func seasonReportTapped() { delegate?.analyticsDidTapSeasonReport() }
    @objc private func teamSplitTapped() { delegate?.analyticsDidTapTeamSplit() }
    @objc private func trainingPlanTapped() { delegate?.analyticsDidTapTrainingPlan() }
    @objc private func raceDayTapped() { delegate?.analyticsDidTapRaceDay() }

    @objc private func recentWorkoutTapped(_ sender: UIControl) {
        guard sender.tag < recentWorkouts.count else { return }
        delegate?.analyticsDidSelectWorkout(recentWorkouts[sender.tag])
    }
}

// MARK: - HighlightableCardControl

private final class HighlightableCardControl: UIControl {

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
}

// MARK: - RecentWorkoutRowControl

private final class RecentWorkoutRowControl: UIControl {

    private static let cardSurface = UIColor(red: 0.075, green: 0.086, blue: 0.125, alpha: 1) // #131620
    private let cardBackground = TacticalCardView()

    init(workout: CompletedWorkout) {
        super.init(frame: .zero)
        setupUI(with: workout)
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
                    : Self.cardSurface
            }
        }
    }

    private func setupUI(with workout: CompletedWorkout) {
        clipsToBounds = false
        isAccessibilityElement = true
        accessibilityTraits = .button

        cardBackground.isUserInteractionEnabled = false
        cardBackground.backgroundColor = Self.cardSurface
        cardBackground.layer.cornerRadius = 18
        cardBackground.layer.borderWidth = 0.5
        cardBackground.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        cardBackground.translatesAutoresizingMaskIntoConstraints = false
        addSubview(cardBackground)

        let titleLabel = UILabel()
        titleLabel.text = workout.templateName.uppercased()
        titleLabel.font = .systemFont(ofSize: 13.5, weight: .bold)
        titleLabel.textColor = DesignTokens.Color.textPrimary
        titleLabel.numberOfLines = 1
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.75

        let courseTag = TacticalPillBadge()
        if workout.isStandardHyroxCourse {
            courseTag.configure(
                text: "OFFICIAL",
                foreground: DesignTokens.Color.accent,
                background: DesignTokens.Color.accent.withAlphaComponent(0.14),
                border: nil
            )
        } else {
            courseTag.configure(
                text: "CUSTOM",
                foreground: DesignTokens.Color.textSecondary,
                background: UIColor(white: 1.0, alpha: 0.08),
                border: nil
            )
        }

        let dateLabel = UILabel()
        dateLabel.text = RelativeDateFormatter.short(workout.finishedAt)
        dateLabel.font = .systemFont(ofSize: 11.5, weight: .medium)
        dateLabel.textColor = DesignTokens.Color.textSecondary

        let metaRow = UIStackView(arrangedSubviews: [courseTag, dateLabel, UIView()])
        metaRow.axis = .horizontal
        metaRow.alignment = .center
        metaRow.spacing = 6

        let leftStack = UIStackView(arrangedSubviews: [titleLabel, metaRow])
        leftStack.axis = .vertical
        leftStack.spacing = 4

        let durationLabel = UILabel()
        durationLabel.text = DurationFormatter.hms(workout.totalDuration)
        durationLabel.font = DesignTokens.Font.number(17, weight: .heavy)
        durationLabel.textColor = DesignTokens.Color.textPrimary
        durationLabel.textAlignment = .right
        durationLabel.setContentHuggingPriority(.required, for: .horizontal)
        durationLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let chevron = UIImageView(image: UIImage(
            systemName: "chevron.right",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 11, weight: .bold)
        ))
        chevron.tintColor = DesignTokens.Color.textTertiary
        chevron.contentMode = .scaleAspectFit
        chevron.setContentHuggingPriority(.required, for: .horizontal)

        let topRow = UIStackView(arrangedSubviews: [leftStack, durationLabel, chevron])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 10

        let strip = SegmentStripView(cellHeight: 5)
        strip.cells = SegmentStripView.cells(for: workout)

        let mainStack = UIStackView(arrangedSubviews: [topRow])
        if !strip.cells.isEmpty {
            mainStack.addArrangedSubview(strip)
        }
        mainStack.axis = .vertical
        mainStack.spacing = 10
        mainStack.isUserInteractionEnabled = false
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            cardBackground.topAnchor.constraint(equalTo: topAnchor),
            cardBackground.leadingAnchor.constraint(equalTo: leadingAnchor),
            cardBackground.trailingAnchor.constraint(equalTo: trailingAnchor),
            cardBackground.bottomAnchor.constraint(equalTo: bottomAnchor),

            chevron.widthAnchor.constraint(equalToConstant: 10),

            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12)
        ])

        accessibilityLabel = "\(workout.templateName), \(DurationFormatter.hms(workout.totalDuration))"
    }
}
