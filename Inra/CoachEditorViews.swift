import SwiftUI

struct CoachProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var profile: CoachProfile
    @State private var ftpText: String
    @State private var validationMessage: String?
    let detectedFTP: Double?
    let onSave: (CoachProfile) -> Void

    init(profile: CoachProfile, detectedFTP: Double?, onSave: @escaping (CoachProfile) -> Void) {
        self.detectedFTP = detectedFTP
        self.onSave = onSave
        _profile = State(initialValue: profile)
        _ftpText = State(initialValue: profile.ftpOverride.map { String(format: "%.0f", $0) } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("训练目标", selection: $profile.goal) {
                        ForEach(CoachGoalKind.allCases) { goal in
                            Label(goal.title, systemImage: goal.symbol).tag(goal)
                        }
                    }
                    Text(profile.goal.subtitle)
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                    if profile.goal == .event {
                        TextField("比赛 / 目标名称", text: $profile.eventName)
                        DatePicker("目标日期", selection: eventDateBinding, displayedComponents: .date)
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                    }
                } header: {
                    Text("目标")
                }
                .listRowBackground(Color.inraCard)

                Section {
                    VStack(alignment: .leading, spacing: 9) {
                        Text("训练日（每周至少 2 天）")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                        HStack(spacing: 7) {
                            ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { weekday in
                                weekdayButton(weekday)
                            }
                        }
                    }
                    Stepper("每周可训练总时长：\(profile.weeklyMinutes) 分钟", value: $profile.weeklyMinutes, in: 60...1500, step: 30)
                    Picker("训练经验", selection: $profile.experience) {
                        ForEach(CoachExperience.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                } header: {
                    Text("训练安排")
                } footer: {
                    Text("系统会在你选择的日子里安排训练；最后一个训练日优先作为长距离日。")
                }
                .listRowBackground(Color.inraCard)

                Section {
                    TextField("FTP（瓦）", text: $ftpText)
                        .keyboardType(.decimalPad)
                    if let detectedFTP {
                        Text("iGPSPORT 同步 FTP：\(Int(detectedFTP.rounded())) W。留空则优先使用它。")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    } else {
                        Text("还没有检测到 FTP，可以先留空；目标仍会以 %FTP 保存。")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                } header: {
                    Text("强度基准")
                }
                .listRowBackground(Color.inraCard)

                Section("备注") {
                    TextField("例如：周末不能骑太久 / 膝盖需要留意", text: $profile.notes, axis: .vertical)
                        .lineLimit(3...6)
                }
                .listRowBackground(Color.inraCard)

                if let validationMessage {
                    Section {
                        Text(validationMessage)
                            .font(.footnote)
                            .foregroundStyle(Color.red)
                    }
                    .listRowBackground(Color.inraCard)
                }
            }
            .scrollContentBackground(.hidden)
            .background(InraAmbientBackground())
            .navigationTitle("教练档案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                }
            }
        }
    }

    private var defaultEventDate: Date {
        Calendar.current.date(byAdding: .weekOfYear, value: 8, to: Date()) ?? Date()
    }

    private var eventDateBinding: Binding<Date> {
        Binding(
            get: { profile.targetDate ?? defaultEventDate },
            set: { profile.targetDate = Calendar.current.startOfDay(for: $0) }
        )
    }

    private func weekdayButton(_ weekday: Int) -> some View {
        let selected = profile.trainingWeekdays.contains(weekday)
        let remaining = profile.trainingWeekdays.filter { $0 != weekday }.count
        return Button {
            if selected {
                guard remaining >= 2 else { return }
                profile.trainingWeekdays.removeAll { $0 == weekday }
            } else {
                profile.trainingWeekdays.append(weekday)
            }
            profile.trainingWeekdays = CoachCalendar.orderedWeekdays(profile.trainingWeekdays)
        } label: {
            Text(CoachCalendar.weekdayLabel(weekday))
                .font(.inraSystem(size: 14, weight: .semibold))
                .foregroundStyle(selected ? Color.white : Color.inraText)
                .frame(width: 32, height: 32)
                .background(selected ? Color.inraAccent : Color.inraField, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("周\(CoachCalendar.weekdayLabel(weekday))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func save() {
        guard profile.weeklyMinutes >= 60 else {
            validationMessage = "每周可训练总时长至少 60 分钟。"
            return
        }
        guard profile.trainingWeekdays.count >= 2 else {
            validationMessage = "每周至少选择 2 个训练日。"
            return
        }
        if profile.goal == .event, profile.targetDate == nil {
            profile.targetDate = Calendar.current.startOfDay(for: defaultEventDate)
        }
        let trimmed = ftpText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            profile.ftpOverride = nil
        } else if let value = Double(trimmed), value > 0, value < 3000 {
            profile.ftpOverride = value
        } else {
            validationMessage = "FTP 请输入 1–3000 之间的数字，或留空使用自动检测值。"
            return
        }
        profile.trainingWeekdays = CoachCalendar.orderedWeekdays(profile.trainingWeekdays)
        onSave(profile)
        dismiss()
    }
}

struct CoachWorkoutEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var workout: CoachWorkout
    let onSave: (CoachWorkout) -> Void
    let onDelete: (UUID) -> Void

    init(
        workout: CoachWorkout,
        onSave: @escaping (CoachWorkout) -> Void,
        onDelete: @escaping (UUID) -> Void
    ) {
        _workout = State(initialValue: workout)
        self.onSave = onSave
        self.onDelete = onDelete
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("安排") {
                    DatePicker("日期", selection: $workout.date, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                    TextField("课表标题", text: $workout.title)
                    Picker("训练强度", selection: $workout.intensity) {
                        ForEach(CoachIntensity.allCases) { intensity in
                            Text(intensity.title).tag(intensity)
                        }
                    }
                    Stepper("时长：\(workout.durationMinutes) 分钟", value: $workout.durationMinutes, in: 15...360, step: 5)
                }
                .listRowBackground(Color.inraCard)
                .onChange(of: workout.intensity) { _, newValue in
                    workout.targetPercentLow = newValue.percentLow
                    workout.targetPercentHigh = newValue.percentHigh
                    workout.structure = newValue.structure
                    workout.purpose = newValue.purpose
                }

                Section("强度结构") {
                    Text("\(workout.targetPercentLow)–\(workout.targetPercentHigh)% FTP")
                        .font(.inraSystem(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inraAccent)
                    Text(workout.structure)
                        .font(.inraSystem(size: 14))
                        .foregroundStyle(Color.inraText)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(workout.purpose)
                        .font(.inraSystem(size: 13))
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .listRowBackground(Color.inraCard)

                Section("备注") {
                    TextField("备注", text: $workout.notes, axis: .vertical)
                        .lineLimit(2...5)
                }
                .listRowBackground(Color.inraCard)

                Section {
                    Button("删除这节日课", role: .destructive) {
                        onDelete(workout.id)
                        dismiss()
                    }
                }
                .listRowBackground(Color.inraCard)
            }
            .scrollContentBackground(.hidden)
            .background(InraAmbientBackground())
            .navigationTitle("编辑课表")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        workout.title = workout.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? "\(workout.intensity.title) · \(workout.durationMinutes) 分钟"
                            : workout.title
                        onSave(workout)
                        dismiss()
                    }
                }
            }
        }
    }
}
