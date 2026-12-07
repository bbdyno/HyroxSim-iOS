//
//  HistoryViewController.swift
//  HyroxSim
//
//  Created by bbdyno on 4/7/26.
//

import UIKit
import HyroxCore

@MainActor
protocol HistoryViewControllerDelegate: AnyObject {
    func historyDidSelect(_ workout: CompletedWorkout)
    /// 무료 한도 밖의 기록을 보려고 했다.
    func historyDidTapLockedRows()
}

final class HistoryViewController: UIViewController {

    weak var delegate: HistoryViewControllerDelegate?
    /// 무료 한도 판단. 기록은 계속 저장되고, 한도 밖은 잠긴 행 하나로 묶어 보여 준다.
    var gateProvider: () -> FeatureGate = { FeatureGate(tier: .subscriber) }

    private var visibleCount: Int { gateProvider().visibleHistoryCount(total: viewModel.workouts.count) }
    private var lockedCount: Int { viewModel.workouts.count - visibleCount }
    private let viewModel: HistoryViewModel
    private var tableView: UITableView!
    private let emptyLabel = UILabel()

    init(viewModel: HistoryViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = HyroxSimStrings.Localizable.Nav.history
        view.backgroundColor = DesignTokens.Color.background
        applyDarkNavBarAppearance()
        setupTableView()
        setupEmptyLabel()

        // 워치·가민에서 기록이 도착하거나 삭제가 전파되면 화면이 바로 따라간다.
        viewModel.onWorkoutsChanged = { [weak self] in
            self?.reloadFromViewModel()
        }
        viewModel.startObserving()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.load()
        tableView.reloadData()
        updateEmptyState()
    }

    private func setupTableView() {
        tableView = UITableView(frame: .zero, style: .plain)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = DesignTokens.Color.background
        tableView.separatorStyle = .none
        tableView.contentInset = UIEdgeInsets(top: 8, left: 0, bottom: 24, right: 0)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(HistoryCardCell.self, forCellReuseIdentifier: HistoryCardCell.reuseId)
        tableView.register(HistoryLockedCell.self, forCellReuseIdentifier: HistoryLockedCell.reuseId)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 98
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func setupEmptyLabel() {
        emptyLabel.text = HyroxSimStrings.Localizable.History.empty
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.font = .systemFont(ofSize: 15, weight: .medium)
        emptyLabel.textColor = DesignTokens.Color.textTertiary
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    private func updateEmptyState() {
        emptyLabel.isHidden = !viewModel.workouts.isEmpty
        tableView.isHidden = viewModel.workouts.isEmpty
    }

    private func reloadFromViewModel() {
        tableView.reloadData()
        updateEmptyState()
    }

    private func presentDeleteFailure() {
        let alert = DarkAlertController(
            title: HyroxSimStrings.Localizable.Alert.DeleteWorkoutFailed.title,
            message: HyroxSimStrings.Localizable.Alert.DeleteWorkoutFailed.message
        )
        alert.addAction(.init(title: HyroxSimStrings.Localizable.Button.ok, style: .normal, handler: nil))
        present(alert, animated: true)
    }
}

// MARK: - DataSource

extension HistoryViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        visibleCount + (lockedCount > 0 ? 1 : 0)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.row >= visibleCount {
            let cell = tableView.dequeueReusableCell(withIdentifier: HistoryLockedCell.reuseId, for: indexPath) as! HistoryLockedCell
            cell.configure(lockedCount: lockedCount)
            return cell
        }
        let cell = tableView.dequeueReusableCell(withIdentifier: HistoryCardCell.reuseId, for: indexPath) as! HistoryCardCell
        cell.configure(with: viewModel.workouts[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard indexPath.row < visibleCount else { return nil }
        let delete = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, done in
            guard let self else { return }
            do {
                try self.viewModel.delete(at: indexPath.row)
                // 한도 밖 기록이 하나 올라오고 잠긴 행의 개수가 바뀌므로 통째로 다시 그린다.
                tableView.reloadData()
                self.updateEmptyState()
                done(true)
            } catch {
                // 저장에 실패했으면 행을 지우면 안 된다. 스와이프를 되돌리고
                // 사용자에게 알린다 — 예전에는 `try?` 라 행만 사라졌다가
                // 다음에 화면에 들어오면 되살아났다.
                done(false)
                self.reloadFromViewModel()
                self.presentDeleteFailure()
            }
        }
        delete.image = UIImage(systemName: "trash.fill")
        delete.backgroundColor = .systemRed
        return UISwipeActionsConfiguration(actions: [delete])
    }
}

// MARK: - Delegate

extension HistoryViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.row < visibleCount else {
            delegate?.historyDidTapLockedRows()
            return
        }
        delegate?.historyDidSelect(viewModel.workouts[indexPath.row])
    }
}

// MARK: - Locked rows

private final class HistoryLockedCell: UITableViewCell {

    static let reuseId = "HistoryLockedCell"

    private let titleLabel = UILabel()
    private let detailLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        accessibilityIdentifier = "history.locked"

        let box = UIView()
        box.backgroundColor = UIColor(red: 0.075, green: 0.086, blue: 0.125, alpha: 1) // #131620
        box.layer.cornerRadius = 18
        box.layer.cornerCurve = .continuous
        box.layer.borderWidth = 0.5
        box.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        box.clipsToBounds = true
        box.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(box)

        let iconPod = UIView()
        iconPod.backgroundColor = DesignTokens.Color.accent.withAlphaComponent(0.14)
        iconPod.layer.cornerRadius = 10
        iconPod.layer.cornerCurve = .continuous
        iconPod.clipsToBounds = true
        iconPod.translatesAutoresizingMaskIntoConstraints = false

