import XCTest
@testable import FUTTO

final class FUTTOTests: XCTestCase {
    func testWaterReferenceTransitionsAreApproximateVisualModes() {
        XCTAssertEqual(PhysicsEngine.detectPhase(temperature: 273), .solid)
        XCTAssertEqual(PhysicsEngine.detectPhase(temperature: 273.15), .liquid)
        XCTAssertEqual(PhysicsEngine.detectPhase(temperature: 373.1), .liquid)
        XCTAssertEqual(PhysicsEngine.detectPhase(temperature: 373.15), .gas)
    }

    func testQualitativeVisualVelocityIsFiniteAndBounded() {
        XCTAssertEqual(PhysicsEngine.averageSpeed(forTemperature: 0), 0)
        XCTAssertEqual(PhysicsEngine.averageSpeed(forTemperature: .nan), 0)
        XCTAssertEqual(PhysicsEngine.averageSpeed(forTemperature: 300, mass: 0), 0)
        XCTAssertEqual(PhysicsEngine.averageSpeed(forTemperature: 1.41679e32),
                       PhysicsEngine.averageSpeed(forTemperature: 15_000))
        XCTAssertLessThan(PhysicsEngine.averageSpeed(forTemperature: 300, mass: 4),
                          PhysicsEngine.averageSpeed(forTemperature: 300, mass: 1))
    }

    func testAllBundledStageIDsAreStable() {
        let stages = StageDataLoader.loadStages()
        XCTAssertEqual(stages.count, 100)
        XCTAssertEqual(stages.map(\.id), Array(0..<100))
        XCTAssertTrue(stages.allSatisfy { $0.temperature.isFinite && $0.temperature >= 0 })
    }
}
