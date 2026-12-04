import SwiftUI

#if os(iOS)
import UIKit
#endif

// MARK: - Deployment target: iOS 17
//
// This file is the single place where the shell reaches past iOS 17. Every helper here keeps the call sites
// unchanged in shape while giving iOS 17 an equivalent built from what it does have:
//
//   iOS 18  ShellScrollPosition / scrollPosition(_:anchor:)  -> ScrollViewReader + scrollTo(id:anchor:)
//   iOS 18  onGeometryChange                            -> GeometryReader in the background
//   iOS 18  onScrollGeometryChange                      -> UIScrollView probe (background, KVO)
//   iOS 18  onScrollPhaseChange                         -> native on 18, no-op below
//   iOS 18  presentationSizing                          -> native on 18, presentationDetents below
//   iOS 26  Liquid Glass (glass buttons, containers)     -> .ultraThinMaterial + hairline below
//   iOS 26  scrollEdgeEffectStyle / Hidden              -> no-op below
//   iOS 26  ToolbarSpacer / sharedBackgroundVisibility  -> dropped below
//
// Everything above iOS 17 stays native when the app runs on that system.

// MARK: - Liquid Glass containers

/// `ShellGlassContainer` on iOS 26, a plain group before it. The container only merges neighbouring glass
/// shapes; without it the buttons simply keep their own material.
struct ShellGlassContainer<Content: View>: View {
    var spacing: CGFloat
    var content: () -> Content

    init(spacing: CGFloat = 12, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    var body: some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { content() }
        } else {
            content()
        }
    }
}

/// The shell's own glass transition tokens, so call sites do not name an iOS 26 type.
struct ShellGlassEffectTransition: Equatable {
    static let identity = ShellGlassEffectTransition(isMatchedGeometry: false)
    static let matchedGeometry = ShellGlassEffectTransition(isMatchedGeometry: true)

    var isMatchedGeometry: Bool
}

extension View {
    /// `glassEffectID(_:in:)` on iOS 26, nothing before it.
    @ViewBuilder
    func shellGlassEffectID(_ id: String, in namespace: Namespace.ID) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.glassEffectID(id, in: namespace)
        } else {
            self
        }
    }

    /// `glassEffectTransition(_:)` on iOS 26, nothing before it.
    @ViewBuilder
    func shellGlassEffectTransition(_ transition: ShellGlassEffectTransition) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.glassEffectTransition(transition.isMatchedGeometry ? .matchedGeometry : .identity)
        } else {
            self
        }
    }

    /// `glassEffect(_:in:)` on iOS 26, a thin material in the same shape before it.
    @ViewBuilder
    func shellGlassEffect<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.glassEffect(.regular, in: shape)
        } else {
            self
                .background(shape.fill(.ultraThinMaterial))
                .overlay(shape.strokeBorder(.white.opacity(0.14), lineWidth: 0.8))
        }
    }

    /// A glass button on iOS 26, a material capsule before it.
    ///
    /// - Parameters:
    ///   - prominent: the filled variant (`.glassProminent`), used for the one primary action of a screen.
    ///   - tint: the fill of the prominent variant before iOS 26, since `.tint()` does not reach a plain button.
    func shellGlassButtonStyle(prominent: Bool = false, tint: Color? = nil) -> some View {
        modifier(ShellGlassButtonStyleModifier(prominent: prominent, tint: tint))
    }
}

struct ShellGlassButtonStyleModifier: ViewModifier {
    var prominent: Bool
    var tint: Color?
    @Environment(\.isEnabled) private var isEnabled

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            if prominent {
                content.buttonStyle(.glassProminent)
            } else {
                content.buttonStyle(.glass)
            }
        } else {
            content
                .buttonStyle(.plain)
                .padding(.vertical, 7)
                .background {
                    if prominent {
                        Capsule().fill(tint ?? ShellPalette.cream)
                    } else {
                        Capsule().fill(.ultraThinMaterial)
                    }
                }
                .overlay {
                    if !prominent {
                        Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 0.8)
                    }
                }
                .contentShape(Capsule())
                .opacity(isEnabled ? 1 : 0.45)
        }
    }
}

// MARK: - Scroll edge effects (iOS 26)

extension View {
    /// `scrollEdgeEffectStyle(.soft, for:)` on iOS 26, nothing before it.
    @ViewBuilder
    func shellScrollEdgeSoft(for edge: VerticalEdge = .top) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.scrollEdgeEffectStyle(.soft, for: edge)
        } else {
            self
        }
    }

    /// `scrollEdgeEffectHidden(_:for:)` on iOS 26, nothing before it.
    @ViewBuilder
    func shellScrollEdgeHidden(_ hidden: Bool, for edge: VerticalEdge = .top) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.scrollEdgeEffectHidden(hidden, for: edge)
        } else {
            self
        }
    }
}

// MARK: - Presentation sizing (iOS 18)

