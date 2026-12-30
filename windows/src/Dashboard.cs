using Microsoft.Win32;
using System.Diagnostics;
using System.Drawing.Drawing2D;
namespace NightPocket;
internal sealed class Dashboard:Form {
    static readonly Color Background=Color.FromArgb(13,20,35), Card=Color.FromArgb(23,34,53), Ink=Color.FromArgb(235,243,253),
        Muted=Color.FromArgb(155,176,198), Accent=Color.FromArgb(97,218,194);
    const int HotkeyId=18437;
    readonly Button start=new(),stop=new(),settings=new(),copy=new(),language=new(),quit=new();
    readonly Label section=Label("DISPLAY SHIELD",10,Accent,true), monitorTitle=Label("Monitor",11,Ink,true), appearanceTitle=Label("Appearance",11,Ink,true), timeoutTitle=Label("Emergency timeout",11,Ink,true), powerHint=Label("Only within this session. Windows power policy is unchanged.",9,Muted);
    readonly NightHero hero=new();
    readonly ComboBox displays=new(),duration=new(),mode=new();
    readonly CheckBox awake=new();
    readonly Label status=new(),timerLabel=new();
    readonly NotifyIcon tray=new();
    readonly ContextMenuStrip menu=new();
    readonly ToolStripMenuItem toggleMenu=new("Start shield"), stopMenu=new("Stop shield");
    readonly System.Windows.Forms.Timer poll=new(){Interval=180};
    readonly SessionPolicy policy=new();
    readonly List<Overlay> shields=[];
    Screen[] screens=[];
    bool keyReady,exiting,starting,awakeLease,restoreDashboard,disposed,hindi;
    nint foreground;
    System.Threading.Timer? watchdog;
    ManualResetEventSlim? watchdogDone;
    long startRequest;
    readonly int[] durations=[1,5,15,30,60,120];
    readonly int[] opacities=[100,85,60,35];
    internal Dashboard(){
        var pref=Preferences.Read();hindi=pref.Hindi;
        Text="NightPocket Windows · Beta";StartPosition=FormStartPosition.CenterScreen;FormBorderStyle=FormBorderStyle.FixedSingle;
        MaximizeBox=false;ClientSize=new Size(600,666);BackColor=Background;ForeColor=Ink;Font=new Font("Segoe UI",10);
        AutoScaleMode=AutoScaleMode.Dpi;
        Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath)??SystemIcons.Application;
        Put(hero,18,18,564,125);
        Put(section,24,157,420,24);
        StyleButton(language,"Hindi",Card,Ink);Put(language,470,149,112,33);
        var card=new Panel{BackColor=Card};Put(card,18,187,564,222);
        Put(card,monitorTitle,16,10,180,27);
        StyleCombo(displays);Put(card,displays,218,9,328,32);
        RefreshDisplays(pref.AllDisplays?0:pref.MonitorIndex+1);
        Put(card,appearanceTitle,16,57,180,27);
        StyleCombo(mode);mode.Items.AddRange(["Pure black · pointer shield","85% shade · pointer shield","60% shade · pointer shield","35% shade · pointer shield"]);
        mode.SelectedIndex=Math.Max(0,Array.IndexOf(opacities,pref.Opacity));Put(card,mode,218,55,328,32);
        Put(card,timeoutTitle,16,104,200,27);
        StyleCombo(duration);foreach(int minutes in durations)duration.Items.Add(minutes+" min");
        duration.SelectedIndex=Math.Max(0,Array.IndexOf(durations,pref.Minutes));Put(card,duration,218,102,328,32);
        awake.Text="Keep display and computer awake while shielding";awake.Checked=pref.KeepAwake;awake.ForeColor=Ink;
        Put(card,awake,16,155,530,32);
        Put(card,powerHint,16,188,530,26);
        StyleButton(start,"Start shield",Accent,Background);Put(start,18,425,272,52);
        StyleButton(stop,"Stop",Color.FromArgb(43,58,80),Ink);Put(stop,308,425,274,52);
        status.ForeColor=Muted;status.AutoEllipsis=true;Put(status,24,487,550,46);
        timerLabel.ForeColor=Accent;timerLabel.TextAlign=ContentAlignment.MiddleLeft;Put(timerLabel,24,532,550,24);
        StyleButton(settings,"Notification settings",Card,Ink);Put(settings,18,568,272,36);
        StyleButton(copy,"Copy compatibility report",Card,Ink);Put(copy,308,568,274,36);
        StyleButton(quit,"Quit NightPocket",Card,Ink);Put(quit,308,616,274,35);
        language.Click+=(_,_)=>{hindi=!hindi;SavePreferences();ApplyLanguage();};
        quit.Click+=(_,_)=>{exiting=true;SavePreferences();Close();};
        start.Click+=(_,_)=>BeginShield();stop.Click+=(_,_)=>StopShield(EndReason.User);
        settings.Click+=(_,_)=>{if(policy.Active||starting)StopShield(EndReason.User);try{Process.Start(new ProcessStartInfo("ms-settings:notifications"){UseShellExecute=true});}catch{ShowStatus("Open Windows Settings → System → Notifications manually.");}};
        copy.Click+=(_,_)=>CopyReport();
        menu.Items.Add("Open NightPocket",null,(_,_)=>{if(policy.Active||starting)StopShield(EndReason.User);Reveal();});
        menu.Items.Add(toggleMenu);menu.Items.Add(stopMenu);menu.Items.Add(new ToolStripSeparator());menu.Items.Add("Exit NightPocket",null,(_,_)=>{exiting=true;Close();});
        toggleMenu.Click+=(_,_)=>{if(policy.Active||starting)StopShield(EndReason.User);else BeginShield();};
        stopMenu.Click+=(_,_)=>StopShield(EndReason.User);
        tray.Icon=Icon;tray.Text="NightPocket Windows Beta";tray.ContextMenuStrip=menu;
        tray.DoubleClick+=(_,_)=>{if(policy.Active||starting)StopShield(EndReason.User);Reveal();};
        poll.Tick+=(_,_)=>Poll();
        Shown+=(_,_)=>{keyReady=Native.RegisterHotKey(Handle,HotkeyId,Native.MOD_ALT|Native.MOD_CONTROL|Native.MOD_SHIFT|Native.MOD_NOREPEAT,(uint)Keys.N);tray.Visible=true;UpdateUi();
            ShowStatus(keyReady?"Ready. Ctrl+Alt+Shift+N toggles shield. Hold mouse 2 seconds to exit.":"Emergency hotkey unavailable. Start disabled; close conflicting app and relaunch.");};
        FormClosing+=(_,e)=>{if(e.CloseReason==CloseReason.UserClosing&&!exiting){e.Cancel=true;StopShield(EndReason.User);Hide();return;}exiting=true;StopShield(EndReason.Quit);};
        SystemEvents.SessionSwitch+=SessionSwitch;SystemEvents.SessionEnding+=SessionEnding;
        SystemEvents.PowerModeChanged+=PowerChanged;SystemEvents.DisplaySettingsChanged+=DisplayChanged;
        ApplyLanguage();UpdateUi();
    }
    string T(string en,string hi)=>hindi?hi:en;
    void SavePreferences(){new Preferences{Minutes=durations[Math.Max(0,duration.SelectedIndex)],Opacity=opacities[Math.Max(0,mode.SelectedIndex)],KeepAwake=awake.Checked,AllDisplays=displays.SelectedIndex==0,MonitorIndex=Math.Max(0,displays.SelectedIndex-1),Hindi=hindi}.Write();}
    void ApplyLanguage(){
        int d=Math.Max(0,displays.SelectedIndex),m=Math.Max(0,mode.SelectedIndex),t=Math.Max(0,duration.SelectedIndex);
        section.Text=T("DISPLAY SHIELD","स्क्रीन शील्ड");monitorTitle.Text=T("Monitor","मॉनिटर");appearanceTitle.Text=T("Appearance","स्क्रीन का रूप");timeoutTitle.Text=T("Emergency timeout","ऑटो स्टॉप टाइम");
        awake.Text=T("Keep display and computer awake while shielding","शील्ड चालू रहने पर कंप्यूटर और स्क्रीन जागृत रखें");powerHint.Text=T("Only within this session. Windows power policy is unchanged.","सिर्फ इस सेशन में। Windows की पावर सेटिंग नहीं बदलेगी।");
        mode.Items.Clear();mode.Items.AddRange(hindi?["पूरी तरह काली स्क्रीन","85% गहरी स्क्रीन","60% गहरी स्क्रीन","35% गहरी स्क्रीन"]:["Pure black · pointer shield","85% shade · pointer shield","60% shade · pointer shield","35% shade · pointer shield"]);mode.SelectedIndex=m;
        duration.Items.Clear();foreach(int min in durations)duration.Items.Add(min+T(" min"," मिनट"));duration.SelectedIndex=t;
        RefreshDisplays(d);start.Text=T("Start shield","शील्ड शुरू करें");stop.Text=T("Stop","बंद करें");settings.Text=T("Notification settings","नोटिफिकेशन सेटिंग");copy.Text=T("Copy compatibility report","टेस्ट रिपोर्ट कॉपी करें");quit.Text=T("Quit NightPocket","ऐप बंद करें");language.Text=T("हिंदी","English");
        menu.Items[0].Text=T("Open NightPocket","NightPocket खोलें");menu.Items[4].Text=T("Exit NightPocket","ऐप बंद करें");stopMenu.Text=T("Stop shield","शील्ड बंद करें");
        hero.Hindi=hindi;hero.Invalidate();UpdateUi();
    }
    void Put(Control c,int x,int y,int w,int h)=>Put(this,c,x,y,w,h);
    static void Put(Control parent,Control c,int x,int y,int w,int h){c.SetBounds(x,y,w,h);parent.Controls.Add(c);}
    static Label Label(string text,float size,Color color,bool bold=false)=>new(){Text=text,ForeColor=color,Font=new Font("Segoe UI",size,bold?FontStyle.Bold:FontStyle.Regular),TextAlign=ContentAlignment.MiddleLeft,UseMnemonic=false};
    static void StyleButton(Button b,string text,Color bg,Color fg){b.Text=text;b.BackColor=bg;b.ForeColor=fg;b.FlatStyle=FlatStyle.Flat;b.FlatAppearance.BorderSize=0;b.Font=new Font("Segoe UI Semibold",10);b.Cursor=Cursors.Hand;}
    static void StyleCombo(ComboBox c){c.DropDownStyle=ComboBoxStyle.DropDownList;c.BackColor=Background;c.ForeColor=Ink;c.FlatStyle=FlatStyle.Flat;}
    void RefreshDisplays(int prior=0){
        screens=Screen.AllScreens.OrderByDescending(s=>s.Primary).ThenBy(s=>s.Bounds.X).ThenBy(s=>s.Bounds.Y).ToArray();
        displays.Items.Clear();displays.Items.Add(T("All displays","सभी स्क्रीन"));
        for(int i=0;i<screens.Length;i++){var s=screens[i];displays.Items.Add(T("Display","स्क्रीन")+$" {i+1} · {s.Bounds.Width}×{s.Bounds.Height}"+(s.Primary?T(" · primary"," · मुख्य"):""));}
        displays.SelectedIndex=Math.Clamp(prior,0,displays.Items.Count-1);
    }
    void ShowStatus(string text)=>status.Text=text;
    void Reveal(){if(exiting||disposed)return;Show();WindowState=FormWindowState.Normal;Activate();}
    void UpdateUi(){
        bool running=policy.Active||starting;start.Enabled=keyReady&&!running;stop.Enabled=running;toggleMenu.Enabled=keyReady;
        toggleMenu.Text=running?T("Stop shield","शील्ड बंद करें"):T("Start shield","शील्ड शुरू करें");stopMenu.Enabled=running;
        displays.Enabled=mode.Enabled=duration.Enabled=awake.Enabled=!running;
        timerLabel.Text=running?T("ESCAPE: Ctrl+Alt+Shift+N · hold mouse 2 sec","बाहर निकलें: Ctrl+Alt+Shift+N या माउस 2 सेकंड दबाएँ"):T("No automatic start · no administrator access · offline","ऑटो स्टार्ट नहीं · एडमिन एक्सेस नहीं · ऑफलाइन");
    }
    async void BeginShield(){
        if(exiting||starting||policy.Active||!keyReady)return;
        if(!Native.OnDefaultDesktop()){ShowStatus("Cannot start outside the ordinary desktop.");return;}
        if(screens.Length==0){ShowStatus("No display available.");return;}
        starting=true;long request=++startRequest;UpdateUi();
        bool visible=Visible;restoreDashboard=visible;Hide();
        // Hide dashboard before capture so an already-playing app can remain active.
        await Task.Delay(250);
        if(exiting||request!=startRequest||!starting)return;
        try{
            if(!Native.OnDefaultDesktop())throw new InvalidOperationException("Ordinary desktop unavailable.");
            foreground=Native.GetForegroundWindow();if(!Native.OrdinaryForeground(foreground))throw new InvalidOperationException("No eligible ordinary desktop window. Leave any security dialog first.");
            int screenIndex=displays.SelectedIndex,minutes=durations[Math.Max(0,duration.SelectedIndex)],opacity=opacities[Math.Max(0,mode.SelectedIndex)];
            var o=new SessionOptions(minutes,opacity,awake.Checked,true,screenIndex==0);
            SavePreferences();
            var chosen=screenIndex==0?screens:[screens[screenIndex-1]];
            long generation=policy.Begin(o,Environment.TickCount64,keyReady);
            if(o.KeepAwake){awakeLease=Native.AcquireAwake();if(!awakeLease)throw new InvalidOperationException("Windows rejected the keep-awake request.");}
            // Timer is armed before creating any overlay. Process exit removes the overlay
            // and thread-bound wake lease even if UI fails to respond.
            var done=new ManualResetEventSlim(false);watchdogDone=done;
            watchdog=new System.Threading.Timer(_=>{
                try{BeginInvoke(()=>{if(policy.Active&&policy.Generation==generation)StopShield(EndReason.TimedOut);});}
                catch{/* If UI dispatch fails, the independent timeout still exits this process. */}
                if(!done.Wait(TimeSpan.FromSeconds(4)))Environment.Exit(0);
            },null,TimeSpan.FromMinutes(minutes),Timeout.InfiniteTimeSpan);
            foreach(var screen in chosen){var overlay=new Overlay(screen,opacity,()=>StopShield(EndReason.User));shields.Add(overlay);overlay.Show();}
            if(Native.GetForegroundWindow()!=foreground||!Native.OrdinaryForeground(foreground))throw new InvalidOperationException("Shield could not preserve foreground focus.");
            starting=false;poll.Start();UpdateUi();

        }catch(Exception e){starting=false;StopShield(EndReason.Failure);ShowStatus("Could not start safely: "+e.Message);Reveal();}
    }
    void Poll(){
        if(!policy.Active){poll.Stop();return;}
        var reason=policy.Evaluate(Environment.TickCount64,Native.OnDefaultDesktop(),Native.GetForegroundWindow()==foreground&&Native.OrdinaryForeground(foreground));
        if(reason!=EndReason.None){StopShield(reason);return;}
        int sec=policy.SecondsLeft(Environment.TickCount64);
        tray.Text=$"NightPocket active · {sec/60:00}:{sec%60:00} left";
    }
    void StopShield(EndReason reason){
        if(disposed)return;
        bool was=policy.Active||starting;starting=false;startRequest++;poll.Stop();
        if(policy.Active)policy.End(policy.Generation,reason);
        // Signal watchdog before closing forms; no stale timer may stop a new session.
        var done=watchdogDone;watchdogDone=null;watchdog?.Dispose();watchdog=null;
        try{foreach(var form in shields.ToArray()){try{form.Close();form.Dispose();}catch{Environment.Exit(0);}}
        shields.Clear();
        if(awakeLease){Native.ReleaseAwake();awakeLease=false;}}finally{done?.Set();}
        tray.Text="NightPocket Windows Beta";UpdateUi();
        if(was){
            ShowStatus(reason==EndReason.User?"Shield stopped. Normal display restored.":"Shield stopped automatically: "+reason+".");
            // Never steal focus during desktop/lock/focus-change emergency release.
            if(reason==EndReason.User&&restoreDashboard)Reveal();
        }
    }
    internal void EmergencyStop(string message){if(disposed)return;try{StopShield(EndReason.Failure);ShowStatus(message);}catch{Environment.Exit(0);}}
    void OnUi(Action action){if(disposed||!IsHandleCreated)return;try{BeginInvoke(action);}catch{}}
    void SessionSwitch(object sender,SessionSwitchEventArgs e)=>OnUi(()=>StopShield(EndReason.SessionLocked));
    void SessionEnding(object sender,SessionEndingEventArgs e)=>OnUi(()=>StopShield(EndReason.Quit));
    void PowerChanged(object sender,PowerModeChangedEventArgs e){if(e.Mode is PowerModes.Suspend or PowerModes.Resume)OnUi(()=>StopShield(EndReason.Sleep));}
    void DisplayChanged(object? sender,EventArgs e)=>OnUi(()=>{StopShield(EndReason.DisplayChanged);RefreshDisplays();});
    protected override void WndProc(ref Message m){
        if(m.Msg==Native.WM_HOTKEY&&m.WParam==HotkeyId){if(policy.Active||starting)StopShield(EndReason.User);else BeginShield();return;}
        if(m.Msg==Native.WM_QUERYENDSESSION||m.Msg==Native.WM_ENDSESSION)StopShield(EndReason.Quit);
        base.WndProc(ref m);
    }
    void CopyReport(){
        try{Clipboard.SetText("NightPocket Windows beta 0.1.0-beta.1\r\nDisplays: "+screens.Length+
            "\r\nOS: "+Environment.OSVersion.Version+"\r\nEmergency hotkey: "+(keyReady?"registered":"unavailable")+
            "\r\nLast session ended: "+policy.LastEnd+
            "\r\nPlayback, secure desktop, panel/backlight and power use: manually verify. No automatic data collection.");
            ShowStatus("Copied local compatibility report. No device IDs or text history.");
        }catch{ShowStatus("Clipboard unavailable. Try again.");}
    }
    protected override void Dispose(bool disposing){
        if(disposing&&!disposed){
            StopShield(EndReason.Quit);disposed=true;
            SystemEvents.SessionSwitch-=SessionSwitch;SystemEvents.SessionEnding-=SessionEnding;SystemEvents.PowerModeChanged-=PowerChanged;SystemEvents.DisplaySettingsChanged-=DisplayChanged;
            if(keyReady)Native.UnregisterHotKey(Handle,HotkeyId);poll.Dispose();tray.Visible=false;tray.Dispose();menu.Dispose();
        }
        base.Dispose(disposing);
    }
    sealed class NightHero:Control {
        internal bool Hindi;
        protected override void OnPaint(PaintEventArgs e){
            var g=e.Graphics;g.SmoothingMode=SmoothingMode.AntiAlias;var r=ClientRectangle;
            using var bg=new LinearGradientBrush(r,Color.FromArgb(37,55,87),Color.FromArgb(15,27,45),30f);g.FillRectangle(bg,r);
            using var lake=new SolidBrush(Color.FromArgb(26,48,66));g.FillPolygon(lake,[new(0,90),new(170,68),new(275,94),new(422,58),new(564,89),new(564,125),new(0,125)]);
            using var moon=new SolidBrush(Color.FromArgb(181,236,220));g.FillEllipse(moon,482,17,45,45);
            using var shade=new SolidBrush(Color.FromArgb(30,47,75));g.FillEllipse(shade,496,10,43,43);
            using var f1=new Font("Segoe UI Semibold",24);using var f2=new Font("Segoe UI",10);using var fg=new SolidBrush(Ink);using var muted=new SolidBrush(Muted);
            g.DrawString("NightPocket",f1,fg,19,19);g.DrawString(Hindi?"WINDOWS BETA · वीडियो चलता रहे, स्क्रीन को आराम दें":"WINDOWS BETA  ·  KEEP PLAYING, REST YOUR SCREEN",f2,muted,22,70);
        }
    }
}
