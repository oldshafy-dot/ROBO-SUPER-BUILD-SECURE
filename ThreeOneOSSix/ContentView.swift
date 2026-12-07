import SwiftUI
import UIKit
import NetworkExtension
import Combine
import UserNotifications

private enum AIMLanguage: String, CaseIterable, Identifiable {
    case chinese = "zh-Hans"
    case english = "en"
    case bengali = "bn"
    case korean = "ko"
    case vietnamese = "vi"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chinese: return "中文"
        case .english: return "English"
        case .bengali: return "বাংলা"
        case .korean: return "한국어"
        case .vietnamese: return "Tiếng Việt"
        }
    }
}

private enum AIMText {
    static func value(_ key: Key, language: AIMLanguage) -> String {
        let values: [AIMLanguage: [Key: String]] = [
            .english: [
                .activate: "Activate", .licenseKey: "License Key", .noKey: "No key? Contact your seller",
                .verifying: "Verifying license…", .unsupported: "Unsupported iOS version",
                .patches: "CORES", .safe: "SAFE", .inject: "INJECT CORE", .bypass: "BYPASS",
                .remaining: "REMAINING", .expiry: "EXPIRY DATE", .signOut: "SIGN OUT",
                .loading: "Checking online patches…", .noPatches: "No patches are currently available.",
                .applySuccess: "Patch applied successfully.", .restoreSuccess: "Patch restored successfully.",
                .error: "Something went wrong.", .bound: "Key is already bound to another device."
            ],
            .bengali: [
                .activate: "সক্রিয় করুন", .licenseKey: "লাইসেন্স কী", .noKey: "কী নেই? আপনার বিক্রেতার সাথে যোগাযোগ করুন",
                .verifying: "লাইসেন্স যাচাই করা হচ্ছে…", .unsupported: "অসমর্থিত iOS সংস্করণ",
                .patches: "প্যাচ", .safe: "নিরাপদ", .inject: "কোর চালু করুন", .bypass: "বাইপাস",
                .remaining: "অবশিষ্ট", .expiry: "মেয়াদ শেষের তারিখ", .signOut: "সাইন আউট",
                .loading: "অনলাইন প্যাচ পরীক্ষা করা হচ্ছে…", .noPatches: "বর্তমানে কোনো প্যাচ পাওয়া যায়নি।",
                .applySuccess: "প্যাচ সফলভাবে প্রয়োগ হয়েছে।", .restoreSuccess: "প্যাচ সফলভাবে পুনরুদ্ধার হয়েছে।",
                .error: "কিছু ভুল হয়েছে।", .bound: "এই কীটি ইতিমধ্যে অন্য ডিভাইসের সাথে যুক্ত।"
            ],
            .chinese: [
                .activate: "激活", .licenseKey: "许可证密钥", .noKey: "没有密钥？联系您的卖家",
                .verifying: "正在验证许可证…", .unsupported: "不支持的 iOS 版本",
                .patches: "补丁", .safe: "安全", .inject: "注入核心", .bypass: "绕过",
                .remaining: "剩余", .expiry: "到期日期", .signOut: "退出登录",
                .loading: "正在检查在线补丁…", .noPatches: "当前没有可用补丁。",
                .applySuccess: "补丁应用成功。", .restoreSuccess: "补丁恢复成功。",
                .error: "发生了一些问题。", .bound: "此密钥已绑定到另一台设备。"
            ],
            .korean: [
                .activate: "활성화", .licenseKey: "라이선스 키", .noKey: "키가 없나요? 판매자에게 문의하세요",
                .verifying: "라이선스 확인 중…", .unsupported: "지원되지 않는 iOS 버전",
                .patches: "패치", .safe: "안전", .inject: "코어 주입", .bypass: "바이패스",
                .remaining: "남음", .expiry: "만료 날짜", .signOut: "로그아웃",
                .loading: "온라인 패치 확인 중…", .noPatches: "현재 사용할 수 있는 패치가 없습니다.",
                .applySuccess: "패치가 성공적으로 적용되었습니다.", .restoreSuccess: "패치가 성공적으로 복원되었습니다.",
                .error: "문제가 발생했습니다.", .bound: "이 키는 이미 다른 기기에 연결되어 있습니다."
            ],
            .vietnamese: [
                .activate: "Kích hoạt", .licenseKey: "Khóa giấy phép", .noKey: "Không có key? Liên hệ người bán",
                .verifying: "Đang xác minh giấy phép…", .unsupported: "Phiên bản iOS không được hỗ trợ",
                .patches: "Bản vá", .safe: "AN TOÀN", .inject: "TIÊM LÕI", .bypass: "BỎ QUA",
                .remaining: "CÒN LẠI", .expiry: "NGÀY HẾT HẠN", .signOut: "ĐĂNG XUẤT",
                .loading: "Đang kiểm tra bản vá trực tuyến…", .noPatches: "Hiện không có bản vá.",
                .applySuccess: "Đã áp dụng bản vá.", .restoreSuccess: "Đã khôi phục bản vá.",
                .error: "Đã xảy ra lỗi.", .bound: "Key này đã được liên kết với thiết bị khác."
            ]
        ]
        return values[language]?[key] ?? values[.chinese]![key]!
    }

    enum Key: Hashable {
        case activate, licenseKey, noKey, verifying, unsupported, patches, safe, inject, bypass
        case remaining, expiry, signOut, loading, noPatches, applySuccess, restoreSuccess, error, bound
    }
}

struct ContentView: View {
    @UIApplicationDelegateAdaptor(AIMPushNotificationDelegate.self) private var pushNotificationDelegate
    @EnvironmentObject private var appState: AppState
    @AppStorage("robo.activated") private var activated = false
    @AppStorage("robo.licenseKey") private var licenseKey = ""
    @AppStorage("robo.maskedKey") private var maskedKey = ""
    @AppStorage("robo.expiresAt") private var expiresAtString = ""
    @AppStorage("aim.language") private var languageCode = AIMLanguage.chinese.rawValue

