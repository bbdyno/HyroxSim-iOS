//
//  VenueSimulationView.swift
//  HyroxSim
//
//  Created by bbdyno on 12/7/26.
//

import SwiftUI
import UIKit
import HyroxCore

/// Main SwiftUI body for the HYROX Venue Simulation screen ("APEX CARBON" Map-First Experience).
struct VenueSimulationView: View {

    let viewModel: VenueSimulationViewModel

    @State private var isShowingVenuePicker = false
    @State private var bottomTab: Int = 0

    var body: some View {
        @Bindable var bindableViewModel = viewModel

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VenueTopControlHeader(
                    viewModel: viewModel,
                    onOpenVenuePicker: { isShowingVenuePicker = true },
                    onOpenOverride: { viewModel.isShowingOverrideSheet = true }
                )

                VenueHeroMapStage(viewModel: viewModel)

                VenuePlaybackStrategyDeck(viewModel: viewModel)

                VenueBottomDrawer(
                    viewModel: viewModel,
                    selectedTab: $bottomTab
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(ArenaPalette.background)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .sheet(isPresented: $isShowingVenuePicker) {
            VenuePickerSheet(
                viewModel: viewModel,
                onOpenOverride: {
                    isShowingVenuePicker = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        viewModel.isShowingOverrideSheet = true
                    }
                }
            )
        }
        .sheet(isPresented: $bindableViewModel.isShowingOverrideSheet) {
            VenueOverrideEditorSheet(
                venue: viewModel.selectedVenue,
                initialDraft: viewModel.makeCurrentOverrideDraft(),
                hasExistingOverride: viewModel.hasCustomOverrideForSelectedVenue,
                onApply: { override in
                    viewModel.applyCustomOverride(override)
                },
                onReset: {
                    viewModel.resetCustomOverride()
                }
            )
        }
    }
}

// MARK: - Helpers & Shared Badges

private func shortCityName(for venue: HyroxVenue) -> String {
    let prefix = "HYROX "
    if venue.defaultName.hasPrefix(prefix) {
        return String(venue.defaultName.dropFirst(prefix.count))
    }
    return venue.defaultName
}

private struct OfficialMapBadge: View {

    let isOfficial: Bool

    var body: some View {
        Text(isOfficial ? "✓ 공식" : "예상")
            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
            .foregroundStyle(isOfficial ? ArenaPalette.officialEmerald : ArenaPalette.textSecondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(
                Capsule()
                    .fill(isOfficial ? ArenaPalette.officialEmeraldOffBg : Color.white.opacity(0.06))
            )
            .fixedSize(horizontal: true, vertical: false)
    }
}

// MARK: - 1. Compact 2-Row Top Control Header

private struct VenueTopControlHeader: View {

    let viewModel: VenueSimulationViewModel
    let onOpenVenuePicker: () -> Void
    let onOpenOverride: () -> Void

    private var selectedVenue: HyroxVenue {
        viewModel.selectedVenue
    }

    private var selectedFlag: String {
        VenueSimulationViewModel.countryFlag(for: selectedVenue.countryCode)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Row 1: Sleek Venue Selector Pill Card + Compact Action Capsules
            HStack(spacing: 8) {
                Button(action: onOpenVenuePicker) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            if !selectedFlag.isEmpty {
                                Text(selectedFlag)
                                    .font(.system(size: 14))
                            }

                            Text(selectedVenue.defaultName)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(ArenaPalette.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)

                            Spacer(minLength: 2)

                            Image(systemName: "chevron.down")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(ArenaPalette.textSecondary)
                                .fixedSize()
                        }

                        HStack(spacing: 6) {
                            OfficialMapBadge(isOfficial: selectedVenue.isOfficialMap)

                            Text("\(selectedVenue.hallWidthMeters)×\(selectedVenue.hallDepthMeters)m · 1랩 \(selectedVenue.trackLengthMeters)m")
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(ArenaPalette.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(ArenaPalette.selectorPill)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("venueSim.venuePickerButton")

                HStack(spacing: 6) {
                    Button(action: viewModel.toggle3DMode) {
                        HStack(spacing: 4) {
                            Image(systemName: viewModel.is3DMode ? "cube.fill" : "square.stack.3d.up")
                                .font(.system(size: 11, weight: .bold))
                            Text(viewModel.is3DMode ? "3D" : "2D")
                                .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                                .lineLimit(1)
                        }
                        .foregroundStyle(viewModel.is3DMode ? ArenaPalette.background : ArenaPalette.textPrimary)
                        .padding(.horizontal, 12)
                        .frame(height: 38)
                        .background(
                            Capsule()
                                .fill(viewModel.is3DMode ? ArenaPalette.accent : ArenaPalette.controlSurface)
                        )
                    }
                    .buttonStyle(.plain)
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityIdentifier("venueSim.toggle3DButton")

                    Button(action: onOpenOverride) {
                        HStack(spacing: 5) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 11, weight: .bold))
                            Text("보정")
                                .font(.system(size: 11.5, weight: .bold))
                                .lineLimit(1)

                            if viewModel.hasCustomOverrideForSelectedVenue {
                                Circle()
                                    .fill(ArenaPalette.accent)
                                    .frame(width: 5.5, height: 5.5)
                            }
                        }
                        .foregroundStyle(ArenaPalette.textPrimary)
                        .padding(.horizontal, 12)
                        .frame(height: 38)
                        .background(
                            Capsule()
                                .fill(ArenaPalette.controlSurface)
                        )
                    }
                    .buttonStyle(.plain)
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityIdentifier("venueSim.overrideButton")
                }
            }

