import SwiftUI

struct AboutSettings: View {
    var body: some View {
        Form {
            Section {
                LabeledContent("버전") { Text(version).fontDesign(.rounded) }
                link("업데이트 확인", "https://github.com/rhseung/dues/releases")
            }
            .settingsRows()
            Section {
                link("개인정보 처리방침", "https://github.com/rhseung/dues/blob/main/docs/privacy.md")
                link("피드백 보내기", "https://github.com/rhseung/dues/issues/new")
            } footer: {
                Text("서비스 이름과 로고의 상표권은 각 회사에 있어요. Dues는 이 회사들과 관계가 없어요.")
            }
            .settingsRows()
        }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        return "\(short) (\(info?["CFBundleVersion"] as? String ?? "?"))"
    }

    @ViewBuilder private func link(_ label: String, _ address: String) -> some View {
        if let url = URL(string: address) {
            LabeledContent(label) {
                Link("GitHub에서 열기", destination: url).foregroundStyle(.link)
            }
        }
    }
}
