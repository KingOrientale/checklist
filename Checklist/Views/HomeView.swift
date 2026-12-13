import SwiftUI
import SwiftData

/// Serve a `.sheet(item:)` per aprire l'editor su una cosa nuova o esistente.
struct EditorTarget: Identifiable {
    let id = UUID()
    let task: TaskItem?
    var category: Category? = nil
}

/// Le due sezioni in alto nella schermata principale.
enum ViewMode: String, CaseIterable, Identifiable {
    case all, byCategory

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "Tutte"
        case .byCategory: return "Per categoria"
        }
    }
}

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Category.order) private var categories: [Category]
    @Query(sort: \TaskItem.createdAt) private var items: [TaskItem]
    @AppStorage("didSeedCategories") private var didSeed = false
    @AppStorage("appearance") private var appearance: Appearance = .system
    @AppStorage("viewMode") private var mode: ViewMode = .all

    @State private var editor: EditorTarget?
    @State private var showingCategories = false
    @State private var showCompleted = false

    private var open: [TaskItem] { items.filter { !$0.isDone }.sorted(by: TaskItem.order) }
    private var done: [TaskItem] {
        items.filter(\.isDone).sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }
    private var uncategorized: [TaskItem] { open.filter { $0.category == nil } }

    private func openTasks(in category: Category) -> [TaskItem] {
        open.filter { $0.category?.persistentModelID == category.persistentModelID }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("Vista", selection: $mode.animation(.snappy)) {
                    ForEach(ViewMode.allCases) { m in
                        Text(m.label).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 12, trailing: 20))
                .listRowSeparator(.hidden)

                switch mode {
                case .all:
                    rows(open, showCategory: true)
                case .byCategory:
                    ForEach(categories) { category in
                        Section {
                            rows(openTasks(in: category), showCategory: false)
                        } header: {
                            categoryHeader(name: category.name, color: category.color,
                                           count: openTasks(in: category).count, category: category)
                        }
                    }
                    if !uncategorized.isEmpty {
                        Section {
                            rows(uncategorized, showCategory: false)
                        } header: {
                            categoryHeader(name: "Senza categoria", color: .gray,
                                           count: uncategorized.count, category: nil)
                        }
                    }
                }

                if !done.isEmpty {
                    Section {
                    Button {
                        withAnimation { showCompleted.toggle() }
                    } label: {
                        HStack(spacing: 6) {
                            Text(showCompleted ? "Nascondi completate" : "Completate · \(done.count)")
                            Image(systemName: "chevron.down")
                                .rotationEffect(.degrees(showCompleted ? 180 : 0))
                        }
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .listRowSeparator(.hidden)
                    .padding(.top, 12)

                    if showCompleted {
                        rows(done, showCategory: true)
                    }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .animation(.default, value: items.map(\.isDone))
            .overlay {
                if mode == .byCategory && !categories.isEmpty {
                    EmptyView()
                } else if open.isEmpty && done.isEmpty {
                    emptyState(title: "Niente da fare", subtitle: "Tocca + per scrivere la prima cosa.")
                } else if open.isEmpty && !showCompleted {
                    emptyState(title: "Tutto fatto", subtitle: nil)
                }
            }
            .safeAreaInset(edge: .bottom) {
                addButton
            }
            .navigationTitle("Checklist")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    menu
                }
            }
            .sheet(item: $editor) { target in
                TaskEditView(task: target.task, defaultCategory: target.category)
                    .presentationDetents([.medium, .large])
                    .presentationCornerRadius(24)
            }
            .sheet(isPresented: $showingCategories) {
                CategoriesView()
            }
            .onAppear(perform: seedIfNeeded)
        }
    }

    // MARK: - Menu ⋯

    private var menu: some View {
        Menu {
            Button {
                showingCategories = true
            } label: {
                Label("Categorie", systemImage: "circle.grid.2x2")
            }

            Menu {
                Picker("Tema", selection: $appearance) {
                    ForEach(Appearance.allCases) { a in
                        Label(a.label, systemImage: a.icon).tag(a)
                    }
                }
            } label: {
                Label("Tema: \(appearance.label)", systemImage: appearance.icon)
            }

            if !done.isEmpty {
                Divider()
                Button(role: .destructive) {
                    clearCompleted()
                } label: {
                    Label("Elimina completate", systemImage: "trash")
                }
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.body.weight(.semibold))
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
    }

    // MARK: - Titolo di una categoria (vista "Per categoria")

    private func categoryHeader(name: String, color: Color, count: Int, category: Category?) -> some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.primary)
            Text("\(count)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Button {
                editor = EditorTarget(task: nil, category: category)
            } label: {
                Image(systemName: "plus")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Aggiungi in \(name)")
        }
        .textCase(nil)
        .padding(.top, 8)
    }

    // MARK: - Pulsante +

    private var addButton: some View {
        Button {
            editor = EditorTarget(task: nil)
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 24, weight: .regular))
                .foregroundStyle(Color(.systemBackground))
                .frame(width: 58, height: 58)
                .background(Color.primary, in: Circle())
                .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
        }
        .accessibilityLabel("Aggiungi")
        .padding(.bottom, 6)
    }

    // MARK: - Stato vuoto

    private func emptyState(title: String, subtitle: String?) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.title3.weight(.medium))
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.bottom, 80)
        .allowsHitTesting(false)
    }

    // MARK: - Righe

    private func rows(_ tasks: [TaskItem], showCategory: Bool) -> some View {
        ForEach(tasks) { task in
            TaskRow(task: task, showCategory: showCategory) {
                editor = EditorTarget(task: task)
            }
            .listRowInsets(EdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20))
            .listRowSeparatorTint(Color.primary.opacity(0.08))
            .swipeActions(edge: .trailing) {
                Button(role: .destructive) {
                    delete(task)
                } label: {
                    Label("Elimina", systemImage: "trash")
                }
            }
            .swipeActions(edge: .leading) {
                Button {
                    withAnimation { task.setDone(!task.isDone) }
                } label: {
                    Label(task.isDone ? "Da fare" : "Fatto",
                          systemImage: task.isDone ? "arrow.uturn.backward" : "checkmark")
                }
                .tint(.green)
            }
        }
    }

    private func delete(_ task: TaskItem) {
        NotificationManager.cancel(for: task)
        context.delete(task)
    }

    private func clearCompleted() {
        withAnimation {
            for task in done { delete(task) }
        }
    }

    private func seedIfNeeded() {
        guard !didSeed else { return }
        didSeed = true
        guard categories.isEmpty else { return }
        context.insert(Category(name: "Personale", colorName: CategoryColor.blue.rawValue, order: 0))
        context.insert(Category(name: "Lavoro", colorName: CategoryColor.orange.rawValue, order: 1))
        context.insert(Category(name: "Spesa", colorName: CategoryColor.green.rawValue, order: 2))
    }
}

