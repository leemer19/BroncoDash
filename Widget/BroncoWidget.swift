import WidgetKit
import SwiftUI

// MARK: - EDIT THESE
enum Config {
    static let city = "Elkhart"
    static let lat = 41.6820
    static let lon = -85.9767
    static let home = "123 Main St, Elkhart, IN"   // 123 Bank St, Elkhart, IN 46516
    static let work = "456 Industrial Pkwy, Elkhart, IN" // 175 County Rd 6 W, Elkhart, IN 46514

    static func mapsURL(dest: String) -> URL {
        var c = URLComponents(string: "https://maps.apple.com/")!
        c.queryItems = [URLQueryItem(name: "daddr", value: dest),
                        URLQueryItem(name: "dirflg", value: "d")]
        return c.url!
    }
    static var gasURL: URL {
        var c = URLComponents(string: "https://maps.apple.com/")!
        c.queryItems = [URLQueryItem(name: "q", value: "gas station")]
        return c.url!
    }
}

// MARK: - Palette
extension Color {
    static let bgTop = Color(red: 0.10, green: 0.11, blue: 0.13)
    static let bgBottom = Color(red: 0.03, green: 0.04, blue: 0.05)
    static let accent = Color(red: 0.18, green: 0.42, blue: 1.0)
    static let tile = Color.white.opacity(0.07)
}

// MARK: - Data
struct WeatherEntry: TimelineEntry {
    let date: Date
    let temp: Int
    let hi: Int
    let lo: Int
    let symbol: String
    let ok: Bool

    static let sample = WeatherEntry(date: .now, temp: 68, hi: 72, lo: 54,
                                     symbol: "cloud.fill", ok: true)

    private struct OM: Decodable {
        struct Cur: Decodable { let temperature_2m: Double; let weather_code: Int }
        struct Daily: Decodable { let temperature_2m_max: [Double]; let temperature_2m_min: [Double] }
        let current: Cur
        let daily: Daily
    }

    private static func symbol(for code: Int) -> String {
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...57: return "cloud.drizzle.fill"
        case 61...67, 80...82: return "cloud.rain.fill"
        case 71...77, 85, 86: return "snowflake"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }

    static func fetch() async -> WeatherEntry {
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        c.queryItems = [
            .init(name: "latitude", value: "\(Config.lat)"),
            .init(name: "longitude", value: "\(Config.lon)"),
            .init(name: "current", value: "temperature_2m,weather_code"),
            .init(name: "daily", value: "temperature_2m_max,temperature_2m_min"),
            .init(name: "temperature_unit", value: "fahrenheit"),
            .init(name: "timezone", value: "auto"),
            .init(name: "forecast_days", value: "1"),
        ]
        do {
            let (data, _) = try await URLSession.shared.data(from: c.url!)
            let o = try JSONDecoder().decode(OM.self, from: data)
            return WeatherEntry(date: .now,
                                temp: Int(o.current.temperature_2m.rounded()),
                                hi: Int(o.daily.temperature_2m_max[0].rounded()),
                                lo: Int(o.daily.temperature_2m_min[0].rounded()),
                                symbol: symbol(for: o.current.weather_code),
                                ok: true)
        } catch {
            return WeatherEntry(date: .now, temp: 0, hi: 0, lo: 0,
                                symbol: "cloud.fill", ok: false)
        }
    }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> WeatherEntry { .sample }
    func getSnapshot(in context: Context, completion: @escaping (WeatherEntry) -> Void) {
        completion(.sample)
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<WeatherEntry>) -> Void) {
        Task {
            let e = await WeatherEntry.fetch()
            let next = Date().addingTimeInterval(e.ok ? 1800 : 300)
            completion(Timeline(entries: [e], policy: .after(next)))
        }
    }
}

// MARK: - Mountain background
struct Ridge: Shape {
    let points: [CGPoint] // x,y in 0...1
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: r.height))
        for pt in points { p.addLine(to: CGPoint(x: pt.x * r.width, y: pt.y * r.height)) }
        p.addLine(to: CGPoint(x: r.width, y: r.height))
        p.closeSubpath()
        return p
    }
}

struct MountainBackground: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [.bgTop, .bgBottom], startPoint: .top, endPoint: .bottom)
            Ridge(points: [.init(x: 0, y: 0.70), .init(x: 0.18, y: 0.45), .init(x: 0.30, y: 0.58),
                           .init(x: 0.52, y: 0.22), .init(x: 0.68, y: 0.50), .init(x: 0.82, y: 0.36),
                           .init(x: 1, y: 0.62)])
                .fill(Color.white.opacity(0.05))
            Ridge(points: [.init(x: 0, y: 0.88), .init(x: 0.22, y: 0.66), .init(x: 0.40, y: 0.80),
                           .init(x: 0.60, y: 0.60), .init(x: 0.80, y: 0.82), .init(x: 1, y: 0.70)])
                .fill(Color.white.opacity(0.04))
            Rectangle().fill(Color.accent.opacity(0.9)).frame(height: 2)
        }
    }
}

// MARK: - Views
struct WeatherBlock: View {
    let e: WeatherEntry
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: e.symbol)
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 34))
                .foregroundStyle(.white.opacity(0.85))
            VStack(alignment: .leading, spacing: 0) {
                Text(e.ok ? "\(e.temp)°" : "--°")
                    .font(.system(size: 38, weight: .medium))
                    .foregroundStyle(.white)
                Text(Config.city)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.6))
                if e.ok {
                    Text("H:\(e.hi)°  L:\(e.lo)°")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.accent)
                }
            }
        }
    }
}

struct ShortcutTile: View {
    let icon: String
    let label: String
    let url: URL
    var body: some View {
        Link(destination: url) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 20))
                Text(label).font(.system(size: 12))
            }
            .foregroundStyle(.white.opacity(0.85))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.tile, in: RoundedRectangle(cornerRadius: 14))
        }
    }
}

struct DashView: View {
    @Environment(\.widgetFamily) var family
    let entry: WeatherEntry

    var body: some View {
        Group {
            if family == .systemSmall {
                WeatherBlock(e: entry).padding(12)
            } else {
                HStack(spacing: 14) {
                    WeatherBlock(e: entry)
                    HStack(spacing: 8) {
                        ShortcutTile(icon: "house.fill", label: "Home", url: Config.mapsURL(dest: Config.home))
                        ShortcutTile(icon: "briefcase.fill", label: "Work", url: Config.mapsURL(dest: Config.work))
                        ShortcutTile(icon: "fuelpump.fill", label: "Gas", url: Config.gasURL)
                    }
                }
                .padding(14)
            }
        }
        .containerBackground(for: .widget) { MountainBackground() }
    }
}

// MARK: - Widget
@main
struct BroncoBundle: WidgetBundle {
    var body: some Widget { DashWidget() }
}

struct DashWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "BroncoDash", provider: Provider()) { entry in
            DashView(entry: entry)
        }
        .configurationDisplayName("Bronco Dash")
        .description("Weather and destination shortcuts.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