            // Row 2: Single-Line Quick City & Official Filter Capsule Strip
            VenueQuickCityStrip(
                venues: viewModel.filteredVenues,
                selectedVenueID: selectedVenue.id,
                officialCount: viewModel.officialVenueCount,
                onlyOfficialMaps: viewModel.onlyOfficialMaps,
                hasCustomOverride: { viewModel.hasCustomOverride(for: $0) },
                onToggleOfficialOnly: viewModel.toggleOfficialMapsOnly,
                onSelectVenue: viewModel.selectVenue,
                onResetFilters: {
                    viewModel.updateSearchQuery("")
                    if viewModel.onlyOfficialMaps {
                        viewModel.toggleOfficialMapsOnly()
                    }
                }
            )
        }
    }
}

private struct VenueQuickCityStrip: View {

    let venues: [HyroxVenue]
    let selectedVenueID: String
    let officialCount: Int
    let onlyOfficialMaps: Bool
    let hasCustomOverride: (String) -> Bool
    let onToggleOfficialOnly: () -> Void
    let onSelectVenue: (HyroxVenue) -> Void
    let onResetFilters: () -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 7) {
                    Button(action: onToggleOfficialOnly) {
                        Text("✓ 공식 \(officialCount)")
                            .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                            .foregroundStyle(
                                onlyOfficialMaps
                                    ? ArenaPalette.background
                                    : ArenaPalette.officialEmerald
                            )
                            .padding(.horizontal, 12)
                            .frame(height: 32)
                            .background(
                                Capsule().fill(
                                    onlyOfficialMaps
                                        ? ArenaPalette.officialEmerald
                                        : ArenaPalette.officialEmeraldOffBg
                                )
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("venueSim.officialOnlyButton")

                    if venues.isEmpty {
                        Button(action: onResetFilters) {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.uturn.backward")
                                    .font(.system(size: 10, weight: .bold))
                                Text("전체 보기")
                                    .font(.system(size: 11.5, weight: .bold))
                            }
                            .foregroundStyle(ArenaPalette.textPrimary)
                            .padding(.horizontal, 12)
                            .frame(height: 32)
                            .background(Capsule().fill(ArenaPalette.selectorPill))
                        }
                        .buttonStyle(.plain)
                    } else {
                        ForEach(venues) { venue in
                            QuickCityCapsule(
                                venue: venue,
                                isSelected: venue.id == selectedVenueID,
                                isCustomOverridden: hasCustomOverride(venue.id),
                                action: { onSelectVenue(venue) }
                            )
                            .id(venue.id)
                        }
                    }
                }
                .padding(.vertical, 1)
            }
            .scrollIndicators(.hidden)
            .onAppear {
                proxy.scrollTo(selectedVenueID, anchor: .center)
            }
            .onChange(of: selectedVenueID) { _, newValue in
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }
}

private struct QuickCityCapsule: View {

    let venue: HyroxVenue
    let isSelected: Bool
    let isCustomOverridden: Bool
    let action: () -> Void

