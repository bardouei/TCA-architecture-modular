//
//  TCAtestApp.swift
//  TCAtest
//
//  Created by baner on 12/13/25.
//

import Foundation
import SwiftUI
import ComposableArchitecture
import AppFeature

@main
struct TCAtestApp: App {
  @AppStorage(AppSettings.appearanceKey) private var appearanceRawValue = AppearanceMode.system.rawValue
  @AppStorage(AppSettings.languageKey) private var languageRawValue = AppLanguage.english.rawValue

  private let store = Store(initialState: AppFeature.State()) {
    AppFeature()
  } withDependencies: {
    #if DEBUG
    if ProcessInfo.processInfo.arguments.contains("--ui-testing") {
      $0.postsClient.fetchPosts = { [] }
      $0.catalogClient.fetchProducts = { _ in [] }
    }
    #endif
  }

  var body: some Scene {
    WindowGroup {
      AppView(store: store)
        .environment(\.locale, selectedLanguage.locale)
        .preferredColorScheme(colorScheme)
    }
  }

  private var selectedLanguage: AppLanguage {
    AppLanguage(rawValue: languageRawValue) ?? .english
  }

  private var colorScheme: ColorScheme? {
    switch AppearanceMode(rawValue: appearanceRawValue) ?? .system {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
}
