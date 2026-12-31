import AppKit
import SwiftUI
import ServiceManagement

@MainActor private final class MenuStartPrompt:NSObject,NSWindowDelegate {
    let panel:NSPanel;let startButton:NSButton;let cancelButton:NSButton
    private var completion:((Bool)->Void)?
    init(message:String,details:String,buttonTitle:String,cancelTitle:String,completion:@escaping(Bool)->Void){
        panel=NSPanel(contentRect:NSRect(x:0,y:0,width:390,height:185),styleMask:[.titled,.closable,.utilityWindow],backing:.buffered,defer:false)
        startButton=NSButton(title:buttonTitle,target:nil,action:nil);cancelButton=NSButton(title:cancelTitle,target:nil,action:nil);self.completion=completion
        super.init()
        panel.title="KeepMoon";panel.isReleasedWhenClosed=false;panel.hidesOnDeactivate=false;panel.isFloatingPanel=true;panel.delegate=self
        let icon=NSImageView(image:KeepMoonGlyph.image(size:28));icon.contentTintColor = .secondaryLabelColor
        icon.widthAnchor.constraint(equalToConstant:28).isActive=true;icon.heightAnchor.constraint(equalToConstant:28).isActive=true
        let heading=NSTextField(labelWithString:message);heading.font = .systemFont(ofSize:17,weight:.semibold)
        let header=NSStackView(views:[icon,heading]);header.orientation = .horizontal;header.alignment = .centerY;header.spacing=10
        let body=NSTextField(wrappingLabelWithString:details);body.font = .systemFont(ofSize:13);body.textColor = .secondaryLabelColor
        startButton.bezelStyle = .rounded;cancelButton.bezelStyle = .rounded;startButton.target=self;startButton.action=#selector(accept);cancelButton.target=self;cancelButton.action=#selector(cancel);cancelButton.keyEquivalent="\u{1b}"
        // Require a deliberate click, not an accidental Return from menu tracking.
        let spacer=NSView();let buttons=NSStackView(views:[spacer,cancelButton,startButton]);buttons.orientation = .horizontal;buttons.alignment = .centerY;buttons.spacing=8
        let stack=NSStackView(views:[header,body,buttons]);stack.orientation = .vertical;stack.alignment = .leading;stack.spacing=16;stack.translatesAutoresizingMaskIntoConstraints=false
        let content=NSView();panel.contentView=content;content.addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo:content.leadingAnchor,constant:18),stack.trailingAnchor.constraint(equalTo:content.trailingAnchor,constant:-18),stack.topAnchor.constraint(equalTo:content.topAnchor,constant:18),body.widthAnchor.constraint(equalTo:stack.widthAnchor),buttons.widthAnchor.constraint(equalTo:stack.widthAnchor)])
        panel.center()
    }
    func show(){NSApp.activate(ignoringOtherApps:true);panel.makeKeyAndOrderFront(nil)}
    private func finish(_ ok:Bool){guard let callback=completion else{return};completion=nil;panel.orderOut(nil);DispatchQueue.main.async{callback(ok)}}
    @objc private func accept(){finish(true)}
    @objc private func cancel(){finish(false)}
    func windowShouldClose(_ sender:NSWindow)->Bool{finish(false);return false}
}


@main @MainActor final class NightPocketApp:NSObject,NSApplicationDelegate,NSMenuDelegate,NSWindowDelegate {
    let state=DashboardState(persist:!CommandLine.arguments.contains("--lid-sheet-smoke-test") && !CommandLine.arguments.contains("--timer-sheet-smoke-test") && !CommandLine.arguments.contains("--dock-smoke-test") && !CommandLine.arguments.contains("--menu-start-smoke-test"));let overlay=NativeOverlay();let power=SystemIdlePower();let hotkey=EmergencyHotKey();let standalonePower=StandaloneAwake();let lidTrial=SupervisedLidTrial()
    lazy var session=SessionController(overlay:overlay,power:power)
    var window:NSWindow?;var item:NSStatusItem?;var watchers:[NSObjectProtocol]=[]
    private var menuOpen=false;private var menuStatus:NSMenuItem?
    private weak var lidMenuCheckbox:NSButton?
    private var lidDialogPending=false
    private var timerSheetPending=false
    private var pendingLinked:(ShieldSettings,ExitShortcut)?
    private var linkedShield=false
    private var singlePending=false
    private var singleActive=false
    private let singleDisplayPower=SystemIdlePower()
    private var updateRequest:UpdateRequest?
    private var availableUpdate:MacUpdate?
    static func main(){
        let args=CommandLine.arguments
        if args.contains("--lid-service-status") {exit(SupervisedLidTrial.readOnlyStatus() ? 0:1)}
        if args.contains("--refresh-lid-helper") {
            let bundle=Bundle.main.bundleURL.appendingPathComponent("Contents",isDirectory:true)
            guard LidHelperPolicy.configured,
                  FileManager.default.isExecutableFile(atPath:bundle.appendingPathComponent("MacOS/NightPocketClosedLidHelper").path),
                  FileManager.default.isReadableFile(atPath:bundle.appendingPathComponent("Library/LaunchDaemons/"+LidHelperPolicy.plist).path) else {
                print("Refusing helper replacement: signed helper not configured in this build");exit(2)
            }
            let svc=SMAppService.daemon(plistName:LidHelperPolicy.plist)
            do {
                if svc.status == .enabled || svc.status == .requiresApproval {
                    if svc.status == .enabled && !SupervisedLidTrial.readOnlyStatus(){print("Refusing helper replacement: inactive state not confirmed");exit(2)}
                    try svc.unregister();print("Previous helper unregistered")
                }
                try svc.register();print("New helper registration status=\(svc.status.rawValue)")
                if svc.status != .enabled {exit(3)}
                return
            }catch{print("Helper registration requires attention: \(error.localizedDescription)");exit(4)}
        }
        if args.contains("--helper-status") {
            let contents=Bundle.main.bundleURL.appendingPathComponent("Contents",isDirectory:true)
            let plist=contents.appendingPathComponent("Library/LaunchDaemons/"+LidHelperPolicy.plist)
            let helper=contents.appendingPathComponent("MacOS/NightPocketClosedLidHelper")
            print("helper=\(FileManager.default.isExecutableFile(atPath:helper.path)) plist=\(FileManager.default.isReadableFile(atPath:plist.path)) status=\(SMAppService.daemon(plistName:LidHelperPolicy.plist).status.rawValue) configured=\(LidHelperPolicy.configured)")
            return
        }
        if args.contains("--self-test") {let success=SelfTest.run();if !success{exit(1)};return}
        if let i=args.firstIndex(of:"--render-preview"),i+1<args.count {let ok=SelfTest.renderPreview(URL(fileURLWithPath:args[i+1]));if !ok{exit(1)};return}
        if args.contains("--lid-sheet-smoke-test"){runLidSheetSmokeTest();return}
        if args.contains("--timer-sheet-smoke-test"){runTimerSheetSmokeTest();return}
        if args.contains("--dock-smoke-test"){runDockSmokeTest();return}
        if args.contains("--menu-start-smoke-test"){runMenuStartSmokeTest();return}
        let app=NSApplication.shared;let delegate=NightPocketApp();app.setActivationPolicy(delegate.state.showDockIcon ? .regular : .accessory);app.delegate=delegate;withExtendedLifetime(delegate){app.run()}
    }

