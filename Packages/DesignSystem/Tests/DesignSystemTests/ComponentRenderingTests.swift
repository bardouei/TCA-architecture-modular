import SwiftUI
import Testing
@testable import DesignSystem

@MainActor
struct ComponentRenderingTests {
    private func render(_ view: some View) throws -> CGImage {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        return try #require(renderer.cgImage)
    }

    @Test func containerAndCardKeepBothContentInsets() throws {
        let image = try render(DSContainer {
            DSCard { Color.white.frame(width: 120, height: 48) }
        })
        let insets = 4 * Int(DSSpacing.md)
        #expect(image.width == 120 + insets)
        #expect(image.height == 48 + insets)
    }

    @Test func rightToLeftEmptyStateWrapsWithinAvailableWidth() throws {
        let view = DSEmptyStateView(title: "No maps yet", description: "Scan your surroundings to create a map.")
            .fixedSize(horizontal: false, vertical: true)
            .environment(\.layoutDirection, .rightToLeft)
        let narrow = try render(view.frame(width: 150).environment(\.dynamicTypeSize, .large))
        let regular = try render(view.frame(width: 290).environment(\.dynamicTypeSize, .large))
        let accessible = try render(view.frame(width: 290).environment(\.dynamicTypeSize, .accessibility3))
        #expect(regular.width == 290)
        #expect(accessible.width == regular.width)
        #expect(narrow.height > regular.height)
        #if os(iOS)
        #expect(accessible.height > regular.height)
        #endif
    }

    @Test func labeledIconButtonsMaintainMinimumHitArea() throws {
        for style in [DSButton.Style.primary, .secondary, .destructive] {
            let image = try render(
                DSButton("Send", systemImage: "square.and.arrow.up", style: style) {}
                    .buttonStyle(.plain)
                    .frame(width: 220)
            )
            #expect(image.height >= 44)
            #expect(image.width == 220)
        }
    }

    @Test func loadingPanelReservesSpaceForIconAndWrapsLongTitles() throws {
        let compact = try render(DSLoadingView("Scan"))
        let upload = try render(DSLoadingView("Scan", icon: "icloud.and.arrow.up"))
        #expect(compact.width >= 148)
        #expect(upload.width >= 235)
        #expect(upload.height > compact.height)
        let multiline = try render(
            DSLoadingView("Uploading the ground floor map to your organization", icon: "icloud.and.arrow.up")
                .frame(width: 250)
                .environment(\.dynamicTypeSize, .accessibility2)
        )
        #expect(multiline.width == 250)
        #expect(multiline.height > upload.height)
    }

    // Normalize the pixel format so these checks work on both macOS and iOS.
    private func sample(_ image: CGImage) throws -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: 32 * 32 * 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try #require(CGContext(
                data: buffer.baseAddress, width: 32, height: 32, bitsPerComponent: 8,
                bytesPerRow: 128, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ))
            context.draw(image, in: CGRect(x: 0, y: 0, width: 32, height: 32))
        }
        return bytes
    }

    @Test func badgeColorsDistinguishTheSameLabelInBothThemes() throws {
        let kinds: [DSBadge.Kind] = [.info, .warning, .error, .success]
        for theme in [ColorScheme.light, .dark] {
            let samples = try kinds.map { kind in
                try sample(render(DSBadge("Status", kind: kind).environment(\.colorScheme, theme)))
            }
            #expect(Set(samples).count == kinds.count)
        }
    }
}
