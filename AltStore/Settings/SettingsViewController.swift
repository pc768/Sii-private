
//
//  SettingsViewController.swift
//  AltStore
//

@preconcurrency import UIKit
import SwiftUI
#if !os(tvOS)
import MessageUI
#endif
import Intents
#if !os(tvOS)
import IntentsUI
#endif

import SemanticVersion
import SideSign
import UniformTypeIdentifiers
@preconcurrency import Minimuxer
import MinimuxerCommon
import Combine

// MARK: - Quản lý Chế độ Giao diện (Tự động / Sáng / Tối)
private enum SettingsAppearanceMode: Int, CaseIterable {
    case system = 0
    case light = 1
    case dark = 2

    private static let defaultsKey = "com.sidestore.settings.appearanceMode"

    static var current: SettingsAppearanceMode {
        get {
            let raw = UserDefaults.standard.integer(forKey: defaultsKey)
            return SettingsAppearanceMode(rawValue: raw) ?? .system
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: defaultsKey)
            if Thread.isMainThread {
                MainActor.assumeIsolated {
                    applyToAllWindows(newValue, animated: true)
                }
            } else {
                Task { @MainActor in
                    applyToAllWindows(newValue, animated: true)
                }
            }
        }
    }

    var title: String {
        switch self {
        case .system: return "Tự động"
        case .light: return "Sáng"
        case .dark: return "Tối"
        }
    }

    var badgeText: String {
        switch self {
        case .system: return "Theo hệ thống"
        case .light: return "Luôn Sáng"
        case .dark: return "Luôn Tối"
        }
    }

    var symbolName: String {
        switch self {
        case .system: return "iphone.gen3"
        case .light: return "sun.max.fill"
        case .dark: return "moon.stars.fill"
        }
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }

    var swiftUIColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    @MainActor
    static func applyToAllWindows(_ mode: SettingsAppearanceMode = Self.current, animated: Bool = false) {
        let style = mode.interfaceStyle
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }

        for window in windows {
            if animated {
                UIView.transition(with: window, duration: 0.28, options: [.transitionCrossDissolve, .allowAnimatedContent]) {
                    window.overrideUserInterfaceStyle = style
                }
            } else {
                window.overrideUserInterfaceStyle = style
            }
        }
    }
}

// MARK: - Bảng màu Động thông minh (Light Sky Pastel & Dark Midnight Slate)
private struct CSSTheme {
    private static func dynamicColor(light: UIColor, dark: UIColor) -> UIColor {
        return UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        }
    }

    // Màu chữ luôn trắng tinh (dùng trên nền Hero hoặc nút màu đậm)
    static let alwaysWhite = UIColor.white

    // Nền thẻ chính (Sáng: Trắng tinh | Tối: Xám xanh đêm nổi khối)
    static let white = dynamicColor(
        light: .white,
        dark: UIColor(red: 27/255, green: 31/255, blue: 48/255, alpha: 1.0)
    )

    // Chữ chính (Sáng: Đen sắc nét | Tối: Trắng ngà dịu mắt)
    static let pureBlack = dynamicColor(
        light: UIColor(red: 15/255, green: 20/255, blue: 32/255, alpha: 1.0),
        dark: UIColor(red: 243/255, green: 246/255, blue: 252/255, alpha: 1.0)
    )

    // Chữ phụ
    static let mutedText = dynamicColor(
        light: UIColor(red: 82/255, green: 92/255, blue: 112/255, alpha: 1.0),
        dark: UIColor(red: 175/255, green: 186/255, blue: 210/255, alpha: 1.0)
    )

    // Nền hàng con bên trong
    static let light = dynamicColor(
        light: UIColor(red: 245/255, green: 248/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 36/255, green: 42/255, blue: 62/255, alpha: 1.0)
    )

    // Viền thẻ ngoài & trong
    static let border = dynamicColor(
        light: UIColor(red: 220/255, green: 226/255, blue: 236/255, alpha: 1.0),
        dark: UIColor(white: 1.0, alpha: 0.11)
    )

    static let innerBorder = dynamicColor(
        light: UIColor(red: 222/255, green: 229/255, blue: 240/255, alpha: 1.0),
        dark: UIColor(white: 1.0, alpha: 0.09)
    )

    // Các màu nhấn được tinh chỉnh độ tươi cho cả nền Sáng và Tối
    static let blue = dynamicColor(
        light: UIColor(red: 0/255, green: 122/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 64/255, green: 156/255, blue: 255/255, alpha: 1.0)
    )
    static let purple = dynamicColor(
        light: UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 1.0),
        dark: UIColor(red: 162/255, green: 120/255, blue: 248/255, alpha: 1.0)
    )
    static let indigo = dynamicColor(
        light: UIColor(red: 88/255, green: 86/255, blue: 214/255, alpha: 1.0),
        dark: UIColor(red: 130/255, green: 128/255, blue: 255/255, alpha: 1.0)
    )
    static let teal = dynamicColor(
        light: UIColor(red: 20/255, green: 155/255, blue: 178/255, alpha: 1.0),
        dark: UIColor(red: 52/255, green: 205/255, blue: 228/255, alpha: 1.0)
    )
    static let orange = dynamicColor(
        light: UIColor(red: 245/255, green: 122/255, blue: 16/255, alpha: 1.0),
        dark: UIColor(red: 255/255, green: 154/255, blue: 56/255, alpha: 1.0)
    )
    static let green = dynamicColor(
        light: UIColor(red: 36/255, green: 162/255, blue: 68/255, alpha: 1.0),
        dark: UIColor(red: 56/255, green: 212/255, blue: 96/255, alpha: 1.0)
    )
    static let red = dynamicColor(
        light: UIColor(red: 220/255, green: 53/255, blue: 69/255, alpha: 1.0),
        dark: UIColor(red: 255/255, green: 88/255, blue: 104/255, alpha: 1.0)
    )
    static let magenta = dynamicColor(
        light: UIColor(red: 228/255, green: 30/255, blue: 99/255, alpha: 1.0),
        dark: UIColor(red: 255/255, green: 82/255, blue: 142/255, alpha: 1.0)
    )
    static let dark = pureBlack

    // Nền chuyển sắc toàn trang
    static let bgGradientStartColor = dynamicColor(
        light: UIColor(red: 243/255, green: 226/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 17/255, green: 19/255, blue: 31/255, alpha: 1.0)
    )
    static let bgGradientEndColor = dynamicColor(
        light: UIColor(red: 224/255, green: 246/255, blue: 255/255, alpha: 1.0),
        dark: UIColor(red: 12/255, green: 23/255, blue: 38/255, alpha: 1.0)
    )

    static let heroStartColor = dynamicColor(
        light: UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.95),
        dark: UIColor(red: 22/255, green: 106/255, blue: 228/255, alpha: 0.92)
    )
    static let heroEndColor = dynamicColor(
        light: UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 0.92),
        dark: UIColor(red: 98/255, green: 54/255, blue: 184/255, alpha: 0.90)
    )

    static let cardShadowColor = dynamicColor(
        light: UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 1.0),
        dark: UIColor.black
    )

    static func cg(_ color: UIColor, for traits: UITraitCollection) -> CGColor {
        return color.resolvedColor(with: traits).cgColor
    }

    static let cornerRadius: CGFloat = 18.0
    static let innerCornerRadius: CGFloat = 14.0

    // SwiftUI Dynamic Colors
    static let suiPrimary = SwiftUI.Color(uiColor: blue)
    static let suiSecondary = SwiftUI.Color(uiColor: purple)
    static let suiGreen = SwiftUI.Color(uiColor: green)
    static let suiRed = SwiftUI.Color(uiColor: red)
    static let suiPureBlack = SwiftUI.Color(uiColor: pureBlack)
    static let suiMutedText = SwiftUI.Color(uiColor: mutedText)
    static let suiCardBackground = SwiftUI.Color(uiColor: white)
    static let suiInnerRowBackground = SwiftUI.Color(uiColor: light)
    static let suiBorder = SwiftUI.Color(uiColor: border)
    static let suiInnerBorder = SwiftUI.Color(uiColor: innerBorder)

    static var suiPageGradient: LinearGradient {
        LinearGradient(
            colors: [
                SwiftUI.Color(uiColor: bgGradientStartColor),
                SwiftUI.Color(uiColor: bgGradientEndColor)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

private final class CSSGradientBackgroundView: UIView {
    override class var layerClass: AnyClass {
        return CAGradientLayer.self
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupGradient()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupGradient()
    }

    func refreshGradientColors() {
        guard let gradientLayer = self.layer as? CAGradientLayer else { return }
        gradientLayer.colors = [
            CSSTheme.cg(CSSTheme.bgGradientStartColor, for: traitCollection),
            CSSTheme.cg(CSSTheme.bgGradientEndColor, for: traitCollection)
        ]
    }

    private func setupGradient() {
        guard let gradientLayer = self.layer as? CAGradientLayer else { return }
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        refreshGradientColors()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.hasDifferentColorAppearance(comparedTo: traitCollection) == true {
            refreshGradientColors()
        }
    }
}

// MARK: - Cell Chọn Giao Diện Hiển Thị (3 Lựa chọn: Tự động / Sáng / Tối)
private final class AppearanceSelectorTableViewCell: UITableViewCell {
    static let reuseIdentifier = "AppearanceSelectorTableViewCell"

    var onSelectMode: ((SettingsAppearanceMode) -> Void)?

    private let cardView = UIView()
    private let descriptionLabel = UILabel()
    private let buttonsStack = UIStackView()
    private var optionButtons: [SettingsAppearanceMode: UIButton] = [:]

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        cardView.translatesAutoresizingMaskIntoConstraints = false
        cardView.backgroundColor = CSSTheme.white
        cardView.layer.cornerRadius = CSSTheme.cornerRadius
        cardView.layer.cornerCurve = .continuous
        cardView.layer.borderWidth = 1.1
        contentView.addSubview(cardView)

        let iconBadge = UIView()
        iconBadge.translatesAutoresizingMaskIntoConstraints = false
        iconBadge.backgroundColor = CSSTheme.indigo.withAlphaComponent(0.14)
        iconBadge.layer.cornerRadius = 8
        iconBadge.layer.borderWidth = 1.0
        iconBadge.layer.borderColor = CSSTheme.indigo.withAlphaComponent(0.28).cgColor
        iconBadge.tag = 5101

        let iconView = UIImageView()
        iconView.translatesAutoresizingMaskIntoConstraints = false
        let symCfg = UIImage.SymbolConfiguration(pointSize: 13.5, weight: .bold)
        iconView.image = UIImage(systemName: "circle.lefthalf.filled", withConfiguration: symCfg)
        iconView.tintColor = CSSTheme.indigo
        iconBadge.addSubview(iconView)

        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.text = "Chế độ màu sắc ứng dụng"
        descriptionLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        descriptionLabel.textColor = CSSTheme.pureBlack

        let topRow = UIStackView(arrangedSubviews: [iconBadge, descriptionLabel])
        topRow.translatesAutoresizingMaskIntoConstraints = false
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 10

        buttonsStack.translatesAutoresizingMaskIntoConstraints = false
        buttonsStack.axis = .horizontal
        buttonsStack.distribution = .fillEqually
        buttonsStack.spacing = 8

        for mode in SettingsAppearanceMode.allCases {
            let btn = UIButton(type: .system)
            btn.tag = mode.rawValue
            btn.translatesAutoresizingMaskIntoConstraints = false
            btn.layer.cornerRadius = 12.5
            btn.layer.cornerCurve = .continuous
            btn.layer.borderWidth = 1.15
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 13.5, weight: .bold)
            btn.addTarget(self, action: #selector(modeButtonTapped(_:)), for: .touchUpInside)
            optionButtons[mode] = btn
            buttonsStack.addArrangedSubview(btn)
        }

        cardView.addSubview(topRow)
        cardView.addSubview(buttonsStack)

        NSLayoutConstraint.activate([
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 2),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -2),

            iconBadge.widthAnchor.constraint(equalToConstant: 28),
            iconBadge.heightAnchor.constraint(equalToConstant: 28),
            iconView.centerXAnchor.constraint(equalTo: iconBadge.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBadge.centerYAnchor),

            topRow.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            topRow.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            topRow.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -14),

            buttonsStack.topAnchor.constraint(equalTo: topRow.bottomAnchor, constant: 11),
            buttonsStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 12),
            buttonsStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            buttonsStack.heightAnchor.constraint(equalToConstant: 40),
            buttonsStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -12)
        ])

        refreshAppearance(selected: SettingsAppearanceMode.current)
    }

    @objc private func modeButtonTapped(_ sender: UIButton) {
        guard let mode = SettingsAppearanceMode(rawValue: sender.tag) else { return }
        #if !os(tvOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
        UIView.animate(withDuration: 0.16, delay: 0, options: [.curveEaseOut]) {
            sender.transform = CGAffineTransform(scaleX: 0.96, y: 0.96)
        } completion: { _ in
            UIView.animate(withDuration: 0.22, delay: 0, usingSpringWithDamping: 0.65, initialSpringVelocity: 0.5) {
                sender.transform = .identity
            }
        }
        refreshAppearance(selected: mode)
        onSelectMode?(mode)
    }

    func refreshAppearance(selected: SettingsAppearanceMode) {
        let isDark = (traitCollection.userInterfaceStyle == .dark)
        cardView.backgroundColor = CSSTheme.white
        cardView.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        cardView.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadowColor, for: traitCollection)
        cardView.layer.shadowOffset = CGSize(width: 0, height: 5)
        cardView.layer.shadowRadius = 12
        cardView.layer.shadowOpacity = isDark ? 0.28 : 0.08

        if let badge = cardView.viewWithTag(5101) {
            badge.backgroundColor = CSSTheme.indigo.withAlphaComponent(0.15)
            badge.layer.borderColor = CSSTheme.cg(CSSTheme.indigo.withAlphaComponent(0.32), for: traitCollection)
        }
        descriptionLabel.textColor = CSSTheme.pureBlack

        for (mode, btn) in optionButtons {
            let isSelected = (mode == selected)
            let symConfig = UIImage.SymbolConfiguration(pointSize: 12.5, weight: .bold)
            let image = UIImage(systemName: mode.symbolName, withConfiguration: symConfig)
            btn.setImage(image, for: .normal)
            btn.setTitle("  \(mode.title)", for: .normal)

            let activeTint: UIColor = {
                switch mode {
                case .system: return CSSTheme.blue
                case .light: return CSSTheme.orange
                case .dark: return CSSTheme.purple
                }
            }()

            if isSelected {
                btn.backgroundColor = activeTint
                btn.tintColor = CSSTheme.alwaysWhite
                btn.setTitleColor(CSSTheme.alwaysWhite, for: .normal)
                btn.layer.borderColor = CSSTheme.cg(activeTint, for: traitCollection)
                btn.layer.shadowColor = CSSTheme.cg(activeTint, for: traitCollection)
                btn.layer.shadowOffset = CGSize(width: 0, height: 3)
                btn.layer.shadowRadius = 6
                btn.layer.shadowOpacity = 0.32
            } else {
                btn.backgroundColor = CSSTheme.light
                btn.tintColor = activeTint
                btn.setTitleColor(CSSTheme.pureBlack, for: .normal)
                btn.layer.borderColor = CSSTheme.cg(CSSTheme.innerBorder, for: traitCollection)
                btn.layer.shadowOpacity = 0.0
            }
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.hasDifferentColorAppearance(comparedTo: traitCollection) == true {
            refreshAppearance(selected: SettingsAppearanceMode.current)
        }
    }
}

private enum SettingsAnisetteDefaultsHelper {
    static var currentServerURL: String {
        let menuURL = UserDefaults.standard.menuAnisetteURL.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        if !menuURL.isEmpty {
            return menuURL
        }
        if let textInput = UserDefaults.standard.textInputAnisetteURL?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !textInput.isEmpty {
            return textInput
        }
        if let custom = UserDefaults.standard.customAnisetteURL?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !custom.isEmpty {
            return custom
        }
        return AppConstants.Anisette.Servers.defaultServerURL
    }

    static func selectServerFromList(_ url: String) {
        let trimmed = url.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        UserDefaults.standard.textServer = false
        UserDefaults.standard.menuAnisetteURL = trimmed
        UserDefaults.standard.textInputAnisetteURL = trimmed
        UserDefaults.standard.customAnisetteURL = trimmed
    }

    static func setCustomServerURL(_ url: String) {
        let trimmed = url.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        UserDefaults.standard.menuAnisetteURL = trimmed
        UserDefaults.standard.textInputAnisetteURL = trimmed
        UserDefaults.standard.customAnisetteURL = trimmed
    }
}

private struct SettingsBounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some SwiftUI.View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.26, dampingFraction: 0.68), value: configuration.isPressed)
    }
}

private struct SettingsSkySectionCard<Content: SwiftUI.View>: SwiftUI.View {
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    let icon: String
    let color: SwiftUI.Color
    var statusOK: Bool? = nil
    var trailingView: AnyView? = nil
    var footerText: String? = nil
    @ViewBuilder let content: Content

    var body: some SwiftUI.View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                            .fill(color.opacity(0.16))
                            .frame(width: 22, height: 22)
                        SwiftUI.Image(systemName: icon)
                            .font(.system(size: 11.5, weight: .heavy))
                            .foregroundColor(color)
                    }

                    SwiftUI.Text(title.uppercased())
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundColor(CSSTheme.suiPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    if let statusOK = statusOK {
                        SwiftUI.Image(systemName: statusOK ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(statusOK ? CSSTheme.suiGreen : CSSTheme.suiRed)
                            .animation(.spring(), value: statusOK)
                    }

                    Spacer(minLength: 4)

                    if let trailingView = trailingView {
                        trailingView
                    }
                }

                RoundedRectangle(cornerRadius: 1.75)
                    .fill(
                        LinearGradient(
                            colors: [CSSTheme.suiPrimary, CSSTheme.suiSecondary],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 38, height: 3.5)
            }
            .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 10) {
                content
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CSSTheme.suiCardBackground)
            .clipShape(RoundedRectangle(cornerRadius: CSSTheme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: CSSTheme.cornerRadius, style: .continuous)
                    .stroke(CSSTheme.suiBorder, lineWidth: 1.1)
            )
            .shadow(
                color: colorScheme == .dark ? SwiftUI.Color.black.opacity(0.32) : CSSTheme.suiPrimary.opacity(0.09),
                radius: 14,
                x: 0,
                y: 6
            )

            if let footerText = footerText {
                SwiftUI.Text(footerText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(CSSTheme.suiMutedText)
                    .padding(.horizontal, 6)
                    .padding(.top, 2)
            }
        }
    }
}

@MainActor
private final class SettingsAnisetteViewModel: ObservableObject {
    @Published var isAnisetteOK: Bool = true
    @Published var isAnisetteAutoRotationEnabled: Bool = !UserDefaults.standard.disableAnisetteRotation
    @Published var selectedAnisetteServerURL: String = SettingsAnisetteDefaultsHelper.currentServerURL
    @Published var anisetteDetail: String = ""
    @Published var servers: [AnisetteServerItem] = []
    @Published var isLoading: Bool = false

    init() {
        UserDefaults.standard.useOnDeviceAnisette = false
        updateInstantStatus()
    }

    func updateInstantStatus() {
        if UserDefaults.standard.useOnDeviceAnisette {
            UserDefaults.standard.useOnDeviceAnisette = false
        }
        isAnisetteOK = true
        isAnisetteAutoRotationEnabled = !UserDefaults.standard.disableAnisetteRotation

        let selectedURL = SettingsAnisetteDefaultsHelper.currentServerURL
        selectedAnisetteServerURL = selectedURL
        let serverHost = URL(string: selectedURL)?.host ?? selectedURL
        anisetteDetail = "Ổn định: \(serverHost)"
    }

