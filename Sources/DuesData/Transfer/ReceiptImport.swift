import DuesCore
import Foundation

/// App Store 구독 화면을 찍은 이미지에서 읽은 글을 해석한다.
public enum ReceiptImport {
    /// `lines`는 화면에서 위에서 아래 순서다.
    public static func read(
        lines: [String], into library: Library, today: CalendarDay
    ) throws -> ImportResult {
        let base = library.preferences.baseCurrency
        var result = ImportResult()
        var block: [String] = []
        for line in lines.map(\.trimmed) where !isNoise(line) {
            guard let renewal = renewal(in: line, today: today) else {
                // 금액이 날짜 아래에 적힌 화면도 있다.
                if block.isEmpty, let last = result.candidates.indices.last,
                    result.candidates[last].needsPrice, let price = price(in: line, base: base)
                {
                    result.candidates[last].draft.price = price
                    result.candidates[last].needsPrice = false
                } else {
                    block.append(line)
                }
                continue
            }
            if case .renews(let day) = renewal,
                let candidate = candidate(block, dateLine: line, day: day, base: base)
            {
                result.candidates.append(candidate)
            }
            block = []
        }
        guard !result.candidates.isEmpty else { throw ImportError.nothingFound }
        result.markExisting(in: library)
        return result
    }

    private enum Renewal { case renews(CalendarDay), expired }

    private static func candidate(
        _ block: [String], dateLine: String, day: CalendarDay, base: CurrencyCode
    ) -> ImportCandidate? {
        let names = block.lazy.map { $0.replacing(priceText, with: "").trimmed }
        guard let name = names.first(where: { !$0.isEmpty }) else { return nil }
        let lines = block + [dateLine]
        let price = price(in: lines.joined(separator: " "), base: base)
        var candidate = ImportCandidate(
            draft: SubscriptionDraft(
                name: name, price: price ?? .zero(base), cycle: cycle(in: lines), startDay: day))
        candidate.needsPrice = price == nil
        candidate.fillFromPreset()
        return candidate
    }

    // OCR은 ₩를 W로 읽는 일이 잦다.
    private static var priceText: Regex<Substring> {
        /(?:US\$|₩|￦|W|\$|€|£|¥)\s?[0-9][0-9.,]*|[0-9][0-9,]*원/
    }

    private static func price(in text: String, base: CurrencyCode) -> Money? {
        guard let match = text.firstMatch(of: priceText) else { return nil }
        let found = String(match.output)
        return LooseText.money(found, currency: found.hasPrefix("W") ? .krw : nil, base: base)
    }

    private static func renewal(in line: String, today: CalendarDay) -> Renewal? {
        let text = line.lowercased()
        if ["만료", "expire"].contains(where: text.contains) { return .expired }
        let words = ["갱신", "다음 결제", "다음 청구", "renew", "next billing", "next payment"]
        guard words.contains(where: text.contains) else { return nil }
        return LooseText.upcomingDay(line, today: today).map(Renewal.renews)
    }

    private static func cycle(in lines: [String]) -> BillingCycle {
        for line in lines {
            // 날짜의 "1월 3일"을 주기로 읽지 않도록 지우고 찾는다.
            let text = line.replacing(/([0-9]{4}년\s*)?[0-9]{1,2}월\s*[0-9]{1,2}일/, with: "")
                .lowercased()
            if text.contains(/[0-9]+\s*(개월|년|주|month|year|week)/),
                let cycle = LooseText.cycle(text)
            {
                return cycle
            }
            if ["연간", "매년", "/년", "year", "annual"].contains(where: text.contains) {
                return .yearly
            }
        }
        return .monthly
    }

    private static func isNoise(_ line: String) -> Bool {
        let titles: Set = [
            "", "구독", "활성", "활성화됨", "비활성", "사용 중", "완료", "편집", "계정", "뒤로", "모두 보기",
            "subscriptions", "active", "inactive", "done", "edit", "account", "back",
        ]
        return titles.contains(line.lowercased())
            || line.wholeMatch(of: /[0-9]{1,2}:[0-9]{2}/) != nil
    }
}
