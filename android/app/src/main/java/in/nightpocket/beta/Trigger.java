package in.nightpocket.beta;
import android.app.Activity;
import android.os.Bundle;
/** Legacy explicit component retained for the existing QS tile route; no separate mode. */
public class Trigger extends Activity {
    private boolean started;
    static void endSession(){/* no companion fullscreen activity in either supported mode */}
    @Override protected void onCreate(Bundle state){
        super.onCreate(state);
        if(state!=null)finish();
    }
    @Override protected void onResume(){
        super.onResume();
        if(!isFinishing()&&!started){started=true;Shade.begin(this);}
        finish();
    }
}
