package com.momosLab.keyScan;

import android.accessibilityservice.AccessibilityService;
import android.util.Log;
import android.content.Intent;
import android.view.KeyEvent;
import android.view.accessibility.AccessibilityEvent;
//import com.google.firebase.crashlytics.FirebaseCrashlytics;


public class KeyAccessibilityService extends AccessibilityService {

    private final static String LOG_TAG = "KEYLOG: ";
    public static boolean homeBinding = true;
    // private static FirebaseCrashlytics crashlytics = FirebaseCrashlytics.getInstance();

    private static final int KEY_HOME = 3;
    private static Intent LAUNCHER_INTENT;

    @Override
    public void onCreate() {
      super.onCreate();
        // Log.i(LOG_TAG, "Service created!");
        // crashlytics.setCustomKey("homeBinding java", true);
        LAUNCHER_INTENT = new Intent(this, com.momosLab.momosLauncher.Launcher.class)
        .setAction(Intent.ACTION_VIEW)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        .addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT);
        // crashlytics.log("KeyAccessibilityService onCreate");
    }

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
        // Log.i("____________Event :", String.valueOf(event.getClassName()));
        if (event.getEventType() == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            // Log.i("____________Event TYPE_WINDOW_STATE_CHANGED:", String.valueOf(event.getClassName()));
            if (
            event.getClassName().equals("com.google.android.tvlauncher.BootHelperEmptyActivity") || // (appears after sleep)
            event.getClassName().equals("com.google.android.tvlauncher.MainActivity") ||  // (default launcher)
            event.getClassName().equals("com.google.android.apps.tv.launcherx.coreservices.bootmode.DispatchActivity") || //GoogleTV-API33/34 (appears after sleep)
            event.getClassName().equals("com.google.android.apps.tv.launcherx.home.HomeActivity")) //GoogleTV-API33/34 (default launcher)
            {
                // The home screen is showing
                 startActivity(LAUNCHER_INTENT);
            }
        }
    }

    @Override
    public void onServiceConnected() {
        // Log.i(LOG_TAG, "Starting service");
        // crashlytics.log("KeyAccessibilityService onServiceConnected");
        homeBinding = true;
        // crashlytics.setCustomKey("homeBinding java", true);
    }

    public static void setCode(int code) {
        // // crashlytics.log("KeyAccessibilityService setCode: " + code);
        //  if(code == 26) {
        //     homeBinding = false;
        // // crashlytics.setCustomKey("homeBinding java", false);
        // // Log.i(LOG_TAG, "Home binding disabled");
        //  } else if(code == 25) {
        //     homeBinding = true;
        // // crashlytics.setCustomKey("homeBinding java", true);
        // // Log.i(LOG_TAG, "Home binding enabled");
        //  }
    }

    @Override
    protected boolean onKeyEvent(KeyEvent event) {
        // int keyCode = event.getKeyCode();
        // crashlytics.log("KeyAccessibilityService onKeyEvent: " + event.getKeyCode());
        // Log.i("onKeyEvent ---------------- :", String.valueOf(event.getKeyCode()));

        // Ignore key repeat events
        // if (event.getRepeatCount() > 0) {
        //     return false;
        // }

        // if (event.getKeyCode() == 3) {
        //     if(homeBinding) {
        //         startActivity(LAUNCHER_INTENT);
        //         return true;
        //     } else {
        //         return false;
        //         // return super.onKeyEvent(event);
        //     }
        // }
        // return super.onKeyEvent(event);
        return false;
    }

    @Override
    public void onInterrupt() {  }
}
