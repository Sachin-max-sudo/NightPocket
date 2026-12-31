package in.nightpocket.beta;

import android.app.Activity;
import android.app.KeyguardManager;
import android.content.ComponentName;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.service.quicksettings.TileService;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.view.WindowManager;
import android.widget.*;

/** Official QS preferences route. Compact dialog, never starts a shield. */
public final class QuickControls extends Activity {
    private QuickPreferenceModel draft;
    private RadioGroup modes;
    private Spinner duration;
    private EditText custom;
    private Button save;
    private TextView status;
    private String t(String hi,String en){return Main.hindi(this)?hi:en;}
    private int dp(float n){return Math.round(n*getResources().getDisplayMetrics().density);}
    private boolean locked(){
        KeyguardManager keyguard=getSystemService(KeyguardManager.class);
        return keyguard==null||keyguard.isKeyguardLocked()||keyguard.isDeviceLocked();
    }
    private boolean active(){return Shade.active||SessionTimer.active()!=null;}
    private boolean validRoute(){
        Intent intent=getIntent();
        if(intent==null||!TileService.ACTION_QS_TILE_PREFERENCES.equals(intent.getAction()))return false;
        try{
            ComponentName component=intent.getParcelableExtra(Intent.EXTRA_COMPONENT_NAME);
            return component==null||component.equals(new ComponentName(this,Quick.class));
        }catch(RuntimeException invalid){return false;}
    }
    @Override protected void onCreate(Bundle state){
        super.onCreate(state);
        if(!validRoute()||locked()){finish();return;}
        setFinishOnTouchOutside(true);
        draft=new QuickPreferenceModel(Main.prefs(this).getInt("modeChoice",Modes.FULL),Main.duration(this));
        ScrollView scroll=new ScrollView(this);
        LinearLayout body=new LinearLayout(this);body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(dp(20),dp(18),dp(20),dp(16));
        GradientDrawable bg=new GradientDrawable();bg.setColor(Main.CARD);bg.setCornerRadius(dp(24));body.setBackground(bg);
        scroll.addView(body);setContentView(scroll);
        TextView title=label("KeepMoon · "+t("क्विक कंट्रोल","Quick Controls"),20,true);body.addView(title);
        status=label(t("अगले सेशन का मोड और समय चुनें।","Choose mode and time for the next session."),13,false);
        add(body,status,6);
        add(body,label(t("स्क्रीन मोड","Screen mode"),15,true),16);
        modes=new RadioGroup(this);modes.setOrientation(RadioGroup.HORIZONTAL);
        for(int i=0;i<2;i++){
            RadioButton choice=new RadioButton(this);choice.setId(100+i);choice.setText(i==0?t("फुलस्क्रीन","Fullscreen"):t("क्लासिक","Classic"));
            choice.setTextColor(Main.TEXT);modes.addView(choice,new RadioGroup.LayoutParams(0,RadioGroup.LayoutParams.WRAP_CONTENT,1));
        }
        modes.check(100+ModePolicy.index(draft.mode));
        modes.setOnCheckedChangeListener((group,id)->draft.selectMode(id-100));
        add(body,modes,3);
        add(body,label(t("सेशन टाइमर","Session timer"),15,true),13);
        duration=new Spinner(this,Spinner.MODE_DROPDOWN);
        String[] labels=new String[QuickPreferenceModel.PRESETS.length+1];
        for(int i=0;i<QuickPreferenceModel.PRESETS.length;i++){int m=QuickPreferenceModel.PRESETS[i];labels[i]=m==0?t("मैनुअल","Manual"):m+t(" मिनट"," min");}
        labels[labels.length-1]=t("अपना समय (1–120 मिनट)","Custom (1–120 min)");
        ArrayAdapter<String> adapter=new ArrayAdapter<>(this,android.R.layout.simple_spinner_item,labels);
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);duration.setAdapter(adapter);
        duration.setSelection(QuickPreferenceModel.presetIndex(draft.minutes));
        add(body,duration,4);
        custom=new EditText(this);custom.setSingleLine(true);custom.setInputType(InputType.TYPE_CLASS_NUMBER);
        custom.setTextColor(Main.TEXT);custom.setHintTextColor(Main.MUTED);custom.setHint(t("1–120 मिनट","1–120 minutes"));
        if(draft.minutes>0)custom.setText(String.valueOf(draft.minutes));
        add(body,custom,4);
        custom.setVisibility(duration.getSelectedItemPosition()==QuickPreferenceModel.PRESETS.length?View.VISIBLE:View.GONE);
        duration.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener(){
            public void onItemSelected(AdapterView<?> p,View v,int pos,long id){
                custom.setVisibility(pos==QuickPreferenceModel.PRESETS.length?View.VISIBLE:View.GONE);
                if(pos<QuickPreferenceModel.PRESETS.length)draft.selectPreset(pos);
            }
            public void onNothingSelected(AdapterView<?> p){}
        });
        LinearLayout buttons=new LinearLayout(this);buttons.setOrientation(LinearLayout.HORIZONTAL);buttons.setGravity(Gravity.END);
        Button cancel=new Button(this);cancel.setText(t("रद्द करें","Cancel"));cancel.setAllCaps(false);cancel.setOnClickListener(v->finish());
        save=new Button(this);save.setText(t("सेव करें","Save"));save.setAllCaps(false);save.setOnClickListener(v->save());
        buttons.addView(cancel);buttons.addView(save);add(body,buttons,14);
        if(state!=null){
            modes.check(100+ModePolicy.index(state.getInt("draftMode",draft.mode)));
            duration.setSelection(state.getInt("draftPreset",QuickPreferenceModel.presetIndex(draft.minutes)));
            custom.setText(state.getString("draftCustom",custom.getText().toString()));
        }
        refreshActive();
    }
    @Override protected void onStart(){
        super.onStart();
        if(!isFinishing()){
            int available=getResources().getDisplayMetrics().widthPixels-dp(28);
            getWindow().setLayout(Math.min(dp(360),Math.max(dp(220),available)),WindowManager.LayoutParams.WRAP_CONTENT);
        }
    }
    @Override protected void onResume(){super.onResume();if(locked()){finish();return;}refreshActive();}
    @Override public void onWindowFocusChanged(boolean focus){super.onWindowFocusChanged(focus);if(focus)refreshActive();}
    @Override protected void onSaveInstanceState(Bundle state){
        if(draft!=null){
            state.putInt("draftMode",draft.mode);
            state.putInt("draftPreset",duration.getSelectedItemPosition());
            state.putString("draftCustom",custom.getText().toString());
        }
        super.onSaveInstanceState(state);
    }
    private void refreshActive(){
        if(save==null)return;
        boolean editing=!active()&&!locked();
        for(int i=0;i<modes.getChildCount();i++)modes.getChildAt(i).setEnabled(editing);
        duration.setEnabled(editing);custom.setEnabled(editing);save.setEnabled(editing);
        status.setText(editing?t("सेव करने के बाद अगली बार टाइल दबाएँ।","Save, then tap the tile to start."):
            t("सेशन चालू है। बदलने से पहले सेशन रोकें।","Session active. Stop it before changing settings."));
    }
    private void save(){
        if(draft==null||!draft.canSave(true,locked(),active())){refreshActive();return;}
        int index=duration.getSelectedItemPosition();
        if(index==QuickPreferenceModel.PRESETS.length){
            if(!draft.selectCustom(custom.getText().toString())){custom.setError(t("1–120 चुनें","Choose 1–120"));return;}
        }else draft.selectPreset(index);
        if(!draft.canSave(true,locked(),active())){refreshActive();return;}
        Main.prefs(this).edit().putInt("modeChoice",draft.mode).putInt("durationMinutes",draft.minutes).apply();
        try{TileService.requestListeningState(this,new ComponentName(this,Quick.class));}catch(RuntimeException ignored){}
        finish();
    }
    private TextView label(String text,int size,boolean bold){
        TextView v=new TextView(this);v.setText(text);v.setTextSize(size);v.setTextColor(bold?Main.TEXT:Main.MUTED);
        if(bold)v.setTypeface(Typeface.DEFAULT,Typeface.BOLD);return v;
    }
    private void add(LinearLayout parent,View child,int margin){
        LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT,LinearLayout.LayoutParams.WRAP_CONTENT);lp.topMargin=dp(margin);parent.addView(child,lp);
    }
}
