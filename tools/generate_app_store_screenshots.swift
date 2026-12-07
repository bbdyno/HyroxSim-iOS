import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct LocalizedCopy {
    let tag: String
    let title: String
    let subtitle: String
}

struct MarketingShot {
    let slug: String
    let sourceName: String
    let accentHex: UInt32
    let en: LocalizedCopy
    let ko: LocalizedCopy
}

enum WatchStyle {
    case ultra
    case seriesModern
    case seriesClassic
}

enum DeviceFamily {
    case iPhone65
    case playPhone9x16
    case iPad13
    case playTablet16x9
    case watch(WatchStyle)
}

struct RenderTarget {
    let folder: String
    let family: DeviceFamily
    let width: Int
    let height: Int
}

let phoneShots: [MarketingShot] = [
    .init(
        slug: "official-86-venue-course-simulator",
        sourceName: "iphone-arena.png",
        accentHex: 0x38BDF8,
        en: .init(
            tag: "85+ VENUES",
            title: "1:1 Official Venue Course Simulator",
            subtitle: "Rehearse KINTEX, Songdo & 85+ global arenas in 2D CAD & 3D."
        ),
        ko: .init(
            tag: "85+ 공식 대회장",
            title: "실제 경기장 2D·3D 코스 시뮬레이션",
            subtitle: "킨텍스·송도 등 전 세계 85+ 대회장 동선과 랩을 미리 달립니다."
        )
    ),
    .init(
        slug: "plan-the-full-hyrox-rehearsal",
        sourceName: "iphone-home.png",
        accentHex: 0xFFD84C,
        en: .init(
            tag: "APEX CARBON",
            title: "Plan The Full HYROX Rehearsal",
            subtitle: "Pick an official division, track D-Day readiness and start in one tap."
        ),
        ko: .init(
            tag: "레이스 커맨드 덱",
            title: "HYROX 리허설을 바로 시작하세요",
            subtitle: "공식 디비전과 대회장 D-데이 목표를 확인하고 한 번에 시작합니다."
        )
    ),
    .init(
        slug: "smart-goal-splits-by-venue",
        sourceName: "iphone-goal-setup.png",
        accentHex: 0xFFD84C,
        en: .init(
            tag: "SMART GOALS",
            title: "Venue-Aware Goal Split Budgeter",
            subtitle: "Season 8–9 race benchmarks tuned to your arena's Roxzone."
        ),
        ko: .init(
            tag: "스마트 목표",
            title: "대회장 맞춤 구간 목표 배분",
            subtitle: "시즌 8–9 실제 기록과 경기장 전이 거리를 반영해 목표를 설계합니다."
        )
    ),
    .init(
        slug: "one-big-number-while-you-race",
        sourceName: "iphone-mirror.png",
        accentHex: 0xFFB800,
        en: .init(
            tag: "LIVE",
            title: "One Big Number While You Race",
            subtitle: "Segment time and your gap to goal, readable at a glance."
        ),
        ko: .init(
            tag: "운동 중",
            title: "레이스 중에는 큰 숫자 하나",
            subtitle: "구간 시간과 목표 대비 차이가 한눈에 읽힙니다."
        )
    ),
    .init(
        slug: "see-every-split-against-your-goal",
        sourceName: "iphone-summary.png",
        accentHex: 0xFFD84C,
        en: .init(
            tag: "RESULTS",
            title: "Every Split Against Your Goal",
            subtitle: "Runs and stations, ahead in gold and behind in orange."
        ),
        ko: .init(
            tag: "결과",
            title: "구간마다 목표 대비를 확인",
            subtitle: "러닝과 스테이션을 앞서면 골드, 뒤지면 오렌지로 보여 줍니다."
        )
    ),
    .init(
        slug: "know-where-you-stand",
        sourceName: "iphone-level.png",
        accentHex: 0xFFD84C,
        en: .init(
            tag: "MY LEVEL",
            title: "Know Where You Stand",
            subtitle: "Your percentile against real race results, and where you lose time."
        ),
        ko: .init(
            tag: "내 수준",
            title: "상위 몇 %인지 확인하세요",
            subtitle: "실제 대회 기록과 비교해 순위와 시간을 잃는 구간을 알려 줍니다."
        )
    ),
    .init(
        slug: "plan-goal-time-with-data-backed-splits",
        sourceName: "iphone-pace-planner.png",
        accentHex: 0xFFB800,
        en: .init(
            tag: "PACE PLANNER",
            title: "Goal Splits From Real Race Data",
            subtitle: "Turn a finish time into targets for every run and station."
        ),
        ko: .init(
            tag: "페이스 플래너",
            title: "실제 기록으로 나눈 구간 목표",
            subtitle: "목표 완주 시간을 러닝·스테이션별 목표로 바꿔 줍니다."
        )
    ),
    .init(
        slug: "four-pro-accent-themes",
        sourceName: "iphone-theme.png",
        accentHex: 0xFFD84C,
        en: .init(
            tag: "PRO THEMES",
            title: "APEX CARBON & 4 Pro Themes",
            subtitle: "Customize Volt, Kintex Cyan, Podium Emerald & Nitro Flame."
        ),
        ko: .init(
            tag: "프로 테마",
            title: "APEX CARBON & 4종 프로 테마",
            subtitle: "볼트·킨텍스 시안·포디움 에메랄드·니트로 플레임 테마를 지원합니다."
        )
    )
]

