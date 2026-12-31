namespace NightPocket;

internal sealed record SessionOptions(int Minutes,int Opacity,bool KeepAwake,bool EndOnFocusChange,bool AllDisplays,bool Manual=false) {
    internal static SessionOptions Default => new(15,100,true,true,true);
    internal SessionOptions Normalize()=>this with {Minutes=Manual?0:Math.Clamp(Minutes,1,1440),Opacity=Math.Clamp(Opacity,35,100)};
}
internal enum EndReason { None,User,TimedOut,SessionLocked,Sleep,DisplayChanged,DesktopChanged,ForegroundChanged,Quit,Failure,LidPolicyChanged,BatterySafety }
internal sealed class SessionPolicy {
    internal bool Active {get;private set;}
    internal bool Manual=>Active&&Options.Manual;
    internal long Generation {get;private set;}
    internal long Started {get;private set;}
    internal long Deadline {get;private set;}
    internal SessionOptions Options {get;private set;}=SessionOptions.Default;
    internal EndReason LastEnd {get;private set;}
    internal long Begin(SessionOptions options,long monotonicMs,bool hotkeyReady){
        if(Active)throw new InvalidOperationException("Session already active.");if(!hotkeyReady)throw new InvalidOperationException("Emergency hotkey unavailable.");
        Options=options.Normalize();Started=monotonicMs;Deadline=Options.Manual?long.MaxValue:checked(Started+(long)Options.Minutes*60_000);Active=true;LastEnd=EndReason.None;return ++Generation;
    }
    internal EndReason Evaluate(long ms,bool defaultDesktop,bool foregroundUnchanged){if(!Active)return EndReason.None;if(!Manual&&ms>=Deadline)return EndReason.TimedOut;if(!defaultDesktop)return EndReason.DesktopChanged;if(!foregroundUnchanged)return EndReason.ForegroundChanged;return EndReason.None;}
    internal bool End(long generation,EndReason reason){if(!Active||generation!=Generation)return false;Active=false;LastEnd=reason;return true;}
    internal int SecondsLeft(long ms)=>Active&&!Manual?(int)Math.Max(0,(Deadline-ms+999)/1000):0;
}
internal enum LidMode { Off,Linked,Single }
internal enum PowerSource { Unknown,AC,Battery }
internal readonly record struct LidPowerSnapshot(PowerSource Source,int BatteryPercent,bool HasLaptopBattery,bool ActionDoNothing,Guid Scheme);
// Windows user-configured lid policy is read only; no application-induced persistent plan changes.
internal sealed class LidSessionPolicy {
    internal LidMode Mode {get;private set;}
    internal bool Active {get;private set;}
    internal bool Checked=>Mode!=LidMode.Off;
    internal long Deadline {get;private set;}
    Guid scheme;
    internal static bool DurationAllowed(int min,PowerSource p)=>p==PowerSource.AC?min is >=1 and <=120:p==PowerSource.Battery&&min is >=1 and <=30;
    internal void ArmLinked(){if(Active)throw new InvalidOperationException("Lid session active.");Mode=LidMode.Linked;}
    internal string? Begin(LidMode mode,int minutes,LidPowerSnapshot p,long now){
        if(Active||mode==LidMode.Off)return "A lid session is already active.";
        if(!p.HasLaptopBattery||p.Source==PowerSource.Unknown||p.Scheme==Guid.Empty)return "Lid/power state not available on this computer.";
        if(!p.ActionDoNothing)return "Set the current Windows lid-close action to Do nothing in Power Options first.";
        if(!DurationAllowed(minutes,p.Source))return p.Source==PowerSource.Battery?"On battery choose a timer of 1–30 minutes.":"Choose a timer of 1–120 minutes.";
        if(p.BatteryPercent< (p.Source==PowerSource.Battery?60:40)||p.BatteryPercent>100)return "Battery too low or unknown for a closed-lid session.";
        Mode=mode;Active=true;scheme=p.Scheme;Deadline=checked(now+minutes*60_000L);return null;
    }
    internal EndReason Evaluate(long now,LidPowerSnapshot p,bool defaultDesktop){
        if(!Active)return EndReason.None;if(now>=Deadline)return EndReason.TimedOut;if(!defaultDesktop)return EndReason.DesktopChanged;
        if(!p.HasLaptopBattery||p.Source==PowerSource.Unknown||p.Scheme!=scheme||!p.ActionDoNothing)return EndReason.LidPolicyChanged;
        if(p.BatteryPercent<40||p.BatteryPercent>100||(p.Source==PowerSource.Battery&&Deadline-now>30*60_000L))return EndReason.BatterySafety;
        return EndReason.None;
    }
    internal int SecondsLeft(long now)=>Active?(int)Math.Max(0,(Deadline-now+999)/1000):0;
    internal void Stop(){Active=false;Mode=LidMode.Off;Deadline=0;scheme=Guid.Empty;}
}
internal readonly record struct WakeRequest(bool System,bool Display){internal static WakeRequest For(bool standalone,bool shieldAwake,bool lidActive)=>new(standalone||shieldAwake||lidActive,shieldAwake||lidActive);}
internal readonly record struct ShortcutChoice(uint Modifiers,uint Key) {
    internal static ShortcutChoice Default=>new(1|2|4,(uint)'N');
    internal bool Valid => (Modifiers&~7u)==0 && System.Numerics.BitOperations.PopCount(Modifiers)>=2 && (Modifiers&2)!=0 && (Key is >=0x41 and <=0x5A||Key is >=0x30 and <=0x39||Key is >=0x70 and <=0x7A);
    internal string Label=>(Modifiers&2)!=0?"Ctrl+"+((Modifiers&1)!=0?"Alt+":"")+((Modifiers&4)!=0?"Shift+":"")+(Key>=0x70?"F"+(Key-0x70+1):((char)Key).ToString()):"Invalid";
}
internal sealed class HoldGesture {bool down;long at;int x,y;internal void Begin(int x,int y,long now){down=true;at=now;this.x=x;this.y=y;}internal void Move(int nx,int ny){if(down&&(Math.Abs((long)nx-x)>18||Math.Abs((long)ny-y)>18))Cancel();}internal bool Check(long now){if(!down||now-at<2000)return false;down=false;return true;}internal void Cancel(){down=false;}}
