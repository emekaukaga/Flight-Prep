import Foundation

struct FlightStage: Identifiable {
    var id: String { title }
    let title: String
    let symbol: String
    let start: Date
    let end: Date
    var minutes: Int { Int(end.timeIntervalSince(start) / 60) }
}

enum FlightCalendar {
    static func stages(departure: Date, taxi: Int, boarding: Int, security: Int, uber: Int, includeTaxi: Bool) -> [FlightStage] {
        let boardingEnd = departure.addingTimeInterval(-Double(taxi) * 60)
        let boardingStart = boardingEnd.addingTimeInterval(-Double(boarding) * 60)
        let securityStart = boardingStart.addingTimeInterval(-Double(security) * 60)
        let uberStart = securityStart.addingTimeInterval(-Double(uber) * 60)
        var result = [
            FlightStage(title: "Uber to Airport", symbol: "car", start: uberStart, end: securityStart),
            FlightStage(title: "Check-In/Security", symbol: "checkmark.shield", start: securityStart, end: boardingStart),
            FlightStage(title: "Boarding", symbol: "airplane", start: boardingStart, end: boardingEnd)
        ]
        if includeTaxi {
            result.append(FlightStage(title: "Taxi / Departure Buffer", symbol: "clock", start: boardingEnd, end: departure))
        }
        return result.filter { $0.end > $0.start }
    }

    static func ics(_ stages: [FlightStage], now: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        var lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Flight Prep//Calendar Export//EN", "CALSCALE:GREGORIAN"]
        for stage in stages {
            lines += [
                "BEGIN:VEVENT", "UID:\(UUID().uuidString)@flightprep.local",
                "DTSTAMP:\(formatter.string(from: now))",
                "DTSTART:\(formatter.string(from: stage.start))",
                "DTEND:\(formatter.string(from: stage.end))",
                "SUMMARY:\(stage.title)", "END:VEVENT"
            ]
        }
        lines.append("END:VCALENDAR")
        return lines.joined(separator: "\r\n") + "\r\n"
    }
}