let watchShots: [MarketingShot] = [
    .init(
        slug: "start-hyrox-from-your-wrist",
        sourceName: "watch-home.png",
        accentHex: 0xFFD84C,
        en: .init(
            tag: "ON YOUR WRIST",
            title: "Start HYROX From Your Wrist",
            subtitle: "Presets and your saved sessions, ready to go."
        ),
        ko: .init(
            tag: "손목에서",
            title: "손목에서 바로 시작",
            subtitle: "프리셋과 저장한 세션을 바로 실행합니다."
        )
    ),
    .init(
        slug: "one-timer-and-your-gap-to-goal",
        sourceName: "watch-active.png",
        accentHex: 0xFFB800,
        en: .init(
            tag: "RUN",
            title: "One Timer And Your Gap To Goal",
            subtitle: "Nothing else to read while you run."
        ),
        ko: .init(
            tag: "러닝",
            title: "타이머와 목표 대비만",
            subtitle: "달리는 동안 읽을 것은 이것뿐입니다."
        )
    ),
    .init(
        slug: "stations-at-a-glance",
        sourceName: "watch-station.png",
        accentHex: 0xFFD84C,
        en: .init(
            tag: "STATION",
            title: "Stations At A Glance",
            subtitle: "Gold when you are ahead, orange when you are behind."
        ),
        ko: .init(
            tag: "스테이션",
            title: "스테이션도 한눈에",
            subtitle: "앞서면 골드, 뒤지면 오렌지."
        )
    ),
    .init(
        slug: "review-every-split-right-after-the-finish",
        sourceName: "watch-summary.png",
        accentHex: 0xFFB800,
        en: .init(
            tag: "SUMMARY",
            title: "Review Every Split At The Finish",
            subtitle: "Total time and splits as soon as you stop."
        ),
        ko: .init(
            tag: "결과",
            title: "완주 직후 구간 기록 확인",
            subtitle: "끝나자마자 총 시간과 구간 기록을 봅니다."
        )
    )
]

let targets: [RenderTarget] = [
    .init(folder: "iphone-6_5", family: .iPhone65, width: 1284, height: 2778),
    .init(folder: "play-phone-9_16", family: .playPhone9x16, width: 1440, height: 2560),
    .init(folder: "ipad-13", family: .iPad13, width: 2064, height: 2752),
    .init(folder: "play-tablet-16_9", family: .playTablet16x9, width: 2560, height: 1440),
    .init(folder: "watch-ultra-3", family: .watch(.ultra), width: 422, height: 514),
    .init(folder: "watch-series-11", family: .watch(.seriesModern), width: 416, height: 496),
    .init(folder: "watch-series-9", family: .watch(.seriesModern), width: 396, height: 484),
    .init(folder: "watch-series-6", family: .watch(.seriesModern), width: 368, height: 448),
    .init(folder: "watch-series-3", family: .watch(.seriesClassic), width: 312, height: 390)
]

let fm = FileManager.default
let root = URL(fileURLWithPath: fm.currentDirectoryPath)
let sourcesDir = root.appendingPathComponent("docs/assets/screenshots")
let outputDir = root.appendingPathComponent("build/release-2.1.1/appstore-screenshots")
let playAssetsDir = root.appendingPathComponent("build/release-2.1.1/play-assets")

func color(_ hex: UInt32, alpha: CGFloat = 1.0) -> NSColor {
    let r = CGFloat((hex >> 16) & 0xff) / 255.0
    let g = CGFloat((hex >> 8) & 0xff) / 255.0
    let b = CGFloat(hex & 0xff) / 255.0
    return NSColor(red: r, green: g, blue: b, alpha: alpha)
}

