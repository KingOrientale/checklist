import Foundation
import SwiftData
import SwiftUI

// MARK: - Priorità

enum Priority: Int, CaseIterable, Identifiable {
    case none = 0, low = 1, medium = 2, high = 3

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .none: return "Nessuna"
        case .low: return "!"
        case .medium: return "!!"
        case .high: return "!!!"
        }
    }

    /// "!", "!!", "!!!" come nell'app Promemoria
    var marks: String { String(repeating: "!", count: rawValue) }
}

// MARK: - Tema

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "Automatico"
        case .light: return "Chiaro"
        case .dark: return "Scuro"
        }
    }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon"
        }
    }

    /// nil = segue l'impostazione dell'iPhone
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Colori delle categorie

enum CategoryColor: String, CaseIterable, Identifiable {
    case blue, red, orange, yellow, green, teal, indigo, purple, pink, brown, gray

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .blue: return .blue
        case .red: return .red
        case .orange: return .orange
        case .yellow: return .yellow
        case .green: return .green
        case .teal: return .teal
        case .indigo: return .indigo
        case .purple: return .purple
        case .pink: return .pink
        case .brown: return .brown
        case .gray: return .gray
        }
    }
}

// MARK: - Categoria

@Model
final class Category {
    var name: String
    var colorName: String
    var order: Int
    var createdAt: Date

    /// Se elimini una categoria, le sue cose da fare restano (senza categoria).
    @Relationship(deleteRule: .nullify, inverse: \TaskItem.category)
    var items: [TaskItem] = []

    init(name: String, colorName: String = CategoryColor.blue.rawValue, order: Int = 0) {
        self.name = name
        self.colorName = colorName
        self.order = order
        self.createdAt = Date()
    }

    var color: Color { CategoryColor(rawValue: colorName)?.color ?? .blue }

    var openCount: Int { items.filter { !$0.isDone }.count }
}

// MARK: - Cosa da fare

@Model
final class TaskItem {
    var title: String
    var notes: String
    var isDone: Bool
    var priorityRaw: Int
    var createdAt: Date
    var completedAt: Date?
    var category: Category?
    /// Promemoria facoltativo: se impostato, arriva una notifica a quella data e ora.
    var reminderDate: Date?
    var uuid: UUID = UUID()

    init(title: String) {
        self.title = title
        self.notes = ""
        self.isDone = false
        self.priorityRaw = 0
        self.createdAt = Date()
        self.completedAt = nil
        self.category = nil
        self.reminderDate = nil
        self.uuid = UUID()
    }

    var priority: Priority {
        get { Priority(rawValue: priorityRaw) ?? .none }
        set { priorityRaw = newValue.rawValue }
    }

    var notificationID: String { uuid.uuidString }

    var isReminderPast: Bool {
        guard let date = reminderDate else { return false }
        return !isDone && date < Date()
    }

    var reminderText: String? {
        guard let date = reminderDate else { return nil }
        let cal = Calendar.current
        let time = date.formatted(date: .omitted, time: .shortened)
        if cal.isDateInToday(date) { return "Oggi, \(time)" }
        if cal.isDateInTomorrow(date) { return "Domani, \(time)" }
        if cal.isDateInYesterday(date) { return "Ieri, \(time)" }
        if cal.isDate(date, equalTo: Date(), toGranularity: .year) {
            return date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) + ", \(time)"
        }
        return date.formatted(.dateTime.day().month(.abbreviated).year()) + ", \(time)"
    }

    func setDone(_ done: Bool) {
        isDone = done
        completedAt = done ? Date() : nil
        NotificationManager.schedule(for: self)
    }

    /// Ordine: prima le più importanti, poi le più vecchie.
    static func order(_ a: TaskItem, _ b: TaskItem) -> Bool {
        if a.priorityRaw != b.priorityRaw { return a.priorityRaw > b.priorityRaw }
        return a.createdAt < b.createdAt
    }
}
