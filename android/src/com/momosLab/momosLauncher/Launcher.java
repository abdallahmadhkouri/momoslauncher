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

    // ── channels (live tiles) ────────────────────────────────────────────────────────
    // One press must land on the stream, not on a chooser. Measured on the Mi Box
    // (2026-11-22): a plain https YouTube URL opens "Open with" (SmartTube / Downloader),
    // while the same URL with setPackage() goes straight to playback. The package is
    // never hard-coded — whatever claims the URL on this device wins.
    public boolean openYouTubeUrl(String url)
    {
        try {
            // resolveActivity() is the wrong tool: with no default handler it answers the
            // RESOLVER itself (package "android"), and pinning the intent to that opens
            // nothing — measured on the box as "I press the tile and nothing happens".
            // Ask for every handler, skip the system pseudo-activities and the downloader
            // that also claims https links, and prefer a YouTube front-end.
            final String[] preferred = {
                "org.smarttube.stable",
                "org.smarttube.beta",
                "com.teamsmart.videomanager.tv"
            };
            Intent probe = new Intent(Intent.ACTION_VIEW, Uri.parse(url));
            java.util.List<ResolveInfo> candidates =
                getPackageManager().queryIntentActivities(probe, PackageManager.MATCH_ALL);

            String chosen = null;
            for (int i = 0; i < preferred.length && chosen == null; ++i) {
                for (ResolveInfo ri : candidates) {
                    if (ri.activityInfo != null && preferred[i].equals(ri.activityInfo.packageName))
                        chosen = ri.activityInfo.packageName;
                }
            }
            for (ResolveInfo ri : candidates) {
                if (chosen != null)
                    break;
                String p = ri.activityInfo == null ? "" : ri.activityInfo.packageName;
                if (p.isEmpty() || p.equals("android") || p.contains("frameworkpackagestubs")
                    || p.equals("com.esaba.downloader") || p.equals("com.android.chrome"))
                    continue;
                chosen = p;
            }
            if (chosen == null)
                return false;

            Intent open = new Intent(Intent.ACTION_VIEW, Uri.parse(url));
            open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            open.setPackage(chosen);
            startActivity(open);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    // Does this device have a given app? Used for the "SmartTube is required" warning.
    public boolean isPackageInstalled(String pkg)
    {
        try {
            getPackageManager().getPackageInfo(pkg, 0);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    // launch system settings
    public void launchSettings()
    {
        startActivityForResult(new Intent(android.provider.Settings.ACTION_SETTINGS), 0);
    }

    // ── the city field's real text editor ────────────────────────────────────────────
    // Qt gives the IME an EditorInfo with inputType NULL, so Gboard starts its input view
    // and draws no keys (measured on the Mi Box, logcat: inputTypeString=NULL). A native
    // EditText reports a proper type, so the IME appears; its text is forwarded to QML on
    // every keystroke and the QML field is what the user sees.
    private android.widget.EditText cityInput;
    // The IME is up and owns the D-pad: BACK means "put the keyboard away", not "leave the
    // screen". Measured on the box — with the keyboard open the remote drives Gboard, so
    // DOWN/OK never reach the app and a single BACK that closed the whole pane read as a
    // trap. Two-step BACK is what every TV keyboard does.
    private boolean nativeInputShown = false;
    private native void onCityTextChanged(String text);
    private native void onCityInputDone();
    // BACK is its own signal, not "done": while the IME owns the D-pad the QML never sees
    // the key, and a picker that cannot be dismissed by BACK is a trap (measured on the box).
    private native void onCityInputBack();
    // The QML picker is on screen but Android focus is nowhere useful once the editor is gone,
    // so D-pad events never reach the QML scene (measured on the emulator: DOWN and OK did
    // nothing after BACK). While the picker is open and the keyboard is away, the Activity
    // forwards those keys itself.
    private native void onPickerKey(int keyCode);
    private boolean pickerKeyCapture = false;

    public void setPickerKeyCapture(boolean on)
    {
        pickerKeyCapture = on;
        android.util.Log.d("MomosPicker", "capture=" + on + " nativeInputShown=" + nativeInputShown);
    }

    @Override
    public boolean dispatchKeyEvent(android.view.KeyEvent e)
    {
        android.util.Log.d("MomosPicker", "key " + e.getKeyCode() + " capture=" + pickerKeyCapture
                          + " ime=" + nativeInputShown);
        if (pickerKeyCapture && !nativeInputShown
            && e.getAction() == android.view.KeyEvent.ACTION_DOWN) {
            int code = e.getKeyCode();
            if (code == android.view.KeyEvent.KEYCODE_DPAD_DOWN
                || code == android.view.KeyEvent.KEYCODE_DPAD_UP
                || code == android.view.KeyEvent.KEYCODE_DPAD_LEFT
                || code == android.view.KeyEvent.KEYCODE_DPAD_RIGHT
                || code == android.view.KeyEvent.KEYCODE_DPAD_CENTER
                || code == android.view.KeyEvent.KEYCODE_ENTER
                || code == android.view.KeyEvent.KEYCODE_MENU
                || code == android.view.KeyEvent.KEYCODE_BACK) {
                onPickerKey(code);
                return true;
            }
        }
        return super.dispatchKeyEvent(e);
    }

    public void openCityInput(final String initial, final float xf, final float yf,
                              final float wf, final float hf)
    {
        runOnUiThread(new Runnable() {
            public void run() {
                final android.view.ViewGroup root =
                    (android.view.ViewGroup) getWindow().getDecorView();
                if (cityInput == null) {
                    cityInput = new android.widget.EditText(Launcher.this);
                    cityInput.setSingleLine(true);
                    cityInput.setTextSize(1f);
                    cityInput.setAlpha(0f);           // invisible: QML draws the text
                    cityInput.setBackgroundColor(android.graphics.Color.TRANSPARENT);
                    cityInput.addTextChangedListener(new android.text.TextWatcher() {
                        public void beforeTextChanged(CharSequence s, int a, int b, int c) {}
                        public void afterTextChanged(android.text.Editable s) {}
                        public void onTextChanged(CharSequence s, int a, int b, int c) {
                            onCityTextChanged(s.toString());
                        }
                    });
                    // Gboard's own check key ends input through the editor action, not a key
                    // event: the IME owns the D-pad, so nothing reaches the view's listener.
                    cityInput.setOnEditorActionListener(new android.widget.TextView.OnEditorActionListener() {
                        public boolean onEditorAction(android.widget.TextView v, int actionId, android.view.KeyEvent e) {
                            onCityInputDone();
                            return true;
                        }
                    });
                    cityInput.setImeOptions(android.view.inputmethod.EditorInfo.IME_ACTION_DONE);
                    cityInput.setOnKeyListener(new android.view.View.OnKeyListener() {
                        public boolean onKey(android.view.View v, int code, android.view.KeyEvent e) {
                            if (e.getAction() != android.view.KeyEvent.ACTION_DOWN)
                                return false;
                            if (code == android.view.KeyEvent.KEYCODE_BACK) {
                                if (nativeInputShown) {
                                    // Hide the keyboard AND give the D-pad back. The editor is
                                    // invisible but it holds Android focus while VISIBLE, and its
                                    // key listener swallows DOWN/OK — so after BACK the recents
                                    // row could not be reached at all (measured on the box: the
                                    // field kept the outline and every press reopened the IME).
                                    closeCityInput();
                                    onCityInputDone();
                                } else {
                                    onCityInputBack();
                                }
                                return true;
                            }
                            if (code == android.view.KeyEvent.KEYCODE_DPAD_DOWN
                                || code == android.view.KeyEvent.KEYCODE_ENTER
                                || code == android.view.KeyEvent.KEYCODE_DPAD_CENTER) {
                                onCityInputDone();
                                return true;
                            }
                            return false;
                        }
                    });
                    root.addView(cityInput, new android.widget.FrameLayout.LayoutParams(1, 1));
                }
                cityInput.post(new Runnable() {
                    public void run() {
                        int W = root.getWidth(), H = root.getHeight();
                        android.widget.FrameLayout.LayoutParams lp =
                            (android.widget.FrameLayout.LayoutParams) cityInput.getLayoutParams();
                        lp.width = 1; lp.height = 1;
                        lp.leftMargin = (int) (W * xf);
                        lp.topMargin = (int) (H * yf);
                        cityInput.setLayoutParams(lp);
                        // The initial text is the QML field's text. It used to be cleared
                        // here, and the watcher immediately reported "" back to QML — which
                        // wiped the field a moment after it was filled (measured: a recent
                        // search appeared, then vanished, and no search ran).
                        cityInput.setText(initial == null ? "" : initial);
                        if (cityInput.getText() != null)
                            cityInput.setSelection(cityInput.getText().length());
                        cityInput.setVisibility(android.view.View.VISIBLE);
                        cityInput.requestFocus();
                        android.view.inputmethod.InputMethodManager imm =
                            (android.view.inputmethod.InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
                        imm.showSoftInput(cityInput, android.view.inputmethod.InputMethodManager.SHOW_IMPLICIT);
                        nativeInputShown = true;
                    }
                });
            }
        });
    }

    public void closeCityInput()
    {
        runOnUiThread(new Runnable() {
            public void run() {
                if (cityInput == null)
                    return;
                android.view.inputmethod.InputMethodManager imm =
                    (android.view.inputmethod.InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
                imm.hideSoftInputFromWindow(cityInput.getWindowToken(), 0);
                cityInput.setVisibility(android.view.View.GONE);
                cityInput.clearFocus();
                nativeInputShown = false;
                // Hand the keyboard back to the Qt window. With the editor GONE nothing holds
                // Android focus, and the D-pad events then go nowhere: measured on the emulator,
                // DOWN and OK did nothing at all once the IME was put away.
                android.view.View decor = getWindow().getDecorView();
                decor.setFocusableInTouchMode(true);
                decor.requestFocus();
            }
        });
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
                imm.showSoftInput(getWindow().getDecorView(),
                                  android.view.inputmethod.InputMethodManager.SHOW_FORCED);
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
