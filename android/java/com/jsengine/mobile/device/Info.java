package com.jsengine.mobile.device;

import android.os.Build;

public class Info
{
	public static String model()
	{
		String maker = Build.MANUFACTURER == null ? "" : Build.MANUFACTURER.trim();
		String model = Build.MODEL == null ? "" : Build.MODEL.trim();
		if (model.isEmpty())
			return maker.isEmpty() ? "Unknown" : maker;
		if (maker.isEmpty() || model.toLowerCase().startsWith(maker.toLowerCase()))
			return model;
		return Character.toUpperCase(maker.charAt(0)) + maker.substring(1) + " " + model;
	}

	public static String release()
	{
		return Build.VERSION.RELEASE == null ? "" : Build.VERSION.RELEASE;
	}
}
