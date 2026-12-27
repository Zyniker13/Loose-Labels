import LabelsCore
import SwiftUI

struct HomeView: View {
    @Binding var path: [Route]
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    /// Read once per visit, so the day does not change under the player's finger.
    @State private var today = 1
    @State private var entersCode = false
    @State private var code = ""
    @State private var problem: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 4) {
                    Text("Loose Labels")
                        .font(.system(.largeTitle, design: .serif, weight: .bold))
                        .multilineTextAlignment(.center)
                    Text(store.streak > 1 ? "No. \(today) · \(store.streak) days in a row" : "No. \(today)")
                        .foregroundStyle(Look.faintInk)
                }
                .foregroundStyle(Look.ink)
                .padding(.top, 12)

                half(
                    "Read", "Match nine labels to nine cans.", route: .read(.day(today)), result: readResult,
                    id: "read")
                half(
                    "Write", "Send the shortest telegram that settles a shelf.", route: .write(.day(today)),
                    result: writeResult, id: "write")

                if store.record(today).isComplete {
                    ShareLink("Share your day", item: store.record(today).summary(day: today))
                        .buttonStyle(WideButtonStyle())
                }

                VStack(spacing: 10) {
                    Button("Write to a friend") { path.append(.write(.extra(store.shelfToWrite()))) }
                    Button("Open a friend’s telegram") {
                        code = ""
                        entersCode = true
                    }
                    .accessibilityIdentifier("open-telegram")
                    Button("Practice reading") { path.append(.read(.extra(store.shelfToRead()))) }
                        .accessibilityIdentifier("practice")
                    if today > 1 {
                        Button("Earlier days") { path.append(.archive) }
                            .accessibilityIdentifier("earlier-days")
                    }
                    Button("How to play") { path.append(.lesson) }
                }
                .buttonStyle(WideButtonStyle(isProminent: false))
            }
            .frame(maxWidth: 520)
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity)
        }
        .background(Look.wall)
        .toolbar {
            Button("Settings", systemImage: "gearshape") { path.append(.settings) }
        }
        .onAppear {
            today = store.today
            openIncoming()
        }
        .onChange(of: scenePhase) { if scenePhase == .active { today = store.today } }
        .onChange(of: store.incomingCode) { openIncoming() }
        // A Mac window can stay open and active past midnight.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            today = store.today
        }
        .alert("Open a telegram", isPresented: $entersCode) {
            TextField("XXXX-XXXX-XXXX", text: $code)
                .autocorrectionDisabled()
            Button("Open") { open(code) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Type the code, or paste your friend’s whole message.")
        }
        .alert(
            "That telegram did not open",
            isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })
        ) {
            Button("OK") {}
        } message: {
            Text(problem ?? "")
        }
    }

    private func half(_ title: String, _ line: String, route: Route, result: String?, id: String) -> some View {
        Button {
            path.append(route)
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(.title2, design: .serif, weight: .bold))
                    Text(result ?? line)
                        .foregroundStyle(Look.faintInk)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: result == nil ? "chevron.right" : "checkmark.seal.fill").imageScale(.large)
            }
            .foregroundStyle(Look.ink)
            .padding(18)
            .background(Look.paper, in: .rect(cornerRadius: 6))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private var readResult: String? {
        let record = store.record(today)
        guard let checks = record.checks, let hints = record.hints else { return nil }
        let tries = checks == 1 ? "Labeled at the first check" : "Labeled in \(checks) checks"
        return hints == 0 ? tries : "\(tries), \(hints) \(hints == 1 ? "hint" : "hints")"
    }

    private var writeResult: String? {
        let record = store.record(today)
        guard let words = record.words, let par = record.par else { return nil }
        return words == par ? "\(words) words, the fewest possible" : "\(words) words, fewest \(par)"
    }

    private func openIncoming() {
        guard let incoming = store.incomingCode else { return }
        store.incomingCode = nil
        Task {
            // A bad code brings up an alert, which must not get in the way of Apple's age sheet.
            await LaunchAgeCheck.shared.waitUntilFinished()
            open(incoming)
        }
    }

    private func open(_ text: String) {
        do {
            path.append(.read(.telegram(try TelegramCode(message: text))))
        } catch .otherEdition {
            problem = "It comes from another version of Loose Labels. You both need the latest one."
        } catch {
            problem = "Check the code. It has twelve letters and digits."
        }
    }
}

/// Every day before today.
struct ArchiveView: View {
    @Binding var path: [Route]
    @Environment(Store.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        List((1..<max(2, store.today)).reversed(), id: \.self) { day in
            let record = store.record(day)
            // Beside each other, very large buttons would cut their words short.
            let buttons = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
            VStack(alignment: .leading, spacing: 8) {
                Text("No. \(day)").font(.system(.headline, design: .serif))
                buttons {
                    half("Read", of: day, isDone: record.checks != nil) { path.append(.read(.day(day))) }
                    half("Write", of: day, isDone: record.words != nil) { path.append(.write(.day(day))) }
                }
            }
            .padding(.vertical, 4)
            .listRowBackground(Look.paper)
        }
        .scrollContentBackground(.hidden)
        .background(Look.wall)
        .navigationTitle("Earlier Days")
    }

    private func half(_ name: String, of day: Int, isDone: Bool, open: @escaping () -> Void) -> some View {
        Button(action: open) {
            HStack(spacing: 6) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                Text(name)
            }
        }
        .buttonStyle(WideButtonStyle(isProminent: false, isOnPaper: true))
        .accessibilityLabel("\(name) No. \(day)\(isDone ? ", done" : "")")
    }
}

struct SettingsView: View {
    @Environment(Store.self) private var store

    var body: some View {
        @Bindable var store = store
        Form {
            Section {
                Toggle("Show color numbers", isOn: $store.showsNumbers)
                    .accessibilityIdentifier("numbers")
            } footer: {
                Text(
                    "Prints each can’s lightness (L) and boldness (B), from 0 to 100. Every slip about color can be read from these numbers, so no one needs to tell the paints apart by eye. A slip compares two cans only when they clearly differ."
                )
                // The system's own gray for footers is too light for small text.
                .foregroundStyle(Look.faintInk)
            }
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("About the colors").font(.headline)
                    Text(
                        "The names and paints come from Robert Ridgway’s Color Standards and Color Nomenclature (Washington, 1912), measured from its printed plates."
                    )
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .background(Look.wall)
        .navigationTitle("Settings")
    }
}
