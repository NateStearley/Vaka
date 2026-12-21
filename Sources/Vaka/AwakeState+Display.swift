import VakaCore

extension AwakeState {
    var title: String {
        switch self {
        case .off: "Normal sleep"
        case .nothingSelected: "Nothing to prevent"
        case .paused: "Paused"
        case .active: "Staying awake"
        }
    }
}
