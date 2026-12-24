import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var loginItem: LoginItem
    let showPreview: () -> Void

    var body: some View {
        TabView {
            GeneralSettingsView(settings: settings, loginItem: loginItem)
                .tabItem { Text("General") }
            AppearanceSettingsView(settings: settings, showPreview: showPreview)
                .tabItem { Text("Appearance") }
            SentencesSettingsView(settings: settings)
                .tabItem { Text("Sentences") }
        }
        .padding()
        .frame(width: 480, height: 500)
    }
}

private struct GeneralSettingsView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var loginItem: LoginItem

    var body: some View {
        Form {
            Section {
                LabeledSlider(
                    title: "Show a prompt every",
                    value: $settings.frequency,
                    range: SettingsStore.frequencyRange,
                    unit: "minute"
                )
            }

            Section {
                Toggle("Quiet hours", isOn: $settings.quietHoursEnabled)
                if settings.quietHoursEnabled {
                    DatePicker("From", selection: time($settings.quietHours.start), displayedComponents: .hourAndMinute)
                    DatePicker("To", selection: time($settings.quietHours.end), displayedComponents: .hourAndMinute)
                }
                Toggle(isOn: $settings.skipWhenAway) {
                    Text("Skip prompts while I'm away")
                    Text("When the screen is locked or asleep, or after 5 minutes without input.")
                }
                Toggle(isOn: $settings.hideWhenPresenting) {
                    Text("Hide prompts while presenting")
                    Text("Skips them when displays are mirrored, and asks screen sharing apps to leave them out. Not every app does.")
                }
            }

            Section {
                Toggle("Launch at login", isOn: Binding(get: { loginItem.isOn }, set: { loginItem.set($0) }))
                if loginItem.status == .requiresApproval {
                    HStack {
                        Text("Allow Behave in System Settings to finish turning this on.")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Open System Settings") { loginItem.openSystemSettings() }
                    }
                }
                if let message = loginItem.errorMessage {
                    Text("Couldn't change this setting: \(message)")
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
    }

    /// Lets a date picker edit a number of minutes since midnight.
    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    bySettingHour: minutes.wrappedValue / 60,
                    minute: minutes.wrappedValue % 60,
                    second: 0,
                    of: Date()
                ) ?? Date()
            },
            set: { minutes.wrappedValue = QuietHours.minuteOfDay($0) }
        )
    }
}

private struct AppearanceSettingsView: View {
    @ObservedObject var settings: SettingsStore
    let showPreview: () -> Void

    var body: some View {
        Form {
            Section {
                Picker("Position", selection: $settings.position) {
                    ForEach(PromptPosition.allCases) { Text($0.name).tag($0) }
                }
                Picker("Color", selection: $settings.color) {
                    ForEach(PromptColor.allCases) { Text($0.name).tag($0) }
                }
                LabeledSlider(
                    title: "Keep on screen for",
                    value: $settings.duration,
                    range: SettingsStore.durationRange,
                    unit: "second"
                )
            }

            Section("Preview") {
                SentenceView(sentence: "Check your posture", color: settings.color)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                Button("Show on Screen", action: showPreview)
            }
        }
        .formStyle(.grouped)
    }
}

private struct LabeledSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let unit: String

    private var valueText: String {
        "\(Int(value)) \(unit)\(Int(value) == 1 ? "" : "s")"
    }

    var body: some View {
        VStack(alignment: .leading) {
            LabeledContent(title, value: valueText)
            // Rounded here because a stepped slider draws a tick mark for every step.
            Slider(value: Binding(get: { value }, set: { value = $0.rounded() }), in: range) { Text(title) }
                .labelsHidden()
                .accessibilityValue(valueText)
        }
    }
}

private struct SentencesSettingsView: View {
    @ObservedObject var settings: SettingsStore

    @FocusState private var focusedSentence: UUID?
    @State private var isImporting = false
    @State private var imported: [String] = []
    @State private var isChoosingImportMode = false
    @State private var importError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollViewReader { scroll in
                List {
                    ForEach($settings.sentences) { $sentence in
                        HStack {
                            TextField("Sentence", text: $sentence.text, prompt: Text("New sentence"))
                                .labelsHidden()
                                .textFieldStyle(.plain)
                                .focused($focusedSentence, equals: sentence.id)
                            Button {
                                delete(sentence.id)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                            .help("Delete this sentence")
                            .accessibilityLabel("Delete \(sentence.text)")
                        }
                    }
                }
                .onChange(of: focusedSentence) { _, id in
                    if let id { scroll.scrollTo(id) }
                }
            }
            .overlay {
                if settings.sentences.isEmpty {
                    Text("No sentences yet. Behave will show “\(SentencePicker.fallback)”.")
                        .foregroundStyle(.secondary)
                }
            }

            HStack {
                Button("Add Sentence", action: add)
                Button("Import from File…") { isImporting = true }
                Spacer()
                Button("Restore Defaults") { replaceAll(with: SettingsStore.defaultSentences) }
                    .disabled(settings.activeSentences == SettingsStore.defaultSentences)
            }
        }
        .padding()
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.plainText], onCompletion: load)
        .confirmationDialog(
            "Import \(imported.count) \(imported.count == 1 ? "sentence" : "sentences")?",
            isPresented: $isChoosingImportMode
        ) {
            Button("Add to List") { settings.sentences += imported.map { Sentence(text: $0) } }
            Button("Replace List", role: .destructive) { replaceAll(with: imported) }
            Button("Cancel", role: .cancel) {}
        }
        .alert(
            "Couldn't Import Sentences",
            isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } })
        ) {
            Button("OK") {}
        } message: {
            Text(importError ?? "")
        }
    }

    private func add() {
        // Reuse a blank row instead of stacking them up.
        if let blank = settings.sentences.first(where: { SentenceParser.clean([$0.text]).isEmpty }) {
            focusedSentence = blank.id
            return
        }
        let sentence = Sentence(text: "")
        settings.sentences.append(sentence)
        // The new row has to exist before it can take focus.
        DispatchQueue.main.async { focusedSentence = sentence.id }
    }

    private func delete(_ id: UUID) {
        if focusedSentence == id { focusedSentence = nil }
        settings.sentences.removeAll { $0.id == id }
    }

    private func replaceAll(with sentences: [String]) {
        focusedSentence = nil
        settings.sentences = sentences.map { Sentence(text: $0) }
    }

    private func load(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
            imported = try SentenceParser.parse(Data(contentsOf: url))
            isChoosingImportMode = true
        } catch {
            importError = error.localizedDescription
        }
    }
}
