import DuesCore
import Foundation
import Testing

@Suite struct MoneyFormatTests {
    let korean = Locale(identifier: "ko_KR")

    @Test func plainAmounts() {
        let format = MoneyFormat(locale: korean)
        #expect(format.string(won(17_000)) == "₩17,000")
        #expect(format.string(Money(minorUnits: 299, currency: .usd)) == "$2.99")
    }

    @Test func hidingDecimalsNeverShowsZeroForACharge() {
        let format = MoneyFormat(locale: korean, hidesDecimals: true)
        #expect(format.string(Money(minorUnits: 299, currency: .usd)) == "$3")
        #expect(format.string(Money(minorUnits: 40, currency: .usd)) == "$0.40")
        #expect(format.string(.zero(.usd)) == "$0")
    }

    @Test func largeAmountsAreAbbreviated() {
        let format = MoneyFormat(locale: korean, abbreviates: true)
        #expect(format.string(won(162_300)) == "₩16.2만")
        #expect(format.string(won(9_900)) == "₩9,900")
    }
}
