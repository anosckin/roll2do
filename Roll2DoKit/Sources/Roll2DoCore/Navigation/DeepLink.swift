import Foundation

/// Where a tap on a widget leads in the app.
public enum DeepLink: Equatable, Sendable {
    case roll
    case task(id: UUID)

    private static let scheme = "roll2do"

    public init?(url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        switch url.host() {
        case "roll":
            self = .roll
        case "task":
            guard let id = UUID(uuidString: url.lastPathComponent) else { return nil }
            self = .task(id: id)
        default:
            return nil
        }
    }

    public var url: URL {
        var parts = URLComponents()
        parts.scheme = Self.scheme
        switch self {
        case .roll:
            parts.host = "roll"
        case let .task(id):
            parts.host = "task"
            parts.path = "/\(id.uuidString)"
        }
        guard let url = parts.url else { preconditionFailure("A deep link is always a valid URL") }
        return url
    }
}