    @State private var isCheckingLicense = true
    @State private var supported = true
    @State private var dashboardConfiguration: AIMDashboardConfiguration?
    @State private var dashboardLoading = true
    @State private var dashboardError: String?

    private var language: AIMLanguage {
        AIMLanguage(rawValue: languageCode) ?? .english
    }

    var body: some View {
        Group {
            if dashboardLoading {
                AIMDashboardLoadingView()
            } else if let dashboardConfiguration {
                if dashboardConfiguration.emergencyEnabled {
                    AIMDashboardEmergencyView(configuration: dashboardConfiguration)
                } else if dashboardConfiguration.maintenanceEnabled {
                    AIMDashboardMaintenanceView(configuration: dashboardConfiguration)
                } else {
                    normalContent
                }
            } else {
                AIMDashboardUnavailableView(
                    message: dashboardError ?? "Dashboard configuration is unavailable.",
                    retry: {
                        Task { await refreshDashboardConfiguration() }
                    }
                )
            }
        }
        .preferredColorScheme(.dark)
        .task {
            supported = appState.isSupported
            guard supported else {
                isCheckingLicense = false
                return
            }
            await verifySavedLicense()
        }
        .task {
            await refreshDashboardLoop()
        }
    }

    @ViewBuilder
    private var normalContent: some View {
        ZStack {
            Group {
                if !supported {
                    AIMUnsupportedView(language: language)
                } else if isCheckingLicense {
                    AIMVerificationView(language: language)
                } else if !activated {
                    AIMLicenseView(language: language) {
                        activated = true
                    }
                } else {
                    AIMCoreHomeView(
                        language: language,
                        maskedKey: maskedKey,
                        expiresAtString: expiresAtString,
                        onSignOut: signOut
                    )
                }
            }

            if activated,
               let configuration = dashboardConfiguration,
               configuration.noticeEnabled {
                AIMDashboardNoticeOverlay(configuration: configuration)
            }
        }
    }

    private func refreshDashboardLoop() async {
        while !Task.isCancelled {
            await refreshDashboardConfiguration()
            try? await Task.sleep(nanoseconds: 30_000_000_000)
        }
    }

    @MainActor
    private func refreshDashboardConfiguration() async {
        do {
            let configuration = try await AIMDashboardAPI.fetchConfiguration()
            dashboardConfiguration = configuration
            dashboardError = nil
            dashboardLoading = false
        } catch {
            dashboardError = error.localizedDescription
            if dashboardConfiguration == nil {
                dashboardLoading = false
            }
        }
    }

    @MainActor
    private func verifySavedLicense() async {
        guard activated, !licenseKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            isCheckingLicense = false
            return
        }

        do {
            let result = try await RoboAPI.activate(key: licenseKey)
            maskedKey = result.maskedKey
            expiresAtString = result.expiresAt
            isCheckingLicense = false
        } catch {
            signOut()
            isCheckingLicense = false
        }
    }

    private func signOut() {
        activated = false
        licenseKey = ""
        maskedKey = ""
        expiresAtString = ""
        UserDefaults.standard.removeObject(forKey: "robo.accessToken")
        UserDefaults.standard.removeObject(forKey: "robo.refreshToken")
    }

}

private struct AIMLanguageButton: View {
    @Binding var languageCode: String

    var body: some View {
        Menu {
            ForEach(AIMLanguage.allCases) { language in
                Button {
                    languageCode = language.rawValue
                } label: {
                    HStack {
                        Text(language.title)
                        if language.rawValue == languageCode {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            Image(systemName: "globe")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AIMTheme.lightPurple)
                .frame(width: 42, height: 42)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(AIMTheme.lightPurple.opacity(0.35), lineWidth: 0.8))
        }
        .accessibilityLabel("Language")
    }
}

private struct AIMWallpaperBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.black, AIMTheme.deepPurple.opacity(0.55), Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Image("aimcore-wallpaper")
                .resizable()
                .scaledToFill()
                .scaleEffect(1.08)
                .opacity(0.92)
                .blur(radius: 0.1)

            AIMStarField()
        }
        .ignoresSafeArea()
    }
}

