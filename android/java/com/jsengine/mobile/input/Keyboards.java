package com.jsengine.mobile.input;

import android.view.InputDevice;

public class Keyboards
{
	public static boolean connected()
	{
		for (int id : InputDevice.getDeviceIds())
		{
			InputDevice device = InputDevice.getDevice(id);
			if (device == null || device.isVirtual())
				continue;
			if (device.getKeyboardType() != InputDevice.KEYBOARD_TYPE_ALPHABETIC)
				continue;
			if ((device.getSources() & InputDevice.SOURCE_KEYBOARD) == InputDevice.SOURCE_KEYBOARD)
				return true;
		}
		return false;
	}
}
