//
//  TemplateDetailViewController.swift
//  HyroxSim
//
//  Created by bbdyno on 4/7/26.
//

import UIKit
import HyroxCore

@MainActor
protocol TemplateDetailViewControllerDelegate: AnyObject {
    func templateDetailDidTapStart(_ template: WorkoutTemplate)
    func templateDetailDidRequestDelete(_ template: WorkoutTemplate)
}

final class TemplateDetailViewController: UIViewController {

    weak var delegate: TemplateDetailViewControllerDelegate?
    private var template: WorkoutTemplate
    private var preservedRoxSegments: [WorkoutSegment]
    private let onTemplateUpdated: ((WorkoutTemplate) -> Void)?
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let titleLabel = UILabel()
    private let metaLabel = UILabel()
    private let goalValueLabel = UILabel()
    private let goalHintLabel = UILabel()
    private let roxZoneSwitch = UISwitch()
    private let roxSubtitleLabel = UILabel()
    private let courseRowsStack = UIStackView()
    private let footerContainer = UIView()
    private let startButton = UIButton(type: .system)

    init(
        template: WorkoutTemplate,
        onTemplateUpdated: ((WorkoutTemplate) -> Void)? = nil
    ) {
        self.template = template
        self.preservedRoxSegments = template.segments.filter { $0.type == .roxZone }
        self.onTemplateUpdated = onTemplateUpdated
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = DesignTokens.Color.background
        applyDarkNavBarAppearance()
        navigationItem.largeTitleDisplayMode = .never
        setupFooter()
        setupScrollView()
        buildContent()
        rebuildContent()
        setupNavBarItems()
    }

    private func setupNavBarItems() {
        // 빌트인 프리셋은 코드에 박혀 있어 삭제 불가. 커스텀 템플릿만 삭제 노출.
        guard !template.isBuiltIn else { return }
        let item = UIBarButtonItem(
            image: UIImage(systemName: "trash"),
            style: .plain,
            target: self,
            action: #selector(deleteTapped)
        )
        item.tintColor = .systemRed
        navigationItem.rightBarButtonItem = item
    }

