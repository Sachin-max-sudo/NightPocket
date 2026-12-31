import Foundation
enum TestFailure:Error {case failed}
final class MemoryPower:LidPowerBackend {
    var state:LidSleepState = .normal;var journal:LidSleepState?;var failWrite=false;var failSave=false
    var operations:[String]=[]
    func read()throws->LidSleepState{state}
    func write(_ value:LidSleepState)throws{if failWrite{throw TestFailure.failed};operations.append("write");state=value}
    func persistPrevious(_ value:LidSleepState)throws{if failSave{throw TestFailure.failed};operations.append("journal");journal=value}
    func previous()throws->LidSleepState?{journal}
    func clearPrevious()throws{operations.append("clear");journal=nil}
}
@main struct Tests {
static func main(){
    let power=MemoryPower();var env=LidEnvironment(onAC:true,batteryPercent:80,thermalSafe:true,helperApproved:true,authenticatedClient:true)
    let lease=ClosedLidLease(power)
    precondition(lease.begin(env,now:10,duration:60));precondition(power.operations==["journal","write"] && power.state == .disabled)
    precondition(!lease.begin(env,now:11,duration:60));lease.heartbeat(env,now:20);lease.check(env,now:41)
    precondition(!lease.active && power.state == .normal && power.journal==nil)
    precondition(lease.begin(env,now:50,duration:60));env.onAC=false;lease.check(env,now:51);precondition(power.state == .disabled);precondition(lease.recover())
    precondition(lease.begin(env,now:51,duration:60));env.batteryPercent=39;lease.check(env,now:52);precondition(power.state == .normal);env.batteryPercent=59;precondition(!lease.begin(env,now:53,duration:60));env.batteryPercent=80;precondition(!lease.begin(env,now:54,duration:1801));precondition(lease.begin(env,now:55,duration:1800));precondition(lease.recover());env.competingOverride=true;precondition(!lease.begin(env,now:56,duration:60));env.competingOverride=false;env.powerKnown=false;precondition(!lease.begin(env,now:57,duration:60));env.powerKnown=true;env.onAC=true;precondition(lease.begin(env,now:60,duration:3600));env.onAC=false;lease.check(env,now:61);precondition(power.state == .normal);env.onAC=true;env.batteryPercent=20;precondition(!lease.begin(env,now:51,duration:60))
    env.batteryPercent=80;env.thermalSafe=false;precondition(!lease.begin(env,now:51,duration:60));env.thermalSafe=true
    env.authenticatedClient=false;precondition(!lease.begin(env,now:51,duration:60));env.authenticatedClient=true
    env.helperApproved=false;precondition(!lease.begin(env,now:51,duration:60));env.helperApproved=true
    precondition(!lease.begin(env,now:51,duration:7201));precondition(!lease.begin(env,now:51,duration:.infinity))
    power.state = .disabled;precondition(!lease.begin(env,now:51,duration:60));power.state = .normal
    power.failSave=true;precondition(!lease.begin(env,now:51,duration:60));precondition(power.state == .normal);power.failSave=false
    precondition(lease.begin(env,now:100,duration:60));power.failWrite=true;precondition(!lease.recover());precondition(power.journal != nil);power.failWrite=false
    let restarted=ClosedLidLease(power);precondition(restarted.recover() && power.state == .normal && power.journal == nil)
    precondition(restarted.begin(env,now:200,duration:30));restarted.heartbeat(env,now:220);restarted.check(env,now:230);precondition(power.state == .normal)
    print("PASS journaling order, AC and optional bounded battery/thermal/auth gates, duplicate/existing override refusal, heartbeat/deadline expiry, failed journal, failed restore retention and service restart recovery")
}
}

