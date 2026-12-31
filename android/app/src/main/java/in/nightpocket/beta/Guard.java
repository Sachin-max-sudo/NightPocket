package in.nightpocket.beta;
import android.app.*;
import android.app.admin.DevicePolicyManager;
import android.content.*;
import android.graphics.Color;
import android.os.*;
import android.view.*;
import android.widget.*;
import static android.view.WindowManager.LayoutParams.*;

/** Optional, visible Android app pinning. No overlay, FGS or device admin in this mode. */
public final class Guard extends Activity {
    private final Handler ui=new Handler(Looper.getMainLooper());
    private final SessionTimer timer=new SessionTimer(ui,this::leave);
    private final PinSession session=new PinSession();
    private ActivityManager am;
    private PowerManager.WakeLock near;
    private boolean resumed,registered;
    private int attempts;
    private ExitGesture gesture;
    private TextView info;
    private Button cancel;
    private View black;
    private final BroadcastReceiver sleep=new BroadcastReceiver(){
        public void onReceive(Context c,Intent i){leave();}
    };
    private String tr(String hi,String en){return Main.hindi(this)?hi:en;}
    private String help(){
        return tr("Unpin के लिए नीचे से ऊपर स्वाइप करके रोकें या Back और Recents साथ दबाकर रखें।",
                "To unpin, swipe up and hold, or hold Back and Recents together.");
    }
    @Override protected void onCreate(Bundle b){
        super.onCreate(b);
        am=getSystemService(ActivityManager.class);
        if(b!=null||Shade.active||Modes.get(this)!=Modes.GUARD||
                getSystemService(KeyguardManager.class).isKeyguardLocked()){
            finish();return;
        }
        LinearLayout wrap=new LinearLayout(this);
        wrap.setOrientation(LinearLayout.VERTICAL);
        wrap.setGravity(Gravity.CENTER);
        int pad=(int)(22*getResources().getDisplayMetrics().density);
        wrap.setPadding(pad,pad,pad,pad);wrap.setBackgroundColor(Main.BG);
        info=new TextView(this);info.setTextColor(Main.TEXT);info.setTextSize(17);
        info.setGravity(Gravity.CENTER);info.setPadding(0,0,0,pad);
        info.setText(tr("Android में Pin मंज़ूर करें।\n\n","Approve Android’s Pin prompt.\n\n")+help());
        wrap.addView(info);
        cancel=new Button(this);cancel.setText(android.R.string.cancel);cancel.setOnClickListener(v->leave());
        wrap.addView(cancel);
        ScrollView scroll=new ScrollView(this);scroll.setFillViewport(true);scroll.addView(wrap);
        scroll.setOnApplyWindowInsetsListener((v,in)->{
            android.graphics.Insets i=in.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout());
            v.setPadding(i.left,i.top,i.right,i.bottom);return in;
        });
        setContentView(scroll);
        IntentFilter f=new IntentFilter(Intent.ACTION_SCREEN_OFF);
        if(Build.VERSION.SDK_INT>=33)registerReceiver(sleep,f,Context.RECEIVER_NOT_EXPORTED);
        else registerReceiver(sleep,f);
        registered=true;
    }
    private void unsupported(){
        info.setText(tr("पिनिंग चालू नहीं हुई। वापस जाएँ और फुलस्क्रीन चुनें।",
            "Screen pinning did not start. Go back and try Fullscreen."));
        cancel.setText(tr("वापस जाएँ","Go back"));
    }
    private void request(){
        if(!resumed || !hasWindowFocus() || isFinishing() || session.phase()!=PinSession.Phase.READY)return;
        try{
            boolean managed=getSystemService(DevicePolicyManager.class).isLockTaskPermitted(getPackageName());
            if(!session.request(managed,am.getLockTaskModeState()!=ActivityManager.LOCK_TASK_MODE_NONE)){
                session.finish();unsupported();return;
            }
            startLockTask();
            // Prompt confirmation is asynchronous. Observe only during setup, never re-request.
            ui.postDelayed(check,200);
            ui.postDelayed(()->{if(hasWindowFocus() && session.phase()==PinSession.Phase.WAITING && !pinned())unsupported();},3500);
        }catch(RuntimeException denied){session.finish();unsupported();}
    }
    private boolean pinned(){return am.getLockTaskModeState()==ActivityManager.LOCK_TASK_MODE_PINNED;}
    private final Runnable check=new Runnable(){
        public void run(){
            if(isFinishing()||!resumed)return;
            ui.removeCallbacks(this);
            PinSession.Phase state=session.observed(pinned(),hasWindowFocus());
            if(state==PinSession.Phase.BLACK){
                if(black==null)startBlack();
                else if(hasWindowFocus())Immersive.apply(getWindow().getDecorView());
            }else if(state==PinSession.Phase.WAITING){
                if(attempts++<18)ui.postDelayed(this,350);
                else if(hasWindowFocus())unsupported();
            }
            else if(black!=null)leave();
        }
    };
    private void startBlack(){
        Window w=getWindow();
        w.setDecorFitsSystemWindows(false);
        w.setStatusBarColor(Color.TRANSPARENT);w.setNavigationBarColor(Color.TRANSPARENT);
        w.setStatusBarContrastEnforced(false);w.setNavigationBarContrastEnforced(false);
        if(Build.VERSION.SDK_INT>=31)try{w.setHideOverlayWindows(true);}catch(RuntimeException ignored){}
        WindowManager.LayoutParams p=w.getAttributes();
        p.layoutInDisplayCutoutMode=LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS;ScreenLight.minimum(p);
        w.setAttributes(p);w.addFlags(FLAG_FULLSCREEN|FLAG_KEEP_SCREEN_ON);
        black=new View(this);black.setBackgroundColor(Color.BLACK);
        gesture=new ExitGesture(32*getResources().getDisplayMetrics().density);
        black.setOnTouchListener(this::onTouch);
        setContentView(black);
        timer.start(Main.duration(this));
        PanelAssist.start(QuietSession.GUARD);
        Quiet.start(this,QuietSession.GUARD);
        Immersive.prepare(w.getDecorView());Immersive.onAttach(w.getDecorView());
        if(Main.prefs(this).getBoolean("near",false)&&Main.supported(this)){
            try{
                near=getSystemService(PowerManager.class).newWakeLock(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK,"KeepMoon:guard");
                near.acquire();
            }catch(RuntimeException ignored){near=null;}
        }
    }
    private final Runnable exit=()->{
        if(!resumed||isFinishing()||black==null||!gesture.consume())return;
        black.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS);
        if(pinned()&&Main.prefs(this).getBoolean("pin",false)&&Main.secure(this)){
            Toast.makeText(this,help(),Toast.LENGTH_LONG).show();
        }else leave();
    };
    private boolean onTouch(View v, MotionEvent e){
        int a=e.getActionMasked();
        if(a==MotionEvent.ACTION_DOWN&&!pinned()){leave();return true;}
        if(a==MotionEvent.ACTION_POINTER_DOWN&&e.getPointerCount()==2){
            gesture.begin(e.getX(0),e.getY(0),e.getX(1),e.getY(1));
            ui.removeCallbacks(exit);ui.postDelayed(exit,ExitGesture.WAIT_MS);
        }else if(a==MotionEvent.ACTION_MOVE&&gesture.armed()&&e.getPointerCount()==2){
            gesture.move(e.getX(0),e.getY(0),e.getX(1),e.getY(1));
        }else gesture.cancel();
        if(!gesture.armed())ui.removeCallbacks(exit);
        return true;
    }
    @Override protected void onResume(){
        super.onResume();resumed=true;
        if(isFinishing())return;
        if(session.phase()==PinSession.Phase.READY)ui.post(this::request);
        else ui.post(check);
    }
    @Override public void onWindowFocusChanged(boolean focus){
        super.onWindowFocusChanged(focus);
        if(focus)attempts=0;
        if(!focus){ui.removeCallbacks(exit);if(gesture!=null)gesture.cancel();return;}
        if(isFinishing())return;
        if(session.phase()==PinSession.Phase.READY)ui.post(this::request);
        else ui.post(check);
    }
    @Override protected void onPause(){
        resumed=false;ui.removeCallbacks(check);ui.removeCallbacks(exit);
        if(gesture!=null)gesture.cancel();super.onPause();
    }
    private void release(){
        timer.stop();
        PanelAssist.end(QuietSession.GUARD);
        if(black!=null){ScreenLight.restore(getWindow());black=null;}
        Quiet.end(this,QuietSession.GUARD);
        ui.removeCallbacksAndMessages(null);
        if(near!=null&&near.isHeld())near.release();
        near=null;
        if(session.phase()==PinSession.Phase.WAITING && resumed && hasWindowFocus())session.observed(pinned(),true);
        if(session.finish()&&pinned()){
            try{stopLockTask();}catch(RuntimeException denied){Toast.makeText(this,help(),Toast.LENGTH_LONG).show();}
        }
    }
    private void leave(){release();finish();}
    @Override protected void onDestroy(){
        if(registered)unregisterReceiver(sleep);
        release();super.onDestroy();
    }
}
