import CoreGraphics
import Foundation
import Testing
@testable import EdgeBuddy

@Suite("Motion - weight, momentum and planted feet")
struct MotionTests {
    private let ground = Double(FigureEdgePoses.footL.y)

    private func timeline(_ action: FigureAction, edge: FigureEdge = .top) -> FigureTimeline {
        FigureTimeline(action: action, entrance: nil, reduceMotion: false, edge: edge)
    }

    /// How fast the fastest joint point moves at `time`, grid units per second.
    private func speed(_ timeline: FigureTimeline, at time: Double) -> Double {
        let h = 0.001
        func points(_ time: Double) -> [CGPoint] {
            let s = FigureSkeleton(timeline.joints(at: time))
            return [s.head, s.hip] + s.armL + s.armR + s.legL + s.legR
        }
        return zip(points(time - h), points(time + h)).map { hypot($0.x - $1.x, $0.y - $1.y) }.max()! / (2 * h)
    }

    @Test("Moves on through a flowing keyframe, with the same speed on both sides", arguments: [
        (FigureAction.wave, FigureEdge.top), (.march, .top), (.handstand, .top), (.swing, .bottom), (.pullUp, .bottom), (.sideStretch, .top),
    ])
    func flows(action: FigureAction, edge: FigureEdge) {
        let timeline = timeline(action, edge: edge)
        let h = 1e-5
        var moving = 0
        for key in timeline.keyframes where key.flows {
            #expect(timeline.joints(at: key.time) == key.joints)
            let before = timeline.joints(at: key.time - h), after = timeline.joints(at: key.time + h)
            for joint in [\FigureJoints.armL, \.armR, \.lean, \.x, \.y] where key.limbs.isEmpty {
                let a = (key.joints[keyPath: joint] - before[keyPath: joint]) / h
                let b = (after[keyPath: joint] - key.joints[keyPath: joint]) / h
                #expect(abs(a - b) < 1, "a jerk at \(key.time)")
            }
            if speed(timeline, at: key.time) > 12 { moving += 1 }
        }
        #expect(moving >= 2)
    }

    @Test("Flowing never overshoots the poses")
    func noOvershoot() {
        for action in FigureRepertoire.top {
            let timeline = timeline(action)
            for (a, b) in zip(timeline.keyframes, timeline.keyframes.dropFirst())
            where b.easing == .inOut && b.limbs.isEmpty && !b.flight {
                for u in stride(from: 0.05, to: 1, by: 0.05) {
                    let pose = timeline.joints(at: a.time + (b.time - a.time) * u)
                    for joint in [\FigureJoints.armL, \.elbowL, \.armR, \.elbowR, \.lean, \.tilt, \.x] {
                        let ends = [a.joints[keyPath: joint], b.joints[keyPath: joint]]
                        let value = pose[keyPath: joint]
                        #expect(value >= ends.min()! - 1e-6 && value <= ends.max()! + 1e-6, "\(action) at \(a.time)")
                    }
                }
            }
        }
    }

    @Test("In the air the body follows gravity: the same pull up and down", arguments: [
        FigureAction.jumpingJacks, .celebrate,
    ])
    func flight(action: FigureAction) {
        let timeline = timeline(action)
        var flights = 0
        for (a, b) in zip(timeline.keyframes, timeline.keyframes.dropFirst()) where b.flight {
            flights += 1
            let dt = (b.time - a.time) / 10
            let heights = (0...10).map { (step: Int) -> Double in
                Double(timeline.joints(at: a.time + Double(step) * dt).y)
            }
            let pulls = (1..<10).map { (step: Int) -> Double in
                let before = heights[step] - heights[step - 1]
                let after = heights[step + 1] - heights[step]
                return (after - before) / (dt * dt)
            }
            // Constant, and downward (y grows down).
            let first = pulls[0]
            let tolerance = 1e-3 * first
            #expect(first > 0)
            #expect(pulls.allSatisfy { abs($0 - first) < tolerance })
        }
        #expect(flights >= 4)
    }

    @Test("A standing foot stays where it is: nothing floats, nothing skates", arguments: [
        FigureAction.wave, .sideStretch, .champagne,
    ])
    func plantedFeet(action: FigureAction) {
        let timeline = timeline(action)
        for time in stride(from: 0, through: timeline.duration, by: 1.0 / 120) {
            let s = FigureSkeleton(timeline.joints(at: time))
            let left = s.end(of: .legL), right = s.end(of: .legR)
            // One foot is always on the edge, on its own spot.
            let held = [(left, FigureEdgePoses.footL), (right, FigureEdgePoses.footR)].contains { foot, spot in
                hypot(foot.x - spot.x, foot.y - spot.y) < 0.1
            }
            #expect(held, "\(action) at \(time)")
            #expect(max(left.y, right.y) <= ground + 0.1)
        }
    }