extension View {
    /// `presentationSizing(.form)` on iOS 18, the sheet's own detents before it.
    @ViewBuilder
    func shellPresentationSizingForm() -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            self.presentationSizing(.form)
        } else {
            self
        }
    }

    /// `presentationSizing(LauncherMenuSizing(...))` on iOS 18, nothing before it.
    func shellLauncherMenuSizing(mapping: Bool) -> some View {
        modifier(ShellLauncherMenuSizingModifier(mapping: mapping))
    }
}

struct ShellLauncherMenuSizingModifier: ViewModifier {
    var mapping: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content.presentationSizing(LauncherMenuSizing(mapping: mapping))
        } else {
            content
        }
    }
}

// MARK: - Toolbar glass (iOS 26)

struct ShellSharedBackgroundVisibilityModifier: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content.sharedBackgroundVisibility(.hidden)
        } else {
            content
        }
    }
}

// MARK: - Scroll target behaviour

extension View {
    /// `.viewAligned(limitBehavior:anchor:)` on iOS 18, plain `.viewAligned` before it.
    @ViewBuilder
    func shellViewAlignedTarget(anchor: UnitPoint) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            self.scrollTargetBehavior(.viewAligned(limitBehavior: .alwaysByOne, anchor: anchor))
        } else {
            self.scrollTargetBehavior(.viewAligned)
        }
    }
}

// MARK: - onGeometryChange (iOS 18)

extension View {
    /// Reports the view's geometry, `onGeometryChange(for:of:action:)` on iOS 18 and a background
    /// `GeometryReader` before it. The pre-18 path re-reads on size changes, which covers the frames the
    /// shell measures (banners, hero, toolbar items); it does not follow a scroll.
    func shellGeometryChange<Value: Equatable>(for type: Value.Type = Value.self,
                                               transform: @escaping (GeometryProxy) -> Value,
                                               action: @escaping (Value) -> Void) -> some View {
        modifier(ShellGeometryChangeModifier(transform: transform, action: action))
    }
}

struct ShellGeometryChangeModifier<Value: Equatable>: ViewModifier {
    let transform: (GeometryProxy) -> Value
    let action: (Value) -> Void
    @State private var lastValue: Value?

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content
                .onGeometryChange(for: Value.self) { proxy in
                    transform(proxy)
                } action: { newValue in
                    action(newValue)
                }
        } else {
            content.background {
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { publish(proxy) }
                        .onChange(of: proxy.size) { _, _ in publish(proxy) }
                }
            }
        }
    }

    private func publish(_ proxy: GeometryProxy) {
        let value = transform(proxy)
        if let lastValue, lastValue == value { return }
        lastValue = value
        action(value)
    }
}

// MARK: - Scroll geometry and phases

/// The parts of iOS 18's `ScrollGeometry` the shell reads.
struct ShellScrollGeometry: Equatable {
    var contentOffset: CGPoint = .zero
    var contentSize: CGSize = .zero
    var containerSize: CGSize = .zero
    var contentInsets: EdgeInsets = EdgeInsets()
}

@available(iOS 18.0, macOS 15.0, *)
extension ShellScrollGeometry {
    init(_ geometry: ScrollGeometry) {
        self.init(contentOffset: geometry.contentOffset,
                  contentSize: geometry.contentSize,
                  containerSize: geometry.containerSize,
                  contentInsets: geometry.contentInsets)
    }
}

/// iOS 18's scroll phases.
enum ShellScrollPhase: Equatable, Sendable {
    case idle
    case tracking
    case interacting
    case decelerating
    case animating
}

@available(iOS 18.0, macOS 15.0, *)
extension ShellScrollPhase {
    init(_ phase: ScrollPhase) {
        switch phase {
        case .idle: self = .idle
        case .tracking: self = .tracking
        case .interacting: self = .interacting
        case .decelerating: self = .decelerating
        case .animating: self = .animating
        @unknown default: self = .idle
        }
    }
}

struct ShellScrollPhaseContext {
    var geometry: ShellScrollGeometry
}

extension View {
    /// Reports the scroll offset and content size. Native on iOS 18, a `UIScrollView` probe before it.
    func shellScrollGeometryChange<Value: Equatable>(for type: Value.Type = Value.self,
                                                     transform: @escaping (ShellScrollGeometry) -> Value,
                                                     action: @escaping (Value, Value) -> Void) -> some View {
        modifier(ShellScrollGeometryModifier(transform: transform, action: action))
    }

    /// Reports scroll phases. Native on iOS 18; before it the shell keeps its last state, which only costs the
    /// "settle" polish of the carousel.
    func shellScrollPhaseChange(_ action: @escaping (ShellScrollPhase, ShellScrollPhase, ShellScrollPhaseContext) -> Void) -> some View {
        modifier(ShellScrollPhaseModifier(action: action))
    }
}

