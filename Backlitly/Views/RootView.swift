import SwiftUI
import Translation

struct RootView: View {
    @Environment(AppStore.self) private var store
    @State private var tab = UserDefaults.standard.string(forKey: "scheda") ?? "notizie"
    @State private var translation: TranslationSession.Configuration?

    var body: some View {
        if store.hasOnboarded {
            TabView(selection: $tab) {
                Tab("Notizie", systemImage: "newspaper", value: "notizie") { NewsView() }
                Tab("Città", systemImage: "mappin.and.ellipse", value: "citta") { CityView() }
                Tab("Impostazioni", systemImage: "gearshape", value: "impostazioni") { SettingsView() }
            }
            .task { await store.refreshNews() }
            .onChange(of: store.translationRequest) { requestTranslation() }
            .translationTask(translation) { session in
                await store.translateTitles(with: session)
            }
        } else {
            OnboardingView()
        }
    }

    /// La prima volta iOS chiede di scaricare le lingue, poi traduce senza rete.
    private func requestTranslation() {
        guard !store.untranslated.isEmpty else { return }
        if translation == nil {
            translation = .init(source: Locale.Language(identifier: "en"), target: Locale.Language(identifier: "it"))
        } else {
            translation?.invalidate()
        }
    }
}

struct TopicPicker: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        ForEach(Topic.choices) { topic in
            let on = store.topics.contains(topic)
            Button {
                if on { store.topics.remove(topic) } else { store.topics.insert(topic) }
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: topic.icon)
                        .font(.title3)
                        .foregroundStyle(topic.color)
                        .frame(width: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(topic.title).font(.headline).foregroundStyle(Color.primary)
                        Text(topic.subtitle).font(.subheadline).foregroundStyle(Color.secondary)
                    }
                    Spacer()
                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(on ? Color.accentColor : Color.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(on ? .isSelected : [])
        }
    }
}

struct OnboardingView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Le notizie in controluce")
                            .font(.largeTitle.bold())
                        Text("Sempre con la fonte in vista. Scegli i temi che vuoi seguire: potrai cambiarli quando vuoi.")
                            .foregroundStyle(.secondary)
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                Section { TopicPicker() }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .safeAreaInset(edge: .bottom) {
                Button {
                    store.hasOnboarded = true
                } label: {
                    Text("Inizia").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.topics.isEmpty)
                .padding()
            }
        }
    }
}
