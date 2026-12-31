package in.nightpocket.beta;

import android.accessibilityservice.AccessibilityService;
import android.app.KeyguardManager;
import android.content.*;
import android.os.*;
import android.view.accessibility.AccessibilityEvent;
import android.view.accessibility.AccessibilityNodeInfo.AccessibilityAction;

/** Listens only to changes to Android's available system actions (zero event mask). */
public final class PanelAssist extends AccessibilityService {
    private static PanelAssist connected;
    private static int sessions;
    private final PanelGate gate=new PanelGate();
    static boolean enabled(Context c){return Build.VERSION.SDK_INT>=31 && Main.prefs(c).getBoolean("assist",false);}
    static boolean ready(){return connected!=null;}
    static void start(int source){
        if(sessions==0&&connected!=null)connected.arm();
        sessions|=source;
    }
    static void end(int source){
        sessions&=~source;
        if(sessions==0&&connected!=null)connected.gate.stop();
    }
    static void disable(Context c){
        Main.prefs(c).edit().putBoolean("assist",false).apply();
        if(connected!=null){
            connected.gate.stop();
            connected.disableSelf();
        }
    }
    private boolean available(){
        if(Build.VERSION.SDK_INT<31)return false;
        for(AccessibilityAction a:getSystemActions())
            if(a.getId()==GLOBAL_ACTION_DISMISS_NOTIFICATION_SHADE)return true;
        return false;
    }
    private void arm(){
        if(!enabled(this)||!ModePolicy.panelAssist(Modes.get(this)))return;
        try{gate.start(available());}catch(RuntimeException unsupported){gate.stop();}
    }
    @Override protected void onServiceConnected(){
        super.onServiceConnected();connected=this;
        if(sessions!=0)arm();
    }
    @Override public void onSystemActionsChanged(){
        if(sessions==0||connected!=this||!enabled(this)||!ModePolicy.panelAssist(Modes.get(this)))return;
        try{
            boolean unlocked=getSystemService(PowerManager.class).isInteractive()
                && !getSystemService(KeyguardManager.class).isKeyguardLocked();
            if(gate.observe(SystemClock.elapsedRealtime(),available(),unlocked))
                performGlobalAction(GLOBAL_ACTION_DISMISS_NOTIFICATION_SHADE);
        }catch(RuntimeException unsupported){gate.stop();}
    }
    @Override public void onAccessibilityEvent(AccessibilityEvent ignored){}
    @Override public void onInterrupt(){gate.stop();}
    private void detach(){gate.stop();if(connected==this)connected=null;}
    @Override public boolean onUnbind(Intent i){detach();return super.onUnbind(i);}
    @Override public void onDestroy(){detach();super.onDestroy();}
}
