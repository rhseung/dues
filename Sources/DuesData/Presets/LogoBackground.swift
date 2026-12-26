import CoreGraphics

/// 받은 로고의 바탕을 한 가지 색으로 고른다.
///
/// 원 전체를 바탕색으로 칠하고 그 위에 로고를 그리는데, icloud.com의 아이콘처럼 바탕이 조금씩 어두워지는
/// 파일은 네모난 가장자리가 보인다. 바탕과 거의 같은 점을 바탕색으로 바꾸면 경계가 사라진다.
public enum LogoBackground {
    /// 이보다 차이가 작으면 바탕이다.
    private static let near = 24
    /// 이보다 차이가 크면 로고다. 그 사이는 섞어서 윤곽이 거칠어지지 않게 한다.
    private static let far = 40

    public static func flatten(_ image: CGImage, to hex: String) -> CGImage? {
        guard let value = Int(hex, radix: 16), let space = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
            let data = context.data
        else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let count = image.width * image.height * 4
        let bytes = data.bindMemory(to: UInt8.self, capacity: count)
        let background = [value >> 16 & 0xFF, value >> 8 & 0xFF, value & 0xFF]
        for start in stride(from: 0, to: count, by: 4) {
            let alpha = Int(bytes[start + 3])
            var distance = 0
            for part in 0..<3 {
                // 색에는 투명도가 곱해져 있으므로 바탕색에도 곱해서 비교한다.
                let base = background[part] * alpha / 255
                distance = max(distance, abs(Int(bytes[start + part]) - base))
            }
            guard distance < far else { continue }
            let weight = max(0, distance - near)
            for part in 0..<3 {
                let base = background[part] * alpha / 255
                let color = Int(bytes[start + part])
                bytes[start + part] = UInt8(base + (color - base) * weight / (far - near))
            }
        }
        return context.makeImage()
    }
}
