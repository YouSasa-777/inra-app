import SwiftUI

struct RawRideView: View {
    let ride: RideSummary
    let records: [RideRecordPoint]

    @State private var visibleCount = 300
    @State private var showDataNote = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var visibleRecords: ArraySlice<RideRecordPoint> {
        records.prefix(visibleCount)
    }

    var body: some View {
        List {
            Section {
                HStack(alignment: .firstTextBaseline) {
                    Text(ride.displayTitle)
                        .font(.inraSystem(size: 18, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Text("\(records.count.formatted()) 条")
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(Color.inraSecondaryText)
                }
                if let first = records.first, let last = records.last {
                    Text("\(InraFormat.shortDate(first.timestamp)) – \(InraFormat.shortDate(last.timestamp))")
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(Color.inraSecondaryText)
                }
                DisclosureGroup(isExpanded: $showDataNote) {
                    Text("时间按本地时区显示，其余数值保持 FIT 的原始口径。完整字段也可以导出 JSON / CSV。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 6)
                } label: {
                    Label("数据说明", systemImage: "doc.text.magnifyingglass")
                        .font(.inraSystem(size: 15, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                }
                .tint(Color.inraSecondaryText)
            }
            .padding(.vertical, 4)
            .listRowBackground(Color.inraCard)

            Section {
                ForEach(Array(visibleRecords.enumerated()), id: \.offset) { _, record in
                    RawRecordRow(record: record)
                        .listRowBackground(Color.inraCard)
                }

                if visibleCount < records.count {
                    Button {
                        if reduceMotion {
                            visibleCount = min(records.count, visibleCount + 300)
                        } else {
                            withAnimation(.easeOut(duration: 0.2)) {
                                visibleCount = min(records.count, visibleCount + 300)
                            }
                        }
                    } label: {
                        HStack {
                            Text("加载更多")
                            Spacer()
                            Text("\(visibleCount) / \(records.count)")
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        .font(.footnote.weight(.semibold))
                    }
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("逐段记录")
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("原始记录")
        .navigationBarTitleDisplayMode(.inline)
    }
}
private struct RawRecordRow: View {
    let record: RideRecordPoint

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Self.timeFormatter.string(from: record.timestamp))
                    .foregroundStyle(Color.inraSecondaryText)
                Spacer(minLength: 8)
                if let power = record.power {
                    Text("\(InraFormat.decimal(power, digits: 0)) W")
                        .foregroundStyle(Color.inraText)
                }
                if let heartRate = record.heartRate {
                    Text("\(InraFormat.bpm(heartRate)) bpm")
                        .foregroundStyle(Color.inraAccent)
                }
            }
            .font(.inraSystem(size: 13, weight: .semibold, design: .monospaced))

            Text(secondaryLine)
                .font(.inraSystem(size: 11, weight: .regular, design: .monospaced))
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if let locationLine {
                Text(locationLine)
                    .font(.inraSystem(size: 11, weight: .regular, design: .monospaced))
                    .foregroundStyle(Color.inraTertiaryText)
            }
        }
        .padding(.vertical, 3)
    }

    private var secondaryLine: String {
        var items: [String] = []
        if let cadence = record.cadence {
            items.append("踏频 \(InraFormat.decimal(cadence, digits: 0)) rpm")
        }
        if let speed = record.speedMPS {
            items.append("速度 \(String(format: "%.2f", speed)) m/s")
        }
        if let distance = record.distanceMeters {
            items.append("距离 \(String(format: "%.0f", distance)) m")
        }
        if let altitude = record.altitudeMeters {
            items.append("海拔 \(String(format: "%.1f", altitude)) m")
        }
        if let temperature = record.temperatureC {
            items.append("温度 \(InraFormat.decimal(temperature, digits: 0)) °C")
        }
        return items.isEmpty ? "无踏频、速度、距离、海拔或温度字段" : items.joined(separator: " · ")
    }

    private var locationLine: String? {
        guard let latitude = record.latitude, let longitude = record.longitude else { return nil }
        return String(format: "GPS %.6f, %.6f", latitude, longitude)
    }
}
