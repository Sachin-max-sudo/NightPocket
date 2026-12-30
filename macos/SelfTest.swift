import Foundation
import AppKit
import SwiftUI
@MainActor final class FakeOverlay:OverlayHost {var shown=false;var fail=false;var exit:(()->Void)?;func show(_ plan:SessionPlan,exit:@escaping ()->Void)->Bool{shown = !fail;self.exit=exit;return !fail};func hide(){shown=false;exit=nil}}
@MainActor final class FakePower:IdlePower {var held=false;var fail=false;func holdDisplayAwake()->Bool {held = !fail;return held};func release(){held=false}}
@MainActor enum SelfTest {
    static func run()->Bool {
        let a=[DisplayArea(id:1,frame:CGRect(x:0,y:0,width:1200,height:700)),DisplayArea(id:2,frame:CGRect(x:-800,y:30,width:800,height:500))]
        let overlay=FakeOverlay(), power=FakePower();var tick=100.0;let c=SessionController(overlay:overlay,power:power,now:{tick});var options=ShieldSettings();options.keepAwake=true;options.duration=15
        precondition(!c.start(options,areas:a,emergencyKeyReady:false,schedule:false));precondition(!overlay.shown && !power.held)
        precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false));precondition(c.active && overlay.shown && power.held);precondition(!c.start(options,areas:a,emergencyKeyReady:true,schedule:false));tick+=16;c.tick();precondition(!c.active && !overlay.shown && !power.held)
        precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false));overlay.exit?();precondition(!c.active && !power.held)
        overlay.fail=true;precondition(!c.start(options,areas:a,emergencyKeyReady:true,schedule:false));precondition(!c.active && !power.held);overlay.fail=false
        power.fail=true;precondition(c.start(options,areas:a,emergencyKeyReady:true,schedule:false));precondition(c.active && !power.held);c.stop(reason:"simulated sleep");precondition(!c.active && !overlay.shown)
        options.allDisplays=false;options.displayID=2;options.mode = .dim;options.visualOpacity=9;options.duration=99999;let plan=SessionPlan.make(options,displayAreas:a)!;precondition(plan.areas==[a[1]] && plan.opacity==0.90 && plan.duration==7200);options.displayID=999;precondition(!c.start(options,areas:a,emergencyKeyReady:true,schedule:false))
        // Actual AppKit window creation in safe preview mode: no orderFront call (no blackout).
        _=NSApplication.shared
        let actual=NativeOverlay(previewOnly:true), screenAreas=NativeOverlay.displays();if !screenAreas.isEmpty {let p=SessionPlan.make(ShieldSettings(),displayAreas:screenAreas)!;precondition(actual.show(p,exit:{}));precondition(actual.count==screenAreas.count);actual.hide();precondition(actual.count==0);print("PASS actual AppKit panels constructed and closed offscreen; no physical coverage")}
        else { print("SKIP AppKit panel construction: no screen surfaces") }
        let sys=SystemIdlePower();let ok=sys.holdDisplayAwake();sys.release();print(ok ? "PASS system idle assertion acquired and immediately released" : "SKIP system idle assertion unavailable (no persistent setting changed)")
        print("PASS timer, emergency readiness, duplicate start, manual exit, failure rollback, power failure, display selection/clamps, simulated sleep cleanup. No live blackout executed.");return true
    }
    static func renderPreview(_ url:URL)->Bool {
        _=NSApplication.shared;let s=DashboardState(persist:false);s.shortcutReady=true;s.displays=[DisplayArea(id:1,frame:CGRect(x:0,y:0,width:1440,height:900))];let host=NSHostingView(rootView:Dashboard(s:s));host.frame=NSRect(x:0,y:0,width:470,height:745);host.layoutSubtreeIfNeeded();guard let rep=host.bitmapImageRepForCachingDisplay(in:host.bounds) else{return false};host.cacheDisplay(in:host.bounds,to:rep);guard let bytes=rep.representation(using:.png,properties:[:]) else{return false};do {try bytes.write(to:url);return true}catch{return false}
    }
}
