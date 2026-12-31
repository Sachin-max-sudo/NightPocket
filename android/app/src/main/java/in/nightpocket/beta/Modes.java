package in.nightpocket.beta;
import android.content.Context;
final class Modes {
    static final int FULL=ModePolicy.FULL, CLASSIC=ModePolicy.CLASSIC;
    // Legacy internal component checks; no new session will use these values.
    static final int PLUS=1, GUARD=3;
    static int get(Context c){
        int m=Main.prefs(c).getInt("modeChoice",FULL);
        int effective=ModePolicy.normalize(m);
        if(m!=effective)Main.prefs(c).edit().putInt("modeChoice",effective).apply();
        return effective;
    }
}
