package in.nightpocket.beta;
import android.app.Activity;
import android.hardware.biometrics.*;
import android.os.*;
public class Confirm extends Activity {
    private final CancellationSignal signal=new CancellationSignal();
    protected void onCreate(Bundle b){
        super.onCreate(b);
        if(!Shade.active){finish();return;}
        try{
            new BiometricPrompt.Builder(this).setTitle(Main.hindi(this)?"काली स्क्रीन हटाएँ":"Exit NightPocket")
            .setAllowedAuthenticators(BiometricManager.Authenticators.DEVICE_CREDENTIAL).build()
            .authenticate(signal,getMainExecutor(),new BiometricPrompt.AuthenticationCallback(){
                public void onAuthenticationSucceeded(BiometricPrompt.AuthenticationResult r){
                    if(!signal.isCanceled())stopService(new android.content.Intent(Confirm.this,Shade.class));finish();
                }
                public void onAuthenticationError(int code,CharSequence s){finish();}
            });
        }catch(RuntimeException e){finish();}
    }
    protected void onDestroy(){signal.cancel();super.onDestroy();}
}
