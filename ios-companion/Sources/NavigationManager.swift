import Foundation
import CoreLocation
import MapKit

@MainActor
final class NavigationManager: NSObject, ObservableObject {
    @Published var searchQuery: String = ""
    @Published var searchResults: [MKMapItem] = []
    @Published var activeRoute: MKRoute?
    @Published var currentNav: NavState = NavState()
    @Published var statusText: String = "Bridge sẵn sàng tại http://127.0.0.1:8765/nav"
    @Published var authStatus: CLAuthorizationStatus = .notDetermined

    private let locationManager = CLLocationManager()
    private let bridge = LocalHTTPBridge()
    private var currentLocation: CLLocation?
    private var currentStepIndex: Int = 0
    private let etaFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        locationManager.distanceFilter = 5
        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.pausesLocationUpdatesAutomatically = false
        authStatus = locationManager.authorizationStatus
        bridge.start()
    }

    func requestLocationPermission() {
        locationManager.requestAlwaysAuthorization()
        locationManager.startUpdatingLocation()
    }

    func searchPlaces() {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        let req = MKLocalSearch.Request()
        req.naturalLanguageQuery = q
        if let loc = currentLocation {
            req.region = MKCoordinateRegion(
                center: loc.coordinate,
                latitudinalMeters: 15000,
                longitudinalMeters: 15000
            )
        }
        MKLocalSearch(request: req).start { [weak self] resp, err in
            Task { @MainActor in
                guard let self = self else { return }
                if let err = err {
                    self.statusText = "Lỗi tìm địa điểm: \(err.localizedDescription)"
                    return
                }
                self.searchResults = resp?.mapItems ?? []
            }
        }
    }

    func startNavigation(to destination: MKMapItem) {
        locationManager.startUpdatingLocation()
        let req = MKDirections.Request()
        req.source = MKMapItem.forCurrentLocation()
        req.destination = destination
        req.transportType = .automobile

        statusText = "Đang tính lộ trình..."
        MKDirections(request: req).calculate { [weak self] resp, err in
            Task { @MainActor in
                guard let self = self else { return }
                if let err = err {
                    self.statusText = "Không tính được đường: \(err.localizedDescription)"
                    return
                }
                guard let route = resp?.routes.first else {
                    self.statusText = "Không tìm thấy lộ trình phù hợp"
                    return
                }
                self.activeRoute = route
                self.currentStepIndex = route.steps.count > 1 ? 1 : 0
                self.statusText = "Đang dẫn đường tới \(destination.name ?? "điểm đến")"
                self.refreshStepProgress()
            }
        }
    }

    func stopNavigation() {
        activeRoute = nil
        currentStepIndex = 0
        let idle = NavState(active: false)
        currentNav = idle
        bridge.update(state: idle)
        statusText = "Đã dừng dẫn đường"
    }

    func simulateTestTurn() {
        let sample = NavState(
            active: true,
            maneuver: "right",
            distanceText: "100 m",
            distanceMeters: 100,
            street: "Rẽ phải vào đường Lê Lợi",
            eta: etaFormatter.string(from: Date().addingTimeInterval(540)),
            remainingTime: "9 phút",
            remainingDist: "2.8 km",
            updatedAt: Int64(Date().timeIntervalSince1970 * 1000)
        )
        currentNav = sample
        bridge.update(state: sample)
        statusText = "Đang gửi dữ liệu thử lên đồng hồ"
    }

    private func refreshStepProgress() {
        guard let route = activeRoute, !route.steps.isEmpty else { return }
        let steps = route.steps

        // Advance step when within 25m of current step's start/maneuver coordinate
        if let loc = currentLocation, currentStepIndex < steps.count - 1 {
            let stepCoord = steps[currentStepIndex].polyline.coordinate
            let stepLoc = CLLocation(latitude: stepCoord.latitude, longitude: stepCoord.longitude)
            if loc.distance(from: stepLoc) < 25 {
                currentStepIndex += 1
            }
        }

        let step = steps[min(currentStepIndex, steps.count - 1)]
        let distToManeuver: CLLocationDistance
        if let loc = currentLocation {
            let coord = step.polyline.coordinate
            distToManeuver = loc.distance(from: CLLocation(latitude: coord.latitude, longitude: coord.longitude))
        } else {
            distToManeuver = step.distance
        }

        let remainingSteps = steps[min(currentStepIndex, steps.count - 1)...]
        let remainingMeters = remainingSteps.reduce(0.0) { $0 + $1.distance }
        let ratio = route.distance > 0 ? min(1.0, remainingMeters / route.distance) : 1.0
        let remainingSec = route.expectedTravelTime * ratio

        let instruction = step.instructions.isEmpty ? "Đi thẳng" : step.instructions
        let isFinal = currentStepIndex >= steps.count - 1 && distToManeuver < 40
        let maneuver = isFinal ? "arrive" : ManeuverMapper.fromInstruction(instruction)

        let state = NavState(
            active: true,
            maneuver: maneuver,
            distanceText: ManeuverMapper.formatDistance(distToManeuver),
            distanceMeters: Int(distToManeuver.rounded()),
            street: String(instruction.prefix(80)),
            eta: etaFormatter.string(from: Date().addingTimeInterval(remainingSec)),
            remainingTime: ManeuverMapper.formatDuration(remainingSec),
            remainingDist: ManeuverMapper.formatDistance(remainingMeters),
            updatedAt: Int64(Date().timeIntervalSince1970 * 1000)
        )
        currentNav = state
        bridge.update(state: state)
    }
}

extension NavigationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authStatus = status
            if status == .authorizedAlways || status == .authorizedWhenInUse {
                manager.startUpdatingLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            self.currentLocation = loc
            if self.activeRoute != nil {
                self.refreshStepProgress()
            }
        }
    }
}
