package in.nightpocket.beta;
import android.view.Window;
import android.view.WindowManager.LayoutParams;

/** Per-window only. Removing an overlay releases it even on process death. */
final class ScreenLight {
    static void minimum(LayoutParams p){
        p.screenBrightness=LayoutParams.BRIGHTNESS_OVERRIDE_OFF;
        p.buttonBrightness=LayoutParams.BRIGHTNESS_OVERRIDE_OFF;
    }
    static void restore(Window w){
        LayoutParams p=w.getAttributes();
        p.screenBrightness=LayoutParams.BRIGHTNESS_OVERRIDE_NONE;
        p.buttonBrightness=LayoutParams.BRIGHTNESS_OVERRIDE_NONE;
        w.setAttributes(p);
        w.clearFlags(LayoutParams.FLAG_KEEP_SCREEN_ON);
    }
}
