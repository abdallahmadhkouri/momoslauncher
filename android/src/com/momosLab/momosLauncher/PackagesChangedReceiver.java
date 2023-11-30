package com.momosLab.momosLauncher;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
//import android.util.Log;

public class PackagesChangedReceiver extends BroadcastReceiver
{
    @Override
    public void onReceive(final Context context, Intent intent) {
        String action = intent.getAction();
        if (Intent.ACTION_PACKAGE_REMOVED.equals(action)) {
                    String packageName = intent.getData().getSchemeSpecificPart();
//                    Log.d("---packageName: ",packageName);
                    onPackagesChanged(packageName);
                }
    }

    // notify our Qt app using JNI that packages have changed
    private static native void onPackagesChanged(String packageName);
}
