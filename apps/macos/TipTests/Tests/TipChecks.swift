import Foundation
import StoreKit
import StoreKitTest
import XCTest

final class TipChecks: XCTestCase {
  @MainActor func testSimulatedTip() async throws {
    let url = try XCTUnwrap(Bundle.module.url(forResource: "Tips", withExtension: "storekit"))
    let session = try SKTestSession(contentsOf: url)
    session.disableDialogs = true
    let id = "org.diskard.Mac.tip.coffee"
    let simulated = try await session.buyProduct(identifier: id)
    XCTAssertEqual(simulated.productID, id)
    XCTAssertEqual(simulated.productType, .consumable)
    XCTAssertEqual(simulated.environment, .xcode)
    await simulated.finish()
    print("EX05 StoreKitTest consumable simulation finished")
  }
}