func rectFromTop(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, canvasHeight: CGFloat) -> CGRect {
    CGRect(x: x, y: canvasHeight - y - height, width: width, height: height)
}

func aspectFitRect(source: CGSize, in target: CGRect) -> CGRect {
    guard source.width > 0, source.height > 0 else { return target }
    let scale = min(target.width / source.width, target.height / source.height)
    let width = source.width * scale
    let height = source.height * scale
    return CGRect(
        x: target.midX - width / 2,
        y: target.midY - height / 2,
        width: width,
        height: height
    )
}

func aspectFillRect(source: CGSize, in target: CGRect) -> CGRect {
    guard source.width > 0, source.height > 0 else { return target }
    let scale = max(target.width / source.width, target.height / source.height)
    let width = source.width * scale
    let height = source.height * scale
    return CGRect(
        x: target.midX - width / 2,
        y: target.midY - height / 2,
        width: width,
        height: height
    )
}

func ensureDirectory(_ url: URL) throws {
    try fm.createDirectory(at: url, withIntermediateDirectories: true)
}

func sluggedFileName(index: Int, slug: String) -> String {
    String(format: "%02d-%@.png", index + 1, slug)
}

func attributedStyle(font: NSFont, color: NSColor, alignment: NSTextAlignment, lineSpacing: CGFloat = 0) -> [NSAttributedString.Key: Any] {
    let style = NSMutableParagraphStyle()
    style.alignment = alignment
    style.lineBreakMode = .byWordWrapping
    style.lineSpacing = lineSpacing
    return [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: style
    ]
}

@discardableResult
func drawText(_ string: String, rect: CGRect, attributes: [NSAttributedString.Key: Any]) -> CGFloat {
    let nsString = NSString(string: string)
    let drawOptions: NSString.DrawingOptions = [.usesLineFragmentOrigin, .usesFontLeading]
    let bounds = nsString.boundingRect(with: rect.size, options: drawOptions, attributes: attributes)
    let drawRect = CGRect(x: rect.minX, y: rect.maxY - ceil(bounds.height), width: rect.width, height: ceil(bounds.height))
    nsString.draw(with: drawRect, options: drawOptions, attributes: attributes)
    return ceil(bounds.height)
}

func drawPosterBackground(in canvas: CGRect, accent: NSColor, family: DeviceFamily, variant: Int) {
    color(0x060606).setFill()
    canvas.fill()

    let diagonalPath = NSBezierPath()
    diagonalPath.move(to: CGPoint(x: canvas.minX, y: canvas.height * 0.18))
    diagonalPath.line(to: CGPoint(x: canvas.maxX, y: canvas.height * 0.36))
    diagonalPath.line(to: CGPoint(x: canvas.maxX, y: canvas.height * 0.26))
    diagonalPath.line(to: CGPoint(x: canvas.minX, y: canvas.height * 0.08))
    diagonalPath.close()
    color(0xFFFFFF, alpha: 0.035).setFill()
    diagonalPath.fill()

    let glowCenter: CGPoint
    let glowRadius: CGFloat
    switch family {
    case .iPhone65, .playPhone9x16:
        glowCenter = CGPoint(x: canvas.width * (variant == 2 ? 0.68 : 0.76), y: canvas.height * 0.83)
        glowRadius = canvas.width * 0.82
    case .iPad13, .playTablet16x9:
        glowCenter = CGPoint(x: canvas.width * 0.78, y: canvas.height * 0.81)
        glowRadius = canvas.width * 0.64
    case .watch:
        glowCenter = CGPoint(x: canvas.width * 0.52, y: canvas.height * 0.84)
        glowRadius = canvas.width * 0.58
    }

    let glow = NSGradient(colors: [accent.withAlphaComponent(0.28), accent.withAlphaComponent(0.0)])!
    glow.draw(fromCenter: glowCenter, radius: 0, toCenter: glowCenter, radius: glowRadius, options: [])

    let haze = NSBezierPath(ovalIn: CGRect(
        x: canvas.width * 0.18,
        y: canvas.height * 0.54,
        width: canvas.width * 0.76,
        height: canvas.width * 0.76
    ))
    color(0xFFFFFF, alpha: 0.015).setFill()
    haze.fill()

    let border = NSBezierPath(roundedRect: canvas.insetBy(dx: 1, dy: 1), xRadius: canvas.width * 0.025, yRadius: canvas.width * 0.025)
    color(0xFFFFFF, alpha: 0.04).setStroke()
    border.lineWidth = 2
    border.stroke()
}

