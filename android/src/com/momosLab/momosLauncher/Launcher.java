package com.momosLab.momosLauncher;

import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.content.Intent;
import android.content.IntentFilter;
import android.graphics.drawable.Drawable;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.drawable.BitmapDrawable;
import android.text.format.DateFormat;
//import android.util.Log;

import android.content.pm.PackageInfo;
import android.provider.Settings;
import android.os.Bundle;
import android.os.Build;
import android.net.Uri;
import java.io.ByteArrayOutputStream;
import java.util.List;
import java.util.HashMap;
import java.util.Map;
import android.widget.Toast;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.content.IntentFilter;

import android.content.ActivityNotFoundException;

// import com.google.firebase.crashlytics.FirebaseCrashlytics;
// import com.google.firebase.analytics.FirebaseAnalytics;
// import com.google.firebase.perf.FirebasePerformance;
// import com.google.firebase.perf.metrics.Trace;

// import com.google.firebase.FirebaseApp;


public class Launcher extends org.qtproject.qt.android.bindings.QtActivity
{
    private PackageManager manager;
    private PackagesChangedReceiver packagesChangedReceiver;

    // private FirebaseAnalytics mFirebaseAnalytics;

    // FirebaseCrashlytics crashlytics = FirebaseCrashlytics.getInstance();
    // FirebasePerformance performance = FirebasePerformance.getInstance();

    // Trace fullStartupTrace;

    public void onCreate(Bundle bundle)
    {
//            FirebaseApp.initializeApp(this);
//            Log.w("Launcher", "--------onCreate trace ");
            // fullStartupTrace = performance.newTrace("full_Startup");
            // fullStartupTrace.start();
            // crashlytics.log("Launcher onCreate");

            super.onCreate(bundle);
            // Register the BroadcastReceiver
            packagesChangedReceiver = new PackagesChangedReceiver();
            IntentFilter intentFilter = new IntentFilter();
            intentFilter.addAction(Intent.ACTION_PACKAGE_REMOVED);
            intentFilter.addDataScheme("package");
            registerReceiver(packagesChangedReceiver, intentFilter);

//            if (Build.VERSION.SDK_INT > 28) {
            //            if (!Settings.canDrawOverlays(this)) {
            //                Intent intent = new Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:" + getPackageName()));
            //                startActivityForResult(intent, 0);
            //            }
            //        }
            //        super.onCreate(bundle);
    }

    @Override
    public void onResume() {
        super.onResume();
//        Log.d("Launcher", "onResume ");
        // crashlytics.log("Launcher onResume");
    }


    public static boolean isAccessibilityServiceEnabled(Context context, String accessibilityService) {
        String enabledServices = Settings.Secure.getString(
            context.getContentResolver(),
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES);
        return enabledServices != null && enabledServices.contains(accessibilityService);
    }

    public boolean isAccessEnabled()
    {
        boolean isEnabled = isAccessibilityServiceEnabled(getApplicationContext(),
                "com.momoslab.momosLauncher/com.momosLab.keyScan.KeyAccessibilityService");
        // crashlytics.setCustomKey("isAccessEnabled", isEnabled);
        return isEnabled;
    }

    // get applications as Map<packageName, applicationName>
    public Map<String, String> applicationList()
    {
        // crashlytics.log("Launcher applicationList");
        Map<String, String> applications = new HashMap<String, String>();
        manager = getPackageManager();

        Intent i = new Intent("android.intent.action.MAIN", null);
        i.addCategory("android.intent.category.LAUNCHER");

        List<ResolveInfo> availableActivities = manager.queryIntentActivities(i, PackageManager.MATCH_ALL);
        for(ResolveInfo ri:availableActivities)
        {
           String applicationName = ri.loadLabel(manager).toString();
           String packageName = ri.activityInfo.packageName;

           applications.put(packageName, applicationName);
        }
        return applications;
    }

