import CoreGraphics
import Foundation

/// Poses seen from the side: the march, the kick up to a handstand and the
/// swing. People move forward and back in these, so from the front they would
/// only read as limbs sticking out sideways. The figure faces right; `R` is
/// the near side, `L` the far one.
extension FigureEdgePoses {
    /// In profile with the hip at `x`, `height` above the edge.
    private static func side(
        x: Double, height: Double, lean: Double, tilt: Double = 0, _ change: (inout FigureJoints) -> Void = { _ in }
    ) -> FigureJoints {
        FigureJoints.rest.with {
            $0.profile = 1; $0.x = x - 50; $0.y = groundY - height - 70; $0.lean = lean; $0.tilt = tilt
            change(&$0)
        }
    }

    private static func onEdge(_ x: Double) -> CGPoint { CGPoint(x: x, y: groundY) }

    /// Turning sideways: the far foot pivots, the near one steps, knees forward.
    static let sideShuffle = LimbPaths(
        legL: LimbPath(bend: -1, folds: true),
        legR: LimbPath(lift: CGVector(dx: 0, dy: -2), bend: -1, folds: true)
    )
    /// Where the feet stand sideways: the far one turns on the spot it stood
    /// on (`footL`), the near one steps in next to it.
    private static let farX = Double(footL.x), nearX = Double(footL.x) - 2
    /// Standing sideways over the far foot, relaxed, the arms by the sides.
    static let sideStand = side(x: farX - 1, height: 33.4, lean: 1) {
        $0.armL = 4; $0.elbowL = 22; $0.armR = -4; $0.elbowR = 22
    }
    .placing(.legL, at: onEdge(farX), bend: -1).placing(.legR, at: onEdge(nearX), bend: -1)

    // MARK: The march

    /// The near knee up, the far arm forward.
    static let marchNear = side(x: farX - 0.4, height: 33.9, lean: -1) {
        $0.legR = 86; $0.kneeR = -88
        $0.armL = 42; $0.elbowL = 72; $0.armR = -34; $0.elbowR = 40
    }.placing(.legL, at: onEdge(farX), bend: -1)
    /// The far knee up, the near arm forward.
    static let marchFar = side(x: farX - 1.6, height: 33.9, lean: -1) {
        $0.legL = 86; $0.kneeL = -88
        $0.armR = 42; $0.elbowR = 72; $0.armL = -34; $0.elbowL = 40
    }.placing(.legR, at: onEdge(nearX), bend: -1)
    static let marchOnFar = LimbPaths(legL: LimbPath(bend: -1))
    static let marchOnNear = LimbPaths(legR: LimbPath(bend: -1))

    // MARK: The handstand

    private static let handL = onEdge(77.6), handR = onEdge(80.8)
    /// The front (far) foot in the lunge, and where the back one stays.
    private static let frontFoot = onEdge(51), backFoot = onEdge(32)

    /// On straight arms: the hands planted, the arms leaning back from them
    /// by `arms`, the torso at `lean`. The hip follows from both.
    private static func onHands(
        arms: Double, lean: Double, tilt: Double, _ change: (inout FigureJoints) -> Void
    ) -> FigureJoints {
        let a = arms * .pi / 180, b = lean * .pi / 180
        let shoulder = CGPoint(x: Double(handL.x + handR.x) / 2 - 28.1 * sin(a), y: 28.1 * cos(a))
        return side(x: Double(shoulder.x) - 22 * sin(b), height: Double(shoulder.y) - 22 * cos(b), lean: lean, tilt: tilt) {
            $0.armL = 180 - arms; $0.armR = 180 - arms
            change(&$0)
        }
        .placing(.armL, at: handL, bend: 1).placing(.armR, at: handR, bend: 1)
    }

