import Foundation
final class MockBackend:LidPowerBackend {
    var state:LidSleepState = .normal;var journal:LidSleepState?;var writes=0;var failRead=false
    func read()throws->LidSleepState{if failRead{throw NSError(domain:"mock",code:1)};return state}
    func write(_ value:LidSleepState)throws{writes+=1;state=value}
    func persistPrevious(_ value:LidSleepState)throws{journal=value}
    func previous()throws->LidSleepState?{journal}
    func clearPrevious()throws{journal=nil}
}
@main struct Audit {
static func main(){
    let env=LidEnvironment(onAC:true,batteryPercent:80,thermalSafe:true,helperApproved:true,authenticatedClient:true)
    let backend=MockBackend(), lease:ClosedLidLease
    lease=ClosedLidLease(backend)
    var failures=0
    func check(_ condition:Bool,_ label:String){print((condition ? "PASS ":"FAIL ")+label);if !condition{failures+=1}}
    check(lease.begin(env,now:0,duration:1800),"start 30 minutes")
    backend.state = .normal // an external/OS reset, simulated only
    lease.check(env,now:2)
    check(!lease.active && backend.journal==nil && backend.writes==1 && lease.status.contains("Sleep override no longer active"),"lost override ends lease without re-applying")
    _ = lease.recover()
    check(lease.begin(env,now:20,duration:1800),"second start")
    lease.heartbeat(env,now:42) // last heartbeat age was 22 s
    check(!lease.active && backend.state == .normal && backend.journal==nil && lease.status.contains("Heartbeat timed out"),"late heartbeat cannot revive expired heartbeat window")
    _ = lease.recover()
    check(lease.begin(env,now:50,duration:1800),"third start")
    for t in stride(from:52.0,through:1848.0,by:2.0){lease.heartbeat(env,now:t)}
    check(lease.active,"healthy repeated heartbeat preserves original 30-minute lease")
    lease.heartbeat(env,now:1850)
    check(!lease.active && backend.state == .normal,"original deadline terminates lease")
    check(lease.status.contains("Timer ended"),"deadline reason retained")
    func terminateCase(_ label:String,_ change:(inout LidEnvironment)->Void,_ reason:String){
      var e=env
      check(lease.begin(e,now:2000,duration:60),label+" start")
      change(&e);lease.heartbeat(e,now:2002)
      check(!lease.active && backend.state == .normal && backend.journal==nil && lease.status.contains(reason),label+" fail-safe and reason")
    }
    terminateCase("thermal",{ $0.thermalSafe=false },"Temperature safeguard")
    terminateCase("battery",{ $0.batteryPercent=39 },"Battery outside safe range")
    terminateCase("unknown power",{ $0.powerKnown=false },"Power source unknown")
    terminateCase("competing",{ $0.competingOverride=true },"Competing sleep app")
    terminateCase("authentication",{ $0.authenticatedClient=false },"Client or approval changed")
    check(lease.begin(env,now:2100,duration:60),"verification error start")
    backend.failRead=true;lease.check(env,now:2102)
    check(!lease.active && backend.journal != nil && lease.status.contains("Unable to verify sleep override"),"unreadable override stops, preserves recovery journal")
    backend.failRead=false;check(lease.recover() && backend.state == .normal && backend.journal==nil,"verification error recovery retry")
    exit(failures == 0 ? 0:1)
}}
