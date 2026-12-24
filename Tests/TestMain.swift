import Foundation

@main
struct TestMain {
    static func main() {
        let iso = ISO8601DateFormatter()
        let departure = iso.date(from: "2026-12-24T03:00:00Z")! // 7 PM in Los Angeles on Dec 23
        let stages = FlightCalendar.stages(departure: departure, taxi: 15, boarding: 30, security: 30, uber: 30, includeTaxi: false)
        precondition(stages.map(\.title) == ["Uber to Airport", "Check-In/Security", "Boarding"])
        precondition(stages.map(\.minutes) == [30, 30, 30])
        precondition(iso.string(from: stages[0].start) == "2026-12-24T01:15:00Z")
        precondition(iso.string(from: stages[2].end) == "2026-12-24T02:45:00Z")
        let ics = FlightCalendar.ics(stages, now: departure)
        precondition(ics.contains("DTSTART:20261224T011500Z\r\n"))
        precondition(ics.contains("DTEND:20261224T024500Z\r\n"))
        precondition(ics.components(separatedBy: "BEGIN:VEVENT").count == 4)
        precondition(ics.hasSuffix("END:VCALENDAR\r\n"))
        let midnight = iso.date(from: "2026-12-24T00:05:00Z")!
        let across = FlightCalendar.stages(departure: midnight, taxi: 15, boarding: 30, security: 0, uber: 0, includeTaxi: true)
        precondition(across.count == 2)
        precondition(iso.string(from: across[0].start) == "2026-12-23T23:20:00Z")
        precondition(across[1].end == midnight)
        print("Flight calendar tests passed.")
    }
}
