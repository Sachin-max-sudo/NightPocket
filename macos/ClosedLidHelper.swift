import Foundation
import Dispatch
import Darwin
import SystemConfiguration
import IOKit

// Only the four protocol calls above are exposed. No shell, no user-selected path or command.
enum RootPowerError:Error {case privilege,invalidRoot,unreadableState,commandFailed,unsafeJournal,unknownPower}
final class RootPowerBackend:LidPowerBackend {
    let root=URL(fileURLWithPath:"/var/db/in.nightpocket.closedlid",isDirectory:true)
    var journal:URL{root.appendingPathComponent("lease.json",isDirectory:false)}
    func assureRoot()throws{
        guard geteuid()==0 else{throw RootPowerError.privilege}
        if !FileManager.default.fileExists(atPath:root.path){
            try FileManager.default.createDirectory(at:root,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
        }
        var st=stat()
        guard lstat(root.path,&st)==0,st.st_uid==0,(st.st_mode & S_IFMT)==S_IFDIR,(st.st_mode & 0o077)==0 else{throw RootPowerError.invalidRoot}
    }
    func verifyJournal()throws->Bool{
        try assureRoot()
        var st=stat()
        if lstat(journal.path,&st) != 0 {if errno==ENOENT{return false};throw RootPowerError.unsafeJournal}
        guard st.st_uid==0,(st.st_mode & S_IFMT)==S_IFREG,(st.st_mode & 0o077)==0,st.st_nlink==1 else{throw RootPowerError.unsafeJournal}
        return true
    }
    private func durableSync(_ url:URL)throws {
        let fd=open(url.path,O_RDONLY|O_NOFOLLOW)
        guard fd>=0 else{throw RootPowerError.unsafeJournal};defer{close(fd)}
        guard fsync(fd)==0 else{throw RootPowerError.unsafeJournal}
    }
    func persistPrevious(_ value:LidSleepState)throws{
        guard !(try verifyJournal()) else{throw RootPowerError.unsafeJournal}
        let payload=Data((value == .normal ? "normal":"disabled").utf8)
        // Root-only parent directory and atomic write precede any mutation.
        try payload.write(to:journal,options:[.atomic]);guard chmod(journal.path,0o600)==0 else{throw RootPowerError.unsafeJournal}
        try durableSync(journal);try durableSync(root)
    }
    func previous()throws->LidSleepState?{
        guard try verifyJournal() else{return nil}
        let data=try Data(contentsOf:journal)
        guard data.count<16,let value=String(data:data,encoding:.utf8) else{throw RootPowerError.unsafeJournal}
        switch value{case "normal":return .normal;case "disabled":return .disabled;default:throw RootPowerError.unsafeJournal}
    }
    func clearPrevious()throws{if try verifyJournal(){try FileManager.default.removeItem(at:journal);try durableSync(root)}}
    // Fixed argument allowlist, no interpreter. A missing baseline is deliberately not guessed.
    func command(_ args:[String])throws->String{
        guard [["-g","live"],["-g","batt"],["-g","assertions"],["disablesleep","0"],["disablesleep","1"]].contains(args) else{throw RootPowerError.commandFailed}
        try assureRoot()
        let p=Process(),pipe=Pipe();p.executableURL=URL(fileURLWithPath:"/usr/bin/pmset");p.arguments=args;p.standardOutput=pipe;p.standardError=pipe
        try p.run();let data=pipe.fileHandleForReading.readDataToEndOfFile();p.waitUntilExit()
        guard p.terminationStatus==0,data.count<1_000_000 else{throw RootPowerError.commandFailed}
        return String(decoding:data,as:UTF8.self)
    }
    func read()throws->LidSleepState{
        let entry=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("IOPMrootDomain"))
        guard entry != IO_OBJECT_NULL else{throw RootPowerError.unreadableState}
        defer{IOObjectRelease(entry)}
        guard let value=IORegistryEntryCreateCFProperty(entry,"SleepDisabled" as CFString,kCFAllocatorDefault,0)?.takeRetainedValue(),
              CFGetTypeID(value)==CFBooleanGetTypeID(),let flag=value as? Bool else{throw RootPowerError.unreadableState}
        return flag ? .disabled : .normal
    }
    func write(_ value:LidSleepState)throws{_ = try command(["disablesleep",value == .disabled ? "1":"0"])}
    func environment(authenticated:Bool)->LidEnvironment{
        let power=(try? command(["-g","batt"])) ?? ""
        let competing=((try? command(["-g","assertions"])) ?? "Amphetamine").localizedCaseInsensitiveContains("Amphetamine")
        let re=try? NSRegularExpression(pattern:"([0-9]{1,3})%")
        let battery=re?.firstMatch(in:power,range:NSRange(power.startIndex...,in:power)).flatMap{Range($0.range(at:1),in:power)}.flatMap{Int(power[$0])} ?? -1
        let thermal=ProcessInfo.processInfo.thermalState
        return LidEnvironment(onAC:power.contains("AC Power"),batteryPercent:battery,thermalSafe:thermal == .nominal || thermal == .fair,helperApproved:geteuid()==0,authenticatedClient:authenticated,powerKnown:power.contains("AC Power") || power.contains("Battery Power"),competingOverride:competing)
    }
}
final class Service:NSObject,NSXPCListenerDelegate,ClosedLidServiceProtocol {
    let backend=RootPowerBackend()
    lazy var lease=ClosedLidLease(backend)
    let queue=DispatchQueue(label:"NightPocket.closedlid.serial")
    var owner:NSXPCConnection?
    var ownerUID:uid_t?
    var tick:DispatchSourceTimer?
    func consoleUID()->uid_t? {var uid:uid_t=0;var gid:gid_t=0;guard let _=SCDynamicStoreCopyConsoleUser(nil,&uid,&gid),uid>0 else{return nil};return uid}
    func listener(_ listener:NSXPCListener,shouldAcceptNewConnection connection:NSXPCConnection)->Bool {
        guard LidHelperPolicy.configured,geteuid()==0,let uid=consoleUID(),connection.effectiveUserIdentifier==uid else{return false}
        if #available(macOS 13.0,*) {connection.setCodeSigningRequirement(LidHelperPolicy.appRequirement)} else{return false}
        // No concurrent client can extend an existing user's lease.
        let accepted=queue.sync{()->Bool in guard owner==nil else{return false};owner=connection;ownerUID=uid;return true}
        guard accepted else{return false}
        connection.exportedInterface=NSXPCInterface(with:ClosedLidServiceProtocol.self);connection.exportedObject=self
        connection.invalidationHandler={[weak self,weak connection] in self?.queue.async {guard let self,self.owner===connection else{return};self.owner=nil;self.ownerUID=nil;_ = self.lease.recover()}}
        connection.interruptionHandler={[weak self,weak connection] in self?.queue.async {guard let self,self.owner===connection else{return};_ = self.lease.recover()}}
        connection.resume();return true
    }
    private func verifiedOwner(_ calling:NSXPCConnection?)->Bool {guard let calling,let owner,calling===owner,let uid=ownerUID,uid==consoleUID() else{return false};return true}
    func begin(seconds:Int,reply:@escaping(Bool,String)->Void){
        let calling=NSXPCConnection.current();queue.async{
            guard self.verifiedOwner(calling) else{reply(false,"Unauthorized client");return}
            let ok=self.lease.begin(self.backend.environment(authenticated:true),now:ProcessInfo.processInfo.systemUptime,duration:Double(seconds));reply(ok,self.lease.status)
        }
    }
    func heartbeat(reply:@escaping(Bool,String)->Void){
        let calling=NSXPCConnection.current();queue.async{
            guard self.verifiedOwner(calling) else{reply(false,"Unauthorized client");return}
            self.lease.heartbeat(self.backend.environment(authenticated:true),now:ProcessInfo.processInfo.systemUptime);reply(self.lease.active,self.lease.status)
        }
    }
    func end(reply:@escaping(Bool,String)->Void){
        let calling=NSXPCConnection.current();queue.async{guard self.verifiedOwner(calling) else{reply(false,"Unauthorized client");return};reply(self.lease.recover(),self.lease.status)}
    }
    func status(reply:@escaping(Bool,String)->Void){
        let calling=NSXPCConnection.current();queue.async{guard self.verifiedOwner(calling) else{reply(false,"Unauthorized client");return};reply(self.lease.active,self.lease.status)}
    }
    func bootRecovery(){
        queue.sync{_ = lease.recover()}
        let timer=DispatchSource.makeTimerSource(queue:queue)
        timer.schedule(deadline:.now()+1,repeating:.seconds(2))
        timer.setEventHandler{[weak self] in
            guard let self else{return}
            if self.lease.active{let auth=self.owner != nil && self.ownerUID == self.consoleUID();self.lease.check(self.backend.environment(authenticated:auth),now:ProcessInfo.processInfo.systemUptime)}
            else if (try? self.backend.previous()) != nil{_ = self.lease.recover()}
        }
        tick=timer;timer.resume()
    }
    func stopOnSignal(){queue.sync{_ = lease.recover()}}
}
@main struct Main {
static func main(){
    if CommandLine.arguments.contains("--readiness"){print("Signed helper configured: \(LidHelperPolicy.configured); power baseline: \(String(describing:try? RootPowerBackend().read())); no changes attempted.");return}
    guard geteuid()==0,LidHelperPolicy.configured else{fputs("Refusing to run: privileged service must be signed and administrator-enabled.\n",stderr);return}
    let service=Service();service.bootRecovery()
    let listener=NSXPCListener(machServiceName:LidHelperPolicy.service);listener.delegate=service
    if #available(macOS 13.0,*) {listener.setConnectionCodeSigningRequirement(LidHelperPolicy.appRequirement)} else{return}
    signal(SIGTERM,SIG_IGN)
    let term=DispatchSource.makeSignalSource(signal:SIGTERM,queue:.global())
    term.setEventHandler{service.stopOnSignal();exit(0)};term.resume()
    listener.resume();RunLoop.main.run()
}
}

