import Foundation

/// Same state machine used by the UI and the safe, no-window self test.
enum ShieldMode:String, CaseIterable { case black = "Black", dim = "Dim" }
struct ShieldSettings: Equatable {
    var mode:ShieldMode = .black
    var allDisplays = true
    var displayID:UInt32? = nil
    var visualOpacity:Double = 0.78
    var duration:TimeInterval = 15*60
    var keepAwake = false
    var manual = false
}
struct DisplayArea:Equatable { let id:UInt32; let frame:CGRect }
struct SessionPlan:Equatable {
    let areas:[DisplayArea]; let mode:ShieldMode; let opacity:Double; let duration:TimeInterval; let keepAwake:Bool; let manual:Bool
    static func make(_ settings:ShieldSettings,displayAreas:[DisplayArea]) -> SessionPlan? {
        let selected = settings.allDisplays ? displayAreas : displayAreas.filter{$0.id == settings.displayID}
        guard !selected.isEmpty, settings.duration.isFinite, settings.visualOpacity.isFinite,
              selected.allSatisfy({!$0.frame.isNull && !$0.frame.isInfinite && $0.frame.width>0 && $0.frame.height>0}),
              Set(selected.map(\.id)).count==selected.count else{return nil}
        return SessionPlan(areas:selected,mode:settings.mode,opacity:settings.mode == .black ? 1 : min(0.90,max(0.15,settings.visualOpacity)),duration:min(86400,max(15,settings.duration)),keepAwake:settings.keepAwake,manual:settings.manual)
    }
}
@MainActor protocol OverlayHost:AnyObject { func show(_ plan:SessionPlan, exit:@escaping ()->Void) -> Bool; func hide() }
@MainActor protocol IdlePower:AnyObject { func holdDisplayAwake()->Bool; func release() }
@MainActor final class SessionController {
    private let overlay:OverlayHost; private let power:IdlePower
    private let now:()->TimeInterval; private var timer:Timer?
    private(set) var deadline:TimeInterval?; private(set) var awake = false
    private(set) var active=false
    private(set) var followsLidTrial=false
    private(set) var suspended=false
    private var originalPlan:SessionPlan?
    var manual:Bool {active && deadline == nil}
    var remaining:TimeInterval {max(0,(deadline ?? now())-now())}
    var onChange:()->Void = {}; var onStatus:(String)->Void = {_ in}
    init(overlay:OverlayHost,power:IdlePower,now:@escaping ()->TimeInterval={ProcessInfo.processInfo.systemUptime}) { self.overlay=overlay;self.power=power;self.now=now }
    @discardableResult func start(_ settings:ShieldSettings, areas:[DisplayArea], emergencyKeyReady:Bool, schedule:Bool=true,followLidTrial:Bool=false)->Bool {
        guard !active else {return false}
        guard emergencyKeyReady else {onStatus("Emergency shortcut unavailable. Choose another shortcut before starting.");return false}
        guard let plan=SessionPlan.make(settings,displayAreas:areas) else {onStatus("No valid display selected.");return false}
        // Set active state before any opaque content can appear. Timed sessions arm the deadline; manual sessions rely on independent exits and system state changes.
        active=true;followsLidTrial=followLidTrial;originalPlan=plan;suspended=false;deadline=plan.manual ? nil : now()+plan.duration
        if schedule && !plan.manual {let t=Timer(timeInterval:0.25,repeats:true){[weak self] _ in Task{@MainActor in self?.tick()}};timer=t;RunLoop.main.add(t,forMode:.common)}
        if plan.keepAwake {awake=power.holdDisplayAwake()}
        guard overlay.show(plan,exit:{[weak self] in self?.stop(reason:"Exited from shield")}) else {
            stop(reason:"Shield could not open. Nothing left covered.");return false
        }
        onStatus(plan.keepAwake && !awake ? "Shield active; macOS declined keep-awake." : (plan.manual ? "Manual shield active · exit anytime" : "Shield active"))
        onChange();return true
    }
    // Only a user-started combined visual shield may retain its deadline over a
    // display-only transition. Real system sleep/lock still calls stop().
    func suspendForDisplayTransition(){
        guard active,followsLidTrial,!suspended else{return}
        overlay.hide();suspended=true;onChange()
    }
    @discardableResult func resumeAfterDisplayTransition(areas:[DisplayArea],emergencyKeyReady:Bool)->Bool{
        guard active,followsLidTrial,suspended,let plan=originalPlan else{return false}
        if !emergencyKeyReady || (deadline != nil && remaining<=0){stop(reason:"Shield expired or exit unavailable");return false}
        // Do not add new displays or change the original coverage silently.
        guard plan.areas.allSatisfy({areas.contains($0)}) else{return false}
        guard overlay.show(plan,exit:{[weak self] in self?.stop(reason:"Exited from shield")}) else{stop(reason:"Display could not restore shield safely");return false}
        suspended=false;onChange();return true
    }
    func finishLidTrial(){
        guard followsLidTrial else{return}
        if suspended{stop(reason:"Lid trial ended while display unavailable; shield restored safely")}
        else{followsLidTrial=false;onChange()}
    }
    @discardableResult func extend(seconds:TimeInterval)->Bool{
        guard active,let old=deadline,seconds.isFinite,seconds>0,old>now() else{return false}
        deadline=min(now()+86400,old+seconds);onChange();return true
    }
    func tick(){guard active,deadline != nil else{return}; if remaining<=0 {stop(reason:"Timer ended; display restored")} else {onChange()}}
    func stop(reason:String="Stopped"){
        timer?.invalidate();timer=nil
        let wasActive=active;active=false;deadline=nil;followsLidTrial=false;suspended=false;originalPlan=nil
        overlay.hide();power.release();awake=false
        if wasActive {onStatus(reason)}
        onChange()
    }
}
