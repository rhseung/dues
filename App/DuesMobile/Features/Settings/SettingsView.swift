import DuesData
import SwiftUI

struct SettingsView: View {
    @Environment(\.isWide) private var isWide
    @Binding var sheet: Sheet?

    var body: some View {
        if isWide { WideSettings(sheet: $sheet) } else { NarrowSettings(sheet: $sheet) }
    }
}

extension View {
    func settingsForm() -> some View {
        formStyle(.grouped).scrollContentBackground(.hidden)
    }
}

/// 아이폰은 자주 바꾸는 설정을 첫 화면에 펼치고 나머지는 안쪽 화면에 둔다.
private struct NarrowSettings: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings
    @Binding var sheet: Sheet?

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        link(
                            .data,
                            value: String(
                                localized: Launch.shared.isSyncing ? .settingsOn : .settingsOff))
                    }
                    CurrencySection()
                    Section {
                        let library = model.library
                        link(.categories, value: "\(library.categories.count)")
                        link(.paymentMethods, value: "\(library.paymentMethods.count)")
                        link(.lists, value: "\(library.lists.count)")
                    }
                    ReminderSections()
                    RatesSection()
                    Section { link(.about, value: "") }
                }
                .listRowBackground(Color.group)
            }
            .settingsForm()
            .contentMargins(.top, 12, for: .scrollContent)
            .scrollIndicators(.never)
            .scrollEdgeEffectStyle(.soft, for: .top)
            .navigationTitle(.settingsTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    CircleButton.close { sheet = nil }
                }
                .sharedBackgroundVisibility(.hidden)
            }
        }
    }

    private func link(_ tab: SettingsTab, value: String) -> some View {
        NavigationLink {
            SettingsPage(tab: tab)
                // 결제 수단은 카드 영역이 위쪽 여백을 따로 정해서 아래 `contentMargins`가 듣지 않는다.
                .safeAreaPadding(.top, tab == .paymentMethods ? 12 : 0)
                .settingsForm()
                .contentMargins(.top, 12, for: .scrollContent)
                .scrollIndicators(.never)
                .scrollEdgeEffectStyle(.soft, for: .top)
                .navigationTitle(tab.title)
                .navigationBarTitleDisplayMode(.inline)
                // 안쪽 화면은 시트 바탕을 물려받지 않고 시스템 흰색을 칠해서 카드가 묻힌다.
                .containerBackground(Color.sheet, for: .navigation)
        } label: {
            LabeledContent {
                Text(value).fontDesign(.rounded)
            } label: {
                Label {
                    Text(tab.title)
                } icon: {
                    Image(systemName: tab.symbol).foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct WideSettings: View {
    @Binding var sheet: Sheet?
    @State private var tab = SettingsTab.general

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            sidebar
            VStack(spacing: 0) {
                SheetBar(title: Text(tab.title)) {
                    EmptyView()
                } trailing: {
                    CircleButton.close { sheet = nil }
                }
                SettingsPage(tab: tab, fadingEdges: .vertical).settingsForm()
                    .contentMargins(.top, 0, for: .scrollContent)
                    // 결제 수단은 카드만 스크롤되어서 화면 안에서 따로 흐리게 한다.
                    .fadingScroll(tab == .paymentMethods ? [] : .vertical)
            }
        }
        // 키보드 때문에 사이드바보다 낮아지면 제목이 아니라 아래쪽이 잘리게 한다.
        .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
    }

    // 밝은 모드의 `control`은 사이드바 바탕과 거의 같은 색이라 고른 항목이 안 보인다.
    private static let selection = Color(light: "D9D9DE", dark: "45454A")

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(.settingsTitle).font(.title3.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.top, 26)
                .padding(.bottom, 14)
            ForEach(SettingsTab.allCases) { item in
                Button {
                    tab = item
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.symbol).frame(width: 22)
                        Text(item.title)
                        Spacer()
                    }
                    .fontWeight(tab == item ? .semibold : .regular)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(tab == item ? Self.selection : .clear, in: .rect(cornerRadius: 13))
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(width: 256)
        .background(Color(light: "EBEBEE", dark: "2B2B2D").ignoresSafeArea())
    }
}
