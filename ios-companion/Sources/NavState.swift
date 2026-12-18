import Foundation
import CoreLocation

struct NavState: Codable, Equatable {
    var active: Bool = false
    var maneuver: String = "idle"
    var distanceText: String = "--"
    var distanceMeters: Int = -1
    var street: String = ""
    var eta: String = ""
    var remainingTime: String = ""
    var remainingDist: String = ""
    var updatedAt: Int64 = Int64(Date().timeIntervalSince1970 * 1000)

    func toJSONData() -> Data {
        let encoder = JSONEncoder()
        return (try? encoder.encode(self)) ?? Data("{}".utf8)
    }
}

enum ManeuverMapper {
    static func fromInstruction(_ raw: String) -> String {
        let s = raw.lowercased()
        if s.contains("arrive") || s.contains("destination") || s.contains("đến nơi") || s.contains("điểm đến") {
            return "arrive"
        }
        if s.contains("roundabout") || s.contains("vòng xuyến") || s.contains("bùng binh") {
            return (s.contains("right") || s.contains("phải")) ? "roundabout_right" : "roundabout_left"
        }
        if s.contains("u-turn") || s.contains("quay đầu") {
            return (s.contains("right") || s.contains("phải")) ? "uturn_right" : "uturn_left"
        }
        if s.contains("sharp left") || s.contains("ngoặt trái") { return "sharp_left" }
        if s.contains("sharp right") || s.contains("ngoặt phải") { return "sharp_right" }
        if s.contains("slight left") || s.contains("keep left") || s.contains("chếch trái") { return "slight_left" }
        if s.contains("slight right") || s.contains("keep right") || s.contains("chếch phải") { return "slight_right" }
        if s.contains("left") || s.contains("trái") { return "left" }
        if s.contains("right") || s.contains("phải") { return "right" }
        if s.contains("merge") || s.contains("nhập làn") { return "merge" }
        return "straight"
    }

    static func formatDistance(_ meters: CLLocationDistance) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000.0)
        }
        let rounded = max(10, Int((meters / 10.0).rounded()) * 10)
        return "\(rounded) m"
    }

    static func formatDuration(_ seconds: TimeInterval) -> String {
        let mins = max(1, Int((seconds / 60.0).rounded()))
        if mins >= 60 {
            let h = mins / 60
            let m = mins % 60
            return m > 0 ? "\(h) giờ \(m) phút" : "\(h) giờ"
        }
        return "\(mins) phút"
    }
}

