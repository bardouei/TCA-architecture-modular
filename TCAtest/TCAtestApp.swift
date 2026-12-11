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
import AppClipFeature
import DomainCore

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
      $0.appClipPostClient.fetchPost = { id in
        EntityPost(id: id, title: "Demo post \(id)", body: "A deterministic post for UI tests.")
      }
    }
    #endif
  }

  var body: some Scene {
    WindowGroup {
      AppView(store: store)
        .environment(\.locale, selectedLanguage.locale)
        .preferredColorScheme(colorScheme)
        #if DEBUG
        .task {
          let process = ProcessInfo.processInfo
          if process.arguments.contains("--ui-testing"),
             let rawURL = process.environment["TCATEST_INVOCATION_URL"],
             let url = URL(string: rawURL) {
            store.send(.invocationURLReceived(url))
          }
        }
        #endif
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