    func setAnisetteAutoRotationEnabled(_ enabled: Bool) {
        UserDefaults.standard.disableAnisetteRotation = !enabled
        updateInstantStatus()
    }

    func selectAnisetteServerURL(_ urlString: String, isCustom: Bool = false) {
        if isCustom {
            SettingsAnisetteDefaultsHelper.setCustomServerURL(urlString)
        } else {
            SettingsAnisetteDefaultsHelper.selectServerFromList(urlString)
        }
        UserDefaults.standard.useOnDeviceAnisette = false
        updateInstantStatus()
    }

    func loadCachedAndSync(customPrefix: String) async {
        let local = await AnisetteServersManager.shared.loadLocalServers().filter { !$0.isHidden }
        if !local.isEmpty {
            self.servers = mergeWithCurrent(local, customPrefix: customPrefix)
        }
        await refreshFromRemote(customPrefix: customPrefix)
    }

    func refreshFromRemote(customPrefix: String) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        if let synced = try? await AnisetteServersManager.shared.syncWithRemote() {
            let visible = synced.filter { !$0.isHidden }
            self.servers = mergeWithCurrent(visible, customPrefix: customPrefix)
        } else {
            let local = await AnisetteServersManager.shared.loadLocalServers().filter { !$0.isHidden }
            self.servers = mergeWithCurrent(local, customPrefix: customPrefix)
        }
    }

    func reloadCurrentSelection(customPrefix: String) async {
        let local = await AnisetteServersManager.shared.loadLocalServers().filter { !$0.isHidden }
        self.servers = mergeWithCurrent(local, customPrefix: customPrefix)
    }

    private func mergeWithCurrent(_ items: [AnisetteServerItem], customPrefix: String) -> [AnisetteServerItem] {
        var result = items
        if result.isEmpty {
            result = [
                AnisetteServerItem(
                    name: "SideStore (New)",
                    address: AppConstants.Anisette.Servers.defaultServerURL,
                    isHidden: false
                )
            ]
        }
        let current = SettingsAnisetteDefaultsHelper.currentServerURL.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        if !current.isEmpty,
           !result.contains(where: { $0.address.caseInsensitiveCompare(current) == .orderedSame }) {
            let host = URL(string: current)?.host ?? current
            result.insert(AnisetteServerItem(name: "\(customPrefix) (\(host))", address: current, isHidden: false), at: 0)
        }
        return result
    }
}

private struct SettingsAnisetteSheetView: SwiftUI.View {
    @StateObject private var vm = SettingsAnisetteViewModel()
    @State private var customServerInput: String = ""
    @Environment(\.dismiss) private var dismiss
    var onDismiss: (() -> Void)? = nil

    private let customServerPrefix = "Máy chủ tùy chỉnh"

    private func isRecommendedSideStoreNew(_ server: AnisetteServerItem) -> Bool {
        let lowerName = server.name.lowercased()
        return lowerName.contains("sidestore (new)")
            || (lowerName.contains("sidestore") && lowerName.contains("new"))
    }

    var body: some SwiftUI.View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(CSSTheme.suiGreen.opacity(0.16))
                                .frame(width: 48, height: 48)
                            SwiftUI.Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 23, weight: .bold))
                                .foregroundColor(CSSTheme.suiGreen)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            SwiftUI.Text("Máy Chủ Anisette Ổn Định")
                                .font(.system(size: 16.5, weight: .bold))
                                .foregroundColor(CSSTheme.suiPureBlack)
                            SwiftUI.Text(vm.anisetteDetail)
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundColor(CSSTheme.suiMutedText)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .background(CSSTheme.suiCardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: CSSTheme.cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: CSSTheme.cornerRadius, style: .continuous)
                            .stroke(CSSTheme.suiBorder, lineWidth: 1.1)
                    )
                    .shadow(color: CSSTheme.suiPrimary.opacity(0.08), radius: 10, x: 0, y: 5)

                    SettingsSkySectionCard(
                        title: "CHẾ ĐỘ XÁC THỰC ANISETTE",
                        icon: "slider.horizontal.3",
                        color: CSSTheme.suiPrimary
                    ) {
                        Toggle(isOn: Binding(
                            get: { vm.isAnisetteAutoRotationEnabled },
                            set: { vm.setAnisetteAutoRotationEnabled($0) }
                        )) {
                            HStack(spacing: 10) {
                                SwiftUI.Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(CSSTheme.suiSecondary)
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 4) {
                                    SwiftUI.Text("Tự Động")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(CSSTheme.suiPureBlack)
                                }
                            }
                        }
                        .tint(CSSTheme.suiPrimary)
                        .padding(12)
                        .background(CSSTheme.suiInnerRowBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(CSSTheme.suiInnerBorder, lineWidth: 1)
                        )
                    }

                    SettingsSkySectionCard(
                        title: "CHỌN MÁY CHỦ ANISETTE",
                        icon: "server.rack",
                        color: CSSTheme.suiSecondary,
                        trailingView: vm.isLoading ? AnyView(ProgressView().tint(CSSTheme.suiPrimary)) : nil
                    ) {
                        VStack(spacing: 8) {
                            ForEach(vm.servers) { server in
                                let isSelected = (vm.selectedAnisetteServerURL.caseInsensitiveCompare(server.address) == .orderedSame)
                                let isRecommended = isRecommendedSideStoreNew(server)

                                SwiftUI.Button {
                                    vm.selectAnisetteServerURL(server.address, isCustom: false)
                                    Task { await vm.reloadCurrentSelection(customPrefix: customServerPrefix) }
                                } label: {
                                    HStack(spacing: 12) {
                                        SwiftUI.Image(systemName: isSelected ? "checkmark.circle.fill" : "globe")
                                            .font(.system(size: 20, weight: .semibold))
                                            .foregroundColor(isSelected ? CSSTheme.suiPrimary : CSSTheme.suiSecondary.opacity(0.8))

                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: 6) {
                                                SwiftUI.Text(server.name)
                                                    .font(.system(size: 15, weight: .bold))
                                                    .foregroundColor(CSSTheme.suiPureBlack)

                                                if isRecommended {
                                                    SwiftUI.Text("Khuyên dùng")
                                                        .font(.system(size: 10.5, weight: .heavy))
                                                        .padding(.horizontal, 7)
                                                        .padding(.vertical, 2.5)
                                                        .background(CSSTheme.suiGreen.opacity(0.18))
                                                        .foregroundColor(CSSTheme.suiGreen)
                                                        .clipShape(Capsule())
                                                }
                                            }
                                            SwiftUI.Text(server.address)
                                                .font(.system(size: 12.5, weight: .medium))
                                                .foregroundColor(CSSTheme.suiMutedText)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        if isSelected {
                                            SwiftUI.Text("Đang dùng")
                                                .font(.system(size: 11.5, weight: .bold))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(CSSTheme.suiPrimary.opacity(0.18))
                                                .foregroundColor(CSSTheme.suiPrimary)
                                                .clipShape(Capsule())
                                        }
                                    }
                                    .padding(12)
                                    .background(CSSTheme.suiInnerRowBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(
                                                isSelected
                                                ? CSSTheme.suiPrimary.opacity(0.75)
                                                : (isRecommended ? CSSTheme.suiGreen.opacity(0.45) : CSSTheme.suiInnerBorder),
                                                lineWidth: isSelected ? 1.5 : 1.1
                                            )
                                    )
                                }
                                .buttonStyle(SettingsBounceButtonStyle())
                            }
                        }

                        Divider().padding(.vertical, 2)

                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                SwiftUI.Image(systemName: "link.badge.plus")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(CSSTheme.suiPrimary)
                                SwiftUI.Text("Hoặc nhập URL máy chủ tùy chỉnh:")
                                    .font(.system(size: 13.5, weight: .bold))
                                    .foregroundColor(CSSTheme.suiPureBlack)
                            }

                            HStack(spacing: 8) {
                                TextField(AppConstants.Anisette.Servers.defaultServerURL, text: $customServerInput)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(CSSTheme.suiPureBlack)
                                    .keyboardType(.URL)
                                    .autocapitalization(.none)
                                    .disableAutocorrection(true)
                                    .padding(10)
                                    .background(CSSTheme.suiInnerRowBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(CSSTheme.suiInnerBorder, lineWidth: 1)
                                    )

                                SwiftUI.Button {
                                    let trimmed = customServerInput.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
                                    guard !trimmed.isEmpty else { return }
                                    vm.selectAnisetteServerURL(trimmed, isCustom: true)
                                    Task { await vm.reloadCurrentSelection(customPrefix: customServerPrefix) }
                                    customServerInput = ""
                                } label: {
                                    HStack(spacing: 4) {
                                        SwiftUI.Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 13.5, weight: .bold))
                                        SwiftUI.Text("Lưu")
                                            .font(.system(size: 14.5, weight: .bold))
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(CSSTheme.suiPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .shadow(color: CSSTheme.suiPrimary.opacity(0.35), radius: 5, x: 0, y: 3)
                                }
                                .buttonStyle(SettingsBounceButtonStyle())
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(CSSTheme.suiPageGradient.ignoresSafeArea())
            .navigationTitle("Máy Chủ Anisette")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        SwiftUI.Image(systemName: "server.rack")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                        SwiftUI.Text("Máy Chủ Anisette")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    SwiftUI.Button("Xong") {
                        onDismiss?()
                        dismiss()
                    }
                    .font(.headline)
                    .foregroundColor(CSSTheme.suiPrimary)
                }
            }
            .task {
                vm.updateInstantStatus()
                await vm.loadCachedAndSync(customPrefix: customServerPrefix)
            }
        }
        .preferredColorScheme(SettingsAppearanceMode.current.swiftUIColorScheme)
        .onDisappear {
            onDismiss?()
        }
    }
}

@MainActor
private final class SettingsPairingKeepAliveManager {
    static let shared = SettingsPairingKeepAliveManager()
    private var bgTask: UIBackgroundTaskIdentifier = .invalid
    private var isKeepAliveActive: Bool = false
    private var lifecycleCancellables = Set<AnyCancellable>()

    private init() {
        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self, self.isKeepAliveActive else { return }
                self.refreshBackgroundTaskToken()
            }
            .store(in: &lifecycleCancellables)

        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self, self.isKeepAliveActive else { return }
                self.refreshBackgroundTaskToken()
            }
            .store(in: &lifecycleCancellables)
    }

    func setKeepAlive(_ active: Bool) {
        guard isKeepAliveActive != active else { return }
        isKeepAliveActive = active
        if active {
            refreshBackgroundTaskToken()
        } else {
            endCurrentToken()
        }
    }

    private func refreshBackgroundTaskToken() {
        let oldTask = bgTask
        bgTask = UIApplication.shared.beginBackgroundTask(withName: "com.sidestore.settings.wirelessPairing.keepAlive") { [weak self] in
            Task { @MainActor in
                self?.endCurrentToken()
            }
        }
        if oldTask != .invalid {
            UIApplication.shared.endBackgroundTask(oldTask)
        }
    }

    private func endCurrentToken() {
        guard bgTask != .invalid else { return }
        let taskToEnd = bgTask
        bgTask = .invalid
        UIApplication.shared.endBackgroundTask(taskToEnd)
    }
}

private struct SettingsGuideStepRow: SwiftUI.View {
    let num: String
    var title: String? = nil
    let text: LocalizedStringKey

