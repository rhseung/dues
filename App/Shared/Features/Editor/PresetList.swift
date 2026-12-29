import DuesCore
import DuesData
import DuesFeatures
import SwiftUI

/// 직접 입력, 가져오기, 서비스 목록. 검색 칸은 각 앱이 둔다.
struct PresetList: View {
    let query: String
    let startDay: CalendarDay
    let columns: Int
    @Binding var sheet: Sheet?
    let importFrom: (ImportSource) -> Void
    @State private var category: String?

    var body: some View {
        let results =
            query.isEmpty ? ServicePreset.inCategory(category) : ServicePreset.search(query)
        VStack(alignment: .leading, spacing: Metrics.tileSpacing) {
            customRow
            if query.isEmpty { importRow }
            Text(query.isEmpty ? .presetsServices : .presetsResults)
                .font(.panelNote.weight(.semibold))
                .foregroundStyle(.secondary)
            if query.isEmpty { categoryRow }
            LazyVGrid(
                columns: Array(repeating: GridItem(spacing: Metrics.tileSpacing), count: columns),
                spacing: Metrics.tileSpacing
            ) {
                ForEach(results) { preset in
                    tile(preset.name, preset.icon) {
                        sheet = .add(EditorSeed(preset: preset, startDay: startDay))
                    }
                }
            }
        }
    }

    /// 검색 칸에서 엔터를 누르면 첫 결과를 고르고, 결과가 없으면 쓴 이름으로 추가한다.
    static func submit(_ query: String, startDay: CalendarDay) -> Sheet {
        let first = query.isEmpty ? nil : ServicePreset.search(query).first
        return .add(EditorSeed(preset: first, name: typedName(query), startDay: startDay))
    }

    private static func typedName(_ query: String) -> String {
        query.trimmingCharacters(in: .whitespaces)
    }

    private var importRow: some View {
        VStack(alignment: .leading, spacing: Metrics.tileSpacing) {
            Text(.importTitle).font(.panelNote.weight(.semibold)).foregroundStyle(.secondary)
            HStack(spacing: Metrics.tileSpacing) {
                ForEach(ImportSource.allCases) { source in
                    Button {
                        importFrom(source)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: source.symbol)
                                .font(.panel.weight(.medium))
                                .frame(width: Metrics.rowIcon + 2)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(source.name).font(.panel.weight(.semibold))
                                Text(source.needs)
                                    .font(.panelCaption).foregroundStyle(.secondary)
                            }
                            .lineLimit(1)
                        }
                        .padding(.horizontal, Spacing.card)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .tallPanelRow()
                        .panelBackground()
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .help(source.guide)
                }
            }
        }
        .padding(.bottom, 8)
    }

    private var categoryRow: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Metrics.chipSpacing) {
                categoryChip(Text(.commonAll), nil)
                ForEach(ServicePreset.categoryNames, id: \.self) {
                    categoryChip(Text(DefaultNames.shown($0)), $0)
                }
            }
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .scrollClipDisabled()
    }

    private func categoryChip(_ title: Text, _ value: String?) -> some View {
        FilterChip(title: title, isSelected: category == value) { category = value }
    }

    private var customRow: some View {
        let typedName = Self.typedName(query)
        return Button {
            sheet = .add(EditorSeed(name: typedName, startDay: startDay))
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "plus")
                    .font(.panel.weight(.bold))
                    .frame(width: Metrics.rowIcon + 2)
                    .accessibilityHidden(true)
                Text(typedName.isEmpty ? .presetsCustom : .presetsCustomNamed(typedName))
                    .font(.panel.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.card)
            .frame(height: Metrics.customRow)
            .panelBackground()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.bottom, 8)
    }

    private func tile(
        _ name: String, _ icon: ServiceIcon, _ action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ServiceIconView(icon: icon, name: name, size: Metrics.presetIcon)
                Text(name).font(.panel.weight(.bold)).lineLimit(1)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: Metrics.presetTile)
            .panelBackground()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
