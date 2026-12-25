import DuesData
import SwiftUI

struct PresetPicker: View {
    let startDay: CalendarDay
    @Environment(AppModel.self) private var model
    @Binding var sheet: Sheet?
    @State private var query = ""
    @State private var category: String?
    @FocusState private var isSearching: Bool

    var body: some View {
        let results =
            query.isEmpty ? ServicePreset.inCategory(category) : ServicePreset.search(query)
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    customRow
                    if query.isEmpty { importRow }
                    Text(query.isEmpty ? "서비스" : "검색 결과")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                    if query.isEmpty { categoryRow }
                    LazyVGrid(columns: [GridItem(spacing: 8), GridItem()], spacing: 8) {
                        ForEach(results) { preset in
                            tile(preset.name, preset.icon) {
                                sheet = .add(EditorSeed(preset: preset, startDay: startDay))
                            }
                        }
                    }
                }
                .padding(Spacing.edge)
            }
            .fadingScroll()
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    TextField("서비스 검색", text: $query)
                        .textFieldStyle(.plain)
                        .focused($isSearching)
                        .onSubmit {
                            guard let first = results.first, !query.isEmpty else {
                                return addTyped()
                            }
                            sheet = .add(EditorSeed(preset: first, startDay: startDay))
                        }
                }
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(Color.group, in: .capsule)
                Button("취소") { sheet = nil }
                    .keyboardShortcut(.cancelAction)
                    .controlSize(.large)
            }
            .padding(Spacing.edge)
        }
        .frame(width: 428, height: 456)
        .onAppear { isSearching = true }
    }

    private var importRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("가져오기").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
            HStack(spacing: 8) {
                ForEach(ImportSource.allCases) { source in
                    Button {
                        model.chooseImport(source)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: source.symbol)
                                .font(.system(size: 15, weight: .medium))
                                .frame(width: 20)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(source.rawValue).font(.system(size: 13, weight: .semibold))
                                Text(source.needs)
                                    .font(.system(size: 11)).foregroundStyle(.secondary)
                            }
                            .lineLimit(1)
                        }
                        .padding(.horizontal, Spacing.card)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .tallPanelRow()
                        .background(Color.group, in: .rect(cornerRadius: 14))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14).strokeBorder(Color.hairline)
                        }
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
        HStack(spacing: 4) {
            categoryChip("전체", nil)
            ForEach(ServicePreset.categoryNames, id: \.self) { categoryChip($0, $0) }
        }
    }

    private func categoryChip(_ title: String, _ value: String?) -> some View {
        FilterChip(title: title, isSelected: category == value) { category = value }
    }

    private var customRow: some View {
        Button(action: addTyped) {
            HStack(spacing: 10) {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .bold))
                    .frame(width: 20)
                    .accessibilityHidden(true)
                Text(typedName.isEmpty ? "직접 입력" : "“\(typedName)” 직접 추가")
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.card)
            .frame(height: 40)
            .background(Color.group, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.hairline) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.bottom, 8)
    }

    private var typedName: String { query.trimmingCharacters(in: .whitespaces) }

    private func addTyped() {
        sheet = .add(EditorSeed(name: typedName, startDay: startDay))
    }

    private func tile(
        _ name: String, _ icon: ServiceIcon, _ action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ServiceIconView(icon: icon, name: name, size: 34)
                Text(name).font(.system(size: 13, weight: .bold)).lineLimit(1)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 83)
            .background(Color.group, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.hairline) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