    private var labelText: String {
        let flag = VenueSimulationViewModel.countryFlag(for: venue.countryCode)
        let city = shortCityName(for: venue)
        return flag.isEmpty ? city : "\(flag) \(city)"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(labelText)
                    .font(.system(size: 12, weight: isSelected ? .bold : .semibold))
                    .foregroundStyle(isSelected ? ArenaPalette.background : ArenaPalette.textSecondary)
                    .lineLimit(1)

                if isCustomOverridden {
                    Circle()
                        .fill(isSelected ? ArenaPalette.background : ArenaPalette.accent)
                        .frame(width: 4.5, height: 4.5)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(
                Capsule()
                    .fill(isSelected ? ArenaPalette.accent : ArenaPalette.selectorPill)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("venueSim.venueChip.\(venue.code)")
    }
}

// MARK: - 2. Unified Hero Arena Map Stage

private struct VenueHeroMapStage: View {

    let viewModel: VenueSimulationViewModel

    private var segmentAccent: Color {
        if viewModel.snapshot.isFinished { return ArenaPalette.accent }
        switch viewModel.currentSegmentAccentType {
        case .run: return ArenaPalette.run
        case .roxZone: return ArenaPalette.roxZone
        case .station: return ArenaPalette.accent
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Top Live HUD Bar
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 6) {
                    segmentBadge
                    divisionMenu
                    modeToggleButton
                    Spacer(minLength: 4)
                    clockReadout
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center, spacing: 6) {
                        segmentBadge
                        Spacer(minLength: 4)
                        clockReadout
                    }

                    if viewModel.canSwitchDivision || viewModel.canSwitchMode {
                        HStack(spacing: 6) {
                            divisionMenu
                            modeToggleButton
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)

            // Interactive Arena Map Canvas
            VenueArenaCanvasView(viewModel: viewModel)
                .padding(.horizontal, 10)

            // Bottom Micro-Caption
            Text(HyroxSimStrings.Localizable.Venue.StationInspector.tapHint)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ArenaPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(ArenaPalette.stageBackground)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 0.5)
                .allowsHitTesting(false)
        }
    }

    private var segmentBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(segmentAccent)
                .frame(width: 6, height: 6)

            Text(viewModel.segmentReadoutText)
                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                .foregroundStyle(segmentAccent)
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 10)
        .frame(height: 28)
        .background(Capsule().fill(segmentAccent.opacity(0.15)))
    }

    @ViewBuilder
    private var divisionMenu: some View {
        if viewModel.canSwitchDivision {
            Menu {
                ForEach(HyroxDivision.allCases, id: \.self) { division in
                    Button {
                        viewModel.selectDivision(division)
                    } label: {
                        if division == viewModel.selectedDivision {
                            Label(division.displayName, systemImage: "checkmark")
                        } else {
                            Text(division.displayName)
                        }
                    }
                }
            } label: {
                HStack(spacing: 3) {
                    Text(viewModel.selectedDivision.shortName.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .kerning(0.4)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .bold))
                }
                .foregroundStyle(ArenaPalette.textPrimary)
                .padding(.horizontal, 9)
                .frame(height: 28)
                .background(Capsule().fill(ArenaPalette.controlSurface))
            }
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityLabel(viewModel.selectedDivision.displayName)
        }
    }

    @ViewBuilder
    private var modeToggleButton: some View {
        if viewModel.canSwitchMode {
            Button {
                let nextMode: VenueSimulationViewModel.SimulationMode = viewModel.mode == .replay ? .goal : .replay
                viewModel.selectMode(nextMode)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: viewModel.mode == .replay ? "arrow.counterclockwise" : "target")
                        .font(.system(size: 9.5, weight: .bold))
                    Text((viewModel.mode == .replay
                          ? HyroxSimStrings.Localizable.Venue.Mode.replay
                          : HyroxSimStrings.Localizable.Venue.Mode.goal).uppercased())
                        .font(.system(size: 10, weight: .heavy))
                        .lineLimit(1)
                }
                .foregroundStyle(viewModel.mode == .replay ? ArenaPalette.background : ArenaPalette.textPrimary)
                .padding(.horizontal, 9)
                .frame(height: 28)
                .background(
                    Capsule().fill(
                        viewModel.mode == .replay
                            ? ArenaPalette.accent
                            : ArenaPalette.controlSurface
                    )
                )
            }
            .buttonStyle(.plain)
            .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var clockReadout: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(viewModel.elapsedClockText)
                .font(.system(size: 16, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(.white)
            Text("/ \(viewModel.totalClockText)")
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(ArenaPalette.textSecondary)
        }
        .lineLimit(1)
        .fixedSize(horizontal: true, vertical: false)
        .layoutPriority(1)
    }
}

// MARK: - 3. Sleek Borderless Playback & Strategy Deck

private struct VenuePlaybackStrategyDeck: View {

    let viewModel: VenueSimulationViewModel

    private var strategyIconTint: Color {
        if viewModel.snapshot.isFinished { return ArenaPalette.accent }
        switch viewModel.currentSegmentAccentType {
        case .run: return ArenaPalette.run
        case .roxZone: return ArenaPalette.roxZone
        case .station: return ArenaPalette.accent
        }
    }

    private var segmentAccent: Color {
        strategyIconTint
    }