func drawHeader(copy: LocalizedCopy, accent: NSColor, canvas: CGRect, family: DeviceFamily) {
    let isWatch: Bool
    switch family {
    case .watch:
        isWatch = true
    default:
        isWatch = false
    }

    let width = canvas.width
    let height = canvas.height

    let safeX: CGFloat
    let textWidth: CGFloat
    let alignment: NSTextAlignment
    switch family {
    case .watch:
        safeX = width * 0.08
        textWidth = width * 0.84
        alignment = .center
    case .iPad13:
        safeX = width * 0.08
        textWidth = width * 0.36
        alignment = .left
    case .playTablet16x9:
        safeX = width * 0.07
        textWidth = width * 0.44
        alignment = .left
    case .iPhone65, .playPhone9x16:
        safeX = width * 0.09
        textWidth = width * 0.80
        alignment = .left
    }

    let eyebrowFontSize = min(width, height) * (isWatch ? 0.042 : 0.030)
    let titleMultiplier: CGFloat
    let subtitleMultiplier: CGFloat
    switch family {
    case .watch:
        titleMultiplier = 0.072
        subtitleMultiplier = 0.027
    case .iPad13:
        titleMultiplier = 0.058
        subtitleMultiplier = 0.023
    case .playTablet16x9:
        titleMultiplier = 0.064
        subtitleMultiplier = 0.026
    case .iPhone65, .playPhone9x16:
        titleMultiplier = 0.049
        subtitleMultiplier = 0.021
    }
    let titleFontSize = min(width, height) * titleMultiplier
    let subtitleFontSize = min(width, height) * subtitleMultiplier

    let brandRect = rectFromTop(
        x: safeX,
        y: height * (isWatch ? 0.028 : 0.03),
        width: textWidth,
        height: eyebrowFontSize * 1.25,
        canvasHeight: height
    )

    _ = drawText(
        "HYROX SIM",
        rect: brandRect,
        attributes: attributedStyle(
            font: NSFont.systemFont(ofSize: eyebrowFontSize * 0.96, weight: .semibold),
            color: color(0xFFFFFF, alpha: 0.58),
            alignment: alignment
        )
    )

    let eyebrowRect = rectFromTop(
        x: safeX,
        y: height * (isWatch ? 0.068 : 0.072),
        width: textWidth,
        height: eyebrowFontSize * 1.6,
        canvasHeight: height
    )

    let tagFont = NSFont.systemFont(ofSize: eyebrowFontSize, weight: .bold)
    let tagAttributes = attributedStyle(
        font: tagFont,
        color: accent,
        alignment: .center
    )
    let measuredTagWidth = ceil((copy.tag as NSString).size(withAttributes: tagAttributes).width)
    let pillHeight = eyebrowRect.height
    let pillHorizontalPad = pillHeight * 0.45
    let pillWidth = min(textWidth, max(eyebrowRect.width * 0.22, measuredTagWidth + pillHorizontalPad * 2))
    let pillRect = alignment == .center
        ? CGRect(x: canvas.midX - pillWidth / 2, y: eyebrowRect.minY, width: pillWidth, height: pillHeight)
        : CGRect(x: eyebrowRect.minX, y: eyebrowRect.minY, width: pillWidth, height: pillHeight)

    let pillPath = NSBezierPath(roundedRect: pillRect, xRadius: pillHeight / 2, yRadius: pillHeight / 2)
    accent.withAlphaComponent(0.18).setFill()
    pillPath.fill()
    accent.withAlphaComponent(0.85).setStroke()
    pillPath.lineWidth = max(1.5, pillHeight * 0.06)
    pillPath.stroke()

    _ = drawText(
        copy.tag,
        rect: pillRect.insetBy(dx: pillHorizontalPad, dy: pillHeight * 0.18),
        attributes: tagAttributes
    )

    let titleTop: CGFloat
    switch family {
    case .watch:
        titleTop = height * 0.13
    case .iPad13:
        titleTop = height * 0.13
    case .playTablet16x9:
        titleTop = height * 0.18
    case .iPhone65, .playPhone9x16:
        titleTop = height * 0.135
    }
    let titleHeight: CGFloat
    switch family {
    case .watch:
        titleHeight = height * 0.16
    case .iPad13:
        titleHeight = height * 0.16
    case .playTablet16x9:
        titleHeight = height * 0.24
    case .iPhone65, .playPhone9x16:
        titleHeight = height * 0.135
    }

    let titleRect = rectFromTop(
        x: safeX,
        y: titleTop,
        width: textWidth,
        height: titleHeight,
        canvasHeight: height
    )

    let subtitleGap: CGFloat
    switch family {
    case .watch:
        subtitleGap = height * 0.008
    case .iPad13, .playTablet16x9:
        subtitleGap = height * 0.008
    case .iPhone65, .playPhone9x16:
        subtitleGap = height * 0.008
    }
    let subtitleTop = titleTop + titleRect.height + subtitleGap
    let subtitleHeight: CGFloat
    switch family {
    case .watch:
        subtitleHeight = height * 0.075
    case .iPad13:
        subtitleHeight = height * 0.072
    case .playTablet16x9:
        subtitleHeight = height * 0.14
    case .iPhone65, .playPhone9x16:
        subtitleHeight = height * 0.06
    }
    let subtitleRect = rectFromTop(
        x: safeX,
        y: subtitleTop,
        width: textWidth,
        height: subtitleHeight,
        canvasHeight: height
    )

    _ = drawText(
        copy.title,
        rect: titleRect,
        attributes: attributedStyle(
            font: NSFont.systemFont(ofSize: titleFontSize, weight: .bold),
            color: .white,
            alignment: alignment,
            lineSpacing: titleFontSize * 0.12
        )
    )

    _ = drawText(
        copy.subtitle,
        rect: subtitleRect,
        attributes: attributedStyle(
            font: NSFont.systemFont(ofSize: subtitleFontSize, weight: .medium),
            color: color(0xD0D2D6, alpha: 0.92),
            alignment: alignment,
            lineSpacing: subtitleFontSize * 0.22
        )
    )
}

