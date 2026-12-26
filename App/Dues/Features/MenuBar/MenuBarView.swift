import DuesData
import SwiftUI

struct Upcoming: Identifiable {
    let charge: Charge
    let subscription: Subscription
    var id: String { "\(charge.subscriptionID)\(charge.day.iso)" }
    var endsTrial: Bool { charge.day == subscription.trialEndDay }
}

extension AppModel {
    /// 메뉴 막대는 메인 창에서 고른 목록과 상관없이 모든 구독을 보여 준다.
    func upcoming(_ count: Int) -> [Upcoming] {
        let days = today...today.adding(days: 366)
        return calculator(for: library.subscriptions).charges(in: days).lazy.compactMap { charge in
            self.library.subscription(charge.subscriptionID).map {
                Upcoming(charge: charge, subscription: $0)
            }
        }
        .prefix(count).map(\.self)
    }
}

struct MenuBarLabel: View {
    @Environment(\.openWindow) private var openWindow
    let model: AppModel?

    var body: some View {
        Image(systemName: "calendar.badge.clock")
            .onChange(of: model?.navigation.wantsWindow, initial: true) {
                guard let navigation = model?.navigation, navigation.wantsWindow else { return }
                navigation.wantsWindow = false
                NSApp.activate()
                openWindow(id: "main")
            }
        if let model, let next = model.upcoming(1).first {
            Text(next.charge.day.countdown(from: model.today))
                .accessibilityLabel(
                    "다음 결제 \(next.subscription.name), \(next.charge.day.relativeText(from: model.today))"
                )
        }
    }
}

struct MenuBarView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let month = model.today.yearMonth
        let calculator = model.calculator(for: model.library.subscriptions)
        let remaining = calculator.total(of: calculator.charges(in: model.today...month.lastDay))
        let whole = calculator.total(of: calculator.charges(in: month.days))
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(month.month)월에 남은 결제")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                Text(model.text(remaining.money))
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Text("이번 달 \(model.text(whole.money))")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                if !whole.missingRates.isEmpty { MissingRatesLabel(total: whole) }
            }
            .padding(.horizontal, Spacing.card)
            list
            HStack(spacing: 8) {
                Button {
                    show(nil)
                } label: {
                    Text("Dues 열기").frame(maxWidth: .infinity)
                }
                Button("구독 추가", systemImage: "plus") { show(.presets(startDay: nil)) }
                    .help("구독 추가")
                Button("설정", systemImage: "gearshape") {
                    dismiss()
                    NSApp.activate()
                    openSettings()
                }
                .help("설정")
                Button("종료", systemImage: "power") { NSApp.terminate(nil) }
                    .help("Dues 종료")
            }
            .labelStyle(FixedIconLabelStyle())
            .controlSize(.large)
        }
        .font(.system(size: 13))
        .padding(Spacing.edge)
        .frame(width: 340)
    }

    @ViewBuilder private var list: some View {
        let items = model.upcoming(5)
        if items.isEmpty {
            Text("다가오는 결제가 없어요")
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
                        Text("체험 종료").font(.system(size: 10, weight: .bold))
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
