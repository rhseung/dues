import SwiftUI

struct AboutSettings: View {
    var body: some View {
        Form {
            Section {
                LabeledContent(.aboutVersion) { Text(version).fontDesign(.rounded) }
                link(.aboutUpdates, "https://github.com/rhseung/dues/releases")
            }
            .settingsRows()
            Section {
                link(.aboutPrivacy, "https://github.com/rhseung/dues/blob/main/docs/privacy.md")
                link(.aboutFeedback, "https://github.com/rhseung/dues/issues/new")
            } footer: {
                Text(.aboutTrademarks)
            }
            .settingsRows()
        }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        return "\(short) (\(info?["CFBundleVersion"] as? String ?? "?"))"
    }

    @ViewBuilder private func link(_ label: LocalizedStringResource, _ address: String) -> some View
    {
        if let url = URL(string: address) {
            LabeledContent(label) {
                Link(.aboutOpenGithub, destination: url).foregroundStyle(.link)
            }
        }
    }
}
