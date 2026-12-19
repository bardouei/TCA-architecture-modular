# Using DomainCore

[Overview](README.md) · [Coverage](COVERAGE.md)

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

## Validate a navigation draft

`FloorScan` has a failable initializer. Handle rejected or incomplete captures before creating navigation data. `ScanDestinations` describes the organization and floors available for submission. A named point on the floor belongs to `MapNavigation`.

```swift
import DomainCore

func makePlan(in scan: FloorScan, dock: ScanPoint, desk: ScanPoint) -> MapNavigation? {
    let plan = MapNavigation(
        home: .init(name: "Dock", coordinate: dock, heading: 0),
        destinations: [.init(name: "Desk", coordinate: desk)]
    )
    return plan.isValid(in: scan) ? plan : nil
}
```

Use 1–40 destinations and a home heading from −180 to 180 degrees. Give every point a distinct name after trimming, normalization and case folding. A name can contain 1–80 UTF-16 code units. A plan accepts up to 32 four-corner restricted areas within the scan bounds. The default clearance radius is 0.20 m. Validation also checks reachability. If the plan fails, examine walls, openings, clearance and restricted areas before resubmitting.
