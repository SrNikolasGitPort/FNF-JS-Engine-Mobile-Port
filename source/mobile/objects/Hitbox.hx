package mobile.objects;

import flixel.FlxCamera;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;
import mobile.MobileControls;
import mobile.MobileInput;
import openfl.utils.Assets as OpenFlAssets;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

// Gameplay controls: four lanes that act like the four arrow keys, plus up to four extra buttons that
// press a keyboard key (Space, Ctrl... for mods).
//
// The lanes and the extra buttons are not placed here, they come from images/mobile/hitbox.xml
// (and the png files next to it), so the look can be changed without touching the code.
//
// Lanes are plain touch areas, so you can slide from lane to lane, hold sustains with one finger
// and use all four lanes at once. The pause button sits in the top-right corner and is exclusive, so
// tapping it never hits a note.
class Hitbox extends FlxTypedGroup<TouchButton>
{
	// Narrowest black bar (game pixels) that can hold the pause button.
	public static inline var SIDE_MIN:Int = 110;

	public static final KEY_NAMES:Array<String> = ['Space', 'Ctrl', 'Shift', 'Enter', 'Tab', 'E', 'Q', 'R', 'F'];

	static final KEYS:Array<Int> = [FlxKey.SPACE, FlxKey.CONTROL, FlxKey.SHIFT, FlxKey.ENTER, FlxKey.TAB, FlxKey.E, FlxKey.Q, FlxKey.R, FlxKey.F];

	static final LANE_IDS:Map<String, Int> = ['left' => NOTE_LEFT, 'down' => NOTE_DOWN, 'up' => NOTE_UP, 'right' => NOTE_RIGHT];

	public var lanes(default, null):Array<TouchButton> = [];
	public var extras(default, null):Array<TouchButton> = [];
	public var pauseButton(default, null):TouchButton;

	final laneAlpha:Float;
	final hideHints:Bool;
	var activeNow:Bool = true;

	// alpha:      idle opacity of the lanes (0 hides them but they keep working)
	// extraCount: 0 to 4 extra buttons
	// position:   where the extra buttons go: Bottom, Top or Middle
	// lowerOnly:  lanes only on the lower part of the screen (only used without extra buttons)
	// hideHints:  never draw the lanes, they keep working
	public function new(alpha:Float, extraCount:Int, position:String, lowerOnly:Bool, hideHints:Bool)
	{
		super();
		laneAlpha = alpha;
		this.hideHints = hideHints;
		extraCount = Std.int(Math.max(0, Math.min(4, extraCount)));

		final name = extraCount == 0 ? (lowerOnly ? 'lower' : 'full') : position.toLowerCase();
		build(findLayout(name), extraCount);

		pauseButton = new TouchButton(MobileControls.viewW - 96 - 14, 14, PAUSE, MobileImages.pause(), 96, 96);
		pauseButton.priority = 10;
		pauseButton.exclusive = true;
		pauseButton.hitPadding = 14;
		pauseButton.pressedScale = 0.9;
		pauseButton.setIdleAlpha(0.75);
		add(pauseButton);
	}

	static function readLayouts():Null<Xml>
	{
		final file = Paths.getPath('images/mobile/hitbox.xml', TEXT, null, true);
		var text:String = null;
		#if MODS_ALLOWED
		if (FileSystem.exists(file))
			text = File.getContent(file);
		else
		#end
		if (OpenFlAssets.exists(file))
			text = OpenFlAssets.getText(file);
		if (text == null)
			return null;
		try
			return Xml.parse(text).firstElement()
		catch (e:Dynamic)
		{
			trace('hitbox.xml is broken: $e');
			return null;
		}
	}

	static function findLayout(name:String):Null<Xml>
	{
		final root = readLayouts();
		if (root == null)
			return null;
		for (layout in root.elementsNamed('layout'))
			if (layout.get('position') == name)
				return layout;
		return null;
	}

	static inline function num(node:Xml, att:String, def:Float):Float
	{
		final v = node.get(att);
		final f = v == null ? Math.NaN : Std.parseFloat(v);
		return Math.isNaN(f) ? def : f;
	}

	static inline function tint(node:Xml, def:Int):Int
	{
		final v = node.get('color');
		final c = v == null ? null : Std.parseInt('0x' + v);
		return c == null ? def : c;
	}

