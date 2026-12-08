package dev.codeart.hello;

import android.app.Activity;
import android.os.Bundle;
import android.util.Log;

public class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Log.i("CodeArtHello", "hello from CodeArt");
        Log.w("CodeArtHello", "a warning from CodeArt");
    }
}