    var body: some SwiftUI.View {
        HStack(alignment: .top, spacing: 11) {
            SwiftUI.Text(num)
                .font(.system(size: 13, weight: .heavy))
                .foregroundColor(.white)
                .frame(width: 26, height: 26)
                .background(
                    Circle().fill(
                        LinearGradient(
                            colors: [CSSTheme.suiPrimary, CSSTheme.suiSecondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                )
                .shadow(color: CSSTheme.suiPrimary.opacity(0.25), radius: 3, x: 0, y: 2)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 4) {
                if let title = title {
                    SwiftUI.Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(CSSTheme.suiPureBlack)
                }
                SwiftUI.Text(text)
                    .font(.system(size: 13.8, weight: .regular))
                    .foregroundColor(CSSTheme.suiPureBlack)
                    .lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(11)
        .background(CSSTheme.suiInnerRowBackground)
        .clipShape(RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous)
                .stroke(CSSTheme.suiInnerBorder, lineWidth: 1)
        )
    }
}

private struct SettingsPairingSheetView: SwiftUI.View {
    @StateObject private var wirelessVM = WirelessPairViewModel()
    @StateObject private var pairingMgmtVM = PairingFileManagementViewModel()

    @State private var statusBannerMessage: String? = nil
    @State private var isStatusBannerSuccess: Bool = false
    @State private var isExportSheetPresented = false
    @State private var exportFileURL: URL? = nil
    @State private var didPressInstallPairing = false
    @State private var showDeleteConfirmAlert = false

    @Environment(\.dismiss) private var dismiss
    var onDismiss: (() -> Void)? = nil

    private var installedPairingURLForExport: URL? {
        if let url = wirelessVM.shareSheetURL, FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        return nil
    }

    var body: some SwiftUI.View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    if let banner = statusBannerMessage {
                        HStack(spacing: 10) {
                            SwiftUI.Image(systemName: isStatusBannerSuccess ? "checkmark.seal.fill" : "info.circle.fill")
                                .foregroundColor(isStatusBannerSuccess ? CSSTheme.suiGreen : CSSTheme.suiPrimary)
                            SwiftUI.Text(banner)
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(CSSTheme.suiPureBlack)
                            Spacer()
                        }
                        .padding(12)
                        .background((isStatusBannerSuccess ? CSSTheme.suiGreen : CSSTheme.suiPrimary).opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous)
                                .stroke(CSSTheme.suiBorder, lineWidth: 1)
                        )
                    }

                    ios27DirectPairingCard
                    pcPairingGuideCard
                }
                .padding(16)
            }
            .background(CSSTheme.suiPageGradient.ignoresSafeArea())
            .navigationTitle("Pairing & Thiết Bị Ghép Nối")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        SwiftUI.Image(systemName: "iphone.radiowaves.left.and.right")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                        SwiftUI.Text("Pairing & Thiết Bị Ghép Nối")
                            .font(.system(size: 16.5, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                            .lineLimit(1)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    SwiftUI.Button("Xong") {
                        if wirelessVM.isAdvertising {
                            wirelessVM.togglePairing()
                        }
                        SettingsPairingKeepAliveManager.shared.setKeepAlive(false)
                        onDismiss?()
                        dismiss()
                    }
                    .font(.headline)
                    .foregroundColor(CSSTheme.suiPrimary)
                }
            }
            .onDisappear {
                if wirelessVM.isAdvertising {
                    wirelessVM.togglePairing()
                }
                SettingsPairingKeepAliveManager.shared.setKeepAlive(false)
                onDismiss?()
            }
            .alert("Xoá tệp Pairing?", isPresented: $showDeleteConfirmAlert) {
                SwiftUI.Button("Xoá", role: .destructive) {
                    PairingFileManager.shared.resetAllPairingFiles()
                    isStatusBannerSuccess = false
                    statusBannerMessage = "Đã xoá toàn bộ tệp Pairing khỏi ứng dụng."
                }
                SwiftUI.Button("Huỷ", role: .cancel) {}
            } message: {
                SwiftUI.Text("Tệp Pairing hiện tại sẽ bị xoá hoàn toàn khỏi ứng dụng. Bạn sẽ cần ghép nối lại hoặc nhập tệp mới để cài đặt và gia hạn ứng dụng.")
            }
            #if !os(tvOS)
            .fileImporter(
                isPresented: $pairingMgmtVM.showFileImporter,
                allowedContentTypes: pairingMgmtVM.allowedPairingTypes
            ) { result in
                pairingMgmtVM.handleImportResult(result)
                Task { @MainActor in
                    let proto = PairingFileManager.shared.persistedActiveProtocol
                        ?? PairingFileManager.shared.preferredProtocol
                        ?? .rppairing
                    try? await minimuxerSwitchPairingProtocol(to: proto)
                    if case .success = result {
                        isStatusBannerSuccess = true
                        statusBannerMessage = "Đã nạp và kích hoạt tệp Pairing thành công!"
                    }
                }
            }
            #endif
            .sheet(isPresented: Binding(
                get: { wirelessVM.pinCode != nil && !isExportSheetPresented },
                set: { if !$0 { wirelessVM.pinCode = nil } }
            )) {
                if let pin = wirelessVM.pinCode {
                    if #available(iOS 16.0, tvOS 16.0, *) {
                        WirelessPairPinDialog(pin: pin) { wirelessVM.pinCode = nil }
                            .presentationDetents([.fraction(0.45), .medium])
                            .presentationDragIndicator(.visible)
                    } else {
                        WirelessPairPinDialog(pin: pin) { wirelessVM.pinCode = nil }
                    }
                }
            }
            .sheet(isPresented: $isExportSheetPresented) {
                if let fileURL = exportFileURL {
                    ActivityViewController(activityItems: [fileURL])
                }
            }
            .onChange(of: wirelessVM.isAdvertising) { advertising in
                SettingsPairingKeepAliveManager.shared.setKeepAlive(advertising)
            }
            .onChange(of: wirelessVM.pairedDevice != nil) { isPaired in
                if isPaired, let pairedURL = wirelessVM.shareSheetURL {
                    wirelessVM.pinCode = nil
                    wirelessVM.isShareSheetPresented = false
                    SettingsPairingKeepAliveManager.shared.setKeepAlive(false)

                    PairingFileManager.shared.resetAllPairingFiles()
                    try? PairingFileManager.shared.importPairingFile(from: pairedURL, preferred: .rppairing)
                    Task { @MainActor in
                        try? await minimuxerSwitchPairingProtocol(to: .rppairing)
                        isStatusBannerSuccess = true
                        statusBannerMessage = "Đã ghép nối và kích hoạt tệp Pairing thành công!"
                    }
                }
            }
        }
        .preferredColorScheme(SettingsAppearanceMode.current.swiftUIColorScheme)
    }

    private var ios27DirectPairingCard: some SwiftUI.View {
        SettingsSkySectionCard(
            title: "PHẦN 1: GHÉP NỐI TRỰC TIẾP TRÊN IOS 27",
            icon: "iphone.radiowaves.left.and.right",
            color: CSSTheme.suiPrimary
        ) {
            VStack(alignment: .leading, spacing: 10) {
                SettingsGuideStepRow(
                    num: "1",
                    title: "Bắt đầu phát tín hiệu ghép nối",
                    text: LocalizedStringKey("Nhấn vào nút **\"Bắt đầu ghép nối trên iPhone\"** ở bên dưới để ứng dụng phát tín hiệu.")
                )

                SettingsGuideStepRow(
                    num: "2",
                    title: "Mở Chế độ nhà phát triển trong Cài đặt",
                    text: LocalizedStringKey("Thoát ra màn hình chính (không vuốt tắt ứng dụng), mở **Cài đặt (Settings)** ➔ **Quyền riêng tư & Bảo mật** ➔ kéo xuống cuối chọn **Chế độ nhà phát triển (Developer Mode)**.")
                )

                SettingsGuideStepRow(
                    num: "3",
                    title: "Nhập mã PIN 6 chữ số (Tự động nạp & kích hoạt)",
                    text: LocalizedStringKey("Trong Chế độ nhà phát triển, xoá thiết bị ghép đôi cũ (nếu có), sau đó chạm vào **Pair with SideStore** và nhập mật khẩu màn hình. Xem **mã 6 chữ số** hiện từ ứng dụng này, nhập vào Cài đặt và nhấn **Ghép đôi**. Ứng dụng sẽ **tự động nạp và kích hoạt Pairing ngay lập tức**!")
                )

                SettingsGuideStepRow(
                    num: "4",
                    title: "Xuất tệp Pairing lưu dự phòng (Khuyên dùng)",
                    text: LocalizedStringKey("Sau khi ghép nối xong, hãy nhấn nút **“Xuất tệp Pairing (Lưu dự phòng)”** (màu xanh lá) ➔ chọn **Lưu vào Tệp (Save to Files)** để cất giữ dự phòng khi cài lại ứng dụng.")
                )
            }

            Divider().padding(.vertical, 2)

            VStack(spacing: 10) {
                if let pin = wirelessVM.pinCode {
                    VStack(spacing: 6) {
                        SwiftUI.Text("MÃ PIN GHÉP NỐI 6 CHỮ SỐ")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(CSSTheme.suiPrimary)
                        SwiftUI.Text(pin)
                            .font(.system(size: 30, weight: .heavy, design: .monospaced))
                            .tracking(6)
                            .foregroundColor(CSSTheme.suiPureBlack)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 18)
                            .background(RoundedRectangle(cornerRadius: 10).fill(CSSTheme.suiPrimary.opacity(0.15)))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 4)
                }

                if let errorMsg = wirelessVM.errorMessage {
                    SwiftUI.Text(errorMsg)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(CSSTheme.suiRed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                SwiftUI.Button {
                    didPressInstallPairing = true
                    wirelessVM.togglePairing()
                    SettingsPairingKeepAliveManager.shared.setKeepAlive(wirelessVM.isAdvertising)
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: wirelessVM.isAdvertising ? "stop.circle.fill" : "antenna.radiowaves.left.and.right")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text(wirelessVM.isAdvertising
                                     ? "Dừng ghép nối"
                                     : "Bắt đầu ghép nối trên iPhone")
                            .font(.system(size: 15.5, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(wirelessVM.isAdvertising ? CSSTheme.suiRed : CSSTheme.suiPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: (wirelessVM.isAdvertising ? CSSTheme.suiRed : CSSTheme.suiPrimary).opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())

                if didPressInstallPairing || installedPairingURLForExport != nil {
                    SwiftUI.Button {
                        if let pairedURL = installedPairingURLForExport {
                            wirelessVM.pinCode = nil
                            exportFileURL = pairedURL
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                isExportSheetPresented = true
                            }
                        } else {
                            isStatusBannerSuccess = false
                            statusBannerMessage = "Vui lòng hoàn tất Bước 2 & Bước 3 (nhập mã 6 chữ số trong Cài đặt ➔ Chế độ nhà phát triển) trước khi xuất tệp dự phòng."
                        }
                    } label: {
                        HStack(spacing: 8) {
                            SwiftUI.Image(systemName: "square.and.arrow.up.fill")
                                .font(.system(size: 17, weight: .bold))
                            SwiftUI.Text("Xuất tệp Pairing (Lưu dự phòng)")
                                .font(.system(size: 15.5, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(installedPairingURLForExport != nil ? CSSTheme.suiGreen : CSSTheme.suiGreen.opacity(0.65))
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .shadow(color: CSSTheme.suiGreen.opacity(0.35), radius: 6, x: 0, y: 4)
                    }
                    .buttonStyle(SettingsBounceButtonStyle())
                    .transition(.scale.combined(with: .opacity))
                }

                SwiftUI.Button {
                    pairingMgmtVM.promptImport(for: .rppairing)
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: "square.and.arrow.down.fill")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text("Nhập tệp Pairing có sẵn (Từ Tệp)")
                            .font(.system(size: 15.5, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(CSSTheme.suiSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: CSSTheme.suiSecondary.opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())

                SwiftUI.Button {
                    showDeleteConfirmAlert = true
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: "trash.fill")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text("Xoá tệp Pairing hiện tại")
                            .font(.system(size: 15.5, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(CSSTheme.suiRed)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: CSSTheme.suiRed.opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())
            }
            .padding(12)
            .background(CSSTheme.suiInnerRowBackground)
            .clipShape(RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: CSSTheme.innerCornerRadius, style: .continuous)
                    .stroke(CSSTheme.suiInnerBorder, lineWidth: 1)
            )
        }
    }

    private var pcPairingGuideCard: some SwiftUI.View {
        SettingsSkySectionCard(
            title: "PHẦN 2: GHÉP NỐI QUA MÁY TÍNH DƯỚI IOS 27",
            icon: "laptopcomputer.and.iphone",
            color: CSSTheme.suiSecondary
        ) {
            HStack(alignment: .top, spacing: 8) {
                SwiftUI.Image(systemName: "info.circle.fill")
                    .foregroundColor(CSSTheme.suiPrimary)
                    .font(.system(size: 16, weight: .bold))
                    .padding(.top, 1)
                SwiftUI.Text(LocalizedStringKey("**Chuẩn bị bắt buộc:**\n• **Trên Windows:** Cài đặt **iTunes** & **iCloud** bản tải trực tiếp từ trang chủ Apple (**không** dùng bản Microsoft Store).\n• **Kết nối cáp:** Cắm cáp iPhone vào máy tính, **luôn mở khóa màn hình iPhone**, nhấn **Tin cậy (Trust)** và nhập mật khẩu màn hình khi được hỏi.\n• **Lưu ý quan trọng:** Mỗi khi đổi mật khẩu màn hình hoặc đặt lại cài đặt, tệp Pairing cũ sẽ hết hạn và cần tạo lại."))
                    .font(.system(size: 13.5, weight: .regular))
                    .foregroundColor(CSSTheme.suiPureBlack)
                    .lineSpacing(2)
            }
            .padding(12)
            .background(CSSTheme.suiPrimary.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(CSSTheme.suiPrimary.opacity(0.30), lineWidth: 1)
            )

            VStack(alignment: .leading, spacing: 10) {
                SettingsGuideStepRow(
                    num: "1",
                    title: "Cách 1: Dùng idevice_pair (Khuyên dùng chính thức)",
                    text: LocalizedStringKey("• Tải và mở ứng dụng **idevice_pair** (Windows / macOS / Linux), chọn iPhone của bạn ở menu trên cùng.\n• Giữ màn hình iPhone mở khóa ở Màn hình chính ➔ nhấn nút **Generate** để tạo tệp.\n• **Nạp tự động:** Ở mục **App Management** bên dưới, nhấn nút **Install** cạnh **SideStore** (hoặc **LiveContainer**) để chép thẳng tệp Pairing vào ứng dụng.\n• **Lưu tệp dự phòng:** Nhấn **Export** để lưu tệp `.mobiledevicepairing` ra máy tính, gửi sang iPhone (qua AirDrop / Zalo / iCloud Drive) ➔ **Lưu vào Tệp** ➔ nhấn nút **“Nhập tệp Pairing”** bên dưới.")
                )

                SettingsGuideStepRow(
                    num: "2",
                    title: "Cách 2: Dùng iloader (Tự động cài đặt & nạp Pairing)",
                    text: LocalizedStringKey("• Tải và mở công cụ **iloader** trên máy tính, kết nối cáp với iPhone đã nhấn **Tin cậy (Trust)**.\n• Chọn mục **Manage / Install Pairing File** trong giao diện **iloader**, công cụ sẽ tự động tạo và chép thẳng tệp Pairing vào thư mục của **SideStore / LiveContainer** mà không cần thao tác thủ công.")
                )

                SettingsGuideStepRow(
                    num: "3",
                    title: "Cách 3: Dùng jitterbugpair (Công cụ dòng lệnh CLI)",
                    text: LocalizedStringKey("• Tải và giải nén **jitterbugpair** (Windows / macOS / Linux).\n• Mở khóa màn hình iPhone ➔ chạy **`jitterbugpair.exe`** (Windows) hoặc mở Terminal chạy **`./jitterbugpair`** (macOS/Linux).\n• Công cụ sẽ xuất ra tệp **`<UDID>.mobiledevicepairing`** nằm cùng thư mục. Hãy gửi tệp đó sang iPhone ➔ chọn **Lưu vào Tệp (Save to Files)** ➔ nhấn nút **“Nhập tệp Pairing”** bên dưới.")
                )
            }

            VStack(spacing: 10) {
                SwiftUI.Button {
                    pairingMgmtVM.promptImport(for: .rppairing)
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: "folder.fill.badge.plus")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text("Nhập tệp Pairing")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(CSSTheme.suiPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: CSSTheme.suiPrimary.opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())

                SwiftUI.Button {
                    showDeleteConfirmAlert = true
                } label: {
                    HStack(spacing: 8) {
                        SwiftUI.Image(systemName: "trash.fill")
                            .font(.system(size: 17, weight: .bold))
                        SwiftUI.Text("Xoá tệp Pairing hiện tại")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(CSSTheme.suiRed)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .shadow(color: CSSTheme.suiRed.opacity(0.35), radius: 6, x: 0, y: 4)
                }
                .buttonStyle(SettingsBounceButtonStyle())
            }
            .padding(.top, 4)
        }
    }
}

extension SettingsViewController
{
    fileprivate enum Section: Int, CaseIterable
    {
        case signIn
        case account
        case patreon
        case display
        case appRefresh
        case instructions
        case techyThings
        case credits
        case betaTesting
        case advancedSettings
        case diagnostics
    }

    fileprivate enum AppRefreshRow: Int, CaseIterable
    {
        case backgroundRefresh
        case noIdleTimeout
        case addToSiri
        case disableAppLimit

        static var allCases: [AppRefreshRow] {
            return []
        }
    }

    fileprivate enum CreditsRow: Int, CaseIterable
    {
        case developer
        case operations
        case designer
        case softwareLicenses
    }

    fileprivate enum TechyThingsRow: Int, CaseIterable
    {
        case healthCheck
        case errorLog
        case storageExplorer
        case clearCache

        static var allCases: [TechyThingsRow] {
            return [.errorLog, .clearCache]
        }
    }

    fileprivate enum AdvancedSettingsRow: Int, CaseIterable
    {
        case sendFeedback
        case refreshAttempts
        case refreshSideJITServer
        case pairingFileManagement
        case anisetteServers
        case connectionConfig
        case networkDiscovery
        case developerServices
        case profileManagement
        case certificateManagement
        case backupAndRestore
        case userCustomizations

        static var allCases: [AdvancedSettingsRow] {
            return [
                .anisetteServers,
                .pairingFileManagement,
                .refreshAttempts,
                .refreshSideJITServer,
                .certificateManagement,
                .userCustomizations
            ]
        }
    }

    fileprivate enum BetaTestingRow: Int, CaseIterable {
        case betaUpdates
        case betaTrack

        static var allCases: [BetaTestingRow] {
            return []
        }
    }

    fileprivate enum DiagnosticsRow: Int, CaseIterable
    {
        case developerOptions
        case experimentalFeatures

        static var allCases: [DiagnosticsRow] {
            return []
        }
    }

    fileprivate enum UnifiedSettingsItem: CaseIterable
    {
        case anisetteServers
        case pairingAndDevices
        case refreshAttempts
        case refreshSideJITServer
        case certificateManagement
        case userCustomizations
        case errorLog
        case clearCache

        static var activeItems: [UnifiedSettingsItem] {
            return [
                .anisetteServers,
                .pairingAndDevices,
                .refreshAttempts,
                .refreshSideJITServer,
                .certificateManagement,
                .userCustomizations,
                .errorLog,
                .clearCache
            ]
        }

        var iconSpec: (symbol: String, color: UIColor, showChevron: Bool) {
            switch self {
            case .anisetteServers:
                return ("server.rack", CSSTheme.blue, true)
            case .pairingAndDevices:
                return ("iphone.radiowaves.left.and.right", CSSTheme.purple, true)
            case .refreshAttempts:
                return ("clock.arrow.circlepath", CSSTheme.green, true)
            case .refreshSideJITServer:
                return ("bolt.horizontal.circle.fill", CSSTheme.orange, true)
            case .certificateManagement:
                return ("checkmark.shield.fill", CSSTheme.purple, true)
            case .userCustomizations:
                return ("paintbrush.pointed.fill", CSSTheme.indigo, true)
            case .errorLog:
                return ("doc.text.magnifyingglass", CSSTheme.teal, true)
            case .clearCache:
                return ("trash.fill", CSSTheme.magenta, false)
            }
        }

        var originalIndexPath: IndexPath {
            switch self {
            case .anisetteServers:
                return IndexPath(row: AdvancedSettingsRow.anisetteServers.rawValue, section: Section.advancedSettings.rawValue)
            case .pairingAndDevices:
                return IndexPath(row: AdvancedSettingsRow.pairingFileManagement.rawValue, section: Section.advancedSettings.rawValue)
            case .refreshAttempts:
                return IndexPath(row: AdvancedSettingsRow.refreshAttempts.rawValue, section: Section.advancedSettings.rawValue)
            case .refreshSideJITServer:
                return IndexPath(row: AdvancedSettingsRow.refreshSideJITServer.rawValue, section: Section.advancedSettings.rawValue)
            case .certificateManagement:
                return IndexPath(row: AdvancedSettingsRow.certificateManagement.rawValue, section: Section.advancedSettings.rawValue)
            case .userCustomizations:
                return IndexPath(row: AdvancedSettingsRow.userCustomizations.rawValue, section: Section.advancedSettings.rawValue)
            case .errorLog:
                return IndexPath(row: TechyThingsRow.errorLog.rawValue, section: Section.techyThings.rawValue)
            case .clearCache:
                return IndexPath(row: TechyThingsRow.clearCache.rawValue, section: Section.techyThings.rawValue)
            }
        }
    }
}

final class SettingsViewController: UITableViewController
{
    private var activeTeam: ALTTeam?
    private var accountStatus: AccountVerificationRow.Status = .completed
    private var accountVerificationTask: Task<Void, Never>?

    private var isAccountDetailsExpanded: Bool = false

    private var prototypeHeaderFooterView: SettingsHeaderFooterView!
    private var heroGradientLayer: CAGradientLayer?
    private weak var footerThanksCard: UIView?
    private weak var nativeRowsCard: UIView?
    private weak var loopbackSwitch: UISwitch?
    private weak var loopbackStateLabel: UILabel?

    private var floatingBackButton: UIButton?

    private static var inlineBadgeImageCache: [String: UIImage] = [:]

    @IBOutlet private var betaTrackLabel: UILabel!
    @IBOutlet private var betaTrackPopupButton: UIButton!

    private var debugGestureCounter = 0
    private weak var debugGestureTimer: Timer?

    @IBOutlet private var accountNameLabel: UILabel!
    @IBOutlet private var accountEmailLabel: UILabel!
    @IBOutlet private var accountTypeLabel: UILabel!

    @IBOutlet private var backgroundRefreshSwitch: UISwitch!
    @IBOutlet private var noIdleTimeoutSwitch: UISwitch!
    @IBOutlet private var disableAppLimitSwitch: UISwitch!
    @IBOutlet private var betaUpdatesSwitch: UISwitch!
    @IBOutlet private var verboseOperationsLoggingSwitch: UISwitch!
    @IBOutlet private var altSignVerboseLoggingSwitch: UISwitch!
    @IBOutlet private var minimuxerVerboseLoggingSwitch: UISwitch!
    @IBOutlet private var rotateLogsOnStartupSwitch: UISwitch!
    @IBOutlet private var disableResponseCachingSwitch: UISwitch!

    @IBOutlet private var mastodonButton: UIButton!
    @IBOutlet private var threadsButton: UIButton!
    @IBOutlet private var twitterButton: UIButton!
    @IBOutlet private var githubButton: UIButton!

    @IBOutlet private var versionLabel: UILabel!
    @IBOutlet private var recreateDatabaseSwitch: UISwitch!

    #if !os(tvOS)
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return self.traitCollection.userInterfaceStyle == .dark ? .lightContent : .darkContent
    }
    #endif

    private static var exportDBInProgress = false
    private static var deleteDBInProgress = false

    required init?(coder aDecoder: NSCoder)
    {
        super.init(coder: aDecoder)
        NotificationCenter.default.addObserver(self, selector: #selector(SettingsViewController.openPatreonSettings(_:)), name: AppDelegate.openPatreonSettingsDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(SettingsViewController.openErrorLog(_:)), name: ToastView.openErrorLogNotification, object: nil)
    }

    deinit
    {
        NotificationCenter.default.removeObserver(self)
    }

    private func forceDisableRemovedSettings() {
        UserDefaults.standard.useOnDeviceAnisette = false
        UserDefaults.standard.isBackgroundRefreshEnabled = false
        UserDefaults.standard.isIdleTimeoutDisableEnabled = false
        UserDefaults.standard.isAppLimitDisabled = false
        UserDefaults.standard.isBetaUpdatesEnabled = false
        UserDefaults.standard.isDebugModeEnabled = false

        self.backgroundRefreshSwitch?.isOn = false
        self.noIdleTimeoutSwitch?.isOn = false
        self.disableAppLimitSwitch?.isOn = false
        self.betaUpdatesSwitch?.isOn = false
    }

    override func viewDidLoad()
    {
        super.viewDidLoad()

        let nib = UINib(nibName: "SettingsHeaderFooterView", bundle: nil)
        self.prototypeHeaderFooterView = nib.instantiate(withOwner: nil, options: nil)[0] as? SettingsHeaderFooterView
        self.tableView.register(nib, forHeaderFooterViewReuseIdentifier: "HeaderFooterView")
        self.tableView.register(AppearanceSelectorTableViewCell.self, forCellReuseIdentifier: AppearanceSelectorTableViewCell.reuseIdentifier)

        SettingsAppearanceMode.applyToAllWindows(SettingsAppearanceMode.current, animated: false)
        self.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
        self.tableView.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle

        self.forceDisableRemovedSettings()

        self.title = nil
        self.navigationItem.title = nil
        self.navigationController?.delegate = self
        self.navigationController?.setNavigationBarHidden(true, animated: false)
        #if !os(tvOS)
        self.navigationItem.largeTitleDisplayMode = .never
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        #endif

        self.versionLabel.attributedText = getVersionAttributedString()
        self.versionLabel.isUserInteractionEnabled = true
        self.versionLabel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(copyVersionLabelTapped)))
        self.versionLabel.numberOfLines = 0
        self.versionLabel.lineBreakMode = .byWordWrapping
        self.versionLabel.setNeedsUpdateConstraints()

        self.tableView.contentInset.top = 0
        self.tableView.contentInset.bottom = 50
        if #available(iOS 15.0, tvOS 15.0, *) {
            self.tableView.sectionHeaderTopPadding = 0
        }

        self.applySmartWebCSSTheme()

        self.update()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let heroHeader = self.tableView.tableHeaderView,
           let heroCard = heroHeader.subviews.first {
            self.heroGradientLayer?.frame = heroCard.bounds
        }
        self.enforceUniformCardBackgroundOnAccountRows()
    }

    override func viewWillAppear(_ animated: Bool)
    {
        super.viewWillAppear(animated)
        SettingsAppearanceMode.applyToAllWindows(SettingsAppearanceMode.current, animated: false)
        self.navigationController?.setNavigationBarHidden(true, animated: animated)
        self.forceDisableRemovedSettings()
        self.update()
        self.restoreVisibleCellsCardBackground()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        SettingsAppearanceMode.applyToAllWindows(SettingsAppearanceMode.current, animated: false)
        self.restoreVisibleCellsCardBackground()
    }

    override func viewWillDisappear(_ animated: Bool)
    {
        super.viewWillDisappear(animated)
        self.accountVerificationTask?.cancel()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.hasDifferentColorAppearance(comparedTo: traitCollection) == true {
            Self.inlineBadgeImageCache.removeAll()
            self.refreshDynamicCGColorsAndReload()
        }
    }

    override func shouldPerformSegue(withIdentifier identifier: String, sender: Any?) -> Bool {
        if identifier == "anisetteServers" || identifier == "pairingFileManagement" {
            return false
        }
        return super.shouldPerformSegue(withIdentifier: identifier, sender: sender)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        let controller = segue.destination
        controller.title = nil
        controller.navigationItem.title = nil
        #if !os(tvOS)
        controller.navigationItem.largeTitleDisplayMode = .never
        #endif

        if segue.identifier == "anisetteServers" || segue.identifier == "developerServices" || segue.identifier == "profileManagement" || segue.identifier == "certificateManagement" || segue.identifier == "diagnostics" {
            self.show(controller, sender: nil)
        } else {
            super.prepare(for: segue, sender: sender)
        }
    }
}

extension SettingsViewController: UINavigationControllerDelegate {
    func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool) {
        navigationController.setNavigationBarHidden(true, animated: false)
        viewController.title = nil
        viewController.navigationItem.title = nil
        #if !os(tvOS)
        viewController.navigationItem.largeTitleDisplayMode = .never
        #endif

        let isRoot = (viewController === navigationController.viewControllers.first)
        updateFloatingBackButton(in: navigationController, show: !isRoot)
    }

    private func updateFloatingBackButton(in nav: UINavigationController, show: Bool) {
        if !show && self.floatingBackButton == nil {
            return
        }

        if self.floatingBackButton == nil {
            let btn = UIButton(type: .system)
            btn.translatesAutoresizingMaskIntoConstraints = false

            let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
            btn.setImage(UIImage(systemName: "chevron.left", withConfiguration: config), for: .normal)
            btn.tintColor = CSSTheme.blue
            btn.backgroundColor = CSSTheme.white.withAlphaComponent(0.95)

            btn.layer.cornerRadius = 17
            btn.layer.borderWidth = 1.1
            btn.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
            btn.layer.shadowColor = UIColor.black.cgColor
            btn.layer.shadowOffset = CGSize(width: 0, height: 2)
            btn.layer.shadowRadius = 6
            btn.layer.shadowOpacity = 0.18

            btn.addTarget(self, action: #selector(handleFloatingBackTap), for: .touchUpInside)
            nav.view.addSubview(btn)

            NSLayoutConstraint.activate([
                btn.leadingAnchor.constraint(equalTo: nav.view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
                btn.topAnchor.constraint(equalTo: nav.view.safeAreaLayoutGuide.topAnchor, constant: 6),
                btn.widthAnchor.constraint(equalToConstant: 34),
                btn.heightAnchor.constraint(equalToConstant: 34)
            ])

            self.floatingBackButton = btn
        }

        guard let btn = self.floatingBackButton else { return }
        btn.backgroundColor = CSSTheme.white.withAlphaComponent(0.95)
        btn.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        nav.view.bringSubviewToFront(btn)

        UIView.animate(withDuration: 0.2) {
            btn.alpha = show ? 1.0 : 0.0
            btn.isHidden = !show
        }
    }

    @objc private func handleFloatingBackTap() {
        self.navigationController?.popViewController(animated: true)
    }
}

private extension SettingsViewController {

    private func applyAppearanceModeSelection(_ mode: SettingsAppearanceMode) {
        SettingsAppearanceMode.current = mode
        let style = mode.interfaceStyle
        self.overrideUserInterfaceStyle = style
        self.tableView.overrideUserInterfaceStyle = style
        self.navigationController?.overrideUserInterfaceStyle = style
        self.tabBarController?.overrideUserInterfaceStyle = style

        Self.inlineBadgeImageCache.removeAll()
        #if !os(tvOS)
        self.setNeedsStatusBarAppearanceUpdate()
        #endif
        self.refreshDynamicCGColorsAndReload()
    }

    private func refreshDynamicCGColorsAndReload() {
        guard self.isViewLoaded, self.prototypeHeaderFooterView != nil else { return }
        (self.tableView.backgroundView as? CSSGradientBackgroundView)?.refreshGradientColors()

        self.heroGradientLayer?.colors = [
            CSSTheme.cg(CSSTheme.heroStartColor, for: traitCollection),
            CSSTheme.cg(CSSTheme.heroEndColor, for: traitCollection)
        ]

        if let thanksCard = self.footerThanksCard {
            let isDark = (traitCollection.userInterfaceStyle == .dark)
            thanksCard.backgroundColor = CSSTheme.white
            thanksCard.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
            thanksCard.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadowColor, for: traitCollection)
            thanksCard.layer.shadowOpacity = isDark ? 0.30 : 0.08
            for case let btn as UIButton in (thanksCard.subviews.compactMap { $0 as? UIStackView }.first?.arrangedSubviews ?? []) {
                if let c = btn.tintColor {
                    btn.backgroundColor = c.withAlphaComponent(0.12)
                    btn.layer.borderColor = CSSTheme.cg(c.withAlphaComponent(0.30), for: traitCollection)
                }
            }
        }

        if let footerLabel = self.tableView.tableFooterView?.viewWithTag(7771) as? UILabel {
            footerLabel.attributedText = getVersionAttributedString()
        }
        self.versionLabel?.attributedText = getVersionAttributedString()

        if let backBtn = self.floatingBackButton {
            backBtn.backgroundColor = CSSTheme.white.withAlphaComponent(0.95)
            backBtn.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        }

        self.tableView.reloadData()
        self.restoreVisibleCellsCardBackground()
    }

    private func applySmartWebCSSTheme() {
        let bgView = CSSGradientBackgroundView(frame: UIScreen.main.bounds)
        bgView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.tableView.backgroundView = bgView
        self.tableView.backgroundColor = .clear
        self.tableView.separatorStyle = .none

        setupCSSHeroBanner()

        setupVersionTableFooterView()

        #if !os(tvOS)
        if let tabAppearance = self.tabBarController?.tabBar.standardAppearance {
            tabAppearance.stackedLayoutAppearance.normal.badgeBackgroundColor = CSSTheme.blue
            self.navigationController?.tabBarItem.scrollEdgeAppearance = tabAppearance
        }
        #endif

        let switches = [
            self.backgroundRefreshSwitch, self.noIdleTimeoutSwitch, self.disableAppLimitSwitch,
            self.betaUpdatesSwitch, self.verboseOperationsLoggingSwitch, self.altSignVerboseLoggingSwitch,
            self.minimuxerVerboseLoggingSwitch, self.rotateLogsOnStartupSwitch,
            self.disableResponseCachingSwitch, self.recreateDatabaseSwitch
        ]

        for sw in switches {
            guard let sw = sw else { continue }
            sw.onTintColor = CSSTheme.blue
            sw.thumbTintColor = CSSTheme.alwaysWhite
            sw.layer.shadowColor = CSSTheme.cg(CSSTheme.blue, for: traitCollection)
            sw.layer.shadowOffset = CGSize(width: 0, height: 3)
            sw.layer.shadowRadius = 6
            sw.layer.shadowOpacity = 0.28
        }
    }

    private func loadSideStoreAppIcon() -> UIImage? {
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let files = primary["CFBundleIconFiles"] as? [String],
           let lastIcon = files.last,
           let image = UIImage(named: lastIcon) {
            return image
        }
        if let image = UIImage(named: "AppIcon60x60") ?? UIImage(named: "AppIcon") {
            return image
        }
        return nil
    }

    private func setupCSSHeroBanner() {
        let headerContainer = UIView(frame: CGRect(x: 0, y: 0, width: self.tableView.bounds.width, height: 112))
        headerContainer.backgroundColor = .clear

        let heroCard = UIView()
        heroCard.translatesAutoresizingMaskIntoConstraints = false
        heroCard.layer.cornerRadius = CSSTheme.cornerRadius
        heroCard.layer.masksToBounds = false
        heroCard.layer.shadowColor = CSSTheme.cg(CSSTheme.blue, for: traitCollection)
        heroCard.layer.shadowOffset = CGSize(width: 0, height: 7)
        heroCard.layer.shadowRadius = 16
        heroCard.layer.shadowOpacity = 0.28

        let gradient = CAGradientLayer()
        gradient.colors = [
            CSSTheme.cg(CSSTheme.heroStartColor, for: traitCollection),
            CSSTheme.cg(CSSTheme.heroEndColor, for: traitCollection)
        ]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        gradient.cornerRadius = CSSTheme.cornerRadius
        gradient.borderWidth = 1.2
        gradient.borderColor = UIColor.white.withAlphaComponent(0.30).cgColor
        heroCard.layer.insertSublayer(gradient, at: 0)
        self.heroGradientLayer = gradient

        let iconBadge = UIView()
        iconBadge.translatesAutoresizingMaskIntoConstraints = false
        iconBadge.backgroundColor = UIColor.white.withAlphaComponent(0.20)
        iconBadge.layer.cornerRadius = 11
        iconBadge.layer.borderWidth = 1.0
        iconBadge.layer.borderColor = UIColor.white.withAlphaComponent(0.45).cgColor

        let iconImageView = UIImageView()
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.contentMode = .scaleAspectFit
        if let appIcon = loadSideStoreAppIcon() {
            iconImageView.image = appIcon
            iconImageView.layer.cornerRadius = 8
            iconImageView.clipsToBounds = true
        } else {
            let symConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)
            iconImageView.image = UIImage(systemName: "cube.box.fill", withConfiguration: symConfig)
            iconImageView.tintColor = .white
        }
        iconBadge.addSubview(iconImageView)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "Cài đặt"
        titleLabel.font = UIFont.systemFont(ofSize: 25, weight: .heavy)
        titleLabel.textColor = CSSTheme.alwaysWhite
        titleLabel.layer.shadowColor = UIColor.black.cgColor
        titleLabel.layer.shadowOffset = CGSize(width: 0, height: 2)
        titleLabel.layer.shadowRadius = 4
        titleLabel.layer.shadowOpacity = 0.28

        let verifiedIcon = UIImageView()
        verifiedIcon.translatesAutoresizingMaskIntoConstraints = false
        let verifiedConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .bold)
        verifiedIcon.image = UIImage(systemName: "checkmark.seal.fill", withConfiguration: verifiedConfig)
        verifiedIcon.tintColor = UIColor(red: 140/255, green: 255/255, blue: 195/255, alpha: 1.0)

        let titleStack = UIStackView(arrangedSubviews: [iconBadge, titleLabel, verifiedIcon])
        titleStack.translatesAutoresizingMaskIntoConstraints = false
        titleStack.axis = .horizontal
        titleStack.alignment = .center
        titleStack.spacing = 9

        let subLabel = UILabel()
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.text = "✨ Tùy chỉnh & quản lý trải nghiệm cài đặt ứng dụng của bạn"
        subLabel.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        subLabel.textColor = CSSTheme.alwaysWhite.withAlphaComponent(0.95)
        subLabel.textAlignment = .center
        subLabel.numberOfLines = 2

        heroCard.addSubview(titleStack)
        heroCard.addSubview(subLabel)
        headerContainer.addSubview(heroCard)

        NSLayoutConstraint.activate([
            heroCard.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor, constant: 16),
            heroCard.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor, constant: -16),
            heroCard.topAnchor.constraint(equalTo: headerContainer.topAnchor, constant: 4),
            heroCard.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor, constant: -8),

            iconBadge.widthAnchor.constraint(equalToConstant: 34),
            iconBadge.heightAnchor.constraint(equalToConstant: 34),

            iconImageView.centerXAnchor.constraint(equalTo: iconBadge.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: iconBadge.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 26),
            iconImageView.heightAnchor.constraint(equalToConstant: 26),

            titleStack.centerXAnchor.constraint(equalTo: heroCard.centerXAnchor),
            titleStack.topAnchor.constraint(equalTo: heroCard.topAnchor, constant: 14),

            subLabel.topAnchor.constraint(equalTo: titleStack.bottomAnchor, constant: 6),
            subLabel.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor, constant: 14),
            subLabel.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor, constant: -14)
        ])

        heroCard.alpha = 0
        heroCard.transform = CGAffineTransform(translationX: 0, y: -10)
        UIView.animate(withDuration: 0.5, delay: 0.05, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.5, options: .curveEaseOut) {
            heroCard.alpha = 1
            heroCard.transform = .identity
        }

        self.tableView.tableHeaderView = headerContainer
    }

    private func createCompactCreditChip(title: String, iconName: String, color: UIColor, action: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        btn.translatesAutoresizingMaskIntoConstraints = false

        let config = UIImage.SymbolConfiguration(pointSize: 10.5, weight: .bold)
        let icon = UIImage(systemName: iconName, withConfiguration: config)
        btn.setImage(icon, for: .normal)
        btn.setTitle("  \(title)  ", for: .normal)
        btn.tintColor = color
        btn.setTitleColor(color, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
        btn.backgroundColor = color.withAlphaComponent(0.12)
        btn.layer.cornerRadius = 12
        btn.layer.borderWidth = 1.0
        btn.layer.borderColor = CSSTheme.cg(color.withAlphaComponent(0.30), for: traitCollection)
        btn.addTarget(self, action: action, for: .touchUpInside)
        NSLayoutConstraint.activate([
            btn.heightAnchor.constraint(equalToConstant: 25)
        ])
        return btn
    }

    private func setupVersionTableFooterView() {
        let footerContainer = UIView(frame: CGRect(x: 0, y: 0, width: self.tableView.bounds.width, height: 424))
        footerContainer.backgroundColor = .clear

        let thanksCard = UIView()
        thanksCard.translatesAutoresizingMaskIntoConstraints = false
        thanksCard.backgroundColor = CSSTheme.white
        thanksCard.layer.cornerRadius = CSSTheme.cornerRadius
        thanksCard.layer.borderWidth = 1.1
        thanksCard.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        thanksCard.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadowColor, for: traitCollection)
        thanksCard.layer.shadowOffset = CGSize(width: 0, height: 4)
        thanksCard.layer.shadowRadius = 10
        thanksCard.layer.shadowOpacity = (traitCollection.userInterfaceStyle == .dark) ? 0.30 : 0.08
        self.footerThanksCard = thanksCard

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "❤️ 致谢"
        titleLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .heavy)
        titleLabel.textColor = CSSTheme.blue
        titleLabel.textAlignment = .center

        let bodyLabel = UILabel()
        bodyLabel.translatesAutoresizingMaskIntoConstraints = false
        bodyLabel.numberOfLines = 0
        bodyLabel.textAlignment = .center

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineSpacing = 3.5

        let bodyText = """
        感谢开发团队与开源社区：
        SideStore Team (@sidestoreio) • 界面：@lit_ritt
        AltStore 平台：Riley Testut 与社区
        """
        bodyLabel.attributedText = NSAttributedString(
            string: bodyText,
            attributes: [
                .font: UIFont.systemFont(ofSize: 11.5, weight: .semibold),
                .foregroundColor: CSSTheme.pureBlack,
                .paragraphStyle: paragraph
            ]
        )

        let btnSideStore = createCompactCreditChip(title: "@sidestoreio", iconName: "sparkles", color: CSSTheme.blue, action: #selector(openSideStoreTwitterChip))
        let btnLitRitt = createCompactCreditChip(title: "@lit_ritt", iconName: "paintbrush.fill", color: CSSTheme.purple, action: #selector(openLitRittTwitterChip))
        let btnGitHub = createCompactCreditChip(title: "GitHub", iconName: "chevron.left.forwardslash.chevron.right", color: CSSTheme.pureBlack, action: #selector(followAltStoreGitHub))

        let chipStack = UIStackView(arrangedSubviews: [btnSideStore, btnLitRitt, btnGitHub])
        chipStack.translatesAutoresizingMaskIntoConstraints = false
        chipStack.axis = .horizontal
        chipStack.spacing = 8
        chipStack.alignment = .center
        chipStack.distribution = .equalSpacing

        thanksCard.addSubview(titleLabel)
        thanksCard.addSubview(bodyLabel)
        thanksCard.addSubview(chipStack)

        let vLabel = UILabel()
        vLabel.tag = 7771
        vLabel.translatesAutoresizingMaskIntoConstraints = false
        vLabel.attributedText = getVersionAttributedString()
        vLabel.numberOfLines = 0
        vLabel.textAlignment = .center
        vLabel.isUserInteractionEnabled = true
        vLabel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(copyVersionLabelTapped)))


        // MARK: - 二合一助手原生行（项目 / QQ群 / 打赏 / 回环）
        let nativeCard = UIView()
        nativeCard.translatesAutoresizingMaskIntoConstraints = false
        nativeCard.backgroundColor = CSSTheme.white
        nativeCard.layer.cornerRadius = CSSTheme.cornerRadius
        nativeCard.layer.borderWidth = 1.1
        nativeCard.layer.borderColor = CSSTheme.cg(CSSTheme.border, for: traitCollection)
        nativeCard.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadowColor, for: traitCollection)
        nativeCard.layer.shadowOffset = CGSize(width: 0, height: 4)
        nativeCard.layer.shadowRadius = 10
        nativeCard.layer.shadowOpacity = (traitCollection.userInterfaceStyle == .dark) ? 0.30 : 0.08
        nativeCard.clipsToBounds = true
        self.nativeRowsCard = nativeCard

        let rowProject = makeNativeRow(icon: "chevron.left.forwardslash.chevron.right", color: CSSTheme.blue,
                                       title: "项目地址", detail: "github.com/pc768/SideStore-LiveContainer",
                                       action: #selector(openProjectAddressRow))
        let rowQQ = makeNativeRow(icon: "person.2.fill", color: CSSTheme.teal,
                                  title: "QQ群", detail: "1128258859 · 点击复制",
                                  action: #selector(copyQQGroupRow))
        let rowDonate = makeNativeRow(icon: "heart.fill", color: CSSTheme.purple,
                                      title: "打赏开发者", detail: "免费使用，感谢支持",
                                      action: #selector(showDonateRow))
        let rowLoopback = makeNativeLoopbackRow()

        let nativeStack = UIStackView(arrangedSubviews: [rowProject, rowQQ, rowDonate, rowLoopback])
        nativeStack.translatesAutoresizingMaskIntoConstraints = false
        nativeStack.axis = .vertical
        nativeStack.spacing = 0
        nativeStack.distribution = .fillEqually
        nativeCard.addSubview(nativeStack)
        NSLayoutConstraint.activate([
            nativeStack.topAnchor.constraint(equalTo: nativeCard.topAnchor),
            nativeStack.leadingAnchor.constraint(equalTo: nativeCard.leadingAnchor),
            nativeStack.trailingAnchor.constraint(equalTo: nativeCard.trailingAnchor),
            nativeStack.bottomAnchor.constraint(equalTo: nativeCard.bottomAnchor)
        ])
        for (index, row) in [rowProject, rowQQ, rowDonate].enumerated() {
            _ = index
            let sep = UIView()
            sep.translatesAutoresizingMaskIntoConstraints = false
            sep.backgroundColor = CSSTheme.border
            nativeCard.addSubview(sep)
            NSLayoutConstraint.activate([
                sep.leadingAnchor.constraint(equalTo: nativeCard.leadingAnchor, constant: 54),
                sep.trailingAnchor.constraint(equalTo: nativeCard.trailingAnchor),
                sep.bottomAnchor.constraint(equalTo: row.bottomAnchor),
                sep.heightAnchor.constraint(equalToConstant: 0.5)
            ])
        }

        footerContainer.addSubview(nativeCard)
        footerContainer.addSubview(thanksCard)
        footerContainer.addSubview(vLabel)

        NSLayoutConstraint.activate([
            nativeCard.topAnchor.constraint(equalTo: footerContainer.topAnchor, constant: 6),
            nativeCard.leadingAnchor.constraint(equalTo: footerContainer.leadingAnchor, constant: 16),
            nativeCard.trailingAnchor.constraint(equalTo: footerContainer.trailingAnchor, constant: -16),
            nativeCard.heightAnchor.constraint(equalToConstant: 216),

            thanksCard.topAnchor.constraint(equalTo: nativeCard.bottomAnchor, constant: 12),
            thanksCard.leadingAnchor.constraint(equalTo: footerContainer.leadingAnchor, constant: 16),
            thanksCard.trailingAnchor.constraint(equalTo: footerContainer.trailingAnchor, constant: -16),

            titleLabel.topAnchor.constraint(equalTo: thanksCard.topAnchor, constant: 11),
            titleLabel.leadingAnchor.constraint(equalTo: thanksCard.leadingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: thanksCard.trailingAnchor, constant: -12),

            bodyLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            bodyLabel.leadingAnchor.constraint(equalTo: thanksCard.leadingAnchor, constant: 12),
            bodyLabel.trailingAnchor.constraint(equalTo: thanksCard.trailingAnchor, constant: -12),

            chipStack.topAnchor.constraint(equalTo: bodyLabel.bottomAnchor, constant: 9),
            chipStack.centerXAnchor.constraint(equalTo: thanksCard.centerXAnchor),
            chipStack.bottomAnchor.constraint(equalTo: thanksCard.bottomAnchor, constant: -11),

            vLabel.topAnchor.constraint(equalTo: thanksCard.bottomAnchor, constant: 12),
            vLabel.leadingAnchor.constraint(equalTo: footerContainer.leadingAnchor, constant: 16),
            vLabel.trailingAnchor.constraint(equalTo: footerContainer.trailingAnchor, constant: -16)
        ])

        self.tableView.tableFooterView = footerContainer
    }

    @objc private func openSideStoreTwitterChip() {
        self.openTwitter(username: "sidestoreio")
    }

    @objc private func openLitRittTwitterChip() {
        self.openTwitter(username: "lit_ritt")
    }

    // MARK: - 二合一助手原生行 helpers

    private func makeNativeRow(icon: String, color: UIColor, title: String, detail: String, action: Selector) -> UIView {
        let row = UIControl()
        row.translatesAutoresizingMaskIntoConstraints = false
        row.backgroundColor = .clear
        row.addTarget(self, action: action, for: .touchUpInside)

        let badge = UIImageView()
        badge.translatesAutoresizingMaskIntoConstraints = false
        badge.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .bold))
        badge.tintColor = color
        badge.contentMode = .center
        badge.backgroundColor = color.withAlphaComponent(0.14)
        badge.layer.cornerRadius = 8
        badge.isUserInteractionEnabled = false

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textColor = CSSTheme.pureBlack
        titleLabel.isUserInteractionEnabled = false

        let detailLabel = UILabel()
        detailLabel.translatesAutoresizingMaskIntoConstraints = false
        detailLabel.text = detail
        detailLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .regular)
        detailLabel.textColor = CSSTheme.mutedText
        detailLabel.lineBreakMode = .byTruncatingTail
        detailLabel.isUserInteractionEnabled = false

        let chevron = UIImageView()
        chevron.translatesAutoresizingMaskIntoConstraints = false
        chevron.image = UIImage(systemName: "chevron.right", withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .bold))
        chevron.tintColor = CSSTheme.mutedText.withAlphaComponent(0.7)
        chevron.isUserInteractionEnabled = false

        row.addSubview(badge)
        row.addSubview(titleLabel)
        row.addSubview(detailLabel)
        row.addSubview(chevron)
        NSLayoutConstraint.activate([
            badge.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 14),
            badge.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            badge.widthAnchor.constraint(equalToConstant: 30),
            badge.heightAnchor.constraint(equalToConstant: 30),
            titleLabel.leadingAnchor.constraint(equalTo: badge.trailingAnchor, constant: 12),
            titleLabel.topAnchor.constraint(equalTo: row.topAnchor, constant: 8),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: chevron.leadingAnchor, constant: -8),
            detailLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            detailLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 1),
            detailLabel.trailingAnchor.constraint(lessThanOrEqualTo: chevron.leadingAnchor, constant: -8),
            chevron.trailingAnchor.constraint(equalTo: row.trailingAnchor, constant: -16),
            chevron.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        return row
    }

    private func makeNativeLoopbackRow() -> UIView {
        let row = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false

        let badge = UIImageView()
        badge.translatesAutoresizingMaskIntoConstraints = false
        badge.image = UIImage(systemName: "arrow.triangle.2.circlepath", withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .bold))
        badge.tintColor = CSSTheme.green
        badge.contentMode = .center
        badge.backgroundColor = CSSTheme.green.withAlphaComponent(0.14)
        badge.layer.cornerRadius = 8

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "回环模式"
        titleLabel.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textColor = CSSTheme.pureBlack

        let detailLabel = UILabel()
        detailLabel.translatesAutoresizingMaskIntoConstraints = false
        detailLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .regular)
        detailLabel.textColor = CSSTheme.mutedText
        detailLabel.lineBreakMode = .byTruncatingTail
        self.loopbackStateLabel = detailLabel

        let toggle = UISwitch()
        toggle.translatesAutoresizingMaskIntoConstraints = false
        // 回环开 = useLocalVPN 关；回环关 = LocalDevVPN（useLocalVPN 开，默认开）
        toggle.isOn = !UserDefaults.standard.useLocalVPN
        toggle.addTarget(self, action: #selector(loopbackSwitchChanged(_:)), for: .valueChanged)
        self.loopbackSwitch = toggle
        updateLoopbackStateLabel()

        row.addSubview(badge)
        row.addSubview(titleLabel)
        row.addSubview(detailLabel)
        row.addSubview(toggle)
        NSLayoutConstraint.activate([
            badge.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 14),
            badge.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            badge.widthAnchor.constraint(equalToConstant: 30),
            badge.heightAnchor.constraint(equalToConstant: 30),
            titleLabel.leadingAnchor.constraint(equalTo: badge.trailingAnchor, constant: 12),
            titleLabel.topAnchor.constraint(equalTo: row.topAnchor, constant: 8),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: toggle.leadingAnchor, constant: -8),
            detailLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            detailLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 1),
            detailLabel.trailingAnchor.constraint(lessThanOrEqualTo: toggle.leadingAnchor, constant: -8),
            toggle.trailingAnchor.constraint(equalTo: row.trailingAnchor, constant: -16),
            toggle.centerYAnchor.constraint(equalTo: row.centerYAnchor)
        ])
        return row
    }

    private func updateLoopbackStateLabel() {
        let loopbackOn = !UserDefaults.standard.useLocalVPN
        self.loopbackStateLabel?.text = loopbackOn ? "回环连接：开" : "回环连接：关（LocalDevVPN）"
    }

    @objc private func openProjectAddressRow() {
        if let url = URL(string: "https://github.com/pc768/SideStore-LiveContainer") {
            UIApplication.shared.open(url, options: [:])
        }
    }

    @objc private func copyQQGroupRow() {
        UIPasteboard.general.string = "1128258859"
        let alert = UIAlertController(title: "已复制", message: "QQ群号 1128258859 已复制到剪贴板", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default))
        self.present(alert, animated: true)
    }

    @objc private func loopbackSwitchChanged(_ sender: UISwitch) {
        let loopbackOn = sender.isOn
        let defaults = UserDefaults.standard
        // 与回环插件一致：回环开 -> useLocalVPN=false，RemoteServerIp/TunnelOverridePeerIp=10.7.0.1，EMProxy 关
        defaults.useLocalVPN = !loopbackOn
        if loopbackOn {
            var ip = defaults.string(forKey: "RemoteServerIp") ?? ""
            if ip.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { ip = "10.7.0.1" }
            defaults.set(ip, forKey: "RemoteServerIp")
            defaults.set(ip, forKey: "TunnelOverridePeerIp")
            defaults.enableEMPforWireguard = false
        }
        defaults.synchronize()
        updateLoopbackStateLabel()
        let alert = UIAlertController(
            title: loopbackOn ? "回环模式已开" : "回环模式已关",
            message: loopbackOn
                ? "已切换为回环连接（useLocalVPN 关）。请完全退出 SideStore 后重新打开，再连接回环刷新。"
                : "已切换为 LocalDevVPN（useLocalVPN 开）。请完全退出 SideStore 后重新打开，再连接 LocalDevVPN 刷新。",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default))
        self.present(alert, animated: true)
    }

    private static var donateQRImageCache: UIImage?
    private func donateQRImage() -> UIImage? {
        if let cached = Self.donateQRImageCache { return cached }
        let chunks = [
            "/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcHBw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEY",
            "Gh0dHx8fExciJCIeJBweHx7/2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4e",
            "Hh4eHh4eHh4eHh4eHh7/wAARCALtAigDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAA",
            "AgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6",
            "Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXG",
            "x8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREA",
            "AgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5",
            "OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPE",
            "xcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwBlFFFeIfzuFFFFABRRRQAUUUUAFFFFABRR",
            "RQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRR",
            "RQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRR",
            "RQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRR",
            "RQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRR",
            "RQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRR",
            "RQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABWx4a8M634jacaNZ/aT",
            "bhTL+8Vduc46kehrP02yutSv4bGyhM1zM22OMEAsfTmvcfgT4a1zw/Lq51jT5LQTrEIt7KdxG7PQ+4rajS55a7Hu5DlLzDEK",
            "M4vk1u16dzwy/tJ7G+msrpNk8LmORc5ww6ir+i+HNc1q2nudK02e8jtyFlMeCVJ5HGcn8K3vib4Z12w1zVdZvNPeKwmvWMcx",
            "ZSG3HjjOa9b+G2hXug/DPZa24bVLuNrny2O352HyKSemBj9aunQ5ptM68t4eliMXUpVk1GKb8/L7zwvRvCniLWDL/Z2k3Mwh",
            "YpK2Aqow6qST19qxWBVipBBBwR6V7/8ABvw34q8N3mow61BELS7Al3LOHIlB54HqD+lcf4t+FfiWfxLqFxpVrbvZSzNJETOF",
            "OG5IwfcmiWHfKmlqaYrhmvHCU6tGEud35k+nY8wpMj+8v51rWUS6L4sgi1eJWSyu1F1GAHBCn5hjvXrg8ffC/wD6AK/+C1Kz",
            "hTUt5WPMwGWUMRGXt66ptO1meWHwf4iHhweITYD+zDD5wm81PueuM5rAyv8AeX86+qG1jw//AMIKurizDaObYSi3EAP7v02d",
            "PwriB4++F+f+QCv/AILUreeHgre9Y9/HcNYGi42xCimlv1815Hl0fg7xE/h3/hIVsAdN8oy+d5qfcHU4zmufyv8AeX86+qId",
            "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",
            "R8sNj1xyfzrnKKak1swp4irSi4wk0nvZgSSxY8knJJ70UUVJiHce1b2k+MvE+lwmG01m6ERBXY7bwOO27OKwaKak47M1pV6t",
            "F3pya9GDEsxZiWYnJJOSa3vC/i7XPDUE8Ok3EUSTsGkDxBskDHesGihScXdBRr1aE+enJp90SXM0lxcS3EpBklcuxAxyTk1J",
            "pt7c6bfwX9lKYrmBw8bgA7T9DVeildrUiM5RlzJ69zrm+JXjVl2nW3A9ok/wrmL+8ur+7ku724kuLiQ5eRzkmoKKqU5S3ZvX",
            "xmIrq1Wbl6sKKKKk5gooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiii",
            "gAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiii",
            "gAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKs6ZYXup3iWen2s11cSfdji",
            "XJP/ANb3oSbdkXTpyqSUYK7ZWorvbX4R+NJ03Pa2duf7styM/wDjoNTf8Kc8Y+ul/wDgUf8A4mtfYVOx6y4ezNq6os88or0P",
            "/hTnjL10v/wKP/xNH/CnPGXrpf8A4FH/AOJo9hU7D/1dzP8A58s88or0P/hTnjL10v8A8Cj/APE0f8Kc8Zeul/8AgUf/AImj",
            "2FTsH+ruZ/8APlnnlFeh/wDCnPGXrpf/AIFH/wCJo/4U54y9dL/8Cj/8TR7Cp2D/AFdzP/nyzzyivQ/+FOeMvXS//Ao//E0f",
            "8Kc8Zeul/wDgUf8A4mj2FTsH+ruZ/wDPlnnlFeh/8Kc8Zeul/wDgUf8A4mj/AIU54y9dL/8AAo//ABNHsKnYP9Xcz/58s88o",
            "r0P/AIU54y9dL/8AAo//ABNH/CnPGXrpf/gUf/iaPYVOwf6u5n/z5Z55RXof/CnPGXrpf/gUf/iaP+FOeMvXS/8AwKP/AMTR",
            "7Cp2D/V3M/8AnyzzyivQ/wDhTnjL10v/AMCj/wDE0f8ACnPGXrpf/gUf/iaPYVOwf6u5n/z5Z55RXof/AApzxl66X/4FH/4m",
            "j/hTnjL10v8A8Cj/APE0ewqdg/1dzP8A58s88or0P/hTnjL10v8A8Cj/APE0f8Kc8Zeul/8AgUf/AImj2FTsH+ruZ/8APlnn",
            "lFeh/wDCnPGXrpf/AIFH/wCJo/4U54y9dL/8Cj/8TR7Cp2D/AFdzP/nyzzyivQ/+FOeMvXS//Ao//E0f8Kc8Zeul/wDgUf8A",
            "4mj2FTsH+ruZ/wDPlnnlFeh/8Kc8Zeul/wDgUf8A4mj/AIU54y9dL/8AAo//ABNHsKnYP9Xcz/58s88or0P/AIU54y9dL/8A",
            "Ao//ABNH/CnPGXrpf/gUf/iaPYVOwf6u5n/z5Z55RXof/CnPGXrpf/gUf/iaP+FOeMvXS/8AwKP/AMTR7Cp2D/V3M/8Anyzz",
            "yivQ/wDhTnjL10v/AMCj/wDE0f8ACnPGXrpf/gUf/iaPYVOwf6u5n/z5Z55RXof/AApzxl66X/4FH/4mj/hTnjL10v8A8Cj/",
            "APE0ewqdg/1dzP8A58s88or0P/hTnjL10v8A8Cj/APE0f8Kc8Zeul/8AgUf/AImj2FTsH+ruZ/8APlnnlFeh/wDCnPGXrpf/",
            "AIFH/wCJo/4U54x9dL/8CT/8TR7Cp2D/AFdzP/nyzzyiu9u/hJ40gQslrZ3BH8MV0M/+PAVxepWF5pt49nf2sttcR/ejkXBH",
            "v9PeplTlHdHHissxeEV69NxXmVqKKKg4QooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiig",
            "Ar6I+Aug29h4Ni1Xyx9r1Es7uRyEBIVR7cZ/GvncdRX1R8LBj4d6CB/z5R/yrrwiTk2fb8DUYzxdSbWqWnzZ0uDmlxRRXoH6",
            "iGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKMU",
            "UUAGKMUUUAGKMUUUAGKMUUUAGKMUUUAGKTFLRQAmK84+PehW1/4Qk1YRgXdgQ6uByUJAZT7c5/CvSDXLfFcA/DvXM9rNjUVF",
            "eLTPNzijGtgasZL7L/BHy1RQetFeOfhIUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQA",
            "DqK+qPhZ/wAk70H/AK8o/wCVfK46ivqj4Wf8k70H/ryj/lXZhN2fecCf7xV9F+Z01FFFd5+mBRRRQAUUUUAFFFFABRRRQAUU",
            "UUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAGuX+Kv/JOtd/683/pX",
            "UGuX+Kv/ACTrXf8Arzf+lTP4WcWY/wC6Vf8AC/yZ8snrRQetFeMfggUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFA",
            "BRRRQAUUUUAFFFFABRRRQADqK+qPhZ/yTvQf+vKP+VfK46ivqj4Wf8k70H/ryj/lXZhN2fecCf7xV9F+Z01FFFd5+mBRRRQA",
            "UUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQA",
            "GuX+Kv8AyTrXf+vN/wCldQa5f4q/8k613/rzf+lTP4WcWY/7pV/wv8mfLJ60UHrRXjH4IFFFFABRRRQAUUUUAFFFFABRRRQA",
            "UUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAA6ivqj4Wf8AJO9B/wCvKP8AlXyuOor6o+Fn/JO9B/68o/5V2YTdn3nAn+8V",
            "fRfmdNRRRXefpgUUUUAFB4FFB6GgD48uv23YLe6lgPw5kYxuyZ/tcc4OP+eVR/8ADccH/ROJP/BuP/jVfNXwp8Pad4s+N2i+",
            "HNXWVrDUdW8icRPsYqWOcHtX22P2Rfg9gH7HrX/gyb/CgDzn/huOD/onEn/g3H/xqj/huOD/AKJxJ/4Nx/8AGq9G/wCGRvg7",
            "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",
            "D5q/aX8b6N8RPjBqvivQEu00+7jgWMXUYSTKRKhyASOqnvUH7Nf/ACXvwR/2Grf/ANCr6c/4Yf0L/of9S/8ABfH/APF1u/D3",
            "9kXR/B3jjRfFMHjW/upNLvI7pYHsUVZChztJDcfWgD6bHQV5b8ZPjt4K+FOt2WkeJoNYkuLy2+0xmztlkUJuK8kuvOQa9THS",
            "vEf2hP2fdP8Ai94k0/WbzxLd6U1lZm1EcNqsoYb2fdksMfex+FAGHB+2J8J5p44UtPE+6RgozYx9Scf89a+igcjNfJNt+xLo",
            "dvcxTr491ImNw4H9nx84Of79fWq/dFAC0UUUAFFFFAAa5f4q/wDJOtd/683/AKV1Brl/ir/yTrXf+vN/6VM/hZxZj/ulX/C/",
            "yZ8snrRQetFeMfggUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQADqK+qPhZ/wAk70H/",
            "AK8o/wCVfK46ivqj4Wf8k70H/ryj/lXZhN2fecCf7xV9F+Z01FFFd5+mBRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUU",
            "UUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAGuX+Kv/JOtd/683/pXUGuX+Kv/ACTrXf8A",
            "rzf+lTP4WcWY/wC6Vf8AC/yZ8snrRQetFeMfggUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFA",
            "BRRRQADqK+qPhZ/yTvQf+vKP+VfK46ivqj4Wf8k70H/ryj/lXZhN2fecCf7xV9F+Z01FFFd5+mBRRRQAUUUUAFFFFABRRRQA",
            "UUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAGuX+Kv8AyTrXf+vN",
            "/wCldQa5f4q/8k613/rzf+lTP4WcWY/7pV/wv8mfLJ60UHrRXjH4IFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQA",
            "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",
            "UUVyHxIUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFF",
            "ABRRRQAUUUUAe46v8EdPcFtK1m4gPZJ0Ei/mMGuQ1b4QeLbMk2y2l+o7xS7T+TYr6MpD1r1JYem+h+yYnhTLK+vJyvyf9I+S",
            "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",
            "C9l/3rlv6YrRt/hl4IhwRocbkd3kdv61Swk+51Q4Hxr+KcV9/wDkfMVAIJwCCfQV9X23grwlb/6rw9pufVoA3881pQaTpcGP",
            "I02zix02QKP6VSwb7nXDgSp9usvkj5Ggsb64OILK5lP+xEx/kK07Xwj4ouceT4f1Js9M27L/ADxX1iiIgwihR6AYp2KpYRdW",
            "dtPgTDr46rfySPmK0+GPja45/sYxD1lmRf61sWfwZ8VTf6+4062H+1KzH9B/WvoTaKXFaLC00d9PgzLYfEm/meJ2fwOnOPtn",
            "iCNR38m3J/ma2rL4K+HY8G51HUbg98FUB/IZ/WvUsCjAq1QproehS4cyyntSXzuzibL4XeCrXBOkmcjvNM7f1resPDPh6wAF",
            "nomnwkd1t1z+eM1sYoq1GK2R6VLBYal8FNL5IZGiRrtjVUX0UYFPFFFUdKQUUUUDCiiigAooooAKKKKACiiigAooooAKKKKA",
            "CiiigAooooAKKKKACiiigAooooAKKKKACiiigBAKXFFFABikxS0UAJijFLRQAnNGKWigBMUYpaKAEwKMUtFACYpcUUUAIRRi",
            "looATFGBS0UAJijFLRQAmKMGlooATFGKWigAxQBRRQAmKCM0tFAABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAF",
            "FFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRmgAoppb3rG1rxVoGjA/2lqttAw/hZxu/Ic0m0tzK",
            "rXp0Y81SSS8zborzq8+MXhKBisZvbnHeODj9cVFb/GfwrK22SDUYB6vCCP8Ax0mo9tDueY+IMtT5fbRPSqK5nRPHXhbV3WOz",
            "1m3MjdI5Dsb8mxXSKwYZBBHrVpp7Ho0MTRrx5qUlJeTuOopBS0zcKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAo",
            "oooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAo",
            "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",
            "FnqVpJZ6haQXdtIMPFNGHRh7g8V5H4x/Z48G6uXn0aS50OdudsJ8yHP+43T8CK9looA+WW+Dnxb8JXIfwp4gM0OQM2d60JAz",
            "3jf5Tj0ya+oLCKSGyghlmaeRI1V5W6uQACx9yeamwKKAA14l8Dvhx4n8JfEXXtb1mG1Szvo5VhMU4diWm3jIHTivbTRgUABr",
            "xn4zfDbxz4m8WpqvhbxKNPtWtUjlhe9miHmKT8wCAjkEflXs1FAHy+37PvxC1WeMa54tspIVOd0lxPcMv0VgBn8a+hvA3hyy",
            "8JeFLDw9YM7wWce3zHA3SMSSzHHckk1tUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUU",
            "UUAFFFFABRRRQAUUUUAFFFFACYpR0oooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAoooo",
            "AKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAoooo",
            "AKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAoooo",
            "AKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKAP/2Q==",
        ]
        guard let data = Data(base64Encoded: chunks.joined()) else { return nil }
        let image = UIImage(data: data)
        Self.donateQRImageCache = image
        return image
    }

    @objc private func showDonateRow() {
        let vc = UIViewController()
        vc.view.backgroundColor = .systemBackground
        vc.title = "打赏开发者"

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "本项目免费使用"
        titleLabel.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        titleLabel.textAlignment = .center

        let bodyLabel = UILabel()
        bodyLabel.translatesAutoresizingMaskIntoConstraints = false
        bodyLabel.numberOfLines = 0
        bodyLabel.textAlignment = .center
        bodyLabel.font = UIFont.systemFont(ofSize: 14, weight: .regular)
        bodyLabel.text = "欢迎关注项目地址与社群。\n项目地址：github.com/pc768/SideStore-LiveContainer\nQQ群：1128258859"

        let qrView = UIImageView()
        qrView.translatesAutoresizingMaskIntoConstraints = false
        qrView.contentMode = .scaleAspectFit
        qrView.image = donateQRImage()

        let hintLabel = UILabel()
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        hintLabel.text = "打赏开发者 · 微信扫码"
        hintLabel.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        hintLabel.textAlignment = .center

        let saveButton = UIButton(type: .system)
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        saveButton.setTitle("保存二维码到相册", for: .normal)
        saveButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        saveButton.addAction(UIAction { [weak self] _ in
            guard let self = self, let image = self.donateQRImage() else { return }
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            hintLabel.text = "已保存到相册"
        }, for: .touchUpInside)

        let closeButton = UIButton(type: .system)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.setTitle("关闭", for: .normal)
        closeButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        closeButton.addAction(UIAction { [weak vc] _ in vc?.dismiss(animated: true) }, for: .touchUpInside)

        vc.view.addSubview(titleLabel)
        vc.view.addSubview(bodyLabel)
        vc.view.addSubview(qrView)
        vc.view.addSubview(hintLabel)
        vc.view.addSubview(saveButton)
        vc.view.addSubview(closeButton)
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: vc.view.safeAreaLayoutGuide.topAnchor, constant: 24),
            titleLabel.leadingAnchor.constraint(equalTo: vc.view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: vc.view.trailingAnchor, constant: -20),
            bodyLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 10),
            bodyLabel.leadingAnchor.constraint(equalTo: vc.view.leadingAnchor, constant: 20),
            bodyLabel.trailingAnchor.constraint(equalTo: vc.view.trailingAnchor, constant: -20),
            qrView.topAnchor.constraint(equalTo: bodyLabel.bottomAnchor, constant: 18),
            qrView.centerXAnchor.constraint(equalTo: vc.view.centerXAnchor),
            qrView.widthAnchor.constraint(equalToConstant: 260),
            qrView.heightAnchor.constraint(equalToConstant: 260),
            hintLabel.topAnchor.constraint(equalTo: qrView.bottomAnchor, constant: 12),
            hintLabel.leadingAnchor.constraint(equalTo: vc.view.leadingAnchor, constant: 20),
            hintLabel.trailingAnchor.constraint(equalTo: vc.view.trailingAnchor, constant: -20),
            saveButton.topAnchor.constraint(equalTo: hintLabel.bottomAnchor, constant: 16),
            saveButton.centerXAnchor.constraint(equalTo: vc.view.centerXAnchor),
            closeButton.topAnchor.constraint(equalTo: saveButton.bottomAnchor, constant: 12),
            closeButton.centerXAnchor.constraint(equalTo: vc.view.centerXAnchor)
        ])
        vc.modalPresentationStyle = .pageSheet
        self.present(vc, animated: true)
    }

    private func iconSpecForRow(section: Section, row: Int) -> (symbol: String, color: UIColor, showChevron: Bool)? {
        switch section {
        case .signIn:
            return ("applelogo", CSSTheme.blue, true)
        case .account:
            switch row {
            case 0: return ("person.fill", CSSTheme.blue, false)
            case 1: return ("envelope.fill", CSSTheme.purple, false)
            case 2: return ("checkmark.seal.fill", CSSTheme.green, false)
            default: return nil
            }
        case .advancedSettings:
            let items = UnifiedSettingsItem.activeItems
            guard items.indices.contains(row) else { return nil }
            return items[row].iconSpec
        default:
            return nil
        }
    }

    private func renderInlineBadgeImage(symbol: String, color: UIColor) -> UIImage {
        let resolvedColor = color.resolvedColor(with: traitCollection)
        let styleTag = (traitCollection.userInterfaceStyle == .dark) ? "dark" : "light"
        let key = "\(symbol)_\(styleTag)_\(resolvedColor.description)"
        if let cached = Self.inlineBadgeImageCache[key] {
            return cached
        }
        let size = CGSize(width: 28, height: 28)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { _ in
            let rect = CGRect(origin: .zero, size: size)
            let bgPath = UIBezierPath(roundedRect: rect, cornerRadius: 7.5)
            resolvedColor.withAlphaComponent(0.16).setFill()
            bgPath.fill()

            let borderPath = UIBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 7.5)
            resolvedColor.withAlphaComponent(0.32).setStroke()
            borderPath.lineWidth = 1.0
            borderPath.stroke()

            let config = UIImage.SymbolConfiguration(pointSize: 13.5, weight: .bold)
            if let symImg = UIImage(systemName: symbol, withConfiguration: config)?.withTintColor(resolvedColor, renderingMode: .alwaysOriginal) {
                let symOrigin = CGPoint(
                    x: (size.width - symImg.size.width) / 2.0,
                    y: (size.height - symImg.size.height) / 2.0
                )
                symImg.draw(at: symOrigin)
            }
        }
        Self.inlineBadgeImageCache[key] = image
        return image
    }

    private func attachChevronInsideCard(cell: UITableViewCell, targetCardView: UIView, section: Section, row: Int) {
        let badgeTag = 8889
        let chevronTag = 8890
        cell.contentView.viewWithTag(badgeTag)?.removeFromSuperview()
        cell.contentView.viewWithTag(chevronTag)?.removeFromSuperview()
        targetCardView.viewWithTag(chevronTag)?.removeFromSuperview()

        cell.accessoryType = .none
        cell.accessoryView = nil

        guard let spec = iconSpecForRow(section: section, row: row), spec.showChevron else { return }

        let chevronView = UIImageView()
        chevronView.tag = chevronTag
        chevronView.translatesAutoresizingMaskIntoConstraints = false
        let chevConfig = UIImage.SymbolConfiguration(pointSize: 13, weight: .bold)
        chevronView.image = UIImage(systemName: "chevron.right", withConfiguration: chevConfig)
        chevronView.tintColor = spec.color.withAlphaComponent(0.82)
        cell.contentView.addSubview(chevronView)

        NSLayoutConstraint.activate([
            chevronView.trailingAnchor.constraint(equalTo: targetCardView.trailingAnchor, constant: -18),
            chevronView.centerYAnchor.constraint(equalTo: cell.contentView.centerYAnchor)
        ])
    }

    private func resolveTargetCardView(for cell: UITableViewCell) -> UIView {
        if let cardView = cell.subviews.first(where: {
            $0 !== cell.contentView &&
            $0 !== cell.selectedBackgroundView &&
            $0 !== cell.backgroundView &&
            !($0 is UIControl)
        }) {
            return cardView
        }
        return cell.contentView
    }

    private func clearIntermediateBackgrounds(in view: UIView, keeping targetCardView: UIView) {
        for sub in view.subviews {
            if sub === targetCardView || sub is UIButton || sub is UISwitch || sub.tag == 8888 || sub.tag == 8889 || sub.tag == 8890 {
                continue
            }
            sub.backgroundColor = .clear
            clearIntermediateBackgrounds(in: sub, keeping: targetCardView)
        }
    }

    private func enforceUniformCardBackgroundOnAccountRows() {
        guard self.isViewLoaded else { return }
        let modeStyle = SettingsAppearanceMode.current.interfaceStyle
        for row in 0..<3 {
            let indexPath = IndexPath(row: row, section: Section.account.rawValue)
            guard let cell = self.tableView.cellForRow(at: indexPath) else { continue }
            cell.overrideUserInterfaceStyle = modeStyle
            cell.backgroundColor = .clear
            cell.contentView.backgroundColor = .clear
            cell.backgroundView = nil
            if #available(iOS 14.0, tvOS 14.0, *) {
                var bgConfig = UIBackgroundConfiguration.clear()
                bgConfig.backgroundColor = .clear
                cell.backgroundConfiguration = bgConfig
            }
            let targetCardView = resolveTargetCardView(for: cell)
            targetCardView.overrideUserInterfaceStyle = modeStyle
            targetCardView.backgroundColor = CSSTheme.white
            targetCardView.layer.backgroundColor = CSSTheme.cg(CSSTheme.white, for: traitCollection)
            clearIntermediateBackgrounds(in: cell.contentView, keeping: targetCardView)
        }
    }

    private func styleInnerCardOfCell(_ cell: UITableViewCell, at indexPath: IndexPath, totalRows: Int) {
        if let appearanceCell = cell as? AppearanceSelectorTableViewCell {
            appearanceCell.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
            appearanceCell.refreshAppearance(selected: SettingsAppearanceMode.current)
            return
        }

        let modeStyle = SettingsAppearanceMode.current.interfaceStyle
        cell.overrideUserInterfaceStyle = modeStyle
        cell.selectionStyle = .none
        cell.backgroundView = nil
        cell.selectedBackgroundView = UIView()
        cell.selectedBackgroundView?.backgroundColor = .clear
        if #available(iOS 14.0, tvOS 14.0, *) {
            var bgConfig = UIBackgroundConfiguration.clear()
            bgConfig.backgroundColor = .clear
            cell.backgroundConfiguration = bgConfig
        }

        cell.backgroundColor = .clear
        cell.contentView.backgroundColor = .clear

        let targetCardView = resolveTargetCardView(for: cell)
        targetCardView.overrideUserInterfaceStyle = modeStyle
        targetCardView.backgroundColor = CSSTheme.white
        targetCardView.layer.backgroundColor = CSSTheme.cg(CSSTheme.white, for: traitCollection)

        clearIntermediateBackgrounds(in: cell.contentView, keeping: targetCardView)

        let section = Section.allCases[indexPath.section]

        let effectiveTotalRows = (section == .account) ? 3 : totalRows

        var corners: CACornerMask = []
        if effectiveTotalRows == 1 {
            corners = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        } else if indexPath.row == 0 {
            corners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        } else if indexPath.row == effectiveTotalRows - 1 {
            corners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        }

        targetCardView.layer.cornerRadius = corners.isEmpty ? 0 : CSSTheme.cornerRadius
        targetCardView.layer.maskedCorners = corners
        targetCardView.layer.masksToBounds = true

        cell.layer.masksToBounds = (section == .account && indexPath.row < 3)
        if effectiveTotalRows > 1 {
            cell.layer.shadowOpacity = 0.0
        } else {
            let isDark = (traitCollection.userInterfaceStyle == .dark)
            cell.layer.shadowColor = CSSTheme.cg(CSSTheme.cardShadowColor, for: traitCollection)
            cell.layer.shadowOffset = CGSize(width: 0, height: 5)
            cell.layer.shadowRadius = 10
            cell.layer.shadowOpacity = isDark ? 0.28 : 0.07
        }

        self.attachChevronInsideCard(cell: cell, targetCardView: targetCardView, section: section, row: indexPath.row)

        let sepTag = 8888
        cell.contentView.viewWithTag(sepTag)?.removeFromSuperview()
        if indexPath.row < effectiveTotalRows - 1 {
            let sep = UIView()
            sep.tag = sepTag
            sep.backgroundColor = CSSTheme.border
            sep.translatesAutoresizingMaskIntoConstraints = false
            cell.contentView.addSubview(sep)
            NSLayoutConstraint.activate([
                sep.leadingAnchor.constraint(equalTo: targetCardView.leadingAnchor, constant: 52),
                sep.trailingAnchor.constraint(equalTo: targetCardView.trailingAnchor, constant: -16),
                sep.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor),
                sep.heightAnchor.constraint(equalToConstant: 1.0)
            ])
        }

        translateAndStyleLabelsInside(view: cell.contentView, section: section, row: indexPath.row)
    }

    private func restoreVisibleCellsCardBackground() {
        for cell in self.tableView.visibleCells {
            guard let indexPath = self.tableView.indexPath(for: cell) else { continue }
            let section = Section.allCases[indexPath.section]
            if section == .account && indexPath.row == 3 { continue }
            let totalRows = self.tableView(self.tableView, numberOfRowsInSection: indexPath.section)
            cell.setHighlighted(false, animated: false)
            cell.setSelected(false, animated: false)
            self.styleInnerCardOfCell(cell, at: indexPath, totalRows: totalRows)
        }
        self.enforceUniformCardBackgroundOnAccountRows()
    }

    private func translateStaticText(_ text: String) -> String {
        let cleaned = text
            .replacingOccurrences(of: "\u{FFFC}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let dictionary: [String: String] = [
            "Sign in with Apple ID": "Đăng nhập bằng ID Apple",
            "Sign In with Apple ID": "Đăng nhập bằng ID Apple",
            "Sign In": "Đăng nhập",
            "Name": "Họ tên",
            "Email": "Email",
            "Type": "Loại tài khoản",
            "Account Type": "Loại tài khoản",
            "Free Developer Account": "Nhà phát triển Miễn phí",
            "Tài khoản Nhà phát triển Miễn phí": "Nhà phát triển Miễn phí",
            "Regular Account": "Tài khoản Miễn phí",
            "Developer Account": "Nhà phát triển",
            "Paid Developer Account": "Nhà phát triển Trả phí",
            "Tài khoản Nhà phát triển Trả phí": "Nhà phát triển Trả phí",
            "Individual": "Cá nhân",
            "Organization": "Tổ chức",
            "Unknown": "Không xác định",

            "Error Log": "Nhật ký lỗi hệ thống",
            "View Error Log": "Xem nhật ký lỗi hệ thống",
            "Clear Cache": "Xóa bộ nhớ đệm (Cache)",

            "Anisette Servers": "Máy chủ Anisette",
            "Anisette Server": "Máy chủ Anisette",
            "Pairing File Management": "Pairing & Thiết bị ghép nối",
            "Manage Pairing File": "Pairing & Thiết bị ghép nối",
            "Reset Pairing File": "Pairing & Thiết bị ghép nối",
            "Pairing File": "Pairing & Thiết bị ghép nối",
            "Pairing & Thiết bị ghép nối": "Pairing & Thiết bị ghép nối",
            "View Refresh Attempts": "Lịch sử làm mới ứng dụng",
            "Refresh Attempts": "Lịch sử làm mới ứng dụng",
            "Refresh SideJITServer": "Cấu hình máy chủ SideJITServer",
            "SideJITServer": "Cấu hình máy chủ SideJITServer",
            "Certificate Management": "Quản lý chứng chỉ (Certificate)",
            "Certificates Management": "Quản lý chứng chỉ (Certificate)",
            "User Customizations": "Tùy chỉnh giao diện & người dùng"
        ]

        return dictionary[cleaned] ?? cleaned
    }

    private func translateAndStyleLabelsInside(view: UIView, section: Section, row: Int) {
        let activeItems = UnifiedSettingsItem.activeItems
        let isClearCacheRow = (section == .advancedSettings && activeItems.indices.contains(row) && activeItems[row] == .clearCache)
        let isPairingRow = (section == .advancedSettings && activeItems.indices.contains(row) && activeItems[row] == .pairingAndDevices)
        let rowIconSpec = iconSpecForRow(section: section, row: row)

        for subview in view.subviews {
            if let label = subview as? UILabel {
                if subview.superview is UIButton {
                    continue
                }
                label.backgroundColor = .clear

                if label == self.accountNameLabel || label == self.accountEmailLabel || label == self.accountTypeLabel {
                    if label == self.accountTypeLabel, let typeText = label.text {
                        label.text = translateStaticText(typeText)
                    }
                    label.textColor = (label == self.accountNameLabel) ? CSSTheme.blue : CSSTheme.purple
                    label.font = UIFont.systemFont(ofSize: 14.5, weight: .bold)
                    label.textAlignment = .right
                    label.adjustsFontSizeToFitWidth = true
                    label.minimumScaleFactor = 0.8
                } else {
                    let rawText = label.attributedText?.string ?? label.text ?? ""
                    let cleanText = isPairingRow ? "Pairing & Thiết bị ghép nối" : translateStaticText(rawText)
                    guard !cleanText.isEmpty else { continue }

                    let font: UIFont
                    let textColor: UIColor

                    if section == .signIn {
                        textColor = CSSTheme.blue
                        font = UIFont.systemFont(ofSize: 16, weight: .bold)
                    } else if isClearCacheRow {
                        textColor = CSSTheme.magenta
                        font = UIFont.systemFont(ofSize: 15.5, weight: .bold)
                    } else if label.textColor == .systemRed && !isPairingRow {
                        textColor = CSSTheme.magenta
                        font = UIFont.systemFont(ofSize: 15.5, weight: .semibold)
                    } else {
                        textColor = CSSTheme.pureBlack
                        font = UIFont.systemFont(ofSize: 15.5, weight: .bold)
                    }

                    label.textAlignment = .left

                    if let spec = rowIconSpec {
                        let badgeImg = renderInlineBadgeImage(symbol: spec.symbol, color: spec.color)
                        let attachment = NSTextAttachment()
                        attachment.image = badgeImg
                        let yOffset = (font.capHeight - 28.0) / 2.0
                        attachment.bounds = CGRect(x: 0, y: yOffset, width: 28, height: 28)

                        let fullAttr = NSMutableAttributedString(attachment: attachment)
                        fullAttr.append(NSAttributedString(
                            string: "   " + cleanText,
                            attributes: [
                                .font: font,
                                .foregroundColor: textColor
                            ]
                        ))
                        label.attributedText = fullAttr
                    } else {
                        label.text = cleanText
                        label.font = font
                        label.textColor = textColor
                    }
                }
            }
            translateAndStyleLabelsInside(view: subview, section: section, row: row)
        }
    }

    @objc private func toggleAccountDetailsVisibility(_ sender: UIButton) {
        self.isAccountDetailsExpanded.toggle()

        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.5, options: .curveEaseInOut) {
            self.tableView.beginUpdates()
            self.tableView.endUpdates()

            if let headerView = self.tableView.headerView(forSection: Section.account.rawValue) as? SettingsHeaderFooterView {
                self.prepare(headerView, for: .account, isHeader: true)
            }

            for row in 0..<3 {
                let idx = IndexPath(row: row, section: Section.account.rawValue)
                if let cell = self.tableView.cellForRow(at: idx) {
                    cell.alpha = self.isAccountDetailsExpanded ? 1.0 : 0.0
                    cell.isHidden = !self.isAccountDetailsExpanded
                    self.styleInnerCardOfCell(cell, at: idx, totalRows: 3)
                }
            }
            self.enforceUniformCardBackgroundOnAccountRows()
        } completion: { [weak self] _ in
            self?.restoreVisibleCellsCardBackground()
        }
    }
}

