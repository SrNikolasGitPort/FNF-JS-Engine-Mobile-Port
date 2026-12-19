package mobile.objects;

import flixel.FlxCamera;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;
import mobile.MobileControls;
import mobile.MobileInput;
import openfl.events.MouseEvent;

using StringTools;

typedef KeySpec =
{
	var image:String;
	var key:Int;
	var label:String;
	@:optional var sticky:Bool;
}

class KeyPad extends FlxTypedGroup<TouchButton>
{
	static var collapsed:Bool = false;

	static inline var SIZE:Int = 72;
	static inline var GAP:Int = 6;
	static inline var MARGIN:Int = 10;
	static inline var PER_ROW:Int = 7;

	public var keys(default, null):Array<TouchButton> = [];

	var toggle:TouchButton;
	var toggleId:Int;
	var enabled:Bool = true;
	var idleAlpha:Float = 1;

	static var current:KeyPad;
	static var swallowing:Bool = false;

	static function overPad(e:MouseEvent):Bool
	{
		if (current == null || !current.enabled || !current.exists)
			return false;
		final p = FlxG.game.globalToLocal(new openfl.geom.Point(e.stageX, e.stageY));
		if (current.toggle.containsView(p.x, p.y))
			return true;
		if (collapsed)
			return false;
		for (button in current.keys)
			if (button.containsView(p.x, p.y))
				return true;
		return false;
	}

	static function onMouseDown(e:MouseEvent):Void
	{
		swallowing = overPad(e);
		if (swallowing)
			e.stopImmediatePropagation();
	}

	static function onMouseMove(e:MouseEvent):Void
	{
		if (swallowing)
			e.stopImmediatePropagation();
	}

	static function onMouseUp(e:MouseEvent):Void
	{
		if (swallowing)
		{
			swallowing = false;
			e.stopImmediatePropagation();
		}
	}

	static function k(image:String, key:FlxKey, label:String, sticky:Bool = false):KeySpec
		return {image: image.startsWith('arrow_') ? image : 'key_' + image, key: key, label: label, sticky: sticky};

	static function arrows(left:String, right:String, up:String, down:String):Array<KeySpec>
		return [k('arrow_up', UP, up), k('arrow_down', DOWN, down), k('arrow_left', LEFT, left), k('arrow_right', RIGHT, right)];

	public static function presetFor(name:String):Null<Array<KeySpec>>
	{
		return switch (name)
		{
			case 'editors.ChartingState':
				[
					k('esc', BACKSPACE, 'Exit'),
					k('space', SPACE, 'Play'), k('w', W, 'Rewind'), k('s', S, 'Forward'), k('a', A, 'Prev Sec'), k('d', D, 'Next Sec'),
					k('q', Q, 'Sustain-'), k('e', E, 'Sustain+'), k('z', Z, 'Zoom -'), k('x', X, 'Zoom +'), k('r', R, 'Reset Sec'),
					k('tab', TAB, 'Next Tab'), k('enter', ENTER, 'Test'), k('ctrl', CONTROL, 'Select', true), k('shift', SHIFT, 'Fast', true),
					k('alt', ALT, 'Type', true),
				].concat(arrows('Snap -', 'Snap +', 'Step -', 'Step +'));
			case 'editors.CharacterEditorState':
				[
					k('esc', ESCAPE, 'Exit'),
					k('space', SPACE, 'Replay'), k('w', W, 'Prev Anim'), k('s', S, 'Next Anim'), k('a', A, 'Frame -'), k('d', D, 'Frame +'),
					k('q', Q, 'Zoom -'), k('e', E, 'Zoom +'), k('r', R, 'Reset Cam'), k('t', T, 'Clear Off'), k('i', I, 'Cam Up'),
					k('j', J, 'Cam Left'), k('k', K, 'Cam Down'), k('l', L, 'Cam Right'), k('shift', SHIFT, 'Fast', true),
				].concat(arrows('Off Left', 'Off Right', 'Off Up', 'Off Down'));
			case 'editors.DialogueCharacterEditorState':
				[
					k('esc', ESCAPE, 'Exit'),
					k('space', SPACE, 'Play Anim'), k('w', W, 'Prev Anim'), k('s', S, 'Next Anim'), k('a', A, 'Idle Left'), k('d', D, 'Idle Right'),
					k('q', Q, 'Zoom -'), k('e', E, 'Zoom +'), k('r', R, 'Reset'), k('h', H, 'Ghosts'), k('i', I, 'Move Up'),
					k('j', J, 'Move Left'), k('k', K, 'Move Down'), k('l', L, 'Move Right'), k('enter', ENTER, 'Confirm'), k('shift', SHIFT, 'Fast', true),
				].concat(arrows('Loop Left', 'Loop Right', 'Loop Up', 'Loop Down'));
			case 'editors.DialogueEditorState':
				[
					k('esc', ESCAPE, 'Exit'),
					k('space', SPACE, 'Replay'), k('w', W, 'Prev Anim'), k('s', S, 'Next Anim'), k('a', A, 'Prev Line'), k('d', D, 'Next Line'),
					k('o', O, 'Delete'), k('p', P, 'Add Line'), k('enter', ENTER, 'Confirm'),
				];
			case 'editors.WeekEditorState':
				[k('esc', ESCAPE, 'Exit'), k('enter', ENTER, 'Confirm'), k('arrow_up', UP, 'Up'), k('arrow_down', DOWN, 'Down')];
			case 'editors.WeekEditorFreeplayState':
				[k('esc', ESCAPE, 'Exit'), k('enter', ENTER, 'Confirm'), k('arrow_up', UP, 'Up'), k('arrow_down', DOWN, 'Down')];
			case 'editors.MenuCharacterEditorState':
				[k('esc', ESCAPE, 'Exit'), k('space', SPACE, 'Anim'), k('enter', ENTER, 'Confirm'), k('shift', SHIFT, 'x10', true)].concat(arrows('Move Left', 'Move Right', 'Move Up', 'Move Down'));
			case 'editors.NoteSplashDebugState':
				[
					k('esc', ESCAPE, 'Exit'),
					k('space', SPACE, 'Play'), k('w', W, 'Anim +'), k('s', S, 'Anim -'), k('a', A, 'Prev Note'), k('d', D, 'Next Note'),
					k('q', Q, 'Frame -'), k('e', E, 'Frame +'), k('c', C, 'Copy'), k('v', V, 'Paste'), k('enter', ENTER, 'Save'),
					k('ctrl', CONTROL, 'Ctrl', true), k('shift', SHIFT, 'x10', true),
				].concat(arrows('Off Left', 'Off Right', 'Off Up', 'Off Down'));
			default: null;
		}
	}