    /// Arms up by the ears, stretched, the far foot about to step.
    static let handstandReach = side(x: 40.5, height: 32.6, lean: -3, tilt: 2) {
        $0.armL = 172; $0.elbowL = 6; $0.armR = 176; $0.elbowR = 6
    }
    .placing(.legL, at: onEdge(farX), bend: -1).placing(.legR, at: backFoot, bend: -1)
    /// A long step: the front knee bent, the back leg and the body in one
    /// line up to the hands.
    static let handstandLunge = side(x: 46, height: 29.5, lean: 32, tilt: 2) {
        $0.armL = 172; $0.elbowL = 6; $0.armR = 176; $0.elbowR = 6
    }
    .placing(.legL, at: frontFoot, bend: -1).placing(.legR, at: backFoot, bend: -1)
    /// The hands reach the edge, arms straight, the hip over the front
    /// foot, the back leg already up level behind.
    static let handstandDown = onHands(arms: 31, lean: 112, tilt: -8) { $0.legR = -90; $0.kneeR = -3 }
        .placing(.legL, at: frontFoot, bend: -1)
    /// The back leg swung up, the front foot just off the edge.
    static let handstandKick = onHands(arms: 19, lean: 142, tilt: -6) {
        $0.legR = -146; $0.kneeR = -3; $0.legL = -24; $0.kneeL = -26
    }
    /// The hip nearly over the hands, the back leg up, the other following.
    static let handstandRise = onHands(arms: 6, lean: 169, tilt: -7) {
        $0.legR = -183; $0.kneeR = -2; $0.legL = -110; $0.kneeL = -32
    }
    /// Balanced on straight arms, the legs split like scissors, the eyes on
    /// the hands (in one line it would read as a stick).
    static let handstand = handstandBalance(0)
    /// A hair past the balance as the second leg arrives.
    static let handstandOver = handstandBalance(0.6)
    /// The balance off by `tip` (+ = the feet falling over forward): the
    /// hands hold, the hip leans out and back, the legs open and close.
    static func handstandBalance(_ tip: Double) -> FigureJoints {
        onHands(arms: 3 - 2 * tip, lean: 176 + 5 * tip, tilt: -9 - 2 * tip) {
            $0.legR = -200 - 7 * tip; $0.kneeR = -4; $0.legL = -152 - 9 * tip; $0.kneeL = -22 + 8 * tip
        }
    }
    /// The step forward (and back): the front foot travels, the back one
    /// stays on its toes.
    static let handstandStep = LimbPaths(
        legL: LimbPath(lift: CGVector(dx: 0, dy: -5), bend: -1), legR: LimbPath(bend: -1)
    )
    /// Tipping over the planted front foot, the back leg free.
    static let handstandPlant = LimbPaths(legL: LimbPath(bend: -1))

    // MARK: The swing

    /// The hands close together under the edge.
    private static let swingGripL = CGPoint(x: 47.5, y: gripL.y), swingGripR = CGPoint(x: 52.5, y: gripR.y)
    static let swingGrips = LimbPaths(armL: LimbPath(bend: 1), armR: LimbPath(bend: 1))
    /// One hand at a time moves over, the other one holds.
    static let swingRegripNear = LimbPaths(
        armL: LimbPath(bend: -1), armR: LimbPath(lift: CGVector(dx: 0, dy: 2.5), bend: 1)
    )
    static let swingRegripFar = LimbPaths(
        armL: LimbPath(lift: CGVector(dx: 0, dy: 2.5), bend: -1), armR: LimbPath(bend: 1)
    )

    /// Hanging in profile: the arms at `arms`, the torso at `body`, the
    /// thighs at `legs` (all + = forward), the knees bent back by `knees`.
    private static func swinging(arms: Double, body: Double, legs: Double, knees: Double) -> FigureJoints {
        let a = arms * .pi / 180, b = body * .pi / 180
        // Both hands grip: the arms reach just short of their length.
        let drop = 28.4
        return FigureJoints.rest.with {
            $0.profile = 1; $0.lean = -body; $0.tilt = body * 0.35
            $0.armL = -180; $0.armR = -180
            $0.x = drop * sin(a) + 22 * sin(b)
            $0.y = gripL.y + drop * cos(a) + 22 * cos(b) - 70
            $0.legR = legs; $0.legL = legs + 3; $0.kneeR = -knees; $0.kneeL = -knees - 2
        }
        .placing(.armL, at: swingGripL, bend: 1).placing(.armR, at: swingGripR, bend: 1)
    }
    static let swingHang = swinging(arms: 0, body: 0, legs: 0, knees: 4)
    /// Half turned, the near hand already moved.
    static let swingTurn = hang.with {
        $0.profile = 0.5; $0.legL = -1; $0.legR = 1; $0.kneeL = -2; $0.kneeR = -2
    }.placing(.armL, at: gripL, bend: -1).placing(.armR, at: swingGripR, bend: 1)
    /// Knees drawn up in front to get going.
    static let swingPump = swinging(arms: 5, body: 3, legs: 40, knees: 48)
    /// The front end: the hip bent, the legs thrown up ahead.
    static func swingFront(_ size: Double) -> FigureJoints {
        swinging(arms: 25 * size, body: 20 * size, legs: 50 * size, knees: 8)
    }
    /// The back end: arched, the shins trailing behind.
    static func swingBack(_ size: Double) -> FigureJoints {
        swinging(arms: -24 * size, body: -25 * size, legs: -34 * size, knees: 8 + 20 * size)
    }
    /// Through the bottom on the way forward: the legs still behind.
    static let swingThroughFront = swinging(arms: 0, body: -5, legs: -12, knees: 24)
    /// Through the bottom on the way back: the legs still ahead.
    static let swingThroughBack = swinging(arms: 0, body: 4, legs: 14, knees: 6)
}
