import SwiftUI
import SwiftData

struct TaskEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Category.order) private var categories: [Category]

    let task: TaskItem?

    @State private var title: String
    @State private var notes: String
    @State private var category: Category?
    @State private var priority: Priority
    @State private var hasReminder: Bool
    @State private var reminderDate: Date
    @State private var confirmDelete = false
    @FocusState private var titleFocused: Bool

    init(task: TaskItem?, defaultCategory: Category?) {
        self.task = task
        _title = State(initialValue: task?.title ?? "")
        _notes = State(initialValue: task?.notes ?? "")
        _category = State(initialValue: task == nil ? defaultCategory : task?.category)
        _priority = State(initialValue: task?.priority ?? .none)
        _hasReminder = State(initialValue: task?.reminderDate != nil)
        _reminderDate = State(initialValue: task?.reminderDate ?? Self.nextHour())
    }

    private static func nextHour() -> Date {
        let cal = Calendar.current
        let now = Date()
        let start = cal.dateInterval(of: .hour, for: now)?.start ?? now
        return cal.date(byAdding: .hour, value: 1, to: start) ?? now
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Cosa devi fare?", text: $title, axis: .vertical)
                        .focused($titleFocused)
                        .font(.body.weight(.medium))
                    TextField("Note", text: $notes, axis: .vertical)
                        .lineLimit(1...6)
                }

                Section("Categoria") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Chip(title: "Nessuna", color: nil, isSelected: category == nil) {
                                category = nil
                            }
                            ForEach(categories) { c in
                                Chip(
                                    title: c.name,
                                    color: c.color,
                                    isSelected: category?.persistentModelID == c.persistentModelID
                                ) {
                                    category = c
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section {
                    Toggle(isOn: $hasReminder.animation()) {
                        Label("Promemoria", systemImage: "bell")
                    }
                    .onChange(of: hasReminder) { _, on in
                        if on { NotificationManager.requestAuthorization() }
                    }
                    if hasReminder {
                        DatePicker("Quando", selection: $reminderDate, in: Date()...)
                    }
                }

                Section("Priorità") {
                    Picker("Priorità", selection: $priority) {
                        ForEach(Priority.allCases) { p in
                            Text(p.label).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }

                if task != nil {
                    Section {
                        Button("Elimina", role: .destructive) {
                            confirmDelete = true
                        }
                    }
                }
            }
            .navigationTitle(task == nil ? "Nuova" : "Modifica")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(task == nil ? "Aggiungi" : "Fine") { save() }
                        .fontWeight(.semibold)
                        .disabled(trimmedTitle.isEmpty)
                }
            }
            .confirmationDialog("Eliminare questa cosa da fare?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Elimina", role: .destructive) { deleteTask() }
            }
            .onAppear {
                if task == nil { titleFocused = true }
            }
        }
    }

    private func save() {
        guard !trimmedTitle.isEmpty else { return }
        let target: TaskItem
        if let task {
            target = task
        } else {
            target = TaskItem(title: trimmedTitle)
            context.insert(target)
        }
        target.title = trimmedTitle
        target.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        target.category = category
        target.priority = priority
        target.reminderDate = hasReminder ? reminderDate : nil
        NotificationManager.schedule(for: target)
        dismiss()
    }

    private func deleteTask() {
        guard let task else { return }
        NotificationManager.cancel(for: task)
        context.delete(task)
        dismiss()
    }
}
