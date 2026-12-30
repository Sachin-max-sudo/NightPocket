package in.nightpocket.beta;

import android.view.View;
import android.view.WindowInsets;
import android.view.WindowInsetsController;

/** The window must be focusable to request control of the bars. */
final class Immersive {
    private Immersive(){}
    @SuppressWarnings("deprecation")
    static void prepare(View v){
        // Set the initial layout at attachment for implementations that read legacy flags.
        v.setSystemUiVisibility(View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            |View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
            |View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
            |View.SYSTEM_UI_FLAG_HIDE_NAVIGATION);
    }
    static void onAttach(View v){
        v.post(()->apply(v));
        // Let the Control Center finish its window transition. No polling loop.
        v.postDelayed(()->{if(v.hasWindowFocus())apply(v);},480);
    }
    static void apply(View v){
        if(!v.isAttachedToWindow())return;
        WindowInsetsController c=v.getWindowInsetsController();
        if(c==null)return;
        c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        c.hide(WindowInsets.Type.statusBars()|WindowInsets.Type.navigationBars());
    }
}
