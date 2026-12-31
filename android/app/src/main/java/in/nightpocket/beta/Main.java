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
    static final int TEXT=0xfff1f6fc, MUTED=0xffa6b9cc, MINT=0xff8ceadc, CARD=0xff121e2d, BG=0xff090f18;
    static SharedPreferences prefs(Context c){return c.getSharedPreferences("mode",0);}
    static boolean hindi(Context c){return prefs(c).getBoolean("hi",true);}
    String t(String hi,String en){return hindi(this)?hi:en;}
    int d(float value){return Math.round(value*getResources().getDisplayMetrics().density);}
    static final int LINE=0xff233141;
    Button start,tile,quiet,updates;
    private Thread updateCheck;
    private int updateGeneration;
    TextView quietHint,exit,modeLabel,assistLabel;
    AlertDialog options;
    boolean asked,waitingAccess;
    final SharedPreferences.OnSharedPreferenceChangeListener changes=(prefs,k)->refresh();
    @Override protected void onStart(){super.onStart();prefs(this).registerOnSharedPreferenceChangeListener(changes);}
    @Override protected void onStop(){cancelUpdateCheck();prefs(this).unregisterOnSharedPreferenceChangeListener(changes);super.onStop();}
    @Override protected void onDestroy(){cancelUpdateCheck();if(options!=null)options.dismiss();super.onDestroy();}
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
    String modeName(int m){
        switch(m){
            case Modes.GUARD:return "Swipe Guard  ·  Beta";
            case Modes.PLUS:return t("फुलस्क्रीन प्लस","Fullscreen Plus");
            case Modes.CLASSIC:return t("क्लासिक","Classic");
            default:return t("फुलस्क्रीन","Fullscreen");
        }
    }
    void chooseMode(){
        new AlertDialog.Builder(this).setTitle(t("स्क्रीन मोड","Screen mode"))
            .setSingleChoiceItems(new String[]{modeName(0),modeName(1),modeName(2),modeName(3)},Modes.get(this),(dialog,index)->{
                prefs(this).edit().putInt("modeChoice",index).apply();dialog.dismiss();refresh();
            }).setNeutralButton(t("अंतर समझें","Compare"),(a,b)->new AlertDialog.Builder(this).setTitle(t("कौन सा मोड चुनें?","Choose a mode"))
            .setMessage(t("फुलस्क्रीन से शुरू करें। ऊपर आइकन रह जाएँ तो प्लस आज़माएँ। अगर चल रहा ऐप रुकता है तो क्लासिक चुनें। इसमें सिस्टम बार दिख सकते हैं।\n\nSwipe Guard Android से स्क्रीन पिन करने को कहता है। पिछला ऐप रुक सकता है और Control Center फिर भी खुल सकता है।",
            "Start with Fullscreen. If system bars remain, try Plus. If another app pauses, try Classic. System bars may appear.\n\nSwipe Guard requests Android screen pinning. The previous app may pause and Control Center may still open."))
            .setPositiveButton(android.R.string.ok,null).show())
            .setNegativeButton(android.R.string.cancel,null).show();
    }
    protected void onCreate(Bundle b){
        super.onCreate(b);waitingAccess=b!=null&&b.getBoolean("waitingAccess",false);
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
        ImageView logo=icon(R.drawable.app_icon,0);logo.setScaleX(1.68f);logo.setScaleY(1.68f);
        head.addView(logo,d(37),d(37));
        TextView name=label("NightPocket",23,TEXT,true);name.setLetterSpacing(-.035f);name.setPadding(d(9),0,0,0);
        head.addView(name,new LinearLayout.LayoutParams(0,WRAP_CONTENT,1));
        ImageButton settings=new ImageButton(this);settings.setImageResource(R.drawable.ic_gear);
        settings.setBackground(touch(CARD,24));settings.setContentDescription(t("सेटिंग्स","Settings"));
        settings.setOnClickListener(v->openOptions());head.addView(settings,d(46),d(46));put(page,head,0);
        LinearLayout hero=stack(true);hero.setBackground(bg(0xff101c2b,26));hero.setClipToOutline(true);
        ImageView lake=icon(R.drawable.dusk,0);lake.setAdjustViewBounds(true);lake.setScaleType(ImageView.ScaleType.FIT_XY);
        put(hero,lake,0);
        LinearLayout actions=stack(true);actions.setPadding(d(20),0,d(20),d(18));
        start=button("",true,v->begin());buttonIcon(start,R.drawable.ic_power,BG);put(actions,start,0);
        exit=label("",14,0xffc0d0df,false);exit.setGravity(Gravity.CENTER);put(actions,exit,13);
        put(hero,actions,-20);put(page,hero,16);
        tile=button(t("Quick Settings में जोड़ें","Add to Quick Settings"),false,v->addTile());
        buttonIcon(tile,R.drawable.ic_tile,MINT);put(page,tile,12);
        TextView section=label(t("स्क्रीन और टच","Screen & touch"),17,TEXT,true);
        section.setPadding(d(4),0,0,0);put(page,section,22);
        LinearLayout card=group();
        modeLabel=setting(card,R.drawable.ic_mode,t("स्क्रीन मोड","Screen mode"),"",v->chooseMode(),null);
        setting(card,R.drawable.ic_sun,t("न्यूनतम ब्राइटनेस","Minimum brightness"),
            t("बाहर निकलते ही पहले जैसी","Restores on exit"),v->lightInfo(),null);
        assistLabel=setting(card,R.drawable.ic_shield,t("पैनल असिस्ट","Panel Assist"),"",v->panelInfo(),null);
        boolean ok=supported(this);
        option(card,R.drawable.ic_sensor,"near",t("पॉकेट सेंसर","Pocket sensor"),
            ok?t("ढकने पर डिस्प्ले बंद हो सकता है","May turn display off when covered"):t("इस फ़ोन पर उपलब्ध नहीं","Unavailable on this phone"),ok);
        put(page,card,10);
        LinearLayout testing=group();
        setting(testing,R.drawable.ic_shield,t("फ़ोन का टेस्ट","Device test"),
            t("ब्लैक स्क्रीन, आवाज़ और कंट्रोल सेंटर की जाँच","Check screen, alerts and Control Center"),v->DeviceCheck.show(this),null);
        setting(testing,R.drawable.ic_mode,t("असली डिस्प्ले ऑफ","True display off"),
            Build.VERSION.SDK_INT>=35?t("प्रयोगाधीन · फ़ोन पर टेस्ट बाकी","Experimental · hardware test pending"):
                t("इस Android पर सत्यापित नहीं","Not verified on this Android"),v->DeviceCheck.advancedInfo(this),null);
        put(page,testing,12);
        LinearLayout updateCard=group();
        updates=button(t("अपडेट जाँचें","Check for Updates"),false,v->checkUpdates());
        buttonIcon(updates,R.drawable.ic_arrow,MINT);put(updateCard,updates,0);
        TextView updateHint=label(t("सिर्फ़ आपके दबाने पर GitHub से नए वर्ज़न की जानकारी। डाउनलोड और इंस्टॉल आपके नियंत्रण में हैं।",
            "Only checks GitHub when you tap. You choose whether to download and install."),13,MUTED,false);
        updateHint.setPadding(d(16),0,d(16),d(13));put(updateCard,updateHint,0);put(page,updateCard,12);

        TextView hint=label(t("दूसरे ऐप के ऊपर इस्तेमाल के लिए Quick Settings में NightPocket दबाएँ।","Tap NightPocket in Quick Settings to use it over another app."),13,MUTED,false);
        hint.setPadding(d(5),0,d(5),0);put(page,hint,16);
        refresh();
        if((b!=null&&b.getBoolean("options"))||NotificationManager.ACTION_AUTOMATIC_ZEN_RULE.equals(getIntent().getAction()))page.post(this::openOptions);
    }
    private void cancelUpdateCheck(){
        updateGeneration++;
        if(updateCheck!=null){updateCheck.interrupt();updateCheck=null;}
        if(updates!=null){updates.setEnabled(true);updates.setText(t("अपडेट जाँचें","Check for Updates"));}
    }
    private void checkUpdates(){
        if(updateCheck!=null||isFinishing()||isDestroyed())return;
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
                if(generation!=updateGeneration||isFinishing()||isDestroyed())return;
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
        },"NightPocket-update-check");
        updateCheck.start();
    }
    private void lightInfo(){
        new AlertDialog.Builder(this).setTitle(t("न्यूनतम ब्राइटनेस","Minimum brightness"))
            .setMessage(t("काली स्क्रीन फ़ोन से सबसे कम ब्राइटनेस माँगती है। फ़ोन का स्लाइडर और ऑटो-ब्राइटनेस नहीं बदलते।\n\nदो उँगलियाँ 2 सेकंड रखने या पावर बटन से फ़ोन सुलाने पर यह असर हटता है। ऑटो-ब्राइटनेस रोशनी के हिसाब से बदल सकती है। पावर बटन से चल रहा ऐप रुक सकता है।",
                "The black window requests the lowest supported brightness. Your slider and automatic brightness setting stay untouched.\n\nExit with two fingers or put the phone to sleep to release it. Adaptive brightness follows ambient light. Power may pause the current app."))
            .setPositiveButton(android.R.string.ok,null).show();
    }
    private void panelInfo(){
        if(Build.VERSION.SDK_INT<31){toast(t("Android 12 या नया वर्ज़न चाहिए।","Requires Android 12 or later."));return;}
        AlertDialog.Builder dialog=new AlertDialog.Builder(this).setTitle("Panel Assist  ·  Beta")
            .setMessage(t("काली स्क्रीन पर गलती से खुला पैनल बंद करने के लिए यह वैकल्पिक Accessibility सेवा Android के उपलब्ध सिस्टम कमांड देखती है। पैनल खुलते ही बंद करने का एक अनुरोध भेजती है। खुला रखने के लिए 5 सेकंड के अंदर फिर स्वाइप करें।\n\nयह स्क्रीन का कंटेंट, टच या मैसेज नहीं पढ़ती और कोई डेटा सेव या शेयर नहीं करती। HyperOS का अलग Control Center खुला रह सकता है। पावर बटन और बाहर निकलने का इशारा काम करेंगे।",
              "This optional accessibility service checks available system actions only during a black screen. When a panel opens accidentally it requests dismissal once. Swipe again within 5 seconds to keep it open.\n\nNo screen contents, touches or messages are read. No event data is stored or shared. HyperOS Control Center may stay open. Power and the exit gesture remain available."))
            .setNegativeButton(android.R.string.cancel,null);
        if(PanelAssist.enabled(this)||PanelAssist.ready())dialog.setNeutralButton(t("बंद करें","Turn off"),(a,b)->{PanelAssist.disable(this);refresh();});
        if(!PanelAssist.enabled(this)||!PanelAssist.ready())dialog.setPositiveButton(t("सहमत हूँ","Agree & continue"),(a,b)->{
            prefs(this).edit().putBoolean("assist",true).apply();
            if(!PanelAssist.ready())try{startActivity(new Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS));}
            catch(RuntimeException e){toast("Settings → Accessibility → NightPocket");}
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
        boolean locked=secure(this);
        LinearLayout pin=group();option(pin,R.drawable.ic_lock,"pin",t("बाहर निकलते समय PIN","Verify on exit"),locked?
            t("Swipe Guard में फ़ोन की Unpin सेटिंग लागू होगी।","Swipe Guard uses system unpin settings."):t("पहले स्क्रीन लॉक सेट करें।","Set up a screen lock first."),locked);put(body,pin,14);
        put(body,label(t("नोटिफिकेशन","Notifications"),16,TEXT,true),19);
        quietHint=label("",14,MUTED,false);put(body,quietHint,6);
        put(body,button(t("बैनर की सेटिंग्स","Banner settings"),false,v->banners()),10);
        put(body,label(t("NightPocket मैसेज की आवाज़ या वाइब्रेशन बंद नहीं करता।","NightPocket does not mute message sounds or vibration."),13,MUTED,false),8);
        put(body,label("Redmi  /  HyperOS",16,TEXT,true),19);
        put(body,button(t("Control Center सेटअप","Control Center setup"),false,v->redmi()),10);
        put(body,button(t("साइड की लाइन और टच का गोला","Sidebar and touch dots"),false,v->phoneHelp()),8);
        put(body,label(t("काली स्क्रीन फ़ोन लॉक नहीं करती। सिस्टम अलर्ट दिख सकते हैं। Stop से बिना PIN के भी बाहर निकल सकते हैं। चालू ऐप बैटरी इस्तेमाल करेंगे।",
            "The black screen does not lock your phone. System alerts can appear. The Stop action works without a PIN. Active apps still use power."),13,MUTED,false),18);
        put(body,button(t("वापस जाएँ","Done"),true,v->options.dismiss()),16);
        refresh();
        options=new AlertDialog.Builder(this).setView(scroll).create();
        options.setOnDismissListener(v->{quiet=null;quietHint=null;options=null;});
        options.show();
        options.getWindow().setBackgroundDrawable(bg(BG,23));
        options.getWindow().getDecorView().setClipToOutline(true);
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
    private void banners(){
        boolean silent=Quiet.selected(this);
        new AlertDialog.Builder(this).setTitle(t("सिर्फ़ ऊपर का बैनर","Only the pop-up banner"))
            .setMessage((silent?t("आवाज़ के लिए पहले NightPocket का साइलेंट मोड बंद करें।\n\n","Turn off NightPocket silent mode to keep sound.\n\n"):"")+
                t("Redmi में Settings → Notifications & status bar → Floating notifications खोलें।\n\nजिस ऐप के बैनर छिपाने हैं, सिर्फ़ उसका Floating notifications बंद करें। Allow notifications, Sound और Vibration पहले जैसे रखें। Phone और Clock को न बदलें।\n\nयह बदलाव काली स्क्रीन हटने के बाद भी रहेगा। थोड़ी देर के लिए Hide temporarily दिखे तो उसे चुनें और आते हुए बैनर पर ऊपर स्वाइप करें।",
                  "Go to Settings → Notifications & status bar → Floating notifications on Redmi.\n\nTurn off only Floating notifications for the apps you choose. Keep Allow notifications, Sound and Vibration unchanged. Leave Phone and Clock alone.\n\nThis setting stays in effect after exit. For a temporary pause, use Hide temporarily if offered and swipe up on an incoming banner."))
            .setPositiveButton(t("फ़ोन सेटिंग्स","Phone settings"),(a,b)->openSettings())
            .setNeutralButton(t("ऐप चुनें","Choose app"),(a,b)->chooseBannerApp())
            .setNegativeButton(android.R.string.cancel,null).show();
    }
    private void openSettings(){
        try{startActivity(new Intent(Settings.ACTION_SETTINGS));}
        catch(RuntimeException e){toast("Settings → Floating notifications");}
    }
    private void chooseBannerApp(){
        // Static shortcuts only. No installed-app inventory or access to message content.
        String[] names={"WhatsApp","WhatsApp Business","Telegram","Instagram","Google Messages","Gmail",t("अन्य ऐप","Other apps")};
        String[] ids={"com.whatsapp","com.whatsapp.w4b","org.telegram.messenger","com.instagram.android","com.google.android.apps.messaging","com.google.android.gm"};
        new AlertDialog.Builder(this).setTitle(t("सिर्फ़ Floating notifications बंद करें","Turn off only Floating notifications"))
            .setItems(names,(a,i)->{
                if(i<ids.length){
                    try{startActivity(new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE,ids[i]));return;}
                    catch(RuntimeException ignored){}
                }
                if(Build.VERSION.SDK_INT>=33)try{startActivity(new Intent(Settings.ACTION_ALL_APPS_NOTIFICATION_SETTINGS));return;}
                catch(RuntimeException ignored){}
                openSettings();
            }).setNegativeButton(android.R.string.cancel,null).show();
    }
    private void redmi(){
        new AlertDialog.Builder(this).setTitle("Redmi  ·  Game Turbo")
        .setMessage(t("1. Security → Game Turbo में + दबाएँ। Swipe Guard या फुलस्क्रीन प्लस के लिए NightPocket जोड़ें। बाकी मोड में वह ऐप जोड़ें जो आप चला रहे हैं।\n\n2. ⚙ → Game DND → Enhanced experience में Don't open Notification shade दिखे तो चालू करें।\n\n3. ज़रूरत हो तो Game DND में Restrict buttons and gestures आज़माएँ। पहले बिना पिनिंग के बाहर निकलने का तरीका जाँचें।\n\nये सेटिंग दूसरे गेम पर भी लागू हो सकती हैं। HyperOS पर दायाँ Control Center अलग हो सकता है।",
        "1. In Security → Game Turbo tap +. Add NightPocket for Swipe Guard or Fullscreen Plus. For other modes add the app you are using.\n\n2. Under ⚙ → Game DND → Enhanced experience, try Don't open Notification shade if available.\n\n3. If needed, try Restrict buttons and gestures under Game DND. Test your exit first without pinning.\n\nThese settings can affect other games. The right-side Control Center may behave differently."))
        .setPositiveButton(t("Security खोलें","Open Security"),(a,b)->{
            try{
                Intent i=getPackageManager().getLaunchIntentForPackage("com.miui.securitycenter");
                if(i==null)throw new ActivityNotFoundException();
                startActivity(i);
            }catch(RuntimeException e){toast(t("फ़ोन पर Security → Game Turbo खोलें।","Open Security → Game Turbo on your phone."));}
        }).setNegativeButton(android.R.string.cancel,null).show();
    }
    private void enableQuiet(){
        if(!Quiet.enable(this)){
            Quiet.disable(this);
            new AlertDialog.Builder(this).setTitle("NightPocket · DND")
                .setMessage(t("साइलेंट मोड शुरू नहीं हुआ। फ़ोन के Do Not Disturb या Modes में NightPocket नियम और अनुमति जाँचें।",
                 "Could not enable silent mode. Check access and the NightPocket rule in Do Not Disturb or Modes."))
                .setPositiveButton(android.R.string.ok,null).show();
        }
        refresh();
    }
    private void toggleQuiet(){
        if(Quiet.selected(this)&&Quiet.access(this)){
            Quiet.disable(this);refresh();return;
        }
        new AlertDialog.Builder(this).setTitle(t("मैसेज भी साइलेंट करें?","Silence messages too?"))
            .setMessage(t("काली स्क्रीन के दौरान NightPocket अपना Do Not Disturb नियम चालू करेगा। सामान्य नोटिफिकेशन की आवाज़, वाइब्रेशन और बैनर दबेंगे। मैसेज लिस्ट में रहेंगे। कॉल, अलार्म, मीडिया और प्राथमिकता वाले अलर्ट की अनुमति रहेगी। यह ऐप मैसेज नहीं पढ़ता।\n\nअगली स्क्रीन पर NightPocket को Do Not Disturb की अनुमति दें और वापस आएँ। अगर ऐप अचानक बंद हो और DND रह जाए तो NightPocket दोबारा खोलें।",
            "During a black screen, NightPocket activates its own Do Not Disturb rule. Ordinary alerts lose sound, vibration and banners but stay in the notification list. Calls, alarms, media and priority alerts are allowed. The app does not read messages.\n\nGrant NightPocket Do Not Disturb access, then return here. If DND remains after an abrupt app stop, reopen NightPocket."))
            .setPositiveButton(t("साइलेंट मोड चालू करें","Enable silent mode"),(a,b)->{
                if(Quiet.access(this)){enableQuiet();return;}
                waitingAccess=true;
                try{startActivity(new Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS));}
                catch(RuntimeException e){waitingAccess=false;toast(t("सेटिंग्स में Do Not Disturb access खोजें।","Search Settings for Do Not Disturb access."));}
            }).setNegativeButton(android.R.string.cancel,null).show();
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
        super.onWindowFocusChanged(focus);if(focus&&assistLabel!=null)refresh();
    }
    void refresh(){
        if(assistLabel==null)return;
        modeLabel.setText(modeName(Modes.get(this)));
        assistLabel.setText(Build.VERSION.SDK_INT<31?t("Android 12 से उपलब्ध","Requires Android 12") :
            !PanelAssist.enabled(this)?t("बंद  ·  गलती से खुला पैनल बंद करें","Off  ·  Dismiss accidental swipes"):
            PanelAssist.ready()?t("चालू  ·  फिर स्वाइप करें तो खुला रहेगा","On  ·  Swipe again to keep open"):
                t("Accessibility में अनुमति बाकी है","Waiting for Accessibility access"));
        boolean guard=Modes.get(this)==Modes.GUARD;
        boolean allowed=guard||Settings.canDrawOverlays(this);
        exit.setText(!allowed?t("दूसरे ऐप्स पर दिखाने की अनुमति दें","Allow display over other apps first"):
            guard&&secure(this)&&prefs(this).getBoolean("pin",false)?
            t("Unpin के लिए नीचे से ऊपर स्वाइप करके रोकें","Swipe up and hold to unpin"):
            t("हटाने के लिए दो उँगलियाँ 2 सेकंड रखें","Hold two fingers for 2 seconds to exit"));
        start.setText(!allowed?t("अनुमति दें","Allow access"):guard?t("Swipe Guard शुरू करें","Start Swipe Guard"):t("स्क्रीन काली करें","Start black screen"));
        tile.setEnabled(allowed);tile.setAlpha(allowed?1f:.55f);
        if(quietHint==null)return;
        boolean enabled=Quiet.selected(this)&&Quiet.access(this);
        if(quiet!=null)quiet.setText(enabled?t("साइलेंट मोड बंद करें","Turn off silent mode"):t("वैकल्पिक  ·  मैसेज भी साइलेंट करें","Optional  ·  Silence messages too"));
        quietHint.setText(Quiet.pending(this)&&!Shade.active?
            t("अगर DND रह गया है तो फ़ोन के Modes में NightPocket जाँचें।","If DND remains on, check NightPocket under Modes."):
            enabled?t("साइलेंट मोड चुना है। काली स्क्रीन पर सामान्य मैसेज की आवाज़ और वाइब्रेशन बंद होंगे।","Silent mode selected. Ordinary message sounds and vibration are suppressed during black screen."):
            t("आवाज़ और वाइब्रेशन पहले जैसे रहेंगे। बैनर के लिए फ़ोन की सेटिंग बदलें। यह सेटिंग बाहर निकलने पर भी रहेगी।","Sound and vibration stay as configured. Banner visibility is controlled by your phone and persists after exit."));
        if(enabled && !Quiet.pending(this)){
            int last=prefs(this).getInt("lastQuiet",0);
            if(last!=0)quietHint.append(last==1?
                t("\nपिछली बार Android ने DND नियम सक्रिय बताया था।","\nAndroid reported the rule active last time."):
                t("\nपिछली बार Android ने DND की पुष्टि नहीं की। Modes में NightPocket जाँचें।","\nLast activation unconfirmed. Check NightPocket under Modes."));
        }
    }
    void begin(){
        if(Modes.get(this)==Modes.GUARD){
            new AlertDialog.Builder(this).setTitle("Swipe Guard")
            .setMessage(t("Android से NightPocket को पिन करने का अनुरोध होगा। मंज़ूरी के बाद स्क्रीन काली होगी। दूसरा ऐप रुक सकता है।\n\nहटाने के लिए दो उँगलियाँ 2 सेकंड रखें। अगर PIN विकल्प चालू है तो Android का Unpin इस्तेमाल करें। नीचे से ऊपर स्वाइप करके रोकें या Back और Recents साथ दबाकर रखें। फ़ोन अनपिन करने पर लॉक हो सकता है। इस मोड में Stop नोटिफिकेशन नहीं है।",
            "Confirm the Android screen pinning prompt to start. Other apps may pause.\n\nHold two fingers for 2 seconds to exit. With PIN enabled use Android’s Unpin gesture. Swipe up and hold, or hold Back and Recents. Unpinning may lock your phone. This mode has no Stop notification."))
            .setPositiveButton(t("आज़माएँ","Try"),(a,b)->{
                prefs(this).edit().putBoolean("guardReady",true).apply();
                startActivity(new Intent(this,Guard.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
            }).setNegativeButton(android.R.string.cancel,null).show();return;
        }
        if(!Settings.canDrawOverlays(this)){
            try{startActivity(new Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,Uri.parse("package:"+getPackageName())));}
            catch(Exception e){toast(t("सेटिंग्स में NightPocket के लिए Display over other apps चालू करें।","Enable display over other apps for NightPocket in Settings."));}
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
        if(Modes.get(this)==Modes.PLUS)startActivity(new Intent(this,Trigger.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        else Shade.begin(this);
    }
    void showInstructions(){
        new AlertDialog.Builder(this).setTitle(t("पहले बाहर निकलना सीखें","Try the exit gesture"))
        .setMessage(t("स्क्रीन काली होगी। दो उँगलियाँ बीच में एक साथ 2 सेकंड रखें। ज़रूरत हो तो पावर बटन से फ़ोन स्लीप करें या नोटिफिकेशन में Stop दबाएँ।","The screen will go black. Hold two fingers still in the middle for 2 seconds. To stop in an emergency, put the phone to sleep or tap Stop in the notification."))
        .setPositiveButton(t("शुरू करें","Start"),(a,b)->{prefs(this).edit().putBoolean("ready",true).apply();
            startShield();})
        .setNegativeButton(android.R.string.cancel,null).show();
    }
    void toast(String s){Toast.makeText(this,s,Toast.LENGTH_LONG).show();}
    void manual(){toast(t("Control Center खोलें → Edit → NightPocket जोड़ें।","Open Quick Settings → Edit → Add NightPocket."));}
    void addTile(){
        if(!prefs(this).getBoolean(Modes.get(this)==Modes.GUARD?"guardReady":"ready",false)){toast(t("पहले काली स्क्रीन आज़माएँ।","Try the black screen first."));return;}
        if(Build.VERSION.SDK_INT<33){manual();return;}
        try{getSystemService(StatusBarManager.class).requestAddTileService(new ComponentName(this,Quick.class),"NightPocket",Icon.createWithResource(this,R.drawable.moon),getMainExecutor(),result->{
            if(result==StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ADDED||result==StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ALREADY_ADDED)
                tile.setText(t("✓  Quick Settings में है","✓  Added to Quick Settings"));else manual();
        });}catch(RuntimeException e){manual();}
    }
}
