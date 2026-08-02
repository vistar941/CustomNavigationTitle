import SwiftUI

extension EnvironmentValues {
    @Entry var scrollAwareTitleAnimation: Animation? = nil
}

extension View {
    public func scrollAwareTitleAnimation(_ animation: Animation?) -> some View {
        environment(\.scrollAwareTitleAnimation, animation)
    }
}
