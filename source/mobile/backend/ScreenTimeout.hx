package mobile.backend;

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