    @Test("March: the standing foot is planted, the other knee comes up level with the hip, the opposite arm leads")
    func march() throws {
        let timeline = timeline(.march)
        for time in stride(from: 0, through: timeline.duration, by: 1.0 / 120) {
            let s = FigureSkeleton(timeline.joints(at: time))
            #expect(abs(max(s.end(of: .legL).y, s.end(of: .legR).y) - ground) < 0.25, "floats at \(time)")
        }
        let poses = FigureEdgePoses.self
        for (pose, up, stands, leads) in [
            (poses.marchNear, FigureLimb.legR, FigureLimb.legL, FigureLimb.armL),
            (poses.marchFar, .legL, .legR, .armR),
        ] {
            let s = FigureSkeleton(pose)
            let knee = up == .legR ? s.legR[1] : s.legL[1]
            #expect(abs(knee.y - s.hip.y) < 3 && knee.x > s.hip.x + 12)
            #expect(s.end(of: leads).x > s.hip.x + 10)
            // Down again on the spot it stood on.
            let stand = FigureSkeleton(poses.sideStand).end(of: stands)
            #expect(hypot(s.end(of: stands).x - stand.x, s.end(of: stands).y - stand.y) < 0.1)
        }
    }

    @Test("Handstand: kicked up the way people do, the hands down before the feet leave, on straight arms")
    func kickUp() throws {
        let timeline = timeline(.handstand)
        let poses = FigureEdgePoses.self
        let down = try #require(timeline.keyframes.first { $0.joints == poses.handstandDown }).time
        let up = try #require(timeline.keyframes.first { $0.joints == poses.handstandOver }).time
        for time in stride(from: 0, through: down, by: 1.0 / 120) {
            let s = FigureSkeleton(timeline.joints(at: time))
            #expect(abs(max(s.end(of: .legL).y, s.end(of: .legR).y) - ground) < 0.25, "feet off at \(time)")
        }
        for time in stride(from: down, through: up, by: 1.0 / 120) {
            let pose = timeline.joints(at: time), s = FigureSkeleton(pose)
            #expect(abs(s.end(of: .armL).y - ground) < 0.25 && abs(s.end(of: .armR).y - ground) < 0.25)
            #expect(abs(pose.elbowL) < 60 && abs(pose.elbowR) < 60, "crouches on bent arms at \(time)")
            // One leg after the other.
            if time > down + 0.1, time < up - 0.2 { #expect(s.end(of: .legR).y < s.end(of: .legL).y - 5) }
        }
    }

    @Test("Seen from the front a bent knee points at the viewer, not out to the side")
    func kneesFold() {
        for action in [FigureAction.jumpingJacks, .celebrate, .flex, .champagne] {
            let timeline = timeline(action)
            for time in stride(from: 0, through: timeline.duration, by: 1.0 / 60) {
                let pose = timeline.joints(at: time)
                guard pose.profile == 0 else { continue }
                let s = FigureSkeleton(pose)
                for leg in [s.legL, s.legR] {
                    let middle = (leg[0].x + leg[2].x) / 2
                    #expect(abs(leg[1].x - middle) < 6, "\(action) at \(time)")
                }
            }
        }
    }

    @Test("Knees take the landings: deeper after touching down than when it touches")
    func landings() {
        for action in [FigureAction.jumpingJacks, .celebrate] {
            let keys = timeline(action).keyframes
            for i in keys.indices.dropLast() where keys[i].flight && !keys[i + 1].flight {
                #expect(keys[i + 1].joints.y > keys[i].joints.y + 1)
            }
        }
    }

    @Test("Swing: a pendulum, lowest and fastest in the middle, higher and still at the ends")
    func pendulum() throws {
        let swing = timeline(.swing, edge: .bottom)
        let poses = FigureEdgePoses.self
        let left = FigureSkeleton(poses.swingFront(1)).hip, right = FigureSkeleton(poses.swingBack(1)).hip
        let bottom = FigureSkeleton(poses.swingThroughFront).hip
        #expect(bottom.y > left.y + 1 && bottom.y > right.y + 1)
        #expect(abs(left.y - right.y) < 4)
        let middle = try #require(swing.keyframes.first { $0.joints == poses.swingThroughFront })
        let end = try #require(swing.keyframes.first { $0.joints == poses.swingFront(1) })
        #expect(speed(swing, at: middle.time) > 60)
        #expect(speed(swing, at: end.time) < 0.3 * speed(swing, at: middle.time))
    }

    @Test("Gets down on one knee at a time: a foot or a knee always carries it", arguments: [
        FigureAction.nap, .wormWalk,
    ])
    func kneeling(action: FigureAction) throws {
        let timeline = timeline(action)
        let kneel = try #require(timeline.keyframes.first { $0.joints == FigureEdgePoses.wormKneel }).time
        for time in stride(from: 0, through: kneel, by: 1.0 / 120) {
            let s = FigureSkeleton(timeline.joints(at: time))
            let lowest = Double((s.legL + s.legR).map(\.y).max()!)
            #expect(abs(lowest - ground) < 1.2, "\(action) hovers at \(time)")
        }
    }

    @Test("Climbing out: never above the edge with both feet in the air")
    func climbOut() {
        let climb = FigureTimeline(action: .rest, entrance: .climb, reduceMotion: false)
        for time in stride(from: 0, through: 1.4, by: 1.0 / 120) {
            let s = FigureSkeleton(climb.joints(at: time))
            #expect(Double(max(s.end(of: .legL).y, s.end(of: .legR).y)) > ground - 0.2, "floats at \(time)")
        }
    }
}
