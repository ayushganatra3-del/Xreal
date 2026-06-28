import Foundation
import OSLog

/// In-app, observable log. Backs the Advanced tab's live log view and the debug
/// export. Also mirrors to the unified system log via `os.Logger`.
@MainActor
final class AppLog: ObservableObject {
    enum Level: Int, Comparable, CaseIterable, Codable {
        case debug = 0, info, warn, error

        static func < (lhs: Level, rhs: Level) -> Bool { lhs.rawValue < rhs.rawValue }

        var label: String {
            switch self {
            case .debug: return "DEBUG"
            case .info:  return "INFO"
            case .warn:  return "WARN"
            case .error: return "ERROR"
            }
        }

        var symbolName: String {
            switch self {
            case .debug: return "ladybug"
            case .info:  return "info.circle"
            case .warn:  return "exclamationmark.triangle"
            case .error: return "xmark.octagon"
            }
        }

        var osType: OSLogType {
            switch self {
            case .debug: return .debug
            case .info:  return .info
            case .warn:  return .default
            case .error: return .error
            }
        }
    }

    struct Entry: Identifiable, Equatable {
        let id = UUID()
        let date: Date
        let level: Level
        let message: String
    }

    @Published private(set) var entries: [Entry] = []

    /// Entries below this level are dropped from the in-app buffer.
    var minimumLevel: Level = .debug

    private let maxEntries = 2000
    private let logger = Logger(subsystem: "com.deskcontrol.XREALDeskControl", category: "app")

    func debug(_ message: String) { append(.debug, message) }
    func info(_ message: String)  { append(.info, message) }
    func warn(_ message: String)  { append(.warn, message) }
    func error(_ message: String) { append(.error, message) }

    func clear() { entries.removeAll() }

    private func append(_ level: Level, _ message: String) {
        logger.log(level: level.osType, "\(message, privacy: .public)")
        guard level >= minimumLevel else { return }
        entries.append(Entry(date: Date(), level: level, message: message))
        if entries.count > maxEntries {
            entries.removeFirst(entries.count - maxEntries)
        }
    }

    /// Plain-text dump of the buffer, newest last.
    func formattedDump() -> String {
        let formatter = ISO8601DateFormatter()
        return entries
            .map { "\(formatter.string(from: $0.date)) [\($0.level.label)] \($0.message)" }
            .joined(separator: "\n")
    }
}
