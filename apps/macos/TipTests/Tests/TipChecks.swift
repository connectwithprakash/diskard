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

extension TipChecks {
  @MainActor func testDeferredTipDecisions() async throws {
    let url = try XCTUnwrap(Bundle.main.url(forResource: "Tips", withExtension: "storekit"))
    let session = try SKTestSession(contentsOf: url)
    session.clearTransactions()
    session.disableDialogs = true
    session.askToBuyEnabled = true
    defer {
      session.askToBuyEnabled = false
      session.clearTransactions()
    }
    let id = "org.diskard.TipHost.deferred.fixture"
    let products = try await Product.products(for: [id])
    let product = try XCTUnwrap(products.first { $0.id == id && $0.type == .consumable })
    let missing = try await Product.products(for: [id + ".missing"])
    XCTAssertTrue(missing.isEmpty)
    for approve in [false, true] {
      session.clearTransactions()
      guard case .pending = try await product.purchase(options: [.simulatesAskToBuyInSandbox(true)]) else {
        XCTFail("Expected a deferred simulated purchase")
        return
      }
      let pending = try XCTUnwrap(session.allTransactions().first)
      XCTAssertTrue(pending.pendingAskToBuyConfirmation)
      XCTAssertNotEqual(pending.state, .purchased)
      if approve {
        try session.approveAskToBuyTransaction(identifier: pending.identifier)
      } else {
        try session.declineAskToBuyTransaction(identifier: pending.identifier)
      }
      let purchases = session.allTransactions().filter { $0.state == .purchased }
      XCTAssertEqual(purchases.map(\.productIdentifier), approve ? [id] : [])
    }
    print("EX05 simulated missing product, pending, decline and approval passed")
  }
}
