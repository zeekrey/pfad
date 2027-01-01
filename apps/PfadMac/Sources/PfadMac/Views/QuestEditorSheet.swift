import SwiftUI

struct QuestEditorSheet: View {
    @Bindable var vm: PfadViewModel
    let existingQuest: QuestTodoItem?
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var description: String = ""
    @State private var difficulty: String = "steady"
    @State private var status: String = "pending"
    @State private var milestoneId: String = ""
    @State private var partialNote: String = ""
    @State private var isSaving: Bool = false

    private var isEditing: Bool { existingQuest != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isEditing ? "Edit Quest" : "Add Quest")
                        .font(.title3.weight(.bold))
                    Text(isEditing ? "Update this quest's details, difficulty, or milestone." : "Add a new actionable todo to your ordered quest plan.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
            }

            Form {
                Section("Quest Details") {
                    TextField("Quest title", text: $title)
                        .textFieldStyle(.roundedBorder)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Description")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        TextEditor(text: $description)
                            .font(.body)
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .frame(minHeight: 84, maxHeight: 130)
                            .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }

                Section("Classification") {
                    Picker("Difficulty", selection: $difficulty) {
                        Text("Gentle").tag("gentle")
                        Text("Steady").tag("steady")
                        Text("Stretch").tag("stretch")
                    }
                    .pickerStyle(.segmented)

                    if !vm.state.milestones.isEmpty {
                        Picker("Milestone", selection: $milestoneId) {
                            Text("Unassigned").tag("")
                            ForEach(vm.state.milestones) { ms in
                                Text(ms.title).tag(ms.id)
                            }
                        }
                    }

                    if isEditing {
                        Picker("Status", selection: $status) {
                            Text("Pending").tag("pending")
                            Text("Partial").tag("partial")
                            Text("Completed").tag("completed")
                        }
                        .pickerStyle(.segmented)

                        if status == "partial" || !partialNote.isEmpty {
                            TextField("Partial progress note (optional)", text: $partialNote)
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                if let quest = existingQuest {
                    Button("Delete Quest", role: .destructive) {
                        Task {
                            await vm.deleteQuest(quest)
                            dismiss()
                        }
                    }
                    .buttonStyle(.glass)
                }

                Spacer()

                Button {
                    save()
                } label: {
                    if isSaving {
                        ProgressView().controlSize(.small)
                    } else {
                        Text(isEditing ? "Save Changes" : "Add to Quest Plan")
                    }
                }
                .buttonStyle(.glassProminent)
                .tint(.teal)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSaving)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 520, height: isEditing ? 490 : 420)
        .onAppear {
            if let q = existingQuest {
                title = q.title
                description = q.description
                difficulty = q.difficulty
                status = q.status
                milestoneId = q.milestoneId ?? ""
                partialNote = q.partialNote ?? ""
            }
        }
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }
        isSaving = true

        Task {
            defer { isSaving = false }
            let selectedMilestone: String? = milestoneId.isEmpty ? nil : milestoneId
            let ok: Bool
            if let existing = existingQuest {
                ok = await vm.updateQuest(
                    id: existing.id,
                    title: trimmedTitle,
                    description: description,
                    difficulty: difficulty,
                    status: status,
                    partialNote: partialNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : partialNote,
                    milestoneId: selectedMilestone
                )
            } else {
                ok = await vm.createQuest(
                    title: trimmedTitle,
                    description: description,
                    difficulty: difficulty,
                    milestoneId: selectedMilestone
                )
            }
            if ok {
                dismiss()
            }
        }
    }
}