private struct AIMStarField: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 1 : 0.08)) { timeline in
            Canvas { context, size in
                let seed = Int(timeline.date.timeIntervalSince1970 * 8) % 400
                for index in 0..<58 {
                    let x = CGFloat((index * 67 + seed * 3) % 1000) / 1000 * size.width
                    let baseY = CGFloat((index * 97) % 1300) / 1300
                    let drift = reduceMotion ? 0 : CGFloat((index % 11)) * 0.0007
                    let y = ((baseY + drift).truncatingRemainder(dividingBy: 1)) * size.height
                    let radius: CGFloat = index % 9 == 0 ? 1.8 : 0.9
                    let glow = CGRect(x: x - radius * 2, y: y - radius * 2, width: radius * 4, height: radius * 4)
                    context.fill(Path(ellipseIn: glow), with: .color(AIMTheme.lightPurple.opacity(0.16)))
                    context.fill(
                        Path(ellipseIn: CGRect(x: x - radius / 2, y: y - radius / 2, width: radius, height: radius)),
                        with: .color(AIMTheme.lightPurple.opacity(0.9))
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private enum AIMTheme {
    static let purple = Color(red: 0.55, green: 0.20, blue: 0.95)
    static let lightPurple = Color(red: 0.78, green: 0.55, blue: 1.0)
    static let deepPurple = Color(red: 0.20, green: 0.06, blue: 0.38)
    static let glass = Color.white.opacity(0.065)
    static let border = Color.white.opacity(0.18)
    static let green = Color(red: 0.20, green: 0.95, blue: 0.48)
}

private struct AIMGlass<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(
                Color.white.opacity(0.075),
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(AIMTheme.border, lineWidth: 0.8)
            )
    }
}

private struct AIMHeader: View {
    let language: AIMLanguage
    @AppStorage("aim.language") private var languageCode = AIMLanguage.english.rawValue

    var body: some View {
        ZStack {
            Text("AIM CORE")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.72)
                .lineLimit(1)
                .foregroundStyle(.white)
                .shadow(color: AIMTheme.purple.opacity(0.8), radius: 14)

            HStack {
                Spacer()
                AIMLanguageButton(languageCode: $languageCode)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 6)
    }
}

private struct AIMUnsupportedView: View {
    let language: AIMLanguage

    var body: some View {
        ZStack {
            AIMWallpaperBackground()
            VStack(spacing: 18) {
                Image(systemName: "xmark.octagon.fill")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(AIMTheme.purple)
                Text(AIMText.value(.unsupported, language: language))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("iOS \(AppInfo.osVersion)")
                    .font(.subheadline.monospaced())
                    .foregroundStyle(.white.opacity(0.7))
            }
            .padding(28)
        }
    }
}

private struct AIMVerificationView: View {
    let language: AIMLanguage

    var body: some View {
        ZStack {
            AIMWallpaperBackground()
            VStack(spacing: 16) {
                Text("AIM CORE")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: AIMTheme.purple.opacity(0.8), radius: 14)
                ProgressView()
                    .tint(AIMTheme.lightPurple)
                Text(AIMText.value(.verifying, language: language))
                    .font(.headline)
                    .foregroundStyle(.white)
            }
        }
    }
}

private struct AIMLicenseView: View {
    let language: AIMLanguage
    let onActivated: () -> Void

    @AppStorage("aim.language") private var languageCode = AIMLanguage.english.rawValue
    @AppStorage("robo.licenseKey") private var storedLicenseKey = ""
    @AppStorage("robo.maskedKey") private var storedMaskedKey = ""
    @AppStorage("robo.expiresAt") private var storedExpiresAt = ""

    @State private var key = ""
    @State private var loading = false
    @State private var error: String?
    @State private var hasOpenedBuyTelegram = false

    var body: some View {
        ZStack {
            AIMWallpaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    HStack {
                        Spacer()
                        AIMLanguageButton(languageCode: $languageCode)
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 6)

                    Spacer(minLength: 76)

                    AIMGlass {
                        VStack(spacing: 16) {
                            Text("AIM CORE")
                                .font(.system(size: 27, weight: .bold, design: .rounded))
                                .minimumScaleFactor(0.8)
                                .lineLimit(1)
                                .foregroundStyle(.white)
                                .shadow(color: AIMTheme.purple.opacity(0.65), radius: 8)

                            Text(AIMText.value(.licenseKey, language: language))
                                .font(.title3.weight(.bold))
                                .foregroundStyle(AIMTheme.lightPurple)

                            TextField("AIMCORE-XXXXXXXXXXXX", text: $key)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 15)
                                .background(
                                    Color.white.opacity(0.06),
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(AIMTheme.border, lineWidth: 0.8)
                                )

                            Button {
                                activate()
                            } label: {
                                Group {
                                    if loading {
                                        ProgressView().tint(.white)
                                    } else {
                                        Text(AIMText.value(.activate, language: language))
                                    }
                                }
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    LinearGradient(
                                        colors: [AIMTheme.lightPurple, AIMTheme.purple],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                                )
                            }
                            .disabled(loading || key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }

                    Text(AIMText.value(.noKey, language: language))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.82))

                    if let error {
                        Text(error)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(AIMTheme.lightPurple)
                            .multilineTextAlignment(.center)
                    }

                    Spacer(minLength: 36)
                }
                .frame(width: max(1, UIScreen.main.bounds.width - 32))
            }
        }
    }

    private func activate() {
        loading = true
        error = nil
        Task {
            do {
                let result = try await RoboAPI.activate(key: key)
                await MainActor.run {
                    storedLicenseKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
                    storedMaskedKey = result.maskedKey
                    storedExpiresAt = result.expiresAt
                    loading = false
                    onActivated()
                }
            } catch {
                await MainActor.run {
                    loading = false
                    self.error = error.localizedDescription

                    if !hasOpenedBuyTelegram {
                        hasOpenedBuyTelegram = true
                        openBuyKeyTelegram()
                    }
                }
            }
        }
    }
}
    private func openBuyKeyTelegram() {
        var components = URLComponents(string: "https://t.me/SIFU_IOS")
        components?.queryItems = [
            URLQueryItem(name: "text", value: "I want to buy key")
        ]

        guard let url = components?.url else { return }
        UIApplication.shared.open(url)
    }


private struct AIMCoreHomeView: View {
    let language: AIMLanguage
    let maskedKey: String
    let expiresAtString: String
    let onSignOut: () -> Void

    @EnvironmentObject private var patchStore: PatchProjectStore
    @AppStorage("aim.language") private var languageCode = AIMLanguage.english.rawValue

    @State private var patches: [RoboOnlinePackage] = []
    @State private var loading = true
    @State private var error: String?

