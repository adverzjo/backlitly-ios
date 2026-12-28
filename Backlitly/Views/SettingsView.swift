import SwiftUI

struct SettingsView: View {
    @Environment(AppStore.self) private var store
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 450
    @State private var denied = false

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: .now) ?? .now
        } set: { new in
            let c = Calendar.current.dateComponents([.hour, .minute], from: new)
            reminderMinutes = (c.hour ?? 7) * 60 + (c.minute ?? 30)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Temi") { TopicPicker() }
                Section {
                    Toggle("Promemoria del mattino", isOn: $reminderOn)
                    if reminderOn { DatePicker("Orario", selection: time, displayedComponents: .hourAndMinute) }
                } footer: {
                    if denied { Text("Attiva le notifiche per Backlitly nelle Impostazioni dell'iPhone.") }
                }
                if !store.localSources.isEmpty {
                    Section("Fonti locali") {
                        ForEach(store.localSources) { LabeledContent($0.name, value: $0.kind.label) }
                    }
                }
                Section("Fonti") {
                    ForEach(Catalog.sources) { source in
                        LabeledContent(source.name, value: source.kind.label)
                    }
                }
                if let date = store.lastUpdate {
                    Section { LabeledContent("Ultimo aggiornamento", value: date.formatted(date: .abbreviated, time: .shortened)) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle("Impostazioni")
            .onChange(of: reminderOn) { updateReminder() }
            .onChange(of: reminderMinutes) { updateReminder() }
        }
    }

    private func updateReminder() {
        guard reminderOn else { Reminder.disable(); return }
        Task {
            let ok = await Reminder.enable(at: time.wrappedValue)
            denied = !ok
            if !ok { reminderOn = false }
        }
    }
}
