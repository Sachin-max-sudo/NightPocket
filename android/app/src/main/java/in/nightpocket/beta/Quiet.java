package in.nightpocket.beta;

import android.app.*;
import android.content.*;
import android.net.Uri;
import android.os.Build;
import android.service.notification.*;
import android.widget.Toast;

/** All calls on main thread. Use one app-owned DND rule, never alter global DND. */
final class Quiet {
    private static final String ID="quietId", ENABLED="silenceOptInV5", DIRTY="quietCleanup";
    private static final String NAME="KeepMoon"; // Older owned rules may retain the former display name.
    private static final Uri URI=Uri.parse("condition://in.nightpocket.beta/black");
    private static final QuietSession life=new QuietSession();
    private static NotificationManager manager(Context c){return c.getSystemService(NotificationManager.class);}
    static boolean access(Context c){
        try{return manager(c).isNotificationPolicyAccessGranted();}catch(RuntimeException denied){return false;}
    }
    static boolean selected(Context c){return false;}
    static boolean pending(Context c){return Main.prefs(c).getBoolean(DIRTY,false);}
    private static String id(Context c){return Main.prefs(c).getString(ID,null);}
    private static boolean owned(Context c,AutomaticZenRule r){
        return r!=null&&URI.equals(r.getConditionId())&&new ComponentName(c,Main.class).equals(r.getConfigurationActivity());
    }
    private static AutomaticZenRule create(Context c){
        ZenPolicy.Builder policy=new ZenPolicy.Builder().disallowAllSounds()
            .allowConversations(ZenPolicy.CONVERSATION_SENDERS_NONE).allowCalls(ZenPolicy.PEOPLE_TYPE_ANYONE)
            .allowRepeatCallers(true).allowAlarms(true).allowMedia(true)
            .showPeeking(false).showStatusBarIcons(false).showInAmbientDisplay(false)
            .showLights(false).showFullScreenIntent(false).showInNotificationList(true).showBadges(true);
        if(Build.VERSION.SDK_INT>=35)policy.allowPriorityChannels(true);
        ComponentName config=new ComponentName(c,Main.class);
        if(Build.VERSION.SDK_INT>=35)return new AutomaticZenRule.Builder(NAME,URI)
            .setConfigurationActivity(config).setZenPolicy(policy.build()).setEnabled(true)
            .setType(AutomaticZenRule.TYPE_IMMERSIVE).setManualInvocationAllowed(false)
            .setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
            .setTriggerDescription(Main.hindi(c)?"काली स्क्रीन के दौरान":"While the black screen is active").build();
        return new AutomaticZenRule(NAME,null,config,URI,policy.build(),NotificationManager.INTERRUPTION_FILTER_PRIORITY,true);
    }
    static boolean enable(Context c){
        if(!access(c))return false;
        try{
            NotificationManager nm=manager(c);
            String key=id(c);
            AutomaticZenRule rule=key==null?null:nm.getAutomaticZenRule(key);
            if(rule==null){
                key=nm.addAutomaticZenRule(create(c));
                if(key==null)return false;
                Main.prefs(c).edit().putString(ID,key).apply();
                rule=nm.getAutomaticZenRule(key);
            }
            if(!owned(c,rule)||!rule.isEnabled())return false;
            Main.prefs(c).edit().putBoolean(ENABLED,true).apply();
            return true;
        }catch(RuntimeException denied){return false;}
    }
    static void disable(Context c){
        Main.prefs(c).edit().putBoolean(ENABLED,false).apply();
        recover(c);
    }
    private static void signal(Context c,String key,boolean on){
        int state=on?Condition.STATE_TRUE:Condition.STATE_FALSE;
        Condition condition=Build.VERSION.SDK_INT>=35?
            new Condition(URI,NAME,state,Condition.SOURCE_CONTEXT):new Condition(URI,NAME,state);
        manager(c).setAutomaticZenRuleState(key,condition);
    }
    static void recover(Context c){
        if(life.active()||!pending(c)||!access(c))return;
        try{
            String key=id(c);
            if(key==null)return;
            AutomaticZenRule r=manager(c).getAutomaticZenRule(key);
            if(r!=null){
                if(!owned(c,r))return;
                signal(c,key,false);
            }
            Main.prefs(c).edit().remove(DIRTY).apply();
        }catch(RuntimeException ignored){/* retry on next foreground launch */}
    }
    static void start(Context c,int source){
        // This compatibility beta never activates DND, including via quick-tile launch.
        disable(c);
        if(!life.enter(source,selected(c)))return;
        boolean ok=false;
        try{
            String key=id(c);
            if(access(c)&&key!=null){
                AutomaticZenRule r=manager(c).getAutomaticZenRule(key);
                if(owned(c,r)&&r.isEnabled() && Main.prefs(c).edit().putBoolean(DIRTY,true).commit()){
                    signal(c,key,true);
                    ok=true;
                }
            }
        }catch(RuntimeException ignored){}
        if(!ok){
            Main.prefs(c).edit().putBoolean(ENABLED,false).apply();
            Toast.makeText(c,Main.hindi(c)?"साइलेंट मोड चालू नहीं हुआ। KeepMoon में DND जाँचें।":"Silent mode unavailable. Check DND in KeepMoon.",Toast.LENGTH_SHORT).show();
        }
    }
    static void end(Context c,int source){
        if(!life.leave(source))return;
        int confirmed=0;
        if(Build.VERSION.SDK_INT>=35 && pending(c) && access(c)){
            try{
                int state=manager(c).getAutomaticZenRuleState(id(c));
                confirmed=state==Condition.STATE_TRUE?1:-1;
            }catch(RuntimeException ignored){}
        }
        recover(c);
        Main.prefs(c).edit().putInt("lastQuiet",confirmed).apply();
    }
}
