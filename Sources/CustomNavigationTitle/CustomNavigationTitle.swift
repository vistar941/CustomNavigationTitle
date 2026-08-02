import SwiftUI

struct BoundsPreferenceKey: PreferenceKey {
    typealias Value = Anchor<CGRect>?
    static let defaultValue: Value = nil
    static func reduce(value: inout Value, nextValue: () -> Value) {
        guard let newValue = nextValue() else { return }
        value = newValue
    }
}

extension View {
    public func titleVisibilityAnchor() -> some View {
        self.anchorPreference(
            key: BoundsPreferenceKey.self,
            value: .bounds
        ) { anchor in
            anchor
        }
    }
}

struct ScrollAwareTitleModifier<V: View>: ViewModifier {
    @State private var isShowNavigationTitle = false
    @Environment(\.scrollAwareTitleAnimation) private var animation

    let title: V
    let preferredSolariumEffect: Bool
    var useSolariumEffect: Bool {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            return preferredSolariumEffect
        }
        #endif
        return false
    }

    func body(content: Content) -> some View {
        content
            .backgroundPreferenceValue(BoundsPreferenceKey.self) { anchor in
                GeometryReader { proxy in
                    if let anchor {
                        let scrollFrame = proxy.frame(in: .local).minY
                        let itemFrame = proxy[anchor]
                        let isVisible = itemFrame.maxY > scrollFrame
                        DispatchQueue.main.async{
                            isShowNavigationTitle = !isVisible
                        }
                    }
                    return Color.clear
                }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    title
                        .font(titleFont)
                        .lineLimit(1)
                        .opacity(isShowNavigationTitle ? 1 : 0)
                        .blur(radius: preferredSolariumEffect ? (isShowNavigationTitle ? 0 : 4) : 0)
                        .offset(y: preferredSolariumEffect ? (isShowNavigationTitle ? 0 : 15) : 0)
                        .animation(resolvedAnimation, value: isShowNavigationTitle)
                }
                #if compiler(>=6.2)
                .modifier{
                    if #available(iOS 26.0, macOS 26.0, macCatalyst 26.0, *) {
                        $0.sharedBackgroundVisibility(.hidden)
                    } else {
                        $0
                    }
                }
                #endif
            }
            #if canImport(UIKit)
            .navigationBarTitleDisplayMode(.inline)
            #endif
    }

    private var titleFont: Font {
        if #available(iOS 26.0, macOS 26.0, macCatalyst 26.0, *) {
            // UICTFontTextStyleHeadline, weight: .semibold
            Font.headline.weight(.semibold)
        } else {
            // UICTFontTextStyleShortEmphasizedBody
            Font.body.bold().leading(.tight)
        }
    }

    private var resolvedAnimation: Animation {
        if preferredSolariumEffect, animation == nil {
            let u = 0.1 // min(abs(scrollVelocity.dy) / 2, 1)
            let durationScale = 1 - 0.5 * u

            return isShowNavigationTitle
                ? .spring(duration: 0.45 * durationScale, bounce: 0.4 * u)
                : .spring(duration: 0.70 * durationScale, bounce: 0.4 * u)
        }
        return animation ?? .easeIn(duration: 0.15)
    }
}




extension View {
    public func scrollAwareTitle<V: View>(@ViewBuilder _ title: () -> V) -> some View {
        modifier(ScrollAwareTitleModifier(title: title(), preferredSolariumEffect: false))
    }
    internal func _scrollAwareTitle<V: View>(@ViewBuilder _ title: () -> V) -> some View {
        modifier(ScrollAwareTitleModifier(title: title(), preferredSolariumEffect: true))
    }
}

extension View {
    @_disfavoredOverload public func scrollAwareTitle<S: StringProtocol>(_ title: S) -> some View {
        _scrollAwareTitle{
            Text(title)
        }
    }
    public func scrollAwareTitle(_ title: LocalizedStringKey) -> some View {
        _scrollAwareTitle{
            Text(title)
        }
    }
    @_disfavoredOverload public func scrollAwareTitle(_ title: LocalizedStringResource) -> some View {
        _scrollAwareTitle{
            Text(title)
        }
    }
}
