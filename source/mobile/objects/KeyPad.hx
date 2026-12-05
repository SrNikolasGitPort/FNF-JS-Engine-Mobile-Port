package mobile.objects;

import flixel.FlxCamera;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;
import mobile.MobileControls;
import mobile.MobileInput;

using StringTools;

typedef KeySpec =
{
	var image:String;
	var key:Int;
	@:optional var sticky:Bool;
}

class KeyPad extends FlxTypedGroup<TouchButton>
{
	static var collapsed:Bool = false;

	static inline var SIZE:Int = 68;
	static inline var GAP:Int = 6;
	static inline var MARGIN:Int = 10;
	static inline var PER_ROW:Int = 7;

	public var keys(default, null):Array<TouchButton> = [];

	var toggle:TouchButton;
	var toggleId:Int;
	var enabled:Bool = true;

	static function k(image:String, key:FlxKey, sticky:Bool = false):KeySpec
		return {image: image.startsWith('arrow_') ? image : 'key_' + image, key: key, sticky: sticky};

	public static function presetFor(name:String):Null<Array<KeySpec>>
	{
		final arrows = [k('arrow_up', UP), k('arrow_down', DOWN), k('arrow_left', LEFT), k('arrow_right', RIGHT)];
		return switch (name)
		{
			case 'editors.ChartingState':
				[
					k('space', SPACE), k('w', W), k('s', S), k('a', A), k('d', D), k('q', Q), k('e', E),
					k('z', Z), k('x', X), k('r', R), k('tab', TAB), k('enter', ENTER),
					k('ctrl', CONTROL, true), k('shift', SHIFT, true), k('alt', ALT, true),
				].concat(arrows);
			case 'editors.CharacterEditorState':
				[
					k('space', SPACE), k('w', W), k('s', S), k('a', A), k('d', D), k('q', Q), k('e', E), k('r', R), k('t', T),
					k('i', I), k('j', J), k('k', K), k('l', L), k('shift', SHIFT, true),
				].concat(arrows);
			case 'editors.DialogueCharacterEditorState':
				[
					k('space', SPACE), k('w', W), k('s', S), k('a', A), k('d', D), k('q', Q), k('e', E), k('r', R), k('h', H),
					k('i', I), k('j', J), k('k', K), k('l', L), k('enter', ENTER), k('shift', SHIFT, true),
				].concat(arrows);
			case 'editors.DialogueEditorState':
				[k('space', SPACE), k('w', W), k('s', S), k('a', A), k('d', D), k('o', O), k('p', P), k('enter', ENTER)];
			case 'editors.WeekEditorState':
				[k('enter', ENTER), k('arrow_up', UP), k('arrow_down', DOWN)];
			case 'editors.MenuCharacterEditorState':
				[k('space', SPACE), k('enter', ENTER), k('shift', SHIFT, true)].concat(arrows);
			case 'editors.NoteSplashDebugState':
				[
					k('space', SPACE), k('w', W), k('s', S), k('a', A), k('d', D), k('q', Q), k('e', E),
					k('c', C), k('v', V), k('enter', ENTER), k('ctrl', CONTROL, true), k('shift', SHIFT, true),
				].concat(arrows);
			default: null;
		}
	}

	public function new(spec:Array<KeySpec>, alpha:Float)
	{
		super();

		final rows = Math.ceil(spec.length / PER_ROW);
		final x0 = MobileControls.viewW - MARGIN - PER_ROW * (SIZE + GAP) + GAP;
		final y0 = MobileControls.viewH - MARGIN - SIZE - GAP - SIZE;
		for (i in 0...spec.length)
		{
			final col = i % PER_ROW;
			final row = Std.int(i / PER_ROW);
			final s = spec[i];
			final button = new TouchButton(x0 + col * (SIZE + GAP), y0 - (rows - 1 - row) * (SIZE + GAP), MobileInput.allocId(), MobileImages.get(s.image), SIZE, SIZE);
			button.sticky = s.sticky == true;
			MobileInput.bindKey(button, s.key);
			button.setIdleAlpha(alpha);
			keys.push(button);
			add(button);
		}

		toggleId = MobileInput.allocId();
		toggle = new TouchButton(MobileControls.viewW - MARGIN - SIZE, MobileControls.viewH - MARGIN - SIZE, toggleId, MobileImages.get('key_toggle_open'), SIZE, SIZE);
		toggle.hitPadding = 6;
		toggle.exclusive = true;
		toggle.priority = 10;
		toggle.setIdleAlpha(Math.max(alpha, 0.6));
		add(toggle);

		apply();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (enabled && MobileInput.justPressed(toggleId))
		{
			collapsed = !collapsed;
			apply();
		}
	}

	function apply():Void
	{
		MobileInput.backIsEscape = enabled;
		toggle.loadGraphic(MobileImages.get(collapsed ? 'key_toggle_closed' : 'key_toggle_open'));
		toggle.fit(SIZE, SIZE);
		for (button in keys)
		{
			button.visible = !collapsed && enabled;
			button.touchEnabled = !collapsed && enabled;
			if (collapsed && button.latched)
				MobileInput.releaseAll();
		}
	}

	public function setActive(value:Bool):Void
	{
		enabled = value;
		visible = value;
		toggle.touchEnabled = value;
		toggle.visible = value;
		apply();
	}

	public function assignCamera(camera:FlxCamera):Void
	{
		cameras = [camera];
		for (button in members)
			if (button != null)
				button.cameras = [camera];
	}
}
