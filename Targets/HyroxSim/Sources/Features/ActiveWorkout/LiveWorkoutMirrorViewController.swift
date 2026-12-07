//
//  LiveWorkoutMirrorViewController.swift
//  HyroxSim
//
//  Created by bbdyno on 4/7/26.
//

import UIKit
import HyroxCore

@MainActor
protocol LiveWorkoutMirrorDelegate: AnyObject {
    func mirrorDidClose()
    func mirrorSendCommand(_ command: WorkoutCommand)
}

final class LiveWorkoutMirrorViewController: UIViewController {

    weak var delegate: LiveWorkoutMirrorDelegate?

    private let backgroundView = UIView()
    private let contentStack = UIStackView()
    private let watchBadgePill = UIView()
    private let watchBadge = UILabel()
    private let gpsLabel = UILabel()
    private let phaseBadgePill = UIView()
    private let headerLabel = UILabel()
    private let subHeaderLabel = UILabel()
    private let segmentMetric = MetricView()
    private let totalMetric = MetricView()
    private let infoPrimaryMetric = MetricView()
    private let infoSecondaryMetric = MetricView()
    private let heartMetric = MetricView()
    private let goalCard = UIView()
    private let goalTitleLabel = UILabel()
    private let goalValueLabel = UILabel()
    private let goalDeltaLabel = UILabel()
    private let advanceControl = SlideActionControl()
    private let pauseButton = UIButton(type: .system)
    private let endButton = UIButton(type: .system)
    /// 연결 상태와 무관하게 항상 누를 수 있는 "미러 닫기" 컨트롤.
    private let closeButton = UIButton(type: .system)

    private var lastState: LiveWorkoutState?
    private var isConnected = true
    private var alertedGoalSegmentIndex: Int?
    /// 마지막으로 워치 상태를 받은 시각. 연결 판단의 기준.
    private(set) var lastStateReceivedAt: Date?

    init() {
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupButtons()
    }

    override var prefersStatusBarHidden: Bool { true }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = true
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func updateState(_ state: LiveWorkoutState, receivedAt: Date = Date()) {
        loadViewIfNeeded()

        if state.isOverGoal, alertedGoalSegmentIndex != state.currentSegmentIndex {
            alertedGoalSegmentIndex = state.currentSegmentIndex
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }

        lastState = state
        // 상태가 다시 들어왔다는 것 자체가 "연결됨" 의 증거 — 컨트롤을 자동 복구한다.
        lastStateReceivedAt = receivedAt
        isConnected = true
        applyConnectionBadge()

        gpsLabel.text = gpsText(for: state)
        gpsLabel.textColor = gpsColor(for: state)

        headerLabel.text = state.segmentLabel
        subHeaderLabel.text = state.segmentSubLabel
        subHeaderLabel.isHidden = state.segmentSubLabel == nil

        let phaseAccent = accentColor(for: state)
        headerLabel.textColor = phaseAccent
        phaseBadgePill.backgroundColor = phaseAccent.withAlphaComponent(0.15)
        phaseBadgePill.layer.borderColor = phaseAccent.withAlphaComponent(0.35).cgColor

        segmentMetric.setValue(state.segmentElapsedText, caption: "CURRENT")
        totalMetric.setValue(state.totalElapsedText, caption: "TOTAL")

        goalValueLabel.text = state.goalText
        goalDeltaLabel.text = state.goalDeltaText
        goalDeltaLabel.textColor = state.isOverGoal ? DesignTokens.Color.overGoal : DesignTokens.Color.accent
        segmentMetric.setValueColor(state.isOverGoal ? DesignTokens.Color.overGoal : DesignTokens.Color.textPrimary)

        if state.accentKindRaw == "station" {
            infoPrimaryMetric.setValue(state.stationNameText ?? "—", caption: "STATION")
            infoSecondaryMetric.setValue(state.stationTargetText ?? "—", caption: "TARGET")
            infoPrimaryMetric.setValueColor(accentColor(for: state))
            infoSecondaryMetric.setValueColor(.white)
        } else {
            infoPrimaryMetric.setValue(state.paceText, caption: "PACE")
            infoSecondaryMetric.setValue(state.distanceText, caption: "DISTANCE")
            infoPrimaryMetric.setValueColor(.white)
            infoSecondaryMetric.setValueColor(accentColor(for: state))
        }

        heartMetric.setValue("\(state.heartRateText) BPM", caption: "HEART")
        if let zoneRaw = state.heartRateZoneRaw, let zone = HeartRateZone(rawValue: zoneRaw) {
            heartMetric.setValueColor(colorFor(zone: zone))
        } else {
            heartMetric.setValueColor(.white)
        }

        backgroundView.backgroundColor = backgroundColor(for: state)
        pauseButton.setImage(
            UIImage(systemName: state.isPaused ? "play.fill" : "pause.fill"),
            for: .normal
        )
        advanceControl.title = state.isLastSegment ? "SLIDE TO FINISH" : "SLIDE TO NEXT"
        advanceControl.accentColor = state.isLastSegment ? .systemGreen : accentColor(for: state)
        advanceControl.accessibilityLabel = advanceControl.title

        setControlsEnabled(isConnected)

        if state.isFinished {
            delegate?.mirrorDidClose()
        }
    }

