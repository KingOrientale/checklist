import SwiftUI
import SwiftData

/// Elenco delle categorie: aggiungi, modifica, riordina, elimina.
struct CategoriesView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Category.order) private var categories: [Category]

    @State private var editing: Category?
    @State private var showingNew = false
    @State private var toDelete: Category?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(categories) { category in
                        Button {
                            editing = category
                        } label: {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(category.color)
                                    .frame(width: 10, height: 10)
                                Text(category.name)
                                    .foregroundStyle(Color.primary)
                                Spacer()
                                Text("\(category.openCount)")
                                    .foregroundStyle(.secondary)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                toDelete = category
                            } label: {
                                Label("Elimina", systemImage: "trash")
                            }
                        }
                    }
                    .onMove(perform: move)

                    Button {
                        showingNew = true
                    } label: {
                        Label("Nuova categoria", systemImage: "plus")
                    }
                } footer: {
                    Text("Tocca una categoria per cambiarne nome o colore. Con \"Modifica\" puoi cambiarne l'ordine.")
                }
            }
            .navigationTitle("Categorie")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fine") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .sheet(item: $editing) { category in
                CategoryEditView(category: category, nextOrder: nextOrder)
            }
            .sheet(isPresented: $showingNew) {
                CategoryEditView(category: nil, nextOrder: nextOrder)
            }
            .confirmationDialog(
                "Eliminare la categoria \"\(toDelete?.name ?? "")\"?",
                isPresented: Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }),
                titleVisibility: .visible
            ) {
                Button("Elimina categoria", role: .destructive) {
                    if let c = toDelete { context.delete(c) }
                    toDelete = nil
                }
            } message: {
                Text("Le cose da fare di questa categoria non vengono cancellate: restano senza categoria.")
            }
        }
    }

    private var nextOrder: Int { (categories.map(\.order).max() ?? -1) + 1 }

    private func move(from source: IndexSet, to destination: Int) {
        var reordered = categories
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, category) in reordered.enumerated() {
            category.order = index
        }
    }
}

/// Nome e colore di una categoria.
struct CategoryEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    let category: Category?
    let nextOrder: Int

    @State private var name: String
    @State private var colorName: String
    @FocusState private var nameFocused: Bool

    private let grid = [GridItem(.adaptive(minimum: 44), spacing: 14)]

    init(category: Category?, nextOrder: Int) {
        self.category = category
        self.nextOrder = nextOrder
        _name = State(initialValue: category?.name ?? "")
        _colorName = State(initialValue: category?.colorName ?? CategoryColor.blue.rawValue)
    }

    private var color: Color { CategoryColor(rawValue: colorName)?.color ?? .blue }
    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        Text(trimmedName.isEmpty ? "Anteprima" : trimmedName)
                            .font(.headline)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .foregroundStyle(Color(.systemBackground))
                            .background(color, in: Capsule())
                        Spacer()
                    }
                    .padding(.vertical, 6)
                    TextField("Nome della categoria", text: $name)
                        .focused($nameFocused)
                        .submitLabel(.done)
                }

                Section("Colore") {
                    LazyVGrid(columns: grid, spacing: 14) {
                        ForEach(CategoryColor.allCases) { c in
                            Circle()
                                .fill(c.color)
                                .frame(width: 38, height: 38)
                                .overlay {
                                    if c.rawValue == colorName {
                                        Image(systemName: "checkmark")
                                            .font(.headline.weight(.bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .onTapGesture { colorName = c.rawValue }
                                .accessibilityAddTraits(c.rawValue == colorName ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
            .navigationTitle(category == nil ? "Nuova categoria" : "Modifica categoria")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fine") { save() }
                        .fontWeight(.semibold)
                        .disabled(trimmedName.isEmpty)
                }
            }
            .onAppear {
                if category == nil { nameFocused = true }
            }
        }
    }

    private func save() {
        if let category {
            category.name = trimmedName
            category.colorName = colorName
        } else {
            context.insert(Category(name: trimmedName, colorName: colorName, order: nextOrder))
        }
        dismiss()
    }
}
