package in.nightpocket.beta;

import android.app.AlertDialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.SharedPreferences;
import android.os.Build;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.ScrollView;
import android.widget.TextView;

/** Manual beta QA, no telemetry, no notification content, no device identifier. */
final class DeviceCheck {
    private static final String PREF="device_check_v1";
    private static final String[] KEYS={"display_dark","movement","touch","left_shade","right_center","playback",
            "banner","sound","vibration","list","call","alarm","gesture_exit","power_exit","restore","previous_app"};
    private static final String[] EN={
        "Screen appears completely dark (visual observation only)",
        "Screen stays dark when phone is moved",
        "Touches do not affect the covered app",
        "Top-left swipe does not expose notification shade",
        "Top-right swipe does not expose Control Center",
        "Video/media continues while covered",
        "Message pop-up does not appear",
        "Message sound remains audible",
        "Message vibration remains present",
        "Message remains in notification list after exit",
        "Incoming call is available normally",
        "Alarm works normally",
        "Two-finger exit works",
        "Power-button recovery works",
        "Previous brightness and normal banners return after exit",
        "Previous app is still usable after exit"};
    private static final String[] HI={
        "स्क्रीन पूरी काली दिखती है (केवल आँख से जाँच)",
        "फ़ोन हिलाने पर स्क्रीन काली रहती है",
        "टच से पीछे वाले ऐप में बदलाव नहीं होता",
        "ऊपर बाएँ से स्वाइप पर नोटिफिकेशन पैनल नहीं खुलता",
        "ऊपर दाएँ से स्वाइप पर कंट्रोल सेंटर नहीं खुलता",
        "वीडियो / मीडिया लगातार चलता है",
        "मैसेज का पॉप-अप नहीं दिखता",
        "मैसेज की आवाज़ सुनाई देती है",
        "मैसेज की वाइब्रेशन आती है",
        "बाहर निकलने पर मैसेज लिस्ट में रहता है",
        "आने वाली कॉल सामान्य रहती है",
        "अलार्म सामान्य चलता है",
        "दो उँगलियों से बाहर निकल सकते हैं",
        "पावर बटन से बाहर निकल सकते हैं",
        "बाहर निकलने पर पुरानी ब्राइटनेस और बैनर वापस आते हैं",
        "बाहर निकलने पर पिछला ऐप सामान्य चलता है"};
    static void advancedInfo(Main a) {
        new AlertDialog.Builder(a).setTitle(a.t("असली डिस्प्ले ऑफ · परीक्षण","True display off · research"))
          .setMessage(a.t("यह बीटा बिना दूसरे ऐप के सामान्य ब्लैक स्क्रीन और कम ब्राइटनेस देता है। LCD की बैकलाइट पूरी तरह बंद होने का दावा नहीं है। असली डिस्प्ले पावर ऑफ अभी केवल समर्थित Android पर अलग सुरक्षित तकनीकी परीक्षण के बाद उपलब्ध हो सकता है। किसी भी डिबगिंग अनुमति या नेटवर्क का उपयोग यह बीटा नहीं करता।",
              "This beta uses the standard black shield and minimum brightness without another app. It does not claim to turn an LCD backlight off. True display power-off may be possible after a separate recovery and hardware test on supported Android versions. This beta does not use debugging permission or networking."))
          .setPositiveButton(android.R.string.ok,null).show();
    }
    static void show(Main a){
        SharedPreferences prefs=a.getSharedPreferences(PREF,Context.MODE_PRIVATE);
        ScrollView scroll=new ScrollView(a);
        LinearLayout box=a.stack(true);box.setPadding(a.d(16),a.d(14),a.d(16),a.d(14));box.setBackgroundColor(Main.BG);scroll.addView(box);
        a.put(box,a.label(a.t("पहले किसी वीडियो पर ब्लैक स्क्रीन चालू करके टेस्ट करें। फिर यहाँ हर नतीजा भरें। रिपोर्ट केवल आपके कॉपी करने पर बाहर जाती है।",
            "Start the black shield over a video and test these items. Then mark each result here. Nothing is sent automatically."),14,Main.TEXT,false),0);
        a.put(box,a.label(a.t("फ़ोन","Phone")+": "+Build.MANUFACTURER+" "+Build.MODEL+" · Android "+Build.VERSION.RELEASE,13,Main.MUTED,false),8);
        a.put(box,a.label(a.t("स्क्रीन प्रकार (आपकी जानकारी)","Display type (your selection)"),14,Main.TEXT,true),14);
        String[] displays={"Unknown / पता नहीं","OLED / AMOLED","LCD / LED-backlit LCD"};
        RadioGroup type=choices(a,displays,prefs.getInt("panel",0),v->prefs.edit().putInt("panel",v).apply());
        box.addView(type);
        for(int i=0;i<KEYS.length;i++){
            String key=KEYS[i]; final int index=i;
            a.put(box,a.label((i+1)+". "+(Main.hindi(a)?HI[i]:EN[i]),14,Main.TEXT,true),14);
            RadioGroup row=choices(a,new String[]{a.t("बाकी","Untested"),a.t("पास","Pass"),a.t("फेल","Fail")},
                prefs.getInt(key,0),v->prefs.edit().putInt(KEYS[index],v).apply());
            box.addView(row);
        }
        a.put(box,a.button(a.t("रिपोर्ट कॉपी करें","Copy test report"),true,v->{
            StringBuilder report=new StringBuilder("NightPocket 0.7.0-beta — manual device test\n");
            report.append("Device: ").append(Build.MANUFACTURER).append(" ").append(Build.MODEL)
                .append(" | Android ").append(Build.VERSION.RELEASE).append(" (API ").append(Build.VERSION.SDK_INT).append(")\n");
            int panel=prefs.getInt("panel",0);report.append("Display (self-reported): ").append(displays[Math.max(0,Math.min(panel,2))]).append("\n");
            report.append("Current mode: ").append(a.modeName(Modes.get(a))).append("\n");
            for(int i=0;i<KEYS.length;i++)report.append(EN[i]).append(": ").append(result(prefs.getInt(KEYS[i],0))).append("\n");
            report.append("Manual observations; no measurement of backlight power or battery.");
            ClipboardManager clipboard=a.getSystemService(ClipboardManager.class);
            clipboard.setPrimaryClip(ClipData.newPlainText("NightPocket test report",report.toString()));
            a.toast(a.t("रिपोर्ट कॉपी हो गई।","Test report copied."));
        }),15);
        AlertDialog dialog=new AlertDialog.Builder(a).setTitle(a.t("फ़ोन कम्पैटिबिलिटी टेस्ट","Device compatibility test")).setView(scroll)
            .setPositiveButton(a.t("बंद करें","Done"),null).create();
        dialog.show();
        if(dialog.getWindow()!=null)dialog.getWindow().setBackgroundDrawable(a.bg(Main.BG,23));
    }
    private interface IntAction{void set(int index);}
    private static RadioGroup choices(Main a,String[] values,int selected,IntAction cb){
        RadioGroup group=new RadioGroup(a);group.setOrientation(RadioGroup.HORIZONTAL);
        for(int i=0;i<values.length;i++){
            RadioButton b=new RadioButton(a);b.setId(View.generateViewId());b.setText(values[i]);b.setTextColor(Main.TEXT);
            b.setTextSize(12);b.setButtonTintList(android.content.res.ColorStateList.valueOf(Main.MINT));
            RadioGroup.LayoutParams lp=new RadioGroup.LayoutParams(0,-2,1f);group.addView(b,lp);
            if(i==selected)group.check(b.getId());
        }
        group.setOnCheckedChangeListener((g,id)->{for(int j=0;j<g.getChildCount();j++)if(g.getChildAt(j).getId()==id){cb.set(j);break;}});
        return group;
    }
    static String result(int n){return n==1?"PASS":n==2?"FAIL":"UNTESTED";}
}