private extension SettingsViewController
{
    private func getVersionAttributedString() -> NSAttributedString {
        var appVersion = Bundle.Info.activeBundleVersion
        appVersion = appVersion.replacingOccurrences(of: "Version ", with: "Phiên bản ")
        let iosVersion = "iOS \(UIDevice.current.systemVersion) (Bản dựng \(ProcessInfo.processInfo.operatingSystemBuild))"

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        paragraphStyle.lineSpacing = 4

        let fullString = NSMutableAttributedString()

        let appVersionAttr = NSAttributedString(
            string: "📦 " + appVersion,
            attributes: [
                .font: UIFont.systemFont(ofSize: 13.5, weight: .bold),
                .foregroundColor: CSSTheme.blue,
                .paragraphStyle: paragraphStyle
            ]
        )

        let iosVersionAttr = NSAttributedString(
            string: "\n" + iosVersion,
            attributes: [
                .font: UIFont.systemFont(ofSize: 11.5, weight: .semibold),
                .foregroundColor: CSSTheme.purple,
                .paragraphStyle: paragraphStyle
            ]
        )

        fullString.append(appVersionAttr)
        fullString.append(iosVersionAttr)
        return fullString
    }

    @objc private func copyVersionLabelTapped() {
        let appVersion = Bundle.Info.activeBundleVersion
        let iosVersion = "iOS \(UIDevice.current.systemVersion) (\(ProcessInfo.processInfo.operatingSystemBuild))"
        let fullText = "\(appVersion)\n\(iosVersion)"
        #if !os(tvOS)
        UIPasteboard.general.string = fullText.hasPrefix("Version ") ? String(fullText.dropFirst("Version ".count)) : fullText
        #endif

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        let attributed = NSMutableAttributedString(
            string: "Đã sao chép phiên bản! ",
            attributes: [
                .font: UIFont.systemFont(ofSize: 14, weight: .bold),
                .foregroundColor: CSSTheme.blue,
                .paragraphStyle: paragraphStyle
            ]
        )
        attributed.append(NSAttributedString(string: "✓", attributes: [
            .font: UIFont.systemFont(ofSize: 14, weight: .bold),
            .foregroundColor: CSSTheme.green
        ]))

        self.versionLabel?.attributedText = attributed
        if let footerLabel = self.tableView.tableFooterView?.viewWithTag(7771) as? UILabel {
            footerLabel.attributedText = attributed
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self = self else { return }
            let normalAttr = self.getVersionAttributedString()
            self.versionLabel?.attributedText = normalAttr
            if let footerLabel = self.tableView.tableFooterView?.viewWithTag(7771) as? UILabel {
                footerLabel.attributedText = normalAttr
            }
        }
    }

