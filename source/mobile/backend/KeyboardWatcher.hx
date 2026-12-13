package mobile.backend;

class KeyboardWatcher
{
	public static var attached(default, null):Bool = false;

	static var started:Bool = false;

	#if android
	static final jConnected = lime.system.JNI.createStaticMethod('com/jsengine/mobile/input/Keyboards', 'connected', '()Z');
	static var nextCheck:Float = 0;
	#end

	public static function init():Void
	{
		if (started)
			return;
		started = true;
		#if !android
		lime.app.Application.current.window.onKeyDown.add(onKey);
		#end
	}

	#if !android
	static function onKey(code:lime.ui.KeyCode, modifier:lime.ui.KeyModifier):Void
	{
		if (code != lime.ui.KeyCode.ESCAPE)
			attached = true;
	}
	#end

	public static function poll():Void
	{
		#if android
		final now = haxe.Timer.stamp();
		if (now < nextCheck)
			return;
		nextCheck = now + 0.5;
		attached = jConnected();
		#else
		if (!attached)
			return;
		for (touch in FlxG.touches.list)
			if (touch.justPressed)
				attached = false;
		#end
	}
}
