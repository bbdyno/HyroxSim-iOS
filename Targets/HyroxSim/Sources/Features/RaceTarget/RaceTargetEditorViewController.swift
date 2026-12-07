//
//  RaceTargetEditorViewController.swift
//  HyroxSim
//
//  Created by bbdyno on 9/18/26.
//

import UIKit
import HyroxCore

@MainActor
protocol RaceTargetEditorViewControllerDelegate: AnyObject {
    func raceTargetEditorDidCancel()
    func raceTargetEditorDidSave(_ target: RaceTarget)
    func raceTargetEditorDidRequestDelete(_ target: RaceTarget)
}

/// 내 대회 등록·편집 화면. APEX CARBON 디자인과 시즌 8–9 스마트 목표 배분을 제공한다.
final class RaceTargetEditorViewController: UIViewController {

    private struct VenueQuickOption {
        let chipTitle: String
        let eventName: String
        let city: String
    }

    private static let venueQuickOptions: [VenueQuickOption] = [
        .init(chipTitle: "🇰🇷 HYROX Seoul (KINTEX)", eventName: "HYROX Seoul", city: "KINTEX"),
        .init(chipTitle: "🇰🇷 HYROX Incheon", eventName: "HYROX Incheon", city: "Incheon"),
        .init(chipTitle: "🇳🇱 HYROX Utrecht", eventName: "HYROX Utrecht", city: "Utrecht"),
        .init(chipTitle: "🇯🇵 HYROX Yokohama", eventName: "HYROX Yokohama", city: "Yokohama"),
        .init(chipTitle: "🇸🇬 HYROX Singapore", eventName: "HYROX Singapore", city: "Singapore"),
        .init(chipTitle: "🇺🇸 HYROX Chicago", eventName: "HYROX Chicago", city: "Chicago"),
        .init(chipTitle: "🇬🇧 HYROX London", eventName: "HYROX London", city: "London ExCeL")
    ]

    weak var delegate: RaceTargetEditorViewControllerDelegate?

    private var form: RaceTargetForm

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let nameField = UITextField()
    private let cityField = UITextField()
    private let venueChipStack = UIStackView()
    private let datePicker = UIDatePicker()
    private let pastDateHintLabel = UILabel()
    private let divisionChipStack = UIStackView()
    private let goalSwitch = UISwitch()
    private let goalValueLabel = UILabel()
    private let goalTierScroll = UIScrollView()
    private let goalTierStack = UIStackView()
    private let goalPicker = UIPickerView()
    private let goalIntelligenceCard = UIView()
    private let percentileBadgeLabel = UILabel()
    private let matchedVenueBadgeLabel = UILabel()
    private let barTrackView = UIView()
    private let runBarView = UIView()
    private let roxBarView = UIView()
    private let stationBarView = UIView()
    private var runBarWidthConstraint: NSLayoutConstraint?
    private var roxBarWidthConstraint: NSLayoutConstraint?
    private let runBreakdownLabel = UILabel()
    private let roxBreakdownLabel = UILabel()
    private let stationBreakdownLabel = UILabel()
    private let runPaceHintLabel = UILabel()
    private let benchmarkFootnoteLabel = UILabel()
    private let applyPacePlanSwitch = UISwitch()
    private let noteView = UITextView()
    private let notePlaceholderLabel = UILabel()
    private let footerContainer = UIView()
    private let saveButton = UIButton(type: .system)
    private lazy var doneToolbar: UIToolbar = makeDoneToolbar()

    private lazy var paceSnapshot: PaceDataSnapshot? = try? PaceReferenceLoader.loadBundledPaceData()
    private lazy var pacePlanner: PacePlanner? = try? PaceReferenceLoader.loadPacePlanner()
    private var currentGoalPresets: [GoalPresetOption] = []

    /// 계획 도구 진입 버튼. 분담 계획은 2인 디비전에서만 의미가 있어 선택에 따라 숨는다.
    private lazy var teamSplitRow = makeToolRow(
        title: TeamSplitStrings.entryTitle,
        subtitle: TeamSplitStrings.entrySubtitle,
        symbol: "person.2.fill",
        action: #selector(teamSplitTapped)
    )
    private lazy var trainingPlanRow = makeToolRow(
        title: HyroxSimStrings.Localizable.TrainingPlan.entryTitle,
        subtitle: HyroxSimStrings.Localizable.TrainingPlan.entrySubtitle,
        symbol: "calendar",
        action: #selector(trainingPlanTapped)
    )
    private lazy var benchmarkRow = makeToolRow(
        title: BenchmarkStrings.entryTitle,
        subtitle: BenchmarkStrings.entrySubtitle,
        symbol: "stopwatch.fill",
        action: #selector(benchmarkTapped)
    )

    private var selectedHours = 1
    private var selectedMinutes = 30
    private var selectedSeconds = 0
    private static let maxGoalHours = 5

    /// 디비전 칩 순서. 첫 칸은 "미정"(nil).
    private let divisionOptions: [HyroxDivision?] = [nil] + HyroxDivision.allCases

    init(target: RaceTarget?, defaultDivision: HyroxDivision?) {
        self.form = RaceTargetForm(existing: target, defaultDivision: defaultDivision)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = DesignTokens.Color.background
        title = form.isEditingExisting
            ? HyroxSimStrings.Localizable.RaceTarget.Title.edit
            : HyroxSimStrings.Localizable.RaceTarget.Title.new
        applyDarkNavBarAppearance()
        navigationItem.largeTitleDisplayMode = .never
        setupNavBarItems()
        setupFooter()
        setupScrollView()
        buildContent()
        applyFormToControls()
    }

    // MARK: - Nav bar