	function build(layout:Null<Xml>, extraCount:Int):Void
	{
		final w = MobileControls.viewW;
		final h = MobileControls.viewH;

		if (layout == null)
		{
			// hitbox.xml is missing or has no layout for this position: plain full screen lanes
			trace('hitbox.xml has no layout for this setup, using the default lanes');
			final colors = [0xC24B99, 0x00FFFF, 0x12FA05, 0xF9393F];
			final ids = [NOTE_LEFT, NOTE_DOWN, NOTE_UP, NOTE_RIGHT];
			for (i in 0...4)
				addLane(ids[i], 'lane', colors[i], i * w / 4, 0, w / 4, h);
			return;
		}

		for (node in layout.elementsNamed('lane'))
		{
			final id = LANE_IDS.get(node.get('id'));
			if (id == null)
				continue;
			addLane(id, node.get('image') ?? 'lane', tint(node, 0xFFFFFF), num(node, 'x', 0) * w, num(node, 'y', 0) * h, num(node, 'width', 0.25) * w,
				num(node, 'height', 1) * h);
		}

		if (extraCount > 0)
			for (area in layout.elementsNamed('extras'))
				addExtras(area, extraCount, w, h);
	}

	function addLane(id:Int, image:String, color:Int, x:Float, y:Float, width:Float, height:Float):Void
	{
		final x0 = Math.round(x);
		final y0 = Math.round(y);
		final lane = new TouchButton(x0, y0, id, MobileImages.get(image), Math.round(x + width) - x0, Math.round(y + height) - y0);
		lane.color = color;
		lane.pressedScale = 1; // the lanes fill the screen, they should not shrink
		lane.pressedAlpha = hideHints ? 0 : Math.min(1, laneAlpha + 0.45);
		lane.setIdleAlpha(hideHints ? 0 : laneAlpha);
		lane.antialiasing = false;
		lane.touchEnabled = activeNow;
		lane.visible = activeNow;
		lane.cameras = cameras;
		lanes.push(lane);
		add(lane);
	}

	function addExtras(area:Xml, count:Int, w:Float, h:Float):Void
	{
		final x = num(area, 'x', 0) * w;
		final y = num(area, 'y', 0) * h;
		final areaW = num(area, 'width', 1) * w;
		final areaH = num(area, 'height', 0.2) * h;
		final row = area.get('direction') != 'column';
		final gap = num(area, 'gap', 0) * (row ? w : h);
		final image = area.get('image') ?? 'extra';
		final color = tint(area, 0xD29922);
		final span = ((row ? areaW : areaH) - gap * (count - 1)) / count;

		for (i in 0...count)
		{
			final bx = row ? x + i * (span + gap) : x;
			final by = row ? y : y + i * (span + gap);
			final bw = row ? span : areaW;
			final bh = row ? areaH : span;
			final id = MobileInput.allocId();
			final button = new TouchButton(Math.round(bx), Math.round(by), id, MobileImages.get(image), Math.round(bw), Math.round(bh));
			button.color = color;
			button.pressedScale = 1;
			button.pressedAlpha = hideHints ? 0 : Math.min(1, laneAlpha + 0.45);
			button.setIdleAlpha(hideHints ? 0 : laneAlpha);
			button.touchEnabled = activeNow;
			button.visible = activeNow;
			button.cameras = cameras;
			MobileInput.bindKey(button, keyFor(i));
			extras.push(button);
			add(button);
		}
	}

	// the key the n-th extra button types, from the Extra Key options
	static function keyFor(n:Int):Int
	{
		final name = switch (n)
		{
			case 0: ClientPrefs.extraKey1;
			case 1: ClientPrefs.extraKey2;
			case 2: ClientPrefs.extraKey3;
			default: ClientPrefs.extraKey4;
		}
		final i = KEY_NAMES.indexOf(name);
		return KEYS[i < 0 ? 0 : i];
	}

	// Puts the pause button in the right black bar. The button is 96 px wide, so the bar needs at least SIDE_MIN px.
	public function moveToBars(right:FlxCamera, barWidth:Float):Void
	{
		pauseButton.cameras = [right];
		pauseButton.setPosition(Math.floor((barWidth - 96) / 2), 14);
	}

	public function setActive(value:Bool):Void
	{
		activeNow = value;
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