    var body: some View {
        ZStack {
            AIMWallpaperBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    AIMHeader(language: language)

                    VStack(spacing: 6) {
                        Text(AIMText.value(.patches, language: language))
                            .font(.caption.weight(.bold))
                            .tracking(2.0)
                            .foregroundStyle(AIMTheme.lightPurple)

                        if patches.isEmpty == false {
                            Text(patches.first?.name ?? "")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .minimumScaleFactor(0.72)
                                .lineLimit(2)
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.top, 4)

                    if loading {
                        ProgressView()
                            .tint(AIMTheme.lightPurple)
                            .padding(.vertical, 32)
                    } else if patches.isEmpty {
                        AIMGlass {
                            VStack(spacing: 10) {
                                Image(systemName: "icloud.slash")
                                    .font(.system(size: 30, weight: .semibold))
                                    .foregroundStyle(AIMTheme.lightPurple)
                                Text(error ?? AIMText.value(.noPatches, language: language))
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.82))
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        ForEach(patches) { patch in
                            AIMPatchCard(
                                package: patch,
                                language: language,
                                expiresAtString: expiresAtString,
                                patchStore: patchStore
                            )
                        }
                    }

                    AIMDNSInstaller(language: language)

                    AIMLicenseTimer(language: language, expiresAtString: expiresAtString)

                    Button(action: onSignOut) {
                        Text(AIMText.value(.signOut, language: language))
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                Color.white.opacity(0.05),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(AIMTheme.border, lineWidth: 0.8)
                            )
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 28)
                }
                .frame(width: max(1, UIScreen.main.bounds.width - 32))
            }
        }
        .task { await refreshPatches() }
        .refreshable { await refreshPatches() }
    }

    private func refreshPatches() async {
        loading = true
        error = nil
        do {
            patches = try await RoboAPI.fetchAIMCorePatches()
            patchStore.reload()
        } catch {
            // Keep already-loaded patches visible if a refresh temporarily fails.
            if patches.isEmpty {
                self.error = error.localizedDescription
            }
        }
        loading = false
    }
}

private struct AIMPatchCard: View {
    let package: RoboOnlinePackage
    let language: AIMLanguage
    let expiresAtString: String
    let patchStore: PatchProjectStore

    @State private var project: PatchProject?
    @State private var isApplied = false
    @State private var busy = false
    @State private var message: String?
    @State private var error: String?

    var body: some View {
        AIMGlass {
            VStack(spacing: 14) {
                Text(package.name)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.70)
                    .lineLimit(2)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)

                Text(patchDescription)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)

                HStack(spacing: 8) {
                    Circle()
                        .fill(AIMTheme.green)
                        .frame(width: 8, height: 8)
                        .shadow(color: AIMTheme.green.opacity(0.8), radius: 7)
                    Text(package.safetyStatus.uppercased())
                        .font(.caption.weight(.bold))
                        .tracking(1.4)
                        .foregroundStyle(package.safetyStatus.uppercased() == "SAFE" ? AIMTheme.green : Color.red)
                }

                Button {
                    isApplied ? restore() : inject()
                } label: {
                    Text(AIMText.value(isApplied ? .bypass : .inject, language: language))
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .minimumScaleFactor(0.72)
                        .lineLimit(1)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            isApplied
                                ? LinearGradient(colors: [AIMTheme.green, AIMTheme.green], startPoint: .leading, endPoint: .trailing)
                                : LinearGradient(
                                    colors: [AIMTheme.lightPurple, AIMTheme.purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                            in: RoundedRectangle(cornerRadius: 17, style: .continuous)
                        )
                }
                .disabled(busy)

                if busy {
                    ProgressView()
                        .tint(AIMTheme.lightPurple)
                }

                if let message {
                    Text(message)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(AIMTheme.green)
                        .multilineTextAlignment(.center)
                }

                if let error {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(AIMTheme.lightPurple)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .task { reload() }
        .onAppear { reload() }
    }

    private func reload() {
        patchStore.reload()
        project = patchStore.items.first(where: {
            $0.origin?.packageIdentifier == package.id
        })?.project
        isApplied = project.map { DevicePatchService.latestReceipt(projectID: $0.id) != nil } ?? false
    }

    private func inject() {
        guard !busy else { return }
        busy = true
        message = nil
        error = nil

        Task {
            do {
                if project == nil {
                    let downloaded = try await RoboAPI.downloadPackage(id: package.id, category: "aimcore")
                    guard patchStore.deleteAllStoredPackages() else {
                        throw RoboAPIError.server("Restore the current patch before importing another patch.")
                    }

                    let origin = PatchPackageOrigin(
                        repositoryName: "AIM CORE Online",
                        repositoryURL: RoboAPI.baseURL.appendingPathComponent("api/public/v1/patch/options"),
                        packageIdentifier: package.id
                    )

                    guard patchStore.importPackage(data: downloaded.data, password: nil, origin: origin) else {
                        throw RoboAPIError.server("Patch import is currently busy.")
                    }

                    for _ in 0..<80 {
                        try? await Task.sleep(nanoseconds: 100_000_000)
                        if !patchStore.isBusy { break }
                    }

                    await MainActor.run {
                        patchStore.reload()
                        project = patchStore.items.first(where: {
                            $0.origin?.packageIdentifier == package.id
                        })?.project
                    }
                }

                guard let project else {
                    throw RoboAPIError.server("The online patch could not be installed.")
                }

                try await Task.detached(priority: .userInitiated) {
                    try DevicePatchService.apply(project: project)
                }.value

                await MainActor.run {
                    isApplied = true
                    busy = false
                    message = AIMText.value(.applySuccess, language: language)
                    openFreeFire()
                }
            } catch {
                await MainActor.run {
                    busy = false
                    self.error = error.localizedDescription
                }
            }
        }
    }

    private var patchDescription: String {
        let value = package.name.lowercased()
        if value.contains("max") {
            return "For Free Fire Max"
        }
        if value.contains("india") {
            return "For Free Fire India"
        }
        return "For Free Fire"
    }

    private func restore() {
        guard !busy, let project,
              let receipt = DevicePatchService.latestReceipt(projectID: project.id) else { return }

        busy = true
        message = nil
        error = nil

        Task {
            do {
                let inspection = try await Task.detached(priority: .userInitiated) {
                    try DevicePatchService.inspectRestore(receipt: receipt)
                }.value

                if !inspection.changedTargets.isEmpty {
                    await MainActor.run {
                        busy = false
                        self.error = "Restore blocked because protected targets changed."
                    }
                    return
                }

                try await Task.detached(priority: .userInitiated) {
                    try DevicePatchService.restore(receipt: receipt, allowChangedTargets: false)
                }.value

                await MainActor.run {
                    isApplied = false
                    busy = false
                    message = AIMText.value(.restoreSuccess, language: language)
                }
            } catch {
                await MainActor.run {
                    busy = false
                    self.error = error.localizedDescription
                }
            }
        }
    }

    private func openFreeFire() {
        guard let url = URL(string: "freefireth://") else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }
}

private struct AIMDNSInstaller: View {
    let language: AIMLanguage

