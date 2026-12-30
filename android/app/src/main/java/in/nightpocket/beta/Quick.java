package in.nightpocket.beta;
import android.service.quicksettings.*;
import android.content.*;
import android.os.Build;
import android.app.*;
import android.provider.Settings;
public class Quick extends TileService {
    public void onStartListening(){
        Tile t=getQsTile();if(t==null)return;
        t.setState(Shade.active?Tile.STATE_ACTIVE:Tile.STATE_INACTIVE);
        t.setSubtitle(Shade.active?(Main.hindi(this)?"रोकें":"Stop"):(Main.hindi(this)?"काली स्क्रीन":"Black screen")); t.updateTile();
    }
    public void onClick(){
        if(isLocked()){unlockAndRun(this::launch);return;}launch();
    }
    private void launch(){
        Class<?> go=Main.class;
        if(Shade.active){
            if(!Main.prefs(this).getBoolean("pin",false)||!Main.secure(this)){stopService(new Intent(this,Shade.class));return;}
            go=Confirm.class;
        }else if(Modes.get(this)==Modes.GUARD){
            if(Main.prefs(this).getBoolean("guardReady",false))go=Guard.class;
        }else if(Settings.canDrawOverlays(this)&&Main.prefs(this).getBoolean("ready",false))go=Trigger.class;
        Intent i=new Intent(this,go).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        if(Build.VERSION.SDK_INT>=34)startActivityAndCollapse(PendingIntent.getActivity(this,2,i,PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT));
        else startActivityAndCollapse(i);
    }
}
