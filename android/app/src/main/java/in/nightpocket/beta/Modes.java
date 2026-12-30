package in.nightpocket.beta;
import android.content.Context;
final class Modes {
    static final int FULL=0, PLUS=1, CLASSIC=2, GUARD=3;
    static int get(Context c){
        int m=Main.prefs(c).getInt("modeChoice",FULL);
        return m==PLUS||m==CLASSIC||m==GUARD ? m : FULL;
    }
}