    var body: some View {
        @Bindable var bindableViewModel = viewModel

        VStack(alignment: .leading, spacing: 12) {
            // 31-Capsule Interactive Timeline Strip + Smooth Scrubber
            VStack(spacing: 8) {
                SegmentTimelineStrip(
                    spans: viewModel.plan.spans,
                    activeSegmentIndex: viewModel.snapshot.activeSpan.segmentIndex,
                    isFinished: viewModel.snapshot.isFinished
                )

                Slider(value: $bindableViewModel.scrubProgress, in: 0...1)
                    .tint(ArenaPalette.accent)
            }

            // Transport Bar
            HStack(spacing: 8) {
                TransportCircleButton(
                    systemName: "arrow.counterclockwise",
                    accessibilityLabel: HyroxSimStrings.Localizable.Venue.Controls.restart,
                    identifier: "venueSim.restartButton",
                    action: viewModel.restart
                )

                TransportCircleButton(
                    systemName: "backward.end.fill",
                    accessibilityLabel: "Previous Segment",
                    identifier: "venueSim.prevButton",
                    action: { viewModel.stepSegment(by: -1) }
                )

                Button(action: viewModel.togglePlay) {
                    HStack(spacing: 6) {
                        Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 13, weight: .bold))
                        Text((viewModel.isPlaying
                              ? HyroxSimStrings.Localizable.Venue.Controls.pause
                              : HyroxSimStrings.Localizable.Venue.Controls.play).uppercased())
                            .font(.system(size: 13, weight: .heavy))
                            .kerning(0.8)
                    }
                    .foregroundStyle(ArenaPalette.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Capsule().fill(ArenaPalette.accent))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("venueSim.playPauseButton")

                TransportCircleButton(
                    systemName: "forward.end.fill",
                    accessibilityLabel: "Next Segment",
                    identifier: "venueSim.nextButton",
                    action: { viewModel.stepSegment(by: 1) }
                )

                Button(action: viewModel.cycleSpeed) {
                    Text(viewModel.speedText)
                        .font(.system(size: 12.5, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ArenaPalette.accent)
                        .frame(minWidth: 50, minHeight: 42)
                        .padding(.horizontal, 8)
                        .background(Capsule().fill(ArenaPalette.controlSurface))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("venueSim.speedButton")
            }

            // Strategy Banner Pod (Zero Left Yellow Stripes!)
            HStack(alignment: .center, spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(strategyIconTint.opacity(0.15))
                        .frame(width: 34, height: 34)

                    Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(strategyIconTint)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(viewModel.strategyHeadline)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ArenaPalette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(viewModel.strategyDetail)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(ArenaPalette.podBackground)
            )

            // 4-Pod Compact Telemetry Strip
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                TelemetryPod(
                    label: "CURRENT",
                    value: viewModel.segmentReadoutText,
                    valueColor: segmentAccent
                )
                TelemetryPod(
                    label: "LAPS",
                    value: viewModel.lapReadoutText,
                    valueColor: .white
                )
                TelemetryPod(
                    label: "1-LAP PACE",
                    value: viewModel.perLapTargetText,
                    valueColor: ArenaPalette.accent
                )
                TelemetryPod(
                    label: "ARCH RULE",
                    value: viewModel.gateRoxReadoutText,
                    valueColor: ArenaPalette.inArch
                )
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(ArenaPalette.card)
        )
    }
}

private struct SegmentTimelineStrip: View {

    let spans: [VenueSegmentSpan]
    let activeSegmentIndex: Int
    let isFinished: Bool

    var body: some View {
        HStack(spacing: 2) {
            ForEach(spans) { span in
                let isCurrent = !isFinished && span.segmentIndex == activeSegmentIndex
                let isDone = isFinished || span.segmentIndex < activeSegmentIndex

                Capsule(style: .continuous)
                    .fill(color(for: span.type, isCurrent: isCurrent, isDone: isDone))
                    .frame(height: isCurrent ? 10 : 6)
                    .overlay {
                        if isCurrent {
                            Capsule(style: .continuous)
                                .stroke(.white, lineWidth: 1)
                        }
                    }
            }
        }
        .frame(height: 10)
    }

    private func color(for type: SegmentType, isCurrent: Bool, isDone: Bool) -> Color {
        let base: Color
        switch type {
        case .run:
            base = ArenaPalette.run
        case .roxZone:
            base = ArenaPalette.roxZone
        case .station:
            base = ArenaPalette.accent
        }
        if isCurrent { return base }
        if isDone { return base.opacity(0.65) }
        return Color.white.opacity(0.14)
    }
}

private struct TransportCircleButton: View {

    let systemName: String
    let accessibilityLabel: String
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13.5, weight: .bold))
                .foregroundStyle(ArenaPalette.textPrimary)
                .frame(width: 42, height: 42)
                .background(Circle().fill(ArenaPalette.controlSurface))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityIdentifier(identifier)
    }
}

private struct TelemetryPod: View {

    let label: String
    let value: String
    let valueColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 9.5, weight: .bold))
                .kerning(0.8)
                .foregroundStyle(ArenaPalette.textTertiary)
                .lineLimit(1)

            Text(value)
                .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(ArenaPalette.podBackground)
        )
    }
}

// MARK: - 4. Bottom Segmented Drawer (Run 1-8 Splits vs Station 1-8 Quick Jump)

private struct VenueBottomDrawer: View {

    let viewModel: VenueSimulationViewModel
    @Binding var selectedTab: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 4) {
                BottomSegmentTabButton(
                    title: "러닝 1~8 실측 스플릿",
                    isSelected: selectedTab == 0,
                    action: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedTab = 0
                        }
                    }
                )

                BottomSegmentTabButton(
                    title: "스테이션 1~8 점프",
                    isSelected: selectedTab == 1,
                    action: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedTab = 1
                        }
                    }
                )
            }
            .padding(4)
            .background(Capsule().fill(ArenaPalette.card))

            if selectedTab == 0 {
                VenueRunSplitsSection(viewModel: viewModel)
            } else {
                VenueStationQuickGrid(viewModel: viewModel)
            }
        }
    }
}

private struct BottomSegmentTabButton: View {

    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: isSelected ? .bold : .semibold))
                .foregroundStyle(isSelected ? ArenaPalette.background : ArenaPalette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(
                    Capsule()
                        .fill(isSelected ? ArenaPalette.accent : Color.clear)
                )
        }
        .buttonStyle(.plain)
    }
}

