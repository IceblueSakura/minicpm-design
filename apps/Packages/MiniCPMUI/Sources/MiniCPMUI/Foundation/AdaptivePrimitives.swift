import MiniCPMCore
import SwiftUI

/// Switches horizontally on regular sizes and stacks vertically at accessibility Dynamic Type sizes.
public struct AdaptiveStack<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private let alignment: VerticalAlignment
    private let spacing: CGFloat
    @ViewBuilder private let content: Content

    public init(alignment: VerticalAlignment = .center, spacing: CGFloat = 8, @ViewBuilder content: () -> Content) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        layout { content }
    }
}

/// Shared floating toast capsule with optional undo/action button and VoiceOver announcement.
public struct ToastBanner: View {
    @Environment(AppModel.self) private var model
    private let bottomInset: CGFloat
    private let announces: Bool

    public init(bottomInset: CGFloat = 24, announces: Bool = true) {
        self.bottomInset = bottomInset
        self.announces = announces
    }

    public var body: some View {
        if let toast = model.toast {
            HStack(spacing: 12) {
                Text(MiniCPMCopy.notice(toast.notice)).font(.subheadline)
                if let action = toast.action {
                    toastActionButton(action)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .glassEffect(.regular, in: .capsule)
            .padding(.bottom, bottomInset)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .task(id: toast.id) {
                if announces {
                    AccessibilityNotification.Announcement(MiniCPMCopy.notice(toast.notice)).post()
                }
                try? await Task.sleep(for: toast.action == nil ? .seconds(3.2) : .seconds(7))
                if !Task.isCancelled { model.dismissToast() }
            }
        }
    }

    @ViewBuilder
    private func toastActionButton(_ action: ToastAction) -> some View {
        let label = Button(MiniCPMCopy.toastAction(action.kind)) { model.runToastAction() }
            .font(.subheadline.weight(.semibold))
        #if os(macOS)
        label.buttonStyle(.link)
        #else
        label
        #endif
    }
}

/// A switch with one line of consequence under it.
public struct SettingToggle: View {
    private let title: LocalizedStringResource
    private let detail: LocalizedStringResource?
    @Binding private var isOn: Bool

    public init(title: LocalizedStringResource, detail: LocalizedStringResource? = nil, isOn: Binding<Bool>) {
        self.title = title
        self.detail = detail
        self._isOn = isOn
    }

    public var body: some View {
        Toggle(isOn: $isOn) {
            Text(title)
            if let detail { Text(detail) }
        }
    }
}

/// A title, a line of consequence, and a control on the trailing side (stacked at accessibility sizes).
public struct ActionRow<Control: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private let title: LocalizedStringResource
    private let detail: LocalizedStringResource
    @ViewBuilder private let control: Control

    public init(title: LocalizedStringResource, detail: LocalizedStringResource, @ViewBuilder control: () -> Control) {
        self.title = title
        self.detail = detail
        self.control = control()
    }

    public var body: some View {
        AdaptiveStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
            control.fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
        }
    }
}

/// Parameter slider with optional engine key tag hidden when "show technical info" is off.
public struct ParamSlider: View {
    private let showsKey: Bool
    private let title: LocalizedStringResource
    private let key: String
    private let detail: LocalizedStringResource
    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let step: Double

    public init(
        showsKey: Bool = true,
        title: LocalizedStringResource,
        key: String,
        detail: LocalizedStringResource,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double
    ) {
        self.showsKey = showsKey
        self.title = title
        self.key = key
        self.detail = detail
        self._value = value
        self.range = range
        self.step = step
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                if showsKey { Text(verbatim: key).font(.caption.monospaced()).foregroundStyle(.secondary) }
                Spacer()
                Text(value.formatted(.number.precision(.fractionLength(0...2)))).monospacedDigit()
            }
            Slider(value: $value, in: range, step: step) { Text(title) }
            Text(detail).font(.caption).foregroundStyle(.secondary)
        }
    }
}

private struct HoverHighlightModifier: ViewModifier {
    @Environment(\.minicpmMetrics) private var metrics
    @State private var isHovered = false
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background {
                if metrics.supportsHover && isHovered {
                    RoundedRectangle(cornerRadius: cornerRadius).fill(.fill.quaternary)
                }
            }
            .onHover { hovering in
                guard metrics.supportsHover else { return }
                isHovered = hovering
            }
    }
}

extension View {
    /// Subtle hover pill on pointer platforms without affecting layout or touch screens.
    public func minicpmHoverHighlight(cornerRadius: CGFloat = 8) -> some View {
        modifier(HoverHighlightModifier(cornerRadius: cornerRadius))
    }
}
