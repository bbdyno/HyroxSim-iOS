//
//  VenueSimulationViewController.swift
//  HyroxSim
//
//  Created by bbdyno on 12/7/26.
//

import UIKit
import SwiftUI
import HyroxCore

@MainActor
final class VenueSimulationViewController: UIViewController {

    private let viewModel: VenueSimulationViewModel
    private let hostingController: UIHostingController<VenueSimulationView>
    private let showsCloseButton: Bool

    init(
        initialTemplate: WorkoutTemplate,
        raceTarget: RaceTarget? = nil,
        replayWorkout: CompletedWorkout? = nil,
        showsCloseButton: Bool = false
    ) {
        let vm = VenueSimulationViewModel(
            initialTemplate: initialTemplate,
            raceTarget: raceTarget,
            replayWorkout: replayWorkout
        )
        self.viewModel = vm
        self.hostingController = UIHostingController(rootView: VenueSimulationView(viewModel: vm))
        self.showsCloseButton = showsCloseButton
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = DesignTokens.Color.background
        view.accessibilityIdentifier = "venueSim.view"
        title = HyroxSimStrings.Localizable.Venue.Nav.title
        navigationItem.largeTitleDisplayMode = .never
        applyDarkNavBarAppearance()

        if showsCloseButton {
            let symbolConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
            let closeItem = UIBarButtonItem(
                image: UIImage(systemName: "xmark", withConfiguration: symbolConfig),
                style: .plain,
                target: self,
                action: #selector(didTapClose)
            )
            closeItem.tintColor = DesignTokens.Color.textPrimary
            navigationItem.leftBarButtonItem = closeItem
        }

        embedArenaView()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewModel.pause()
    }

    func updateContext(
        template: WorkoutTemplate,
        raceTarget: RaceTarget?,
        replayWorkout: CompletedWorkout? = nil
    ) {
        viewModel.updateContext(
            template: template,
            raceTarget: raceTarget,
            replayWorkout: replayWorkout
        )
    }

    func selectVenue(id: String) {
        guard let venue = VenueCatalog.venue(withId: id) else { return }
        viewModel.selectVenue(venue)
    }

    @objc private func didTapClose() {
        (presentingViewController ?? self).dismiss(animated: true)
    }

    private func embedArenaView() {
        hostingController.view.backgroundColor = DesignTokens.Color.background
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false

        addChild(hostingController)
        view.addSubview(hostingController.view)
        NSLayoutConstraint.activate([
            hostingController.view.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hostingController.didMove(toParent: self)
    }
}

@MainActor
enum VenueSimulationEntry {
    static func presentModal(
        from presenter: UIViewController,
        template: WorkoutTemplate,
        raceTarget: RaceTarget? = nil,
        replayWorkout: CompletedWorkout? = nil
    ) {
        let controller = VenueSimulationViewController(
            initialTemplate: template,
            raceTarget: raceTarget,
            replayWorkout: replayWorkout,
            showsCloseButton: true
        )
        let nav = UINavigationController(rootViewController: controller)
        nav.applyDarkTheme()
        nav.modalPresentationStyle = .pageSheet
        if let sheet = nav.sheetPresentationController {
            sheet.detents = [.large()]
            sheet.prefersGrabberVisible = true
        }
        presenter.present(nav, animated: true)
    }
}