    private func update()
    {
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            let currentActiveTeam = try? await AuthManager.shared.getAuthenticatedTeam()
            let appleID = AuthManager.shared.currentAppleID
            verboseLog("[SettingsVC] update() called. activeTeam: \(currentActiveTeam?.identifier ?? "nil"), account: \(appleID ?? "nil")")

            if let team = currentActiveTeam, AuthManager.shared.isAuthenticated
            {
                self.accountNameLabel.text = team.name
                self.accountEmailLabel.text = appleID
                self.accountTypeLabel.text = self.translateStaticText(team.type.localizedDescription)

                self.activeTeam = team
                self.startAccountVerification(for: team)
            }
            else
            {
                self.activeTeam = nil
                self.accountVerificationTask?.cancel()
                self.accountVerificationTask = nil
                self.accountStatus = .completed
                self.updateAccountCardRowStyles()
            }
            self.tableView.reloadData()
            self.restoreVisibleCellsCardBackground()
        }

        self.forceDisableRemovedSettings()

        self.disableResponseCachingSwitch?.isOn = UserDefaults.standard.responseCachingDisabled
        self.verboseOperationsLoggingSwitch?.isOn = UserDefaults.standard.isVerboseOperationsLoggingEnabled
        self.altSignVerboseLoggingSwitch?.isOn = UserDefaults.standard.isAltSignVerboseLoggingEnabled
        self.minimuxerVerboseLoggingSwitch?.isOn = UserDefaults.standard.isMinimuxerVerboseLoggingEnabled
        self.rotateLogsOnStartupSwitch?.isOn = UserDefaults.standard.isRotateLogsOnStartupEnabled
        self.recreateDatabaseSwitch?.isOn = UserDefaults.standard.recreateDatabaseOnNextStart

