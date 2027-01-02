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

    func testRecordValidationAndBound() {
        let bad = ExperimentRecord(stageID: -1, initialTemperature: 0, finalTemperature: 1)
        XCTAssertFalse(bad.isValid)
        XCTAssertFalse(ExperimentRecord(stageID: 0, initialTemperature: 0, finalTemperature: .infinity).isValid)
        XCTAssertTrue(ModelTemperature.isValid(Double(ModelTemperature.maximum)))
        XCTAssertFalse(ModelTemperature.isValid(Double(ModelTemperature.maximum) * 2))
        XCTAssertEqual(ModelTemperature.formatted(0), "0")
        XCTAssertTrue(ModelTemperature.formatted(1e-10).contains("e-10"))

        let records = (0..<105).map {
            ExperimentRecord(stageID: 0, initialTemperature: 0, finalTemperature: 100,
                             date: Date(timeIntervalSinceReferenceDate: Double($0)))
        }
        let limited = ExperimentRecord.sanitized(records + [records[104], bad])
        XCTAssertEqual(limited.count, 100)
        XCTAssertEqual(limited.first, records[104])
        XCTAssertEqual(limited.last, records[5])
    }

    func testProgressMigrationRecordsAndReset() throws {
        let suite = "FUTTOTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(1, forKey: "unlockedStageIndex")
        defaults.set(200.0, forKey: "highestTemp")
        let store = PersistenceManager(defaults: defaults)
        XCTAssertEqual(store.unlockedStageIndex, 1)
        let locked = ExperimentRecord(stageID: 4, initialTemperature: 10, finalTemperature: 500)
        XCTAssertFalse(store.saveResult(locked, lastStageID: 99))
        let completed = ExperimentRecord(stageID: 1, initialTemperature: 270, finalTemperature: 300)
        XCTAssertTrue(store.saveResult(completed, lastStageID: 99))
        XCTAssertFalse(store.saveResult(completed, lastStageID: 99))
        XCTAssertEqual(store.highestTemp, 300)
        XCTAssertEqual(store.unlockedStageIndex, 2)
        XCTAssertEqual(PersistenceManager(defaults: defaults).records, [completed])
        store.resetProgress()
        XCTAssertEqual(store.unlockedStageIndex, 0)
        XCTAssertEqual(store.highestTemp, 0)
        XCTAssertTrue(store.records.isEmpty)
        defaults.set(1000, forKey: "unlockedStageIndex")
        XCTAssertEqual(store.unlockedStageIndex, 99)
        defaults.set(Data("broken".utf8), forKey: "experimentRecords.v1")
        XCTAssertTrue(store.records.isEmpty)
    }

    func testControlledSpeedLessonAndRecordCompatibility() throws {
        XCTAssertEqual(SpeedLesson.ratio, 2, accuracy: 0.0001)
        let legacy = ExperimentRecord(stageID: 0, initialTemperature: 0, finalTemperature: 300)
        XCTAssertNil(try JSONDecoder().decode(ExperimentRecord.self, from: JSONEncoder().encode(legacy)).speedPrediction)
        let complete = ExperimentRecord(stageID: 1, initialTemperature: 300, finalTemperature: 1200, speedPrediction: .quadruple)
        let decoded = try JSONDecoder().decode(ExperimentRecord.self, from: JSONEncoder().encode(complete))
        XCTAssertEqual(decoded.speedPrediction, .quadruple)
        XCTAssertTrue(decoded.isValid)
    }

    func testPeakAndSearchAreBackwardCompatible() throws {
        let old = ExperimentRecord(stageID: 0, initialTemperature: 0, finalTemperature: 300)
        XCTAssertNil(try JSONDecoder().decode(ExperimentRecord.self, from: JSONEncoder().encode(old)).peakTemperature)
        XCTAssertEqual(old.knownMaximum, 300)
        let updated = ExperimentRecord(stageID: 1, initialTemperature: 300, finalTemperature: 400, peakTemperature: 600)
        XCTAssertTrue(updated.isValid)
        XCTAssertEqual(updated.knownMaximum, 600)
        XCTAssertFalse(ExperimentRecord(stageID: 1, initialTemperature: 300, finalTemperature: 400, peakTemperature: 350).isValid)
        XCTAssertEqual(ExperimentRecord.matching([old, updated], query: "氷", stageNames: [0: "氷", 1: "水"]), [old])
        XCTAssertEqual(ExperimentRecord.matching([old, updated], query: "2", stageNames: [:]), [updated])
        XCTAssertEqual(ModelTemperature.celsius(273.15), 0, accuracy: 0.0001)
        XCTAssertEqual(ModelTemperature.formattedCelsius(Double(Float(273.15))), "0.00")
        let universe = UniverseManager(particleCount: 0, bounds: CGSize(width: 100, height: 100), temperature: 300)
        universe.setTemperature(1200)
        universe.setTemperature(200)
        XCTAssertEqual(universe.temperature, 200)
        XCTAssertEqual(universe.peakTemperature, 1200)
    }

    func testObservationNotesAreBoundedAndBackwardCompatible() throws {
        let legacy = ExperimentRecord(stageID: 0, initialTemperature: 0, finalTemperature: 300)
        XCTAssertNil(try JSONDecoder().decode(ExperimentRecord.self, from: JSONEncoder().encode(legacy)).observationNote)
        XCTAssertNil(ExperimentRecord.normalizedNote("   "))
        // A tap can position the cursor at either boundary; only outer whitespace is removed.
        XCTAssertEqual(ExperimentRecord.normalizedNote(" revisedFixture newer"), "revisedFixture newer")
        XCTAssertEqual(ExperimentRecord.normalizedNote("Fixture newer revised "), "Fixture newer revised")
        XCTAssertEqual(ExperimentRecord.normalizedNote("Fixture revised newer"), "Fixture revised newer")
        XCTAssertEqual(ExperimentRecord.normalizedNote("  動きが速くなった。  "), "動きが速くなった。")
        let updated = ExperimentRecord(stageID: 1, initialTemperature: 300, finalTemperature: 600,
                                       observationNote: String(repeating: "粒", count: 250))
        XCTAssertEqual(updated.observationNote?.count, ExperimentRecord.noteLimit)
        XCTAssertTrue(updated.isValid)
        XCTAssertEqual(try JSONDecoder().decode(ExperimentRecord.self, from: JSONEncoder().encode(updated)), updated)
    }

    func testScreenSpeedHistogramBoundariesAndEmpty() {
        let snapshot = SpeedSnapshot(temperature: 300, motionEnabled: false,
                                     speeds: [0, 9.9, 10, 19.9, 20, 39.9, 40, 79.9, 80, 200, .nan, .infinity, -1])
        XCTAssertEqual(snapshot.bins, [2, 2, 2, 2, 2])
        XCTAssertEqual(snapshot.count, 10)
        XCTAssertEqual(snapshot.omitted, 3)
        XCTAssertEqual(snapshot.fraction(in: 4), 0.2, accuracy: 0.0001)
        XCTAssertEqual(snapshot.target, PhysicsEngine.averageSpeed(forTemperature: 300))
        XCTAssertEqual(snapshot.fraction(in: -1), 0)
        let empty = SpeedSnapshot(temperature: 0, motionEnabled: true, speeds: [])
        XCTAssertNil(empty.average)
        XCTAssertEqual(empty.bins.reduce(0, +), 0)
        XCTAssertEqual(empty.fraction(in: 0), 0)
    }

    func testMotionToggleDoesNotChangeConfiguredTemperature() {
        let universe = UniverseManager(particleCount: 0, bounds: CGSize(width: 100, height: 100), temperature: 300)
        universe.setMotionEnabled(false)
        XCTAssertFalse(universe.speedSnapshot().motionEnabled)
        XCTAssertEqual(universe.temperature, 300)
        XCTAssertEqual(universe.peakTemperature, 300)
        universe.setMotionEnabled(true)
        XCTAssertTrue(universe.motionEnabled)
    }

    func testTemperatureTracePreservesEndpointsAndBounds() throws {
        var trace = TemperatureTrace(initialTemperature: 300)
        for i in 1...140 { trace.append(seconds: Double(i), kelvin: 300 + Double(i)) }
        trace.append(seconds: 141, kelvin: 400)
        XCTAssertEqual(trace.samples.count, 120)
        XCTAssertEqual(trace.samples.first, TemperatureSample(seconds: 0, kelvin: 300))
        XCTAssertEqual(trace.samples.last, TemperatureSample(seconds: 141, kelvin: 400))
        XCTAssertTrue(trace.truncated)
        trace.append(seconds: 140, kelvin: 100)
        trace.append(seconds: 142, kelvin: .nan)
        XCTAssertEqual(trace.samples.last?.kelvin, 400)
        XCTAssertTrue(trace.isValid(initial: 300, final: 400, peak: 440))
        XCTAssertFalse(trace.isValid(initial: 0, final: 400, peak: 440))
        XCTAssertFalse(trace.isValid(initial: 300, final: 400, peak: 410))
        let record = ExperimentRecord(stageID: 1, initialTemperature: 300, finalTemperature: 400,
                                      peakTemperature: 440, temperatureTrace: trace)
        XCTAssertEqual(try JSONDecoder().decode(ExperimentRecord.self, from: JSONEncoder().encode(record)), record)
        XCTAssertTrue(record.isValid)
        let old = ExperimentRecord(stageID: 1, initialTemperature: 300, finalTemperature: 400)
        XCTAssertNil(try JSONDecoder().decode(ExperimentRecord.self, from: JSONEncoder().encode(old)).temperatureTrace)
    }

    func testPhaseLessonDiagramsAndQuestions() {
        for arrangement in ParticleArrangement.allCases {
            XCTAssertEqual(arrangement.positions.count, 12)
            XCTAssertTrue(arrangement.positions.allSatisfy { point in
                (0...1).contains(point.x) && (0...1).contains(point.y)
            })
        }
        XCTAssertEqual(Set(PhaseQuestion.all.map(\.id)).count, PhaseQuestion.all.count)
        for question in PhaseQuestion.all {
            XCTAssertTrue(question.choices.indices.contains(question.answer))
            XCTAssertTrue(question.isCorrect(question.answer))
            XCTAssertFalse(question.isCorrect(-1))
            XCTAssertEqual(question.choices.indices.filter { question.isCorrect($0) }.count, 1)
        }
    }

    func testPlasmaSchematicChargeAndLegend() {
        XCTAssertEqual(PlasmaSchematic.marks.count, 12)
        for symbol in PlasmaSymbol.allCases {
            XCTAssertEqual(PlasmaSchematic.count(symbol), 4)
        }
        XCTAssertEqual(PlasmaSymbol.neutral.charge, 0)
        XCTAssertEqual(PlasmaSymbol.ion.charge, 1)
        XCTAssertEqual(PlasmaSymbol.electron.charge, -1)
        XCTAssertEqual(PlasmaSchematic.netCharge, 0)
        XCTAssertTrue(PlasmaSchematic.marks.allSatisfy {
            (0.1...0.9).contains($0.position.x) && (0.1...0.9).contains($0.position.y)
        })
        XCTAssertEqual(Set(PlasmaSymbol.allCases.map(\.glyph)).count, 3)
        XCTAssertEqual(PhaseQuestion.all.first(where: { $0.id == 4 })?.answer, 1)
    }

    func testPhaseQuizSingleAnswerAndFeedback() throws {
        var quiz = PhaseQuizSession()
        XCTAssertEqual(PhaseQuestion.all.count, 8)
        XCTAssertFalse(quiz.advance())
        XCTAssertFalse(quiz.answer(-1))
        for question in PhaseQuestion.all {
            XCTAssertEqual(quiz.current?.id, question.id)
            XCTAssertEqual(question.feedback.count, question.choices.count)
            XCTAssertEqual(Set(question.feedback).count, question.choices.count)
            XCTAssertTrue(question.feedback.allSatisfy { !$0.isEmpty })
            XCTAssertNil(question.feedback(for: -1))
            let wrong = try XCTUnwrap(question.choices.indices.first(where: { !question.isCorrect($0) }))
            let choice = question.id == 0 ? wrong : question.answer
            XCTAssertTrue(quiz.answer(choice))
            XCTAssertFalse(quiz.answer(question.answer))
            XCTAssertEqual(quiz.selected, choice)
            XCTAssertTrue(quiz.advance())
        }
        XCTAssertTrue(quiz.isComplete)
        XCTAssertEqual(quiz.correctCount, 7)
        XCTAssertEqual(quiz.missedQuestions.map(\.id), [0])
        XCTAssertFalse(quiz.advance())
        XCTAssertFalse(quiz.answer(0))
        quiz.restart()
        XCTAssertEqual(quiz.index, 0)
        XCTAssertTrue(quiz.responses.isEmpty)
        XCTAssertNil(quiz.selected)
    }

    func testPracticeDoesNotModifyUnlockedStagesOrHistory() {
        let state = AppState()
        let oldProgress = PersistenceManager.shared.unlockedStageIndex
        let oldRecords = PersistenceManager.shared.records
        XCTAssertEqual(Set(PracticeScenario.allCases.map(\.id)).count, 3)
        for scenario in PracticeScenario.allCases {
            state.startPractice(scenario)
            XCTAssertEqual(state.activePractice, scenario)
            XCTAssertEqual(scenario.startingTemperature, scenario == .phase ? 260 : 300)
            state.finishSimulation(finalTemp: Double(scenario.startingTemperature))
            XCTAssertEqual(state.currentScreen, .result)
            XCTAssertEqual(state.lastRecord?.initialTemperature, Double(scenario.startingTemperature))
            XCTAssertEqual(PersistenceManager.shared.unlockedStageIndex, oldProgress)
            XCTAssertEqual(PersistenceManager.shared.records, oldRecords)
            state.backToMap()
            XCTAssertNil(state.activePractice)
            XCTAssertEqual(state.currentScreen, .map)
        }
    }

    func testGuidedSpeedPracticeRequiresControlledConditionsAndReflection() {
        var guide = GuidedSpeedPractice()
        let low = SpeedSnapshot(temperature: 300, motionEnabled: false, speeds: [5, 10])
        let high = SpeedSnapshot(temperature: 1200, motionEnabled: false, speeds: [10, 20])
        XCTAssertFalse(guide.capture(low, highTemperature: false))
        guide.prediction = .quadruple
        guide.prepareLow()
        XCTAssertFalse(guide.capture(high, highTemperature: false))
        XCTAssertFalse(guide.capture(SpeedSnapshot(temperature: 300, motionEnabled: true, speeds: [5,10]), highTemperature: false))
        XCTAssertTrue(guide.capture(low, highTemperature: false))
        guide.prepareHigh()
        XCTAssertFalse(guide.capture(SpeedSnapshot(temperature: 1200, motionEnabled: false, speeds: [10]), highTemperature: true))
        XCTAssertTrue(guide.capture(high, highTemperature: true))
        XCTAssertTrue(guide.completed)
        XCTAssertNil(guide.reflectionNote)
        guide.reflection = "4倍ではなく約2倍"
        guide.question = "質量を変えるとどうなる？"
        XCTAssertTrue(guide.reflectionNote?.contains("次の疑問") == true)
        XCTAssertEqual(SpeedLesson.ratio, 2, accuracy: 0.0001)
    }

    func testGuidedPhasePracticeRequiresOrderedConditionsAndReflection() {
        var guide = GuidedPhasePractice()
        XCTAssertFalse(guide.capture(temperature: 260, motionEnabled: false, displayedPhase: .solid))
        guide.predict(temperatureAlone: true)
        guide.prepare()
        XCTAssertFalse(guide.capture(temperature: 300, motionEnabled: false, displayedPhase: .liquid))
        XCTAssertFalse(guide.capture(temperature: 260, motionEnabled: true, displayedPhase: .solid))
        XCTAssertTrue(guide.capture(temperature: 260, motionEnabled: false, displayedPhase: .solid))
        XCTAssertFalse(guide.capture(temperature: 300, motionEnabled: false, displayedPhase: .liquid))
        for index in 1..<3 {
            guide.prepare()
            let temp = GuidedPhasePractice.referenceTemperatures[index]
            let phase = PhysicsEngine.detectPhase(temperature: temp)
            XCTAssertTrue(guide.capture(temperature: temp, motionEnabled: false, displayedPhase: phase))
        }
        XCTAssertTrue(guide.completed)
        XCTAssertNil(guide.reflectionNote)
        guide.reflection = "画面は演出の切り替え"
        guide.question = "圧力を変えると沸点は？"
        XCTAssertTrue(guide.reflectionNote?.contains("次の疑問") == true)
    }

    func testGuidedDistributionRequiresSameConditionsAndIndependentCaptures() {
        var guide = GuidedDistributionPractice()
        let first = SpeedSnapshot(temperature: 300, motionEnabled: false, speeds: [3, 12, 21])
        let second = SpeedSnapshot(temperature: 300, motionEnabled: false, speeds: [5, 15, 25])
        XCTAssertFalse(guide.capture(first))
        guide.predict(identical: true)
        guide.prepare()
        XCTAssertFalse(guide.capture(SpeedSnapshot(temperature: 1200, motionEnabled: false, speeds: [3,12,21])))
        XCTAssertTrue(guide.capture(first))
        XCTAssertFalse(guide.capture(second))
        guide.prepare()
        XCTAssertFalse(guide.capture(first))
        XCTAssertFalse(guide.capture(SpeedSnapshot(temperature: 300, motionEnabled: false, speeds: [3,12])))
        XCTAssertFalse(guide.capture(SpeedSnapshot(temperature: 300, motionEnabled: true, speeds: [3,12,21])))
        XCTAssertTrue(guide.capture(second))
        XCTAssertTrue(guide.completed)
        XCTAssertEqual(first.bins, second.bins) // Similar binned observations are allowed.
        XCTAssertNil(guide.reflectionNote)
        guide.reflection = "分布にばらつき"
        guide.question = "観察回数を増やしたら？"
        XCTAssertTrue(guide.reflectionNote?.contains("次の疑問") == true)
    }

    func testParticleCollisionConservesModelMomentumAndEnergy() {
        var a = ParticleState(position: SIMD2(20,20), velocity: SIMD2(4,0), radius: 5, mass: 1)
        var b = ParticleState(position: SIMD2(29,20), velocity: SIMD2(-2,0), radius: 5, mass: 2)
        let momentum = a.mass * a.velocity.x + b.mass * b.velocity.x
        let energy = a.kineticEnergy + b.kineticEnergy
        XCTAssertTrue(PhysicsEngine.handleParticleCollision(&a, &b, currentTime: 1, playsSound: false))
        XCTAssertEqual(a.mass * a.velocity.x + b.mass * b.velocity.x, momentum, accuracy: 0.0001)
        XCTAssertEqual(a.kineticEnergy + b.kineticEnergy, energy, accuracy: 0.0001)
        XCTAssertGreaterThanOrEqual(b.position.x - a.position.x, 10)
    }

    func testOverlapRepairDoesNotInventAnImpulse() {
        var a = ParticleState(position: SIMD2(20,20), velocity: SIMD2(-3,0), radius: 5)
        var b = ParticleState(position: SIMD2(28,20), velocity: SIMD2(2,0), radius: 5)
        XCTAssertFalse(PhysicsEngine.handleParticleCollision(&a, &b, currentTime: 1, playsSound: false))
        XCTAssertEqual(a.velocity.x, -3)
        XCTAssertEqual(b.velocity.x, 2)
        XCTAssertGreaterThanOrEqual(b.position.x - a.position.x, 10)
        b.position = a.position
        XCTAssertFalse(PhysicsEngine.handleParticleCollision(&a, &b, currentTime: 2, playsSound: false))
        XCTAssertGreaterThanOrEqual(b.position.x - a.position.x, 10)
        XCTAssertTrue(a.position.x.isFinite && b.position.x.isFinite)
    }

    func testWallContainmentHandlesNarrowCanvasAndOutwardImpact() {
        var particle = ParticleState(position: SIMD2(-4,20), velocity: SIMD2(-3,0), radius: 5)
        XCTAssertTrue(PhysicsEngine.handleWallCollision(particle: &particle, bounds: SIMD2(100,100), currentTime: 1, playsSound: false))
        XCTAssertEqual(particle.position.x, 5)
        XCTAssertEqual(particle.velocity.x, 3)
        particle.position.x = -4
        XCTAssertFalse(PhysicsEngine.handleWallCollision(particle: &particle, bounds: SIMD2(100,100), currentTime: 2, playsSound: false))
        XCTAssertEqual(particle.position.x, 5)
        XCTAssertFalse(PhysicsEngine.handleWallCollision(particle: &particle, bounds: SIMD2(6,100), currentTime: 3, playsSound: false))
        XCTAssertEqual(particle.position.x, 3)
        XCTAssertEqual(particle.velocity.x, 0)
    }

    func testObservationParticleCountsRetainTemperatureAndPeak() {
        let universe = UniverseManager(particleCount: 100, bounds: CGSize(width: 400, height: 600), temperature: 300)
        universe.setTemperature(1200)
        universe.setTemperature(300)
        for count in ObservationParticleCount.allCases {
            universe.reset(particleCount: count.rawValue)
            XCTAssertEqual(universe.particleCount, count.rawValue)
            XCTAssertEqual(universe.temperature, 300)
            XCTAssertEqual(universe.peakTemperature, 1200)
            XCTAssertTrue(universe.particles.allSatisfy { $0.mass == 1 && $0.speed.isFinite })
        }
        XCTAssertTrue(ObservationDisplay().clearParticles)
        XCTAssertFalse(ObservationDisplay().grid)
    }

    func testFeedbackRequestRateAndHapticPreference() throws {
        var limiter = FeedbackRateLimiter(minimumInterval: 0.5)
        XCTAssertTrue(limiter.allow(at: 10))
        XCTAssertFalse(limiter.allow(at: 10.49))
        XCTAssertFalse(limiter.allow(at: .nan))
        XCTAssertTrue(limiter.allow(at: 10.5))
        XCTAssertFalse(limiter.allow(at: 10.4))
        limiter.reset()
        XCTAssertTrue(limiter.allow(at: 11))
        let suite = "FUTTOTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        XCTAssertTrue(HapticPreference.enabled(in: defaults))
        defaults.set(false, forKey: HapticPreference.key)
        XCTAssertFalse(HapticPreference.enabled(in: defaults))
        defaults.set(true, forKey: HapticPreference.key)
        XCTAssertTrue(HapticPreference.enabled(in: defaults))
    }

    func testHistoryEditAndDeletePreserveProgressAndOtherRecords() throws {
        let suite = "FUTTOTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = PersistenceManager(defaults: defaults)
        var trace = TemperatureTrace(initialTemperature: 300)
        trace.append(seconds: 1, kelvin: 600)
        let first = ExperimentRecord(stageID: 0, initialTemperature: 300, finalTemperature: 600,
                                     speedPrediction: .double, peakTemperature: 600,
                                     observationNote: "before", temperatureTrace: trace)
        let second = ExperimentRecord(stageID: 1, initialTemperature: 300, finalTemperature: 400)
        XCTAssertTrue(store.saveResult(first, lastStageID: 99))
        XCTAssertTrue(store.saveResult(second, lastStageID: 99))
        let progress = store.unlockedStageIndex
        let highest = store.highestTemp
        XCTAssertTrue(store.updateObservationNote(id: first.id, note: " after "))
        let updated = try XCTUnwrap(store.records.first(where: { $0.id == first.id }))
        XCTAssertEqual(updated, first.replacingObservationNote("after"))
        XCTAssertTrue(store.updateObservationNote(id: first.id, note: " "))
        XCTAssertNil(store.records.first(where: { $0.id == first.id })?.observationNote)
        XCTAssertFalse(store.updateObservationNote(id: UUID(), note: "missing"))
        XCTAssertTrue(store.deleteRecord(id: first.id))
        XCTAssertFalse(store.deleteRecord(id: first.id))
        XCTAssertEqual(store.records, [second])
        XCTAssertEqual(store.unlockedStageIndex, progress)
        XCTAssertEqual(store.highestTemp, highest)
        XCTAssertEqual(PersistenceManager(defaults: defaults).records, [second])
    }
    func testHistoryTemperatureDateAndNoteFilters() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: 1, day: 10, hour: 12)))
        func record(_ temp: Double, days: Int, note: String? = nil) -> ExperimentRecord {
            ExperimentRecord(stageID: 0, initialTemperature: 0, finalTemperature: temp,
                             date: calendar.date(byAdding: .day, value: days, to: now)!, observationNote: note)
        }
        let future = record(1200, days: 1)
        let a = record(300, days: 0, note: "粒子の観察")
        let b = record(1000, days: -6)
        let c = record(299.99, days: -7)
        let d = record(999.99, days: -29, note: "粒子")
        let e = record(1200, days: -30)
        let records = [future, a, b, c, d, e]
        func matching(_ temperature: HistoryTemperatureFilter, _ date: HistoryDateFilter,
                      _ query: String = "") -> [ExperimentRecord] {
            HistoryFilter(temperature: temperature, date: date)
                .matching(records, query: query, stageNames: [0: "氷"], now: now, calendar: calendar)
        }
        XCTAssertEqual(matching(.all, .all), records)
        XCTAssertEqual(matching(.below300, .all), [c])
        XCTAssertEqual(matching(.from300, .all), [a, d])
        XCTAssertEqual(matching(.from1000, .all), [future, b, e])
        XCTAssertEqual(matching(.all, .today), [a])
        XCTAssertEqual(matching(.all, .last7), [a, b])
        XCTAssertEqual(matching(.all, .last30), [a, b, c, d])
        XCTAssertEqual(matching(.from300, .last30, "粒子"), [a, d])
        XCTAssertEqual(matching(.all, .last7, "氷"), [a, b])
        XCTAssertEqual(matching(.all, .last7, "不一致"), [])
    }

    func testStageContinuationOnlyAdjacentAndSaved() {
        let record = ExperimentRecord(stageID: 2, initialTemperature: 2.17, finalTemperature: 2.17)
        let ids: Set<Int> = [0, 1, 2, 3, 4, 99]
        XCTAssertEqual(StageContinuation.nextID(after: record, saved: true, practice: false, unlockedThrough: 4, bundledIDs: ids), 3)
        XCTAssertNil(StageContinuation.nextID(after: record, saved: false, practice: false, unlockedThrough: 4, bundledIDs: ids))
        XCTAssertNil(StageContinuation.nextID(after: record, saved: true, practice: true, unlockedThrough: 4, bundledIDs: ids))
        XCTAssertNil(StageContinuation.nextID(after: record, saved: true, practice: false, unlockedThrough: 2, bundledIDs: ids))
        XCTAssertNil(StageContinuation.nextID(after: record, saved: true, practice: false, unlockedThrough: 4, bundledIDs: [2, 4]))
        let last = ExperimentRecord(stageID: 99, initialTemperature: 300, finalTemperature: 300)
        XCTAssertNil(StageContinuation.nextID(after: last, saved: true, practice: false, unlockedThrough: 99, bundledIDs: ids))
    }

    func testHistoryExportCSVAndJSONPreserveBoundedSnapshot() throws {
        let date = Date(timeIntervalSinceReferenceDate: 12345.125)
        var trace = TemperatureTrace(initialTemperature: 300)
        trace.append(seconds: 1, kelvin: 600)
        let first = ExperimentRecord(stageID: 2, initialTemperature: 300, finalTemperature: 600,
            date: date, speedPrediction: .double, peakTemperature: 600,
            observationNote: "=SUM(1,2)\n日本語\"引用\"", temperatureTrace: trace)
        let legacy = ExperimentRecord(stageID: 0, initialTemperature: 0, finalTemperature: 300, date: date)
        let snapshot = [first, legacy]
        let names = [2: "実験, A", 0: "氷", 99: "対象外"]
        let json = try HistoryExport.data(snapshot, stageNames: names, format: .json)
        let decoded = try JSONDecoder().decode(HistoryExportEnvelope.self, from: json)
        XCTAssertEqual(decoded.records, snapshot)
        XCTAssertEqual(decoded.schemaVersion, 1)
        XCTAssertEqual(decoded.temperatureUnit, "K")
        XCTAssertEqual(decoded.recordKind, HistoryExport.recordKind)
        XCTAssertEqual(decoded.stageNames, ["2": "実験, A", "0": "氷"])
        let csv = try XCTUnwrap(String(data: HistoryExport.data(snapshot, stageNames: names, format: .csv), encoding: .utf8))
        XCTAssertTrue(csv.contains("peak_configured_K"))
        XCTAssertTrue(csv.contains("\"実験, A\""))
        XCTAssertTrue(csv.contains("\"'=SUM(1,2)\n日本語\"\"引用\"\"\""))
        XCTAssertTrue(csv.contains("\"300.0\",\"600.0\",\"600.0\",\"double\""))
        XCTAssertTrue(csv.contains("\"0.0\",\"300.0\",\"\",\"\",\"\",\"\",\"\""))
        XCTAssertTrue(csv.hasSuffix("\r\n"))
        XCTAssertThrowsError(try HistoryExport.data([], stageNames: names, format: .csv))
        XCTAssertThrowsError(try HistoryExport.data([first, first], stageNames: names, format: .json))
        XCTAssertThrowsError(try HistoryExport.data([ExperimentRecord(stageID: 0, initialTemperature: 0, finalTemperature: -.infinity)], stageNames: names, format: .json))
    }

}