func drawImage(_ image: NSImage, in rect: CGRect, clippingPath: NSBezierPath, fitMode: (CGSize, CGRect) -> CGRect, screenBackground: NSColor = color(0x020202)) {
    screenBackground.setFill()
    clippingPath.fill()

    NSGraphicsContext.saveGraphicsState()
    clippingPath.addClip()
    let drawRect = fitMode(image.size, rect)
    image.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
    NSGraphicsContext.restoreGraphicsState()
}

func drawPhoneFrame(in rect: CGRect, screenshot: NSImage) {
    guard let ctx = NSGraphicsContext.current?.cgContext else { return }

    let outer = NSBezierPath(roundedRect: rect, xRadius: rect.width * 0.12, yRadius: rect.width * 0.12)
    let outerCg = outer.cgPath
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -rect.width * 0.02), blur: rect.width * 0.08, color: color(0x000000, alpha: 0.42).cgColor)
    ctx.addPath(outerCg)
    ctx.setFillColor(color(0x121315).cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    NSGraphicsContext.saveGraphicsState()
    outer.addClip()
    let frameGradient = NSGradient(colors: [color(0x2A2D31), color(0x0A0B0C)])!
    frameGradient.draw(in: rect, angle: 90)
    NSGraphicsContext.restoreGraphicsState()

    color(0xFFFFFF, alpha: 0.08).setStroke()
    outer.lineWidth = max(2, rect.width * 0.004)
    outer.stroke()

    let screenRect = rect.insetBy(dx: rect.width * 0.04, dy: rect.width * 0.04)
    let screen = NSBezierPath(roundedRect: screenRect, xRadius: rect.width * 0.085, yRadius: rect.width * 0.085)
    drawImage(screenshot, in: screenRect, clippingPath: screen, fitMode: aspectFitRect)

    let speakerRect = CGRect(
        x: rect.midX - rect.width * 0.11,
        y: rect.maxY - rect.width * 0.055,
        width: rect.width * 0.22,
        height: rect.width * 0.018
    )
    let speaker = NSBezierPath(roundedRect: speakerRect, xRadius: speakerRect.height / 2, yRadius: speakerRect.height / 2)
    color(0x1F2124).setFill()
    speaker.fill()
}