	public function new(spec:Array<KeySpec>, alpha:Float)
	{
		super();

		final dpad:Array<KeySpec> = [for (s in spec) if (s.image.startsWith('arrow_')) s];
		final others:Array<KeySpec> = [for (s in spec) if (!s.image.startsWith('arrow_')) s];

		idleAlpha = alpha;
		final rows = Std.int(Math.max(1, Math.ceil(others.length / PER_ROW)));
		final perRow = Std.int(Math.max(1, Math.ceil(others.length / rows)));
		final x0 = MobileControls.viewW - MARGIN - perRow * (SIZE + GAP) + GAP;
		final y0 = MobileControls.viewH - MARGIN - SIZE - GAP - SIZE;
		for (i in 0...others.length)
			addKey(others[i], x0 + (i % perRow) * (SIZE + GAP), y0 - (rows - 1 - Std.int(i / perRow)) * (SIZE + GAP));

		final step = SIZE + GAP;
		final cx = MARGIN + step;
		final top = MobileControls.viewH - MARGIN - 3 * SIZE - 2 * GAP;
		for (s in dpad)
		{
			if (s.key == FlxKey.UP)
				addKey(s, cx, top);
			else if (s.key == FlxKey.LEFT)
				addKey(s, MARGIN, top + step);
			else if (s.key == FlxKey.RIGHT)
				addKey(s, MARGIN + 2 * step, top + step);
			else
				addKey(s, cx, top + 2 * step);
		}

		current = this;
		FlxG.stage.addEventListener(MouseEvent.MOUSE_DOWN, onMouseDown, false, 1000);
		FlxG.stage.addEventListener(MouseEvent.MOUSE_MOVE, onMouseMove, false, 1000);
		FlxG.stage.addEventListener(MouseEvent.MOUSE_UP, onMouseUp, false, 1000);

		toggleId = MobileInput.allocId();
		toggle = new TouchButton(MobileControls.viewW - MARGIN - SIZE, MobileControls.viewH - MARGIN - SIZE, toggleId, MobileImages.get('key_toggle_open'), SIZE, SIZE);
		toggle.hitPadding = 6;
		toggle.exclusive = true;
		toggle.priority = 10;
		toggle.setIdleAlpha(Math.max(alpha, 0.6));
		add(toggle);

		apply();
	}

	function addKey(s:KeySpec, x:Float, y:Float):Void
	{
		final button = new TouchButton(x, y, MobileInput.allocId(), MobileImages.get(s.image), SIZE, SIZE);
		button.sticky = s.sticky == true;
		button.setCaption(s.label);
		MobileInput.bindKey(button, s.key);
		button.setIdleAlpha(idleAlpha);
		keys.push(button);
		add(button);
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

	override function destroy():Void
	{
		if (current == this)
			current = null;
		swallowing = false;
		FlxG.stage.removeEventListener(MouseEvent.MOUSE_DOWN, onMouseDown);
		FlxG.stage.removeEventListener(MouseEvent.MOUSE_MOVE, onMouseMove);
		FlxG.stage.removeEventListener(MouseEvent.MOUSE_UP, onMouseUp);
		super.destroy();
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
