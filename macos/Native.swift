import AppKit
import Carbon.HIToolbox
import IOKit.pwr_mgt

let stopKeyLabel = "⌃⌥⌘N"
@MainActor final class EmergencyHotKey {
    private var ref:EventHotKeyRef?; private var handler:EventHandlerRef?
    var action:()->Void = {}
    func register()->Bool {
        if ref != nil {return true}
        var spec=EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed))
        if handler == nil {
            let status=InstallEventHandler(GetApplicationEventTarget(), {_,event,context in
                guard let context else {return OSStatus(eventNotHandledErr)}
                var identifier=EventHotKeyID()
                let result=GetEventParameter(event,EventParamName(kEventParamDirectObject),EventParamType(typeEventHotKeyID),nil,MemoryLayout<EventHotKeyID>.size,nil,&identifier)
                guard result==noErr && identifier.signature==0x4E504B54 && identifier.id==1 else{return OSStatus(eventNotHandledErr)}
                let owner=Unmanaged<EmergencyHotKey>.fromOpaque(context).takeUnretainedValue()
                DispatchQueue.main.async {owner.action()};return noErr
            },1,&spec,Unmanaged.passUnretained(self).toOpaque(),&handler)
            guard status==noErr else{return false}
        }
        let status=RegisterEventHotKey(UInt32(kVK_ANSI_N),UInt32(controlKey|optionKey|cmdKey),EventHotKeyID(signature:0x4E504B54,id:1),GetApplicationEventTarget(),0,&ref)
        return status==noErr && ref != nil
    }
    func unregister(){if let r=ref{UnregisterEventHotKey(r);ref=nil};if let h=handler{RemoveEventHandler(h);handler=nil}}
}
@MainActor final class SystemIdlePower:IdlePower {
    private var assertion:IOPMAssertionID=0
    func holdDisplayAwake()->Bool {
        if assertion != 0{return true}
        var value:IOPMAssertionID=0
        let result=IOPMAssertionCreateWithName(kIOPMAssertionTypeNoDisplaySleep as CFString,IOPMAssertionLevel(kIOPMAssertionLevelOn),"NightPocket: user-started timed visual shield" as CFString,&value)
        if result==kIOReturnSuccess {assertion=value;return true};return false
    }
    func release(){if assertion != 0 {IOPMAssertionRelease(assertion);assertion=0}}
}
final class ShieldPanel:NSPanel {
    override var canBecomeKey:Bool {false}; override var canBecomeMain:Bool {false}
}
final class ShieldView:NSView {
    private let mode:ShieldMode;private let opacity:Double;private let exit:()->Void
    private var button:NSButton!
    init(frame:CGRect,mode:ShieldMode,opacity:Double,exit:@escaping ()->Void){self.mode=mode;self.opacity=opacity;self.exit=exit;super.init(frame:frame)
        wantsLayer=true;layer?.backgroundColor=NSColor.black.withAlphaComponent(opacity).cgColor
        button=NSButton(title:"Exit NightPocket  ·  \(stopKeyLabel)",target:self,action:#selector(stop));button.bezelStyle = .rounded;button.font = .systemFont(ofSize:14,weight:.semibold);button.setAccessibilityLabel("Exit NightPocket visual shield");button.translatesAutoresizingMaskIntoConstraints=false;addSubview(button)
        NSLayoutConstraint.activate([button.trailingAnchor.constraint(equalTo:trailingAnchor,constant:-18),button.bottomAnchor.constraint(equalTo:bottomAnchor,constant:-18)])
    }
    required init?(coder:NSCoder){nil}
    override func hitTest(_ point:NSPoint)->NSView? {super.hitTest(point) ?? self}
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    override func mouseDown(with event:NSEvent){if event.clickCount>=2 {exit()}}
    @objc private func stop(){exit()}
}
@MainActor final class NativeOverlay:OverlayHost {
    private var panels:[ShieldPanel]=[]
    private let previewOnly:Bool
    init(previewOnly:Bool=false){self.previewOnly=previewOnly}
    static func displays()->[DisplayArea]{NSScreen.screens.compactMap {screen in
        guard let n=screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else{return nil}
        // Intentionally keep menu bar and Dock outside the covered area.
        return DisplayArea(id:n.uint32Value,frame:screen.visibleFrame)
    }}
    func show(_ plan:SessionPlan,exit:@escaping ()->Void)->Bool {
        hide()
        guard plan.areas.allSatisfy({area in Self.displays().contains(area)}) else{return false}
        for area in plan.areas {
            let p=ShieldPanel(contentRect:area.frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
            p.isReleasedWhenClosed=false;p.isOpaque=plan.mode == .black;p.backgroundColor = .clear;p.hasShadow=false
            p.level = .floating // never screenSaver, statusBar, modalPanel or security window levels
            p.collectionBehavior = [.transient,.fullScreenAuxiliary]
            p.hidesOnDeactivate=false;p.isMovable=false;p.ignoresMouseEvents=false;p.acceptsMouseMovedEvents=false
            p.contentView=ShieldView(frame:CGRect(origin:.zero,size:area.frame.size),mode:plan.mode,opacity:plan.opacity,exit:exit)
            p.setFrame(area.frame,display:false)
            panels.append(p)
        }
        if !previewOnly {for p in panels {p.orderFrontRegardless()}}
        return !panels.isEmpty
    }
    func hide(){for p in panels {p.orderOut(nil);p.close()};panels.removeAll()}
    var count:Int{panels.count}
}
