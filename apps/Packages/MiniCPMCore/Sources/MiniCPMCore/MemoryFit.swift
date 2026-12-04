import Foundation

// The on-the-spot memory verdict from docs/02-structure.md#运行参数与测量. The numbers are placeholders until
// a real engine reports its footprint; the thresholds and the four outcomes are the product rule.

public enum MemoryFitLevel: Hashable, Sendable {
    case fits, tight, contextTooLong, modelTooLarge
}

public struct MemoryEstimate: Hashable, Sendable {
    public let estimatedGB: Double
    public let deviceMemoryGB: Double?
    public let level: MemoryFitLevel
    /// The longest context step that still fits, when the context is what does not.
    public let suggestedMaxCtx: Int?

    public init(estimatedGB: Double, deviceMemoryGB: Double?, level: MemoryFitLevel, suggestedMaxCtx: Int?) {
        self.estimatedGB = estimatedGB
        self.deviceMemoryGB = deviceMemoryGB
        self.level = level
        self.suggestedMaxCtx = suggestedMaxCtx
    }
}

public enum MemoryEstimator {
    public static let contextSteps = [2048, 4096, 8192, 16384]
    /// Above this share of device memory the verdict is "tight".
    public static let tightShare = 0.85

    /// The model's memory at 4096 tokens, plus a context cache that grows with `nCtx`.
    public static func estimatedFootprintGB(option: ModelOption, nCtx: Int) -> Double {
        let grown = option.memoryGB + Double(nCtx - 4096) / 1024.0 * 0.18
        return max(grown, max(option.sizeGB + 0.4, option.memoryGB * 0.75))
    }

    /// A device that cannot report its memory gets "fits": unknown is not zero, and a wrong refusal is worse.
    public static func estimate(option: ModelOption, params: GenerationParams, deviceMemoryGB: Double?) -> MemoryEstimate {
        let estimated = estimatedFootprintGB(option: option, nCtx: params.nCtx)
        guard let device = deviceMemoryGB else {
            return MemoryEstimate(estimatedGB: estimated, deviceMemoryGB: nil, level: .fits, suggestedMaxCtx: nil)
        }
        if estimatedFootprintGB(option: option, nCtx: contextSteps[0]) > device {
            return MemoryEstimate(estimatedGB: estimated, deviceMemoryGB: device, level: .modelTooLarge, suggestedMaxCtx: nil)
        }
        if estimated > device {
            let fitting = contextSteps.last { estimatedFootprintGB(option: option, nCtx: $0) <= device }
            return MemoryEstimate(estimatedGB: estimated, deviceMemoryGB: device, level: .contextTooLong, suggestedMaxCtx: fitting)
        }
        let level: MemoryFitLevel = estimated >= device * tightShare ? .tight : .fits
        return MemoryEstimate(estimatedGB: estimated, deviceMemoryGB: device, level: level, suggestedMaxCtx: nil)
    }
}

/// What the resource pill says, without words: the app layer maps it to text, an icon and a color.
public enum ResourceLoadLevel: Hashable, Sendable {
    case idle, active, busy, warm, hot, issue
}

extension AppModel {
    /// Estimate for the current model with the current parameters. nil when no model is chosen.
    public var currentMemoryEstimate: MemoryEstimate? {
        guard let option = currentOption else { return nil }
        return MemoryEstimator.estimate(option: option, params: params, deviceMemoryGB: device?.memoryGB)
    }

    public var resourceLoadLevel: ResourceLoadLevel {
        switch backendState {
        case .remoteNotSet, .offlineMode, .noGPU, .notResponding, .noModel: return .issue
        case .ready: break
        }
        if thermal == .hot { return .hot }
        if loadingOptionID != nil && !isRemote { return .busy }
        if thermal == .warm { return .warm }
        return reply == nil ? .idle : .active
    }
}
