import Foundation
import Observation

/// Owns device capability probing, reachability state, and live thermal / screen-capture conditions.
@MainActor
@Observable
public final class ResourceMonitor {
    public private(set) var device: DeviceProfile?
    public var isResponding = true
    public private(set) var isScreenCaptured = false
    public private(set) var thermal = ThermalLevel.nominal

    @ObservationIgnored private var conditionTask: Task<Void, Never>?

    public init() {}

    public func probe(using engine: any Engine) async -> DeviceProfile {
        let profile = await engine.probe()
        device = profile
        isResponding = profile.isResponding
        return profile
    }

    public func reconnect(using engine: any Engine) async -> Bool {
        let profile = await engine.probe()
        isResponding = profile.isResponding
        return profile.isResponding
    }

    public func watchConditions(_ service: any DeviceConditionService) {
        conditionTask?.cancel()
        let updates = service.updates
        conditionTask = Task { [weak self] in
            for await condition in updates {
                guard let self, !Task.isCancelled else { return }
                switch condition {
                case .screenCaptured(let on): isScreenCaptured = on
                case .thermal(let level): thermal = level
                }
            }
        }
    }
}