    func showDisconnected() {
        loadViewIfNeeded()
        isConnected = false
        applyConnectionBadge()
        setControlsEnabled(false)
    }

    func showReconnected() {
        loadViewIfNeeded()
        isConnected = true
        applyConnectionBadge()
        setControlsEnabled(true)
        if let lastState {
            // 마지막 수신 시각은 유지 — 재연결 표시가 수신 기록을 위조하면 안 된다.
            updateState(lastState, receivedAt: lastStateReceivedAt ?? Date())
        }
    }

    private func applyConnectionBadge() {
        watchBadge.text = isConnected ? "⌚ LIVE FROM APPLE WATCH" : "⌚ WATCH DISCONNECTED"
        let tint = isConnected ? DesignTokens.Color.accent : DesignTokens.Color.destructive
        watchBadge.textColor = tint
        watchBadgePill.backgroundColor = tint.withAlphaComponent(0.14)
        watchBadgePill.layer.borderColor = tint.withAlphaComponent(0.32).cgColor
    }

    private func setupUI() {
        view.backgroundColor = DesignTokens.Color.background

        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        backgroundView.backgroundColor = DesignTokens.Color.background
        view.addSubview(backgroundView)
        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        watchBadge.font = .systemFont(ofSize: 10, weight: .bold)
        watchBadge.textColor = DesignTokens.Color.accent
        watchBadge.textAlignment = .center
        watchBadge.text = "⌚ LIVE FROM APPLE WATCH"
        watchBadge.adjustsFontSizeToFitWidth = true
        watchBadge.minimumScaleFactor = 0.7
        watchBadge.accessibilityIdentifier = "liveMirror.watchBadge"
        watchBadge.translatesAutoresizingMaskIntoConstraints = false

        watchBadgePill.backgroundColor = DesignTokens.Color.accent.withAlphaComponent(0.14)
        watchBadgePill.layer.cornerRadius = 12
        watchBadgePill.layer.cornerCurve = .continuous
        watchBadgePill.layer.borderWidth = 0.5
        watchBadgePill.layer.borderColor = DesignTokens.Color.accent.withAlphaComponent(0.32).cgColor
        watchBadgePill.clipsToBounds = true
        watchBadgePill.addSubview(watchBadge)
        NSLayoutConstraint.activate([
            watchBadge.topAnchor.constraint(equalTo: watchBadgePill.topAnchor, constant: 4),
            watchBadge.bottomAnchor.constraint(equalTo: watchBadgePill.bottomAnchor, constant: -4),
            watchBadge.leadingAnchor.constraint(equalTo: watchBadgePill.leadingAnchor, constant: 10),
            watchBadge.trailingAnchor.constraint(equalTo: watchBadgePill.trailingAnchor, constant: -10)
        ])

        setupCloseButton()

        gpsLabel.font = .systemFont(ofSize: 10.5, weight: .semibold)
        gpsLabel.textAlignment = .center
        gpsLabel.textColor = DesignTokens.Color.textSecondary

        headerLabel.font = DesignTokens.Font.wide(14, weight: .bold)
        headerLabel.textAlignment = .center
        headerLabel.textColor = DesignTokens.Color.runAccent
        headerLabel.numberOfLines = 1
        headerLabel.accessibilityIdentifier = "liveMirror.headerLabel"
        headerLabel.translatesAutoresizingMaskIntoConstraints = false

        phaseBadgePill.backgroundColor = DesignTokens.Color.runAccent.withAlphaComponent(0.15)
        phaseBadgePill.layer.cornerRadius = 15
        phaseBadgePill.layer.cornerCurve = .continuous
        phaseBadgePill.layer.borderWidth = 0.5
        phaseBadgePill.layer.borderColor = DesignTokens.Color.runAccent.withAlphaComponent(0.35).cgColor
        phaseBadgePill.clipsToBounds = true
        phaseBadgePill.addSubview(headerLabel)
        NSLayoutConstraint.activate([
            headerLabel.topAnchor.constraint(equalTo: phaseBadgePill.topAnchor, constant: 6),
            headerLabel.bottomAnchor.constraint(equalTo: phaseBadgePill.bottomAnchor, constant: -6),
            headerLabel.leadingAnchor.constraint(equalTo: phaseBadgePill.leadingAnchor, constant: 14),
            headerLabel.trailingAnchor.constraint(equalTo: phaseBadgePill.trailingAnchor, constant: -14)
        ])

        let phaseRow = UIStackView(arrangedSubviews: [UIView(), phaseBadgePill, UIView()])
        phaseRow.axis = .horizontal
        phaseRow.alignment = .center
        phaseRow.distribution = .equalCentering

        subHeaderLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        subHeaderLabel.textAlignment = .center
        subHeaderLabel.textColor = DesignTokens.Color.textSecondary
        subHeaderLabel.numberOfLines = 2
        subHeaderLabel.isHidden = true

        segmentMetric.valueLabel.font = DesignTokens.Font.bigNumber(108)
        segmentMetric.captionLabel.font = .systemFont(ofSize: 10, weight: .bold)

        totalMetric.applyInstrumentCardStyle(
            cornerRadius: 14,
            insets: UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
        )
        totalMetric.valueLabel.font = DesignTokens.Font.number(20, weight: .bold)
        totalMetric.captionLabel.font = .systemFont(ofSize: 9.5, weight: .bold)
        totalMetric.widthAnchor.constraint(equalToConstant: 118).isActive = true

        infoPrimaryMetric.applyInstrumentCardStyle(cornerRadius: 18)
        infoSecondaryMetric.applyInstrumentCardStyle(cornerRadius: 18)
        heartMetric.applyInstrumentCardStyle(cornerRadius: 18)
        infoPrimaryMetric.valueLabel.font = DesignTokens.Font.number(26, weight: .bold)
        infoSecondaryMetric.valueLabel.font = DesignTokens.Font.number(26, weight: .bold)
        heartMetric.valueLabel.font = DesignTokens.Font.number(24, weight: .bold)

        let topMeta = UIStackView(arrangedSubviews: [watchBadgePill, gpsLabel])
        topMeta.axis = .vertical
        topMeta.alignment = .center
        topMeta.spacing = 4

        let topRow = UIStackView(arrangedSubviews: [closeButton, topMeta, totalMetric])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 10

        goalTitleLabel.font = .systemFont(ofSize: 10, weight: .bold)
        goalTitleLabel.textColor = DesignTokens.Color.textSecondary
        goalTitleLabel.setTracked("SEGMENT GOAL", kern: 0.7)

        goalValueLabel.font = DesignTokens.Font.number(22, weight: .bold)
        goalValueLabel.textColor = .white

        goalDeltaLabel.font = DesignTokens.Font.number(30, weight: .bold)
        goalDeltaLabel.textAlignment = .right

        let goalTextStack = UIStackView(arrangedSubviews: [goalTitleLabel, goalValueLabel])
        goalTextStack.axis = .vertical
        goalTextStack.spacing = 2

        let goalStack = UIStackView(arrangedSubviews: [goalTextStack, goalDeltaLabel])
        goalStack.axis = .horizontal
        goalStack.alignment = .center
        goalStack.spacing = 12
        goalStack.translatesAutoresizingMaskIntoConstraints = false

        goalCard.backgroundColor = DesignTokens.Color.surface
        goalCard.layer.cornerRadius = 20
        goalCard.layer.cornerCurve = .continuous
        goalCard.layer.borderWidth = 0.5
        goalCard.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        goalCard.clipsToBounds = true
        goalCard.translatesAutoresizingMaskIntoConstraints = false
        goalCard.addSubview(goalStack)
        NSLayoutConstraint.activate([
            goalStack.topAnchor.constraint(equalTo: goalCard.topAnchor, constant: 14),
            goalStack.leadingAnchor.constraint(equalTo: goalCard.leadingAnchor, constant: 16),
            goalStack.trailingAnchor.constraint(equalTo: goalCard.trailingAnchor, constant: -16),
            goalStack.bottomAnchor.constraint(equalTo: goalCard.bottomAnchor, constant: -14)
        ])

        let infoRow = UIStackView(arrangedSubviews: [infoPrimaryMetric, infoSecondaryMetric])
        infoRow.axis = .horizontal
        infoRow.alignment = .fill
        infoRow.distribution = .fillEqually
        infoRow.spacing = 10

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 14
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.addArrangedSubview(topRow)
        contentStack.addArrangedSubview(phaseRow)
        contentStack.addArrangedSubview(subHeaderLabel)
        contentStack.addArrangedSubview(segmentMetric)
        contentStack.addArrangedSubview(goalCard)
        contentStack.addArrangedSubview(infoRow)
        contentStack.addArrangedSubview(heartMetric)
        view.addSubview(contentStack)

        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
        ])
    }

    /// 워치가 끊겨도 화면에 갇히지 않도록, 연결 상태와 무관하게 항상 동작하는 닫기 버튼.
    /// `setControlsEnabled(_:)` 의 대상이 아니라는 점이 핵심이다.
    private func setupCloseButton() {
        let size: CGFloat = 36
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.setImage(UIImage(systemName: "chevron.down"), for: .normal)
        closeButton.tintColor = DesignTokens.Color.textPrimary
        closeButton.backgroundColor = DesignTokens.Color.surfaceElevated
        closeButton.layer.cornerRadius = size / 2
        closeButton.layer.cornerCurve = .continuous
        closeButton.layer.borderWidth = 0.5
        closeButton.layer.borderColor = DesignTokens.Color.borderStrong.cgColor
        closeButton.clipsToBounds = true
        closeButton.widthAnchor.constraint(equalToConstant: size).isActive = true
        closeButton.heightAnchor.constraint(equalToConstant: size).isActive = true
        closeButton.setContentHuggingPriority(.required, for: .horizontal)
        closeButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        closeButton.accessibilityIdentifier = "liveMirror.closeButton"
        closeButton.accessibilityLabel = "CLOSE MIRROR"
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
    }

    private func setupButtons() {
        let buttonSize: CGFloat = 54
        let margin: CGFloat = 24

        advanceControl.translatesAutoresizingMaskIntoConstraints = false
        advanceControl.heightAnchor.constraint(equalToConstant: buttonSize).isActive = true
        advanceControl.addTarget(self, action: #selector(advanceTriggered), for: .primaryActionTriggered)

        for button in [pauseButton, endButton] {
            button.translatesAutoresizingMaskIntoConstraints = false
            button.layer.cornerCurve = .continuous
            button.layer.cornerRadius = 22
            button.clipsToBounds = true
            button.layer.borderWidth = 1
            button.widthAnchor.constraint(equalToConstant: buttonSize).isActive = true
            button.heightAnchor.constraint(equalToConstant: buttonSize).isActive = true
        }

        pauseButton.setImage(UIImage(systemName: "pause.fill"), for: .normal)
        pauseButton.tintColor = .white
        pauseButton.backgroundColor = DesignTokens.Color.surfaceElevated
        pauseButton.layer.borderColor = DesignTokens.Color.borderStrong.cgColor
        pauseButton.accessibilityIdentifier = "liveMirror.pauseButton"
        pauseButton.addTarget(self, action: #selector(pauseTapped), for: .touchUpInside)

        endButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        endButton.tintColor = .systemRed
        endButton.backgroundColor = UIColor.systemRed.withAlphaComponent(0.16)
        endButton.layer.borderColor = UIColor.systemRed.withAlphaComponent(0.35).cgColor
        endButton.accessibilityIdentifier = "liveMirror.endButton"
        endButton.addTarget(self, action: #selector(endTapped), for: .touchUpInside)

        advanceControl.accessibilityIdentifier = "liveMirror.nextButton"

        let controlRow = UIStackView(arrangedSubviews: [pauseButton, advanceControl, endButton])
        controlRow.axis = .horizontal
        controlRow.alignment = .center
        controlRow.spacing = 8
        controlRow.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controlRow)

        NSLayoutConstraint.activate([
            controlRow.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
            controlRow.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
            controlRow.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20)
        ])
    }

    private func setControlsEnabled(_ enabled: Bool) {
        [pauseButton, endButton, advanceControl].forEach {
            $0.isEnabled = enabled
            $0.isUserInteractionEnabled = enabled
        }
        advanceControl.accessibilityTraits = enabled ? [.button] : [.button, .notEnabled]
        let alpha: CGFloat = enabled ? 1 : 0.45
        pauseButton.alpha = alpha
        endButton.alpha = alpha
        advanceControl.alpha = alpha
    }

    @objc private func closeTapped() {
        delegate?.mirrorDidClose()
    }

    @objc private func advanceTriggered() {
        delegate?.mirrorSendCommand(.advance)
    }

    @objc private func pauseTapped() {
        let command: WorkoutCommand = lastState?.isPaused == true ? .resume : .pause
        delegate?.mirrorSendCommand(command)
    }

    @objc private func endTapped() {
        let alert = DarkAlertController(
            title: HyroxSimStrings.Localizable.Alert.EndWatchWorkout.title,
            message: HyroxSimStrings.Localizable.Alert.EndWatchWorkout.message
        )
        alert.addAction(.init(title: HyroxSimStrings.Localizable.Button.cancel, style: .cancel, handler: nil))
        alert.addAction(.init(title: HyroxSimStrings.Localizable.Button.end, style: .destructive, handler: { [weak self] in
            self?.delegate?.mirrorSendCommand(.end)
        }))
        present(alert, animated: true)
    }

    private func accentColor(for state: LiveWorkoutState) -> UIColor {
        switch state.accentKindRaw {
        case "run": return DesignTokens.Color.runAccent
        case "roxZone": return DesignTokens.Color.roxZoneAccent
        default: return DesignTokens.Color.stationAccent
        }
    }

    private func backgroundColor(for state: LiveWorkoutState) -> UIColor {
        DesignTokens.Color.background
    }

    private func gpsText(for state: LiveWorkoutState) -> String {
        if !state.gpsActive { return "GPS OFF" }
        return state.gpsStrong ? "GPS STRONG" : "GPS SEARCHING"
    }

    private func gpsColor(for state: LiveWorkoutState) -> UIColor {
        if !state.gpsActive { return UIColor.white.withAlphaComponent(0.22) }
        return state.gpsStrong ? .systemGreen : .systemOrange
    }

    private func colorFor(zone: HeartRateZone) -> UIColor {
        switch zone {
        case .z1: return .lightGray
        case .z2: return .systemBlue
        case .z3: return .systemGreen
        case .z4: return .systemOrange
        case .z5: return .systemRed
        }
    }
}
