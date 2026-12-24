import DuesData
import SwiftUI

struct MonthHeader: View {
    @Environment(AppModel.self) private var model
    @Binding var month: YearMonth
    let total: Total
    let largest: Charge?

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                step(-1, "이전 달", "chevron.left")
                Button(month.title) { month = model.today.yearMonth }
                    .buttonStyle(.plain)
                    .font(.system(size: 16, weight: .medium))
                    .help("이번 달로 가기")
                step(1, "다음 달", "chevron.right")
            }
            .foregroundStyle(.secondary)
            Text(model.text(total.money))
                .font(.system(size: 35, weight: .bold))
                .contentTransition(.numericText())
                .animation(.snappy, value: total)
                .accessibilityLabel("\(month.title) 합계 \(model.text(total.money))")
            if total.missingRates.isEmpty { pill } else { missingRates }
        }
    }

    private func step(_ months: Int, _ label: String, _ symbol: String) -> some View {
        Button(label, systemImage: symbol) { month = month.adding(months: months) }
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            .font(.system(size: 11, weight: .semibold))
            .frame(width: 24, height: 24)
            .contentShape(.rect)
            .help(label)
    }

    @ViewBuilder private var pill: some View {
        if let largest, let subscription = model.library.subscription(largest.subscriptionID) {
            HStack(spacing: 8) {
                Circle().fill(Color(hex: subscription.icon.tint)).frame(width: 7, height: 7)
                Text(subscription.name).lineLimit(1)
                Text("·").foregroundStyle(.secondary)
                Text(model.text(largest.price))
            }
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 14)
            .frame(height: 28)
            .background(Color.cell, in: .capsule)
            .help("이달에 가장 큰 결제")
            .accessibilityElement(children: .combine)
            .accessibilityHint("이달에 가장 큰 결제")
        } else {
            Text("일반 월")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(light: "2F7A2B", dark: "7FCF83"))
                .padding(.horizontal, 12)
                .frame(height: 24)
                .background(Color(light: "E7F5E4", dark: "2F3F31"), in: .capsule)
        }
    }

    private var missingRates: some View {
        let codes = total.missingRates.map(\.rawValue).sorted().joined(separator: ", ")
        return Label("\(codes) 환율이 없어 합계에서 빠졌어요", systemImage: "exclamationmark.triangle")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Color.increase)
            .frame(height: 28)
    }
}