func drawIPadFrame(in rect: CGRect, screenshot: NSImage) {
    guard let ctx = NSGraphicsContext.current?.cgContext else { return }

    let outer = NSBezierPath(roundedRect: rect, xRadius: rect.width * 0.06, yRadius: rect.width * 0.06)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -rect.width * 0.018), blur: rect.width * 0.05, color: color(0x000000, alpha: 0.34).cgColor)
    ctx.addPath(outer.cgPath)
    ctx.setFillColor(color(0x16181B).cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    NSGraphicsContext.saveGraphicsState()
    outer.addClip()
    let frameGradient = NSGradient(colors: [color(0x23262A), color(0x090A0B)])!
    frameGradient.draw(in: rect, angle: 90)
    NSGraphicsContext.restoreGraphicsState()

    color(0xFFFFFF, alpha: 0.08).setStroke()
    outer.lineWidth = max(2, rect.width * 0.003)
    outer.stroke()

    let screenRect = rect.insetBy(dx: rect.width * 0.028, dy: rect.width * 0.028)
    let screen = NSBezierPath(roundedRect: screenRect, xRadius: rect.width * 0.035, yRadius: rect.width * 0.035)
    drawImage(screenshot, in: screenRect, clippingPath: screen, fitMode: aspectFitRect, screenBackground: color(0x030303))

    let cameraRect = CGRect(x: rect.midX - rect.width * 0.012, y: rect.maxY - rect.width * 0.03, width: rect.width * 0.024, height: rect.width * 0.024)
    let camera = NSBezierPath(ovalIn: cameraRect)
    color(0x202327).setFill()
    camera.fill()
    color(0x0A0C0F).setStroke()
    camera.lineWidth = max(1.5, rect.width * 0.002)
    camera.stroke()
}

func drawWatchFrame(in rect: CGRect, screenshot: NSImage, style: WatchStyle) {
    guard let ctx = NSGraphicsContext.current?.cgContext else { return }

    let outerRadius: CGFloat
    let inset: CGFloat
    switch style {
    case .ultra:
        outerRadius = rect.width * 0.2
        inset = rect.width * 0.105
    case .seriesModern:
        outerRadius = rect.width * 0.28
        inset = rect.width * 0.11
    case .seriesClassic:
        outerRadius = rect.width * 0.30
        inset = rect.width * 0.12
    }

    let outer = NSBezierPath(roundedRect: rect, xRadius: outerRadius, yRadius: outerRadius)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -rect.width * 0.03), blur: rect.width * 0.11, color: color(0x000000, alpha: 0.36).cgColor)
    ctx.addPath(outer.cgPath)
    ctx.setFillColor(color(0x121417).cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    if style == .ultra {
        let leftAction = NSBezierPath(roundedRect: CGRect(x: rect.minX - rect.width * 0.038, y: rect.midY - rect.height * 0.11, width: rect.width * 0.05, height: rect.height * 0.22), xRadius: rect.width * 0.02, yRadius: rect.width * 0.02)
        color(0xF78B1F).setFill()
        leftAction.fill()
    }

    let buttonRect = CGRect(x: rect.maxX - rect.width * 0.008, y: rect.midY + rect.height * 0.08, width: rect.width * 0.04, height: rect.height * 0.16)
    let button = NSBezierPath(roundedRect: buttonRect, xRadius: buttonRect.width / 2, yRadius: buttonRect.width / 2)
    color(0x202327).setFill()
    button.fill()

    let crownRect = CGRect(x: rect.maxX - rect.width * 0.028, y: rect.midY - rect.width * 0.08, width: rect.width * 0.085, height: rect.width * 0.085)
    let crown = NSBezierPath(ovalIn: crownRect)
    color(0x383C40).setFill()
    crown.fill()

    NSGraphicsContext.saveGraphicsState()
    outer.addClip()
    let frameGradient = NSGradient(colors: [color(0x282B30), color(0x0A0B0D)])!
    frameGradient.draw(in: rect, angle: 90)
    NSGraphicsContext.restoreGraphicsState()

    color(0xFFFFFF, alpha: 0.08).setStroke()
    outer.lineWidth = max(1.5, rect.width * 0.006)
    outer.stroke()

    let screenRect = rect.insetBy(dx: inset, dy: inset * (style == .ultra ? 0.95 : 1.0))
    let screenRadius = screenRect.width * (style == .ultra ? 0.18 : 0.24)
    let screen = NSBezierPath(roundedRect: screenRect, xRadius: screenRadius, yRadius: screenRadius)
    drawImage(screenshot, in: screenRect, clippingPath: screen, fitMode: aspectFillRect)
}

