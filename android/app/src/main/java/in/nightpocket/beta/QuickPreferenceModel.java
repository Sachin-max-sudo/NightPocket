package in.nightpocket.beta;
/** Draft settings; only explicit Save can persist. No session start/stop side effects. */
final class QuickPreferenceModel {
    static final int[] PRESETS={0,1,5,10,15,30,45,60,90,120};
    final int originalMode,originalMinutes;
    int mode,minutes;
    QuickPreferenceModel(int storedMode,int storedMinutes){
        originalMode=mode=ModePolicy.normalize(storedMode);
        originalMinutes=minutes=SessionTiming.valid(storedMinutes);
    }
    void selectMode(int index){mode=ModePolicy.fromIndex(index);}
    void selectPreset(int index){if(index>=0&&index<PRESETS.length)minutes=PRESETS[index];}
    static int presetIndex(int minutes){for(int i=0;i<PRESETS.length;i++)if(PRESETS[i]==minutes)return i;return PRESETS.length;}
    boolean selectCustom(String value){
        try {int n=Integer.parseInt(value.trim());if(n<1||n>SessionTiming.MAX_MINUTES)return false;minutes=n;return true;}
        catch(RuntimeException invalid){return false;}
    }
    boolean canSave(boolean explicitSave,boolean locked,boolean active){return explicitSave&&!locked&&!active;}
}
