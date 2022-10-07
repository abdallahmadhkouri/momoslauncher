package com.momosLab.momosLauncher;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.widget.Toast;
import android.app.Activity;

public class Autostart extends BroadcastReceiver
{
    @Override
    public void onReceive(Context context, Intent arg1) {
        Intent intent = new Intent(context, com.momosLab.momosLauncher.Launcher.class);
        intent.setAction(Intent.ACTION_MAIN);
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        context.startActivity(intent);
    }
}