    private static let dnsServerURL = URL(string: "https://dns.nextdns.io/d37388")!
    private static let configurationName = "AIM CORE"

    @State private var busy = false
    @State private var installed = false
    @State private var error: String?
    @State private var showSuccess = false

    var body: some View {
        AIMGlass {
            VStack(spacing: 12) {
                Text("Install DNS")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)

                Text("Install and manage the AIM CORE DNS configuration directly through iOS.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    installDNS()
                } label: {
                    Group {
                        if busy {
                            ProgressView().tint(.white)
                        } else if installed {
                            Text("DNS Installed")
                        } else {
                            Text("Install DNS")
                        }
                    }
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(
                            colors: [AIMTheme.lightPurple, AIMTheme.purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                }
                .disabled(busy)

                if installed && !busy {
                    Button("Reset DNS") {
                        removeDNS()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AIMTheme.lightPurple)
                    .disabled(busy)
                }

                if let error {
                    Text(error)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AIMTheme.lightPurple)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .task {
            loadDNSStatus()
        }
        .alert("DNS Installed Successfully", isPresented: $showSuccess) {
            Button("Close", role: .cancel) {}
        } message: {
            Text("Your DNS configuration has been installed and is ready to use.")
        }
    }

    private func loadDNSStatus() {
        guard !busy else { return }

        let manager = NEDNSSettingsManager.shared()
        manager.loadFromPreferences { loadError in
            DispatchQueue.main.async {
                if let loadError {
                    installed = false
                    error = "DNS status could not be loaded: \(loadError.localizedDescription)"
                    return
                }

                installed = Self.matchesExpectedConfiguration(manager)
                error = nil
            }
        }
    }

    private func installDNS() {
        busy = true
        error = nil

        let manager = NEDNSSettingsManager.shared()
        manager.loadFromPreferences { loadError in
            if let loadError {
                finishWithError("DNS configuration could not be loaded: \(loadError.localizedDescription)")
                return
            }

            let settings = NEDNSOverHTTPSSettings(servers: [])
            settings.serverURL = Self.dnsServerURL

            manager.localizedDescription = Self.configurationName
            manager.dnsSettings = settings

            manager.saveToPreferences { saveError in
                if let saveError {
                    finishWithError("DNS installation failed: \(saveError.localizedDescription)")
                    return
                }

                manager.loadFromPreferences { verifyError in
                    if let verifyError {
                        finishWithError("DNS installation could not be verified: \(verifyError.localizedDescription)")
                        return
                    }

                    let verified = Self.matchesExpectedConfiguration(manager)
                    DispatchQueue.main.async {
                        busy = false

                        guard verified else {
                            installed = false
                            error = "DNS installation could not be verified."
                            return
                        }

                        installed = true
                        error = nil
                        showSuccess = true
                    }
                }
            }
        }
    }

    private func removeDNS() {
        busy = true
        error = nil

        let manager = NEDNSSettingsManager.shared()
        manager.loadFromPreferences { loadError in
            if let loadError {
                finishWithError("DNS configuration could not be loaded: \(loadError.localizedDescription)")
                return
            }

            guard Self.matchesExpectedConfiguration(manager) else {
                DispatchQueue.main.async {
                    busy = false
                    installed = false
                }
                return
            }

            manager.removeFromPreferences { removeError in
                DispatchQueue.main.async {
                    busy = false

                    if let removeError {
                        error = "DNS reset failed: \(removeError.localizedDescription)"
                    } else {
                        installed = false
                        error = nil
                    }
                }
            }
        }
    }

    private func finishWithError(_ message: String) {
        DispatchQueue.main.async {
            busy = false
            installed = false
            error = message
        }
    }

    private static func matchesExpectedConfiguration(_ manager: NEDNSSettingsManager) -> Bool {
        guard manager.localizedDescription == configurationName,
              let settings = manager.dnsSettings as? NEDNSOverHTTPSSettings,
              settings.serverURL == dnsServerURL else {
            return false
        }

        return true
    }
}

private struct AIMLicenseTimer: View {
    let language: AIMLanguage
    let expiresAtString: String

    var body: some View {
        AIMGlass {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = max(0, Int((expiryDate ?? context.date).timeIntervalSince(context.date)))
                VStack(spacing: 9) {
                    Text(formattedRemaining(remaining))
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.72)
                        .lineLimit(1)
                        .monospacedDigit()
                        .foregroundStyle(.white)

                    Text(AIMText.value(.remaining, language: language))
                        .font(.caption.weight(.bold))
                        .tracking(1.4)
                        .foregroundStyle(AIMTheme.lightPurple)
                }
                .frame(maxWidth: .infinity)
            }
        }

        AIMGlass {
            VStack(spacing: 7) {
                Text(AIMText.value(.expiry, language: language))
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(AIMTheme.lightPurple)

                Text(formattedExpiry)
                    .font(.subheadline.weight(.semibold))
                    .minimumScaleFactor(0.70)
                    .lineLimit(1)
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var expiryDate: Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: expiresAtString) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: expiresAtString)
    }

    private var formattedExpiry: String {
        guard let date = expiryDate else { return "—" }
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy, hh:mm a"
        return formatter.string(from: date)
    }

    private func formattedRemaining(_ remaining: Int) -> String {
        guard remaining > 0 else { return "0d 00h 00m 00s" }
        let days = remaining / 86400
        let hours = (remaining % 86400) / 3600
        let minutes = (remaining % 3600) / 60
        let seconds = remaining % 60
        return String(format: "%dd %02dh %02dm %02ds", days, hours, minutes, seconds)
    }
}

private enum SuperBuildStartupPolicy {
    static func isSupported(major: Int, minor: Int, patch: Int, build: String) -> Bool {
        true
    }
}

private struct RoboOnlinePackage: Identifiable, Hashable {
    let id: String
    let appName: String
    let name: String
    let description: String
    let version: String
    let bundleID: String?
    let category: String
    let safetyStatus: String

