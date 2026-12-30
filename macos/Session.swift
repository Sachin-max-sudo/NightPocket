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
}
struct DisplayArea:Equatable { let id:UInt32; let frame:CGRect }
struct SessionPlan:Equatable {
    let areas:[DisplayArea]; let mode:ShieldMode; let opacity:Double; let duration:TimeInterval; let keepAwake:Bool
    static func make(_ settings:ShieldSettings,displayAreas:[DisplayArea]) -> SessionPlan? {
        let selected = settings.allDisplays ? displayAreas : displayAreas.filter{$0.id == settings.displayID}
        guard !selected.isEmpty, settings.duration.isFinite, settings.visualOpacity.isFinite,
              selected.allSatisfy({!$0.frame.isNull && !$0.frame.isInfinite && $0.frame.width>0 && $0.frame.height>0}),
              Set(selected.map(\.id)).count==selected.count else{return nil}
        return SessionPlan(areas:selected,mode:settings.mode,opacity:settings.mode == .black ? 1 : min(0.90,max(0.15,settings.visualOpacity)),duration:min(7200,max(15,settings.duration)),keepAwake:settings.keepAwake)
    }
}
@MainActor protocol OverlayHost:AnyObject { func show(_ plan:SessionPlan, exit:@escaping ()->Void) -> Bool; func hide() }
@MainActor protocol IdlePower:AnyObject { func holdDisplayAwake()->Bool; func release() }
@MainActor final class SessionController {
    private let overlay:OverlayHost; private let power:IdlePower
    private let now:()->TimeInterval; private var timer:Timer?
    private(set) var deadline:TimeInterval?; private(set) var awake = false
    var active:Bool {deadline != nil}
    var remaining:TimeInterval {max(0,(deadline ?? now())-now())}
    var onChange:()->Void = {}; var onStatus:(String)->Void = {_ in}
    init(overlay:OverlayHost,power:IdlePower,now:@escaping ()->TimeInterval={ProcessInfo.processInfo.systemUptime}) { self.overlay=overlay;self.power=power;self.now=now }
    @discardableResult func start(_ settings:ShieldSettings, areas:[DisplayArea], emergencyKeyReady:Bool, schedule:Bool=true)->Bool {
        guard !active else {return false}
        guard emergencyKeyReady else {onStatus("Emergency shortcut unavailable. Choose another shortcut before starting.");return false}
        guard let plan=SessionPlan.make(settings,displayAreas:areas) else {onStatus("No valid display selected.");return false}
        // Arm deadline before any opaque content can appear. All failure paths release resources.
        deadline=now()+plan.duration
        if schedule {let t=Timer(timeInterval:0.25,repeats:true){[weak self] _ in Task{@MainActor in self?.tick()}};timer=t;RunLoop.main.add(t,forMode:.common)}
        if plan.keepAwake {awake=power.holdDisplayAwake()}
        guard overlay.show(plan,exit:{[weak self] in self?.stop(reason:"Exited from shield")}) else {
            stop(reason:"Shield could not open. Nothing left covered.");return false
        }
        onStatus(plan.keepAwake && !awake ? "Shield active; macOS declined keep-awake." : "Shield active")
        onChange();return true
    }
    func tick(){guard active else{return}; if remaining<=0 {stop(reason:"Timer ended; display restored")} else {onChange()}}
    func stop(reason:String="Stopped"){
        timer?.invalidate();timer=nil
        let wasActive=active;deadline=nil
        overlay.hide();power.release();awake=false
        if wasActive {onStatus(reason)}
        onChange()
    }
}