        if self.isViewLoaded
        {
            self.tableView.reloadData()
            self.restoreVisibleCellsCardBackground()
        }
    }

    private func startAccountVerification(for team: ALTTeam)
    {
        self.accountVerificationTask?.cancel()
        self.accountVerificationTask = Task { @MainActor [weak self] in
            guard let self = self else { return }
            if !UserDefaults.standard.isDeviceRegistered {
                self.accountStatus = .checking
                self.tableView.reloadData()
                self.updateAccountCardRowStyles()
            }
            let status = await AccountVerificationRow.verifyStatus(for: team)
            if !Task.isCancelled {
                self.accountStatus = status
                self.tableView.reloadData()
                self.updateAccountCardRowStyles()
            }
        }
    }

    private func updateAccountCardRowStyles()
    {
        guard self.isViewLoaded else { return }
        for row in 0..<3 {
            let indexPath = IndexPath(row: row, section: Section.account.rawValue)
            if let cell = self.tableView.cellForRow(at: indexPath) as? InsetGroupTableViewCell {
                if row == 0 {
                    cell.style = .top
                } else if row == 1 {
                    cell.style = .middle
                } else if row == 2 {
                    cell.style = .bottom
                }
                self.styleInnerCardOfCell(cell, at: indexPath, totalRows: 3)
            }
        }
        self.enforceUniformCardBackgroundOnAccountRows()
    }

    private func resolvePendingAccountActions()
    {
        guard let team = self.activeTeam else { return }
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            await AccountVerificationRow.resolvePendingActions(for: self.accountStatus, team: team, presentingViewController: self)
            self.startAccountVerification(for: team)
        }
    }

    private func setSectionHeaderTitle(_ label: UILabel, iconName: String, title: String) {
        let attachment = NSTextAttachment()
        let config = UIImage.SymbolConfiguration(pointSize: 13.5, weight: .heavy)
        let resolvedBlue = CSSTheme.blue.resolvedColor(with: traitCollection)
        attachment.image = UIImage(systemName: iconName, withConfiguration: config)?.withTintColor(resolvedBlue, renderingMode: .alwaysOriginal)

        let attr = NSMutableAttributedString(attachment: attachment)
        attr.append(NSAttributedString(
            string: "  " + title,
            attributes: [
                .font: UIFont.systemFont(ofSize: 14.5, weight: .heavy),
                .foregroundColor: CSSTheme.blue
            ]
        ))
        label.attributedText = attr
    }

    private func prepare(_ settingsHeaderFooterView: SettingsHeaderFooterView, for section: Section, isHeader: Bool)
    {
        settingsHeaderFooterView.primaryLabel.isHidden = !isHeader
        settingsHeaderFooterView.secondaryLabel.isHidden = isHeader
        settingsHeaderFooterView.button.isHidden = true

        settingsHeaderFooterView.primaryLabel.textColor = CSSTheme.blue
        settingsHeaderFooterView.primaryLabel.font = UIFont.systemFont(ofSize: 14.5, weight: .heavy)
        settingsHeaderFooterView.secondaryLabel.textColor = CSSTheme.mutedText
        settingsHeaderFooterView.secondaryLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)

        let toggleAccountTag = 9992
        let modeBadgeTag = 9993
        settingsHeaderFooterView.contentView.viewWithTag(toggleAccountTag)?.removeFromSuperview()
        settingsHeaderFooterView.contentView.viewWithTag(modeBadgeTag)?.removeFromSuperview()

        let underlineTag = 9991
        settingsHeaderFooterView.contentView.viewWithTag(underlineTag)?.removeFromSuperview()
        if isHeader {
            let underline = UIView()
            underline.tag = underlineTag
            underline.backgroundColor = CSSTheme.blue
            underline.layer.cornerRadius = 1.75
            underline.translatesAutoresizingMaskIntoConstraints = false
            settingsHeaderFooterView.contentView.addSubview(underline)
            NSLayoutConstraint.activate([
                underline.leadingAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.leadingAnchor),
                underline.topAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.bottomAnchor, constant: 2),
                underline.widthAnchor.constraint(equalToConstant: 38),
                underline.heightAnchor.constraint(equalToConstant: 3.5)
            ])
        }

        settingsHeaderFooterView.layoutMargins.bottom = isHeader ? 6 : 8

        switch section
        {
        case .signIn:
            if isHeader {
                setSectionHeaderTitle(settingsHeaderFooterView.primaryLabel, iconName: "person.crop.circle.fill", title: "TÀI KHOẢN APPLE ID")
            } else {
                settingsHeaderFooterView.secondaryLabel.text = "Đăng nhập bằng ID Apple của bạn để tải xuống và làm mới ứng dụng từ SideStore."
            }

        case .account:
            setSectionHeaderTitle(settingsHeaderFooterView.primaryLabel, iconName: "person.text.rectangle.fill", title: "TÀI KHOẢN")

            let toggleBtn = UIButton(type: .system)
            toggleBtn.tag = toggleAccountTag
            toggleBtn.translatesAutoresizingMaskIntoConstraints = false
            let eyeSymbol = self.isAccountDetailsExpanded ? "eye.slash.fill" : "eye.fill"
            let eyeConfig = UIImage.SymbolConfiguration(pointSize: 10.5, weight: .bold)
            toggleBtn.setImage(UIImage(systemName: eyeSymbol, withConfiguration: eyeConfig), for: .normal)
            let toggleTitle = self.isAccountDetailsExpanded ? "  Ẩn ▲  " : "  Hiện ▼  "
            toggleBtn.setTitle(toggleTitle, for: .normal)
            toggleBtn.tintColor = CSSTheme.alwaysWhite
            toggleBtn.setTitleColor(CSSTheme.alwaysWhite, for: .normal)
            toggleBtn.titleLabel?.font = UIFont.systemFont(ofSize: 11.5, weight: .bold)
            toggleBtn.backgroundColor = self.isAccountDetailsExpanded ? CSSTheme.purple : CSSTheme.blue
            toggleBtn.layer.cornerRadius = 12
            toggleBtn.layer.shadowColor = CSSTheme.cg(CSSTheme.blue, for: traitCollection)
            toggleBtn.layer.shadowOffset = CGSize(width: 0, height: 2)
            toggleBtn.layer.shadowRadius = 4
            toggleBtn.layer.shadowOpacity = 0.25
            toggleBtn.addTarget(self, action: #selector(toggleAccountDetailsVisibility(_:)), for: .touchUpInside)

            settingsHeaderFooterView.contentView.addSubview(toggleBtn)

            let signOutBtn = settingsHeaderFooterView.button!
            signOutBtn.removeTarget(nil, action: nil, for: .allEvents)
            signOutBtn.setTitle("  ĐĂNG XUẤT  ", for: .normal)
            signOutBtn.setTitleColor(CSSTheme.alwaysWhite, for: .normal)
            signOutBtn.titleLabel?.font = UIFont.systemFont(ofSize: 11, weight: .bold)
            signOutBtn.backgroundColor = CSSTheme.magenta
            signOutBtn.layer.cornerRadius = 12
            signOutBtn.layer.shadowColor = CSSTheme.cg(CSSTheme.magenta, for: traitCollection)
            signOutBtn.layer.shadowOffset = CGSize(width: 0, height: 2)
            signOutBtn.layer.shadowRadius = 5
            signOutBtn.layer.shadowOpacity = 0.3
            signOutBtn.addTarget(self, action: #selector(SettingsViewController.signOut(_:)), for: .primaryActionTriggered)
            signOutBtn.isHidden = false

            NSLayoutConstraint.activate([
                toggleBtn.leadingAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.trailingAnchor, constant: 10),
                toggleBtn.centerYAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.centerYAnchor),
                toggleBtn.heightAnchor.constraint(equalToConstant: 24)
            ])

        case .display:
            if isHeader {
                setSectionHeaderTitle(settingsHeaderFooterView.primaryLabel, iconName: "paintbrush.pointed.fill", title: "GIAO DIỆN HIỂN THỊ")

                let modePill = UILabel()
                modePill.tag = modeBadgeTag
                modePill.translatesAutoresizingMaskIntoConstraints = false
                modePill.text = "  \(SettingsAppearanceMode.current.badgeText)  "
                modePill.font = UIFont.systemFont(ofSize: 11, weight: .bold)
                modePill.textColor = CSSTheme.purple
                modePill.backgroundColor = CSSTheme.purple.withAlphaComponent(0.14)
                modePill.layer.cornerRadius = 10
                modePill.layer.borderWidth = 1.0
                modePill.layer.borderColor = CSSTheme.cg(CSSTheme.purple.withAlphaComponent(0.30), for: traitCollection)
                modePill.clipsToBounds = true
                settingsHeaderFooterView.contentView.addSubview(modePill)

                NSLayoutConstraint.activate([
                    modePill.trailingAnchor.constraint(equalTo: settingsHeaderFooterView.contentView.trailingAnchor, constant: -20),
                    modePill.centerYAnchor.constraint(equalTo: settingsHeaderFooterView.primaryLabel.centerYAnchor),
                    modePill.heightAnchor.constraint(equalToConstant: 21)
                ])
            } else {
                settingsHeaderFooterView.secondaryLabel.text = ""
            }

        case .advancedSettings:
            if isHeader {
                setSectionHeaderTitle(settingsHeaderFooterView.primaryLabel, iconName: "slider.horizontal.below.square.filled.and.square", title: "TRUNG TÂM CÀI ĐẶT & HỆ THỐNG")
            } else {
                settingsHeaderFooterView.secondaryLabel.text = ""
            }

        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            break
        }
    }

    private func preferredHeight(for settingsHeaderFooterView: SettingsHeaderFooterView, in section: Section, isHeader: Bool) -> CGFloat
    {
        let widthConstraint = settingsHeaderFooterView.contentView.widthAnchor.constraint(equalToConstant: tableView.bounds.width)
        NSLayoutConstraint.activate([widthConstraint])
        defer { NSLayoutConstraint.deactivate([widthConstraint]) }

        self.prepare(settingsHeaderFooterView, for: section, isHeader: isHeader)

        let size = settingsHeaderFooterView.contentView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        if (section == .account || section == .display) && isHeader {
            return max(34, size.height)
        }
        return size.height + (isHeader ? 4 : 0)
    }

    private func isSectionHidden(_ section: Section) -> Bool
    {
        switch section {
        case .signIn, .account, .display, .advancedSettings:
            return false
        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            return true
        }
    }
}