func renderShot(target: RenderTarget, shot: MarketingShot, copy: LocalizedCopy, screenshot: NSImage, index: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: target.width,
        pixelsHigh: target.height,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: target.width, height: target.height)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let canvas = CGRect(x: 0, y: 0, width: CGFloat(target.width), height: CGFloat(target.height))
    let accent = color(shot.accentHex)
    drawPosterBackground(in: canvas, accent: accent, family: target.family, variant: index)
    drawHeader(copy: copy, accent: accent, canvas: canvas, family: target.family)

    switch target.family {
    case .iPhone65:
        let bodyWidth = canvas.width * 0.53
        let bodyHeight = bodyWidth * 2.06
        let bodyRect = rectFromTop(
            x: canvas.midX - bodyWidth / 2,
            y: canvas.height * 0.41,
            width: bodyWidth,
            height: bodyHeight,
            canvasHeight: canvas.height
        )
        drawPhoneFrame(in: bodyRect, screenshot: screenshot)
    case .playPhone9x16:
        let bodyWidth = canvas.width * 0.48
        let bodyHeight = bodyWidth * 2.06
        let bodyRect = rectFromTop(
            x: canvas.midX - bodyWidth / 2,
            y: canvas.height * 0.385,
            width: bodyWidth,
            height: bodyHeight,
            canvasHeight: canvas.height
        )
        drawPhoneFrame(in: bodyRect, screenshot: screenshot)
    case .iPad13:
        let bodyWidth = canvas.width * 0.42
        let bodyHeight = bodyWidth * 1.34
        let bodyRect = rectFromTop(
            x: canvas.width - bodyWidth - canvas.width * 0.08,
            y: canvas.height * 0.23,
            width: bodyWidth,
            height: bodyHeight,
            canvasHeight: canvas.height
        )
        drawIPadFrame(in: bodyRect, screenshot: screenshot)
    case .playTablet16x9:
        let bodyHeight = canvas.height * 0.84
        let bodyWidth = bodyHeight / 1.38
        let bodyRect = rectFromTop(
            x: canvas.width - bodyWidth - canvas.width * 0.09,
            y: canvas.height * 0.08,
            width: bodyWidth,
            height: bodyHeight,
            canvasHeight: canvas.height
        )
        drawIPadFrame(in: bodyRect, screenshot: screenshot)
    case .watch(let style):
        let bodyWidth: CGFloat
        let topOffset: CGFloat
        switch style {
        case .ultra:
            bodyWidth = canvas.width * 0.55
            topOffset = canvas.height * 0.465
        case .seriesModern:
            bodyWidth = canvas.width * 0.52
            topOffset = canvas.height * 0.49
        case .seriesClassic:
            bodyWidth = canvas.width * 0.50
            topOffset = canvas.height * 0.50
        }
        let bodyHeight = bodyWidth * (style == .ultra ? 1.11 : 1.16)
        let bodyRect = rectFromTop(
            x: canvas.midX - bodyWidth / 2,
            y: topOffset,
            width: bodyWidth,
            height: bodyHeight,
            canvasHeight: canvas.height
        )
        drawWatchFrame(in: bodyRect, screenshot: screenshot, style: style)
    }

    NSGraphicsContext.restoreGraphicsState()

    guard let srcCG = rep.cgImage else {
        fatalError("Failed to get CGImage from bitmap rep")
    }
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let rgbCtx = CGContext(
        data: nil,
        width: target.width,
        height: target.height,
        bitsPerComponent: 8,
        bytesPerRow: target.width * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else {
        fatalError("Failed to create opaque RGB CGContext")
    }
    rgbCtx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
    rgbCtx.fill(CGRect(x: 0, y: 0, width: target.width, height: target.height))
    rgbCtx.draw(srcCG, in: CGRect(x: 0, y: 0, width: target.width, height: target.height))
    guard let opaqueCG = rgbCtx.makeImage() else {
        fatalError("Failed to make opaque CGImage")
    }
    let outData = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(outData, UTType.png.identifier as CFString, 1, nil) else {
        fatalError("Failed to create CGImageDestination")
    }
    CGImageDestinationAddImage(dest, opaqueCG, nil)
    guard CGImageDestinationFinalize(dest) else {
        fatalError("Failed to finalize PNG data")
    }
    return outData as Data
}

func contactSheet(imageURLs: [URL], outputURL: URL, columns: Int, tileSize: CGSize, background: NSColor) throws {
    let rows = Int(ceil(Double(imageURLs.count) / Double(columns)))
    let width = Int(CGFloat(columns) * tileSize.width)
    let height = Int(CGFloat(rows) * tileSize.height)

    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: width,
        pixelsHigh: height,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    background.setFill()
    CGRect(x: 0, y: 0, width: width, height: height).fill()

    for (index, url) in imageURLs.enumerated() {
        guard let image = NSImage(contentsOf: url) else { continue }
        let row = index / columns
        let column = index % columns
        let frame = CGRect(
            x: CGFloat(column) * tileSize.width,
            y: CGFloat(height) - CGFloat(row + 1) * tileSize.height,
            width: tileSize.width,
            height: tileSize.height
        ).insetBy(dx: tileSize.width * 0.04, dy: tileSize.height * 0.04)
        image.draw(in: frame, from: .zero, operation: .sourceOver, fraction: 1.0)
    }

    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: outputURL)
}

