import DuesCore
import Foundation

public enum SheetExport {
    /// 지금 가격만 담는다. 가격 기록까지 옮기려면 백업 파일을 쓴다.
    public static func csv(_ library: Library, today: CalendarDay) -> Data {
        let header = [
            "이름", "금액", "통화", "주기", "시작일", "체험 종료일", "종료일", "상태", "상태 변경일", "카테고리",
            "목록", "결제 수단", "알림", "해지 페이지", "메모",
            "인원", "해지 예정일",
        ]
        let rows = library.subscriptions.map { subscription -> [String] in
            let price = subscription.prices.price(on: today)
            let (status, statusDay) =
                switch subscription.status {
                case .active: ("활성", CalendarDay?.none)
                case .canceled(let day): ("해지됨", day)
                case .archived(let day): ("보관됨", day)
                }
            let reminder =
                switch subscription.reminder {
                case .standard: ""
                case .off: "off"
                case .daysBefore(let days): "\(days)"
                }
            return [
                subscription.name, price.plainText, price.currency.rawValue,
                subscription.cycle.text, subscription.startDay.iso,
                subscription.trialEndDay?.iso ?? "", subscription.endDay?.iso ?? "", status,
                statusDay?.iso ?? "", library.category(subscription.categoryID)?.name ?? "",
                library.list(subscription.listID)?.name ?? "",
                library.paymentMethod(subscription.paymentMethodID)?.name ?? "", reminder,
                subscription.cancelURL?.absoluteString ?? "", subscription.notes,
                String(subscription.people), subscription.plannedCancelDay?.iso ?? "",
            ]
        }
        // Excel은 BOM이 없으면 한글을 깨뜨린다.
        return Data(("\u{FEFF}" + DelimitedText.text(from: [header] + rows)).utf8)
    }
}
