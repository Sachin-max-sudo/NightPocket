import AppKit
import SwiftUI

@main @MainActor final class NightPocketApp:NSObject,NSApplicationDelegate {
    let state=DashboardState();let overlay=NativeOverlay();let power=SystemIdlePower();let hotkey=EmergencyHotKey()
    lazy var session=SessionController(overlay:overlay,power:power)
    var window:NSWindow?;var item:NSStatusItem?;var watchers:[NSObjectProtocol]=[]
    static func main(){
        let args=CommandLine.arguments
        if args.contains("--self-test") {let success=SelfTest.run();if !success{exit(1)};return}
        if let i=args.firstIndex(of:"--render-preview"),i+1<args.count {let ok=SelfTest.renderPreview(URL(fileURLWithPath:args[i+1]));if !ok{exit(1)};return}
        let app=NSApplication.shared;app.setActivationPolicy(.regular);let delegate=NightPocketApp();app.delegate=delegate;withExtendedLifetime(delegate){app.run()}
    }
    func applicationDidFinishLaunching(_ notification:Notification){
        state.onStart={[weak self] in self?.start()};state.onStop={[weak self] in self?.session.stop()};state.onRetry={[weak self] in self?.retryHotKey()};state.onRefresh={[weak self] in self?.refreshDisplays()}
        session.onChange={[weak self] in self?.update()};session.onStatus={[weak self] status in self?.state.status=status}
        hotkey.action={[weak self] in self?.session.stop(reason:"Emergency shortcut: display restored")};retryHotKey();refreshDisplays()
        let panel=NSWindow(contentRect:NSRect(x:0,y:0,width:470,height:740),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        panel.title="NightPocket";panel.contentViewController=NSHostingController(rootView:Dashboard(s:state));panel.isReleasedWhenClosed=false;panel.center();window=panel;panel.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)
        item=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength);item?.button?.image=NSImage(systemSymbolName:"moon.stars",accessibilityDescription:"NightPocket");item?.button?.toolTip="NightPocket · Safe visual shield";updateMenu()
        let workspace=NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification,NSWorkspace.screensDidSleepNotification,NSWorkspace.sessionDidResignActiveNotification,NSWorkspace.activeSpaceDidChangeNotification] {
            watchers.append(workspace.addObserver(forName:name,object:nil,queue:.main){[weak self] _ in Task{@MainActor in self?.session.stop(reason:"System state changed; display restored")}})
        }
        watchers.append(NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,object:nil,queue:.main){[weak self] _ in Task{@MainActor in self?.session.stop(reason:"Display arrangement changed; display restored");self?.refreshDisplays()}})
        // Additional best-effort lock event from system; workspace session/sleep and window levels are independent safeguards.
        watchers.append(DistributedNotificationCenter.default().addObserver(forName:Notification.Name("com.apple.screenIsLocked"),object:nil,queue:.main){[weak self] _ in Task{@MainActor in self?.session.stop(reason:"Screen locked; display restored")}})
    }
    func refreshDisplays(){state.displays=NativeOverlay.displays();if !state.displays.contains(where:{$0.id==state.displayID}){state.displayID=state.displays.first?.id}}
    func retryHotKey(){state.shortcutReady=hotkey.register();if !state.shortcutReady {state.status="Emergency shortcut unavailable; shield disabled."}else{state.status="Ready · emergency exit \(stopKeyLabel)"}}
    func start(){refreshDisplays();guard state.shortcutReady else{return}
        let prefs=UserDefaults(suiteName:"in.nightpocket.macos.beta")
        if prefs?.bool(forKey:"exitTutorialSeen") != true {
            let alert=NSAlert();alert.messageText="Before starting NightPocket";alert.informativeText="This covers the selected work areas, not the hardware backlight. Exit with the visible button, double-click, menu bar Stop or \(stopKeyLabel). A timer ends the session. Try Dim and one minute first. This is not a device lock.";alert.addButton(withTitle:"Start selected mode");alert.addButton(withTitle:"Cancel");guard alert.runModal() == .alertFirstButtonReturn else{return};prefs?.set(true,forKey:"exitTutorialSeen")
        }
        if session.start(state.settings,areas:state.displays,emergencyKeyReady:state.shortcutReady){window?.orderOut(nil)}}
    func update(){state.active=session.active;state.remaining=session.remaining;updateMenu()}
    func updateMenu(){let menu=NSMenu();let open=NSMenuItem(title:"Open NightPocket",action:#selector(openDashboard),keyEquivalent:"");open.target=self;menu.addItem(open);let startStop=NSMenuItem(title:session.active ? "Stop shield · \(stopKeyLabel)" : "Start configured shield",action:#selector(toggle),keyEquivalent:"");startStop.target=self;startStop.isEnabled=session.active || state.shortcutReady;menu.addItem(startStop);menu.addItem(.separator());let quit=NSMenuItem(title:"Quit NightPocket",action:#selector(quitApp),keyEquivalent:"q");quit.target=self;menu.addItem(quit);item?.menu=menu;item?.button?.image=NSImage(systemSymbolName:session.active ? "moon.fill":"moon.stars",accessibilityDescription:"NightPocket")}
    @objc func openDashboard(){if session.active {session.stop(reason:"Opened controls; display restored")};window?.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)}
    @objc func toggle(){if session.active{session.stop()}else{start()}}
    @objc func quitApp(){session.stop();NSApp.terminate(nil)}
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {false}
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {openDashboard();return true}
    func applicationWillTerminate(_ notification:Notification){session.stop();hotkey.unregister()}
}
