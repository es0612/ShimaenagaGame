import Testing
@testable import ShimaenagaGameCore

@Suite("しぐさと操作")
struct ShigusaTests {

    @Test("しぐさは 12 個で、先頭 8 つは v1 と同じ順、末尾に新しい 4 つ")
    func twelveCases() {
        #expect(Shigusa.allCases.count == 12)
        #expect(Array(Shigusa.allCases.prefix(8)) == [.preen, .nap, .snowPlay, .hideBerry, .puffUp, .spin, .sing, .callFriend])
        #expect(Array(Shigusa.allCases.suffix(4)) == [.stretch, .bathe, .dance, .hiccup])
    }

    @Test("木の実 +3・食べ物 +3・なでる +1・つつく 0")
    func points() {
        #expect(Interaction.berry.nakayoshiPoints == 3)
        #expect(Interaction.pet.nakayoshiPoints == 1)
        #expect(Interaction.poke.nakayoshiPoints == 0)
        #expect(Interaction.food(.preen).nakayoshiPoints == 3)
    }
}
