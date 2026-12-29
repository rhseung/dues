import DuesCore
import DuesData
import DuesFeatures
import SwiftUI

struct MenuBarView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let whole = model.menuBar.monthTotal
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(.menuBarRemaining(YearMonth.name(ofMonth: model.menuBar.month.month - 1)))
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                Text(model.text(model.menuBar.remaining.money))
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Text(.menuBarMonthTotal(model.text(whole.money)))
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                if !whole.missingRates.isEmpty { MissingRatesLabel(total: whole) }
            }
            .padding(.horizontal, Spacing.card)
            list
            HStack(spacing: 8) {
                Button {
                    show(nil)
                } label: {
                    Text(.menuBarOpen).frame(maxWidth: .infinity)
                }
                Button(.subscriptionsAdd, systemImage: "plus") { show(.presets(startDay: nil)) }
                    .help(.subscriptionsAdd)
                Button(.settingsTitle, systemImage: "gearshape") {
                    dismiss()
                    NSApp.activate()
                    openSettings()
                }
                .help(.settingsTitle)
                Button(.menuBarQuit, systemImage: "power") { NSApp.terminate(nil) }
                    .help(.menuBarQuitHelp)
            }
            .labelStyle(FixedIconLabelStyle())
            .controlSize(.large)
        }
        .font(.system(size: 13))
        .padding(Spacing.edge)
        .frame(width: 340)
    }

    @ViewBuilder private var list: some View {
        let items = model.menuBar.upcoming(5)
        if items.isEmpty {
            Text(.menuBarEmpty)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 80)
        } else {
            GroupPanel {
                ForEach(items) { item in
                    Button {
                        show(.detail(item.subscription.id))
                    } label: {
                        row(item)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func row(_ item: Upcoming) -> some View {
        HStack(spacing: 10) {
            ServiceIconView(icon: item.subscription.icon, name: item.subscription.name, size: 28)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(item.subscription.name).fontWeight(.semibold).lineLimit(1)
                    if item.endsTrial {
                        Text(.menuBarTrialEnds).font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(light: "5B4BD6", dark: "B3A8FF"))
                    }
                }
                Text(item.charge.day.shortText).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                Text(model.text(item.charge.price)).fontWeight(.semibold).fontDesign(.rounded)
                Text(item.charge.day.countdown(from: model.today))
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
        }
        .tallPanelRow()
        .contentShape(.rect)
    }

    private func show(_ sheet: Sheet?) {
        dismiss()
        model.navigation.sheet = sheet
        NSApp.activate()
        openWindow(id: "main")
    }
}

/// 버튼은 아이콘 크기를 따라가서, 그대로 두면 낮은 "+" 버튼만 작아진다. 글 한 줄 높이로 맞춘다.
private struct FixedIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        Label(configuration).labelStyle(.iconOnly).frame(width: 18, height: 16)
    }
}
