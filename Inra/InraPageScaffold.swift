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
    let actions: Actions
    let content: Content

    @State private var scrollDistance: CGFloat = 0
    @State private var initialContentOffset: CGFloat?

    init(
        title: String,
        onRefresh: (() async -> Void)? = nil,
        showsActions: Bool = true,
        @ViewBuilder actions: () -> Actions,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.onRefresh = onRefresh
        self.showsActions = showsActions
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
                InraAmbientBackground()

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

                // A soft frosted veil falls away below the header. It only
                // becomes visible once the title starts moving upward.
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .frame(width: width, height: topInset + 76)
                    .mask {
                        LinearGradient(
                            stops: [
                                .init(color: .black, location: 0),
                                .init(color: .black, location: 0.60),
                                .init(color: .black.opacity(0.5), location: 0.80),
                                .init(color: .clear, location: 1),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .opacity(eased)
                    .allowsHitTesting(false)

                InraLiquidGlassBar()
                    .frame(height: barHeight)
                    .padding(.horizontal, 12)
                    .padding(.top, headerTop)
                    .opacity(eased)
                    .scaleEffect(0.965 + 0.035 * eased, anchor: .top)
                    .allowsHitTesting(false)

                Text(title)
                    .font(.system(size: fontSize, weight: .bold, design: .rounded))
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
                            .fill(.ultraThinMaterial)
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
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            title: title,
            onRefresh: onRefresh,
            showsActions: false,
            actions: { EmptyView() },
            content: content
        )
    }
}

private struct InraLiquidGlassBar: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.13 : 0.46),
                                Color.white.opacity(0.02),
                                Color.inraAccentSecondary.opacity(colorScheme == .dark ? 0.12 : 0.055),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.42 : 0.92),
                                Color.white.opacity(0.06),
                                Color.white.opacity(colorScheme == .dark ? 0.24 : 0.55),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
            }
            .overlay(alignment: .top) {
                Capsule()
                    .fill(Color.white.opacity(colorScheme == .dark ? 0.22 : 0.72))
                    .frame(width: 56, height: 1)
                    .padding(.top, 1.2)
                    .blur(radius: 0.2)
            }
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.28 : 0.10), radius: 18, x: 0, y: 9)
    }
}
