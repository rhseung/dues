import SwiftUI

/// 시트 맨 위의 제목과 양쪽 버튼.
struct SheetBar<Leading: View, Trailing: View>: View {
    let title: String
    var subtitle: String?
    var isWarning = false
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        ZStack {
            VStack(spacing: 1) {
                Text(title).font(.barTitle).accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(.panelNote)
                        .foregroundStyle(isWarning ? Color.increase : .secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, Metrics.barButton * 1.7)
            HStack {
                leading
                Spacer()
                trailing
            }
        }
        .frame(minHeight: Metrics.barButton)
        .padding(.horizontal, Spacing.edge)
        .padding(.top, Spacing.edge)
        .padding(.bottom, SheetBarMetrics.bottom)
    }
}
