import SwiftUI

/// Compact capsule used by the year shortcuts and the filter sheet.
struct ActivityHistoryFilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.inraSystem(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? Color.white : Color.inraText)
                .padding(.horizontal, 13)
                .frame(height: 34)
                .background(
                    isSelected ? Color.inraAccent : Color.inraCard,
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Bottom sheet for date, cycling scene and title filters. All changes write
/// into the same ephemeral filter used by the history list; no data is
/// rewritten or newly downloaded.
struct ActivityHistoryFilterSheet: View {
    let sport: ActivitySportType
    let records: [ActivityHistoryFilterRecord]
    let resultCount: Int
    @Binding var filter: ActivityHistoryFilter
    @Environment(\.dismiss) private var dismiss

    private let monthColumns = Array(
        repeating: GridItem(.flexible(), spacing: 8),
        count: 3
    )

    private var years: [Int] {
        ActivityHistoryFiltering.availableYears(from: records)
    }

    private var monthCounts: [Int: Int] {
        guard let year = filter.year else { return [:] }
        return ActivityHistoryFiltering.monthCounts(in: year, from: records, filter: filter)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    yearSection
                    monthSection
                    if sport.id == "cycling" {
                        sceneSection
                    }
                    titleSection
                    HStack(spacing: 12) {
                        Button {
                            filter = ActivityHistoryFilter()
                        } label: {
                            Text("重置")
                                .font(.inraSystem(size: 15, weight: .semibold))
                                .foregroundStyle(filter.isActive ? Color.inraText : Color.inraTertiaryText)
                                .padding(.horizontal, 18)
                                .frame(height: 42)
                                .background(Color.inraField, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(!filter.isActive)
                        Spacer(minLength: 8)
                        Text("\(resultCount) 条匹配")
                            .font(.inraSystem(size: 15, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 36)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(InraAmbientBackground().ignoresSafeArea())
            .navigationTitle("筛选\(sport.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                    .font(.inraSystem(size: 16, weight: .semibold))
                    .foregroundStyle(Color.white)
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var yearSection: some View {
        filterBlock("年份") {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 86), spacing: 8)],
                alignment: .leading,
                spacing: 8
            ) {
                ActivityHistoryFilterChip(title: "全部年份", isSelected: filter.year == nil) {
                    filter.selectYear(nil)
                }
                ForEach(years, id: \.self) { year in
                    ActivityHistoryFilterChip(title: "\(year)年", isSelected: filter.year == year) {
                        filter.selectYear(year)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var monthSection: some View {
        if let year = filter.year {
            filterBlock("月份 · 可多选", trailing: filter.months.isEmpty ? "全年" : "已选 \(filter.months.count) 个月") {
                LazyVGrid(columns: monthColumns, spacing: 8) {
                    ForEach(1...12, id: \.self) { month in
                        let count = monthCounts[month] ?? 0
                        let isSelected = filter.months.contains(month)
                        Button {
                            if isSelected {
                                filter.months.remove(month)
                            } else {
                                filter.months.insert(month)
                            }
                        } label: {
                            VStack(spacing: 2) {
                                Text("\(month)月")
                                    .font(.inraSystem(size: 15, weight: .semibold))
                                Text(count > 0 ? "\(count) 条" : (isSelected ? "0 条" : "无记录"))
                                    .font(.inraSystem(size: 11, weight: .regular))
                                    .monospacedDigit()
                            }
                            .foregroundStyle(
                                isSelected ? Color.white : (count > 0 ? Color.inraText : Color.inraTertiaryText)
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(
                                isSelected ? Color.inraAccent : Color.inraCard,
                                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                        // A selected month that becomes empty after choosing a
                        // scene/keyword stays tappable so it can be removed.
                        .disabled(count == 0 && !isSelected)
                        .opacity(count == 0 && !isSelected ? 0.48 : 1)
                        .accessibilityLabel("\(year)年\(month)月，\(count > 0 ? "\(count) 条" : (isSelected ? "0 条" : "无记录"))")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                Text(verbatim: "不选月份就是全年 \(year)；选多个只留下这些月份。")
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            filterBlock("月份") {
                Text("先在上面选一个年份，就能按月份多选，并直接看到每月有几条。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var sceneSection: some View {
        filterBlock("骑行场景") {
            HStack(spacing: 8) {
                ForEach(ActivityHistoryScene.allCases) { scene in
                    ActivityHistoryFilterChip(title: scene.title, isSelected: filter.scene == scene) {
                        filter.scene = scene
                    }
                }
            }
        }
    }

    private var titleSection: some View {
        filterBlock("标题关键词") {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.inraSystem(size: 14, weight: .semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                    .accessibilityHidden(true)
                TextField(titlePlaceholder, text: $filter.titleQuery)
                    .font(.inraSystem(size: 15, weight: .medium))
                    .foregroundStyle(Color.inraText)
                    .tint(Color.inraAccent)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)
                if !filter.titleQuery.isEmpty {
                    Button {
                        filter.titleQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("清空标题关键词")
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(Color.inraField, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            Text(titleHelp)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var titlePlaceholder: String {
        sport.id == "cycling" ? "例如：香山探路" : "输入训练名称关键词"
    }

    private var titleHelp: String {
        if sport.id == "cycling" {
            return "只搜名称，不是备注。多数骑行名称是「户外骑行」或「室内骑行」，这时用上面的年份、月份和场景更快。"
        }
        return "只搜训练标题，不是备注；可以输入你在 Apple 健康训练名称里看到的词。"
    }

    private func filterBlock<Content: View>(
        _ title: String,
        trailing: String? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.inraSystem(size: 17, weight: .bold))
                    .foregroundStyle(Color.inraText)
                Spacer(minLength: 8)
                if let trailing {
                    Text(trailing)
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                }
            }
            content()
        }
    }
}
