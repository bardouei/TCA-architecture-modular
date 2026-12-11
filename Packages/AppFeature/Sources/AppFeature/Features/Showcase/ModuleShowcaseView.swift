import ComposableArchitecture
import DesignSystem
import SwiftUI

struct ModuleShowcaseView: View {
    let store: StoreOf<ModuleShowcaseFeature>
    @AppStorage(AppSettings.appearanceKey) private var appearanceRawValue = AppearanceMode.system.rawValue
    @AppStorage(AppSettings.languageKey) private var languageRawValue = AppLanguage.english.rawValue

    var body: some View {
        NavigationStack {
            ScrollView {
                DSContainer {
                    LazyVStack(spacing: DSSpacing.lg) {
                        appearanceSection
                        languageSection
                        designSystemSection
                        networkSection
                        storageSection
                    }
                }
            }
            .background(DSColor.background)
            .navigationTitle("Module Showcase")
        }
        .onDisappear { store.send(.disappeared) }
    }

    private var appearanceSection: some View {
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.md) {
                DSSectionHeader(
                    "Appearance",
                    subtitle: "Switch between system, light, and dark appearance live.",
                    systemImage: "circle.lefthalf.filled"
                )
                Picker("Appearance", selection: $appearanceRawValue) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.title).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var languageSection: some View {
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.md) {
                DSSectionHeader(
                    "Language",
                    subtitle: "Choose English or German.",
                    systemImage: "globe"
                )
                Picker("Language", selection: $languageRawValue) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.title).tag(language.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var designSystemSection: some View {
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.md) {
                DSSectionHeader(
                    "DesignSystem",
                    subtitle: "Tokens, cards, buttons, badges, loading, and empty states.",
                    systemImage: "paintpalette"
                )
                Text("Large title")
                    .font(DSTypography.largeTitle)
                    .foregroundStyle(DSColor.textPrimary)
                Text("Semantic text that supports Dynamic Type")
                    .font(DSTypography.body)
                    .foregroundStyle(DSColor.textSecondary)
                ViewThatFits(in: .horizontal) {
                    HStack {
                        statusBadges
                    }
                    VStack(alignment: .leading, spacing: DSSpacing.sm) {
                        statusBadges
                    }
                }
                DSButton("Primary Button", systemImage: "checkmark") {}
                DSButton("Secondary Button", style: .secondary) {}
                DSButton("Destructive Button", systemImage: "trash", style: .destructive) {}
                DSLoadingView()
                DSEmptyStateView(
                    title: "Empty State",
                    description: "A shared empty-state example for features."
                )
            }
        }
    }

    @ViewBuilder
    private var statusBadges: some View {
        DSBadge("Info")
        DSBadge("Success", kind: .success)
        DSBadge("Warning", kind: .warning)
        DSBadge("Error", kind: .error)
    }

    private var networkSection: some View {
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.md) {
                DSSectionHeader(
                    "NetworkCore",
                    subtitle: "All operations run with async/await.",
                    systemImage: "network"
                )
                demoStatus(store.networkStatus)
                demoButton("Single request", image: "1.circle", operation: .singleRequest)
                demoButton("Concurrent requests", image: "arrow.triangle.branch", operation: .concurrentRequests)
                demoButton("Sequential requests", image: "list.number", operation: .sequentialRequests)
                demoButton("Priority queue", image: "list.bullet.rectangle", operation: .priorityQueue)
                demoButton("Network Cache", image: "memorychip", operation: .responseCache)
                demoButton("Download one image", image: "arrow.down.circle", operation: .downloadImage)
                demoButton("Download multiple images", image: "square.stack.3d.down.right", operation: .downloadImages)
                demoButton("Upload file", image: "arrow.up.circle", operation: .upload)

                if !store.downloadedImageURLs.isEmpty {
                    VStack(alignment: .leading, spacing: DSSpacing.xs) {
                        Text("Downloaded files")
                            .font(DSTypography.headline)
                        ForEach(store.downloadedImageURLs, id: \.self) { url in
                            Label(url.lastPathComponent, systemImage: "photo")
                                .font(DSTypography.caption)
                                .foregroundStyle(DSColor.textSecondary)
                        }
                    }
                }
            }
        }
    }

    private var storageSection: some View {
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.md) {
                DSSectionHeader(
                    "StorageCore",
                    subtitle: "Preferences, DiskCache, Keychain, Core Data, and Facade.",
                    systemImage: "externaldrive"
                )
                demoStatus(store.storageStatus)
                demoButton("UserDefaults and DiskCache", image: "internaldrive", operation: .preferencesAndDiskCache)
                demoButton("Complete Keychain flow", image: "key", operation: .keychain)
                demoButton("Core Data and StorageFacade", image: "cylinder", operation: .database)
            }
        }
    }

    private func demoButton(
        _ title: LocalizedStringResource,
        image: String,
        operation: ModuleShowcaseFeature.Operation
    ) -> some View {
        DSButton(title, systemImage: image, style: .secondary) {
            store.send(.operationTapped(operation))
        }
        .disabled(store.activeOperation != nil)
    }

    @ViewBuilder
    private func demoStatus(_ state: ModuleShowcaseFeature.Status) -> some View {
        switch state {
        case .idle:
            DSBadge("Ready to run")
        case .running:
            HStack(spacing: DSSpacing.sm) {
                ProgressView()
                Text("Running…")
                    .font(DSTypography.callout)
            }
        case let .success(message):
            VStack(alignment: .leading, spacing: DSSpacing.xs) {
                DSBadge("Success", kind: .success)
                Text(message)
                    .font(DSTypography.footnote)
                    .foregroundStyle(DSColor.textSecondary)
            }
        case .failure:
            VStack(alignment: .leading, spacing: DSSpacing.xs) {
                DSBadge("Error", kind: .error)
                Text("Operation failed")
                    .font(DSTypography.footnote)
                    .foregroundStyle(DSColor.error)
            }
        }
    }
}
