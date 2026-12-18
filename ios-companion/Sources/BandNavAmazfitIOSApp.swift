import SwiftUI
import MapKit

@main
struct BandNavAmazfitIOSApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @StateObject private var nav = NavigationManager()

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(nav.statusText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    if nav.currentNav.active {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(nav.currentNav.distanceText)
                                    .font(.title.bold())
                                    .foregroundStyle(.green)
                                Text(nav.currentNav.street)
                                    .font(.headline)
                                Text("\(nav.currentNav.remainingTime) • \(nav.currentNav.remainingDist) • ETA \(nav.currentNav.eta)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Dừng", role: .destructive) {
                                nav.stopNavigation()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(.horizontal)

                HStack {
                    TextField("Nhập địa điểm cần đến...", text: $nav.searchQuery)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { nav.searchPlaces() }
                    Button("Tìm") {
                        nav.searchPlaces()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)

                HStack(spacing: 10) {
                    Button("Cấp quyền GPS") {
                        nav.requestLocationPermission()
                    }
                    .buttonStyle(.bordered)

                    Button("Gửi thử lên đồng hồ") {
                        nav.simulateTestTurn()
                    }
                    .buttonStyle(.bordered)
                }

                List(nav.searchResults, id: \.self) { item in
                    Button {
                        nav.startNavigation(to: item)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name ?? "Địa điểm")
                                .font(.body.bold())
                            Text(item.placemark.title ?? "")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("BandNav Amazfit")
        }
    }
}
