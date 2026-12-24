import SwiftUI
import UIKit

private struct InraPageScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// The shared chrome for the five primary pages.
///
/// A single title view interpolates between the large leading title and the
/// compact centered title as the content scrolls, so the text never jumps
/// between two separate navigation-bar states. The top chrome is a floating
/// translucent capsule with a specular rim and a soft material veil.
struct InraPageScaffold<Content: View, Actions: View>: View {
    let title: String
    let onRefresh: (() async -> Void)?
    let showsActions: Bool
    let neutralBackground: Bool
    let actions: Actions
    let content: Content

    @State private var scrollDistance: CGFloat = 0
    @State private var initialContentOffset: CGFloat?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    init(
        title: String,
        onRefresh: (() async -> Void)? = nil,
        showsActions: Bool = true,
        neutralBackground: Bool = false,
        @ViewBuilder actions: () -> Actions,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.onRefresh = onRefresh
        self.showsActions = showsActions
        self.neutralBackground = neutralBackground
        self.actions = actions()
        self.content = content()
    }

    var body: some View {
        GeometryReader { proxy in
            let topInset = max(proxy.safeAreaInsets.top, screenTopInset())
            let width = proxy.size.width
            let headerTop = topInset + 4
            let barHeight: CGFloat = 48
            let progress = min(max(scrollDistance / 58, 0), 1)
            let eased = progress * progress * (3 - 2 * progress)

            let largeFont: CGFloat = 34
            let compactFont: CGFloat = 19
            let fontSize = largeFont + (compactFont - largeFont) * eased
            let startCenterX = 20 + largeFont * CGFloat(title.count) * 0.5
            let endCenterX = width / 2
            let centerX = startCenterX + (endCenterX - startCenterX) * eased
            let startCenterY = topInset + 52
            let endCenterY = headerTop + barHeight / 2
            let centerY = startCenterY + (endCenterY - startCenterY) * eased

            ZStack(alignment: .topLeading) {
                if neutralBackground {
                    Color(uiColor: .systemGroupedBackground)
                } else {
                    InraAmbientBackground()
                }

                refreshableIfNeeded(
                    observingScroll(
                        ScrollView {
                            VStack(alignment: .leading, spacing: 0) {
                                Color.clear
                                    .frame(height: topInset + 92)
                                content
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background {
                                GeometryReader { contentProxy in
                                    Color.clear.preference(
                                        key: InraPageScrollOffsetKey.self,
                                        value: contentProxy.frame(in: .named("inraPageScroll")).minY
                                    )
                                }
                            }
                        }
                        .coordinateSpace(name: "inraPageScroll")
                    )
                )

                // Seamless frosted gradient: full width, no capsule edge, and
                // a soft fall-off that blends into the scrolling content.
                InraFrostedGradientBackground(
                    canvas: neutralBackground ? Color(uiColor: .systemGroupedBackground) : Color.inraCanvas
                )
                    .frame(width: width, height: topInset + 84)
                    .opacity(eased)
                    .allowsHitTesting(false)

                Text(title)
                    .font(.inraSystem(size: fontSize, weight: .bold))
                    .foregroundStyle(Color.inraText)
                    .lineLimit(1)
                    .fixedSize()
                    .position(x: centerX, y: centerY)
                    .allowsHitTesting(false)

                if showsActions {
                    HStack(spacing: 2) {
                        actions
                    }
                    .padding(.horizontal, 4)
                    .frame(height: 38)
                    .background {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(
                                reduceTransparency
                                    ? AnyShapeStyle(Color.inraCard.opacity(0.96))
                                    : AnyShapeStyle(.ultraThinMaterial)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.26), lineWidth: 0.7)
                            }
                            .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 5)
                    }
                    .frame(maxWidth: width, alignment: .trailing)
                    .padding(.trailing, 18)
                    .padding(.top, headerTop + 5)
                }
            }
            .frame(width: width, height: proxy.size.height)
        }
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private func refreshableIfNeeded<RefreshableContent: View>(_ view: RefreshableContent) -> some View {
        if let onRefresh {
            view.refreshable {
                await onRefresh()
            }
        } else {
            view
        }
    }

    @ViewBuilder
    private func observingScroll<ScrollContent: View>(_ view: ScrollContent) -> some View {
        if #available(iOS 26.0, *) {
            view
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    geometry.contentOffset.y + geometry.contentInsets.top
                } action: { _, newValue in
                    updateScrollDistance(max(0, newValue))
                }
                .scrollEdgeEffectHidden(true, for: .top)
        } else if #available(iOS 18.0, *) {
            view
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    geometry.contentOffset.y + geometry.contentInsets.top
                } action: { _, newValue in
                    updateScrollDistance(max(0, newValue))
                }
        } else {
            view.onPreferenceChange(InraPageScrollOffsetKey.self) { value in
                if initialContentOffset == nil {
                    initialContentOffset = value
                }
                updateScrollDistance(max(0, (initialContentOffset ?? value) - value))
            }
        }
    }

    private func updateScrollDistance(_ updated: CGFloat) {
        if abs(updated - scrollDistance) > 0.05 {
            scrollDistance = updated
        }
    }

    /// A GeometryReader that ignores the top safe area reports zero inset; read
    /// the key window's inset as the stable source for the status-bar height.
    @MainActor
    private func screenTopInset() -> CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow)
        return window?.safeAreaInsets.top ?? 0
    }
}

extension InraPageScaffold where Actions == EmptyView {
    init(
        title: String,
        onRefresh: (() async -> Void)? = nil,
        neutralBackground: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            title: title,
            onRefresh: onRefresh,
            showsActions: false,
            neutralBackground: neutralBackground,
            actions: { EmptyView() },
            content: content
        )
    }
}

/// Full-width frosted gradient used behind the compact title. There is no
/// outline, rounded capsule or hard bottom edge: the blur and a canvas-tinted
/// gradient both fade continuously into the content below.
private struct InraFrostedGradientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let canvas: Color

    var body: some View {
        ZStack {
            if reduceTransparency {
                Rectangle()
                    .fill(canvas.opacity(colorScheme == .dark ? 0.96 : 0.97))
            } else {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .opacity(colorScheme == .dark ? 0.82 : 0.66)
            }
            LinearGradient(
                colors: [
                    canvas.opacity(colorScheme == .dark ? 0.26 : 0.03),
                    canvas.opacity(colorScheme == .dark ? 0.08 : 0.01),
                    canvas.opacity(0.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0.0),
                    .init(color: .black, location: 0.40),
                    .init(color: .black.opacity(0.78), location: 0.58),
                    .init(color: .black.opacity(0.36), location: 0.78),
                    .init(color: .black.opacity(0.08), location: 0.92),
                    .init(color: .clear, location: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}