        let lockIcon = UIImageView(image: UIImage(
            systemName: "lock.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
        ))
        lockIcon.tintColor = DesignTokens.Color.accent
        lockIcon.contentMode = .scaleAspectFit
        lockIcon.translatesAutoresizingMaskIntoConstraints = false
        iconPod.addSubview(lockIcon)

        titleLabel.font = DesignTokens.Font.wide(13.5, weight: .heavy)
        titleLabel.textColor = DesignTokens.Color.accent
        titleLabel.numberOfLines = 0
        detailLabel.font = .systemFont(ofSize: 12.5, weight: .medium)
        detailLabel.textColor = DesignTokens.Color.textSecondary
        detailLabel.numberOfLines = 0

        let textStack = UIStackView(arrangedSubviews: [titleLabel, detailLabel])
        textStack.axis = .vertical
        textStack.spacing = 4

        let row = UIStackView(arrangedSubviews: [iconPod, textStack])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(row)
        NSLayoutConstraint.activate([
            box.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            box.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            box.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            box.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),

            iconPod.widthAnchor.constraint(equalToConstant: 36),
            iconPod.heightAnchor.constraint(equalToConstant: 36),
            lockIcon.centerXAnchor.constraint(equalTo: iconPod.centerXAnchor),
            lockIcon.centerYAnchor.constraint(equalTo: iconPod.centerYAnchor),
            lockIcon.widthAnchor.constraint(equalToConstant: 16),
            lockIcon.heightAnchor.constraint(equalToConstant: 16),

            row.topAnchor.constraint(equalTo: box.topAnchor, constant: 14),
            row.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16),
            row.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -14)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func configure(lockedCount: Int) {
        titleLabel.text = HyroxSimStrings.Localizable.History.Locked.titleFormat(lockedCount)
        detailLabel.text = HyroxSimStrings.Localizable.History.Locked.detail
    }
}

// MARK: - Custom Cell

private final class HistoryCardCell: UITableViewCell {

    static let reuseId = "HistoryCardCell"

    private let cardView = UIView()
    private let divisionLabel = UILabel()
    private let courseBadge = TacticalPillBadge()
    private let timeLabel = UILabel()
    private let dateLabel = UILabel()
    private let stationsLabel = UILabel()
    private let stripView = SegmentStripView(cellHeight: 5)
    private let chevron = UIImageView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        cardView.backgroundColor = UIColor(red: 0.075, green: 0.086, blue: 0.125, alpha: 1) // #131620
        cardView.layer.cornerRadius = 18
        cardView.layer.cornerCurve = .continuous
        cardView.layer.borderWidth = 0.5
        cardView.layer.borderColor = DesignTokens.Color.borderSubtle.cgColor
        cardView.clipsToBounds = true
        cardView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(cardView)
        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6)
        ])

        divisionLabel.font = .systemFont(ofSize: 15, weight: .bold)
        divisionLabel.textColor = .white
        divisionLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        timeLabel.font = DesignTokens.Font.number(24, weight: .black)
        timeLabel.textColor = DesignTokens.Color.accent

        dateLabel.font = .systemFont(ofSize: 12, weight: .medium)
        dateLabel.textColor = DesignTokens.Color.textTertiary

        stationsLabel.font = .systemFont(ofSize: 12, weight: .medium)
        stationsLabel.textColor = DesignTokens.Color.textSecondary

        chevron.image = UIImage(systemName: "chevron.right")
        chevron.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        chevron.tintColor = DesignTokens.Color.textTertiary
        chevron.setContentHuggingPriority(.required, for: .horizontal)

        let headerRow = UIStackView(arrangedSubviews: [divisionLabel, courseBadge, UIView()])
        headerRow.axis = .horizontal
        headerRow.alignment = .center
        headerRow.spacing = 8

        let metaRow = UIStackView(arrangedSubviews: [stationsLabel, UIView(), dateLabel])
        metaRow.axis = .horizontal
        metaRow.alignment = .center
        metaRow.spacing = 8

        let textStack = UIStackView(arrangedSubviews: [headerRow, timeLabel, metaRow])
        textStack.axis = .vertical
        textStack.spacing = 4
        textStack.setCustomSpacing(4, after: timeLabel)

        let topRow = UIStackView(arrangedSubviews: [textStack, chevron])
        topRow.alignment = .center
        topRow.spacing = 12

        let mainStack = UIStackView(arrangedSubviews: [topRow, stripView])
        mainStack.axis = .vertical
        mainStack.spacing = 10
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(mainStack)
        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 14),
            mainStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            mainStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -14)
        ])
    }

    func configure(with workout: CompletedWorkout) {
        divisionLabel.text = workout.templateName
        timeLabel.text = DurationFormatter.hms(workout.totalDuration)
        stationsLabel.text = "\(workout.stationSegments.count) stations · \(workout.segments.count) segments"
        dateLabel.text = RelativeDateFormatter.short(workout.finishedAt)
        if workout.isStandardHyroxCourse {
            courseBadge.configure(
                text: "OFFICIAL 8KM",
                foreground: DesignTokens.Color.accent,
                background: DesignTokens.Color.accent.withAlphaComponent(0.14),
                border: nil
            )
        } else {
            courseBadge.configure(
                text: "CUSTOM",
                foreground: DesignTokens.Color.textSecondary,
                background: UIColor(white: 1.0, alpha: 0.08),
                border: nil
            )
        }

        let cells = SegmentStripView.cells(for: workout)
        stripView.cells = cells
        stripView.isHidden = cells.isEmpty
    }
}
