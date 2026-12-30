package in.nightpocket.beta;
import android.app.Activity;
import android.os.Bundle;
import android.view.*;
import android.graphics.Color;
import java.lang.ref.WeakReference;

/**
 * Full and Classic dispatch to the service and return immediately.
 * Plus keeps a translucent, immersive activity under the non-focusable shield.
 */
public class Trigger extends Activity {
    private static WeakReference<Trigger> owner=new WeakReference<>(null);
    private boolean started,plus;
    private View decor;
    static void endSession(){
        Trigger current=owner.get();
        if(current!=null&&!current.isFinishing()){ScreenLight.restore(current.getWindow());current.finish();}
        owner.clear();
    }
    @Override protected void onCreate(Bundle state){
        super.onCreate(state);
        if(state!=null&&!Shade.active){finish();return;}
        plus=Modes.get(this)==Modes.PLUS;
        if(!plus)return;
        owner=new WeakReference<>(this);
        Window w=getWindow();
        w.setDecorFitsSystemWindows(false);
        w.setStatusBarColor(Color.TRANSPARENT);
        w.setNavigationBarColor(Color.TRANSPARENT);
        w.setStatusBarContrastEnforced(false);
        w.setNavigationBarContrastEnforced(false);
        WindowManager.LayoutParams params=w.getAttributes();
        params.layoutInDisplayCutoutMode=WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS;
        ScreenLight.minimum(params);
        w.setAttributes(params);
        w.addFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN);
        View background=new View(this);
        background.setBackgroundColor(Color.BLACK);
        setContentView(background);
        decor=w.getDecorView();
        Immersive.prepare(decor);
        Immersive.onAttach(decor);
    }
    @Override protected void onResume(){
        super.onResume();
        if(isFinishing())return;
        if(!started){
            started=true;
            if(!Shade.begin(this)||!plus){finish();return;}
            // Never strand a user behind a black activity if the service failed to start.
            decor.postDelayed(()->{if(!Shade.active&&!isFinishing())finish();},3000);
        }else if(!Shade.active){finish();return;}
        if(plus)Immersive.apply(decor);
    }
    @Override public void onWindowFocusChanged(boolean focused){
        super.onWindowFocusChanged(focused);
        if(focused&&decor!=null) Immersive.apply(decor);
    }
    @Override protected void onDestroy(){
        if(owner.get()==this)owner.clear();
        super.onDestroy();
    }
}
