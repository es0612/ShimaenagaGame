//
//  DistributionTests.swift
//  ShimaenagaPetGameTests
//

import Foundation
import Testing
@testable import ShimaenagaPetGame

@Suite("どこから入れた版か")
struct DistributionTests {

    @Test("TestFlight のレシートは sandboxReceipt")
    func testFlightReceipt() {
        let url = URL(fileURLWithPath: "/var/mobile/Containers/Data/Application/X/StoreKit/sandboxReceipt")
        #expect(Distribution.isTestFlight(receiptURL: url))
    }

    @Test("App Store のレシートと、レシートが無いときは TestFlight ではない")
    func appStoreReceipt() {
        let url = URL(fileURLWithPath: "/var/mobile/Containers/Data/Application/X/StoreKit/receipt")
        #expect(!Distribution.isTestFlight(receiptURL: url))
        #expect(!Distribution.isTestFlight(receiptURL: nil))
    }
}
