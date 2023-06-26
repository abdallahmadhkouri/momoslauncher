package com.momosLab.keyScan;

import android.accessibilityservice.AccessibilityService;
import android.util.Log;
import android.content.Intent;
import android.view.KeyEvent;
import android.view.accessibility.AccessibilityEvent;
import android.view.accessibility.AccessibilityNodeInfo;

import java.io.*;
import java.util.Date;
import java.util.Map;

import com.google.firebase.crashlytics.FirebaseCrashlytics;



public class KeyAccessibilityService extends AccessibilityService {

    private final static String LOG_TAG = "KEYLOG: ";
    public static boolean homeBinding = true;
    private static FirebaseCrashlytics crashlytics = FirebaseCrashlytics.getInstance();

    @Override
    public void onCreate() {
      super.onCreate();
//      Log.i(LOG_TAG, "Service created!");
      crashlytics.setCustomKey("homeBinding java", true);
      crashlytics.log("KeyAccessibilityService onCreate");
    }

    @Override
    public void onServiceConnected() {
//        Log.i(LOG_TAG, "Starting service");
        crashlytics.log("KeyAccessibilityService onServiceConnected");
        homeBinding = true;
        crashlytics.setCustomKey("homeBinding java", true);
    }

    public static void setCode(int code) {
         crashlytics.log("KeyAccessibilityService setCode: " + code);
         if(code == 26) {
            homeBinding = false;
            crashlytics.setCustomKey("homeBinding java", false);
//            Log.i(LOG_TAG, "Home binding disabled");
         } else if(code == 25) {
            homeBinding = true;
            crashlytics.setCustomKey("homeBinding java", true);
//            Log.i(LOG_TAG, "Home binding enabled");
         }
    }

    @Override
    protected boolean onKeyEvent(KeyEvent event) {
        crashlytics.log("KeyAccessibilityService onKeyEvent: " + event.getKeyCode());
//        Log.i("onKeyEvent ---------------- :", String.valueOf(event.getKeyCode()));

        if(event.getKeyCode() == 3) {
            if(homeBinding == true) {
                Intent intent = new Intent(this, com.momosLab.momosLauncher.Launcher.class);
                intent.setAction(Intent.ACTION_VIEW);
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                intent.addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT);
                startActivity(intent);
                return true;
            } else {
                return super.onKeyEvent(event);
            }
        }
        return super.onKeyEvent(event);
    }

//create anothe onKeyEvent function which is more optimized and performant
//    @Override
//    public void onKeyEvent(KeyEvent event) {
//        Log.i("onKeyEvent ---------------- :", String.valueOf(event.getKeyCode()));
//        if(event.getKeyCode() == 3) {
//            if(homeBinding == true) {
//                Intent intent = new Intent(this, com.momosLab.momosLauncher.Launcher.class);
//                intent.setAction(Intent.ACTION_VIEW);
//                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
//                intent.addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT);
//                startActivity(intent);
//            }
//        }
//    }



    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) { }

    @Override
    public void onInterrupt() {  }
}