    init(
        id: String,
        appName: String,
        name: String,
        description: String,
        version: String,
        bundleID: String?,
        category: String = "",
        safetyStatus: String = "SAFE"
    ) {
        self.id = id
        self.appName = appName
        self.name = name
        self.description = description
        self.version = version
        self.bundleID = bundleID
        self.category = category
        self.safetyStatus = safetyStatus
    }
}

private final class AIMPushNotificationDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    static let openCategory = "AIMCORE_NOTIFICATION_OPEN"
    static let openAction = "AIMCORE_NOTIFICATION_OPEN_ACTION"

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self

        let openAction = UNNotificationAction(
            identifier: Self.openAction,
            title: "Open",
            options: [.foreground]
        )
        let category = UNNotificationCategory(
            identifier: Self.openCategory,
            actions: [openAction],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])

        center.getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                    guard granted else { return }
                    DispatchQueue.main.async {
                        application.registerForRemoteNotifications()
                    }
                }
            } else if settings.authorizationStatus == .authorized ||
                        settings.authorizationStatus == .provisional {
                DispatchQueue.main.async {
                    application.registerForRemoteNotifications()
                }
            }
        }

        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        UserDefaults.standard.set(token, forKey: "aimcore.apnsDeviceToken")
        log("push: APNs device token registered")
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        log("push: APNs registration failed — \\(error.localizedDescription)")
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        if let urlString = userInfo["action_url"] as? String,
           let url = URL(string: urlString),
           ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
            UIApplication.shared.open(url)
        }
        completionHandler()
    }
}

private struct AIMDashboardNotification: Codable, Identifiable {
    let id: String
    let title: String
    let description: String
    let buttonTitle: String?
    let actionURL: URL?
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case description
        case buttonTitle = "button_title"
        case actionURL = "action_url"
        case createdAt = "created_at"
    }
}

private struct AIMDashboardConfiguration: Codable {
    let appKey: String
    let name: String
    let status: String
    let maintenanceEnabled: Bool
    let maintenanceTitle: String
    let maintenanceDescription: String
    let emergencyEnabled: Bool
    let emergencyTitle: String
    let emergencyMessage: String
    let noticeEnabled: Bool
    let noticeTitle: String
    let noticeDescription: String
    let noticeButtonTitle: String
    let noticeURL: URL?
    let notifications: [AIMDashboardNotification]

    enum CodingKeys: String, CodingKey {
        case appKey = "app_key"
        case name
        case status
        case maintenanceEnabled = "maintenance_enabled"
        case maintenanceTitle = "maintenance_title"
        case maintenanceDescription = "maintenance_description"
        case emergencyEnabled = "emergency_enabled"
        case emergencyTitle = "emergency_title"
        case emergencyMessage = "emergency_message"
        case noticeEnabled = "notice_enabled"
        case noticeTitle = "notice_title"
        case noticeDescription = "notice_description"
        case noticeButtonTitle = "notice_button_title"
        case noticeURL = "notice_url"
        case notifications
    }
}

private enum AIMDashboardAPI {
    static let appKey = "sifuaimcore"
    static let configurationURL = URL(string: "https://shafaycontroll.lovable.app/api/public/apps/sifuaimcore")!

    static func fetchConfiguration() async throws -> AIMDashboardConfiguration {
        var request = URLRequest(url: configurationURL)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 10

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw RoboAPIError.invalidResponse
        }

        guard (200..<300).contains(http.statusCode) else {
            throw RoboAPIError.server("Dashboard request failed (HTTP \(http.statusCode)).")
        }

        let configuration: AIMDashboardConfiguration
        do {
            configuration = try JSONDecoder().decode(AIMDashboardConfiguration.self, from: data)
        } catch {
            throw RoboAPIError.server("Dashboard returned an invalid configuration.")
        }

        guard configuration.appKey == appKey else {
            throw RoboAPIError.server("Dashboard app identifier mismatch.")
        }

        guard configuration.status.lowercased() == "online" else {
            throw RoboAPIError.server("Dashboard reports this app as offline.")
        }

        guard configuration.noticeEnabled == false || configuration.noticeURL?.scheme?.lowercased() == "https" else {
            throw RoboAPIError.server("Dashboard notice URL is invalid.")
        }

        return configuration
    }
}

