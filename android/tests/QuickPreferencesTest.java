package in.nightpocket.beta;
final class QuickPreferencesTest {
    static int checks=0;
    static void expect(boolean c){checks++;if(!c)throw new AssertionError("case "+checks);}
    public static void main(String[] args){
        QuickPreferenceModel m=new QuickPreferenceModel(1,0);
        expect(m.originalMode==0&&m.originalMinutes==0);
        expect(m.mode==0&&m.minutes==0);
        m.selectMode(1);m.selectPreset(5);
        expect(m.mode==2&&m.minutes==30);
        expect(m.originalMode==0&&m.originalMinutes==0);
        expect(!m.canSave(false,false,false));expect(!m.canSave(true,true,false));
        expect(!m.canSave(true,false,true));expect(m.canSave(true,false,false));
        expect(m.selectCustom("37")&&m.minutes==37);
        expect(!m.selectCustom("121")&&m.minutes==37);expect(!m.selectCustom("0"));
        expect(!m.selectCustom("abc"));expect(m.selectCustom("120"));
        expect(QuickPreferenceModel.presetIndex(120)==9);expect(QuickPreferenceModel.presetIndex(37)==10);
        expect(QuickPreferenceModel.presetIndex(0)==0);
        m.selectPreset(0);expect(m.minutes==0);
        System.out.println("Quick preferences: "+checks+" cases passed");
    }
}