private extension SettingsViewController
{
    private func signIn()
    {
        debugLog("[SettingsVC] signIn() invoked by user action")
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                let result = try await AuthManager.shared.signIn(presentingViewController: self)
                debugLog("[SettingsVC] signIn() authentication succeeded for team: \(result.team.name) (\(result.team.identifier))")
            } catch is CancellationError {
                debugLog("[SettingsVC] signIn() authentication cancelled by user")
            } catch {
                debugLog("[SettingsVC] signIn() authentication failed with error: \(error)")
                let toastView = ToastView(error: error)
                toastView.show(in: self.view)
            }

            debugLog("[SettingsVC] signIn() calling update()...")
            self.update()
        }
    }

    @objc private func signOut(_ sender: UIBarButtonItem)
    {
        debugLog("[SettingsVC] signOut() invoked by user action")
        let contentVC = SignOutAlertViewController()

        let alertController = UIAlertController(
            title: "Đăng xuất tài khoản",
            message: "Bạn có chắc chắn muốn đăng xuất không? Bạn sẽ không thể cài đặt hoặc làm mới ứng dụng sau khi đăng xuất.",
            preferredStyle: .alert
        )

        alertController.setValue(contentVC, forKey: "contentViewController")

        let cancelAction = UIAlertAction(title: "Hủy", style: .cancel, handler: nil)

        let signOutAction = UIAlertAction(title: "Đăng xuất", style: .destructive) { [weak self] _ in
            let keepCert = contentVC.isChecked
            let keepAnisette = contentVC.isKeepAnisetteChecked
            let keepAnisetteHeaders = contentVC.isKeepAnisetteHeadersChecked
            let keepSideSignHeaders = contentVC.isKeepSideSignHeadersChecked
            Task { @MainActor [weak self] in
                await AuthManager.shared.signOut(
                    keepCertificate: keepCert,
                    keepAnisetteData: keepAnisette,
                    keepAnisetteHeaders: keepAnisetteHeaders,
                    keepSideSignHeaders: keepSideSignHeaders
                )
                self?.update()
            }
        }

        alertController.addAction(cancelAction)
        alertController.addAction(signOutAction)

        self.present(alertController, animated: true, completion: nil)
    }

    @IBAction private func toggleDisableAppLimit(_ sender: UISwitch) {
        sender.setOn(false, animated: false)
        UserDefaults.standard.isAppLimitDisabled = false
    }

    @IBAction private func toggleIsBackgroundRefreshEnabled(_ sender: UISwitch) {
        sender.setOn(false, animated: false)
        UserDefaults.standard.isBackgroundRefreshEnabled = false
    }

    @IBAction private func toggleNoIdleTimeoutEnabled(_ sender: UISwitch) {
        sender.setOn(false, animated: false)
        UserDefaults.standard.isIdleTimeoutDisableEnabled = false
    }

    @IBAction private func toggleVerboseOperationsLogging(_ sender: UISwitch) {
        UserDefaults.standard.isVerboseOperationsLoggingEnabled = sender.isOn
    }

    @IBAction private func toggleAltSignVerboseLogging(_ sender: UISwitch) {
        UserDefaults.standard.isAltSignVerboseLoggingEnabled = sender.isOn
        AltSign.setLogging(sender.isOn)
    }

    @IBAction private func toggleMinimuxerVerboseLogging(_ sender: UISwitch) {
        UserDefaults.standard.isMinimuxerVerboseLoggingEnabled = sender.isOn
        minimuxerSetLogging(sender.isOn)
    }

    @IBAction private func toggleRotateLogsOnStartup(_ sender: UISwitch) {
        UserDefaults.standard.isRotateLogsOnStartupEnabled = sender.isOn
        let suffixFormat: SuffixFormat = sender.isOn ? .timestamp : .none
        let appDelegate = UIApplication.shared.delegate as! AppDelegate
        appDelegate.consoleLog.updateConfiguration(baseName: "console", suffixFormat: suffixFormat, policy: .immediate)
    }

    @IBAction private func toggleRecreateDatabaseSwitch(_ sender: UISwitch) {
        UserDefaults.standard.recreateDatabaseOnNextStart = sender.isOn
        guard sender.isOn else { return }

        DispatchQueue.global().async {
            for time in (1...3).reversed() {
                DispatchQueue.main.async {
                    guard UserDefaults.standard.recreateDatabaseOnNextStart else { return }
                    let toast = ToastView(text: "Đã lên lịch xóa Cơ sở dữ liệu ở lần mở tới", detailText: "Ứng dụng sẽ đóng sau \(time) giây...")
                    toast.tintColor = CSSTheme.purple
                    toast.preferredDuration = 1
                    toast.show(in: self)
                }
                sleep(1)
            }

            DispatchQueue.main.async {
                guard UserDefaults.standard.recreateDatabaseOnNextStart else { return }
                exit(0)
            }
        }
    }

    @IBAction private func toggleEnableBetaUpdates(_ sender: UISwitch) {
        sender.setOn(false, animated: false)
        UserDefaults.standard.isBetaUpdatesEnabled = false
    }

    @IBAction private func toggleDisableResponseCaching(_ sender: UISwitch) {
        UserDefaults.standard.responseCachingDisabled = sender.isOn
    }

    private func clearCache()
    {
        let makeCacheTitle: (String) -> String = { sizeString in
            String(format: "Dung lượng đệm: %@", sizeString)
        }
        let alertController = UIAlertController(title: makeCacheTitle("Đang tính toán…"),
                                                message: "Thao tác này sẽ xóa toàn bộ tệp tạm thời cũng như bản sao lưu của các ứng dụng đã gỡ cài đặt.",
                                                preferredStyle: .actionSheet)
        alertController.addAction(UIAlertAction(title: "Hủy", style: .cancel) { [weak self] _ in
            self?.tableView.indexPathForSelectedRow.map { self?.tableView.deselectRow(at: $0, animated: true) }
            self?.restoreVisibleCellsCardBackground()
        })
        alertController.addAction(UIAlertAction(title: "Xóa bộ nhớ đệm", style: .destructive) { [weak self] _ in
            AppManager.shared.clearAppCache { result in
                DispatchQueue.main.async {
                    self?.tableView.indexPathForSelectedRow.map { self?.tableView.deselectRow(at: $0, animated: true) }
                    self?.restoreVisibleCellsCardBackground()
                    switch result {
                    case .success: break
                    case .failure(let error):
                        let alertController = UIAlertController(title: "Không thể xóa bộ nhớ đệm", message: error.localizedDescription, preferredStyle: .alert)
                        alertController.addAction(.ok)
                        self?.present(alertController, animated: true)
                    }
                }
            }
        })

        if let popoverController = alertController.popoverPresentationController {
            popoverController.sourceView = self.view
            popoverController.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 0, height: 0)
        }

        self.present(alertController, animated: true)

        CacheManager.shared.formattedCacheSize { [weak alertController] sizeString in
            DispatchQueue.main.async {
                alertController?.title = makeCacheTitle(sizeString)
            }
        }
    }

    @IBAction private func handleDebugModeGesture(_ gestureRecognizer: UISwipeGestureRecognizer)
    {
        UserDefaults.standard.isDebugModeEnabled = false
    }

    private func openTwitter(username: String)
    {
        let twitterAppURL = URL(string: "twitter://user?screen_name=" + username)!
        UIApplication.shared.open(twitterAppURL, options: [:]) { (success) in
            if success {
                if let selectedIndexPath = self.tableView.indexPathForSelectedRow {
                    self.tableView.deselectRow(at: selectedIndexPath, animated: true)
                }
            } else {
                let safariURL = URL(string: "https://twitter.com/" + username)!
                self.openWebURL(safariURL, preferredTintColor: CSSTheme.blue)
            }
        }
    }

    private func openMastodon(username: String)
    {
        let components = username.split(separator: "@")
        guard components.count == 2 else { return }
        let server = String(components[1])
        let username = "@" + String(components[0])
        guard let serverURL = URL(string: "https://" + server) else { return }
        let mastodonURL = serverURL.appendingPathComponent(username)
        UIApplication.shared.open(mastodonURL, options: [:])
    }

    private func openThreads(username: String)
    {
        let safariURL = URL(string: "https://www.threads.net/@" + username)!
        UIApplication.shared.open(safariURL, options: [:])
    }

    @IBAction private func followAltStoreMastodon() { self.openMastodon(username: "@sidestoreio@fosstodon.org") }
    @IBAction private func followAltStoreThreads() { self.openThreads(username: "sidestore.io") }
    @IBAction private func followAltStoreTwitter() { self.openTwitter(username: "sidestoreio") }
    @objc @IBAction private func followAltStoreGitHub() { UIApplication.shared.open(AppConstants.URLs.sideStoreGitHub, options: [:]) }

    private func presentAnisetteSheet() {
        let sheetView = SettingsAnisetteSheetView(onDismiss: { [weak self] in
            DispatchQueue.main.async {
                self?.restoreVisibleCellsCardBackground()
            }
        })
        let hostingController = UIHostingController(rootView: sheetView)
        hostingController.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
        hostingController.presentationController?.delegate = self
        self.present(hostingController, animated: true) { [weak self] in
            self?.restoreVisibleCellsCardBackground()
        }
    }

    private func presentPairingSheet() {
        let sheetView = SettingsPairingSheetView(onDismiss: { [weak self] in
            DispatchQueue.main.async {
                self?.restoreVisibleCellsCardBackground()
            }
        })
        let hostingController = UIHostingController(rootView: sheetView)
        hostingController.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
        hostingController.presentationController?.delegate = self
        self.present(hostingController, animated: true) { [weak self] in
            self?.restoreVisibleCellsCardBackground()
        }
    }
}