private struct AIMDashboardLoadingView: View {
    var body: some View {
        ZStack {
            AIMWallpaperBackground()
            VStack(spacing: 16) {
                ProgressView()
                    .tint(AIMTheme.lightPurple)
                Text("Checking app control server…")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
        }
    }
}

private struct AIMDashboardUnavailableView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        ZStack {
            AIMWallpaperBackground()
            AIMGlass {
                VStack(spacing: 14) {
                    Image(systemName: "network.slash")
                        .font(.system(size: 42, weight: .semibold))
                        .foregroundStyle(AIMTheme.lightPurple)

                    Text("App Control Unavailable")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)

                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)

                    Button("Retry", action: retry)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(
                            LinearGradient(
                                colors: [AIMTheme.lightPurple, AIMTheme.purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                }
            }
            .padding(24)
        }
    }
}

private struct AIMDashboardMaintenanceView: View {
    let configuration: AIMDashboardConfiguration

    var body: some View {
        ZStack {
            AIMWallpaperBackground()
            AIMGlass {
                VStack(spacing: 16) {
                    Image(systemName: "wrench.and.screwdriver.fill")
                        .font(.system(size: 46, weight: .bold))
                        .foregroundStyle(.yellow)

                    Text(configuration.maintenanceTitle)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text(configuration.maintenanceDescription)
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.78))
                        .multilineTextAlignment(.center)
                }
            }
            .padding(24)
        }
    }
}

private struct AIMDashboardEmergencyView: View {
    let configuration: AIMDashboardConfiguration

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            AIMStarField()
            AIMGlass {
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundStyle(.red)

                    Text(configuration.emergencyTitle)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text(configuration.emergencyMessage)
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.82))
                        .multilineTextAlignment(.center)

                    Text("The app is locked until the server disables this state.")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.58))
                        .multilineTextAlignment(.center)
                }
            }
            .padding(24)
        }
    }
}

private struct AIMDashboardNoticeOverlay: View {
    let configuration: AIMDashboardConfiguration
    @State private var visible = true

    var body: some View {
        if visible {
            ZStack {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(Color.black.opacity(0.72))
                    .ignoresSafeArea()
                    .blur(radius: 0.2)

                GeometryReader { proxy in
                    let width = min(max(proxy.size.width - 64, 280), 400)
                    let height = min(max(proxy.size.height * 0.38, 270), 340)

                    ZStack(alignment: .topTrailing) {
                        AIMGlass {
                            VStack(spacing: 0) {
                                VStack(spacing: 10) {
                                    Text(configuration.noticeTitle)
                                        .font(.system(size: 25, weight: .bold))
                                        .foregroundStyle(.white)
                                        .multilineTextAlignment(.center)
                                        .lineLimit(2)
                                        .minimumScaleFactor(0.8)

                                    Text(configuration.noticeDescription)
                                        .font(.system(size: 16, weight: .regular))
                                        .foregroundStyle(.white.opacity(0.78))
                                        .multilineTextAlignment(.center)
                                        .lineLimit(5)
                                        .minimumScaleFactor(0.8)
                                        .padding(.horizontal, 12)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.top, 28)
                                .padding(.horizontal, 24)
                                .padding(.bottom, 22)

                                Rectangle()
                                    .fill(Color.white.opacity(0.14))
                                    .frame(height: 1)

                                if let url = configuration.noticeURL {
                                    Button {
                                        UIApplication.shared.open(url)
                                    } label: {
                                        Text(configuration.noticeButtonTitle)
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundStyle(.white)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 58)
                                            .background(
                                                LinearGradient(
                                                    colors: [AIMTheme.lightPurple, AIMTheme.purple],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                ),
                                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            )
                                    }
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 18)
                                }
                            }
                        }
                        .frame(width: width, height: height)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .stroke(Color.white.opacity(0.18), lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.35), radius: 24, y: 12)

                        Button {
                            withAnimation(.easeOut(duration: 0.18)) {
                                visible = false
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 38, height: 38)
                                .background(
                                    Color.black.opacity(0.34),
                                    in: Circle()
                                )
                                .overlay(
                                    Circle().stroke(Color.white.opacity(0.18), lineWidth: 1)
                                )
                        }
                        .padding(10)
                        .accessibilityLabel("Close notice")
                    }
                    .frame(width: width, height: height)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .padding(.horizontal, 32)
                }
            }
            .transition(.opacity)
            .zIndex(100)
        }
    }
}

private enum RoboAPIError: LocalizedError {
    case invalidResponse
    case invalidChallenge
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The server returned an invalid response."
        case .invalidChallenge:
            return "The activation server returned an invalid challenge."
        case .server(let message):
            return message
        }
    }
}

private enum RoboAPI {
    static let baseURL = URL(string: "https://shafayauth.lovable.app")!
    static let productIdentifier = "aimcore"
    static let productHeaderValue = "AIMCORE"

    struct ActivationResult {
        let maskedKey: String
        let expiresAt: String
    }

    static func activate(key: String) async throws -> ActivationResult {
        let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw RoboAPIError.server("Please enter a license key.")
        }
        guard trimmedKey.uppercased().hasPrefix("AIMCORE-") else {
            throw RoboAPIError.server("Use an AIMCORE- license key.")
        }