    // get application icon as byte array
    public byte[] getApplicationIcon(String packageName)
    {
        // crashlytics.log("Launcher getApplicationIcon : " + packageName);
        Drawable icon;
        try
        {
            icon = manager.getApplicationBanner(packageName);
        }
        catch(Exception e)
        {
            // load generic application icon if we were unable to load requested
//            Log.w("Launcher", "exception getApplicationIcon for " + packageName, e);
            icon = getDefaultApplicationIcon();
            // crashlytics.recordException(e);
        }

        if (icon == null)
        {
            try
            {
                icon = manager.getApplicationIcon(packageName);
            }
            catch(Exception e)
            {
                // load generic application icon if we were unable to load requested
//                Log.w("Launcher", "exception getApplicationIcon for " + packageName, e);
//                crashlytics.recordException(e);
                icon = getDefaultApplicationIcon();
            }
        }

        // convert to byte array
        Bitmap bitmap = Bitmap.createBitmap(icon.getIntrinsicWidth(), icon.getIntrinsicHeight(), Bitmap.Config.ARGB_8888);
        final Canvas canvas = new Canvas(bitmap);
        icon.setBounds(0, 0, canvas.getWidth(), canvas.getHeight());
        icon.draw(canvas);        ByteArrayOutputStream stream = new ByteArrayOutputStream();
        bitmap.compress(Bitmap.CompressFormat.PNG, 100 /* ignored for PNG */, stream);
        byte[] iconData = stream.toByteArray();

        return iconData;
    }

    // get generic application icon
    public Drawable getDefaultApplicationIcon()
    {
        return getResources().getDrawable(android.R.mipmap.sym_def_app_icon);
    }

    // launch application
    public void launchApplication(String packageName)
    {
        // crashlytics.log("Launcher getApplicationIcon : " + packageName);
        Intent intent = manager.getLaunchIntentForPackage(packageName);
        startActivity(intent);
    }

    // launch system settings
    public void launchSettings()
    {
        startActivityForResult(new Intent(android.provider.Settings.ACTION_SETTINGS), 0);
    }

    // The system keyboard does not come up by itself on a TV: there is no tap to raise
    // it and the remote cannot summon it, so a focused text field sat there with no way
    // to type. The city field calls these when it takes focus.
    public void showKeyboard()
    {
        runOnUiThread(new Runnable() {
            public void run() {
                // RESIZE: on this box the IME only draws in this mode. PAN and NOTHING keep
                // the app but never draw Gboard.
                getWindow().setSoftInputMode(
                    android.view.WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
                    | android.view.WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE);
                android.view.inputmethod.InputMethodManager imm =
                    (android.view.inputmethod.InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
                android.view.View view = getWindow().getDecorView();
                // showSoftInput alone is ignored on the box; the IME only comes up when it is
                // toggled in. Measured: this is the call that displays it.
                imm.showSoftInput(view, android.view.inputmethod.InputMethodManager.SHOW_FORCED);
                imm.toggleSoftInput(android.view.inputmethod.InputMethodManager.SHOW_FORCED, 0);
            }
        });
    }

    public void hideKeyboard()
    {
        runOnUiThread(new Runnable() {
            public void run() {
                android.view.inputmethod.InputMethodManager imm =
                    (android.view.inputmethod.InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
                imm.hideSoftInputFromWindow(getWindow().getDecorView().getWindowToken(), 0);
            }
        });
    }

    // launch system settings
    public void launchAccessibilitySettings()
    {
        Intent intent = new Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS);
        startActivityForResult(intent, 0);
    }

    // setCustomKey
    public void crashlyticsSetCustomKey(String property, String value)
    {
//        Log.w("Launcher", "crashlyticsSetCustomKey " + property + ", " + value);
        // crashlytics.setCustomKey(property, value);
    }

    // log
    public void crashlyticsLog(String message)
    {
//        Log.w("Launcher", "crashlyticsLog " + message);
        // crashlytics.log(message);
    }

    // stop the startup trace from qml
    public void stopFullStartuptrace()
    {
//        Log.w("Launcher", "--------stopping trace ");
        // fullStartupTrace.stop();
    }
}
