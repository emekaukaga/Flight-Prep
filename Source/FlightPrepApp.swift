import SwiftUI
import AppKit
import UniformTypeIdentifiers

@main
struct FlightPrepApp: App {
    var body: some Scene {
        WindowGroup("Flight Prep") { FlightPrepView() }
            .defaultSize(width: 780, height: 630)
            .windowResizability(.contentMinSize)
    }
}

struct FlightPrepView: View {
    @State private var departure = Date()
    @State private var zoneID = TimeZone.current.identifier
    @State private var choosingZone = false
    @State private var search = ""
    @AppStorage("taxiMinutes") private var taxi = "15"
    @AppStorage("boardingMinutes") private var boarding = "30"
    @AppStorage("securityMinutes") private var security = "30"
    @AppStorage("uberMinutes") private var uber = "30"
    @AppStorage("includeTaxi") private var includeTaxi = false
    @AppStorage("openAfterSave") private var openAfterSave = false
    @State private var lastSaved: URL?
    @State private var error: String?

    private var zone: TimeZone { TimeZone(identifier: zoneID) ?? .current }
    private var values: [Int]? {
        let parsed = [taxi, boarding, security, uber].compactMap { Int($0) }
        guard parsed.count == 4, parsed.allSatisfy({ (0...1440).contains($0) }), parsed[1] > 0 else { return nil }
        return parsed
    }
    private var preciseDeparture: Date {
        Date(timeIntervalSince1970: floor(departure.timeIntervalSince1970 / 60) * 60)
    }
    private var stages: [FlightStage] {
        guard let v = values else { return [] }
        return FlightCalendar.stages(departure: preciseDeparture, taxi: v[0], boarding: v[1], security: v[2], uber: v[3], includeTaxi: includeTaxi)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 12) {
                Image(systemName: "airplane.departure")
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Flight Prep").font(.system(size: 25, weight: .semibold))
                    Text("Schedule backward from your flight.").foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(alignment: .top, spacing: 22) {
                VStack(alignment: .leading, spacing: 18) {
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Departure")
                                Spacer()
                                DatePicker("", selection: $departure, displayedComponents: [.date, .hourAndMinute])
                                    .labelsHidden()
                                    .environment(\.timeZone, zone)
                            }
                            HStack {
                                Text("Time zone")
                                Spacer()
                                Button {
                                    search = ""
                                    choosingZone = true
                                } label: {
                                    HStack(spacing: 5) {
                                        Text(zoneID.replacingOccurrences(of: "_", with: " ")).lineLimit(1)
                                        Image(systemName: "chevron.down").font(.caption)
                                    }
                                }
                                .popover(isPresented: $choosingZone, arrowEdge: .bottom) {
                                    zonePicker
                                }
                            }
                        }.padding(8)
                    } label: { Text("Flight").font(.headline) }

