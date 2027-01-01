import SwiftUI

struct QuestEditorSheet: View {
    @Bindable var vm: PfadViewModel
    let existingQuest: QuestTodoItem?
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var descriptionText: String = ""
    @State private var difficulty: String = "steady"
    @State private var status: String = "pending"
    @State private var selectedMilestoneId: String = ""
    @State private var isSaving: Bool = false
    @State private var showDeleteConfirmation: Bool = false

    private var isEditing: Bool { existingQuest != nil }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSaving
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Quest") {
                    TextField("Quest title", text: $title)
                        .font(.body)

                    TextField("Description or notes (optional)", text: $descriptionText, axis: .vertical)
                        .lineLimit(3...6)
                        .font(.subheadline)
                }

                Section("Difficulty") {
                    Picker("Difficulty", selection: $difficulty) {
                        Text("Gentle").tag("gentle")
                        Text("Steady").tag("steady")
                        Text("Stretch").tag("stretch")
                    }
                    .pickerStyle(.segmented)
                }

                if !vm.state.milestones.isEmpty {
                    Section("Milestone") {
                        Picker("Milestone", selection: $selectedMilestoneId) {
                            Text("None").tag("")
                            ForEach(vm.state.milestones) { ms in
                                Text(ms.title).tag(ms.id)
                            }
                        }
                    }
                }

                if isEditing {
                    Section("Status") {
                        Picker("Status", selection: $status) {
                            Text("Pending").tag("pending")
                            Text("Partial").tag("partial")
                            Text("Completed").tag("completed")
                        }
                        .pickerStyle(.segmented)
                    }

                    Section {
                        Button(role: .destructive) {
                            showDeleteConfirmation = true
                        } label: {
                            Label("Delete Quest", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Quest" : "Add Quest")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView().controlSize(.small)
                    } else {
                        Button(isEditing ? "Save" : "Add") {
                            save()
                        }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                    }
                }
            }
            .confirmationDialog(
                "Delete this quest?",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Quest", role: .destructive) {
                    if let quest = existingQuest {
                        Task {
                            await vm.deleteQuest(quest)
                            dismiss()
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes the quest from your plan.")
            }
            .onAppear {
                if let q = existingQuest {
                    title = q.title
                    descriptionText = q.description
                    difficulty = q.difficulty.isEmpty ? "steady" : q.difficulty.lowercased()
                    status = q.status.isEmpty ? "pending" : q.status.lowercased()
                    selectedMilestoneId = q.milestoneId ?? ""
                }
            }
        }
        .tint(PfadTheme.gold)
    }

    private func save() {
        isSaving = true
        let milestoneId = selectedMilestoneId.isEmpty ? nil : selectedMilestoneId
        Task {
            let success: Bool
            if let existing = existingQuest {
                success = await vm.updateQuest(
                    id: existing.id,
                    title: title,
                    description: descriptionText,
                    difficulty: difficulty,
                    status: status,
                    milestoneId: milestoneId
                )
            } else {
                success = await vm.addQuest(
                    title: title,
                    description: descriptionText,
                    difficulty: difficulty,
                    milestoneId: milestoneId
                )
            }
            isSaving = false
            if success {
                dismiss()
            }
        }
    }
}
