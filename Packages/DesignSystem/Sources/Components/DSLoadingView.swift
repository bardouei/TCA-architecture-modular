import SwiftUI

public struct DSLoadingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let title: LocalizedStringKey
    private let icon: String?

    public init(_ title: LocalizedStringKey = "Loading…", icon: String? = nil) {
        self.title = title
        self.icon = icon
    }

    public var body: some View {
        VStack(spacing: DSSpacing.sm) {
            ZStack {
                if let icon {
                    DSLoadingIndicator()
                        .opacity(reduceMotion ? 0 : 1)
                        .frame(width: 76, height: 76)
                    Image(systemName: icon).font(.system(size: 24, weight: .medium))
                        .foregroundStyle(DSColor.textPrimary)
                        .accessibilityHidden(true)
                } else {
                    DSLoadingIndicator().frame(width: 46, height: 46)
                }
            }
            Text(title)
                .font(DSTypography.headline)
                .foregroundStyle(DSColor.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DSSpacing.lg)
        .frame(minWidth: icon == nil ? 148 : 235)
        .background(DSColor.surface, in: .rect(cornerRadius: DSRadius.lg))
        .overlay {
            RoundedRectangle(cornerRadius: DSRadius.lg).strokeBorder(DSColor.separator)
        }
        .accessibilityElement(children: .combine)
    }
}

public struct DSLoadingIndicator: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public var body: some View {
        Group {
            if reduceMotion {
                Image(systemName: "hourglass")
                    .resizable()
                    .scaledToFit()
                    .padding(3)
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .accessibilityHidden(true)
    }
}
