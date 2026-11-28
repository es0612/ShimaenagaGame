import Testing
@testable import ShimaenagaGameCore

@Suite("しぐさと操作")
struct ShigusaTests {

    @Test("しぐさは 8 個で、この順に出る")
    func eightShigusaInUnlockOrder() {
        #expect(Shigusa.allCases == [.preen, .nap, .snowPlay, .hideBerry, .puffUp, .spin, .sing, .callFriend])
    }

    @Test("木の実 +3・なでる +1・つつく 0")
    func points() {
        #expect(Interaction.berry.nakayoshiPoints == 3)
        #expect(Interaction.pet.nakayoshiPoints == 1)
        #expect(Interaction.poke.nakayoshiPoints == 0)
    }
}
