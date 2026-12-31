import Foundation
// Testable privileged-service policy, deliberately backend-abstracted.
// No real OS setting is changed by this private beta.
enum LidSleepState:Equatable { case normal, disabled }
struct LidEnvironment { var onAC:Bool;var batteryPercent:Int;var thermalSafe:Bool;var helperApproved:Bool;var authenticatedClient:Bool;var powerKnown:Bool=true;var competingOverride:Bool=false }
protocol LidPowerBackend:AnyObject {
    func read() throws -> LidSleepState
    func write(_ value:LidSleepState) throws
    func persistPrevious(_ value:LidSleepState) throws
    func previous() throws -> LidSleepState?
    func clearPrevious() throws
}
final class ClosedLidLease {
    private let backend:LidPowerBackend
    private(set) var expires:TimeInterval?
    private(set) var lastHeartbeat:TimeInterval?
    var active:Bool {expires != nil}
    var status="Inactive"
    init(_ backend:LidPowerBackend){self.backend=backend}
    private func allowed(_ env:LidEnvironment)->Bool {
        env.powerKnown && !env.competingOverride && (40...100).contains(env.batteryPercent) && env.thermalSafe && env.helperApproved && env.authenticatedClient
    }
    @discardableResult func begin(_ env:LidEnvironment,now:TimeInterval,duration:TimeInterval)->Bool {
        guard !active,allowed(env),now.isFinite,duration.isFinite,duration>=15,duration<=7200 else {status="Start conditions not met: check power, battery, temperature and other sleep apps";return false}
        guard env.onAC || (env.batteryPercent>=60 && duration<=1800) else {status="Battery mode: start at 60% or above and choose 1–30 minutes";return false}
        do {
            // Refuse to take ownership of another app's power override or an unresolved prior lease.
            guard try backend.previous() == nil,try backend.read() == .normal else{status="Existing override or recovery journal";return false}
            // Root service must use durable, root-owned journal, committed before the change.
            try backend.persistPrevious(.normal)
            try backend.write(.disabled)
            guard try backend.read() == .disabled else{_ = recover();return false}
            expires=now+duration;lastHeartbeat=now;status="Active";return true
        }catch{_ = recover();status="Start failed; recovery attempted";return false}
    }
    func heartbeat(_ env:LidEnvironment,now:TimeInterval){
        guard active,allowed(env),now.isFinite else{_ = recover();return}
        lastHeartbeat=now;check(env,now:now)
    }
    func check(_ env:LidEnvironment,now:TimeInterval){
        guard let expires,let lastHeartbeat else{return}
        if !allowed(env) || !now.isFinite || now>=expires || (!env.onAC && expires-now>1800) || now-lastHeartbeat>20 || now<lastHeartbeat {_ = recover()}
    }
    @discardableResult func recover()->Bool {
        expires=nil;lastHeartbeat=nil
        do {
            guard let previous=try backend.previous() else{status="Inactive";return true}
            if try backend.read() != previous {try backend.write(previous)}
            guard try backend.read() == previous else{status="RESTORE FAILED: journal retained";return false}
            try backend.clearPrevious();status="Restored";return true
        }catch{status="RESTORE FAILED: journal retained";return false}
    }
}

