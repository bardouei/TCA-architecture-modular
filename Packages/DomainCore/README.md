# DomainCore

DomainCore owns the application's entities, value objects, repository protocols and use cases. Infrastructure adapters convert transport and storage data into these types at their boundaries.

| API | Use |
|---|---|
| `User`, `EntityPost` | Codable, Equatable, Identifiable and Sendable records |
| `Email` | Normalized and validated email value |
| `UserRepository` | Asynchronous contract for looking up a user by ID |
| `GetUserUseCase` | Business-level lookup contract |
| `GetUserUseCaseImpl` | Validate input and delegate to an injected repository |
| `DomainError` | Typed invalid input, invalid email and missing user failures |

```swift
import DomainCore

struct ExampleUserRepository: UserRepository {
    func getUser(id: String) async throws -> User {
        guard id == "42" else { throw DomainError.userNotFound }
        return User(id: id, name: "Sample", email: try Email("sample@example.com"))
    }
}

let useCase = GetUserUseCaseImpl(repository: ExampleUserRepository())
let user = try await useCase.execute(userId: "42")
```

`Email` trims surrounding whitespace and lowercases its value. Direct construction throws `DomainError.invalidEmail`. Decoding validates the same invariant and preserves the existing JSON shape `{"value":"sample@example.com"}`. Validation checks address shape and domain labels. Mailbox verification belongs to the account flow.

`GetUserUseCaseImpl` rejects empty or whitespace-only identifiers and passes accepted identifiers through verbatim. It propagates repository failures to its caller.

Decode your endpoint's DTO in the infrastructure or feature client and construct `Email` when mapping into a `User`. A failed conversion belongs to that boundary. Keep SwiftUI presentation state in the feature. Test repository errors with an in-memory implementation of `UserRepository`, and test serialization with valid and invalid nested email values.

```sh
swift test --package-path Packages/DomainCore
```
