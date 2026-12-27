import DuesCore
import Foundation
import SwiftData

// 기본값을 저장소에 넣어 두면 새 Mac이 동기화 전에 같은 기본값을 또 만들어 중복이 생긴다. 고정된 id로
// 코드에 두고, 사용자가 바꾼 것만 기록한다.
public enum Defaults {
    public static let lists = ["개인", "업무"].enumerated().map { index, name in
        SubscriptionList(id: fixedID(kind: 1, index), name: name, order: index)
    }

    public static let categories = [
        ("엔터테인먼트", "FF453A"), ("음악", "30A46C"), ("AI", "D9785A"), ("생산성", "BF5AF2"),
        ("유틸리티", "0A84FF"), ("학습", "F5A524"), ("기타", "8E8E93"),
    ].enumerated().map { index, item in
        DuesCore.Category(
            id: fixedID(kind: 2, index), name: item.0, colorHex: item.1, order: index)
    }

    private static func fixedID(kind: UInt8, _ index: Int) -> UUID {
        UUID(
            uuid: (
                0xD0, 0xE5, 0, 0, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, kind,
                UInt8(clamping: index + 1)
            ))
    }
}
