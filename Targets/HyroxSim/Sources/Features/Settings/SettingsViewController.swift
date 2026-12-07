//
//  SettingsViewController.swift
//  HyroxSim
//
//  Created by bbdyno on 4/21/26.
//

import UIKit

@MainActor
protocol SettingsViewControllerDelegate: AnyObject {
    func settingsDidTapGarminPairing()
    func settingsDidTapOpenSource()
    /// 구독 행 — 무료면 페이월, 구독 중이면 구독 관리.
    func settingsDidTapSubscription()
    func settingsDidTapRestorePurchases()
    /// 기록을 파일로 내보낸다. `source` 는 공유 시트가 붙을 자리.
    func settingsDidTapExportBackup(from source: UIView)
    func settingsDidTapImportBackup()
}

/// Settings tab root. Two sections:
///   - DEVICE: Garmin pairing entry + 기기 해제
///   - ABOUT: GitHub repo link, open-source licenses, app version
final class SettingsViewController: UIViewController {

    weak var delegate: SettingsViewControllerDelegate?
    /// 구독 상태를 보여 줄 저장소. 없으면 구독 섹션을 그리지 않는다.
    var subscription: SubscriptionStore?
    private var subscriptionStatusLabel: UILabel?
    private var backupExportRow: UIView?

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let hMargin: CGFloat = 20