        let url = baseURL.appendingPathComponent("api/public/v1/verify-license")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let deviceID = await MainActor.run { UIDevice.current.identifierForVendor?.uuidString ?? "" }
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "key": trimmedKey,
            "device_id": deviceID,
            "product_identifier": productIdentifier
        ])

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw RoboAPIError.invalidResponse
        }

        let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        if http.statusCode == 403 || object?["code"] as? String == "device_limit" ||
            object?["status"] as? String == "device_limit_reached" {
            throw RoboAPIError.server(AIMText.value(.bound, language: .english))
        }

        guard (200..<300).contains(http.statusCode) else {
            throw RoboAPIError.server(firstString(object, keys: ["error", "message", "detail"]) ?? "License verification failed.")
        }

        guard object?["valid"] as? Bool == true else {
            let status = (object?["status"] as? String)?.lowercased() ?? ""
            if status == "expired" {
                throw RoboAPIError.server("License key has expired.")
            }
            throw RoboAPIError.server(firstString(object, keys: ["error", "message", "detail"]) ?? "License verification failed.")
        }

        let status = (object?["status"] as? String)?.lowercased() ?? ""
        guard status.isEmpty || status == "active" || status == "valid" else {
            throw RoboAPIError.server("License is not active.")
        }

        let expiresAt = firstString(object, keys: ["expires_at", "expiresAt"]) ?? ""
        return ActivationResult(maskedKey: maskLicenseKey(trimmedKey), expiresAt: expiresAt)
    }

    static func fetchAIMCorePatches() async throws -> [RoboOnlinePackage] {
        var components = URLComponents(url: baseURL.appendingPathComponent("api/public/v1/patch/options"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "app", value: productIdentifier)]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(productHeaderValue, forHTTPHeaderField: "x-vita-product")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw RoboAPIError.server("Patch options request failed.")
        }

        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let categories = root["categories"] as? [[String: Any]] else {
            throw RoboAPIError.invalidResponse
        }

        let options = categories.flatMap { $0["options"] as? [[String: Any]] ?? [] }

        return options.compactMap { option in
            guard let id = firstString(option, keys: ["id"]),
                  let name = firstString(option, keys: ["name"]) else { return nil }
            let enabled = firstBool(option, keys: ["enabled", "available", "active"]) ?? true
            let downloadString = firstString(option, keys: ["download_url", "downloadUrl", "url"])
            let hasFile = firstBool(option, keys: ["has_file", "hasFile"]) ?? (downloadString != nil)
            guard enabled && hasFile else { return nil }

            return RoboOnlinePackage(
                id: id,
                appName: "AIM CORE",
                name: name,
                description: firstString(option, keys: ["description", "details"]) ?? "",
                version: firstString(option, keys: ["version"]) ?? "",
                bundleID: firstString(option, keys: ["bundle_id", "bundleID"]),
                category: productIdentifier,
                safetyStatus: firstString(option, keys: ["safety_status", "safetyStatus", "status"]) ?? "SAFE"
            )
        }
    }

    static func downloadPackage(id: String, category: String) async throws -> DownloadedPatch {
        let patches = try await fetchAIMCorePatches()
        guard let patch = patches.first(where: { $0.id == id }) else {
            throw RoboAPIError.server("Patch is no longer available.")
        }

        var components = URLComponents(url: baseURL.appendingPathComponent("api/public/v1/patch/options"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "app", value: productIdentifier)]

        let (data, response) = try await URLSession.shared.data(for: URLRequest(url: components.url!))
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw RoboAPIError.server("Patch manifest request failed.")
        }

        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let categories = root["categories"] as? [[String: Any]] else {
            throw RoboAPIError.invalidResponse
        }

        let options = categories.flatMap { $0["options"] as? [[String: Any]] ?? [] }
        guard let option = options.first(where: { firstString($0, keys: ["id"]) == id }),
              let downloadString = firstString(option, keys: ["download_url", "downloadUrl", "url"]),
              let downloadURL = URL(string: downloadString) else {
            throw RoboAPIError.server("The patch file is not available from the server.")
        }

        var request = URLRequest(url: downloadURL)
        request.httpMethod = "GET"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Accept")
        request.setValue(productHeaderValue, forHTTPHeaderField: "x-vita-product")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 60
        configuration.timeoutIntervalForResource = 600
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }

        let (patchData, patchResponse) = try await session.data(for: request)
        guard let patchHTTP = patchResponse as? HTTPURLResponse,
              (200..<300).contains(patchHTTP.statusCode),
              !patchData.isEmpty else {
            throw RoboAPIError.server("Patch download failed.")
        }

        let cacheDirectory = try FileManager.default.url(
            for: .cachesDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let localURL = cacheDirectory.appendingPathComponent("aimcore-active-patch")
        try? FileManager.default.removeItem(at: localURL)
        try patchData.write(to: localURL, options: .atomic)

        return DownloadedPatch(data: patchData, localURL: localURL)
    }

    struct DownloadedPatch {
        let data: Data
        let localURL: URL
    }

    private static func maskLicenseKey(_ key: String) -> String {
        let parts = key.split(separator: "-").map(String.init)
        guard parts.count >= 2 else {
            return key.count > 8 ? String(key.prefix(4)) + "••••" + String(key.suffix(4)) : key
        }
        return parts.enumerated().map { index, part in
            index == 0 || index == parts.count - 1 ? part : String(repeating: "•", count: part.count)
        }.joined(separator: "-")
    }

    private static func firstString(_ dictionary: [String: Any]?, keys: [String]) -> String? {
        guard let dictionary else { return nil }
        for key in keys {
            if let string = dictionary[key] as? String, !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return string
            }
            if let number = dictionary[key] as? NSNumber {
                return number.stringValue
            }
        }
        return nil
    }

    private static func firstBool(_ dictionary: [String: Any]?, keys: [String]) -> Bool? {
        guard let dictionary else { return nil }
        for key in keys {
            if let bool = dictionary[key] as? Bool { return bool }
            if let number = dictionary[key] as? NSNumber { return number.boolValue }
            if let string = dictionary[key] as? String {
                switch string.lowercased() {
                case "true", "1", "yes", "enabled": return true
                case "false", "0", "no", "disabled": return false
                default: break
                }
            }
        }
        return nil
    }
}


// Compatibility shims for legacy views still included in the target.
struct RoboTheme {
    static let red = AIMTheme.purple
}

struct RoboBackground: View {
    var body: some View { AIMWallpaperBackground() }
}