    @objc private func deleteTapped() {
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
                guard let self else { return }
                self.delegate?.templateDetailDidRequestDelete(self.template)
            }
        ))
        present(alert, animated: true)
    }

    // MARK: - Layout

    private func setupScrollView() {
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: footerContainer.topAnchor)
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 0
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)
        let m: CGFloat = 24
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: m),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: m),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -m),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -m)
        ])
    }

    private func setupFooter() {
        footerContainer.translatesAutoresizingMaskIntoConstraints = false
        footerContainer.backgroundColor = DesignTokens.Color.background
        view.addSubview(footerContainer)

        startButton.setAttributedTitle(NSAttributedString(
            string: HyroxSimStrings.Localizable.Button.startWorkout,
            attributes: [
                .font: UIFont.systemFont(ofSize: 16, weight: .heavy),
                .foregroundColor: UIColor.black
            ]
        ), for: .normal)
        startButton.backgroundColor = DesignTokens.Color.accent
        startButton.layer.cornerRadius = 26
        startButton.layer.cornerCurve = .continuous
        startButton.layer.shadowColor = DesignTokens.Color.accent.cgColor
        startButton.layer.shadowOpacity = 0.22
        startButton.layer.shadowRadius = 12
        startButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        startButton.translatesAutoresizingMaskIntoConstraints = false
        startButton.addTarget(self, action: #selector(startTapped), for: .touchUpInside)
        footerContainer.addSubview(startButton)

        NSLayoutConstraint.activate([
            footerContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footerContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            footerContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            startButton.topAnchor.constraint(equalTo: footerContainer.topAnchor, constant: 12),
            startButton.leadingAnchor.constraint(equalTo: footerContainer.leadingAnchor, constant: 24),
            startButton.trailingAnchor.constraint(equalTo: footerContainer.trailingAnchor, constant: -24),
            startButton.heightAnchor.constraint(equalToConstant: 52),
            startButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12)
        ])
    }

    private func rebuildContent() {
        title = template.isBuiltIn ? (template.division?.shortName ?? template.name) : template.name
        titleLabel.text = (template.isBuiltIn ? (template.division?.displayName ?? template.name) : template.name).uppercased()

        let stations = template.segments.filter { $0.type == .station }.count
        let runDist = template.segments.filter { $0.type == .run }.compactMap(\.distanceMeters).reduce(0, +)
        let mins = Int(template.estimatedDurationSeconds / 60)
        metaLabel.setTracked("\(stations) STATIONS  ·  \(DistanceFormatter.short(runDist).uppercased()) RUN  ·  ~\(mins) MIN", kern: 1.2)
        goalValueLabel.text = DurationFormatter.hms(template.estimatedDurationSeconds)
        goalHintLabel.text = HyroxSimStrings.Localizable.Button.editSegmentTargets

        roxZoneSwitch.isOn = template.usesRoxZone
        roxSubtitleLabel.text = template.usesRoxZone
            ? HyroxSimStrings.Localizable.Roxzone.Subtitle.on
            : HyroxSimStrings.Localizable.Roxzone.Subtitle.off

        rebuildCourseRows()
    }

    private func buildContent() {
        titleLabel.font = DesignTokens.Font.wide(24, weight: .heavy)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.7
        contentStack.addArrangedSubview(titleLabel)

        addSpacer(6)

        metaLabel.font = .systemFont(ofSize: 12, weight: .medium)
        metaLabel.textColor = DesignTokens.Color.textSecondary
        metaLabel.numberOfLines = 0
        contentStack.addArrangedSubview(metaLabel)

        addSpacer(18)
        contentStack.addArrangedSubview(makeGoalCard())
        addSpacer(12)

        let card = UIView()
        card.backgroundColor = DesignTokens.Color.surface
        card.layer.cornerRadius = 18
        card.layer.cornerCurve = .continuous
        card.layer.borderWidth = 0.5
        card.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        card.clipsToBounds = true
        card.heightAnchor.constraint(greaterThanOrEqualToConstant: 68).isActive = true

        let titleLabel = UILabel()
        titleLabel.font = .systemFont(ofSize: 10.5, weight: .bold)
        titleLabel.textColor = DesignTokens.Color.roxZoneAccent
        titleLabel.setTracked("ROX ZONE", kern: 1.5)

        roxSubtitleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        roxSubtitleLabel.textColor = DesignTokens.Color.textSecondary
        roxSubtitleLabel.numberOfLines = 0

        roxZoneSwitch.onTintColor = DesignTokens.Color.accent
        roxZoneSwitch.removeTarget(nil, action: nil, for: .valueChanged)
        roxZoneSwitch.addTarget(self, action: #selector(roxZoneToggleChanged), for: .valueChanged)

        let labels = UIStackView(arrangedSubviews: [titleLabel, roxSubtitleLabel])
        labels.axis = .vertical
        labels.spacing = 4

        let row = UIStackView(arrangedSubviews: [labels, roxZoneSwitch])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            row.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            row.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
        ])

        contentStack.addArrangedSubview(card)
        addSpacer(22)

        let courseLabel = UILabel()
        courseLabel.font = .systemFont(ofSize: 10.5, weight: .bold)
        courseLabel.textColor = DesignTokens.Color.textSecondary
        courseLabel.setTracked("SEGMENTS", kern: 1.5)
        contentStack.addArrangedSubview(courseLabel)
        addSpacer(10)

        let segmentsCard = UIView()
        segmentsCard.backgroundColor = DesignTokens.Color.surface
        segmentsCard.layer.cornerRadius = 18
        segmentsCard.layer.cornerCurve = .continuous
        segmentsCard.layer.borderWidth = 0.5
        segmentsCard.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        segmentsCard.clipsToBounds = true

        courseRowsStack.axis = .vertical
        courseRowsStack.spacing = 2
        courseRowsStack.translatesAutoresizingMaskIntoConstraints = false
        segmentsCard.addSubview(courseRowsStack)
        NSLayoutConstraint.activate([
            courseRowsStack.topAnchor.constraint(equalTo: segmentsCard.topAnchor, constant: 12),
            courseRowsStack.leadingAnchor.constraint(equalTo: segmentsCard.leadingAnchor, constant: 14),
            courseRowsStack.trailingAnchor.constraint(equalTo: segmentsCard.trailingAnchor, constant: -14),
            courseRowsStack.bottomAnchor.constraint(equalTo: segmentsCard.bottomAnchor, constant: -12)
        ])
        contentStack.addArrangedSubview(segmentsCard)
        addSpacer(24)
    }

    private func rebuildCourseRows() {
        courseRowsStack.arrangedSubviews.forEach {
            courseRowsStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        var stationIdx = 0
        for seg in template.segments {
            switch seg.type {
            case .run:
                addSegmentRow(
                    to: courseRowsStack,
                    num: nil,
                    title: "Running",
                    detail: DistanceFormatter.short(seg.distanceMeters ?? 0),
                    color: DesignTokens.Color.runAccent,
                    dimmed: false
                )
            case .roxZone:
                addSegmentRow(
                    to: courseRowsStack,
                    num: nil,
                    title: "Rox Zone",
                    detail: nil,
                    color: DesignTokens.Color.roxZoneAccent,
                    dimmed: true
                )
            case .station:
                stationIdx += 1
                let name = seg.stationKind?.displayName ?? "Station"
                var detail = seg.stationTarget?.formatted ?? ""
                if let w = seg.weightKg {
                    detail += " · \(Int(w))kg"
                    if let n = seg.weightNote { detail += " \(n)" }
                }
                addSegmentRow(
                    to: courseRowsStack,
                    num: String(format: "%02d", stationIdx),
                    title: name,
                    detail: detail,
                    color: DesignTokens.Color.accent,
                    dimmed: false
                )
            }
        }
    }

    @objc private func startTapped() {
        delegate?.templateDetailDidTapStart(template)
    }

    @objc private func editGoalsTapped() {
        let rootVC: UIViewController
        // 페이스 데이터는 8×1km + 공식 스테이션 8개 경기에서 뽑은 것이라,
        // 구조를 바꾼 템플릿(하프·2km 런·커스텀 스테이션)은 디비전이 남아 있어도 플래너로 보내지 않는다.
        if template.division != nil,
           template.isStandardHyroxCourse,
           let pacePlanner = try? PaceReferenceLoader.loadPacePlanner() {
            let planner = PacePlannerViewController(
                template: template,
                planner: pacePlanner,
                goalOverrideStore: TemplateGoalOverrideStore()
            )
            planner.delegate = self
            rootVC = planner
        } else {
            let goalVC = WorkoutGoalSetupViewController(
                template: template,
                screenTitle: "Edit Goals",
                confirmButtonTitle: "Save Goals"
            )
            goalVC.delegate = self
            rootVC = goalVC
        }

        let nav = UINavigationController(rootViewController: rootVC)
        nav.applyDarkTheme()
        if let sheet = nav.sheetPresentationController {
            sheet.detents = [.large()]
        }
        present(nav, animated: true)
    }

    @objc private func roxZoneToggleChanged() {
        template = template.settingUsesRoxZone(
            roxZoneSwitch.isOn,
            preservedRoxSegments: preservedRoxSegments
        )
        if template.usesRoxZone {
            preservedRoxSegments = template.segments.filter { $0.type == .roxZone }
        }
        onTemplateUpdated?(template)
        rebuildContent()
    }

    // MARK: - Helpers

    private func makeGoalCard() -> UIView {
        let card = UIView()
        card.isUserInteractionEnabled = true
        card.backgroundColor = DesignTokens.Color.surface
        card.layer.cornerRadius = 18
        card.layer.cornerCurve = .continuous
        card.layer.borderWidth = 0.5
        card.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        card.clipsToBounds = true

        let titleLabel = UILabel()
        titleLabel.font = .systemFont(ofSize: 10.5, weight: .bold)
        titleLabel.textColor = DesignTokens.Color.textSecondary
        titleLabel.setTracked("GOAL", kern: 1.5)

        goalValueLabel.font = DesignTokens.Font.number(24)
        goalValueLabel.textColor = .white

        goalHintLabel.font = .systemFont(ofSize: 12, weight: .medium)
        goalHintLabel.textColor = DesignTokens.Color.textSecondary

        let labels = UIStackView(arrangedSubviews: [titleLabel, goalValueLabel, goalHintLabel])
        labels.axis = .vertical
        labels.spacing = 4

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = DesignTokens.Color.textTertiary
        chevron.contentMode = .scaleAspectFit
        chevron.translatesAutoresizingMaskIntoConstraints = false
        chevron.widthAnchor.constraint(equalToConstant: 14).isActive = true

        let row = UIStackView(arrangedSubviews: [labels, chevron])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            row.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            row.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
        ])

        card.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(editGoalsTapped)))
        return card
    }

    private func addSegmentRow(
        to stackView: UIStackView,
        num: String?,
        title: String,
        detail: String?,
        color: UIColor,
        dimmed: Bool
    ) {
        let row = UIStackView()
        row.alignment = .center
        row.spacing = 10

        if let num {
            let badge = UIView()
            badge.backgroundColor = color.withAlphaComponent(0.16)
            badge.layer.cornerRadius = 10
            badge.layer.cornerCurve = .continuous
            badge.clipsToBounds = true
            badge.translatesAutoresizingMaskIntoConstraints = false
            badge.widthAnchor.constraint(equalToConstant: 30).isActive = true
            badge.heightAnchor.constraint(equalToConstant: 20).isActive = true
            let lbl = UILabel()
            lbl.text = num
            lbl.font = DesignTokens.Font.number(10, weight: .black)
            lbl.textColor = color
            lbl.textAlignment = .center
            lbl.translatesAutoresizingMaskIntoConstraints = false
            badge.addSubview(lbl)
            NSLayoutConstraint.activate([lbl.centerXAnchor.constraint(equalTo: badge.centerXAnchor), lbl.centerYAnchor.constraint(equalTo: badge.centerYAnchor)])
            row.addArrangedSubview(badge)
        } else {
            let dotSlot = UIView()
            dotSlot.translatesAutoresizingMaskIntoConstraints = false
            dotSlot.widthAnchor.constraint(equalToConstant: 30).isActive = true
            dotSlot.heightAnchor.constraint(equalToConstant: 20).isActive = true
            let dot = UIView()
            dot.backgroundColor = color.withAlphaComponent(dimmed ? 0.55 : 0.9)
            dot.layer.cornerRadius = 3.5
            dot.translatesAutoresizingMaskIntoConstraints = false
            dotSlot.addSubview(dot)
            NSLayoutConstraint.activate([
                dot.centerXAnchor.constraint(equalTo: dotSlot.centerXAnchor),
                dot.centerYAnchor.constraint(equalTo: dotSlot.centerYAnchor),
                dot.widthAnchor.constraint(equalToConstant: 7),
                dot.heightAnchor.constraint(equalToConstant: 7)
            ])
            row.addArrangedSubview(dotSlot)
        }

        let alpha: CGFloat = dimmed ? 0.5 : 1.0
        let nameLabel = UILabel()
        nameLabel.text = title
        nameLabel.font = num != nil ? .systemFont(ofSize: 14, weight: .bold) : .systemFont(ofSize: 13, weight: .medium)
        nameLabel.textColor = UIColor.white.withAlphaComponent(alpha)
        row.addArrangedSubview(nameLabel)

        if let detail, !detail.isEmpty {
            let detailLabel = UILabel()
            detailLabel.text = detail
            detailLabel.font = .systemFont(ofSize: 12, weight: .medium)
            detailLabel.textColor = DesignTokens.Color.textTertiary
            detailLabel.textAlignment = .right
            row.addArrangedSubview(detailLabel)
            nameLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        }

        let container = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 6),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -6)
        ])
        stackView.addArrangedSubview(container)
    }

    private func addLabel(_ text: String, font: UIFont, color: UIColor) {
        let l = UILabel()
        l.text = text
        l.font = font
        l.textColor = color
        l.numberOfLines = 0
        contentStack.addArrangedSubview(l)
    }

    private func addSpacer(_ h: CGFloat) {
        let v = UIView()
        v.heightAnchor.constraint(equalToConstant: h).isActive = true
        contentStack.addArrangedSubview(v)
    }

    private func addSeparator(color: UIColor) {
        let v = UIView()
        v.backgroundColor = color
        v.heightAnchor.constraint(equalToConstant: 1).isActive = true
        contentStack.addArrangedSubview(v)
    }
}

extension TemplateDetailViewController: WorkoutGoalSetupViewControllerDelegate {

    func goalSetupDidCancel() {
        dismiss(animated: true)
    }

    func goalSetupDidConfirm(template: WorkoutTemplate) {
        self.template = template
        preservedRoxSegments = template.segments.filter { $0.type == .roxZone }
        onTemplateUpdated?(template)
        dismiss(animated: true) {
            self.rebuildContent()
        }
    }
}

extension TemplateDetailViewController: PacePlannerViewControllerDelegate {

    func pacePlannerDidCancel() {
        dismiss(animated: true)
    }

    func pacePlannerDidConfirm(template: WorkoutTemplate) {
        self.template = template
        preservedRoxSegments = template.segments.filter { $0.type == .roxZone }
        onTemplateUpdated?(template)
        dismiss(animated: true) {
            self.rebuildContent()
        }
    }
}