    private var garminStatusLabel: UILabel?
    private var garminDisconnectRow: UIView?
    private var themeButtons: [(theme: AppTheme, button: UIButton, checkIcon: UIImageView, titleLabel: UILabel)] = []
    private var iconPreviewTiles: [(id: String, title: String, subtitle: String, imageView: UIImageView, container: UIView, badgeLabel: UILabel)] = []
    private let iconPreviewCaptionLabel = UILabel()
    private var selectedIconPreviewId = "volt"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = DesignTokens.Color.background
        title = HyroxSimStrings.Localizable.Settings.title
        applyDarkNavBarAppearance()
        navigationItem.largeTitleDisplayMode = .always
        setupLayout()
        buildContent()
        observeGarminConnection()
        refreshGarminStatus()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshGarminStatus()
        refreshThemeUI()
    }

    /// 상태가 바뀔 때마다 화면을 갱신한다. 예전에는 화면에 들어올 때 한 번만
    /// 읽어서, 워치가 꺼지거나 블루투스가 끊겨도 "Connected" 로 남아 있었다.
    private func observeGarminConnection() {
        GarminBridge.shared.onConnectionStateChanged = { [weak self] _ in
            Task { @MainActor in self?.refreshGarminStatus() }
        }
    }

    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 12
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 12),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -40)
        ])
    }

    private func buildSubscriptionSection() {
        guard let subscription else { return }
        contentStack.addArrangedSubview(makeSectionHeader(HyroxSimStrings.Localizable.Settings.Section.subscription))
        let row = makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.subscription,
            subtitle: " ",
            icon: "star.square",
            action: #selector(subscriptionTapped)
        )
        row.accessibilityIdentifier = "settings.subscription"
        subscriptionStatusLabel = row.viewWithTag(Tags.garminSubtitle) as? UILabel
        subscriptionStatusLabel?.accessibilityIdentifier = "settings.subscription.status"
        contentStack.addArrangedSubview(row)
        // 유료 앱 구매자는 복원할 것이 없다.
        if subscription.tier != .legacyBuyer {
            contentStack.addArrangedSubview(makeActionRow(
                title: HyroxSimStrings.Localizable.Settings.Row.Subscription.restore,
                subtitle: nil,
                icon: "arrow.clockwise",
                action: #selector(restoreTapped)
            ))
        }
        refreshSubscriptionStatus()
        NotificationCenter.default.addObserver(
            self, selector: #selector(refreshSubscriptionStatus),
            name: SubscriptionStore.didChangeNotification, object: subscription
        )
    }

    @objc private func refreshSubscriptionStatus() {
        guard let subscription else { return }
        let strings = HyroxSimStrings.Localizable.Settings.Row.Subscription.self
        switch subscription.tier {
        case .free: subscriptionStatusLabel?.text = strings.free
        case .subscriber: subscriptionStatusLabel?.text = strings.subscriber
        case .legacyBuyer: subscriptionStatusLabel?.text = strings.legacy
        }
    }

    @objc private func subscriptionTapped() { delegate?.settingsDidTapSubscription() }
    @objc private func restoreTapped() { delegate?.settingsDidTapRestorePurchases() }

    private func buildContent() {
        buildSubscriptionSection()
        contentStack.addArrangedSubview(makeSectionHeader(HyroxSimStrings.Localizable.Settings.Section.device))
        let garminRow = makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.garmin,
            subtitle: HyroxSimStrings.Localizable.Settings.Row.Garmin.Subtitle.notPaired,
            icon: "applewatch.radiowaves.left.and.right",
            action: #selector(garminTapped),
            tintColor: DesignTokens.Color.runAccent
        )
        if let subtitleLabel = garminRow.viewWithTag(Tags.garminSubtitle) as? UILabel {
            garminStatusLabel = subtitleLabel
        }
        contentStack.addArrangedSubview(garminRow)

        let disconnectRow = makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.Garmin.disconnect,
            subtitle: HyroxSimStrings.Localizable.Settings.Row.Garmin.disconnectSubtitle,
            icon: "minus.circle",
            action: #selector(garminDisconnectTapped),
            tintColor: DesignTokens.Color.destructive
        )
        garminDisconnectRow = disconnectRow
        contentStack.addArrangedSubview(disconnectRow)

        contentStack.addArrangedSubview(makeSectionHeader(HyroxSimStrings.Localizable.Settings.Section.workout))
        contentStack.addArrangedSubview(makeVoiceGuideRow())

        contentStack.addArrangedSubview(makeSectionHeader("THEME & ICON · 테마 & 앱 아이콘"))
        contentStack.addArrangedSubview(makeThemeAndIconCard())

        contentStack.addArrangedSubview(makeSectionHeader(HyroxSimStrings.Localizable.Settings.Section.backup))
        let exportRow = makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.Backup.export,
            subtitle: HyroxSimStrings.Localizable.Settings.Row.Backup.exportSubtitle,
            icon: "square.and.arrow.up",
            action: #selector(exportBackupTapped),
            tintColor: DesignTokens.Color.success
        )
        exportRow.accessibilityIdentifier = "settings.backup.export"
        backupExportRow = exportRow
        contentStack.addArrangedSubview(exportRow)
        let importRow = makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.Backup.import,
            subtitle: HyroxSimStrings.Localizable.Settings.Row.Backup.importSubtitle,
            icon: "square.and.arrow.down",
            action: #selector(importBackupTapped),
            tintColor: DesignTokens.Color.success
        )
        importRow.accessibilityIdentifier = "settings.backup.import"
        contentStack.addArrangedSubview(importRow)

        let indigoViolet = UIColor(red: 0.65, green: 0.55, blue: 0.98, alpha: 1)
        contentStack.addArrangedSubview(makeSectionHeader(HyroxSimStrings.Localizable.Settings.Section.about))
        contentStack.addArrangedSubview(makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.github,
            subtitle: HyroxSimStrings.Localizable.Settings.Row.Github.subtitle,
            icon: "chevron.left.forwardslash.chevron.right",
            action: #selector(githubTapped),
            tintColor: indigoViolet
        ))
        contentStack.addArrangedSubview(makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.fitboost,
            subtitle: HyroxSimStrings.Localizable.Settings.Row.Fitboost.subtitle,
            icon: "dumbbell",
            action: #selector(fitBoostTapped),
            tintColor: DesignTokens.Color.roxZoneAccent
        ))
        contentStack.addArrangedSubview(makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.opensource,
            subtitle: nil,
            icon: "doc.text",
            action: #selector(openSourceTapped),
            tintColor: DesignTokens.Color.runAccent
        ))
        contentStack.addArrangedSubview(makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.version,
            subtitle: Self.appVersionString,
            icon: "info.circle",
            action: nil,
            tintColor: DesignTokens.Color.textSecondary
        ))

        contentStack.addArrangedSubview(makeFooterNotice(
            HyroxSimStrings.Localizable.Settings.Footer.unofficial
        ))
    }

    // MARK: - Status refresh

    /// 실제 연결 상태를 표시한다.
    ///
    /// `isPaired`(= 기기를 고른 적이 있다)와 `connectionState`(= 지금 통신
    /// 가능하다)는 다르다. 예전에는 전자만 보고 "Connected" 를 띄워서,
    /// 블루투스를 꺼도 연결된 것처럼 보였다.
    private func refreshGarminStatus() {
        let state = GarminBridge.shared.connectionState
        let stateText: String
        switch state {
        case .notPaired:
            stateText = HyroxSimStrings.Localizable.Settings.Row.Garmin.Subtitle.notPaired
        case .bluetoothOff:
            stateText = HyroxSimStrings.Localizable.Settings.Row.Garmin.Subtitle.bluetoothOff
        case .notFound:
            stateText = HyroxSimStrings.Localizable.Settings.Row.Garmin.Subtitle.notFound
        case .disconnected:
            stateText = HyroxSimStrings.Localizable.Settings.Row.Garmin.Subtitle.disconnected
        case .connected:
            stateText = HyroxSimStrings.Localizable.Settings.Row.Garmin.Subtitle.connected
        }

        if let name = GarminBridge.shared.lastKnownDeviceName, state.hasSelectedDevice {
            garminStatusLabel?.text = HyroxSimStrings.Localizable.Settings.Row.Garmin.Subtitle
                .deviceFormat(stateText, name)
        } else {
            garminStatusLabel?.text = stateText
        }
        garminStatusLabel?.textColor = state.isConnected
            ? DesignTokens.Color.success
            : DesignTokens.Color.textSecondary

        // 고른 기기가 없으면 해제할 것도 없다.
        garminDisconnectRow?.isHidden = !state.hasSelectedDevice
    }

    // MARK: - Actions

    @objc private func garminTapped() { delegate?.settingsDidTapGarminPairing() }
    @objc private func githubTapped() {
        guard let url = URL(string: "https://github.com/bbdyno/HyroxSim-iOS") else { return }
        UIApplication.shared.open(url)
    }
    // MARK: - 음성 안내

    private let voiceSwitch = UISwitch()

    private func makeVoiceGuideRow() -> UIView {
        voiceSwitch.onTintColor = DesignTokens.Color.accent
        voiceSwitch.isOn = VoiceGuide.isEnabled && PremiumAccess.gate().allows(.voiceGuide)
        voiceSwitch.accessibilityIdentifier = "settings.voiceGuide"
        voiceSwitch.addTarget(self, action: #selector(voiceSwitchChanged), for: .valueChanged)
        voiceSwitch.setContentHuggingPriority(.required, for: .horizontal)
        voiceSwitch.setContentCompressionResistancePriority(.required, for: .horizontal)

        return makeActionRow(
            title: HyroxSimStrings.Localizable.Settings.Row.voiceGuide,
            subtitle: HyroxSimStrings.Localizable.Settings.Row.VoiceGuide.subtitle,
            icon: "speaker.wave.2",
            action: nil,
            tintColor: DesignTokens.Color.roxZoneAccent,
            trailingAccessory: voiceSwitch
        )
    }

    @objc private func voiceSwitchChanged() {
        if voiceSwitch.isOn, !PremiumAccess.require(.voiceGuide) {
            voiceSwitch.setOn(false, animated: true)
            return
        }
        VoiceGuide.isEnabled = voiceSwitch.isOn
    }

    @objc private func exportBackupTapped() { delegate?.settingsDidTapExportBackup(from: backupExportRow ?? view) }
    @objc private func importBackupTapped() { delegate?.settingsDidTapImportBackup() }
    @objc private func fitBoostTapped() { UIApplication.shared.open(LevelViewController.Links.fitBoost) }
    @objc private func openSourceTapped() { delegate?.settingsDidTapOpenSource() }

    @objc private func garminDisconnectTapped() {
        let name = GarminBridge.shared.lastKnownDeviceName
            ?? HyroxSimStrings.Localizable.Settings.Row.garmin
        let alert = DarkAlertController(
            title: HyroxSimStrings.Localizable.Alert.GarminDisconnect.title,
            message: HyroxSimStrings.Localizable.Alert.GarminDisconnect.message(name)
        )
        alert.addAction(.init(
            title: HyroxSimStrings.Localizable.Button.cancel,
            style: .cancel,
            handler: nil
        ))
        alert.addAction(.init(
            title: HyroxSimStrings.Localizable.Button.disconnect,
            style: .destructive
        ) { [weak self] in
            GarminBridge.shared.disconnectDevice()
            self?.refreshGarminStatus()
        })
        present(alert, animated: true)
    }

    // MARK: - Row builders

    private enum Tags {
        static let garminSubtitle = 901
    }

    private func makeSectionHeader(_ title: String) -> UIView {
        let container = UIView()
        let label = UILabel()
        label.font = DesignTokens.Font.wide(10.5, weight: .heavy)
        label.textColor = DesignTokens.Color.textSecondary
        label.setTracked(title.uppercased(), kern: 1.3)
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 14),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: hMargin),
            label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -hMargin),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -2)
        ])
        return container
    }

    private func makeActionRow(
        title: String,
        subtitle: String?,
        icon: String,
        action: Selector?,
        tintColor: UIColor = DesignTokens.Color.accent,
        trailingAccessory: UIView? = nil
    ) -> UIView {
        let container = UIView()

        let card = UIView()
        card.backgroundColor = UIColor(red: 0.075, green: 0.086, blue: 0.125, alpha: 1) // #131620
        card.layer.cornerRadius = 20
        card.layer.cornerCurve = .continuous
        card.layer.borderWidth = 0.5
        card.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        card.clipsToBounds = true
        card.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(card)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: container.topAnchor),
            card.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: hMargin),
            card.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -hMargin),
            card.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        let iconPod = UIView()
        iconPod.backgroundColor = tintColor.withAlphaComponent(0.14)
        iconPod.layer.cornerRadius = 10
        iconPod.layer.cornerCurve = .continuous
        iconPod.clipsToBounds = true
        iconPod.translatesAutoresizingMaskIntoConstraints = false

        let iconView = UIImageView(image: UIImage(
            systemName: icon,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        ))
        iconView.tintColor = tintColor
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconPod.addSubview(iconView)

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textColor = .white

        let subtitleLabel = UILabel()
        subtitleLabel.text = subtitle
        subtitleLabel.font = .systemFont(ofSize: 12)
        subtitleLabel.textColor = DesignTokens.Color.textSecondary
        subtitleLabel.isHidden = subtitle == nil
        subtitleLabel.tag = Tags.garminSubtitle

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        chevron.tintColor = DesignTokens.Color.textTertiary
        chevron.contentMode = .scaleAspectFit
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        chevron.isHidden = action == nil || trailingAccessory != nil

        var arranged: [UIView] = [iconPod, textStack]
        if let trailingAccessory {
            arranged.append(trailingAccessory)
        } else {
            arranged.append(chevron)
        }

        let row = UIStackView(arrangedSubviews: arranged)
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 14
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = .init(top: 14, leading: 14, bottom: 14, trailing: 14)
        row.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: card.topAnchor),
            row.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            iconPod.widthAnchor.constraint(equalToConstant: 36),
            iconPod.heightAnchor.constraint(equalToConstant: 36),
            iconView.centerXAnchor.constraint(equalTo: iconPod.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconPod.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18)
        ])

        if let action {
            let tap = UITapGestureRecognizer(target: self, action: action)
            card.addGestureRecognizer(tap)
            card.isUserInteractionEnabled = true
        }
        return container
    }

    /// 비공식 앱 고지. HYROX 상표는 권리자의 것이므로 공식 앱으로 오인되지 않게 명시한다.
    private func makeFooterNotice(_ text: String) -> UIView {
        let container = UIView()
        let label = UILabel()
        label.text = text
        label.numberOfLines = 0
        label.font = .systemFont(ofSize: 11, weight: .regular)
        label.textColor = DesignTokens.Color.textSecondary
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: hMargin),
            label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -hMargin),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        return container
    }

    private static var appVersionString: String {
        let version = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "—"
        let build = (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "—"
        return "\(version) (\(build))"
    }

    // MARK: - Theme & App Icon Card

    private func makeThemeAndIconCard() -> UIView {
        let container = UIView()

        let card = UIView()
        card.backgroundColor = DesignTokens.Color.surface
        card.layer.cornerRadius = 20
        card.layer.cornerCurve = .continuous
        card.layer.borderWidth = 0.5
        card.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        card.clipsToBounds = true
        card.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(card)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: container.topAnchor),
            card.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: hMargin),
            card.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -hMargin),
            card.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        let themeTitle = UILabel()
        themeTitle.text = "프로 포인트 컬러 테마"
        themeTitle.font = .systemFont(ofSize: 13, weight: .bold)
        themeTitle.textColor = .white

        let themeGrid = makeThemeChipsGrid()

        let divider = UIView()
        divider.backgroundColor = DesignTokens.Color.borderSubtle
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.heightAnchor.constraint(equalToConstant: 0.5).isActive = true

        let iconTitle = UILabel()
        iconTitle.text = "앱 아이콘 컨셉 프리뷰"
        iconTitle.font = .systemFont(ofSize: 13, weight: .bold)
        iconTitle.textColor = .white

        let iconRow = makeIconPreviewRow()

        iconPreviewCaptionLabel.font = .systemFont(ofSize: 11, weight: .medium)
        iconPreviewCaptionLabel.textColor = DesignTokens.Color.textSecondary
        iconPreviewCaptionLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [
            themeTitle,
            themeGrid,
            divider,
            iconTitle,
            iconRow,
            iconPreviewCaptionLabel
        ])
        stack.axis = .vertical
        stack.spacing = 12
        stack.setCustomSpacing(14, after: themeGrid)
        stack.setCustomSpacing(14, after: divider)
        stack.setCustomSpacing(8, after: iconRow)
        stack.isLayoutMarginsRelativeArrangement = true
        stack.directionalLayoutMargins = .init(top: 16, leading: 16, bottom: 16, trailing: 16)
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor)
        ])

        refreshThemeUI()
        refreshIconPreviewUI()
        return container
    }

    private func makeThemeChipsGrid() -> UIView {
        themeButtons.removeAll()
        let themes = AppTheme.allCases
        let topRow = UIStackView()
        topRow.axis = .horizontal
        topRow.spacing = 8
        topRow.distribution = .fillEqually

        let bottomRow = UIStackView()
        bottomRow.axis = .horizontal
        bottomRow.spacing = 8
        bottomRow.distribution = .fillEqually

        for (index, theme) in themes.enumerated() {
            let chip = makeThemeChip(for: theme, tag: index)
            if index < 2 {
                topRow.addArrangedSubview(chip)
            } else {
                bottomRow.addArrangedSubview(chip)
            }
        }

        let grid = UIStackView(arrangedSubviews: [topRow, bottomRow])
        grid.axis = .vertical
        grid.spacing = 8
        return grid
    }

    private func makeThemeChip(for theme: AppTheme, tag: Int) -> UIButton {
        let button = UIButton(type: .custom)
        button.tag = tag
        button.accessibilityIdentifier = "settings.theme.\(theme.rawValue)"
        button.backgroundColor = DesignTokens.Color.surfaceElevated
        button.layer.cornerRadius = 14
        button.layer.cornerCurve = .continuous
        button.layer.borderWidth = 1
        button.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        button.addTarget(self, action: #selector(themeChipTapped(_:)), for: .touchUpInside)

        let swatch = UIView()
        swatch.backgroundColor = theme.accentColor
        swatch.layer.cornerRadius = 7
        swatch.isUserInteractionEnabled = false
        swatch.translatesAutoresizingMaskIntoConstraints = false

        let nameLabel = UILabel()
        nameLabel.text = theme.displayName
        nameLabel.font = .systemFont(ofSize: 11, weight: .bold)
        nameLabel.textColor = .white
        nameLabel.adjustsFontSizeToFitWidth = true
        nameLabel.minimumScaleFactor = 0.8
        nameLabel.isUserInteractionEnabled = false

        let subLabel = UILabel()
        subLabel.text = theme.localizedSubtitle
        subLabel.font = .systemFont(ofSize: 10, weight: .medium)
        subLabel.textColor = DesignTokens.Color.textSecondary
        subLabel.isUserInteractionEnabled = false

        let labelStack = UIStackView(arrangedSubviews: [nameLabel, subLabel])
        labelStack.axis = .vertical
        labelStack.spacing = 1
        labelStack.isUserInteractionEnabled = false

        let check = UIImageView(image: UIImage(
            systemName: "checkmark.circle.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        ))
        check.tintColor = theme.accentColor
        check.contentMode = .scaleAspectFit
        check.isUserInteractionEnabled = false
        check.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [swatch, labelStack, check])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8
        row.isUserInteractionEnabled = false
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = .init(top: 10, leading: 10, bottom: 10, trailing: 10)
        row.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(row)
        NSLayoutConstraint.activate([
            swatch.widthAnchor.constraint(equalToConstant: 14),
            swatch.heightAnchor.constraint(equalToConstant: 14),
            row.topAnchor.constraint(equalTo: button.topAnchor),
            row.leadingAnchor.constraint(equalTo: button.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: button.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: button.bottomAnchor)
        ])

        themeButtons.append((theme: theme, button: button, checkIcon: check, titleLabel: nameLabel))
        return button
    }

    private func makeIconPreviewRow() -> UIView {
        iconPreviewTiles.removeAll()
        let specs: [(id: String, title: String, subtitle: String, imageName: String, badge: String)] = [
            ("volt", "APEX VOLT", "기본 적용 · 볼트 골드", "IconPreviewVolt", "ACTIVE"),
            ("cyan", "KINTEX CYAN", "아레나 시안 에디션", "IconPreviewCyan", "CONCEPT"),
            ("titanium", "STEALTH", "스텔스 티타늄", "IconPreviewTitanium", "CONCEPT")
        ]

        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 10
        row.distribution = .fillEqually

        for (index, spec) in specs.enumerated() {
            let tile = UIView()
            tile.backgroundColor = DesignTokens.Color.surfaceDeep
            tile.layer.cornerRadius = 14
            tile.layer.cornerCurve = .continuous
            tile.layer.borderWidth = 1
            tile.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
            tile.tag = index
            tile.isUserInteractionEnabled = true
            tile.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(iconPreviewTapped(_:))))

            let imageView = UIImageView(image: UIImage(named: spec.imageName))
            imageView.contentMode = .scaleAspectFill
            imageView.layer.cornerRadius = 13
            imageView.layer.cornerCurve = .continuous
            imageView.layer.borderWidth = 0.5
            imageView.layer.borderColor = DesignTokens.Color.borderStrong.cgColor
            imageView.clipsToBounds = true
            imageView.translatesAutoresizingMaskIntoConstraints = false

            let titleLabel = UILabel()
            titleLabel.text = spec.title
            titleLabel.font = .systemFont(ofSize: 10, weight: .bold)
            titleLabel.textColor = .white
            titleLabel.textAlignment = .center
            titleLabel.adjustsFontSizeToFitWidth = true
            titleLabel.minimumScaleFactor = 0.8

            let badgeLabel = UILabel()
            badgeLabel.text = spec.badge
            badgeLabel.font = DesignTokens.Font.wide(8.5, weight: .heavy)
            badgeLabel.textAlignment = .center

            let stack = UIStackView(arrangedSubviews: [imageView, titleLabel, badgeLabel])
            stack.axis = .vertical
            stack.alignment = .center
            stack.spacing = 6
            stack.isLayoutMarginsRelativeArrangement = true
            stack.directionalLayoutMargins = .init(top: 10, leading: 6, bottom: 10, trailing: 6)
            stack.translatesAutoresizingMaskIntoConstraints = false
            tile.addSubview(stack)
            NSLayoutConstraint.activate([
                imageView.widthAnchor.constraint(equalToConstant: 54),
                imageView.heightAnchor.constraint(equalToConstant: 54),
                stack.topAnchor.constraint(equalTo: tile.topAnchor),
                stack.leadingAnchor.constraint(equalTo: tile.leadingAnchor),
                stack.trailingAnchor.constraint(equalTo: tile.trailingAnchor),
                stack.bottomAnchor.constraint(equalTo: tile.bottomAnchor)
            ])

            row.addArrangedSubview(tile)
            iconPreviewTiles.append((
                id: spec.id,
                title: spec.title,
                subtitle: spec.subtitle,
                imageView: imageView,
                container: tile,
                badgeLabel: badgeLabel
            ))
        }
        return row
    }

    @objc private func themeChipTapped(_ sender: UIButton) {
        let themes = AppTheme.allCases
        guard sender.tag >= 0, sender.tag < themes.count else { return }
        AppThemeManager.shared.current = themes[sender.tag]
        refreshThemeUI()
        refreshIconPreviewUI()
    }

    @objc private func iconPreviewTapped(_ gesture: UITapGestureRecognizer) {
        guard let index = gesture.view?.tag, index >= 0, index < iconPreviewTiles.count else { return }
        selectedIconPreviewId = iconPreviewTiles[index].id
        refreshIconPreviewUI()
    }

    private func refreshThemeUI() {
        let current = AppThemeManager.shared.current
        for item in themeButtons {
            let isSelected = item.theme == current
            item.button.backgroundColor = isSelected
                ? item.theme.accentGlowColor
                : DesignTokens.Color.surfaceElevated
            item.button.layer.borderColor = (isSelected
                ? item.theme.accentColor.withAlphaComponent(0.75)
                : DesignTokens.Color.borderSubtle).cgColor
            item.checkIcon.isHidden = !isSelected
            item.titleLabel.textColor = isSelected ? item.theme.accentColor : .white
        }
        voiceSwitch.onTintColor = current.accentColor
        tabBarController?.tabBar.tintColor = current.accentColor
        navigationController?.navigationBar.tintColor = current.accentColor
        view.window?.tintColor = current.accentColor
        applyDarkNavBarAppearance()
    }

    private func refreshIconPreviewUI() {
        let accent = DesignTokens.Color.accent
        for item in iconPreviewTiles {
            let isSelected = item.id == selectedIconPreviewId
            item.container.layer.borderColor = (isSelected
                ? accent.withAlphaComponent(0.75)
                : DesignTokens.Color.borderSubtle).cgColor
            item.container.backgroundColor = isSelected
                ? DesignTokens.Color.surfaceElevated
                : DesignTokens.Color.surfaceDeep
            item.badgeLabel.textColor = item.id == "volt"
                ? accent
                : (isSelected ? .white : DesignTokens.Color.textTertiary)
        }

        if let active = iconPreviewTiles.first(where: { $0.id == selectedIconPreviewId }) {
            if active.id == "volt" {
                iconPreviewCaptionLabel.text = "현재 적용된 앱 아이콘: \(active.title) (\(active.subtitle))"
            } else {
                iconPreviewCaptionLabel.text = "미리보기: \(active.title) · \(active.subtitle) (홈 화면 기본 아이콘은 APEX VOLT 적용)"
            }
        }
    }
}