extension SettingsViewController: UIAdaptivePresentationControllerDelegate {
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        self.restoreVisibleCellsCardBackground()
    }
}

private extension SettingsViewController
{
    @objc private func openPatreonSettings(_ notification: Notification)
    {
    }

    @objc private func openErrorLog(_: Notification) {
        guard self.presentedViewController == nil else { return }
        self.navigationController?.popViewController(animated: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.performSegue(withIdentifier: "showErrorLog", sender: nil)
        }
    }
}

extension SettingsViewController
{
    override func numberOfSections(in tableView: UITableView) -> Int
    {
        return Section.allCases.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String?
    {
        return nil
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String?
    {
        return nil
    }

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool
    {
        return false
    }

    override func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool
    {
        return false
    }

    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat
    {
        let section = Section.allCases[indexPath.section]
        if isSectionHidden(section) {
            return 0.0
        }

        if section == .display {
            return 107.0
        }

        if section == .account {
            if indexPath.row < 3 && !self.isAccountDetailsExpanded {
                return 0.0
            }
            if indexPath.row < 3 {
                return 48.0
            }
            if indexPath.row == 3 {
                return AccountVerificationRow.preferredHeight
            }
        }

        if section == .advancedSettings {
            let activeItems = UnifiedSettingsItem.activeItems
            guard activeItems.indices.contains(indexPath.row) else { return 0.0 }
            let baseHeight = super.tableView(tableView, heightForRowAt: activeItems[indexPath.row].originalIndexPath)
            return max(baseHeight, 50.0)
        }

        return max(super.tableView(tableView, heightForRowAt: indexPath), 50.0)
    }

    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath)
    {
        let section = Section.allCases[indexPath.section]

        if section == .display {
            if let appearanceCell = cell as? AppearanceSelectorTableViewCell {
                appearanceCell.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
                appearanceCell.refreshAppearance(selected: SettingsAppearanceMode.current)
            }
            return
        }

        let totalRows = self.tableView(tableView, numberOfRowsInSection: indexPath.section)

        if section == .account {
            if indexPath.row < 3 {
                cell.clipsToBounds = true
                cell.isHidden = !self.isAccountDetailsExpanded
                cell.alpha = self.isAccountDetailsExpanded ? 1.0 : 0.0
            }

            if let insetCell = cell as? InsetGroupTableViewCell {
                if indexPath.row == 0 {
                    insetCell.style = .top
                } else if indexPath.row == 1 {
                    insetCell.style = .middle
                } else if indexPath.row == 2 {
                    insetCell.style = .bottom
                }
            } else if indexPath.row == 3, let actionCell = cell as? AccountVerificationRow {
                actionCell.style = .single
                actionCell.backgroundColor = .clear
                actionCell.contentView.backgroundColor = .clear
                if #available(iOS 14.0, tvOS 14.0, *) {
                    actionCell.backgroundConfiguration = .clear()
                }
                return
            }
        }

        self.styleInnerCardOfCell(cell, at: indexPath, totalRows: totalRows)

        if section == .account && indexPath.row < 3 {
            DispatchQueue.main.async { [weak self, weak cell] in
                guard let self = self, let cell = cell else { return }
                self.styleInnerCardOfCell(cell, at: indexPath, totalRows: 3)
            }
        }
    }

    override func tableView(_ tableView: UITableView, indentationLevelForRowAt indexPath: IndexPath) -> Int
    {
        let section = Section.allCases[indexPath.section]
        if section == .display || (section == .account && indexPath.row == 3) {
            return 0
        }
        if section == .advancedSettings {
            let activeItems = UnifiedSettingsItem.activeItems
            guard activeItems.indices.contains(indexPath.row) else { return 0 }
            return super.tableView(tableView, indentationLevelForRowAt: activeItems[indexPath.row].originalIndexPath)
        }
        return super.tableView(tableView, indentationLevelForRowAt: indexPath)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return 0
        case .signIn: return (self.activeTeam == nil) ? 1 : 0
        case .account: return (self.activeTeam == nil) ? 0 : (self.accountStatus == .completed ? 3 : 4)
        case .display: return 1
        case .advancedSettings: return UnifiedSettingsItem.activeItems.count
        default: return 0
        }
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell
    {
        let section = Section.allCases[indexPath.section]

        if section == .display {
            let cell = tableView.dequeueReusableCell(withIdentifier: AppearanceSelectorTableViewCell.reuseIdentifier) as? AppearanceSelectorTableViewCell
                ?? AppearanceSelectorTableViewCell(style: .default, reuseIdentifier: AppearanceSelectorTableViewCell.reuseIdentifier)
            cell.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
            cell.refreshAppearance(selected: SettingsAppearanceMode.current)
            cell.onSelectMode = { [weak self] mode in
                self?.applyAppearanceModeSelection(mode)
            }
            return cell
        }

        if section == .account && indexPath.row == 3 {
            let cell = tableView.dequeueReusableCell(withIdentifier: AccountVerificationRow.reuseIdentifier) as? AccountVerificationRow
                ?? AccountVerificationRow()
            cell.configure(with: self.accountStatus)
            cell.style = .single
            return cell
        }

        let effectiveIndexPath: IndexPath
        if section == .advancedSettings {
            let activeItems = UnifiedSettingsItem.activeItems
            effectiveIndexPath = activeItems[indexPath.row].originalIndexPath
        } else {
            effectiveIndexPath = indexPath
        }

        let cell = super.tableView(tableView, cellForRowAt: effectiveIndexPath)
        cell.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
        cell.selectionStyle = .none

        if section == .account, let insetCell = cell as? InsetGroupTableViewCell {
            if indexPath.row == 0 {
                insetCell.style = .top
            } else if indexPath.row == 1 {
                insetCell.style = .middle
            } else if indexPath.row == 2 {
                insetCell.style = .bottom
            }
            let targetCardView = self.resolveTargetCardView(for: insetCell)
            targetCardView.backgroundColor = CSSTheme.white
        }

        if section == .advancedSettings,
           let insetCell = cell as? InsetGroupTableViewCell {
            let total = self.tableView(tableView, numberOfRowsInSection: indexPath.section)
            if total == 1 {
                insetCell.style = .single
            } else if indexPath.row == 0 {
                insetCell.style = .top
            } else if indexPath.row == total - 1 {
                insetCell.style = .bottom
            } else {
                insetCell.style = .middle
            }
            let targetCardView = self.resolveTargetCardView(for: insetCell)
            targetCardView.backgroundColor = CSSTheme.white
        }

        return cell
    }

    override func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView?
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return nil
        case .signIn where self.activeTeam != nil: return nil
        case .account where self.activeTeam == nil: return nil
        case .signIn, .account, .display, .advancedSettings:
            let headerView = tableView.dequeueReusableHeaderFooterView(withIdentifier: "HeaderFooterView") as! SettingsHeaderFooterView
            self.prepare(headerView, for: section, isHeader: true)
            return headerView

        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            return nil
        }
    }

    override func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView?
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return nil
        case .signIn where self.activeTeam != nil: return nil
        case .signIn, .display, .advancedSettings:
            let footerView = tableView.dequeueReusableHeaderFooterView(withIdentifier: "HeaderFooterView") as! SettingsHeaderFooterView
            self.prepare(footerView, for: section, isHeader: false)
            return footerView

        case .account, .patreon, .appRefresh, .credits, .techyThings, .instructions, .betaTesting, .diagnostics:
            return nil
        }
    }

    override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return 0.01
        case .signIn where self.activeTeam != nil: return 0.01
        case .account where self.activeTeam == nil: return 0.01
        case .signIn, .account, .display, .advancedSettings:
            return self.preferredHeight(for: self.prototypeHeaderFooterView, in: section, isHeader: true)
        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            return 0.01
        }
    }

    override func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat
    {
        let section = Section.allCases[section]
        switch section
        {
        case _ where isSectionHidden(section): return 0.01
        case .signIn where self.activeTeam != nil: return 0.01
        case .display: return 12.0
        case .signIn, .advancedSettings:
            return self.preferredHeight(for: self.prototypeHeaderFooterView, in: section, isHeader: false)
        case .account, .patreon, .appRefresh, .credits, .techyThings, .instructions, .betaTesting, .diagnostics:
            return 0.01
        }
    }
}

extension SettingsViewController
{
    override func tableView(_ tableView: UITableView, didHighlightRowAt indexPath: IndexPath)
    {
        let section = Section.allCases[indexPath.section]
        guard section != .display else { return }

        if let cell = tableView.cellForRow(at: indexPath) {
            if !(section == .account && indexPath.row == 3) {
                let totalRows = self.tableView(tableView, numberOfRowsInSection: indexPath.section)
                self.styleInnerCardOfCell(cell, at: indexPath, totalRows: totalRows)
            }
        }
    }

    override func tableView(_ tableView: UITableView, didUnhighlightRowAt indexPath: IndexPath)
    {
        let section = Section.allCases[indexPath.section]
        guard section != .display else { return }

        if let cell = tableView.cellForRow(at: indexPath) {
            if !(section == .account && indexPath.row == 3) {
                let totalRows = self.tableView(tableView, numberOfRowsInSection: indexPath.section)
                DispatchQueue.main.async { [weak self] in
                    self?.styleInnerCardOfCell(cell, at: indexPath, totalRows: totalRows)
                }
            }
        }
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath)
    {
        tableView.deselectRow(at: indexPath, animated: false)
        let section = Section.allCases[indexPath.section]
        if section == .display {
            return
        }

        self.restoreVisibleCellsCardBackground()

        if let cell = tableView.cellForRow(at: indexPath) {
            UIView.animate(withDuration: 0.12, animations: {
                cell.transform = CGAffineTransform(translationX: 5, y: -2).scaledBy(x: 0.98, y: 0.98)
            }) { [weak self] _ in
                self?.restoreVisibleCellsCardBackground()
                UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0.5, options: .curveEaseOut, animations: {
                    cell.transform = .identity
                }, completion: { [weak self] _ in
                    self?.restoreVisibleCellsCardBackground()
                })
            }
        }

        verboseLog("[SettingsVC] didSelectRowAt: section \(section) (index \(indexPath.section)), row \(indexPath.row)")
        switch section
        {
        case .signIn:
            self.signIn()

        case .account:
            if indexPath.row == 3 {
                self.resolvePendingAccountActions()
            }

        case .display:
            break

        case .advancedSettings:
            let activeItems = UnifiedSettingsItem.activeItems
            guard activeItems.indices.contains(indexPath.row) else { break }
            let item = activeItems[indexPath.row]

            switch item {
            case .anisetteServers:
                self.presentAnisetteSheet()

            case .pairingAndDevices:
                self.presentPairingSheet()

            case .refreshAttempts, .errorLog:
                break

            case .refreshSideJITServer:
                let vc = UIHostingController(rootView: SideJITServerConfigView())
                vc.title = nil
                vc.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
                self.navigationController?.pushViewController(vc, animated: true)

            case .certificateManagement:
                let vc = UIHostingController(rootView: CertificatesView(presentingViewController: self))
                vc.title = nil
                vc.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
                self.prepare(for: UIStoryboardSegue(identifier: "certificateManagement", source: self, destination: vc), sender: nil)

            case .userCustomizations:
                let vc = UIHostingController(rootView: UserCustomizationsView())
                vc.title = nil
                vc.overrideUserInterfaceStyle = SettingsAppearanceMode.current.interfaceStyle
                self.prepare(for: UIStoryboardSegue(identifier: "diagnostics", source: self, destination: vc), sender: nil)

            case .clearCache:
                self.clearCache()
            }

        case .patreon, .appRefresh, .instructions, .techyThings, .credits, .betaTesting, .diagnostics:
            break
        }
    }
}

#if !os(tvOS)
extension SettingsViewController: MFMailComposeViewControllerDelegate
{
    func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?)
    {
        if let error = error {
            let toastView = ToastView(error: error)
            toastView.show(in: self)
        }
        controller.dismiss(animated: true, completion: nil)
    }
}
#endif

extension SettingsViewController: UIGestureRecognizerDelegate
{
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        #if !os(tvOS)
        if gestureRecognizer === self.navigationController?.interactivePopGestureRecognizer {
            return (self.navigationController?.viewControllers.count ?? 0) > 1
        }
        #endif
        return true
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool
    {
        return true
    }
}

#if !os(tvOS)
extension SettingsViewController: INUIAddVoiceShortcutViewControllerDelegate
{
    func addVoiceShortcutViewController(_ controller: INUIAddVoiceShortcutViewController, didFinishWith voiceShortcut: INVoiceShortcut?, error: Error?)
    {
        if let indexPath = self.tableView.indexPathForSelectedRow {
            self.tableView.deselectRow(at: indexPath, animated: true)
        }
        controller.dismiss(animated: true, completion: nil)
        guard let error = error else { return }
        let toastView = ToastView(error: error)
        toastView.show(in: self)
    }

    func addVoiceShortcutViewControllerDidCancel(_ controller: INUIAddVoiceShortcutViewController)
    {
        if let indexPath = self.tableView.indexPathForSelectedRow {
            self.tableView.deselectRow(at: indexPath, animated: true)
        }
        controller.dismiss(animated: true, completion: nil)
    }
}
#endif
