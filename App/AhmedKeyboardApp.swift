import SwiftUI

@main
struct AhmedKeyboardApp: App {
    var body: some Scene {
        WindowGroup {
            SetupView().environment(\.layoutDirection, .rightToLeft)
        }
    }
}

struct SetupView: View {
    @State private var trial = ""
    @FocusState private var isTrying: Bool
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Form {
                Section("کیبۆردی ڤەکە") {
                    Label("پێ ل دوگمەیا ل خوارێ بدە، پاشی Keyboards", systemImage: "1.circle.fill")
                    Label("\u{200F}«Ahmed Keyboard» ڤەکە", systemImage: "2.circle.fill")
                    Label("بۆ وەرگێرانێ Allow Full Access ژی ڤەکە", systemImage: "3.circle.fill")
                    Button("\u{200F}Settings ڤەکە") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
                Section {
                    TextField("ل ڤێرێ بنڤیسە", text: $trial, axis: .vertical).lineLimit(3...8)
                        .focused($isTrying)
                } header: {
                    Text("بجەڕبینە")
                } footer: {
                    Text("پێ ل 🌐 بدە هەتا Ahmed Keyboard دهێت. تبلا خۆ ل سەر پیتەکێ بهێلە، دا پیتا بچووک بهێتە نڤیسین.")
                }
                Section("وەرگێران") {
                    Text("کلیلەکا Claude ل console.anthropic.com چێکە و کۆپی بکە. پاشی د کیبۆردی دا پێ ل «وەرگێران» بدە و کلیلێ دانە. هەر وەرگێرانەک هندەک پارەی ژ حسابا تە دبەت.")
                }
                Section {
                    NavigationLink("نڤیسینا تە و پاراستنا وێ") { PrivacyView() }
                }
            }
            .navigationTitle("Ahmed Keyboard")
            .task {
                // The automatic check opens the keyboard by itself.
                if ProcessInfo.processInfo.arguments.contains("-openKeyboard") {
                    try? await Task.sleep(for: .seconds(1))
                    isTrying = true
                }
            }
        }
    }
}

struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("تشتێ تو دنڤیسی د ناڤ مۆبایلا تە دا دمینیت. کیبۆرد وێ ناپارێزیت و بۆ چ جهان فرێ ناکەت.")
                Text("ب تنێ دەمێ تو پێ ل «وەرگێران» دەی، ئەو نڤیسین ب ئینتەرنێتێ بۆ Claude یا کۆمپانیا Anthropic دچیت، دا بهێتە وەرگێران.")
                Text("کلیلا Claude ب تنێ د ئایفۆنا تە دا دهێتە پاراستن.")
                Text("تو دشێی هەر دەمێ تە بڤێت Allow Full Access بگری. نڤیسین دێ هەر کار کەت، ب تنێ وەرگێران دێ راوەستیت.")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle("پاراستن")
    }
}
