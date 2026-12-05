import Foundation
import Testing
@testable import ShimaenagaGameCore

@Suite("前面にいた時間")
struct ForegroundSessionTests {

    /// テストで進めたり戻したりできる時計。
    final class Clock {
        var now: TimeInterval = 1_000
    }

    private func makeSession(_ clock: Clock) -> ForegroundSession {
        ForegroundSession(now: { clock.now })
    }

    @Test("前面→背面を 2 回まわすと、それぞれ自分の始まりからの秒数になる")
    func twoFullCycles() {
        let clock = Clock()
        var session = makeSession(clock)
        let started1 = session.becameActive()
        #expect(started1)
        clock.now += 42.9
        let seconds1 = session.enteredBackground()
        #expect(seconds1 == 42)

        clock.now += 600  // 背面にいた時間は数えない
        let started2 = session.becameActive()
        #expect(started2)
        clock.now += 7
        let seconds2 = session.enteredBackground()
        #expect(seconds2 == 7)
    }

    @Test("背面を通らずにもう一度前面になっても（inactive をはさむだけ）、始め直さない")
    func activeAgainWithoutBackgroundDoesNotRestart() {
        let clock = Clock()
        var session = makeSession(clock)
        let started3 = session.becameActive()
        #expect(started3)
        clock.now += 10
        let restarted = session.becameActive()
        #expect(!restarted)
        clock.now += 5
        let seconds3 = session.enteredBackground()
        #expect(seconds3 == 15)
    }

    @Test("前面になる前に背面になっても、何も返さない")
    func backgroundWithoutActiveIsNil() {
        let clock = Clock()
        var session = makeSession(clock)
        let seconds4 = session.enteredBackground()
        #expect(seconds4 == nil)
        // 背面の後で前面→背面すれば、ふつうに数える
        let started4 = session.becameActive()
        #expect(started4)
        clock.now += 3
        let seconds5 = session.enteredBackground()
        #expect(seconds5 == 3)
        let seconds6 = session.enteredBackground()
        #expect(seconds6 == nil)
    }

    @Test("時刻が戻っても、秒数はマイナスにならず 0")
    func clockGoingBackwardsGivesZero() {
        let clock = Clock()
        var session = makeSession(clock)
        let started5 = session.becameActive()
        #expect(started5)
        clock.now -= 3_600
        let seconds7 = session.enteredBackground()
        #expect(seconds7 == 0)
        // 次の回は、その回の始まりから数える
        let started6 = session.becameActive()
        #expect(started6)
        clock.now += 20
        let seconds8 = session.enteredBackground()
        #expect(seconds8 == 20)
    }

    @Test("時刻が大きく進んだら、その秒数のまま")
    func largeForwardJump() {
        let clock = Clock()
        var session = makeSession(clock)
        let started7 = session.becameActive()
        #expect(started7)
        clock.now += 86_400 * 3
        let seconds9 = session.enteredBackground()
        #expect(seconds9 == 86_400 * 3)
    }
}
