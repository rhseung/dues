import SwiftUI

extension Metrics {
    static let swatchColumns = Array(
        repeating: GridItem(.fixed(swatch), spacing: swatchSpacing), count: 6)
    static let swatchGridWidth = swatch * 6 + swatchSpacing * 5
}