private struct VenueRunSplitsSection: View {

    let viewModel: VenueSimulationViewModel

    var body: some View {
        let rows = viewModel.runSplitRows
        let activeRunIndex = viewModel.activeRunIndex
        let totalMeters = rows.reduce(0) { $0 + $1.distanceMeters }

        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center) {
                    Text("RUN 1–8 · ARCH RULES")
                        .font(.system(size: 10, weight: .heavy))
                        .kerning(0.9)
                        .foregroundStyle(ArenaPalette.textSecondary)

                    Spacer()

                    Text("\(VenueSimulationViewModel.formattedMeters(totalMeters))M TOTAL")
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundStyle(ArenaPalette.run)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3.5)
                        .background(Capsule().fill(ArenaPalette.run.opacity(0.14)))
                }

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8)
                    ],
                    spacing: 8
                ) {
                    ForEach(rows) { row in
                        let isActive = activeRunIndex == row.runIndex
                        RunSplitCell(row: row, isActive: isActive) {
                            let haptic = UIImpactFeedbackGenerator(style: .light)
                            haptic.impactOccurred()
                            viewModel.jumpToRun(row.runIndex)
                        }
                    }
                }
            }
        }
    }
}

private struct RunSplitCell: View {

    let row: VenueRunSplitRow
    let isActive: Bool
    let action: () -> Void

    private var isNonStandardDistance: Bool {
        row.distanceMeters != 1000
    }

    private var badgeTint: Color {
        if row.usesWallBallArch { return ArenaPalette.officialEmerald }
        if isNonStandardDistance { return ArenaPalette.roxZone }
        return ArenaPalette.run
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text("R\(row.runIndex)")
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundStyle(badgeTint)
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2.5)
                        .background(Capsule().fill(badgeTint.opacity(0.18)))

                    Text("\(VenueSimulationViewModel.formattedMeters(row.distanceMeters))m")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(isActive ? .white : ArenaPalette.textPrimary)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text(DurationFormatter.ms(row.targetDuration))
                        .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(isActive ? ArenaPalette.run : ArenaPalette.textPrimary)
                }

                HStack(spacing: 4) {
                    Text("\(String(format: "%.1f", row.laps))L · \(row.archSighting)× \(row.usesWallBallArch ? "WB IN" : "IN")")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(row.usesWallBallArch ? ArenaPalette.officialEmerald : ArenaPalette.textSecondary)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text("\(DurationFormatter.ms(row.perLapDuration))/L")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ArenaPalette.textTertiary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isActive ? ArenaPalette.run.opacity(0.16) : ArenaPalette.card)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("venueSim.runButton.\(row.runIndex)")
    }
}

private struct VenueStationQuickGrid: View {

    let viewModel: VenueSimulationViewModel

    var body: some View {
        let bays = viewModel.selectedVenue.stationBays
        let snapshot = viewModel.snapshot
        let activeStationNumber = (!snapshot.isFinished && snapshot.activeSpan.type == .station)
            ? snapshot.activeSpan.stationNumber
            : nil

        VStack(alignment: .leading, spacing: 8) {
            Text("STATIONS 1–8 · QUICK JUMP")
                .font(.system(size: 10, weight: .heavy))
                .kerning(0.9)
                .foregroundStyle(ArenaPalette.textSecondary)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                ForEach(bays) { bay in
                    let isActive = activeStationNumber == bay.stationNumber
                    let isCompleted = snapshot.completedStationNumbers.contains(bay.stationNumber)
                    let goalText = viewModel.stationGoalDuration(for: bay.stationNumber)
                        .map(DurationFormatter.ms) ?? "—"

                    StationQuickCell(
                        stationNumber: bay.stationNumber,
                        title: bay.kind.courseLabel,
                        splitText: goalText,
                        isActive: isActive,
                        isCompleted: isCompleted
                    ) {
                        let haptic = UIImpactFeedbackGenerator(style: .light)
                        haptic.impactOccurred()
                        viewModel.jumpToStation(bay.stationNumber)
                    }
                }
            }
        }
    }
}

private struct StationQuickCell: View {

    let stationNumber: Int
    let title: String
    let splitText: String
    let isActive: Bool
    let isCompleted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Text(String(format: "%02d", stationNumber))
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(
                        isActive
                            ? ArenaPalette.background
                            : (isCompleted ? ArenaPalette.officialEmerald : ArenaPalette.accent)
                    )
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 3.5)
                    .background(
                        Capsule().fill(
                            isActive
                                ? ArenaPalette.accent
                                : (isCompleted ? ArenaPalette.officialEmeraldOffBg : ArenaPalette.accentGlow)
                        )
                    )

                Text(title)
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(isActive ? .white : ArenaPalette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 2)

                Text(splitText)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(isActive ? ArenaPalette.accent : ArenaPalette.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isActive ? ArenaPalette.accent.opacity(0.16) : ArenaPalette.card)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("venueSim.stationButton.\(stationNumber)")
    }
}

