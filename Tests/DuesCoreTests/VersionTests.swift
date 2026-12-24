import DuesCore
import Testing

@Test func versionIsSemantic() {
    #expect(Dues.version.split(separator: ".").count == 3)
}
