@testable import BaseCore
import Testing

struct LockIsolatedTests {
    @Test func mutatesAndReturnsAtomicState() {
        let state = LockIsolated(0)

        let updated = state.withValue {
            $0 += 1
            return $0
        }

        #expect(updated == 1)
        #expect(state.snapshot() == 1)
    }

    @Test func concurrentMutationsDoNotLoseUpdates() async {
        let state = LockIsolated(0)
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<200 {
                group.addTask { state.withValue { $0 += 1 } }
            }
        }
        #expect(state.snapshot() == 200)
    }
}
