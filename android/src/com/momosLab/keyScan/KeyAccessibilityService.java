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


public class KeyAccessibilityService extends AccessibilityService {

    private final static String LOG_TAG = "KEYLOG: ";

    @Override
   public void onCreate() {
      super.onCreate();
      Log.i("Service", "Service created!");
   }

    @Override
    public void onServiceConnected() {
        Log.i(LOG_TAG, "Starting service Keylogger");
    }

    @Override
    protected boolean onKeyEvent(KeyEvent event) {
        Log.i("KEY_DOWN", "" + event.getKeyCode());
        if(event.getKeyCode() == 3) {
            Intent intent = new Intent(this, com.momosLab.momosLauncher.Launcher.class);
            intent.setAction(Intent.ACTION_VIEW);
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            intent.addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT);
            startActivity(intent);
            return true;
        }
        return super.onKeyEvent(event);
    }

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
        System.out.println("[KEY] " + event.getPackageName() + " - " + event.getAction());
    }

    @Override
    public void onInterrupt() {

    }
}
