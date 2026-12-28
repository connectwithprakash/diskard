import Foundation
import StoreKit
import StoreKitTest
import XCTest

final class TipChecks: XCTestCase {
  @MainActor func testSimulatedTip() async throws {
    let url = try XCTUnwrap(Bundle.main.url(forResource: "Tips", withExtension: "storekit"))
    let session = try SKTestSession(contentsOf: url)
    session.disableDialogs = true
    let id = "org.diskard.Mac.tip.coffee"
    try session.buyProduct(productIdentifier: id)
    let transaction = try XCTUnwrap(session.allTransactions().first)
    XCTAssertEqual(transaction.productIdentifier, id)
    XCTAssertEqual(transaction.state, .purchased)
    print("EX05 StoreKitTest consumable simulation finished")
  }
}
