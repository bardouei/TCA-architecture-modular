//
//  PostDetailFeature.swift
//  FeatureHome
//
//  Created by baner on 12/17/25.
//

import ComposableArchitecture
import Foundation

@Reducer
public struct PostDetailFeature {

  public init() {}

  @ObservableState
  public struct State: Equatable {
    public let post: Post

    public init(post: Post) {
      self.post = post
    }
  }

  public enum Action: Equatable {}

  public var body: some ReducerOf<Self> {
    Reduce { _, _ in
      .none
    }
  }
}