// MARK: - Pillola di categoria (minimal: pallino colorato + nome)

struct Chip: View {
    let title: String
    let color: Color?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let color {
                    Circle().fill(color).frame(width: 7, height: 7)
                }
                Text(title)
                    .font(.subheadline.weight(isSelected ? .semibold : .regular))
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? Color(.systemBackground) : Color.primary)
            .background {
                Capsule()
                    .fill(isSelected ? Color.primary : Color.clear)
                    .overlay {
                        Capsule().strokeBorder(Color.primary.opacity(isSelected ? 0 : 0.12), lineWidth: 1)
                    }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Riga di una cosa da fare

struct TaskRow: View {
    let task: TaskItem
    let showCategory: Bool
    let onTap: () -> Void

    private var accent: Color { task.category?.color ?? .gray }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Button {
                withAnimation(.snappy) { task.setDone(!task.isDone) }
            } label: {
                ZStack {
                    Circle()
                        .strokeBorder(task.isDone ? Color.clear : accent, lineWidth: 1.5)
                    if task.isDone {
                        Circle().fill(accent.opacity(0.9))
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: task.isDone) { _, new in new }

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if task.priority != .none && !task.isDone {
                        Text(task.priority.marks)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.red)
                    }
                    Text(task.title)
                        .strikethrough(task.isDone, color: .secondary)
                        .foregroundStyle(task.isDone ? Color.secondary : Color.primary)
                }
                if !task.notes.isEmpty {
                    Text(task.notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                if task.reminderText != nil || (showCategory && task.category != nil) {
                    HStack(spacing: 10) {
                        if showCategory, let category = task.category {
                            HStack(spacing: 5) {
                                Circle().fill(category.color).frame(width: 6, height: 6)
                                Text(category.name)
                            }
                            .foregroundStyle(.secondary)
                        }
                        if let reminder = task.reminderText {
                            HStack(spacing: 4) {
                                Image(systemName: "bell")
                                Text(reminder)
                            }
                            .foregroundStyle(task.isReminderPast ? Color.red : Color.secondary)
                        }
                    }
                    .font(.caption)
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}
