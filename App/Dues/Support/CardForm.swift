import SwiftUI

/// 설정 화면의 폼.
///
/// `.grouped`는 버튼이 있는 줄의 위아래 여백을 다르게 두고, 제목이 있는 묶음과 없는 묶음의 사이도 다르게 띄운다.
/// 줄 높이를 `PanelRow`와 맞추려고 카드를 직접 그린다.
struct CardFormStyle: FormStyle {
    func makeBody(configuration: Configuration) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Group(sections: configuration.content) { sections in
                    ForEach(sections) { CardSection(section: $0) }
                }
            }
            .padding(20)
        }
        .labeledContentStyle(CardRowStyle())
        .toggleStyle(CardToggleStyle())
    }
}

extension FormStyle where Self == CardFormStyle {
    static var cards: CardFormStyle { CardFormStyle() }
}

private struct CardSection: View {
    let section: SectionConfiguration

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            section.header.font(.headline).padding(.horizontal, Spacing.card)
            GroupPanel(fill: Color.primary.opacity(0.035), border: .clear) {
                ForEach(section.content) { row in
                    row.frame(maxWidth: .infinity, alignment: .leading).panelRow()
                }
            }
            section.footer.font(.subheadline).foregroundStyle(.secondary)
                .padding(.horizontal, Spacing.card)
        }
    }
}

private struct CardRowStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            RowLabel(content: configuration.label)
            Spacer(minLength: 12)
            configuration.content.foregroundStyle(.secondary)
        }
    }
}

private struct CardToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            RowLabel(content: configuration.label)
            Spacer(minLength: 12)
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
        }
    }
}

/// 첫 줄은 이름이고, 그 아래는 작은 설명이다.
private struct RowLabel<Content: View>: View {
    let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Group(subviews: content) { lines in
                ForEach(lines) { line in
                    if line.id == lines.first?.id {
                        line
                    } else {
                        line.font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