// MARK: - 5. Searchable Global 86-Venue Picker Sheet

private struct VenuePickerSheet: View {

    @Environment(\.dismiss) private var dismiss

    let viewModel: VenueSimulationViewModel
    let onOpenOverride: () -> Void

    var body: some View {
        @Bindable var bindableViewModel = viewModel
        let venues = viewModel.filteredVenues

        VStack(spacing: 0) {
            pickerHeader

            VStack(spacing: 10) {
                // Instant Search Field
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ArenaPalette.textSecondary)

                    TextField(
                        "",
                        text: $bindableViewModel.searchQuery,
                        prompt: Text("도시·국가·전시장 검색 (\(viewModel.venues.count)개 글로벌 대회장)")
                            .foregroundStyle(ArenaPalette.textSecondary)
                    )
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .tint(ArenaPalette.accent)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)
                    .accessibilityIdentifier("venueSim.searchField")

                    if !viewModel.searchQuery.isEmpty {
                        Button {
                            viewModel.updateSearchQuery("")
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(ArenaPalette.textSecondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("검색어 지우기")
                        .accessibilityIdentifier("venueSim.clearSearchButton")
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 42)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(ArenaPalette.card)
                )

                // Official + ALL + Region Filter Capsules
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        Button(action: viewModel.toggleOfficialMapsOnly) {
                            Text("✓ 공식 도면 \(viewModel.officialVenueCount)")
                                .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                                .foregroundStyle(
                                    viewModel.onlyOfficialMaps
                                        ? ArenaPalette.background
                                        : ArenaPalette.officialEmerald
                                )
                                .padding(.horizontal, 11)
                                .frame(height: 30)
                                .background(
                                    Capsule().fill(
                                        viewModel.onlyOfficialMaps
                                            ? ArenaPalette.officialEmerald
                                            : ArenaPalette.officialEmeraldOffBg
                                    )
                                )
                        }
                        .buttonStyle(.plain)

                        PickerRegionCapsule(
                            title: "ALL \(viewModel.venues.count)",
                            isSelected: viewModel.selectedRegion == nil,
                            action: { viewModel.selectRegion(nil) }
                        )

                        ForEach(VenueRegion.allCases, id: \.self) { region in
                            PickerRegionCapsule(
                                title: region.rawValue,
                                isSelected: viewModel.selectedRegion == region,
                                action: { viewModel.selectRegion(region) }
                            )
                        }
                    }
                    .padding(.vertical, 1)
                }
                .scrollIndicators(.hidden)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 10)

            if venues.isEmpty {
                VStack(spacing: 14) {
                    Spacer()

                    Image(systemName: "map.circle")
                        .font(.system(size: 36, weight: .light))
                        .foregroundStyle(ArenaPalette.textTertiary)

                    Text("검색 결과 없음 — '가이드 보정'으로 내 대회 규격을 직접 설정할 수 있습니다")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(ArenaPalette.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)

                    HStack(spacing: 10) {
                        Button {
                            viewModel.updateSearchQuery("")
                            if viewModel.onlyOfficialMaps {
                                viewModel.toggleOfficialMapsOnly()
                            }
                            viewModel.selectRegion(nil)
                        } label: {
                            Text("검색 초기화")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .frame(height: 36)
                                .background(Capsule().fill(ArenaPalette.controlSurface))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("venueSim.emptyClearSearchButton")

                        Button(action: onOpenOverride) {
                            Text("가이드 보정")
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundStyle(ArenaPalette.background)
                                .padding(.horizontal, 16)
                                .frame(height: 36)
                                .background(Capsule().fill(ArenaPalette.accent))
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(venues) { venue in
                            VenuePickerRow(
                                venue: venue,
                                isSelected: venue.id == viewModel.selectedVenue.id,
                                isCustomOverridden: viewModel.hasCustomOverride(for: venue.id)
                            ) {
                                viewModel.selectVenue(venue)
                                dismiss()
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
                .scrollIndicators(.hidden)
            }
        }
        .background(ArenaPalette.background.ignoresSafeArea())
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
    }

    private var pickerHeader: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("글로벌 대회장 선택")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(.white)

                Text("\(viewModel.filteredVenues.count)개 대회장 표시 중 · 전체 \(viewModel.venues.count)개")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(ArenaPalette.textSecondary)
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ArenaPalette.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(ArenaPalette.controlSurface))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("닫기")
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

private struct PickerRegionCapsule: View {

    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                .foregroundStyle(isSelected ? ArenaPalette.background : ArenaPalette.textSecondary)
                .padding(.horizontal, 11)
                .frame(height: 30)
                .background(
                    Capsule().fill(isSelected ? ArenaPalette.accent : ArenaPalette.card)
                )
        }
        .buttonStyle(.plain)
    }
}

private struct VenuePickerRow: View {

    let venue: HyroxVenue
    let isSelected: Bool
    let isCustomOverridden: Bool
    let action: () -> Void

    private var flag: String {
        VenueSimulationViewModel.countryFlag(for: venue.countryCode)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        if !flag.isEmpty {
                            Text(flag)
                                .font(.system(size: 15))
                        }

                        Text(venue.defaultName)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        OfficialMapBadge(isOfficial: venue.isOfficialMap)

                        if isCustomOverridden {
                            Circle()
                                .fill(ArenaPalette.accent)
                                .frame(width: 5, height: 5)
                        }
                    }

                    Text(venue.venueHallName)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(ArenaPalette.textSecondary)
                        .lineLimit(1)

                    Text("\(venue.hallWidthMeters)×\(venue.hallDepthMeters)m · \(venue.trackLengthMeters)m loop · \(venue.topology.displayName)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ArenaPalette.textTertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(ArenaPalette.accent)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isSelected ? ArenaPalette.controlSurface : ArenaPalette.card)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 6. Race-Week Athlete Guide Customizer Sheet

private struct VenueOverrideEditorSheet: View {

    @Environment(\.dismiss) private var dismiss

    let venue: HyroxVenue
    let hasExistingOverride: Bool
    let onApply: (VenueCustomOverride) -> Void
    let onReset: () -> Void

    @State private var draft: VenueCustomOverride

    init(
        venue: HyroxVenue,
        initialDraft: VenueCustomOverride,
        hasExistingOverride: Bool,
        onApply: @escaping (VenueCustomOverride) -> Void,
        onReset: @escaping () -> Void
    ) {
        self.venue = venue
        self.hasExistingOverride = hasExistingOverride
        self.onApply = onApply
        self.onReset = onReset
        self._draft = State(initialValue: initialDraft)
    }

    private var venueBadgeText: String {
        let flag = VenueSimulationViewModel.countryFlag(for: venue.countryCode)
        return flag.isEmpty ? venue.code : "\(flag) \(venue.code)"
    }

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    explanationCallout

                    topologySection

                    trackLengthSection

                    OverrideRunSpecCard(
                        title: "RUN 1 실측 거리 & IN 아치 진입",
                        distanceTitle: "RUN 1 거리",
                        distanceMeters: $draft.run1Meters,
                        distanceRange: 700...1300,
                        distanceStep: 10,
                        archTitle: "IN 아치 진입 회차",
                        archSighting: $draft.run1ArchSighting,
                        accentColor: ArenaPalette.inArch
                    )

                    OverrideRunSpecCard(
                        title: "RUN 2–7 실측 거리 & IN 아치 진입",
                        distanceTitle: "RUN 2–7 거리",
                        distanceMeters: $draft.run2To7Meters,
                        distanceRange: 850...1100,
                        distanceStep: 5,
                        archTitle: "IN 아치 진입 회차",
                        archSighting: $draft.run2To7ArchSighting,
                        accentColor: ArenaPalette.inArch
                    )

                    OverrideRunSpecCard(
                        title: "RUN 8 실측 거리 & WB IN 진입",
                        distanceTitle: "RUN 8 거리",
                        distanceMeters: $draft.run8Meters,
                        distanceRange: 700...1300,
                        distanceStep: 10,
                        archTitle: "WB IN 진입 회차",
                        archSighting: $draft.run8ArchSighting,
                        accentColor: ArenaPalette.officialEmerald
                    )
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .scrollIndicators(.hidden)

            bottomActionBar
        }
        .background(ArenaPalette.background.ignoresSafeArea())
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
    }

    private var sheetHeader: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(venueBadgeText)
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundStyle(ArenaPalette.background)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(Capsule().fill(ArenaPalette.accent))

                    Text("ATHLETE GUIDE 코스 보정")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.white)
                }

                Text("\(venue.defaultName) · \(venue.venueHallName)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(ArenaPalette.textSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ArenaPalette.textSecondary)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(ArenaPalette.controlSurface))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("닫기")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(ArenaPalette.stageBackground)
    }

    private var explanationCallout: some View {
        HStack(alignment: .center, spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(ArenaPalette.accent.opacity(0.14))
                    .frame(width: 32, height: 32)

                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(ArenaPalette.accent)
            }

            Text("대회 1주 전 공개되는 공식 Athlete Guide PDF의 실제 트랙 길이·아치 진입 횟수·전시장 구조로 직접 보정할 수 있습니다.")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(ArenaPalette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(ArenaPalette.card)
        )
    }

    private var topologySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                Text("전시장 평면 구조 (TOPOLOGY)")
                    .font(.system(size: 10, weight: .heavy))
                    .kerning(0.9)
                    .foregroundStyle(ArenaPalette.textSecondary)

                Spacer()

                Text(draft.topology.displayName.uppercased())
                    .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                    .foregroundStyle(ArenaPalette.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(ArenaPalette.accentGlow))
            }

            ScrollView(.horizontal) {
                LazyHGrid(
                    rows: [
                        GridItem(.fixed(42), spacing: 6),
                        GridItem(.fixed(42), spacing: 6)
                    ],
                    spacing: 6
                ) {
                    ForEach(VenueTopology.allCases, id: \.self) { topology in
                        let isSelected = draft.topology == topology
                        Button {
                            draft.topology = topology
                        } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(isSelected ? ArenaPalette.background : ArenaPalette.textTertiary)
                                    .frame(width: 6, height: 6)

                                Text(topology.displayName)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(isSelected ? ArenaPalette.background : ArenaPalette.textPrimary)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 12)
                            .frame(height: 42)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(isSelected ? ArenaPalette.accent : ArenaPalette.card)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 1)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var trackLengthSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("트랙 1랩 길이 (TRACK LOOP)")
                .font(.system(size: 10, weight: .heavy))
                .kerning(0.9)
                .foregroundStyle(ArenaPalette.textSecondary)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("1 LAP DISTANCE")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ArenaPalette.textTertiary)

                    Text("\(VenueSimulationViewModel.formattedMeters(draft.trackLengthMeters))M")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(ArenaPalette.accent)
                }

                Spacer()

                Stepper("", value: $draft.trackLengthMeters, in: 250...1000, step: 10)
                    .labelsHidden()
                    .tint(ArenaPalette.accent)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(ArenaPalette.card)
            )
        }
    }

    private var bottomActionBar: some View {
        HStack(spacing: 8) {
            if hasExistingOverride {
                Button {
                    onReset()
                    dismiss()
                } label: {
                    Text("공식 기본값 복원")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(ArenaPalette.destructive)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Capsule().fill(ArenaPalette.controlSurface))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("venueSim.overrideResetButton")
            }

            Button {
                onApply(draft)
                dismiss()
            } label: {
                Text("보정 적용")
                    .font(.system(size: 13, weight: .heavy))
                    .kerning(0.5)
                    .foregroundStyle(ArenaPalette.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Capsule().fill(ArenaPalette.accent))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("venueSim.overrideApplyButton")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(ArenaPalette.stageBackground)
    }
}

private struct OverrideRunSpecCard: View {

    let title: String
    let distanceTitle: String
    @Binding var distanceMeters: Int
    let distanceRange: ClosedRange<Int>
    let distanceStep: Int
    let archTitle: String
    @Binding var archSighting: Int
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .heavy))
                .kerning(0.8)
                .foregroundStyle(ArenaPalette.textSecondary)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(distanceTitle)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(ArenaPalette.textTertiary)

                        Text("\(VenueSimulationViewModel.formattedMeters(distanceMeters))M")
                            .font(.system(size: 16, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }

                    Spacer()

                    Stepper("", value: $distanceMeters, in: distanceRange, step: distanceStep)
                        .labelsHidden()
                        .tint(ArenaPalette.accent)
                }

                Rectangle()
                    .fill(ArenaPalette.hairline)
                    .frame(height: 1)

                VStack(alignment: .leading, spacing: 6) {
                    Text(archTitle)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(ArenaPalette.textTertiary)

                    HStack(spacing: 6) {
                        ForEach(1...4, id: \.self) { count in
                            let isSelected = archSighting == count
                            Button {
                                archSighting = count
                            } label: {
                                Text("\(count)회차")
                                    .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                                    .foregroundStyle(isSelected ? ArenaPalette.background : ArenaPalette.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 34)
                                    .background(
                                        Capsule()
                                            .fill(isSelected ? accentColor : ArenaPalette.controlSurface)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(ArenaPalette.card)
            )
        }
    }
}

// MARK: - Palette

private enum ArenaPalette {
    static let background = Color(red: 9.0 / 255.0, green: 10.0 / 255.0, blue: 15.0 / 255.0)
    static let stageBackground = Color(red: 13.0 / 255.0, green: 16.0 / 255.0, blue: 23.0 / 255.0)
    static let podBackground = Color(red: 14.0 / 255.0, green: 16.0 / 255.0, blue: 23.0 / 255.0)
    static let card = Color(red: 19.0 / 255.0, green: 22.0 / 255.0, blue: 32.0 / 255.0)
    static let selectorPill = Color(red: 20.0 / 255.0, green: 24.0 / 255.0, blue: 36.0 / 255.0)
    static let controlSurface = Color(red: 28.0 / 255.0, green: 32.0 / 255.0, blue: 45.0 / 255.0)
    static let accent = Color(DesignTokens.Color.accent)
    static let accentGlow = Color(DesignTokens.Color.accentGlow)
    static let textPrimary = Color(DesignTokens.Color.textPrimary)
    static let textSecondary = Color(red: 160.0 / 255.0, green: 168.0 / 255.0, blue: 184.0 / 255.0)
    static let textTertiary = Color(DesignTokens.Color.textTertiary)
    static let hairline = Color.white.opacity(0.08)
    static let run = Color(DesignTokens.Color.runAccent)
    static let roxZone = Color(DesignTokens.Color.roxZoneAccent)
    static let inArch = Color(DesignTokens.Color.inArchAccent)
    static let destructive = Color(DesignTokens.Color.destructive)
    static let officialEmerald = Color(red: 52.0 / 255.0, green: 211.0 / 255.0, blue: 153.0 / 255.0)
    static let officialEmeraldOffBg = Color(red: 20.0 / 255.0, green: 38.0 / 255.0, blue: 32.0 / 255.0)
}