var sourceCache: [String: NSImage] = [:]

func sourceImage(named name: String, locale: String) -> NSImage {
    let cacheKey = "\(locale)/\(name)"
    if let image = sourceCache[cacheKey] { return image }
    let localizedURL = sourcesDir.appendingPathComponent(locale).appendingPathComponent(name)
    let fallbackURL = sourcesDir.appendingPathComponent(name)
    let url = fm.fileExists(atPath: localizedURL.path) ? localizedURL : fallbackURL
    guard let image = NSImage(contentsOf: url) else {
        fatalError("Missing source screenshot: \(url.path)")
    }
    sourceCache[cacheKey] = image
    return image
}

try ensureDirectory(outputDir)

for locale in ["en", "ko"] {
    let localeDir = outputDir.appendingPathComponent(locale)
    try ensureDirectory(localeDir)

    for target in targets {
        let targetDir = localeDir.appendingPathComponent(target.folder)
        try ensureDirectory(targetDir)

        let shots: [MarketingShot]
        switch target.family {
        case .iPhone65, .playPhone9x16, .iPad13, .playTablet16x9:
            shots = phoneShots
        case .watch:
            shots = watchShots
        }

        for (index, shot) in shots.enumerated() {
            let copy = locale == "ko" ? shot.ko : shot.en
            let screenshot = sourceImage(named: shot.sourceName, locale: locale)
            let data = renderShot(target: target, shot: shot, copy: copy, screenshot: screenshot, index: index)
            let fileURL = targetDir.appendingPathComponent(sluggedFileName(index: index, slug: shot.slug))
            try data.write(to: fileURL)
            print("Wrote \(fileURL.path)")
        }
    }
}

let previewDir = outputDir.appendingPathComponent("previews")
try ensureDirectory(previewDir)

let previewTargets = [
    ("en", "iphone-6_5", 3, CGSize(width: 380, height: 822)),
    ("ko", "iphone-6_5", 3, CGSize(width: 380, height: 822)),
    ("en", "ipad-13", 3, CGSize(width: 420, height: 560)),
    ("ko", "ipad-13", 3, CGSize(width: 420, height: 560)),
    ("en", "watch-series-11", 2, CGSize(width: 300, height: 358)),
    ("ko", "watch-series-11", 2, CGSize(width: 300, height: 358))
]

for (locale, folder, columns, tileSize) in previewTargets {
    let sourceFolder = outputDir.appendingPathComponent(locale).appendingPathComponent(folder)
    let imageURLs = try fm.contentsOfDirectory(at: sourceFolder, includingPropertiesForKeys: nil)
        .filter { $0.pathExtension.lowercased() == "png" }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
    let previewURL = previewDir.appendingPathComponent("\(locale)-\(folder)-contact-sheet.png")
    try contactSheet(imageURLs: imageURLs, outputURL: previewURL, columns: columns, tileSize: tileSize, background: color(0x080808))
    print("Wrote \(previewURL.path)")
}

let playMappings: [(src: URL, dst: URL)] = [
    (outputDir.appendingPathComponent("en/play-phone-9_16"), playAssetsDir.appendingPathComponent("phone-en")),
    (outputDir.appendingPathComponent("ko/play-phone-9_16"), playAssetsDir.appendingPathComponent("phone-ko")),
    (outputDir.appendingPathComponent("en/play-tablet-16_9"), playAssetsDir.appendingPathComponent("tablet-en")),
    (outputDir.appendingPathComponent("ko/play-tablet-16_9"), playAssetsDir.appendingPathComponent("tablet-ko"))
]

for mapping in playMappings {
    try ensureDirectory(mapping.dst)
    let existing = try fm.contentsOfDirectory(at: mapping.dst, includingPropertiesForKeys: nil)
    for item in existing where item.pathExtension.lowercased() == "png" {
        try? fm.removeItem(at: item)
    }
    let files = try fm.contentsOfDirectory(at: mapping.src, includingPropertiesForKeys: nil)
        .filter { $0.pathExtension.lowercased() == "png" }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
    for file in files {
        let dest = mapping.dst.appendingPathComponent(file.lastPathComponent)
        try fm.copyItem(at: file, to: dest)
    }
    print("Copied \(files.count) files to \(mapping.dst.path)")
}
