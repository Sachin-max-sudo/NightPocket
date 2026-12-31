import Foundation
import AppKit

// Client is deliberately trial-only. The signed root helper independently
// enforces AC/battery/thermal gates, journal ownership, heartbeat and expiry.
@MainActor final class SupervisedLidTrial {
    static let duration=30
    static func validLinkedDuration(_ seconds:Int)->Bool {(60...7200).contains(seconds)}
    var onChange:(Bool,String)->Void={_,_ in}
    private var connection:NSXPCConnection?
    private var timer:Timer?
    private var token=UUID()
    private var deadline:TimeInterval?
    private var ending=false
    var inProgress:Bool {connection != nil}
    var confirmedActive:Bool {connection != nil && !ending && remaining>0}
    var remaining:TimeInterval {max(0,(deadline ?? 0)-ProcessInfo.processInfo.systemUptime)}
    private func report(_ line:String){onChange(confirmedActive,line)}
    private static func authenticatedConnection()->NSXPCConnection {
        let c=NSXPCConnection(machServiceName:LidHelperPolicy.service,options:.privileged)
        c.remoteObjectInterface=NSXPCInterface(with:ClosedLidServiceProtocol.self)
        c.setCodeSigningRequirement(LidHelperPolicy.helperRequirement)
        return c
    }
    private func finish(_ id:UUID,_ message:String){
        guard id==token,let c=connection else{return}
        connection=nil;timer?.invalidate();timer=nil;deadline=nil;ending=false;token=UUID()
        c.invalidate()
        report(message)
    }
    private func proxy(_ id:UUID)->ClosedLidServiceProtocol? {
        connection?.remoteObjectProxyWithErrorHandler{[weak self] error in
            Task{@MainActor in self?.finish(id,"Helper connection failed; recovery requested. Verify normal sleep before another trial.")}
        } as? ClosedLidServiceProtocol
    }
    func start(seconds:Int){
        guard !inProgress,LidHelperPolicy.configured,(seconds==Self.duration || Self.validLinkedDuration(seconds)) else{return}
        let requestedAt=ProcessInfo.processInfo.systemUptime
        token=UUID();let id=token;let c=Self.authenticatedConnection()
        connection=c;ending=false;deadline=nil
        c.invalidationHandler={[weak self] in Task{@MainActor in self?.finish(id,"Helper disconnected; recovery requested. Verify normal sleep.")}}
        c.interruptionHandler={[weak self] in Task{@MainActor in self?.finish(id,"Helper interrupted; recovery requested. Verify normal sleep.")}}
        c.resume();report("Connecting to signed helper…")
        guard let service=proxy(id) else{finish(id,"Helper unavailable; no trial started");return}
        Task{@MainActor in try? await Task.sleep(nanoseconds:5_000_000_000);if self.token==id,self.deadline==nil,self.inProgress{self.finish(id,"No helper response; recovery requested. Verify normal sleep.")}}
        service.begin(seconds:seconds){[weak self] ok,message in Task{@MainActor in
            guard let self,self.token==id,self.inProgress,!self.ending else{return}
            guard ok else{self.finish(id,"Trial not started: "+message);return}
            self.deadline=requestedAt+Double(seconds)
            self.report("ACTIVE · \(seconds)s linked lid session; safe automatic restore enabled.")
            self.timer=Timer.scheduledTimer(withTimeInterval:2,repeats:true){[weak self] _ in Task{@MainActor in self?.heartbeat(id)}}
        }}
    }
    private func heartbeat(_ id:UUID){
        guard id==token,!ending,let deadline,inProgress else{return}
        let seconds=max(0,Int(ceil(deadline-ProcessInfo.processInfo.systemUptime)))
        if seconds == 0{stop(reason:"Timer ended");return}
        guard let service=proxy(id) else{finish(id,"Helper unavailable; recovery requested.");return}
        service.heartbeat{[weak self] active,message in Task{@MainActor in
            guard let self,self.token==id,!self.ending else{return}
            if active{self.report("ACTIVE · \(seconds)s remaining · linked lid session")}
            else{self.finish(id,"Trial ended: "+message+". Verify normal sleep.")}
        }}
    }
    func stop(reason:String="User stopped Closed-Lid"){
        guard let _=connection,!ending else{return}
        ending=true;let id=token;timer?.invalidate();timer=nil;report("Restoring normal sleep…");NSLog("Closed-Lid stop requested: %@",reason)
        guard let service=proxy(id) else{finish(id,"Recovery requested: "+reason+"; verify normal sleep.");return}
        Task{@MainActor in try? await Task.sleep(nanoseconds:5_000_000_000);if self.token==id,self.inProgress{self.finish(id,"Restore reply timed out after "+reason+"; helper recovery requested. Verify normal sleep.")}}
        service.end{[weak self] ok,message in Task{@MainActor in
            self?.finish(id,ok ? "Trial ended · "+reason+" · "+message:"RESTORE NOT CONFIRMED · "+reason+" · "+message)
        }}
    }
    func disconnectForExit(){if inProgress{finish(token,"App closing; helper recovery requested.")}}
    static func readOnlyStatus()->Bool {
        let c=authenticatedConnection();let sem=DispatchSemaphore(value:0)
        let result=StatusResult()
        c.resume()
        guard let service=c.remoteObjectProxyWithErrorHandler({ _ in sem.signal() }) as? ClosedLidServiceProtocol else{c.invalidate();return false}
        service.status{active,message in result.received=true;result.active=active;result.message=message;sem.signal()}
        let completed=sem.wait(timeout:.now()+5) == .success
        c.invalidate();print("Helper status reachable=\(completed && result.received) active=\(result.active) message=\(result.message)")
        return completed && result.received && !result.active
    }
}
private final class StatusResult: @unchecked Sendable {var received=false;var active=false;var message="No response"}