                    GroupBox {
                        VStack(alignment: .leading, spacing: 13) {
                            duration("Taxi / departure buffer", value: $taxi)
                            duration("Boarding", value: $boarding)
                            duration("Check-In/Security", value: $security)
                            duration("Uber to Airport", value: $uber)
                            Divider()
                            Toggle("Include taxi as calendar event", isOn: $includeTaxi)
                            Button("Reset defaults", action: reset)
                                .buttonStyle(.plain)
                                .foregroundStyle(Color.accentColor)
                        }.padding(8)
                    } label: { Text("Durations").font(.headline) }
                    Text("Timing preferences are remembered on this Mac.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .frame(width: 337)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Calendar preview").font(.headline)
                        Spacer()
                        Text(zone.abbreviation(for: preciseDeparture) ?? zoneID)
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    if values == nil {
                        Text("Enter whole minutes from 0 to 1,440. Boarding must be at least 1 minute.")
                            .foregroundStyle(.red)
                            .padding(.vertical, 10)
                    } else {
                        ForEach(stages) { stage in
                            stageRow(stage)
                        }
                        if !includeTaxi, let v = values, v[0] > 0 {
                            HStack {
                                Image(systemName: "clock").foregroundStyle(.secondary).frame(width: 21)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Departure buffer").foregroundStyle(.secondary)
                                    Text(rangeText(preciseDeparture.addingTimeInterval(-Double(v[0]) * 60), preciseDeparture)).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(v[0]) min").font(.caption).foregroundStyle(.secondary)
                            }.padding(.vertical, 5)
                        }
                        Divider()
                        HStack {
                            Image(systemName: "airplane.departure").foregroundStyle(Color.accentColor).frame(width: 21)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Flight departure").font(.headline)
                                Text(format(preciseDeparture, pattern: "EEE, MMM d · h:mm a")).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }.padding(.vertical, 6)
                    }
                    Spacer(minLength: 0)
                }
                .padding(18)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(nsColor: .separatorColor).opacity(0.55)))
            }

            Divider()
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Open Calendar after saving", isOn: $openAfterSave)
                    if let url = lastSaved {
                        Button { NSWorkspace.shared.activateFileViewerSelecting([url]) } label: {
                            Label("Show saved calendar in Finder", systemImage: "checkmark.circle")
                                .font(.caption)
                        }.buttonStyle(.plain).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Button(action: generate) {
                    Label("Generate Calendar (.ics)", systemImage: "calendar.badge.plus")
                        .font(.headline)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                }
                .controlSize(.large)
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(values == nil)
            }
        }
        .padding(24)
        .frame(minWidth: 755, minHeight: 565)
        .alert("Could not save calendar", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) { error = nil }
        } message: { Text(error ?? "") }
    }

    private var zonePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Departure time zone").font(.headline)
            TextField("Search city or time zone", text: $search)
                .textFieldStyle(.roundedBorder)
            Button("Use Mac time zone") { selectZone(TimeZone.current.identifier) }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    ForEach(TimeZone.knownTimeZoneIdentifiers.filter {
                        search.isEmpty || $0.replacingOccurrences(of: "_", with: " ").localizedCaseInsensitiveContains(search)
                    }, id: \.self) { id in
                        Button {
                            selectZone(id)
                        } label: {
                            HStack {
                                Text(id.replacingOccurrences(of: "_", with: " "))
                                Spacer()
                                if id == zoneID { Image(systemName: "checkmark") }
                            }.padding(6).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                }
            }
            Text("Choose the airport's zone before entering its local departure time.")
                .font(.caption).foregroundStyle(.secondary)
        }.padding(14).frame(width: 320, height: 340)
    }

    private func selectZone(_ id: String) {
        zoneID = id
        choosingZone = false
    }

    private func duration(_ label: String, value: Binding<String>) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("0", text: value)
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .frame(width: 57)
                .accessibilityLabel("\(label) minutes")
            Text("min").foregroundStyle(.secondary)
        }
    }

    private func stageRow(_ stage: FlightStage) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(stage.title == "Boarding" ? Color.accentColor : Color.secondary.opacity(0.6))
                .frame(width: 4, height: 44)
            Image(systemName: stage.symbol).foregroundStyle(Color.accentColor).frame(width: 21)
            VStack(alignment: .leading, spacing: 4) {
                Text(stage.title).font(.body.weight(.semibold))
                Text(rangeText(stage.start, stage.end)).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(stage.minutes) min").font(.caption).monospacedDigit().foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func reset() { taxi = "15"; boarding = "30"; security = "30"; uber = "30"; includeTaxi = false }

    private func format(_ date: Date, pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = zone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    private func rangeText(_ start: Date, _ end: Date) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let same = cal.isDate(start, inSameDayAs: end)
        let startText = format(start, pattern: "EEE, MMM d · h:mm a")
        let endText = format(end, pattern: same ? "h:mm a" : "EEE, MMM d · h:mm a")
        return "\(startText) – \(endText)"
    }

    private func generate() {
        guard values != nil else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "ics") ?? .plainText]
        panel.nameFieldStringValue = "Flight-Prep-" + format(preciseDeparture, pattern: "yyyy-MM-dd-HHmm") + ".ics"
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        let content = FlightCalendar.ics(stages)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try Data(content.utf8).write(to: url, options: .atomic)
            lastSaved = url
            if openAfterSave {
                // Prefer Calendar rather than a custom default .ics application.
                if let calendar = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") {
                    NSWorkspace.shared.open([url], withApplicationAt: calendar, configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
                } else {
                    NSWorkspace.shared.open(url)
                }
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}