    private func setupNavBarItems() {
        let cancelItem = UIBarButtonItem(
            image: UIImage(
                systemName: "xmark",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
            ),
            style: .plain,
            target: self,
            action: #selector(cancelTapped)
        )
        cancelItem.tintColor = DesignTokens.Color.textSecondary
        cancelItem.accessibilityLabel = HyroxSimStrings.Localizable.Button.cancel
        navigationItem.leftBarButtonItem = cancelItem

        guard form.isEditingExisting else { return }
        let deleteItem = UIBarButtonItem(
            image: UIImage(systemName: "trash"),
            style: .plain,
            target: self,
            action: #selector(deleteTapped)
        )
        deleteItem.tintColor = DesignTokens.Color.destructive
        navigationItem.rightBarButtonItem = deleteItem
    }

    @objc private func cancelTapped() {
        delegate?.raceTargetEditorDidCancel()
    }

    @objc private func deleteTapped() {
        guard let existing = form.existing else { return }
        let alert = DarkAlertController(
            title: HyroxSimStrings.Localizable.RaceTarget.Alert.Delete.title,
            message: HyroxSimStrings.Localizable.RaceTarget.Alert.Delete.message(existing.eventName)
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
                self?.delegate?.raceTargetEditorDidRequestDelete(existing)
            }
        ))
        present(alert, animated: true)
    }

    // MARK: - Layout

    private func setupScrollView() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: footerContainer.topAnchor)
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 8
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24)
        ])
    }

    private func setupFooter() {
        footerContainer.translatesAutoresizingMaskIntoConstraints = false
        footerContainer.backgroundColor = DesignTokens.Color.background
        view.addSubview(footerContainer)

        let separator = UIView()
        separator.translatesAutoresizingMaskIntoConstraints = false
        separator.backgroundColor = DesignTokens.Color.borderSubtle
        footerContainer.addSubview(separator)

        saveButton.setTitle(HyroxSimStrings.Localizable.Button.save, for: .normal)
        saveButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .bold)
        saveButton.setTitleColor(.black, for: .normal)
        saveButton.backgroundColor = DesignTokens.Color.accent
        saveButton.layer.cornerRadius = 26
        saveButton.layer.cornerCurve = .continuous
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        saveButton.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        footerContainer.addSubview(saveButton)

        NSLayoutConstraint.activate([
            footerContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footerContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            footerContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            separator.topAnchor.constraint(equalTo: footerContainer.topAnchor),
            separator.leadingAnchor.constraint(equalTo: footerContainer.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: footerContainer.trailingAnchor),
            separator.heightAnchor.constraint(equalToConstant: 0.5),

            saveButton.topAnchor.constraint(equalTo: footerContainer.topAnchor, constant: 12),
            saveButton.leadingAnchor.constraint(equalTo: footerContainer.leadingAnchor, constant: 20),
            saveButton.trailingAnchor.constraint(equalTo: footerContainer.trailingAnchor, constant: -20),
            saveButton.heightAnchor.constraint(equalToConstant: 52),
            // 키보드가 올라오면 저장 버튼도 같이 올라온다.
            saveButton.bottomAnchor.constraint(lessThanOrEqualTo: view.keyboardLayoutGuide.topAnchor, constant: -12)
        ])

        let restingBottom = saveButton.bottomAnchor.constraint(
            equalTo: view.safeAreaLayoutGuide.bottomAnchor,
            constant: -12
        )
        restingBottom.priority = .defaultHigh
        restingBottom.isActive = true
    }

    // MARK: - Content

    private func buildContent() {
        contentStack.addArrangedSubview(makeFieldHeader(HyroxSimStrings.Localizable.RaceTarget.Field.eventName))
        nameField.placeholder = HyroxSimStrings.Localizable.RaceTarget.Field.EventName.placeholder
        nameField.addTarget(self, action: #selector(venueTextDidChange), for: .editingChanged)
        contentStack.addArrangedSubview(makeTextFieldRow(nameField))

        contentStack.addArrangedSubview(makeFieldHeader(HyroxSimStrings.Localizable.RaceTarget.Field.city))
        cityField.placeholder = HyroxSimStrings.Localizable.RaceTarget.Field.City.placeholder
        cityField.addTarget(self, action: #selector(venueTextDidChange), for: .editingChanged)
        contentStack.addArrangedSubview(makeTextFieldRow(cityField))

        contentStack.addArrangedSubview(makeVenueQuickMatchRow())

        contentStack.addArrangedSubview(makeFieldHeader(HyroxSimStrings.Localizable.RaceTarget.Field.date))
        contentStack.addArrangedSubview(makeDateRow())

        pastDateHintLabel.text = HyroxSimStrings.Localizable.RaceTarget.Hint.pastDate
        pastDateHintLabel.font = .systemFont(ofSize: 12, weight: .medium)
        pastDateHintLabel.textColor = DesignTokens.Color.roxZoneAccent
        pastDateHintLabel.numberOfLines = 0
        contentStack.addArrangedSubview(pastDateHintLabel)

        contentStack.addArrangedSubview(makeFieldHeader(HyroxSimStrings.Localizable.RaceTarget.Field.division))
        contentStack.addArrangedSubview(makeDivisionChips())

        contentStack.addArrangedSubview(makeFieldHeader(HyroxSimStrings.Localizable.RaceTarget.Field.goal))
        contentStack.addArrangedSubview(makeGoalRow())
        contentStack.addArrangedSubview(makeGoalTierRow())

        goalPicker.dataSource = self
        goalPicker.delegate = self
        goalPicker.translatesAutoresizingMaskIntoConstraints = false
        goalPicker.heightAnchor.constraint(equalToConstant: 130).isActive = true
        contentStack.addArrangedSubview(goalPicker)

        contentStack.addArrangedSubview(makeGoalIntelligenceCard())

        contentStack.addArrangedSubview(makeFieldHeader(HyroxSimStrings.Localizable.RaceTarget.Field.note))
        contentStack.addArrangedSubview(makeNoteRow())

        contentStack.addArrangedSubview(makeFieldHeader(TeamSplitStrings.planningSection))
        contentStack.addArrangedSubview(trainingPlanRow)
        contentStack.addArrangedSubview(teamSplitRow)
        contentStack.addArrangedSubview(benchmarkRow)
    }

    /// 제목 + 한 줄 설명이 붙은 진입 버튼. APEX CARBON 카드로 그린다.
    private func makeToolRow(
        title: String,
        subtitle: String,
        symbol: String,
        action: Selector
    ) -> UIButton {
        let button = UIButton(type: .system)
        var config = UIButton.Configuration.filled()
        config.title = title
        config.subtitle = subtitle
        config.image = UIImage(systemName: symbol)
        config.imagePadding = 14
        config.imagePlacement = .leading
        config.baseBackgroundColor = DesignTokens.Color.surface
        config.baseForegroundColor = DesignTokens.Color.accent
        config.cornerStyle = .fixed
        config.background.cornerRadius = DesignTokens.Radius.card
        config.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .systemFont(ofSize: 16, weight: .semibold)
            outgoing.foregroundColor = UIColor.white
            return outgoing
        }
        config.subtitleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .systemFont(ofSize: 12, weight: .medium)
            outgoing.foregroundColor = DesignTokens.Color.textTertiary
            return outgoing
        }
        button.configuration = config
        button.contentHorizontalAlignment = .leading
        button.layer.cornerRadius = DesignTokens.Radius.card
        button.layer.cornerCurve = .continuous
        button.layer.borderWidth = 0.5
        button.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        button.clipsToBounds = true
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    /// 계획 도구를 다크 테마 모달로 띄운다.
    private func presentTool(_ viewController: UIViewController) {
        let nav = UINavigationController(rootViewController: viewController)
        nav.applyDarkTheme()
        present(nav, animated: true)
    }

    private func makeFieldHeader(_ text: String) -> UIView {
        let label = UILabel()
        label.text = text
        label.font = DesignTokens.Font.label
        label.textColor = DesignTokens.Color.accent

        let container = UIView()
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -4)
        ])
        return container
    }

    private func makeTextFieldRow(_ field: UITextField) -> UIView {
        field.applyDarkStyle()
        field.font = .systemFont(ofSize: 16, weight: .medium)
        field.autocorrectionType = .no
        field.returnKeyType = .done
        field.delegate = self
        field.layer.cornerRadius = DesignTokens.Radius.control
        field.layer.cornerCurve = .continuous
        field.layer.borderWidth = 0.5
        field.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        field.clipsToBounds = true
        field.translatesAutoresizingMaskIntoConstraints = false
        field.heightAnchor.constraint(equalToConstant: 48).isActive = true
        return field
    }

    private func makeVenueQuickMatchRow() -> UIView {
        venueChipStack.axis = .horizontal
        venueChipStack.spacing = 8
        venueChipStack.translatesAutoresizingMaskIntoConstraints = false

        for (index, option) in Self.venueQuickOptions.enumerated() {
            let chip = UIButton(type: .system)
            var config = UIButton.Configuration.filled()
            config.title = option.chipTitle
            config.cornerStyle = .capsule
            config.baseBackgroundColor = DesignTokens.Color.surface
            config.baseForegroundColor = DesignTokens.Color.textSecondary
            config.contentInsets = NSDirectionalEdgeInsets(top: 7, leading: 12, bottom: 7, trailing: 12)
            config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = .systemFont(ofSize: 12, weight: .semibold)
                return outgoing
            }
            chip.configuration = config
            chip.layer.cornerRadius = 16
            chip.layer.cornerCurve = .continuous
            chip.layer.borderWidth = 0.5
            chip.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
            chip.tag = index
            chip.addTarget(self, action: #selector(venueQuickChipTapped(_:)), for: .touchUpInside)
            venueChipStack.addArrangedSubview(chip)
        }

        let scroll = UIScrollView()
        scroll.showsHorizontalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(venueChipStack)
        NSLayoutConstraint.activate([
            venueChipStack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 2),
            venueChipStack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            venueChipStack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            venueChipStack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            scroll.heightAnchor.constraint(equalToConstant: 38)
        ])
        return scroll
    }

    private func makeDateRow() -> UIView {
        datePicker.datePickerMode = .date
        datePicker.preferredDatePickerStyle = .compact
        datePicker.tintColor = DesignTokens.Color.accent
        // 앱은 다크를 강제하지만, 시스템 피커는 명시적으로 지정해야 흰 배경이 안 새어 나온다.
        datePicker.overrideUserInterfaceStyle = .dark
        datePicker.addTarget(self, action: #selector(dateChanged), for: .valueChanged)
        datePicker.translatesAutoresizingMaskIntoConstraints = false

        let rowTitle = UILabel()
        rowTitle.text = HyroxSimStrings.Localizable.RaceTarget.Field.date
        rowTitle.font = .systemFont(ofSize: 15, weight: .semibold)
        rowTitle.textColor = DesignTokens.Color.textPrimary
        rowTitle.translatesAutoresizingMaskIntoConstraints = false

        let container = UIView()
        container.backgroundColor = DesignTokens.Color.surface
        container.layer.cornerRadius = DesignTokens.Radius.control
        container.layer.cornerCurve = .continuous
        container.layer.borderWidth = 0.5
        container.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        container.clipsToBounds = true
        container.addSubview(rowTitle)
        container.addSubview(datePicker)
        NSLayoutConstraint.activate([
            container.heightAnchor.constraint(equalToConstant: 52),
            rowTitle.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            rowTitle.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            datePicker.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            datePicker.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            datePicker.leadingAnchor.constraint(greaterThanOrEqualTo: rowTitle.trailingAnchor, constant: 12)
        ])
        return container
    }

    private func makeDivisionChips() -> UIView {
        divisionChipStack.axis = .horizontal
        divisionChipStack.spacing = 8
        divisionChipStack.translatesAutoresizingMaskIntoConstraints = false

        for (index, division) in divisionOptions.enumerated() {
            let chip = UIButton(type: .system)
            var config = UIButton.Configuration.filled()
            config.title = division?.shortName ?? HyroxSimStrings.Localizable.RaceTarget.Field.Division.undecided
            config.cornerStyle = .capsule
            config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
            chip.configuration = config
            chip.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
            chip.layer.cornerRadius = 18
            chip.layer.cornerCurve = .continuous
            chip.layer.borderWidth = 0.5
            chip.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
            chip.tag = index
            chip.addTarget(self, action: #selector(divisionChipTapped(_:)), for: .touchUpInside)
            divisionChipStack.addArrangedSubview(chip)
        }

        let scroll = UIScrollView()
        scroll.showsHorizontalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(divisionChipStack)
        NSLayoutConstraint.activate([
            divisionChipStack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            divisionChipStack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            divisionChipStack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            divisionChipStack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            divisionChipStack.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor),
            scroll.heightAnchor.constraint(equalToConstant: 38)
        ])
        return scroll
    }

    private func makeGoalRow() -> UIView {
        goalValueLabel.font = .monospacedDigitSystemFont(ofSize: 20, weight: .semibold)
        goalValueLabel.textColor = .white

        goalSwitch.onTintColor = DesignTokens.Color.accent
        goalSwitch.addTarget(self, action: #selector(goalSwitchChanged), for: .valueChanged)

        let stack = UIStackView(arrangedSubviews: [goalValueLabel, UIView(), goalSwitch])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 12
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let container = UIView()
        container.backgroundColor = DesignTokens.Color.surface
        container.layer.cornerRadius = DesignTokens.Radius.card
        container.layer.cornerCurve = .continuous
        container.layer.borderWidth = 0.5
        container.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        container.clipsToBounds = true
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        return container
    }

    private func makeGoalTierRow() -> UIView {
        goalTierStack.axis = .horizontal
        goalTierStack.spacing = 8
        goalTierStack.translatesAutoresizingMaskIntoConstraints = false

        goalTierScroll.showsHorizontalScrollIndicator = false
        goalTierScroll.translatesAutoresizingMaskIntoConstraints = false
        goalTierScroll.addSubview(goalTierStack)
        NSLayoutConstraint.activate([
            goalTierStack.topAnchor.constraint(equalTo: goalTierScroll.contentLayoutGuide.topAnchor, constant: 2),
            goalTierStack.leadingAnchor.constraint(equalTo: goalTierScroll.contentLayoutGuide.leadingAnchor),
            goalTierStack.trailingAnchor.constraint(equalTo: goalTierScroll.contentLayoutGuide.trailingAnchor),
            goalTierStack.bottomAnchor.constraint(equalTo: goalTierScroll.contentLayoutGuide.bottomAnchor),
            goalTierScroll.heightAnchor.constraint(equalTo: goalTierScroll.frameLayoutGuide.heightAnchor, constant: -2),
            goalTierScroll.heightAnchor.constraint(equalToConstant: 44)
        ])
        return goalTierScroll
    }

    private func makeGoalIntelligenceCard() -> UIView {
        goalIntelligenceCard.backgroundColor = DesignTokens.Color.surface
        goalIntelligenceCard.layer.cornerRadius = DesignTokens.Radius.card
        goalIntelligenceCard.layer.cornerCurve = .continuous
        goalIntelligenceCard.layer.borderWidth = 0.5
        goalIntelligenceCard.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        goalIntelligenceCard.clipsToBounds = true

        // Header badges
        percentileBadgeLabel.font = .systemFont(ofSize: 12, weight: .bold)
        percentileBadgeLabel.textColor = DesignTokens.Color.accent
        percentileBadgeLabel.numberOfLines = 0

        matchedVenueBadgeLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        matchedVenueBadgeLabel.textColor = DesignTokens.Color.runAccent
        matchedVenueBadgeLabel.numberOfLines = 0

        // 3-color proportional capsule bar
        barTrackView.backgroundColor = DesignTokens.Color.surfaceDeep
        barTrackView.layer.cornerRadius = 4
        barTrackView.clipsToBounds = true
        barTrackView.translatesAutoresizingMaskIntoConstraints = false

        runBarView.backgroundColor = DesignTokens.Color.runAccent
        roxBarView.backgroundColor = DesignTokens.Color.roxZoneAccent
        stationBarView.backgroundColor = DesignTokens.Color.accent
        [runBarView, roxBarView, stationBarView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            barTrackView.addSubview($0)
        }

        let runW = runBarView.widthAnchor.constraint(equalTo: barTrackView.widthAnchor, multiplier: 0.49)
        let roxW = roxBarView.widthAnchor.constraint(equalTo: barTrackView.widthAnchor, multiplier: 0.07)
        runBarWidthConstraint = runW
        roxBarWidthConstraint = roxW

        NSLayoutConstraint.activate([
            barTrackView.heightAnchor.constraint(equalToConstant: 8),

            runBarView.topAnchor.constraint(equalTo: barTrackView.topAnchor),
            runBarView.bottomAnchor.constraint(equalTo: barTrackView.bottomAnchor),
            runBarView.leadingAnchor.constraint(equalTo: barTrackView.leadingAnchor),
            runW,

            roxBarView.topAnchor.constraint(equalTo: barTrackView.topAnchor),
            roxBarView.bottomAnchor.constraint(equalTo: barTrackView.bottomAnchor),
            roxBarView.leadingAnchor.constraint(equalTo: runBarView.trailingAnchor),
            roxW,

            stationBarView.topAnchor.constraint(equalTo: barTrackView.topAnchor),
            stationBarView.bottomAnchor.constraint(equalTo: barTrackView.bottomAnchor),
            stationBarView.leadingAnchor.constraint(equalTo: roxBarView.trailingAnchor),
            stationBarView.trailingAnchor.constraint(equalTo: barTrackView.trailingAnchor)
        ])

        // 3-column split breakdown
        let runColumn = makeBudgetMetricColumn(
            dotColor: DesignTokens.Color.runAccent,
            title: "러닝 8회",
            valueLabel: runBreakdownLabel
        )
        let roxColumn = makeBudgetMetricColumn(
            dotColor: DesignTokens.Color.roxZoneAccent,
            title: "록스존 동선",
            valueLabel: roxBreakdownLabel
        )
        let stationColumn = makeBudgetMetricColumn(
            dotColor: DesignTokens.Color.accent,
            title: "스테이션 8종",
            valueLabel: stationBreakdownLabel
        )

        let metricsRow = UIStackView(arrangedSubviews: [runColumn, roxColumn, stationColumn])
        metricsRow.axis = .horizontal
        metricsRow.spacing = 8
        metricsRow.distribution = .fillEqually

        runPaceHintLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        runPaceHintLabel.textColor = DesignTokens.Color.textPrimary

        benchmarkFootnoteLabel.font = .systemFont(ofSize: 11, weight: .medium)
        benchmarkFootnoteLabel.textColor = DesignTokens.Color.textTertiary
        benchmarkFootnoteLabel.numberOfLines = 0

        let divider = UIView()
        divider.backgroundColor = DesignTokens.Color.borderSubtle
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.heightAnchor.constraint(equalToConstant: 0.5).isActive = true

        let autoApplyLabel = UILabel()
        autoApplyLabel.text = "저장 시 16구간 목표 페이스에 자동 배분"
        autoApplyLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        autoApplyLabel.textColor = .white
        autoApplyLabel.numberOfLines = 0

        applyPacePlanSwitch.isOn = true
        applyPacePlanSwitch.onTintColor = DesignTokens.Color.accent
        applyPacePlanSwitch.setContentHuggingPriority(.required, for: .horizontal)
        applyPacePlanSwitch.setContentCompressionResistancePriority(.required, for: .horizontal)

        let autoApplyRow = UIStackView(arrangedSubviews: [autoApplyLabel, applyPacePlanSwitch])
        autoApplyRow.axis = .horizontal
        autoApplyRow.alignment = .center
        autoApplyRow.spacing = 10

        let stack = UIStackView(arrangedSubviews: [
            percentileBadgeLabel,
            matchedVenueBadgeLabel,
            barTrackView,
            metricsRow,
            runPaceHintLabel,
            benchmarkFootnoteLabel,
            divider,
            autoApplyRow
        ])
        stack.axis = .vertical
        stack.spacing = 8
        stack.setCustomSpacing(10, after: matchedVenueBadgeLabel)
        stack.setCustomSpacing(10, after: metricsRow)
        stack.setCustomSpacing(10, after: benchmarkFootnoteLabel)
        stack.setCustomSpacing(10, after: divider)
        stack.isLayoutMarginsRelativeArrangement = true
        stack.directionalLayoutMargins = .init(top: 16, leading: 16, bottom: 16, trailing: 16)
        stack.translatesAutoresizingMaskIntoConstraints = false
        goalIntelligenceCard.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: goalIntelligenceCard.topAnchor),
            stack.leadingAnchor.constraint(equalTo: goalIntelligenceCard.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: goalIntelligenceCard.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: goalIntelligenceCard.bottomAnchor)
        ])

        return goalIntelligenceCard
    }

    private func makeBudgetMetricColumn(dotColor: UIColor, title: String, valueLabel: UILabel) -> UIView {
        let dot = UIView()
        dot.backgroundColor = dotColor
        dot.layer.cornerRadius = 3.5
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.widthAnchor.constraint(equalToConstant: 7).isActive = true
        dot.heightAnchor.constraint(equalToConstant: 7).isActive = true

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 10.5, weight: .semibold)
        titleLabel.textColor = DesignTokens.Color.textSecondary

        let header = UIStackView(arrangedSubviews: [dot, titleLabel])
        header.axis = .horizontal
        header.alignment = .center
        header.spacing = 5

        valueLabel.font = .monospacedDigitSystemFont(ofSize: 15, weight: .bold)
        valueLabel.textColor = .white

        let col = UIStackView(arrangedSubviews: [header, valueLabel])
        col.axis = .vertical
        col.spacing = 3
        col.isLayoutMarginsRelativeArrangement = true
        col.directionalLayoutMargins = .init(top: 8, leading: 10, bottom: 8, trailing: 8)
        col.backgroundColor = DesignTokens.Color.surfaceDeep
        col.layer.cornerRadius = 12
        col.layer.cornerCurve = .continuous
        return col
    }

    private func makeNoteRow() -> UIView {
        noteView.backgroundColor = DesignTokens.Color.surface
        noteView.textColor = .white
        noteView.font = .systemFont(ofSize: 15, weight: .regular)
        noteView.layer.cornerRadius = DesignTokens.Radius.card
        noteView.layer.cornerCurve = .continuous
        noteView.layer.borderWidth = 0.5
        noteView.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        noteView.clipsToBounds = true
        noteView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        noteView.isScrollEnabled = false
        noteView.delegate = self
        noteView.inputAccessoryView = doneToolbar
        noteView.translatesAutoresizingMaskIntoConstraints = false
        noteView.heightAnchor.constraint(greaterThanOrEqualToConstant: 90).isActive = true

        notePlaceholderLabel.text = HyroxSimStrings.Localizable.RaceTarget.Field.Note.placeholder
        notePlaceholderLabel.font = .systemFont(ofSize: 15, weight: .regular)
        notePlaceholderLabel.textColor = DesignTokens.Color.textTertiary
        notePlaceholderLabel.translatesAutoresizingMaskIntoConstraints = false
        noteView.addSubview(notePlaceholderLabel)
        NSLayoutConstraint.activate([
            notePlaceholderLabel.topAnchor.constraint(equalTo: noteView.topAnchor, constant: 12),
            notePlaceholderLabel.leadingAnchor.constraint(equalTo: noteView.leadingAnchor, constant: 16)
        ])
        return noteView
    }

    private func makeDoneToolbar() -> UIToolbar {
        let toolbar = UIToolbar()
        toolbar.barStyle = .black
        toolbar.tintColor = DesignTokens.Color.accent
        toolbar.items = [
            UIBarButtonItem(systemItem: .flexibleSpace),
            UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
                self?.view.endEditing(true)
            })
        ]
        toolbar.sizeToFit()
        return toolbar
    }

    // MARK: - State ↔ Controls

    private func applyFormToControls() {
        nameField.text = form.eventName
        cityField.text = form.city
        datePicker.date = form.date
        noteView.text = form.note
        notePlaceholderLabel.isHidden = !form.note.isEmpty

        if let goal = form.goalDurationSeconds, goal > 0 {
            goalSwitch.isOn = true
            applyPickerSeconds(Int(goal), animated: false)
        } else {
            goalSwitch.isOn = false
            goalPicker.selectRow(selectedHours, inComponent: 0, animated: false)
            goalPicker.selectRow(selectedMinutes, inComponent: 2, animated: false)
            goalPicker.selectRow(selectedSeconds, inComponent: 4, animated: false)
        }

        rebuildGoalTierChips()
        updateVenueQuickMatchChips()
        updateGoalDisplay()
        updateDivisionChips()
        updatePastDateHint()
        updateToolRows()
    }

    private func applyPickerSeconds(_ totalSeconds: Int, animated: Bool) {
        let total = max(0, totalSeconds)
        selectedHours = min(Self.maxGoalHours, total / 3600)
        selectedMinutes = (total % 3600) / 60
        selectedSeconds = total % 60

        goalPicker.selectRow(selectedHours, inComponent: 0, animated: animated)
        goalPicker.selectRow(selectedMinutes, inComponent: 2, animated: animated)
        goalPicker.selectRow(selectedSeconds, inComponent: 4, animated: animated)
    }

    private func updateGoalDisplay() {
        let isGoalEnabled = goalSwitch.isOn
        goalPicker.isHidden = !isGoalEnabled
        goalTierScroll.isHidden = !isGoalEnabled
        goalIntelligenceCard.isHidden = !isGoalEnabled

        goalValueLabel.text = isGoalEnabled
            ? DurationFormatter.hms(TimeInterval(currentGoalSeconds))
            : HyroxSimStrings.Localizable.RaceTarget.Field.Goal.unset
        goalValueLabel.textColor = isGoalEnabled ? .white : DesignTokens.Color.textTertiary

        if isGoalEnabled {
            updateGoalTierSelectionHighlight()
            updateGoalIntelligenceCard()
        }
    }

    private var currentGoalSeconds: Int {
        selectedHours * 3600 + selectedMinutes * 60 + selectedSeconds
    }

    private var activeDivisionForIntelligence: HyroxDivision {
        form.division ?? .menOpenSingle
    }

    private func matchedVenue() -> HyroxVenue {
        let city = (cityField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let event = (nameField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !city.isEmpty {
            let candidate = VenueCatalog.match(eventText: city)
            if candidate.cityKeywords.contains(where: { city.lowercased().contains($0.lowercased()) })
                || candidate.defaultName.lowercased().contains(city.lowercased()) {
                return candidate
            }
        }
        return VenueCatalog.match(eventText: event.isEmpty ? city : event)
    }

    private func dataset(for division: HyroxDivision) -> PaceDataset? {
        try? paceSnapshot?.dataset(for: division)
    }

    private func rebuildGoalTierChips() {
        goalTierStack.arrangedSubviews.forEach {
            goalTierStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        let division = activeDivisionForIntelligence
        currentGoalPresets = GoalIntelligenceEngine.presets(for: division, dataset: dataset(for: division))

        for (index, preset) in currentGoalPresets.enumerated() {
            let chip = UIButton(type: .system)
            var config = UIButton.Configuration.filled()
            config.title = "\(preset.badgeText) · \(DurationFormatter.hms(preset.targetSeconds))"
            config.cornerStyle = .capsule
            config.baseBackgroundColor = DesignTokens.Color.surface
            config.baseForegroundColor = DesignTokens.Color.textSecondary
            config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12)
            config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = .monospacedDigitSystemFont(ofSize: 12, weight: .bold)
                return outgoing
            }
            chip.configuration = config
            chip.layer.cornerRadius = 18
            chip.layer.cornerCurve = .continuous
            chip.layer.borderWidth = 0.5
            chip.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
            chip.tag = index
            chip.addTarget(self, action: #selector(goalTierChipTapped(_:)), for: .touchUpInside)
            goalTierStack.addArrangedSubview(chip)
        }
        updateGoalTierSelectionHighlight()
    }

    private func updateGoalTierSelectionHighlight() {
        let goal = currentGoalSeconds
        for (index, view) in goalTierStack.arrangedSubviews.enumerated() {
            guard index < currentGoalPresets.count,
                  let button = view as? UIButton,
                  var config = button.configuration else { continue }
            let isMatched = abs(Int(currentGoalPresets[index].targetSeconds.rounded()) - goal) <= 1
            config.baseBackgroundColor = isMatched ? DesignTokens.Color.accent : DesignTokens.Color.surface
            config.baseForegroundColor = isMatched ? .black : DesignTokens.Color.textSecondary
            button.configuration = config
            button.layer.borderColor = (isMatched
                ? DesignTokens.Color.accent
                : DesignTokens.Color.borderSubtle).cgColor
        }
    }

    private func updateVenueQuickMatchChips() {
        let nameLower = (nameField.text ?? "").lowercased()
        let cityLower = (cityField.text ?? "").lowercased()

        for (index, view) in venueChipStack.arrangedSubviews.enumerated() {
            guard index < Self.venueQuickOptions.count,
                  let button = view as? UIButton,
                  var config = button.configuration else { continue }
            let option = Self.venueQuickOptions[index]
            let isMatched = (!nameLower.isEmpty && nameLower == option.eventName.lowercased())
                || (!cityLower.isEmpty && cityLower.contains(option.city.lowercased()))
            config.baseBackgroundColor = isMatched
                ? DesignTokens.Color.accentGlow
                : DesignTokens.Color.surface
            config.baseForegroundColor = isMatched
                ? DesignTokens.Color.accent
                : DesignTokens.Color.textSecondary
            button.configuration = config
            button.layer.borderColor = (isMatched
                ? DesignTokens.Color.accentBorder
                : DesignTokens.Color.borderSubtle).cgColor
        }
    }

    private func updateGoalIntelligenceCard() {
        let division = activeDivisionForIntelligence
        let venue = matchedVenue()
        let goalSeconds = TimeInterval(max(currentGoalSeconds, 1800))
        let budget = GoalIntelligenceEngine.budget(
            totalGoalSeconds: goalSeconds,
            division: division,
            venue: venue,
            dataset: dataset(for: division),
            planner: pacePlanner
        )

        percentileBadgeLabel.text = String(
            format: "예상 상위 %.1f%% · S8–S9 글로벌 기준 (%@)",
            budget.estimatedTopPercent,
            division.shortName
        )
        matchedVenueBadgeLabel.text = "✓ \(venue.defaultName) \(venue.hallWidthMeters)×\(venue.hallDepthMeters)m · 1랩 \(venue.trackLengthMeters)m"

        let total = max(budget.totalGoalSeconds, 1)
        let runRatio = CGFloat(min(max(budget.runTotalSeconds / total, 0.08), 0.85))
        let roxRatio = CGFloat(min(max(budget.roxZoneTotalSeconds / total, 0.03), 0.30))

        runBarWidthConstraint?.isActive = false
        roxBarWidthConstraint?.isActive = false
        let newRunW = runBarView.widthAnchor.constraint(equalTo: barTrackView.widthAnchor, multiplier: runRatio)
        let newRoxW = roxBarView.widthAnchor.constraint(equalTo: barTrackView.widthAnchor, multiplier: roxRatio)
        runBarWidthConstraint = newRunW
        roxBarWidthConstraint = newRoxW
        NSLayoutConstraint.activate([newRunW, newRoxW])

        runBreakdownLabel.text = DurationFormatter.ms(budget.runTotalSeconds)
        roxBreakdownLabel.text = DurationFormatter.ms(budget.roxZoneTotalSeconds)
        stationBreakdownLabel.text = DurationFormatter.ms(budget.stationTotalSeconds)

        let pureRunKm = Double(venue.runDistancesMeters.reduce(0, +)) / 1000.0
        runPaceHintLabel.text = "필요 평균 러닝 페이스: \(DurationFormatter.pace(budget.averageRunPacePerKmSeconds)) (총 \(String(format: "%.2f", pureRunKm)) km)"

        let benchmark = SeasonBenchmarkCatalog.benchmark(for: division)
        benchmarkFootnoteLabel.text = "WR \(DurationFormatter.hms(benchmark.worldRecordSeconds)) · 🇰🇷 한국 평균 \(DurationFormatter.hms(benchmark.koreaEventAvgSeconds))"
    }

    private func updateDivisionChips() {
        for (index, chip) in divisionChipStack.arrangedSubviews.enumerated() {
            guard let button = chip as? UIButton, var config = button.configuration else { continue }
            let isSelected = divisionOptions[index] == form.division
            config.baseBackgroundColor = isSelected
                ? DesignTokens.Color.accent
                : DesignTokens.Color.surface
            config.baseForegroundColor = isSelected ? .black : DesignTokens.Color.textSecondary
            button.configuration = config
            button.layer.borderColor = (isSelected
                ? DesignTokens.Color.accent
                : DesignTokens.Color.borderSubtle).cgColor
        }
    }

    private func updatePastDateHint() {
        pastDateHintLabel.isHidden = !form.isPastDate()
    }

    /// 분담 계획은 2인 디비전(더블스·혼성)에서만 보여 준다. 싱글 출전자에게는 나눌 상대가 없다.
    private func updateToolRows() {
        teamSplitRow.isHidden = !(form.division?.isDoubles ?? false)
    }

    // MARK: - Actions

    @objc private func venueTextDidChange() {
        updateVenueQuickMatchChips()
        if goalSwitch.isOn {
            updateGoalIntelligenceCard()
        }
    }

    @objc private func venueQuickChipTapped(_ sender: UIButton) {
        guard sender.tag >= 0, sender.tag < Self.venueQuickOptions.count else { return }
        let option = Self.venueQuickOptions[sender.tag]
        nameField.text = option.eventName
        cityField.text = option.city
        updateVenueQuickMatchChips()
        if goalSwitch.isOn {
            updateGoalIntelligenceCard()
        }
    }

    @objc private func dateChanged() {
        form.date = datePicker.date
        updatePastDateHint()
    }

    @objc private func divisionChipTapped(_ sender: UIButton) {
        guard sender.tag < divisionOptions.count else { return }
        form.division = divisionOptions[sender.tag]
        updateDivisionChips()
        updateToolRows()
        rebuildGoalTierChips()
        if goalSwitch.isOn {
            updateGoalIntelligenceCard()
        }
    }

    @objc private func goalTierChipTapped(_ sender: UIButton) {
        guard sender.tag >= 0, sender.tag < currentGoalPresets.count else { return }
        let preset = currentGoalPresets[sender.tag]
        applyPickerSeconds(Int(preset.targetSeconds.rounded()), animated: true)
        updateGoalDisplay()
    }

    /// 분담 계획 화면. 저장 전 상태에서도 열 수 있어야 하므로 입력값을 먼저 반영한다.
    /// 대회 날짜에서 거꾸로 센 주간 계획. 날짜가 지났으면 만들 것이 없다.
    @objc private func trainingPlanTapped() {
        view.endEditing(true)
        syncControlsToForm()
        guard PremiumAccess.require(.trainingPlan) else { return }
        let division = form.division ?? .menOpenSingle
        guard let plan = TrainingPlanBuilder.build(
            raceDate: form.date, weaknesses: PremiumAccess.latestWeaknesses(division)
        ) else {
            updatePastDateHint()
            return
        }
        let name = form.eventName.trimmingCharacters(in: .whitespacesAndNewlines)
        presentTool(TrainingPlanViewController(
            plan: plan,
            division: division,
            eventName: name.isEmpty ? HyroxSimStrings.Localizable.TrainingPlan.title : name
        ))
    }

    @objc private func teamSplitTapped() {
        view.endEditing(true)
        syncControlsToForm()
        presentTool(
            TeamSplitPlannerViewController(
                division: (form.division ?? .mixedDouble).doublesCounterpart,
                goalSeconds: form.goalDurationSeconds ?? 0,
                raceTargetId: form.existing?.id
            )
        )
    }

    /// PFT 벤치마크 화면. 저장된 기록에 닿을 수 있으면 최근 PFT 를 넘긴다.
    @objc private func benchmarkTapped() {
        view.endEditing(true)
        syncControlsToForm()
        presentTool(
            PFTBenchmarkViewController(
                record: (delegate as? BenchmarkRecordProviding)?.latestPFTRecord(),
                defaultDivision: form.division
            )
        )
    }

    @objc private func goalSwitchChanged() {
        if goalSwitch.isOn && currentGoalSeconds == 0 {
            let median = SeasonBenchmarkCatalog.benchmark(for: activeDivisionForIntelligence).medianSeconds
            applyPickerSeconds(Int(median.rounded()), animated: false)
        }
        updateGoalDisplay()
    }

    @objc private func saveTapped() {
        view.endEditing(true)
        syncControlsToForm()
        do {
            let target = try form.makeTarget()
            if applyPacePlanSwitch.isOn,
               let division = target.division,
               let goalSeconds = target.goalDurationSeconds,
               goalSeconds > 0 {
                let budget = GoalIntelligenceEngine.budget(
                    totalGoalSeconds: goalSeconds,
                    division: division,
                    venue: matchedVenue(),
                    dataset: dataset(for: division),
                    planner: pacePlanner
                )
                let store = TemplateGoalOverrideStore()
                let resolved = store.resolvedTemplate(from: HyroxPresets.template(for: division))
                let updated = budget.applyingBudget(to: resolved)
                store.save(updated)
            }
            delegate?.raceTargetEditorDidSave(target)
        } catch {
            presentValidationError(error)
        }
    }

    private func syncControlsToForm() {
        form.eventName = nameField.text ?? ""
        form.city = cityField.text ?? ""
        form.date = datePicker.date
        form.note = noteView.text ?? ""
        form.goalDurationSeconds = goalSwitch.isOn && currentGoalSeconds > 0
            ? TimeInterval(currentGoalSeconds)
            : nil
    }

    private func presentValidationError(_ error: Error) {
        let alert = DarkAlertController(
            title: HyroxSimStrings.Localizable.Alert.Error.title,
            message: (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        )
        alert.addAction(.init(
            title: HyroxSimStrings.Localizable.Button.ok,
            style: .normal,
            handler: { [weak self] in self?.nameField.becomeFirstResponder() }
        ))
        present(alert, animated: true)
    }
}

// MARK: - UITextFieldDelegate

extension RaceTargetEditorViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === nameField {
            cityField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }
}

// MARK: - UITextViewDelegate

extension RaceTargetEditorViewController: UITextViewDelegate {

    func textViewDidChange(_ textView: UITextView) {
        notePlaceholderLabel.isHidden = !(textView.text ?? "").isEmpty
    }
}

// MARK: - UIPickerView (목표 시간 h/m/s)

extension RaceTargetEditorViewController: UIPickerViewDataSource, UIPickerViewDelegate {

    func numberOfComponents(in pickerView: UIPickerView) -> Int { 6 }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        switch component {
        case 0: return Self.maxGoalHours + 1
        case 2, 4: return 60
        default: return 1
        }
    }

    func pickerView(_ pickerView: UIPickerView, widthForComponent component: Int) -> CGFloat {
        switch component {
        case 0, 2, 4: return 44
        default: return 24
        }
    }

    func pickerView(
        _ pickerView: UIPickerView,
        viewForRow row: Int,
        forComponent component: Int,
        reusing view: UIView?
    ) -> UIView {
        let label = (view as? UILabel) ?? UILabel()
        switch component {
        case 0, 2, 4:
            label.textAlignment = .right
            label.font = .monospacedDigitSystemFont(ofSize: 22, weight: .semibold)
            label.textColor = .white
            label.text = String(format: "%02d", row)
        default:
            label.textAlignment = .left
            label.font = .systemFont(ofSize: 16, weight: .medium)
            label.textColor = DesignTokens.Color.textSecondary
            label.text = component == 1 ? "h" : (component == 3 ? "m" : "s")
        }
        return label
    }

    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        switch component {
        case 0: selectedHours = row
        case 2: selectedMinutes = row
        case 4: selectedSeconds = row
        default: break
        }
        updateGoalDisplay()
    }
}
