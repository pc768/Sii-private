
//
//  SideJITServerConfigView.swift
//  SideStore
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

private enum SideJITCSSTheme {
    static let white = Color.white
    static let cardBackground = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 27/255, green: 31/255, blue: 48/255, alpha: 1.0)
            : UIColor.white
    })
    static let pureBlack = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 243/255, green: 246/255, blue: 252/255, alpha: 1.0)
            : UIColor(red: 15/255, green: 20/255, blue: 32/255, alpha: 1.0)
    })
    static let subText = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 175/255, green: 186/255, blue: 210/255, alpha: 1.0)
            : UIColor(red: 82/255, green: 92/255, blue: 112/255, alpha: 1.0)
    })
    static let light = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 36/255, green: 42/255, blue: 62/255, alpha: 1.0)
            : UIColor(red: 245/255, green: 248/255, blue: 255/255, alpha: 1.0)
    })
    static let border = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.11)
            : UIColor(red: 220/255, green: 226/255, blue: 236/255, alpha: 1.0)
    })
    static let innerBorder = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.09)
            : UIColor(red: 222/255, green: 229/255, blue: 240/255, alpha: 1.0)
    })
    static let cardShadow = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.black.withAlphaComponent(0.32)
            : UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.09)
    })
    static let blue = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 64/255, green: 156/255, blue: 255/255, alpha: 1.0)
            : UIColor(red: 0/255, green: 122/255, blue: 255/255, alpha: 1.0)
    })
    static let purple = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 162/255, green: 120/255, blue: 248/255, alpha: 1.0)
            : UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 1.0)
    })
    static let green = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 56/255, green: 212/255, blue: 96/255, alpha: 1.0)
            : UIColor(red: 36/255, green: 162/255, blue: 68/255, alpha: 1.0)
    })
    static let orange = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 255/255, green: 154/255, blue: 56/255, alpha: 1.0)
            : UIColor(red: 245/255, green: 122/255, blue: 16/255, alpha: 1.0)
    })
    static let red = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 255/255, green: 88/255, blue: 104/255, alpha: 1.0)
            : UIColor(red: 220/255, green: 53/255, blue: 69/255, alpha: 1.0)
    })
    static let magenta = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 255/255, green: 82/255, blue: 142/255, alpha: 1.0)
            : UIColor(red: 228/255, green: 30/255, blue: 99/255, alpha: 1.0)
    })
    static let dark = pureBlack

    static let bgGradientStart = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 17/255, green: 19/255, blue: 31/255, alpha: 1.0)
            : UIColor(red: 243/255, green: 226/255, blue: 255/255, alpha: 1.0)
    })
    static let bgGradientEnd = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 12/255, green: 23/255, blue: 38/255, alpha: 1.0)
            : UIColor(red: 224/255, green: 246/255, blue: 255/255, alpha: 1.0)
    })

    static let heroStart = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 22/255, green: 106/255, blue: 228/255, alpha: 0.92)
            : UIColor(red: 0/255, green: 123/255, blue: 255/255, alpha: 0.95)
    })
    static let heroEnd = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 98/255, green: 54/255, blue: 184/255, alpha: 0.90)
            : UIColor(red: 111/255, green: 66/255, blue: 193/255, alpha: 0.92)
    })

    static var accentUnderlineGradient: LinearGradient {
        LinearGradient(
            colors: [blue, purple],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static let cornerRadius: CGFloat = 18.0
    static let innerCornerRadius: CGFloat = 14.0
}

private struct SideJITBounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .offset(x: configuration.isPressed ? 3 : 0, y: configuration.isPressed ? -1 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

enum SideJITConnectionStatus: Equatable {
    case disabled
    case ready(latencyMs: Int, address: String)
    case discovering
    case disconnected(reason: String)
    case checking
    
    var color: Color {
        switch self {
        case .disabled: return SideJITCSSTheme.subText
        case .ready: return SideJITCSSTheme.green
        case .discovering, .checking: return SideJITCSSTheme.orange
        case .disconnected: return SideJITCSSTheme.red
        }
    }
    
    var title: String {
        switch self {
        case .disabled: return "已关闭"
        case .ready(let latency, _): return "就绪（\(latency) ms）"
        case .discovering: return "正在通过 Bonjour 查找…"
        case .checking: return "正在检查连接…"
        case .disconnected: return "无法连接"
        }
    }
}

struct SideJITResponseLog: Identifiable {
    let id = UUID()
    let timestamp: Date
    let endpoint: String
    let httpMethod: String
    let statusCode: Int
    let latencyMs: Int
    let rawPayload: String
    
    var isSuccess: Bool {
        statusCode >= 200 && statusCode < 300
    }
    
    var prettyPayload: String {
        rawPayload.prettyPrintedJSON
    }
}

public extension String {
    var prettyPrintedJSON: String {
        guard let data = self.data(using: .utf8),
              let jsonObject = try? JSONSerialization.jsonObject(with: data, options: []),
              let prettyData = try? JSONSerialization.data(withJSONObject: jsonObject, options: [.prettyPrinted, .sortedKeys]),
              let prettyString = String(data: prettyData, encoding: .utf8) else {
            return self
        }
        return prettyString
    }
}

enum SideJITDiagnosticAction: Equatable {
    case ping
    case refresh
    case version
}

struct SideJITServerConfigView: View {
    @State private var isServerEnabled: Bool = UserDefaults.standard.isSideJITServerEnabled
    @State private var customAddress: String = UserDefaults.standard.textInputSideJITServerurl ?? ""
    @State private var resolvedAddress: String = ""
    @State private var connectionStatus: SideJITConnectionStatus = UserDefaults.standard.isSideJITServerEnabled ? .checking : .disabled
    @State private var latestLog: SideJITResponseLog? = nil
    @State private var activeAction: SideJITDiagnosticAction? = nil
    @State private var showCopiedToast = false
    @State private var animateHero = false

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                gradient: Gradient(colors: [SideJITCSSTheme.bgGradientStart, SideJITCSSTheme.bgGradientEnd]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 18) {
                    heroBannerSection
                    headerSection
                    statusSection
                    configurationSection
                    diagnosticActionsSection
                    if let log = latestLog {
                        responseInspectorSection(log: log)
                    }
                    aboutSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 50)
            }
            
            if showCopiedToast {
                copiedToastView
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .navigationTitle("")
        #if !os(tvOS)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(true)
        #endif
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                animateHero = true
            }
            refreshServerState()
        }
    }
    
    private var heroBannerSection: some View {
        ZStack(alignment: .topTrailing) {
            Circle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 110, height: 110)
                .offset(x: 32, y: -42)

            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 30, height: 30)
                        Image(systemName: "bolt.shield.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }

                    Text("SideJITServer")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(SideJITCSSTheme.white)
                        .shadow(color: Color.black.opacity(0.28), radius: 4, x: 0, y: 2)
                        .multilineTextAlignment(.center)
                }
                
                Text("为 iOS 17+ 上的应用启用高速 JIT 编译")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(SideJITCSSTheme.white.opacity(0.96))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 28)
        }
        .background(
            LinearGradient(
                gradient: Gradient(colors: [SideJITCSSTheme.heroStart, SideJITCSSTheme.heroEnd]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: SideJITCSSTheme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SideJITCSSTheme.cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.32), lineWidth: 1.2)
        )
        .shadow(color: SideJITCSSTheme.blue.opacity(0.26), radius: 14, x: 0, y: 7)
        .opacity(animateHero ? 1.0 : 0.0)
        .offset(y: animateHero ? 0 : -10)
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("启用服务", icon: "power.circle.fill")
            
            cssCard {
                Toggle(isOn: $isServerEnabled) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(colors: [SideJITCSSTheme.blue.opacity(0.16), SideJITCSSTheme.purple.opacity(0.16)]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 38, height: 38)
                            
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.blue)
                        }
                        
                        VStack(alignment: .leading, spacing: 2.5) {
                            Text("开启 SideJITServer 服务器")
                                .font(.system(size: 15.5, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                            Text("iOS 17 及以上启用 JIT 必需")
                                .font(.system(size: 12.2, weight: .medium))
                                .foregroundColor(SideJITCSSTheme.subText)
                        }
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: SideJITCSSTheme.blue))
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .onChange(of: isServerEnabled) { newValue in
                    UserDefaults.standard.isSideJITServerEnabled = newValue
                    if newValue {
                        refreshServerState()
                    } else {
                        connectionStatus = .disabled
                        resolvedAddress = ""
                    }
                }
            }
        }
    }
    
    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("连接状态", icon: "antenna.radiowaves.left.and.right")
            
            cssCard {
                VStack(spacing: 0) {
                    HStack {
                        Text("状态")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.pureBlack)
                        Spacer()
                        HStack(spacing: 6) {
                            Circle()
                                .fill(connectionStatus.color)
                                .frame(width: 9, height: 9)
                                .shadow(color: connectionStatus.color.opacity(0.5), radius: 3, x: 0, y: 1)
                            Text(connectionStatus.title)
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(connectionStatus.color)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(connectionStatus.color.opacity(0.12))
                        .clipShape(Capsule())
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    
                    cssDivider
                    
                    HStack {
                        Text("解析地址")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.pureBlack)
                            .layoutPriority(1)
                        Spacer()
                        Text(!isServerEnabled ? "已关闭" : (resolvedAddress.isEmpty ? "正在解析…" : resolvedAddress))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor((!isServerEnabled || resolvedAddress.isEmpty) ? SideJITCSSTheme.pureBlack : SideJITCSSTheme.blue)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                    .contextMenu {
                        if !resolvedAddress.isEmpty {
                            SwiftUI.Button {
                                #if !os(tvOS)
                                UIPasteboard.general.string = resolvedAddress
                                showCopied()
                                #endif
                            } label: {
                                Label("复制地址", systemImage: "doc.on.doc")
                            }
                        }
                    }
                    
                    cssDivider
                    
                    HStack {
                        Text("解析模式")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.pureBlack)
                        Spacer()
                        Text(customAddress.isEmpty ? "自动（Bonjour mDNS）" : "手动（自定义）")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.purple)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(SideJITCSSTheme.purple.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                }
            }
        }
    }
    
    private var configurationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("服务器地址", icon: "globe")
            
            cssCard {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(SideJITCSSTheme.blue.opacity(0.14))
                            .frame(width: 30, height: 30)
                        Image(systemName: "link")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.blue)
                    }
                    
                    TextField(AppConstants.SideJIT.defaultServerURL, text: $customAddress)
                        .font(.system(size: 13.8, weight: .semibold, design: .monospaced))
                        .foregroundColor(SideJITCSSTheme.pureBlack)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        #if !os(tvOS)
                        .keyboardType(.URL)
                        #endif
                        .onChange(of: customAddress) { newValue in
                            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            UserDefaults.standard.textInputSideJITServerurl = trimmed.isEmpty ? nil : trimmed
                            refreshServerState()
                        }
                    
                    if !customAddress.isEmpty {
                        SwiftUI.Button {
                            customAddress = ""
                            UserDefaults.standard.textInputSideJITServerurl = nil
                            refreshServerState()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.red)
                        }
                        .buttonStyle(SideJITBounceButtonStyle())
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            
            cssSectionFooter("留空即可通过 Bonjour 协议在局域网内自动查找 SideJITServer 服务器。")
        }
    }
    
    private var diagnosticActionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("诊断与工具", icon: "wrench.and.screwdriver.fill")
            
            cssCard {
                VStack(spacing: 0) {
                    SwiftUI.Button {
                        testHealthCheck()
                    } label: {
                        HStack(spacing: 12) {
                            diagnosticIcon("network", color: SideJITCSSTheme.blue)
                            Text("检查连接（Ping）")
                                .font(.system(size: 15.5, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                            Spacer()
                            if activeAction == .ping {
                                ProgressView()
                                    .scaleEffect(0.85)
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(SideJITCSSTheme.blue)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(SideJITBounceButtonStyle())
                    .disabled(activeAction != nil)
                    
                    cssDivider
                    
                    SwiftUI.Button {
                        triggerDeviceRefresh()
                    } label: {
                        HStack(spacing: 12) {
                            diagnosticIcon("arrow.clockwise", color: SideJITCSSTheme.purple)
                            Text("刷新设备缓存（/re/）")
                                .font(.system(size: 15.5, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                            Spacer()
                            if activeAction == .refresh {
                                ProgressView()
                                    .scaleEffect(0.85)
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(SideJITCSSTheme.blue)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(SideJITBounceButtonStyle())
                    .disabled(activeAction != nil)
                    
                    cssDivider
                    
                    SwiftUI.Button {
                        queryVersionEndpoint()
                    } label: {
                        HStack(spacing: 12) {
                            diagnosticIcon("info.circle.fill", color: SideJITCSSTheme.green)
                            Text("检查版本信息（/ver/）")
                                .font(.system(size: 15.5, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                            Spacer()
                            if activeAction == .version {
                                ProgressView()
                                    .scaleEffect(0.85)
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(SideJITCSSTheme.blue)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(SideJITBounceButtonStyle())
                    .disabled(activeAction != nil)
                }
            }
        }
    }
    
    private func responseInspectorSection(log: SideJITResponseLog) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("服务器最新响应", icon: "terminal.fill")
            
            cssCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text(log.httpMethod)
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .foregroundColor(SideJITCSSTheme.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(SideJITCSSTheme.blue)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        
                        Text(log.endpoint)
                            .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                            .foregroundColor(SideJITCSSTheme.purple)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        Text(log.statusCode == 0 ? "错误" : "HTTP \(log.statusCode)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(log.isSuccess ? SideJITCSSTheme.green : SideJITCSSTheme.red)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background((log.isSuccess ? SideJITCSSTheme.green : SideJITCSSTheme.red).opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        
                        Text("\(log.latencyMs) ms")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.pureBlack)
                    }
                    
                    ScrollView(.vertical, showsIndicators: true) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            Text(log.prettyPayload)
                                .font(.system(size: 12.2, weight: .semibold, design: .monospaced))
                                .foregroundColor(SideJITCSSTheme.pureBlack)
                                .multilineTextAlignment(.leading)
                                .padding(12)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(maxHeight: 200)
                    .background(SideJITCSSTheme.light)
                    .clipShape(RoundedRectangle(cornerRadius: SideJITCSSTheme.innerCornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: SideJITCSSTheme.innerCornerRadius, style: .continuous)
                            .stroke(SideJITCSSTheme.innerBorder, lineWidth: 1.1)
                    )
                    
                    HStack {
                        Spacer()
                        SwiftUI.Button {
                            #if !os(tvOS)
                            UIPasteboard.general.string = log.prettyPayload
                            showCopied()
                            #endif
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "doc.on.doc.fill")
                                    .font(.system(size: 11.5, weight: .bold))
                                Text("复制响应")
                                    .font(.system(size: 12.5, weight: .bold))
                            }
                            .foregroundColor(SideJITCSSTheme.blue)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6.5)
                            .background(SideJITCSSTheme.blue.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                        .buttonStyle(SideJITBounceButtonStyle())
                    }
                }
                .padding(16)
            }
            .contextMenu {
                SwiftUI.Button {
                    #if !os(tvOS)
                    UIPasteboard.general.string = log.prettyPayload
                    showCopied()
                    #endif
                } label: {
                    Label("复制响应", systemImage: "doc.on.doc")
                }
            }
        }
    }
    
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            cssSectionHeader("说明", icon: "sparkles")
            
            cssCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(SideJITCSSTheme.purple.opacity(0.14))
                                .frame(width: 26, height: 26)
                            Image(systemName: "sparkles")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(SideJITCSSTheme.purple)
                        }
                        Text("SideJITServer 工作原理")
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundColor(SideJITCSSTheme.purple)
                    }
                    
                    Text("SideJITServer 可通过局域网 Wi-Fi 或 USB 线缆，将电脑上的 Apple debugserver 服务附加到 iOS 17+ 上正在运行的应用。")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(SideJITCSSTheme.subText)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Text("当 SideStore 请求启用 JIT 时，SideJITServer 会发送调试信号并立即启用 Just-In-Time（JIT）执行。")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(SideJITCSSTheme.subText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
    
    private func cssSectionHeader(_ title: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                        .fill(SideJITCSSTheme.blue.opacity(0.14))
                        .frame(width: 22, height: 22)
                    Image(systemName: icon)
                        .font(.system(size: 11.5, weight: .heavy))
                        .foregroundColor(SideJITCSSTheme.blue)
                }

                Text(title)
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundColor(SideJITCSSTheme.blue)
            }
            
            RoundedRectangle(cornerRadius: 1.75)
                .fill(SideJITCSSTheme.accentUnderlineGradient)
                .frame(width: 38, height: 3.5)
        }
        .padding(.leading, 4)
        .padding(.top, 2)
    }
    
    private func cssSectionFooter(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundColor(SideJITCSSTheme.subText)
            .padding(.horizontal, 6)
            .fixedSize(horizontal: false, vertical: true)
    }
    
    private func cssCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .background(SideJITCSSTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: SideJITCSSTheme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SideJITCSSTheme.cornerRadius, style: .continuous)
                    .stroke(SideJITCSSTheme.border, lineWidth: 1.1)
            )
            .shadow(color: SideJITCSSTheme.cardShadow, radius: 14, x: 0, y: 6)
    }
    
    private var cssDivider: some View {
        Rectangle()
            .fill(SideJITCSSTheme.border)
            .frame(height: 1)
            .padding(.horizontal, 16)
    }
    
    private func diagnosticIcon(_ systemName: String, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(color.opacity(0.14))
                .frame(width: 32, height: 32)
            Image(systemName: systemName)
                .font(.system(size: 14.5, weight: .bold))
                .foregroundColor(color)
        }
    }
    
    private var copiedToastView: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(SideJITCSSTheme.white)
            Text("已复制到剪贴板！")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(SideJITCSSTheme.white)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 11)
        .background(
            Capsule()
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [SideJITCSSTheme.blue, SideJITCSSTheme.purple]),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        )
        .shadow(color: SideJITCSSTheme.blue.opacity(0.35), radius: 8, x: 0, y: 4)
        .padding(.bottom, 20)
    }
    
    private func showCopied() {
        withAnimation(.spring(response: 0.3)) {
            showCopiedToast = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation(.spring(response: 0.3)) {
                showCopiedToast = false
            }
        }
    }
    
    private func refreshServerState() {
        guard isServerEnabled else {
            connectionStatus = .disabled
            debugLog("[SideJITConfig] refreshServerState: SideJITServer is disabled")
            return
        }
        connectionStatus = .checking
        debugLog("[SideJITConfig] refreshServerState: resolving server URL (customAddress='\(customAddress)')")
        Task {
            let serverURL = await SideJITManager.shared.resolveServerURL()
            debugLog("[SideJITConfig] refreshServerState: resolved serverURL='\(serverURL)'")
            await MainActor.run {
                self.resolvedAddress = serverURL
            }
            await performPing(to: serverURL)
        }
    }
    
    private func performPing(to serverURL: String) async {
        guard let url = URL(string: serverURL) else {
            debugLog("[SideJITConfig] performPing: invalid URL string '\(serverURL)'")
            await MainActor.run {
                self.connectionStatus = .disconnected(reason: "URL 无效")
            }
            return
        }
        
        let start = Date()
        var request = URLRequest(url: url)
        request.timeoutInterval = AppConstants.SideJIT.timeout
        debugLog("[SideJITConfig] performPing: sending GET request to \(url) (timeout: \(AppConstants.SideJIT.timeout)s)")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let latency = Int(Date().timeIntervalSince(start) * 1000)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 200
            let payload = String(data: data, encoding: .utf8) ?? "<二进制数据>"
            debugLog("[SideJITConfig] performPing: success from \(url) (status=\(status), latency=\(latency)ms, bytes=\(data.count)):\n\(payload.prettyPrintedJSON)")
            
            await MainActor.run {
                if status >= 200 && status < 400 {
                    self.connectionStatus = .ready(latencyMs: latency, address: serverURL)
                } else {
                    self.connectionStatus = .disconnected(reason: "HTTP \(status)")
                }
                self.latestLog = SideJITResponseLog(
                    timestamp: Date(),
                    endpoint: "/",
                    httpMethod: "GET",
                    statusCode: status,
                    latencyMs: latency,
                    rawPayload: payload.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        } catch {
            let latency = Int(Date().timeIntervalSince(start) * 1000)
            debugLog("[SideJITConfig] performPing: request failed for \(url) after \(latency)ms with error: \(error)")
            await MainActor.run {
                self.connectionStatus = .disconnected(reason: error.localizedDescription)
                self.latestLog = SideJITResponseLog(
                    timestamp: Date(),
                    endpoint: "/",
                    httpMethod: "GET",
                    statusCode: 0,
                    latencyMs: latency,
                    rawPayload: "错误：\(error.localizedDescription)"
                )
            }
        }
    }
    
    private func testHealthCheck() {
        activeAction = .ping
        debugLog("[SideJITConfig] testHealthCheck: user triggered Test Connection (Ping)")
        Task {
            let serverURL = await SideJITManager.shared.resolveServerURL()
            await performPing(to: serverURL)
            await MainActor.run {
                self.activeAction = nil
            }
        }
    }
    
    private func triggerDeviceRefresh() {
        activeAction = .refresh
        debugLog("[SideJITConfig] triggerDeviceRefresh: user triggered Refresh Devices")
        Task {
            let serverURL = await SideJITManager.shared.resolveServerURL()
            guard let url = URL(string: "\(serverURL)/re/") else {
                debugLog("[SideJITConfig] triggerDeviceRefresh: invalid URL for '\(serverURL)/re/'")
                await MainActor.run { self.activeAction = nil }
                return
            }
            
            let start = Date()
            var request = URLRequest(url: url)
            request.timeoutInterval = AppConstants.SideJIT.timeout
            debugLog("[SideJITConfig] triggerDeviceRefresh: requesting \(url)")
            
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                let latency = Int(Date().timeIntervalSince(start) * 1000)
                let status = (response as? HTTPURLResponse)?.statusCode ?? 200
                let payload = String(data: data, encoding: .utf8) ?? ""
                debugLog("[SideJITConfig] triggerDeviceRefresh: received status=\(status), latency=\(latency)ms:\n\(payload.prettyPrintedJSON)")
                
                await MainActor.run {
                    if status >= 200 && status < 400 {
                        self.connectionStatus = .ready(latencyMs: latency, address: serverURL)
                    }
                    self.latestLog = SideJITResponseLog(
                        timestamp: Date(),
                        endpoint: "/re/",
                        httpMethod: "GET",
                        statusCode: status,
                        latencyMs: latency,
                        rawPayload: payload.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                    self.activeAction = nil
                }
            } catch {
                let latency = Int(Date().timeIntervalSince(start) * 1000)
                debugLog("[SideJITConfig] triggerDeviceRefresh: request failed after \(latency)ms with error: \(error)")
                await MainActor.run {
                    self.latestLog = SideJITResponseLog(
                        timestamp: Date(),
                        endpoint: "/re/",
                        httpMethod: "GET",
                        statusCode: 0,
                        latencyMs: latency,
                        rawPayload: "错误：\(error.localizedDescription)"
                    )
                    self.activeAction = nil
                }
            }
        }
    }
    
    private func queryVersionEndpoint() {
        activeAction = .version
        debugLog("[SideJITConfig] queryVersionEndpoint: user triggered Query Versions")
        Task {
            let serverURL = await SideJITManager.shared.resolveServerURL()
            guard let url = URL(string: "\(serverURL)/ver/") else {
                debugLog("[SideJITConfig] queryVersionEndpoint: invalid URL for '\(serverURL)/ver/'")
                await MainActor.run { self.activeAction = nil }
                return
            }
            
            let start = Date()
            var request = URLRequest(url: url)
            request.timeoutInterval = AppConstants.SideJIT.timeout
            debugLog("[SideJITConfig] queryVersionEndpoint: requesting \(url)")
            
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                let latency = Int(Date().timeIntervalSince(start) * 1000)
                let status = (response as? HTTPURLResponse)?.statusCode ?? 200
                let payload = String(data: data, encoding: .utf8) ?? ""
                debugLog("[SideJITConfig] queryVersionEndpoint: received status=\(status), latency=\(latency)ms:\n\(payload.prettyPrintedJSON)")
                
                await MainActor.run {
                    self.latestLog = SideJITResponseLog(
                        timestamp: Date(),
                        endpoint: "/ver/",
                        httpMethod: "GET",
                        statusCode: status,
                        latencyMs: latency,
                        rawPayload: payload.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                    self.activeAction = nil
                }
            } catch {
                let latency = Int(Date().timeIntervalSince(start) * 1000)
                debugLog("[SideJITConfig] queryVersionEndpoint: request failed after \(latency)ms with error: \(error)")
                await MainActor.run {
                    self.latestLog = SideJITResponseLog(
                        timestamp: Date(),
                        endpoint: "/ver/",
                        httpMethod: "GET",
                        statusCode: 0,
                        latencyMs: latency,
                        rawPayload: "错误：\(error.localizedDescription)"
                    )
                    self.activeAction = nil
                }
            }
        }
    }
}