    private static func runDockSmokeTest(){
        let app=NSApplication.shared;let fixture=NightPocketApp()
        let panel=NSWindow(contentRect:NSRect(x:0,y:0,width:470,height:650),styleMask:[.titled,.closable,.resizable],backing:.buffered,defer:false)
        panel.title="KeepMoon — Dock preference test";panel.center();panel.contentViewController=NSHostingController(rootView:Dashboard(s:fixture.state));fixture.window=panel
        app.setActivationPolicy(.regular);panel.makeKeyAndOrderFront(nil);app.activate(ignoringOtherApps:true)
        func fail(_ reason:String){print("FAIL "+reason);fflush(stdout);panel.orderOut(nil);exit(1)}
        DispatchQueue.main.asyncAfter(deadline:.now()+0.25){
            guard app.activationPolicy() == .regular,panel.isVisible else{fail("dashboard policy fixture");return}
            fixture.setDockIcon(true)
            guard fixture.state.showDockIcon,app.activationPolicy() == .regular else{fail("same-policy save failed");return}
            panel.orderOut(nil);fixture.refreshDockPolicy(windowVisible:false)
            guard app.activationPolicy() == .regular else{fail("Dock icon hidden despite preference");return}
            fixture.refreshDockPolicy(windowVisible:true);panel.makeKeyAndOrderFront(nil)
            fixture.setDockIcon(false)
            guard !fixture.state.showDockIcon,app.activationPolicy() == .regular else{fail("same-policy off failed");return}
            panel.orderOut(nil);fixture.refreshDockPolicy(windowVisible:false)
            guard app.activationPolicy() == .accessory else{fail("menu-bar-only restore failed");return}
            let glyph=KeepMoonGlyph.image(size:18)
            guard glyph.isTemplate,glyph.size == NSSize(width:18,height:18),KeepMoonGlyph.image(size:18,active:true).isTemplate else{fail("brand template invalid");return}
            print("PASS Dock preference on/off saves while already regular; closed window retains/removes Dock as chosen; branded menu template ready");fflush(stdout);exit(0)
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+6){fail("Dock test timed out")}
        withExtendedLifetime(fixture){app.run()}
    }
    private static func runLidSheetSmokeTest(){
        let app=NSApplication.shared
        let fixture=NightPocketApp()
        let panel=NSWindow(contentRect:NSRect(x:0,y:0,width:470,height:650),styleMask:[.titled,.closable,.resizable],backing:.buffered,defer:false)
        panel.title="KeepMoon — cancel-only sheet test";panel.center();panel.contentViewController=NSHostingController(rootView:Dashboard(s:fixture.state));fixture.window=panel
        fixture.state.onClosedLidSetup={[weak fixture] in fixture?.scheduleLidSetup()}
        app.setActivationPolicy(.regular);panel.makeKeyAndOrderFront(nil)
        func fail(_ reason:String){print("FAIL "+reason);fflush(stdout);panel.orderOut(nil);exit(1)}
        var attempts=0
        func attempt(){
            fixture.state.onClosedLidSetup();fixture.state.onClosedLidSetup()
            DispatchQueue.main.asyncAfter(deadline:.now()+0.7){
                guard fixture.lidDialogPending,let sheet=panel.attachedSheet,sheet.isVisible,app.modalWindow==nil else{fail("attached sheet absent, hidden, or app-modal");return}
                panel.endSheet(sheet,returnCode:.cancel)
                DispatchQueue.main.asyncAfter(deadline:.now()+0.7){
                    guard panel.attachedSheet==nil,!fixture.lidDialogPending,!fixture.state.lidChecked,!fixture.lidTrial.inProgress,!fixture.session.active else{fail("cancel did not clear sheet/pending state");return}
                    attempts+=1
                    if attempts<2 {attempt()}
                    else {print("PASS two dashboard Closed-Lid sheet open/cancel cycles, duplicate prevention, no application-modal window or active power session");fflush(stdout);panel.orderOut(nil);exit(0)}
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+0.25){attempt()}
        DispatchQueue.main.asyncAfter(deadline:.now()+8){fail("sheet test timed out")}
        withExtendedLifetime(fixture){app.run()}
    }
    func applicationDidFinishLaunching(_ notification:Notification){
        state.onStart={[weak self] in self?.start()};state.onStop={[weak self] in self?.session.stop()};state.onRetry={[weak self] in self?.retryHotKey()};state.onRefresh={[weak self] in self?.refreshDisplays()};state.onApplyShortcut={[weak self] choice in self?.applyShortcut(choice)};state.onToggleAwake={[weak self] enabled in self?.setStandaloneAwake(enabled)};state.onDockIcon={[weak self] show in self?.setDockIcon(show)};state.onClosedLidSetup={[weak self] in self?.scheduleLidSetup()};state.onChooseDuration={[weak self] in self?.scheduleTimerSheet()};state.onCheckUpdates={[weak self] in self?.checkForUpdates()};state.onOpenUpdate={[weak self] in self?.openUpdateRelease()}
        lidTrial.onChange={[weak self] active,message in
            guard let self else{return};self.state.lidTrialActive=active;self.state.status=message
            self.state.lidRemaining=active ? self.lidTrial.remaining:0
            if active && self.state.lidDuration==0 {self.state.lidDuration=Double(self.state.minutes*60)}
            if !active {self.state.lidDuration=0}
            if active,let (settings,shortcut)=self.pendingLinked {
                self.pendingLinked=nil
                guard self.state.lidArmed,!self.session.active,self.state.settings==settings,self.state.shortcut==shortcut,self.state.shortcutReady,self.lidTrial.remaining>=15 else{self.lidTrial.stop(reason:"Linked start cancelled: settings or recovery changed");self.state.status="Linked start cancelled: settings or recovery changed";return}
                var actual=settings;actual.duration=min(settings.duration,self.lidTrial.remaining);actual.keepAwake=true
                self.linkedShield=true;self.overlay.shortcutLabel=shortcut.label
                if self.session.start(actual,areas:self.state.displays,emergencyKeyReady:self.state.shortcutReady,followLidTrial:true){self.window?.orderOut(nil);self.refreshDockPolicy(windowVisible:false);self.state.status="Linked Black Screen and Closed-Lid Awake active"}
                else{self.linkedShield=false;self.lidTrial.stop(reason:"Linked visual shield could not start")}
            }else if active && self.singlePending {
                self.singlePending=false
                if self.singleDisplayPower.holdDisplayAwake(){self.singleActive=true;self.state.status="Single Mode active · display awake"}
                else{self.singleActive=false;self.lidTrial.stop(reason:"Display-awake request failed");self.state.status="Display-awake request failed; Single Mode stopped"}
            }else if !active && !self.lidTrial.inProgress {
                self.state.lastLidResult=message;NSLog("Closed-Lid result: %@",message)
                self.singlePending=false;self.singleActive=false;self.singleDisplayPower.release()
                if self.pendingLinked != nil {self.state.lidArmed=false};self.pendingLinked=nil
                if self.linkedShield{self.linkedShield=false;self.state.lidArmed=false;self.session.stop(reason:"Linked lid session ended; Black Screen restored");self.state.status=message}else{self.session.finishLidTrial()}
            }
            self.updateMenu()
        }
        session.onChange={[weak self] in guard let self else{return};if !self.session.active && self.linkedShield{self.linkedShield=false;self.state.lidArmed=false;self.lidTrial.stop(reason:self.state.status)};self.update()};session.onStatus={[weak self] status in self?.state.status=status;NSLog("Visual shield status: %@",status)}
        hotkey.action={[weak self] in guard let self else{return};if self.state.recordingShortcut{self.state.showShortcutCandidate(self.state.shortcut)}else{self.session.stop(reason:"Emergency shortcut: display restored");if self.singlePending || self.singleActive {self.singlePending=false;self.singleActive=false;self.singleDisplayPower.release();self.lidTrial.stop(reason:"Emergency shortcut")}}};retryHotKey();refreshDisplays()
        let panel=NSWindow(contentRect:NSRect(x:0,y:0,width:470,height:650),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        panel.delegate=self;panel.title="KeepMoon";panel.contentViewController=NSHostingController(rootView:Dashboard(s:state));panel.isReleasedWhenClosed=false;panel.center();window=panel;if state.showDockIcon || CommandLine.arguments.contains("--open-dashboard"){openDashboard()}else{panel.orderOut(nil)}
        item=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength);item?.button?.image=KeepMoonGlyph.image(size:18);item?.button?.toolTip="KeepMoon · Safe visual shield";updateMenu()
        watchers.append(NotificationCenter.default.addObserver(forName:NSWindow.willCloseNotification,object:panel,queue:.main){[weak self] _ in Task{@MainActor in self?.state.cancelShortcutCapture()}})
        let workspace=NSWorkspace.shared.notificationCenter
        watchers.append(workspace.addObserver(forName:NSWorkspace.willSleepNotification,object:nil,queue:.main){[weak self] _ in Task{@MainActor in self?.pendingLinked=nil;self?.setStandaloneAwake(false);self?.lidTrial.stop(reason:"macOS system sleep")}})
        watchers.append(workspace.addObserver(forName:NSWorkspace.sessionDidResignActiveNotification,object:nil,queue:.main){[weak self] _ in Task{@MainActor in self?.pendingLinked=nil;self?.setStandaloneAwake(false);self?.lidTrial.stop(reason:"macOS user session inactive")}})
        for name in [NSWorkspace.willSleepNotification,NSWorkspace.sessionDidResignActiveNotification] {
            watchers.append(workspace.addObserver(forName:name,object:nil,queue:.main){[weak self] _ in Task{@MainActor in self?.session.stop(reason:"System state changed; display restored")}})
        }
        watchers.append(workspace.addObserver(forName:NSWorkspace.screensDidSleepNotification,object:nil,queue:.main){[weak self] _ in Task{@MainActor in
            guard let self else{return};if self.lidTrial.confirmedActive && self.session.followsLidTrial {self.session.suspendForDisplayTransition()}else{self.session.stop(reason:"Display slept; display restored")}
        }})
        watchers.append(workspace.addObserver(forName:NSWorkspace.screensDidWakeNotification,object:nil,queue:.main){[weak self] _ in Task{@MainActor in
            guard let self,self.lidTrial.confirmedActive else{return};self.refreshDisplays();_ = self.session.resumeAfterDisplayTransition(areas:self.state.displays,emergencyKeyReady:self.state.shortcutReady)
        }})
        watchers.append(workspace.addObserver(forName:NSWorkspace.activeSpaceDidChangeNotification,object:nil,queue:.main){[weak self] _ in Task{@MainActor in if self?.session.active == true {self?.overlay.refreshAfterSpaceChange()}}})
        watchers.append(NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,object:nil,queue:.main){[weak self] _ in Task{@MainActor in guard let self else{return};self.refreshDisplays();if self.lidTrial.confirmedActive && self.session.followsLidTrial {self.session.suspendForDisplayTransition();_ = self.session.resumeAfterDisplayTransition(areas:self.state.displays,emergencyKeyReady:self.state.shortcutReady)}else{self.session.stop(reason:"Display arrangement changed; display restored")}}})
        // Additional best-effort lock event from system; workspace session/sleep and window levels are independent safeguards.
        watchers.append(DistributedNotificationCenter.default().addObserver(forName:Notification.Name("com.apple.screenIsLocked"),object:nil,queue:.main){[weak self] _ in Task{@MainActor in self?.pendingLinked=nil;self?.session.stop(reason:"Screen locked; display restored");self?.lidTrial.stop(reason:"Screen locked")}})
    }
    func setStandaloneAwake(_ enabled:Bool){
        if enabled{
            if standalonePower.start(){state.standaloneAwake=true;state.status="Keep Mac Awake active · display may sleep"}
            else{state.standaloneAwake=false;state.status="macOS declined Keep Mac Awake"}
        }else{standalonePower.stop();state.standaloneAwake=false;state.status="Keep Mac Awake off"}
        updateMenu()
    }
    // Explicitly initiated check; no update UI can dismiss or stop an active shield.
    @objc func checkForUpdates(){
        guard updateRequest == nil,!session.active,!lidTrial.inProgress,pendingLinked == nil,!confirmationPending,!lidDialogPending,!timerSheetPending,!state.recordingShortcut else{return}
        availableUpdate=nil;state.updateAvailable=false;state.updateChecking=true;state.updateStatus=state.t("Checking GitHub…","GitHub पर अपडेट जाँच रहे हैं…");updateMenu()
        let request=UpdateRequest{[weak self] result in
            Task{@MainActor in
                guard let self else{return}
                self.updateRequest=nil;self.state.updateChecking=false
                switch result{
                case .success(let found):
                    if let found,let current=UpdateVersion.parse(Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.2.24"),found.version>current {
                        self.availableUpdate=found;self.state.updateAvailable=true
                        self.state.updateStatus=self.state.t("Update available: ","अपडेट उपलब्ध: ")+found.version.description+(found.isPrerelease ? " · Beta":"")
                    }else if found != nil {
                        self.state.updateStatus=self.state.t("Your Mac build is up to date.","आपका Mac संस्करण अपडेट है।")
                    }else{
                        self.state.updateStatus=self.state.t("No compatible Mac download found.","Mac के लिए उपयुक्त डाउनलोड नहीं मिला।")
                    }
                case .failure:
                    self.state.updateStatus=self.state.t("Could not check GitHub. Try again later.","GitHub जाँच नहीं हो सकी। बाद में प्रयास करें।")
                }
                self.updateMenu()
            }
        }
        updateRequest=request;request.start()
    }
    @objc func openUpdateRelease(){
        guard let update=availableUpdate,!session.active,!lidTrial.inProgress,pendingLinked == nil else{return}
        NSWorkspace.shared.open(update.releaseURL)
    }
    @objc func toggleStandaloneAwake(){setStandaloneAwake(!standalonePower.active)}
    static func dockPolicy(keepDock:Bool,windowVisible:Bool)->NSApplication.ActivationPolicy {keepDock || windowVisible ? .regular:.accessory}
    func refreshDockPolicy(windowVisible:Bool){let policy=Self.dockPolicy(keepDock:state.showDockIcon,windowVisible:windowVisible);if NSApp.activationPolicy() != policy {_=NSApp.setActivationPolicy(policy)}}
    func setDockIcon(_ show:Bool){
        let desired=Self.dockPolicy(keepDock:show,windowVisible:window?.isVisible == true)
        // macOS may return false when activation policy was already the requested value.
        // Saving preference is still valid in that no-op case (dashboard already regular).
        if NSApp.activationPolicy() != desired && !NSApp.setActivationPolicy(desired) {state.status="macOS could not change Dock visibility";return}
        state.showDockIcon=show;state.status=show ? "Keep Dock icon when closed" : "Dock while dashboard is open · menu bar when closed"
        updateMenu()
    }
    @objc func toggleDockIcon(){setDockIcon(!state.showDockIcon)}
    func refreshDisplays(){state.displays=NativeOverlay.displays();if !state.displays.contains(where:{$0.id==state.displayID}){state.displayID=state.displays.first?.id}}
    func retryHotKey(){
        let preferred=state.shortcut
        if hotkey.register(preferred){state.shortcutReady=true;state.status="Ready · emergency exit \(preferred.label)"}
        else if preferred != .n && hotkey.register(.n){state.shortcut = .n;state.shortcutDraft = .n;state.shortcutReady=true;state.status="Saved shortcut unavailable; default restored · \(state.shortcut.label)"}
        else{state.shortcutReady=hotkey.registered != nil;state.status=state.shortcutReady ? "Existing shortcut retained · \(state.shortcut.label)" : "Emergency shortcut unavailable; shield disabled."}
    }
    func applyShortcut(_ choice:ExitShortcut){
        guard !session.active else{return}
        if hotkey.register(choice){state.shortcut=choice;state.shortcutDraft=choice;state.shortcutReady=true;state.status="Shortcut updated · \(choice.label)"}
        else{state.shortcutReady=hotkey.registered != nil;state.shortcutDraft=state.shortcut;state.status=state.shortcutReady ? "That shortcut is unavailable; previous shortcut retained · \(state.shortcut.label)" : "Shortcut unavailable; shield disabled."}
        updateMenu()
    }
    // Present confirmations as attached, nonblocking sheets. Opening the
    // dashboard from the menu promotes it before presenting the sheet.
    private var confirmationPending=false
    private var menuStartPrompt:MenuStartPrompt?
    private var menuStartTestExecutor:((ShieldSettings,ExitShortcut)->Bool)?
    private func confirmStart(_ alert:NSAlert, then:@escaping (Bool)->Void){
        guard !confirmationPending,!lidDialogPending,!timerSheetPending else{return}
        confirmationPending=true
        DispatchQueue.main.async { [weak self] in
            guard let self else{return}
            self.openDashboard()
            guard let panel=self.window, panel.attachedSheet == nil else{self.confirmationPending=false;then(false);return}
            alert.beginSheetModal(for:panel){[weak self] result in
                DispatchQueue.main.async {
                    guard let self else{return}
                    self.confirmationPending=false
                    then(result == .alertFirstButtonReturn)
                }
            }
        }
    }
    // Menu-bar entry path. Confirmation is its own small nonmodal panel; it
    // never calls openDashboard or makes a hidden dashboard visible.
    private func startFromMenu(){
        refreshDisplays()
        guard !confirmationPending,!lidDialogPending,!timerSheetPending,pendingLinked==nil,!session.active,(!lidTrial.inProgress || lidTrial.confirmedActive),state.shortcutReady,!state.recordingShortcut,state.shortcutCandidate==nil else{return}
        let settings=state.settings,shortcut=state.shortcut,linked=state.lidArmed
        if linked && (settings.manual || !SupervisedLidTrial.validLinkedDuration(Int(settings.duration))){
            state.status="For linked Closed-Lid, choose a timer of 1–120 minutes or disable Closed-Lid";updateMenu();return
        }
        let mode=settings.mode == .black ? state.t("Black Screen","काली स्क्रीन") : state.t("Dim Screen","मद्धम स्क्रीन")
        let duration=settings.manual ? state.t("Manual · until exit","मैनुअल · बंद करने तक") : state.durationLabel(state.minutes)
        let coverage=settings.allDisplays ? state.t("All displays","सभी स्क्रीन") : state.t("Selected display","चुनी स्क्रीन")
        let linkedText=linked ? " · Closed-Lid Linked":""
        let details="\(mode) · \(duration) · \(coverage)\(linkedText)\n"+state.t("Exit: double-click or ","बाहर निकलें: डबल-क्लिक या ")+shortcut.label+state.t(". This is a visual cover, not a lock.","। यह विजुअल कवर है, लॉक नहीं।")
        confirmationPending=true
        DispatchQueue.main.async {[weak self] in
            guard let self else{return}
            let prompt=MenuStartPrompt(message:self.state.t("Start selected mode?","चुना मोड शुरू करें?"),details:details,buttonTitle:self.state.t("Start selected mode","चुना मोड शुरू करें"),cancelTitle:self.state.t("Cancel","रद्द करें")){[weak self] ok in
                guard let self else{return}
                self.menuStartPrompt=nil;self.confirmationPending=false
                self.refreshDockPolicy(windowVisible:self.window?.isVisible == true)
                guard ok else{return}
                guard self.state.lidArmed==linked,self.state.settings==settings,self.state.shortcut==shortcut,self.state.shortcutReady,!self.session.active else{self.state.status="Settings changed; start again";self.updateMenu();return}
                if let execute=self.menuStartTestExecutor { _=execute(settings,shortcut);return }
                if self.startConfirmedShield(settings,shortcut:shortcut){UserDefaults(suiteName:"in.nightpocket.macos.beta")?.set(true,forKey:"exitTutorialSeen")}
            }
            self.menuStartPrompt=prompt;prompt.show()
        }
    }
    private static func runMenuStartSmokeTest(){
        let app=NSApplication.shared;let fixture=NightPocketApp()
        let dashboard=NSWindow(contentRect:NSRect(x:0,y:0,width:470,height:650),styleMask:[.titled,.closable,.resizable],backing:.buffered,defer:false)
        dashboard.title="KeepMoon — menu-start test dashboard";dashboard.delegate=fixture;dashboard.contentViewController=NSHostingController(rootView:Dashboard(s:fixture.state));fixture.window=dashboard
        fixture.state.shortcutReady=true;fixture.state.minutes=15;fixture.state.lidArmed=true
        var accepted=0;var rightSettings=false
        fixture.menuStartTestExecutor={settings,key in accepted+=1;rightSettings=settings.mode == .black && settings.duration==900 && key==fixture.state.shortcut && fixture.state.lidArmed;return true}
        app.setActivationPolicy(.regular);dashboard.makeKeyAndOrderFront(nil)
        func fail(_ reason:String){print("FAIL "+reason);fflush(stdout);dashboard.orderOut(nil);exit(1)}
        DispatchQueue.main.asyncAfter(deadline:.now()+0.25){
            // Exact titlebar X callback used by the running app.
            dashboard.performClose(nil)
            guard !dashboard.isVisible,app.activationPolicy() == .accessory,!fixture.state.showDockIcon else{fail("cross close failed to switch to menu bar only");return}
            fixture.startFromMenu();fixture.startFromMenu()
            DispatchQueue.main.asyncAfter(deadline:.now()+0.45){
                guard let prompt=fixture.menuStartPrompt,prompt.panel.isVisible,!dashboard.isVisible,app.modalWindow==nil,fixture.confirmationPending else{fail("direct menu confirmation not visible or dashboard opened");return}
                prompt.cancelButton.performClick(nil)
                DispatchQueue.main.asyncAfter(deadline:.now()+0.35){
                    guard accepted==0,!fixture.confirmationPending,fixture.menuStartPrompt==nil,!dashboard.isVisible,app.activationPolicy() == .accessory else{fail("cancel changed session or Dock");return}
                    fixture.startFromMenu()
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.35){
                        guard let prompt=fixture.menuStartPrompt,prompt.panel.isVisible else{fail("prompt failed to reopen");return}
                        prompt.startButton.performClick(nil)
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.35){
                            guard accepted==1,rightSettings,!fixture.confirmationPending,!dashboard.isVisible,!fixture.session.active,!fixture.lidTrial.inProgress else{fail("selected-mode consent did not route once or power started");return}
                            fixture.openDashboard()
                            guard dashboard.isVisible,app.activationPolicy() == .regular else{fail("dashboard reopen failed");return}
                            dashboard.performClose(nil)
                            guard !dashboard.isVisible,app.activationPolicy() == .accessory else{fail("reclosed dashboard retained Dock");return}
                            print("PASS dashboard cross close/reopen regular-accessory policy; direct menu prompt no dashboard or modal; duplicate guard, cancel, exact selected-mode consent routed once to fake executor, no power activation");fflush(stdout);exit(0)
                        }
                    }
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+8){fail("menu start test timed out")}
        withExtendedLifetime(fixture){app.run()}
    }
    func start(){
        refreshDisplays()
        guard !confirmationPending,!lidDialogPending,!timerSheetPending,pendingLinked == nil,!session.active,(!lidTrial.inProgress || lidTrial.confirmedActive),state.shortcutReady,!state.recordingShortcut,state.shortcutCandidate == nil else{return}
        let settings=state.settings, shortcut=state.shortcut
        if state.lidArmed && (settings.manual || !SupervisedLidTrial.validLinkedDuration(Int(settings.duration))){state.status="For linked Closed-Lid, choose a timer of 1–120 minutes or disable Closed-Lid";return}
        if settings.manual {
            let alert=NSAlert();alert.messageText="Start manual Black Screen?"
            alert.informativeText="No auto-exit timer will run. Double-click the shield or press \(shortcut.label) to restore the display. Lock, screen sleep, display changes and quitting still restore it."
            alert.addButton(withTitle:"Start Manual");alert.addButton(withTitle:"Cancel")
            confirmStart(alert){[weak self] approved in if approved{self?.confirmTutorial(settings,shortcut:shortcut)}}
        }else{confirmTutorial(settings,shortcut:shortcut)}
    }
    private func confirmTutorial(_ settings:ShieldSettings,shortcut:ExitShortcut){
        guard !session.active,(!lidTrial.inProgress || lidTrial.confirmedActive),state.settings == settings,state.shortcut == shortcut,state.shortcutReady else{state.status="Settings changed; start again";return}
        let prefs=UserDefaults(suiteName:"in.nightpocket.macos.beta")
        if prefs?.bool(forKey:"exitTutorialSeen") != true {
            let alert=NSAlert();alert.messageText="Before starting KeepMoon";alert.informativeText="This visually covers selected displays, not the hardware backlight. Exit by double-click, moving the pointer to the bottom-right corner for Exit, or \(shortcut.label). A timer ends the session. Try Dim and one minute first. This is not a device lock.";alert.addButton(withTitle:"Start selected mode");alert.addButton(withTitle:"Cancel")
            confirmStart(alert){[weak self] approved in
                guard approved,let self else{return}
                if self.startConfirmedShield(settings,shortcut:shortcut){prefs?.set(true,forKey:"exitTutorialSeen")}
            }
        }else{_ = startConfirmedShield(settings,shortcut:shortcut)}
    }
    @discardableResult private func startConfirmedShield(_ settings:ShieldSettings,shortcut:ExitShortcut)->Bool {
        refreshDisplays()
        guard !session.active,(!lidTrial.inProgress || lidTrial.confirmedActive),state.settings == settings,state.shortcut == shortcut,state.shortcutReady,!state.recordingShortcut,state.shortcutCandidate == nil else{state.status="Settings changed; start again";return false}
        if state.lidArmed && !lidTrial.inProgress {
            guard !settings.manual,SupervisedLidTrial.validLinkedDuration(Int(settings.duration)),pendingLinked == nil else{state.status="Select 1–120 minutes for linked Closed-Lid";return false}
            pendingLinked=(settings,shortcut);lidTrial.start(seconds:Int(settings.duration));return true
        }
        overlay.shortcutLabel=shortcut.label
        var combinedSettings=settings
        let combined=lidTrial.confirmedActive && !singleActive
        if combined{combinedSettings.keepAwake=true}
        if session.start(combinedSettings,areas:state.displays,emergencyKeyReady:state.shortcutReady,followLidTrial:combined){window?.orderOut(nil);refreshDockPolicy(windowVisible:false);return true}
        return false
    }
    func update(){state.active=session.active;state.remaining=session.remaining;updateMenu()}
    private func menuItem(_ title:String,_ action:Selector,_ enabled:Bool=true,_ stateValue:NSControl.StateValue = .off)->NSMenuItem{
        let item=NSMenuItem(title:title,action:action,keyEquivalent:"");item.target=self;item.isEnabled=enabled;item.state=stateValue;return item
    }
    private func checkboxItem(_ title:String,_ action:Selector,_ checked:Bool,_ enabled:Bool=true)->NSMenuItem{
        let item=NSMenuItem(title:title,action:nil,keyEquivalent:"")
        let holder=NSView(frame:NSRect(x:0,y:0,width:340,height:25))
        let box=NSButton(checkboxWithTitle:title,target:self,action:action)
        box.controlSize = .small;box.font = .systemFont(ofSize:13)
        box.state=checked ? .on:.off;box.isEnabled=enabled
        box.frame=NSRect(x:14,y:2,width:320,height:21)
        box.setAccessibilityLabel(title);if action == #selector(requestClosedLidSetup(_:)){lidMenuCheckbox=box};holder.addSubview(box)
        item.view=holder;item.isEnabled=enabled;return item
    }
    @MainActor private final class TimerChoiceTarget:NSObject {
        var selection:Int?
        var choose:(Int)->Void={_ in}
        @objc func clicked(_ sender:NSButton){selection=sender.tag;choose(sender.tag)}
    }
    private func scheduleTimerSheet(){
        guard !session.active,!timerSheetPending,!lidDialogPending,!confirmationPending else{return}
        timerSheetPending=true
        DispatchQueue.main.async {[weak self] in self?.showTimerSheet()}
    }
    private func showTimerSheet(){
        guard !session.active,let panel=window,panel.attachedSheet==nil else{timerSheetPending=false;return}
        let alert=NSAlert();alert.messageText=state.t("Choose timer","टाइमर चुनें")
        alert.informativeText=state.t("Select a duration.","अवधि चुनें।")
        alert.addButton(withTitle:state.t("Cancel","रद्द करें")).keyEquivalent="\u{1b}"
        let target=TimerChoiceTarget()
        let grid=NSStackView();grid.orientation = .vertical;grid.alignment = .leading;grid.spacing=6
        let options=state.durationOptions
        for index in stride(from:0,to:options.count,by:2){
            let row=NSStackView();row.orientation = .horizontal;row.spacing=8;row.alignment = .centerY
            for value in options[index..<min(options.count,index+2)] {
                let label=(value==state.minutes ? "✓ ":"")+state.durationLabel(value)
                let button=NSButton(title:label,target:target,action:#selector(TimerChoiceTarget.clicked(_:)))
                button.tag=value;button.bezelStyle = .rounded;button.widthAnchor.constraint(equalToConstant:155).isActive=true
                row.addArrangedSubview(button)
            }
            grid.addArrangedSubview(row)
        }
        let custom=NSButton(title:state.t("Custom duration…","कस्टम अवधि…"),target:target,action:#selector(TimerChoiceTarget.clicked(_:)))
        custom.tag = -1;custom.bezelStyle = .rounded;custom.widthAnchor.constraint(equalToConstant:318).isActive=true;grid.addArrangedSubview(custom)
        grid.frame=NSRect(x:0,y:0,width:318,height:CGFloat((options.count+1)/2)*30+32)
        alert.accessoryView=grid
        target.choose={[weak alert,weak panel] _ in
            guard let alert,let panel,panel.attachedSheet===alert.window else{return}
            panel.endSheet(alert.window,returnCode:.alertSecondButtonReturn)
        }
        refreshDockPolicy(windowVisible:true);NSApp.activate(ignoringOtherApps:true);panel.makeKeyAndOrderFront(nil)
        alert.beginSheetModal(for:panel){[weak self] result in
            DispatchQueue.main.async {
                guard let self else{return};defer{self.timerSheetPending=false;self.updateMenu()}
                guard result == .alertSecondButtonReturn,let choice=target.selection,!self.session.active else{return}
                if choice == -1 {self.state.customHours=max(0,self.state.minutes)/60;self.state.customMinutes=max(0,self.state.minutes)%60;self.state.showCustomDuration=true}
                else if self.state.durationOptions.contains(choice){self.state.minutes=choice;self.state.showCustomDuration=false}
            }
        }
    }
    private static func runTimerSheetSmokeTest(){
        let app=NSApplication.shared;let fixture=NightPocketApp()
        let panel=NSWindow(contentRect:NSRect(x:0,y:0,width:470,height:650),styleMask:[.titled,.closable,.resizable],backing:.buffered,defer:false)
        panel.title="KeepMoon — timer test";panel.center();panel.contentViewController=NSHostingController(rootView:Dashboard(s:fixture.state));fixture.window=panel
        fixture.state.lidArmed=true;fixture.state.minutes=1;fixture.state.onChooseDuration={[weak fixture] in fixture?.scheduleTimerSheet()}
        app.setActivationPolicy(.regular);panel.makeKeyAndOrderFront(nil)
        func fail(_ reason:String){print("FAIL "+reason);fflush(stdout);panel.orderOut(nil);exit(1)}
        func button(_ view:NSView?,tag:Int)->NSButton?{
            guard let view else{return nil};if let b=view as? NSButton,b.tag==tag {return b}
            for sub in view.subviews{if let b=button(sub,tag:tag){return b}};return nil
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+0.25){
            fixture.state.onChooseDuration();fixture.state.onChooseDuration()
            DispatchQueue.main.asyncAfter(deadline:.now()+0.8){
                guard let sheet=panel.attachedSheet,sheet.isVisible,app.modalWindow==nil,let option=button(sheet.contentView,tag:15) else{fail("timer sheet not visible or option missing");return}
                option.performClick(nil)
                DispatchQueue.main.asyncAfter(deadline:.now()+0.7){
                    guard !fixture.timerSheetPending,fixture.state.minutes==15,fixture.state.lidArmed,panel.attachedSheet==nil else{fail("timer did not update while linked armed");return}
                    fixture.state.onChooseDuration()
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.7){
                        guard let sheet=panel.attachedSheet else{fail("timer sheet did not reopen");return}
                        panel.endSheet(sheet,returnCode:.cancel)
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.7){
                            guard fixture.state.minutes==15,!fixture.timerSheetPending,!fixture.session.active,!fixture.lidTrial.inProgress else{fail("cancel changed duration or activated power");return}
                            print("PASS linked-armed timer sheet: actual option click selected 15 min, repeated invocation guarded, reopen/cancel preserved duration, no application modal or power");fflush(stdout);panel.orderOut(nil);exit(0)
                        }
                    }
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+8){fail("timer test timed out")}
        withExtendedLifetime(fixture){app.run()}
    }
    // One async sheet flow covers every helper status. Never enter an app-wide modal loop.
    private func finishLidSetup(){
        lidDialogPending=false;syncLidCheck();state.objectWillChange.send();updateMenu()
    }
    private func presentLidSheet(_ alert:NSAlert,then:@escaping (NSApplication.ModalResponse)->Void){
        // Menu-bar invocation may come from a hidden window. Promote it, but never stop
        // a running shield implicitly or place a hidden sheet beneath that shield.
        guard !session.active,let panel=window,panel.attachedSheet == nil else{
            state.status=session.active ? "Stop the current Black Screen before changing Closed-Lid Awake":"Finish the open confirmation first"
            finishLidSetup();return
        }
        refreshDockPolicy(windowVisible:true)
        if panel.isMiniaturized {panel.deminiaturize(nil)}
        NSApp.activate(ignoringOtherApps:true);panel.makeKeyAndOrderFront(nil)
        if let cancel=alert.buttons.last,cancel.title == "Cancel" || cancel.title == "Continue" {cancel.keyEquivalent="\u{1b}"}
        alert.beginSheetModal(for:panel){[weak self] result in
            DispatchQueue.main.async {
                guard let self,self.lidDialogPending else{return}
                then(result)
            }
        }
    }
    private func showClosedLidSetup(){
        if state.lidArmed && !lidTrial.inProgress {state.lidArmed=false;pendingLinked=nil;state.status="Closed-Lid disabled";finishLidSetup();return}
        if lidTrial.inProgress {
            let a=NSAlert();a.messageText="Closed-Lid session running";a.informativeText="The helper will restore normal sleep automatically. Stop now to end the linked shield as well.";a.addButton(withTitle:"Stop session");a.addButton(withTitle:"Continue")
            presentLidSheet(a){[weak self] decision in
                guard let self else{return}
                if decision == .alertFirstButtonReturn && self.lidTrial.inProgress {
                    self.state.lidArmed=false;self.pendingLinked=nil;self.singlePending=false;self.singleActive=false;self.singleDisplayPower.release()
                    if self.linkedShield{self.session.stop(reason:"Linked session stopped")};self.lidTrial.stop(reason:"User stopped Closed-Lid")
                }
                self.finishLidSetup()
            };return
        }
        let alert=NSAlert();alert.messageText="Closed-Lid Awake · helper setup"
        guard LidHelperPolicy.configured else {
            alert.informativeText="This build is not signed for the independent helper. No power setting has changed."
            alert.addButton(withTitle:"OK");presentLidSheet(alert){[weak self] _ in self?.finishLidSetup()};return
        }
        let svc=SMAppService.daemon(plistName:LidHelperPolicy.plist)
        switch svc.status {
        case .notRegistered, .notFound:
            let contents=Bundle.main.bundleURL.appendingPathComponent("Contents",isDirectory:true)
            let plist=contents.appendingPathComponent("Library/LaunchDaemons/"+LidHelperPolicy.plist)
            let helper=contents.appendingPathComponent("MacOS/NightPocketClosedLidHelper")
            guard FileManager.default.isReadableFile(atPath:plist.path),FileManager.default.isExecutableFile(atPath:helper.path) else {
                alert.informativeText="Required embedded helper file is missing. Reinstall KeepMoon. No power settings changed."
                alert.addButton(withTitle:"OK");presentLidSheet(alert){[weak self] _ in self?.finishLidSetup()};return
            }
            alert.informativeText="Register the separately signed fixed-scope KeepMoon helper with macOS. This does not start a closed-lid session or modify sleep settings. macOS may request administrator approval. Live activation remains locked pending supervised recovery testing."
            alert.addButton(withTitle:"Register Helper");alert.addButton(withTitle:"Cancel")
            presentLidSheet(alert){[weak self] decision in
                guard let self else{return}
                guard decision == .alertFirstButtonReturn,!self.session.active,!self.lidTrial.inProgress else{self.finishLidSetup();return}
                do {try svc.register();self.state.status="Helper registered · macOS approval may be required"}
                catch {
                    self.state.status="Helper registration failed: "+error.localizedDescription
                    let failure=NSAlert();failure.messageText="Helper registration failed";failure.informativeText=error.localizedDescription;failure.addButton(withTitle:"OK")
                    self.presentLidSheet(failure){[weak self] _ in self?.finishLidSetup()};return
                }
                if svc.status == .enabled || svc.status == .requiresApproval {self.showClosedLidSetup()}
                else {
                    let result=NSAlert();result.messageText="Registration requested";result.informativeText="macOS returned status \(svc.status.rawValue). Reopen Closed-Lid Awake to check approval; no power override is active.";result.addButton(withTitle:"OK")
                    self.presentLidSheet(result){[weak self] _ in self?.finishLidSetup()}
                }
            };return
        case .requiresApproval:
            alert.informativeText="Registered: macOS approval is required in System Settings → General → Login Items & Extensions. No lid override is active."
            alert.addButton(withTitle:"Open System Settings");alert.addButton(withTitle:"Cancel")
            presentLidSheet(alert){[weak self] decision in
                if decision == .alertFirstButtonReturn {SMAppService.openSystemSettingsLoginItems()};self?.finishLidSetup()
            };return
        case .enabled:
            alert.messageText="Closed-Lid Awake"
            alert.informativeText="Linked: With Black Screen\nSingle: Without Black Screen"
            alert.addButton(withTitle:"Linked Mode");alert.addButton(withTitle:"Single Mode");alert.addButton(withTitle:"Cancel")
            presentLidSheet(alert){[weak self] decision in
                guard let self else{return}
                defer {self.finishLidSetup()}
                if decision == .alertFirstButtonReturn {
                    guard !self.session.active,!self.lidTrial.inProgress else{self.state.status="Stop current session before enabling Linked Mode";return}
                    self.state.lidArmed=true;self.state.status="Linked Mode ready · choose a timer and Start"
                }else if decision == .alertSecondButtonReturn {
                    guard !self.session.active,!self.lidTrial.inProgress,!self.state.settings.manual,SupervisedLidTrial.validLinkedDuration(Int(self.state.settings.duration)) else{self.state.status="Single Mode requires a 1–120 minute timer and no active shield";return}
                    self.state.lidArmed=false;self.singlePending=true;self.state.status="Starting Single Mode…";self.lidTrial.start(seconds:Int(self.state.settings.duration))
                }
            };return
        @unknown default:
            alert.informativeText="Unknown registration status. No power setting has changed."
        }
        alert.addButton(withTitle:"OK");presentLidSheet(alert){[weak self] _ in self?.finishLidSetup()}
    }
    private func syncLidCheck(){lidMenuCheckbox?.state=state.lidChecked ? .on:.off}
    private func scheduleLidSetup(){
        guard !lidDialogPending,!confirmationPending,!timerSheetPending else{return};lidDialogPending=true
        // End the SwiftUI/menu click transaction before showing an attached sheet.
        DispatchQueue.main.async {[weak self] in self?.showClosedLidSetup()}
    }
    @objc func requestClosedLidSetup(_ sender:NSButton){syncLidCheck();scheduleLidSetup()}
    func menuWillOpen(_ menu:NSMenu){menuOpen=true}
    func menuDidClose(_ menu:NSMenu){menuOpen=false;Task{@MainActor in self.updateMenu()}}
    private func sessionTitle()->String{
        guard session.active else{return "No active Black Screen session"}
        if session.manual{return "Current session · Manual (until exit)"}
        let n=Int(ceil(session.remaining));return String(format:"Current session · %02dh %02dm %02ds remaining",n/3600,(n%3600)/60,n%60)
    }
    func updateMenu(){
        if menuOpen{menuStatus?.title=sessionTitle();syncLidCheck();return}
        let menu=NSMenu();menu.autoenablesItems=false;menu.delegate=self
        let status=NSMenuItem(title:sessionTitle(),action:nil,keyEquivalent:"");status.isEnabled=false;menu.addItem(status);menuStatus=status
        menu.addItem(menuItem("Open KeepMoon",#selector(openDashboard)))
        menu.addItem(menuItem(session.active ? "End current session · \(state.shortcut.label)" : "Start configured shield",#selector(toggle),session.active || state.shortcutReady))
        if session.active && !session.manual && !linkedShield{
            let extend=NSMenu();extend.autoenablesItems=false
            for value in [5,15,30,60,120]{let ei=menuItem("+\(state.durationLabel(value))",#selector(quickExtend(_:)));ei.representedObject=NSNumber(value:value);extend.addItem(ei)}
            let em=NSMenuItem(title:"Extend current session",action:nil,keyEquivalent:"");em.submenu=extend;menu.addItem(em)
        }
        menu.addItem(.separator())
        let startMenu=NSMenu();startMenu.autoenablesItems=false
        let manual=menuItem("Manual (until exit)",#selector(quickStartDuration(_:)),!session.active && state.shortcutReady);manual.representedObject=NSNumber(value:0);startMenu.addItem(manual)
        for (title,values) in [("Minutes",[1,5,10,15,20,30,45]),("Hours",[60,120,180,240,300,360,420,480,540,600,720,1440])] {
            let child=NSMenu();child.autoenablesItems=false
            for value in values{let choice=menuItem(state.durationLabel(value),#selector(quickStartDuration(_:)),!session.active && state.shortcutReady);choice.representedObject=NSNumber(value:value);child.addItem(choice)}
            let group=NSMenuItem(title:title,action:nil,keyEquivalent:"");group.submenu=child;startMenu.addItem(group)
        }
        startMenu.addItem(menuItem("Custom duration…",#selector(quickStartCustom),!session.active && state.shortcutReady))
        let startGroup=NSMenuItem(title:"Start new session",action:nil,keyEquivalent:"");startGroup.submenu=startMenu;menu.addItem(startGroup)
        let mode=NSMenu();mode.autoenablesItems=false
        mode.addItem(menuItem("Black",#selector(quickMode(_:)),!session.active,state.mode == .black ? .on:.off));mode.items.last?.representedObject="Black"
        mode.addItem(menuItem("Dim",#selector(quickMode(_:)),!session.active,state.mode == .dim ? .on:.off));mode.items.last?.representedObject="Dim"
        let mi=NSMenuItem(title:"Screen mode",action:nil,keyEquivalent:"");mi.submenu=mode;menu.addItem(mi)
        let displays=NSMenu();displays.autoenablesItems=false
        displays.addItem(menuItem("Cover all displays",#selector(quickAllDisplays),!session.active,state.allDisplays ? .on:.off))
        for (i,display) in state.displays.enumerated(){
            let choice=menuItem("Display \(i+1) · \(Int(display.frame.width))×\(Int(display.frame.height))",#selector(quickDisplay(_:)),!session.active,!state.allDisplays && display.id==state.displayID ? .on:.off)
            choice.representedObject=NSNumber(value:display.id);displays.addItem(choice)
        }
        let di=NSMenuItem(title:"Display coverage",action:nil,keyEquivalent:"");di.submenu=displays;menu.addItem(di)
        menu.addItem(checkboxItem("Keep screen & Mac awake during shield",#selector(quickShieldAwake),state.keepAwake,!session.active))
        menu.addItem(checkboxItem("Keep Mac Awake (display may sleep)",#selector(toggleStandaloneAwake),standalonePower.active))
        menu.addItem(checkboxItem(lidTrial.inProgress ? "Closed-Lid Awake (stop…)":"Closed-Lid Awake",#selector(requestClosedLidSetup(_:)),state.lidChecked))
        let duration=NSMenu();duration.autoenablesItems=false
        for value in state.durationOptions{
            let choice=menuItem(state.durationLabel(value),#selector(quickDuration(_:)),!session.active,state.minutes==value ? .on:.off);choice.representedObject=NSNumber(value:value);duration.addItem(choice)
        }
        duration.addItem(.separator());duration.addItem(menuItem("Custom duration…",#selector(quickCustomDuration),!session.active))
        let dur=NSMenuItem(title:"Duration · \(state.durationLabel(state.minutes))",action:nil,keyEquivalent:"");dur.submenu=duration;menu.addItem(dur)
        menu.addItem(.separator())
        menu.addItem(menuItem("Keep Dock icon when closed",#selector(toggleDockIcon),true,state.showDockIcon ? .on:.off))
                menu.addItem(menuItem(state.updateChecking ? "Checking for Updates…" : "Check for Updates",#selector(checkForUpdates),!state.updateChecking && !session.active && !lidTrial.inProgress && pendingLinked == nil))
        if !state.updateStatus.isEmpty {let result=NSMenuItem(title:state.updateStatus,action:nil,keyEquivalent:"");result.isEnabled=false;menu.addItem(result)}
        if let update=availableUpdate {menu.addItem(menuItem("Open Release · "+update.version.description,#selector(openUpdateRelease),!session.active && !lidTrial.inProgress))}
        menu.addItem(menuItem("Quit KeepMoon",#selector(quitApp)))
        item?.menu=menu;item?.button?.image=KeepMoonGlyph.image(size:18,active:session.active || state.lidTrialActive || state.standaloneAwake)
    }
    @objc func quickMode(_ sender:NSMenuItem){guard !session.active,let raw=sender.representedObject as? String,let mode=ShieldMode(rawValue:raw) else{return};state.mode=mode;updateMenu()}
    @objc func quickAllDisplays(){guard !session.active else{return};state.allDisplays=true;updateMenu()}
    @objc func quickDisplay(_ sender:NSMenuItem){guard !session.active,let value=sender.representedObject as? NSNumber,state.displays.contains(where:{$0.id==value.uint32Value}) else{return};state.allDisplays=false;state.displayID=value.uint32Value;updateMenu()}
    @objc func quickShieldAwake(){guard !session.active else{return};state.keepAwake.toggle();updateMenu()}
    @objc func quickDuration(_ sender:NSMenuItem){guard !session.active,let value=sender.representedObject as? NSNumber,(0...1440).contains(value.intValue) else{return};state.minutes=value.intValue;updateMenu()}
    @objc func quickStartDuration(_ sender:NSMenuItem){guard !session.active,state.shortcutReady,let value=sender.representedObject as? NSNumber,(0...1440).contains(value.intValue) else{return};state.minutes=value.intValue;startFromMenu()}
    @objc func quickExtend(_ sender:NSMenuItem){guard !linkedShield,let value=sender.representedObject as? NSNumber,session.extend(seconds:Double(value.intValue)*60) else{return};state.status="Session extended";updateMenu()}
    @objc func quickCustomDuration(){chooseCustomDuration(startAfter:false)}
    @objc func quickStartCustom(){chooseCustomDuration(startAfter:true)}
    private func chooseCustomDuration(startAfter:Bool){
        guard !session.active,!lidDialogPending,!confirmationPending,!timerSheetPending else{return}
        let alert=NSAlert();alert.messageText="Custom duration";alert.informativeText="Enter hours and minutes (maximum 24 hours)."
        let box=NSStackView();box.orientation = .horizontal;box.spacing=8
        let hours=NSTextField(string:"\(max(0,state.minutes)/60)");let minutes=NSTextField(string:"\(max(0,state.minutes)%60)")
        hours.frame.size.width=60;minutes.frame.size.width=60
        for field in [hours,minutes]{field.widthAnchor.constraint(equalToConstant:60).isActive=true}
        box.addArrangedSubview(NSTextField(labelWithString:"Hours"));box.addArrangedSubview(hours);box.addArrangedSubview(NSTextField(labelWithString:"Minutes"));box.addArrangedSubview(minutes)
        alert.accessoryView=box;alert.addButton(withTitle:"Apply");alert.addButton(withTitle:"Cancel")
        NSApp.activate(ignoringOtherApps:true)
        guard alert.runModal() == .alertFirstButtonReturn else{return}
        guard let h=Int(hours.stringValue),let m=Int(minutes.stringValue),(0...24).contains(h),(0...59).contains(m),(1...1440).contains(h*60+m) else{let invalid=NSAlert();invalid.messageText="Enter a duration from 1 minute to 24 hours.";invalid.runModal();return}
        state.minutes=h*60+m;updateMenu();if startAfter {startFromMenu()}
    }
    @objc func openDashboard(){if session.active {session.stop(reason:"Opened controls; display restored")};refreshDockPolicy(windowVisible:true);if window?.isMiniaturized == true{window?.deminiaturize(nil)};window?.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)}
    func windowShouldClose(_ sender:NSWindow)->Bool {if let sheet=sender.attachedSheet {sender.endSheet(sheet,returnCode:.cancel);return false};state.cancelShortcutCapture();sender.orderOut(nil);refreshDockPolicy(windowVisible:false);return false}
    @objc func toggle(){if session.active{session.stop()}else{startFromMenu()}}
    @objc func quitApp(){session.stop();NSApp.terminate(nil)}
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {false}
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {if !session.active {openDashboard()};return true}
    func applicationDidResignActive(_ notification:Notification){state.cancelShortcutCapture()}
    func applicationWillTerminate(_ notification:Notification){pendingLinked=nil;singlePending=false;singleActive=false;singleDisplayPower.release();lidTrial.disconnectForExit();state.cancelShortcutCapture();session.stop();standalonePower.stop();hotkey.unregister()}
}
