import Roll2DoCore
import SwiftUI

public extension RollResult {
    var color: Color {
        switch self {
        case .none: .appAccent
        case .success: .green
        case .failure: .orange
        }
    }
}
