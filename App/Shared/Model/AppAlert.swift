import DuesData

/// 보여 주는 방법은 기기마다 달라서 `show()`는 각 앱에 있다.
struct AppAlert {
    let title: String
    let message: String

    init(title: String, message: String) {
        self.title = title
        self.message = message
    }

    init(_ error: any Error) {
        switch error {
        case StoreError.duplicate(let name, let day, _):
            self.init(title: "이미 있는 구독이에요", message: "\(name) 구독이 \(day.longText) 시작으로 있어요.")
        case StoreError.notFound:
            self.init(title: "구독을 찾을 수 없어요", message: "다른 곳에서 지워졌을 수 있어요.")
        case ImportError.unreadable:
            self.init(title: "파일을 읽을 수 없어요", message: "다른 형식이거나 파일이 손상됐을 수 있어요.")
        case ImportError.recognitionFailed:
            self.init(title: "이미지의 글자를 읽지 못했어요", message: "잠시 뒤 다시 가져와 보세요.")
        case ImportError.missingColumn(let column):
            self.init(title: "\(column) 열이 없어요", message: "첫 줄에 이름과 금액 열의 제목이 있어야 해요.")
        case ImportError.nothingFound:
            self.init(title: "구독을 찾지 못했어요", message: "구독 이름과 결제일이 보이는 파일인지 확인하세요.")
        case ImportError.newerBackup:
            self.init(title: "더 새로운 버전의 백업이에요", message: "Dues를 업데이트한 다음 다시 시도하세요.")
        case StoreError.invalid, StoreError.emptyName:
            self.init(title: "저장할 수 없어요", message: "입력한 값을 확인하세요.")
        default:
            self.init(title: "문제가 생겼어요", message: error.localizedDescription)
        }
    }
}
