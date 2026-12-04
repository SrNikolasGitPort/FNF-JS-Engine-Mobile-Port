package mobile.backend;

// "Allow Phone Screensaver": lets the phone turn the screen off while the game is open.
//
// Setting lime's flag once at startup is not enough on Android, the window ignores it until it exists and
// the system can reset it when the app comes back from the background. So it is applied again on every
// state switch and when the app gets focus.
class ScreenTimeout
{
	static var hooked:Bool = false;

	public static function apply():Void
	{
		#if mobile
		try
			lime.system.System.allowScreenTimeout = ClientPrefs.screensaver
		catch (e:Dynamic)
			trace('could not change the screen timeout: $e');
		#end
	}

	public static function init():Void
	{
		if (hooked)
			return;
		hooked = true;
		FlxG.signals.focusGained.add(apply);
		FlxG.signals.postStateSwitch.add(apply);
		apply();
	}
}
