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
    private func endSafely(_ reason:String) {
        let restored=recover()
        status=(restored ? "Restored":status)+" · "+reason
        NSLog("Closed-Lid lease ended: %@",status)
    }
    func heartbeat(_ env:LidEnvironment,now:TimeInterval){
        guard active else{return}
        // Check the OLD heartbeat window and actual override before refreshing.
        check(env,now:now)
        if active {lastHeartbeat=now}
    }
    func check(_ env:LidEnvironment,now:TimeInterval){
        guard let expires,let lastHeartbeat else{return}
        if !now.isFinite || now<lastHeartbeat {endSafely("Clock invalid");return}
        if now>=expires {endSafely("Timer ended");return}
        if now-lastHeartbeat>20 {endSafely("Heartbeat timed out");return}
        if !env.powerKnown {endSafely("Power source unknown");return}
        if env.competingOverride {endSafely("Competing sleep app detected or assertion check unavailable");return}
        if !(40...100).contains(env.batteryPercent) {endSafely("Battery outside safe range");return}
        if !env.thermalSafe {endSafely("Temperature safeguard");return}
        if !env.helperApproved || !env.authenticatedClient {endSafely("Client or approval changed");return}
        if !env.onAC && expires-now>1800 {endSafely("Battery duration exceeds 30 minutes");return}
        // A lease can be authoritative only while the actual override still matches.
        // Never re-apply a setting unexpectedly changed by macOS or another app.
        do {
            if try backend.read() != .disabled {endSafely("Sleep override no longer active")}
        } catch {endSafely("Unable to verify sleep override")}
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

