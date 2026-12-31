package in.nightpocket.beta;
import android.app.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.graphics.*;
import android.graphics.drawable.*;
import android.os.*;
import android.provider.Settings;
import android.view.*;
import android.widget.*;
import android.net.Uri;
import static android.view.ViewGroup.LayoutParams.*;

public class Main extends Activity {
    static final int TEXT=0xfff1f6fc, MUTED=0xffa6b9cc, MINT=0xff9bcbfa, CARD=0xff152334, BG=0xff090f18;
    static SharedPreferences prefs(Context c){return c.getSharedPreferences("mode",0);}
    static boolean hindi(Context c){return prefs(c).getBoolean("hi",true);}
    String t(String hi,String en){return hindi(this)?hi:en;}
    int d(float value){return Math.round(value*getResources().getDisplayMetrics().density);}
    static final int LINE=0xff233141;
    Button start,tile,quiet,updates;
    View durationRow;
    TextView durationLabel;
    OrbitView orbit;
    final Handler timerUi=new Handler(Looper.getMainLooper());
    final Runnable refreshTimer=new Runnable(){public void run(){updateTimer();refreshDashboard();timerUi.postDelayed(this,1000);}};
    static int duration(Context c){return SessionTiming.valid(prefs(c).getInt("durationMinutes",0));}
    private Thread updateCheck;
    private int updateGeneration;
    TextView quietHint,exit,modeLabel,assistLabel;
    AlertDialog options;
    boolean asked,waitingAccess;
    final SharedPreferences.OnSharedPreferenceChangeListener changes=(prefs,k)->refresh();
    @Override protected void onStart(){super.onStart();prefs(this).registerOnSharedPreferenceChangeListener(changes);timerUi.post(refreshTimer);}
    @Override protected void onStop(){timerUi.removeCallbacks(refreshTimer);cancelUpdateCheck();prefs(this).unregisterOnSharedPreferenceChangeListener(changes);super.onStop();}
    @Override protected void onDestroy(){timerUi.removeCallbacks(refreshTimer);cancelUpdateCheck();if(options!=null)options.dismiss();super.onDestroy();}
    static boolean supported(Context c){return c.getSystemService(PowerManager.class).isWakeLockLevelSupported(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK);}
    static boolean secure(Context c){return c.getSystemService(KeyguardManager.class).isDeviceSecure();}
    GradientDrawable bg(int color,int radius){
        GradientDrawable g=new GradientDrawable();g.setColor(color);g.setCornerRadius(d(radius));return g;
    }
    Drawable touch(int color,int radius){
        return new RippleDrawable(android.content.res.ColorStateList.valueOf(0x37b8f7ee),bg(color,radius),bg(Color.WHITE,radius));
    }
    LinearLayout stack(boolean vertical){
        LinearLayout v=new LinearLayout(this);v.setOrientation(vertical?LinearLayout.VERTICAL:LinearLayout.HORIZONTAL);
        if(!vertical)v.setGravity(Gravity.CENTER_VERTICAL);return v;
    }
    TextView label(String s,int size,int color,boolean bold){
        TextView v=new TextView(this);v.setText(s);v.setTextColor(color);v.setTextSize(size);
        v.setTypeface(Typeface.create(Typeface.SANS_SERIF,bold?600:400,false));
        v.setLineSpacing(d(1),1);v.setIncludeFontPadding(true);return v;
    }
    void put(LinearLayout parent,View v,int margin){
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(MATCH_PARENT,WRAP_CONTENT);p.topMargin=d(margin);
        parent.addView(v,p);
    }
    ImageView icon(int id,int tint){
        ImageView v=new ImageView(this);v.setImageResource(id);
        if(tint!=0)v.setColorFilter(tint);
        v.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);return v;
    }
    Button button(String s,boolean accent,View.OnClickListener action){
        Button b=new Button(this);b.setText(s);b.setAllCaps(false);b.setTextSize(accent?17:15);
        b.setTypeface(Typeface.create(Typeface.SANS_SERIF,600,false));b.setTextColor(accent?BG:TEXT);
        b.setMinHeight(d(accent?56:50));b.setPadding(d(12),d(10),d(12),d(10));b.setStateListAnimator(null);
        b.setBackground(touch(accent?MINT:CARD,accent?18:15));b.setOnClickListener(action);return b;
    }
    void buttonIcon(Button b,int id,int color){
        Drawable v=getDrawable(id).mutate();v.setTint(color);v.setBounds(0,0,d(21),d(21));
        b.setCompoundDrawablePadding(d(8));b.setCompoundDrawablesRelative(v,null,null,null);
        b.setPadding(d(20),d(10),d(33),d(10));
    }
    void divider(LinearLayout parent){
        View v=new View(this);v.setBackgroundColor(LINE);
        LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(MATCH_PARENT,Math.max(1,d(.65f)));
        lp.leftMargin=d(56);lp.rightMargin=d(18);parent.addView(v,lp);
    }
    LinearLayout group(){
        LinearLayout box=stack(true);box.setBackground(bg(CARD,21));box.setClipToOutline(true);return box;
    }
    TextView setting(LinearLayout parent,int id,String title,String description,View.OnClickListener action,View tail){
        if(parent.getChildCount()>0)divider(parent);
        LinearLayout item=stack(false);item.setMinimumHeight(d(63));item.setPadding(d(17),d(11),d(15),d(11));
        item.addView(icon(id,MINT),d(22),d(22));
        LinearLayout content=stack(true);content.setPadding(d(16),0,d(7),0);
        content.addView(label(title,16,TEXT,true));
        TextView sub=label(description,13,MUTED,false);content.addView(sub);
        item.addView(content,new LinearLayout.LayoutParams(0,WRAP_CONTENT,1));
        if(tail!=null)item.addView(tail);
        else if(action!=null)item.addView(icon(R.drawable.ic_arrow,MUTED),d(17),d(17));
        if(action!=null){item.setOnClickListener(action);item.setBackground(touch(Color.TRANSPARENT,0));item.setFocusable(true);}
        put(parent,item,0);return sub;
    }
    void option(LinearLayout parent,int id,String key,String title,String sub,boolean available){
        Switch sw=new Switch(this);sw.setContentDescription(title);sw.setChecked(available&&prefs(this).getBoolean(key,false));sw.setEnabled(available);
        sw.setOnCheckedChangeListener((b,on)->prefs(this).edit().putBoolean(key,on).apply());
        setting(parent,id,title,sub,available?v->sw.toggle():null,sw);
    }
    String modeName(int m){return ModePolicy.immersive(m)?t("फुलस्क्रीन","Fullscreen"):t("क्लासिक","Classic");}
    String modeHelp(){
        return t("फुलस्क्रीन: स्टेटस और नेविगेशन बार छिपाने का प्रयास करता है। गलती से खुला नोटिफिकेशन पैनल बंद करने के लिए वैकल्पिक Panel Assist इस्तेमाल करें। Android के सिस्टम अलर्ट और इशारे फिर भी दिख सकते हैं।\n\nक्लासिक: सामान्य स्टेटस और नेविगेशन बार, नोटिफिकेशन व सिस्टम इशारे रखें। दोनों में मैसेज की आवाज़ और वाइब्रेशन सामान्य रहते हैं।",
            "Fullscreen: requests hidden status and navigation bars. Optional Panel Assist can dismiss accidental notification-shade openings. Android system alerts and gestures may still appear.\n\nClassic: keeps normal status/navigation bars, notifications and system gestures. Both modes leave notification sound and vibration unchanged.");
    }
    void chooseMode(){
        if(SessionTimer.active()!=null){toast(t("पहले सेशन बंद करें।","Stop the session first."));return;}
        String[] choices={t("फुलस्क्रीन · सिस्टम बार छिपाएँ","Fullscreen · Hide system bars"),
            t("क्लासिक · सामान्य सिस्टम बार","Classic · Normal system bars")};
        new AlertDialog.Builder(this).setTitle(t("स्क्रीन मोड","Screen mode"))
            .setSingleChoiceItems(choices,ModePolicy.index(Modes.get(this)),(dialog,index)->{
                prefs(this).edit().putInt("modeChoice",ModePolicy.fromIndex(index)).apply();dialog.dismiss();refresh();
            }).setNeutralButton(t("अंतर समझें","Compare"),(a,b)->new AlertDialog.Builder(this).setTitle(t("स्क्रीन मोड","Screen modes"))
            .setMessage(modeHelp()).setPositiveButton(android.R.string.ok,null).show())
            .setNegativeButton(android.R.string.cancel,null).show();
    }
    protected void onCreate(Bundle b){
        super.onCreate(b);Modes.get(this);waitingAccess=b!=null&&b.getBoolean("waitingAccess",false);
        getWindow().setDecorFitsSystemWindows(false);
        ScrollView scroll=new ScrollView(this);scroll.setFillViewport(true);scroll.setBackgroundColor(BG);
        scroll.setOnApplyWindowInsetsListener((v,w)->{Insets i=w.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout());v.setPadding(i.left,i.top,i.right,i.bottom);return w;});
        LinearLayout page=stack(true);
        scroll.addView(page);setContentView(scroll);
        scroll.addOnLayoutChangeListener((v,l,t,r,bt,ol,ot,or,ob)->{
            int inset=Math.max(d(18),(r-l-v.getPaddingLeft()-v.getPaddingRight()-d(480))/2);
            page.setPadding(inset,d(10),inset,d(28));
        });
        LinearLayout head=stack(false);
        ImageView logo=icon(R.drawable.app_icon,0);logo.setScaleX(1f);logo.setScaleY(1f);
        head.addView(logo,d(37),d(37));
        TextView name=label("KeepMoon",23,TEXT,true);name.setLetterSpacing(-.035f);name.setPadding(d(9),0,0,0);
        head.addView(name,new LinearLayout.LayoutParams(0,WRAP_CONTENT,1));
        ImageButton settings=new ImageButton(this);settings.setImageResource(R.drawable.ic_gear);
        settings.setBackground(touch(CARD,24));settings.setContentDescription(t("सेटिंग्स","Settings"));
        settings.setOnClickListener(v->openOptions());head.addView(settings,d(46),d(46));put(page,head,0);
        LinearLayout hero=stack(true);hero.setBackground(bg(0xff101c2b,26));hero.setClipToOutline(true);
        orbit=new OrbitView(this);put(hero,orbit,12);
        LinearLayout actions=stack(true);actions.setPadding(d(20),0,d(20),d(18));
        start=button("",true,v->startOrStop());buttonIcon(start,R.drawable.ic_power,BG);put(actions,start,0);
        exit=label("",14,0xffc0d0df,false);exit.setGravity(Gravity.CENTER);put(actions,exit,13);
        put(hero,actions,6);put(page,hero,16);
        tile=button(t("Quick Settings में जोड़ें","Add to Quick Settings"),false,v->addTile());
        buttonIcon(tile,R.drawable.ic_tile,MINT);put(page,tile,12);
        TextView hint=label(t("दूसरे ऐप पर इस्तेमाल करने के लिए Quick Settings में KeepMoon दबाएँ।","Use the KeepMoon tile to start over another app."),13,MUTED,false);
        hint.setGravity(Gravity.CENTER);hint.setPadding(d(5),0,d(5),0);put(page,hint,10);
        LinearLayout essentials=group();
        modeLabel=setting(essentials,R.drawable.ic_mode,t("स्क्रीन मोड","Screen mode"),"",v->chooseMode(),null);
        durationLabel=setting(essentials,R.drawable.ic_timer,t("सेशन टाइमर","Session timer"),"",v->chooseDuration(),null);
        durationRow=essentials.getChildAt(essentials.getChildCount()-1);
        boolean sensor=supported(this);
        option(essentials,R.drawable.ic_sensor,"near",t("पॉकेट सेंसर","Pocket sensor"),sensor?
            t("ढकने पर डिस्प्ले बंद हो सकता है","May turn display off when covered"):t("इस फ़ोन पर उपलब्ध नहीं","Unavailable on this phone"),sensor);
        setting(essentials,R.drawable.ic_shield,t("रिपोर्ट","Report"),
            t("फ़ोन टेस्ट और शिकायत","Device checks and complaint"),v->DeviceCheck.show(this),null);
        put(page,essentials,18);
        Button about=button(t("About KeepMoon","About KeepMoon"),false,v->showAbout());
        about.setTextColor(MUTED);about.setBackground(touch(Color.TRANSPARENT,15));put(page,about,16);
        refresh();
        if((b!=null&&b.getBoolean("options"))||NotificationManager.ACTION_AUTOMATIC_ZEN_RULE.equals(getIntent().getAction()))page.post(this::openOptions);
    }
    private void cancelUpdateCheck(){
        updateGeneration++;
        if(updateCheck!=null){updateCheck.interrupt();updateCheck=null;}
        if(updates!=null){updates.setEnabled(true);updates.setText(t("अपडेट जाँचें","Check for Updates"));}
    }
    private void checkUpdates(){
        if(updates==null||updateCheck!=null||isFinishing()||isDestroyed())return;
        String installed;
        try{installed=getPackageManager().getPackageInfo(getPackageName(),0).versionName;}
        catch(PackageManager.NameNotFoundException e){toast(t("ऐप वर्ज़न नहीं मिला।","App version unavailable."));return;}
        final String local=installed;
        final int generation=++updateGeneration;
        updates.setEnabled(false);updates.setText(t("जाँच रहे हैं…","Checking…"));
        updateCheck=new Thread(()->{
            UpdateRelease.Result result=null;boolean failed=false;
            try{result=UpdateRelease.check(local);}catch(Exception e){failed=true;}
            final UpdateRelease.Result found=result;final boolean error=failed;
            runOnUiThread(()->{
                if(generation!=updateGeneration||updates==null||isFinishing()||isDestroyed())return;
                updateCheck=null;updates.setEnabled(true);updates.setText(t("अपडेट जाँचें","Check for Updates"));
                AlertDialog.Builder dialog=new AlertDialog.Builder(this).setTitle(t("अपडेट जाँचें","Check for Updates"));
                if(error){
                    dialog.setMessage(t("GitHub से जानकारी नहीं मिली। इंटरनेट जाँचकर फिर प्रयास करें।",
                        "Could not check GitHub. Check your connection and try again.")).setPositiveButton(android.R.string.ok,null).show();
                    return;
                }
                if(found==null){
                    dialog.setMessage(t("इंस्टॉल वर्ज़न: ","Installed version: ")+local+"\n"+t("कोई नया संगत Android अपडेट नहीं मिला।","No newer compatible Android update found."))
                        .setPositiveButton(android.R.string.ok,null).show();return;
                }
                dialog.setMessage(t("इंस्टॉल वर्ज़न: ","Installed version: ")+local+"\n"+
                    t("नया वर्ज़न: ","New version: ")+found.version+(found.prerelease?" (Beta)":"")+"\n\n"+
                    t("GitHub की आधिकारिक रिलीज़ खोलें। APK खुद डाउनलोड करें और Android की इंस्टॉल पुष्टि देखें।","Open the official GitHub release. Download the APK yourself and review Android’s installation confirmation."))
                    .setPositiveButton(t("GitHub रिलीज़ खोलें","Open GitHub release"),(a,b)->{
                        try{startActivity(new Intent(Intent.ACTION_VIEW,Uri.parse(found.releaseUrl)).addCategory(Intent.CATEGORY_BROWSABLE));}
                        catch(RuntimeException e){toast(t("ब्राउज़र उपलब्ध नहीं है।","No browser available."));}
                    }).setNegativeButton(android.R.string.cancel,null).show();
            });
        },"KeepMoon-update-check");
        updateCheck.start();
    }
    private void showAbout(){
        String version;
        try{version=getPackageManager().getPackageInfo(getPackageName(),0).versionName;}
        catch(PackageManager.NameNotFoundException e){version="";}
        String details=t("काली स्क्रीन: KeepMoon स्क्रीन पर काली परत लगाता है और सामान्य स्क्रीन टाइमआउट रोकने का अनुरोध करता है। चल रहे ऐप का व्यवहार Android पर निर्भर है। यह फोन लॉक नहीं करता।",
            "Black screen: KeepMoon places a black shield and asks Android to prevent normal display timeout. Playback depends on Android and the current app. It does not lock the phone.")+"\n\n"+
            t("Minimum brightness: काली विंडो उपलब्ध सबसे कम ब्राइटनेस माँगती है। आपकी सामान्य स्लाइडर और ऑटो-ब्राइटनेस सेटिंग नहीं बदलती। बाहर निकलने पर अनुरोध हट जाता है।",
            "Minimum brightness: the black window requests the lowest supported brightness. Your brightness slider and automatic brightness setting are not changed. Exit releases the request.")+"\n\n"+
            t("True display off: LCD की बैकलाइट बंद होने का दावा नहीं है। OLED पर काले पिक्सल कम ऊर्जा लेते हैं। असली डिस्प्ले पावर ऑफ अभी शोध है, उपलब्ध फीचर नहीं।",
            "True display off: a black overlay does not prove an LCD backlight is off. Black pixels use less power on OLED. Physical display power-off is research, not an available feature.")+"\n\n"+
            t("Panel Assist: वैकल्पिक Accessibility सुविधा केवल Fullscreen के दौरान गलती से खुले नोटिफिकेशन पैनल को बंद करने की कोशिश करती है। स्क्रीन, टच या मैसेज नहीं पढ़ती।",
            "Panel Assist: optional Accessibility feature that tries to dismiss an accidentally opened notification shade in Fullscreen only. It does not read screen contents, touches or messages.")+"\n\n"+
            modeHelp()+"\n\n"+
            t("नोटिफिकेशन: Android/HyperOS का बैनर Fullscreen में भी दिख सकता है। KeepMoon वर्तमान में सिर्फ़ सेशन के लिए दूसरे ऐप के बैनर नहीं छिपा सकता। आवाज़, वाइब्रेशन, कॉल, अलार्म और नोटिफिकेशन लिस्ट की सेटिंग नहीं बदलेगा।",
            "Notifications: Android/HyperOS banners may appear even in Fullscreen. KeepMoon cannot currently hide other apps' banners for just the session. Sound, vibration, calls, alarms and the notification list are left unchanged.")+"\n\n"+
            t("बाहर निकलें: दो उँगलियाँ 2 सेकंड रखें। ज़रूरत पर Power या Stop नोटिफिकेशन का उपयोग करें। Power दबाने पर मीडिया रुक सकता है।",
            "Exit: hold two fingers for 2 seconds. Use Power or the Stop notification in an emergency. Power may pause playback.");
        new AlertDialog.Builder(this).setTitle("KeepMoon "+version).setMessage(details)
            .setPositiveButton(android.R.string.ok,null).show();
    }
    private void panelInfo(){
        if(Build.VERSION.SDK_INT<31){toast(t("Android 12 या नया वर्ज़न चाहिए।","Requires Android 12 or later."));return;}
        AlertDialog.Builder dialog=new AlertDialog.Builder(this).setTitle(t("Panel Assist · केवल Fullscreen","Panel Assist · Fullscreen only"))
            .setMessage(t("Fullscreen में गलती से खुला पैनल बंद करने के लिए यह वैकल्पिक Accessibility सेवा Android के उपलब्ध सिस्टम कमांड देखती है। पैनल खुलते ही बंद करने का एक अनुरोध भेजती है। खुला रखने के लिए 5 सेकंड के अंदर फिर स्वाइप करें।\n\nयह स्क्रीन का कंटेंट, टच या मैसेज नहीं पढ़ती और कोई डेटा सेव या शेयर नहीं करती। HyperOS का अलग Control Center खुला रह सकता है। पावर बटन और बाहर निकलने का इशारा काम करेंगे।",
              "This optional accessibility service checks available system actions only during a Fullscreen black screen. When a panel opens accidentally it requests dismissal once. Swipe again within 5 seconds to keep it open.\n\nNo screen contents, touches or messages are read. No event data is stored or shared. HyperOS Control Center may stay open. Power and the exit gesture remain available."))
            .setNegativeButton(android.R.string.cancel,null);
        if(PanelAssist.enabled(this)||PanelAssist.ready())dialog.setNeutralButton(t("बंद करें","Turn off"),(a,b)->{PanelAssist.disable(this);refresh();});
        if(ModePolicy.panelAssist(Modes.get(this))&&(!PanelAssist.enabled(this)||!PanelAssist.ready()))dialog.setPositiveButton(t("सहमत हूँ","Agree & continue"),(a,b)->{
            prefs(this).edit().putBoolean("assist",true).apply();
            if(!PanelAssist.ready())try{startActivity(new Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS));}
            catch(RuntimeException e){toast("Settings → Accessibility → KeepMoon");}
            refresh();
        });
        dialog.show();
    }
    private void openOptions(){
        if(isFinishing()||isDestroyed()||(options!=null&&options.isShowing()))return;
        ScrollView scroll=new ScrollView(this);LinearLayout body=stack(true);scroll.addView(body);
        body.setPadding(d(16),d(18),d(16),d(18));body.setBackgroundColor(BG);
        LinearLayout top=stack(false);
        TextView title=label(t("सेटिंग्स","Settings"),21,TEXT,true);
        top.addView(title,new LinearLayout.LayoutParams(0,WRAP_CONTENT,1));
        Button lang=button(t("English","हिन्दी"),false,v->{prefs(this).edit().putBoolean("hi",!hindi(this)).apply();options.dismiss();recreate();});
        lang.setTextSize(14);top.addView(lang);put(body,top,0);
        put(body,button(t("Quick Controls · मोड और टाइमर","Quick Controls · Mode & timer"),false,v->openQuickControls()),12);
        put(body,label(t("स्क्रीन और टच","Screen & touch"),16,TEXT,true),17);
        LinearLayout screen=group();
        assistLabel=setting(screen,R.drawable.ic_shield,t("Panel Assist","Panel Assist"),"",v->panelInfo(),null);
        put(body,screen,8);
        put(body,label(t("बाहर निकलना","Exit & security"),16,TEXT,true),19);
        boolean locked=secure(this);
        LinearLayout pin=group();option(pin,R.drawable.ic_lock,"pin",t("बाहर निकलते समय PIN","Verify on exit"),locked?
            t("फ़ोन का मौजूदा स्क्रीन लॉक इस्तेमाल होगा।","Uses your existing device screen lock."):t("पहले स्क्रीन लॉक सेट करें।","Set up a screen lock first."),locked);put(body,pin,8);
        put(body,label(t("नोटिफिकेशन","Notifications"),16,TEXT,true),19);
        quietHint=label("",14,MUTED,false);put(body,quietHint,6);
        put(body,label("Redmi / HyperOS",16,TEXT,true),19);
        put(body,button(t("साइड की लाइन और टच का गोला","Sidebar and touch dots"),false,v->phoneHelp()),8);
        put(body,label(t("अपडेट","Updates"),16,TEXT,true),19);
        updates=button(t("अपडेट जाँचें","Check for Updates"),false,v->checkUpdates());
        buttonIcon(updates,R.drawable.ic_arrow,MINT);put(body,updates,8);
        put(body,label(t("सिर्फ़ आपके दबाने पर GitHub से जाँच होगी।","Checks GitHub only when tapped."),13,MUTED,false),5);
        put(body,button(t("वापस जाएँ","Done"),true,v->options.dismiss()),16);
        refresh();
        options=new AlertDialog.Builder(this).setView(scroll).create();
        options.setOnDismissListener(v->{cancelUpdateCheck();quiet=null;quietHint=null;assistLabel=null;updates=null;options=null;});
        options.show();
        options.getWindow().setBackgroundDrawable(bg(BG,23));
        options.getWindow().getDecorView().setClipToOutline(true);
    }
    private void openQuickControls(){
        startActivity(new Intent(this,QuickControls.class)
            .setAction(android.service.quicksettings.TileService.ACTION_QS_TILE_PREFERENCES)
            .putExtra(Intent.EXTRA_COMPONENT_NAME,new ComponentName(this,Quick.class)));
    }
    protected void onSaveInstanceState(Bundle out){
        out.putBoolean("waitingAccess",waitingAccess);out.putBoolean("options",options!=null&&options.isShowing());
        super.onSaveInstanceState(out);
    }
    @Override protected void onNewIntent(Intent intent){
        super.onNewIntent(intent);
        if(NotificationManager.ACTION_AUTOMATIC_ZEN_RULE.equals(intent.getAction()))openOptions();
    }
    protected void onResume(){
        super.onResume();
        Quiet.disable(this);
        if(waitingAccess){
            waitingAccess=false;
            Quiet.disable(this);
        }
        refresh();
    }
    void phoneHelp(){
        new AlertDialog.Builder(this).setTitle(t("Redmi की सेटिंग्स","Redmi settings"))
        .setMessage(t("Game Turbo की लाइन के लिए In-game shortcuts जाँचें। दाईं सफ़ेद लाइन हटाने के लिए Additional settings → Floating windows → Sidebar में Always show बंद करें। ज़रूरत पड़े तो वीडियो और गेम के विकल्प भी जाँचें। इससे दूसरे ऐप में भी शॉर्टकट छिपेगा।\n\nटच का गोला हटाने के लिए Screen Recorder → Show touch gestures बंद करें। बिना रिकॉर्डिंग के भी गोला दिखे तो पहले से चालू Developer options में Show taps जाँचें।",
            "For Game Turbo, check In-game shortcuts. For the white handle, go to Additional settings → Floating windows → Sidebar. Disable Always show. Check the video and game switches too. This affects other apps.\n\nFor touch dots, disable Show touch gestures in Screen Recorder. If dots also appear without a recording, check Show taps if Developer options is already enabled."))
        .setPositiveButton(t("फ़ोन सेटिंग्स खोलें","Open phone settings"),(a,b)->{
            try{startActivity(new Intent(Settings.ACTION_SETTINGS));}catch(RuntimeException e){toast("Settings → Sidebar");}
        }).setNegativeButton(android.R.string.cancel,null).show();
    }
    @Override public void onWindowFocusChanged(boolean focus){
        super.onWindowFocusChanged(focus);if(focus)refresh();
    }
    void refresh(){
        updateTimer();
        refreshDashboard();
        if(modeLabel!=null)modeLabel.setText(modeName(Modes.get(this)));
        if(assistLabel!=null)assistLabel.setText(Build.VERSION.SDK_INT<31?t("Android 12 से उपलब्ध","Requires Android 12") :
            !ModePolicy.panelAssist(Modes.get(this))?t("Classic में निष्क्रिय","Inactive in Classic"):
            !PanelAssist.enabled(this)?t("बंद · वैकल्पिक Accessibility अनुमति","Off · Optional Accessibility access"):
            PanelAssist.ready()?t("चालू · गलती से खुला पैनल बंद करें","On · Dismiss accidental shade"):
                t("Accessibility में अनुमति बाकी है","Waiting for Accessibility access"));
        if(quietHint==null)return;
        quietHint.setText(Quiet.pending(this)&&!Shade.active?
            t("अगर KeepMoon का पुराना DND नियम रह गया है तो फ़ोन के Modes में जाँचें।","If KeepMoon's old DND rule remains on, check it under phone Modes."):
            t("आवाज़, वाइब्रेशन और नोटिफिकेशन लिस्ट नहीं बदलते। Android के बैनर Fullscreen में भी दिख सकते हैं। KeepMoon फ़ोन की नोटिफिकेशन सेटिंग नहीं बदलता।","Sound, vibration and notification list remain unchanged. Android banners may appear in Fullscreen. KeepMoon does not change phone notification settings."));
    }
    private void refreshDashboard(){
        if(start==null||exit==null||tile==null)return;
        boolean active=SessionTimer.active()!=null||Shade.active;
        boolean allowed=Settings.canDrawOverlays(this);
        boolean legacyActive=active&&!Shade.active;
        exit.setText(!allowed?t("दूसरे ऐप्स पर दिखाने की अनुमति दें","Allow display over other apps first"):
            t("हटाने के लिए दो उँगलियाँ 2 सेकंड रखें","Hold two fingers for 2 seconds to exit"));
        start.setText(active?(legacyActive?t("स्क्रीन से बाहर निकलें","Exit on black screen"):t("रोकें","Stop")):
            !allowed?t("अनुमति दें","Allow access"):t("स्क्रीन काली करें","Start black screen"));
        start.setEnabled(!legacyActive);start.setAlpha(legacyActive?.65f:1f);
        tile.setEnabled(allowed&&!active);tile.setAlpha(allowed&&!active?1f:.55f);
    }
    private void startOrStop(){
        if(Shade.active){
            if(prefs(this).getBoolean("pin",false)&&secure(this)){
                startActivity(new Intent(this,Confirm.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
            }else stopService(new Intent(this,Shade.class));
            return;
        }
        if(SessionTimer.active()!=null)return;
        begin();
    }
    private void chooseDuration(){
        if(SessionTimer.active()!=null)return;
        int[] choices=QuickPreferenceModel.PRESETS;
        String[] labels=new String[choices.length];
        int checked=-1;
        for(int i=0;i<choices.length;i++){
            labels[i]=durationName(choices[i]);
            if(choices[i]==duration(this))checked=i;
        }
        new AlertDialog.Builder(this).setTitle(t("सेशन का समय","Session timer"))
            .setSingleChoiceItems(labels,checked,(dialog,index)->{
                prefs(this).edit().putInt("durationMinutes",choices[index]).apply();
                dialog.dismiss();updateTimer();
            }).setNeutralButton(t("अपना समय","Custom"),(a,b)->customDuration())
            .setNegativeButton(android.R.string.cancel,null).show();
    }
    private void customDuration(){
        EditText input=new EditText(this);input.setSingleLine(true);
        input.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
        input.setHint(t("1–120 मिनट","1–120 minutes"));
        AlertDialog dialog=new AlertDialog.Builder(this).setTitle(t("सेशन का समय","Session timer"))
            .setView(input).setPositiveButton(android.R.string.ok,null)
            .setNegativeButton(android.R.string.cancel,null).create();
        dialog.setOnShowListener(v->dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(clicked->{
            try{
                int n=Integer.parseInt(input.getText().toString());
                if(n<1||n>SessionTiming.MAX_MINUTES)throw new NumberFormatException();
                prefs(this).edit().putInt("durationMinutes",n).apply();dialog.dismiss();updateTimer();
            }catch(NumberFormatException bad){input.setError(t("1–120 चुनें","Choose 1–120"));}
        }));dialog.show();
    }
    private String durationName(int minutes){return minutes==0?t("मैनुअल","Manual"):minutes+t(" मिनट"," min");}
    private void updateTimer(){
        if(orbit==null||durationLabel==null||durationRow==null)return;
        SessionTiming active=SessionTimer.active();
        int selected=active==null?duration(this):active.minutes;
        long now=SystemClock.elapsedRealtime();
        String status=active==null?t("तैयार","Ready"):t("चालू","Active");
        if(active==null&&!Settings.canDrawOverlays(this))status=t("अनुमति बाकी","Access needed");
        String time=active!=null&&active.timed()?SessionTiming.format(active.seconds(now)):durationName(selected);
        orbit.update(status,time,active==null||!active.timed()?1f:active.fraction(now));
        durationLabel.setText(durationName(selected));
        durationRow.setEnabled(active==null);
        durationRow.setAlpha(active==null?1f:.65f);
    }
    void begin(){
        if(!Settings.canDrawOverlays(this)){
            try{startActivity(new Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,Uri.parse("package:"+getPackageName())));}
            catch(Exception e){toast(t("सेटिंग्स में KeepMoon के लिए Display over other apps चालू करें।","Enable display over other apps for KeepMoon in Settings."));}
            return;
        }
        if(prefs(this).getBoolean("ready",false)){startShield();return;}
        if(Build.VERSION.SDK_INT>=33 && checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED && !asked){
            asked=true;requestPermissions(new String[]{android.Manifest.permission.POST_NOTIFICATIONS},7);return;
        }
        showInstructions();
    }
    public void onRequestPermissionsResult(int r,String[] names,int[] results){super.onRequestPermissionsResult(r,names,results);if(r==7)showInstructions();}
    void startShield(){
        Shade.begin(this);
    }
    void showInstructions(){
        new AlertDialog.Builder(this).setTitle(t("पहले बाहर निकलना सीखें","Try the exit gesture"))
        .setMessage(t("स्क्रीन काली होगी। दो उँगलियाँ बीच में एक साथ 2 सेकंड रखें। ज़रूरत हो तो पावर बटन से फ़ोन स्लीप करें या नोटिफिकेशन में Stop दबाएँ।","The screen will go black. Hold two fingers still in the middle for 2 seconds. To stop in an emergency, put the phone to sleep or tap Stop in the notification."))
        .setPositiveButton(t("शुरू करें","Start"),(a,b)->{prefs(this).edit().putBoolean("ready",true).apply();
            startShield();})
        .setNegativeButton(android.R.string.cancel,null).show();
    }
    void toast(String s){Toast.makeText(this,s,Toast.LENGTH_LONG).show();}
    void manual(){toast(t("Control Center खोलें → Edit → KeepMoon जोड़ें।","Open Quick Settings → Edit → Add KeepMoon."));}
    void addTile(){
        if(!prefs(this).getBoolean("ready",false)){toast(t("पहले काली स्क्रीन आज़माएँ।","Try the black screen first."));return;}
        if(Build.VERSION.SDK_INT<33){manual();return;}
        try{getSystemService(StatusBarManager.class).requestAddTileService(new ComponentName(this,Quick.class),"KeepMoon",Icon.createWithResource(this,R.drawable.moon),getMainExecutor(),result->{
            if(result==StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ADDED||result==StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ALREADY_ADDED)
                tile.setText(t("✓  Quick Settings में है","✓  Added to Quick Settings"));else manual();
        });}catch(RuntimeException e){manual();}
    }
}
