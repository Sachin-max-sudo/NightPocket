namespace NightPocket;

// Pure state machine shared with portable tests. No OS state or privilege modifications.
internal sealed record SessionOptions(int Minutes, int Opacity, bool KeepAwake, bool EndOnFocusChange, bool AllDisplays) {
    internal static SessionOptions Default => new(15,100,true,true,true);
    internal SessionOptions Normalize() => this with {
        Minutes = Math.Clamp(Minutes,1,120), Opacity = Math.Clamp(Opacity,35,100)
    };
}
internal enum EndReason { None, User, TimedOut, SessionLocked, Sleep, DisplayChanged, DesktopChanged, ForegroundChanged, Quit, Failure }
internal sealed class SessionPolicy {
    internal bool Active {get;private set;}
    internal long Generation {get;private set;}
    internal long Started {get;private set;}
    internal long Deadline {get;private set;}
    internal SessionOptions Options {get;private set;}=SessionOptions.Default;
    internal EndReason LastEnd {get;private set;}
    internal long Begin(SessionOptions options,long monotonicMs,bool hotkeyReady) {
        if(Active)throw new InvalidOperationException("Session already active.");
        if(!hotkeyReady)throw new InvalidOperationException("Emergency hotkey unavailable.");
        Options=options.Normalize();Started=monotonicMs;
        Deadline=checked(Started+(long)Options.Minutes*60_000);
        Active=true;LastEnd=EndReason.None;return ++Generation;
    }
    internal EndReason Evaluate(long monotonicMs,bool defaultDesktop,bool foregroundUnchanged) {
        if(!Active)return EndReason.None;
        if(monotonicMs>=Deadline)return EndReason.TimedOut;
        if(!defaultDesktop)return EndReason.DesktopChanged;
        // A foreground change is always an escape; no optional security bypass.
        if(!foregroundUnchanged)return EndReason.ForegroundChanged;
        return EndReason.None;
    }
    internal bool End(long generation,EndReason reason) {
        if(!Active||generation!=Generation)return false;
        Active=false;LastEnd=reason;return true;
    }
    internal int SecondsLeft(long ms)=>Active?(int)Math.Max(0,(Deadline-ms+999)/1000):0;
}
internal sealed class HoldGesture {
    bool down;long at;int x,y;
    internal void Begin(int x,int y,long now){down=true;at=now;this.x=x;this.y=y;}
    internal void Move(int nx,int ny){if(down&&(Math.Abs((long)nx-x)>18||Math.Abs((long)ny-y)>18))Cancel();}
    internal bool Check(long now){if(!down||now-at<2000)return false;down=false;return true;}
    internal void Cancel(){down=false;}
}
