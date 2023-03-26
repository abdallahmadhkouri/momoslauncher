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
import android.util.Log;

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
import android.util.Log;
import android.content.IntentFilter;

import android.content.ActivityNotFoundException;



public class Launcher extends org.qtproject.qt.android.bindings.QtActivity
{
    private PackageManager manager;
    private PackagesChangedReceiver packagesChangedReceiver;

    public void onCreate(Bundle bundle)
    {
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
        return isEnabled;
    }

    // get applications as Map<packageName, applicationName>
    public Map<String, String> applicationList()
    {
        System.out.printf("applicationList", "1");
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
        Drawable icon;

        try
        {
            //icon = manager.getApplicationIcon(packageName);
            icon = manager.getApplicationBanner(packageName);
        }
        catch(Exception e)
        {
            Log.d("Launcher", "saif2 ");
            // load generic application icon if we were unable to load requested
            Log.w("Launcher", "exception getApplicationIcon for " + packageName, e);
            icon = getDefaultApplicationIcon();
        }

        if (icon == null)
        {
//        Log.d("Launcher", "saif1 ");
        try
        {
        icon = manager.getApplicationIcon(packageName);
        }
    catch(Exception e)
    {
        Log.d("Launcher", "saif2 ");
        // load generic application icon if we were unable to load requested
        Log.w("Launcher", "exception getApplicationIcon for " + packageName, e);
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
//        System.out.printf("Hello %s!%n", "JVVVV");
        Intent intent = manager.getLaunchIntentForPackage(packageName);
        startActivity(intent);
    }

    // launch system settings
    public void launchSettings()
    {
        startActivityForResult(new Intent(android.provider.Settings.ACTION_SETTINGS), 0);
    }

    // launch system settings
    public void launchAccessibilitySettings()
    {
        Intent intent = new Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS);
        startActivityForResult(intent, 0);
    }

}
