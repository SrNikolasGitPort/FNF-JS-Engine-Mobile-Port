package mobile.objects;

import flixel.FlxCamera;
import flixel.group.FlxGroup.FlxTypedGroup;
import mobile.MobileControls;
import mobile.MobileInput;

enum PadMode
{
	NONE;

	FULL;

	FULL_EXTRA;

	AB;

	A_ONLY;

	DPAD;

	MAIN;

	STORY;

	FREEPLAY;

	LIST;

	RESETTABLE;

	NOTES;

	SCROLL;
}

typedef PadConfig =
{
	var dpad:Int;
	var a:Bool;
	var b:Bool;
	var x:Bool;
	var y:Bool;
	var c:Bool;
	var z:Bool;
	var editors:Bool;
}

class VirtualPad extends FlxTypedGroup<TouchButton>
{
	public var mode(default, null):PadMode;

	public var buttonUp:TouchButton;
	public var buttonDown:TouchButton;
	public var buttonLeft:TouchButton;
	public var buttonRight:TouchButton;
	public var buttonA:TouchButton;
	public var buttonB:TouchButton;
	public var buttonX:TouchButton;
	public var buttonY:TouchButton;
	public var buttonC:TouchButton;
	public var buttonZ:TouchButton;

	static final IDS:Map<String, MobileButtonID> = [
		'up' => UP, 'down' => DOWN, 'left' => LEFT, 'right' => RIGHT, 'a' => A, 'b' => B, 'x' => X, 'y' => Y, 'c' => C, 'z' => Z, 'editors' => X
	];

	static function hintsFor(mode:PadMode):Map<String, String>
	{
		return switch (mode)
		{
			case FREEPLAY: ['x' => 'Listen', 'y' => 'Reset', 'z' => 'Fast', 'c' => 'Modifiers', 'a' => 'Play', 'b' => 'Back'];
			case STORY: ['x' => 'Modifiers', 'y' => 'Reset', 'a' => 'Select', 'b' => 'Back'];
			case MAIN: ['editors' => 'Editors', 'a' => 'Select', 'b' => 'Back'];
			case RESETTABLE | NOTES: ['y' => 'Reset', 'a' => 'Select', 'b' => 'Back'];
			default: [];
		}
	}

	public static function configFor(mode:PadMode):PadConfig
	{
		return switch (mode)
		{
			case NONE: {dpad: 0, a: false, b: false, x: false, y: false, c: false, z: false, editors: false};
			case FULL: {dpad: 1, a: true, b: true, x: false, y: false, c: false, z: false, editors: false};
			case FULL_EXTRA: {dpad: 1, a: true, b: true, x: true, y: true, c: true, z: false, editors: false};
			case AB: {dpad: 0, a: true, b: true, x: false, y: false, c: false, z: false, editors: false};
			case A_ONLY: {dpad: 0, a: true, b: false, x: false, y: false, c: false, z: false, editors: false};
			case DPAD: {dpad: 1, a: false, b: false, x: false, y: false, c: false, z: false, editors: false};
			case MAIN: {dpad: 2, a: true, b: true, x: false, y: false, c: false, z: false, editors: true};
			case STORY: {dpad: 1, a: true, b: true, x: true, y: true, c: false, z: false, editors: false};
			case FREEPLAY: {dpad: 1, a: true, b: true, x: true, y: true, c: true, z: true, editors: false};
			case LIST: {dpad: 2, a: true, b: true, x: false, y: false, c: false, z: false, editors: false};
			case RESETTABLE: {dpad: 1, a: true, b: true, x: false, y: true, c: false, z: false, editors: false};
			case SCROLL: {dpad: 2, a: false, b: true, x: false, y: false, c: false, z: false, editors: false};
			case NOTES: {dpad: 0, a: true, b: true, x: false, y: true, c: false, z: false, editors: false};
		}
	}

	public function new(mode:PadMode, alpha:Float)
	{
		super();
		this.mode = mode;
		final cfg = configFor(mode);
		final hints = hintsFor(mode);

		final text = MobileImages.readText('pad.xml');
		final root = text == null ? null : try Xml.parse(text).firstElement() catch (e:Dynamic) null;
		if (root == null)
			trace('pad.xml is missing or broken, the pad will not be drawn');
		else
			for (node in root.elementsNamed('button'))
			{
				final name = node.get('id');
				if (name == null || !IDS.exists(name) || !wants(cfg, name))
					continue;
				final row = mode == FREEPLAY && node.exists('rowX');
				final size = Std.parseInt(node.get(row ? 'rowSize' : 'size') ?? '108') ?? 108;
				final button = new TouchButton(Std.parseFloat(node.get(row ? 'rowX' : 'x') ?? '0'), Std.parseFloat(node.get(row ? 'rowY' : 'y') ?? '0'),
					IDS.get(name), MobileImages.get(node.get('image') ?? 'button_a'), size, size);
				button.hitPadding = 8;
				button.setCaption(hints.get(name));
				add(button);
				assign(name, button);
			}

		setAlpha(alpha);
	}

	static function wants(cfg:PadConfig, name:String):Bool
	{
		return switch (name)
		{
			case 'up' | 'down': cfg.dpad == 1 || cfg.dpad == 2;
			case 'left' | 'right': cfg.dpad == 1 || cfg.dpad == 3;
			case 'a': cfg.a;
			case 'b': cfg.b;
			case 'x': cfg.x;
			case 'y': cfg.y;
			case 'c': cfg.c;
			case 'z': cfg.z;
			default: cfg.editors;
		}
	}

	function assign(name:String, button:TouchButton):Void
	{
		switch (name)
		{
			case 'up': buttonUp = button;
			case 'down': buttonDown = button;
			case 'left': buttonLeft = button;
			case 'right': buttonRight = button;
			case 'a': buttonA = button;
			case 'b': buttonB = button;
			case 'y': buttonY = button;
			case 'c': buttonC = button;
			case 'z': buttonZ = button;
			default: buttonX = button;
		}
	}

	public function setAlpha(value:Float):Void
	{
		for (button in members)
			if (button != null)
			{
				button.setIdleAlpha(value);
				button.pressedAlpha = value <= 0 ? 0 : 1;
			}
	}

	public function setActive(value:Bool):Void
	{
		visible = value;
		active = value;
		for (button in members)
			if (button != null)
			{
				button.touchEnabled = value;
				button.visible = value;
			}
	}

	public function assignCamera(camera:FlxCamera):Void
	{
		cameras = [camera];
		for (button in members)
			if (button != null)
				button.cameras = [camera];
	}
}