struct ShellScrollGeometryModifier<Value: Equatable>: ViewModifier {
    let transform: (ShellScrollGeometry) -> Value
    let action: (Value, Value) -> Void
    @State private var previous: Value?

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content
                .onScrollGeometryChange(for: Value.self) { geometry in
                    transform(ShellScrollGeometry(geometry))
                } action: { oldValue, newValue in
                    action(oldValue, newValue)
                }
        } else {
            #if os(iOS)
            content.background {
                ShellScrollProbe { geometry in
                    let value = transform(geometry)
                    if let previous, previous == value { return }
                    let oldValue = previous ?? value
                    previous = value
                    action(oldValue, value)
                }
            }
            #else
            content
            #endif
        }
    }
}

struct ShellScrollPhaseModifier: ViewModifier {
    let action: (ShellScrollPhase, ShellScrollPhase, ShellScrollPhaseContext) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content.onScrollPhaseChange { oldPhase, newPhase, context in
                action(ShellScrollPhase(oldPhase), ShellScrollPhase(newPhase),
                       ShellScrollPhaseContext(geometry: ShellScrollGeometry(context.geometry)))
            }
        } else {
            content
        }
    }
}

#if os(iOS)
/// A zero-size probe placed in a scroll view's background. It walks up to the enclosing `UIScrollView` and
/// reports its offset, content size and insets, which is what iOS 18's `onScrollGeometryChange` hands out.
private struct ShellScrollProbe: UIViewRepresentable {
    let onChange: (ShellScrollGeometry) -> Void

    func makeUIView(context: Context) -> ShellScrollProbeView {
        let view = ShellScrollProbeView()
        view.onChange = onChange
        return view
    }

    func updateUIView(_ uiView: ShellScrollProbeView, context: Context) {
        uiView.onChange = onChange
    }
}

private final class ShellScrollProbeView: UIView {
    var onChange: ((ShellScrollGeometry) -> Void)?
    private weak var scrollView: UIScrollView?
    private var observations: [NSKeyValueObservation] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        bind()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if scrollView == nil { bind() }
        publish()
    }

    private func bind() {
        guard let found = findScrollView(), found !== scrollView else { return }
        scrollView = found
        observations = [
            found.observe(\.contentOffset, options: [.new]) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.publish() }
            },
            found.observe(\.contentSize, options: [.new]) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.publish() }
            }
        ]
        publish()
    }

    private func findScrollView() -> UIScrollView? {
        var node: UIView? = superview
        while let current = node {
            if let found = Self.firstScrollView(in: current) { return found }
            node = current.superview
        }
        return nil
    }

    private static func firstScrollView(in root: UIView) -> UIScrollView? {
        var queue = root.subviews
        while !queue.isEmpty {
            let view = queue.removeFirst()
            if let scrollView = view as? UIScrollView { return scrollView }
            queue.append(contentsOf: view.subviews)
        }
        return nil
    }

    private func publish() {
        guard let scrollView else { return }
        let insets = scrollView.adjustedContentInset
        onChange?(ShellScrollGeometry(
            contentOffset: scrollView.contentOffset,
            contentSize: scrollView.contentSize,
            containerSize: scrollView.bounds.size,
            contentInsets: EdgeInsets(top: insets.top, leading: insets.left, bottom: insets.bottom, trailing: insets.right)
        ))
    }
}
#endif

// MARK: - ShellScrollPosition (iOS 18)

/// iOS 18's `ShellScrollPosition`, rebuilt on `ScrollViewReader` so the same call sites drive an iOS 17 scroll view.
///
/// The object is a reference type because the position outlives `body` and is shared with a `@Binding`
/// (the portrait library owns it, the cover flow reads it).
final class ShellScrollPosition {
    private var proxy: ScrollViewProxy?
    private var pending: (id: String, anchor: UnitPoint)?

    func attach(_ proxy: ScrollViewProxy) {
        self.proxy = proxy
        guard let pending else { return }
        self.pending = nil
        proxy.scrollTo(pending.id, anchor: pending.anchor)
    }

    func detach() {
        proxy = nil
    }

    /// Scrolls the identified view into the anchor. Requests made before the scroll view exists are kept
    /// and run as soon as it attaches.
    func scrollTo(id: String, anchor: UnitPoint = .center) {
        guard let proxy else {
            pending = (id, anchor)
            return
        }
        proxy.scrollTo(id, anchor: anchor)
    }

    /// iOS 18's `scrollTo(edge: .top)`. The scroll views in the shell put a marker view on their first row;
    /// scrolling to a marker that is not there is a no-op.
    func scrollToTop(_ markerID: String = "set.top") {
        scrollTo(id: markerID, anchor: .top)
    }
}

extension View {
    /// iOS 18's `.scrollPosition(_:anchor:)`, built on `ScrollViewReader` on every system so there is one path.
    /// The anchor is carried by each `scrollTo(id:anchor:)` call, so only the position is needed here.
    func shellScrollPosition(_ position: ShellScrollPosition, anchor: UnitPoint = .center) -> some View {
        modifier(ShellScrollPositionModifier(position: position))
    }
}

struct ShellScrollPositionModifier: ViewModifier {
    let position: ShellScrollPosition

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .onAppear { position.attach(proxy) }
                .onDisappear { position.detach() }
        }
    }
}
