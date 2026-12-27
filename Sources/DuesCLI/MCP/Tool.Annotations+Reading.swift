import MCP

extension Tool.Annotations {
    /// 저장소를 읽기만 하는 도구.
    static let reading: Self = [.readOnly, .idempotent, .closedWorld]
}
