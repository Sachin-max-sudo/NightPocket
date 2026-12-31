import Foundation
import AppKit
import SwiftUI
@MainActor final class FakeOverlay:OverlayHost {var shown=false;var fail=false;var exit:(()->Void)?;func show(_ plan:SessionPlan,exit:@escaping ()->Void)->Bool{shown = !fail;self.exit=exit;return !fail};func hide(){shown=false;exit=nil}}
@MainActor final class FakePower:IdlePower {var held=false;var fail=false;func holdDisplayAwake()->Bool {held = !fail;return held};func release(){held=false}}
@MainActor enum SelfTest {
    static func run()->Bool {
        UpdateCheckTests.run()
        precondition(Set(ExitShortcut.allCases.map{ $0.token }).count == ExitShortcut.allCases.count);precondition(Set(ExitShortcut.allCases.map{ $0.label }).count == ExitShortcut.allCases.count);precondition(ExitShortcut.n.label == stopKeyLabel);var checked=Set<UInt32>();for key in ExitShortcut.availableKeys{for mask in 0...15{if let value=ExitShortcut(key:key,mask:mask){precondition(ExitShortcut(rawValue:value.rawValue)==value);precondition(checked.insert(value.token).inserted)}}};precondition(ExitShortcut(key:"B",mask:1)==nil);precondition(ExitShortcut(key:"B",mask:10)==nil);precondition(ExitShortcut(rawValue:"n")==ExitShortcut.n);precondition(ExitShortcut(rawValue:"bad")==nil);precondition(ExitShortcut.fromKeyEvent(code:UInt16(ExitShortcut.n.keyCode),flags:[.control,.option,.command])==ExitShortcut.n);precondition(ExitShortcut.fromKeyEvent(code:UInt16(ExitShortcut.n.keyCode),flags:[.command])==nil);print("PASS \(checked.count) custom shortcut combinations, round-trip, uniqueness and safe validation")
        let a=[DisplayArea(id:1,frame:CGRect(x:0,y:0,width:1200,height:700)),DisplayArea(id:2,frame:CGRect(x:-800,y:30,width:800,height:500))]
        let overlay=FakeOverlay(), power=FakePower();var tick=100.0;let c=SessionController(overlay:overlay,power:power,now:{tick});var options=ShieldSettings();options.keepAwake=true;options.duration=15
        precondition(!c.start(options,areas:a,emergencyKeyReady:false,schedule:false));precondition(!overlay.shown && !power.held)
        precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false));precondition(c.active && overlay.shown && power.held);precondition(c.extend(seconds:15));precondition(c.remaining==30);precondition(!c.start(options,areas:a,emergencyKeyReady:true,schedule:false));tick+=31;c.tick();precondition(!c.active && !overlay.shown && !power.held)
        precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false));overlay.exit?();precondition(!c.active && !power.held)
        overlay.fail=true;precondition(!c.start(options,areas:a,emergencyKeyReady:true,schedule:false));precondition(!c.active && !power.held);overlay.fail=false
        power.fail=true;precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false));precondition(c.active && !power.held);c.stop(reason:"simulated sleep");precondition(!c.active && !overlay.shown)
        options.allDisplays=false;options.displayID=2;options.mode = .dim;options.visualOpacity=9;options.duration=99999;let plan=SessionPlan.make(options,displayAreas:a)!;precondition(plan.areas==[a[1]] && plan.opacity==0.90 && plan.duration==86400);options.duration=8*3600+17*60;precondition(SessionPlan.make(options,displayAreas:a)?.duration==8*3600+17*60);print("PASS custom duration and 24-hour safety cap");options.manual=true; options.displayID=2; power.fail=false
        precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false));precondition(c.active && c.manual && c.deadline==nil);precondition(!c.extend(seconds:60))
        tick+=90000;c.tick();precondition(c.active && overlay.shown && c.manual)
        overlay.exit?();precondition(!c.active && !c.manual && !overlay.shown && !power.held)
        options.manual=false;print("PASS manual session does not expire; double-click callback restores")
        options.displayID=999;precondition(!c.start(options,areas:a,emergencyKeyReady:true,schedule:false))
        options=ShieldSettings();options.keepAwake=true;options.duration=60
        precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false,followLidTrial:true));let original=c.deadline
        c.suspendForDisplayTransition();precondition(c.active && c.suspended && !overlay.shown && power.held)
        tick+=5;precondition(!c.resumeAfterDisplayTransition(areas:[],emergencyKeyReady:true));precondition(c.suspended)
        precondition(c.resumeAfterDisplayTransition(areas:a,emergencyKeyReady:true));precondition(c.active && !c.suspended && overlay.shown && c.deadline==original)
        c.suspendForDisplayTransition();tick+=6;precondition(c.resumeAfterDisplayTransition(areas:a,emergencyKeyReady:true));precondition(c.active && c.deadline==original && power.held);print("PASS repeated linked lid display transitions preserve original timer")
        c.finishLidTrial();precondition(c.active && !c.followsLidTrial);overlay.exit?();precondition(!c.active && !power.held)
        precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false,followLidTrial:true));c.suspendForDisplayTransition();c.finishLidTrial();precondition(!c.active && !power.held)
        precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false,followLidTrial:true));c.suspendForDisplayTransition();tick+=61;c.tick();precondition(!c.active && !power.held)
        precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false,followLidTrial:true));c.suspendForDisplayTransition();c.stop(reason:"simulated system sleep or lock");precondition(!c.active && !power.held)
        print("PASS combined lid trial: display-only suspend/resume, original timer, timeout, trial-end rollback and system-lock cleanup")
        precondition(!SupervisedLidTrial.validLinkedDuration(0));precondition(!SupervisedLidTrial.validLinkedDuration(59));precondition(SupervisedLidTrial.validLinkedDuration(60));precondition(SupervisedLidTrial.validLinkedDuration(7200));precondition(!SupervisedLidTrial.validLinkedDuration(7201));print("PASS linked bounded timer eligibility: 1–120 minutes only")
        let ui=DashboardState(persist:false);precondition(!ui.lidChecked);ui.lidArmed=true;precondition(ui.lidChecked);ui.lidArmed=false;ui.lidTrialActive=true;precondition(ui.lidChecked);ui.lidTrialActive=false;precondition(!ui.lidChecked);print("PASS immediate checkbox state for linked selection and active single mode")
        // Actual AppKit window creation in safe preview mode: no orderFront call (no blackout).
        _=NSApplication.shared
        precondition(!DashboardState(persist:false).showDockIcon);precondition(Bundle.main.infoDictionary?["LSUIElement"] as? Bool == true);precondition(NightPocketApp.dockPolicy(keepDock:false,windowVisible:true) == .regular);precondition(NightPocketApp.dockPolicy(keepDock:false,windowVisible:false) == .accessory);precondition(NightPocketApp.dockPolicy(keepDock:true,windowVisible:false) == .regular);print("PASS default menu bar and transient reader Dock policy")
        let actual=NativeOverlay(previewOnly:true), screenAreas=NativeOverlay.displays();if !screenAreas.isEmpty {let p=SessionPlan.make(ShieldSettings(),displayAreas:screenAreas)!;precondition(actual.show(p,exit:{}));precondition(actual.count==screenAreas.count);precondition(actual.matches(p));precondition(NativeOverlay.shieldLevel.rawValue > NSWindow.Level.mainMenu.rawValue);precondition(NativeOverlay.shieldLevel.rawValue < NSWindow.Level.screenSaver.rawValue);for screen in NSScreen.screens {if let id=screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {precondition(screenAreas.first(where:{$0.id==id.uint32Value})?.frame == screen.frame)}};actual.hide();precondition(actual.count==0);print("PASS full display frames, menu-bar level, all-Spaces collection behavior, and offscreen panel cleanup; no physical coverage")}
        else { print("SKIP AppKit panel construction: no screen surfaces") }
        let idle=StandaloneAwake();let awakeOK=idle.start();if awakeOK{precondition(idle.active);precondition(idle.start());idle.stop();precondition(!idle.active);idle.stop();print("PASS standalone system idle assertion acquired, idempotently held, and released")}else{print("SKIP standalone assertion unavailable; no setting changed")}
        let sys=SystemIdlePower();let ok=sys.holdDisplayAwake();if ok{precondition(sys.holdDisplayAwake())};sys.release();sys.release();print(ok ? "PASS system idle assertion acquired and immediately released" : "SKIP system idle assertion unavailable (no persistent setting changed)")
        print("PASS timer, emergency readiness, duplicate start, manual exit, failure rollback, power failure, display selection/clamps, simulated sleep cleanup. No live blackout executed.");return true
    }
    static func renderPreview(_ url:URL)->Bool {
        _=NSApplication.shared;let s=DashboardState(persist:false);s.shortcutReady=true;s.displays=[DisplayArea(id:1,frame:CGRect(x:0,y:0,width:1440,height:900))];let host=NSHostingView(rootView:Dashboard(s:s));host.frame=NSRect(x:0,y:0,width:470,height:650);host.layoutSubtreeIfNeeded();guard let rep=host.bitmapImageRepForCachingDisplay(in:host.bounds) else{return false};host.cacheDisplay(in:host.bounds,to:rep);guard let bytes=rep.representation(using:.png,properties:[:]) else{return false};do {try bytes.write(to:url);return true}catch{return false}
    }
}
