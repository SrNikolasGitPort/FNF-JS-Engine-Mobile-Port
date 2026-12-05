package mobile.objects;

import flixel.FlxCamera;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.group.FlxGroup;
import flixel.util.FlxColor;
import mobile.FullScreenScaleMode;

@:access(flixel.FlxBasic)
class BarBackdrop extends FlxSprite
{
	var source:FlxSprite;

	function new(source:FlxSprite, w:Int, h:Int)
	{
		super();
		this.source = source;
		frames = source.frames;
		scrollFactor.set();
		antialiasing = source.antialiasing;
		final s = Math.max(w / Math.max(1, source.frameWidth), h / Math.max(1, source.frameHeight));
		scale.set(s, s);
		updateHitbox();
		setPosition((w - width) / 2, (h - height) / 2);
	}

	override function draw():Void
	{
		if (source == null || !source.exists)
			return;
		frame = source.frame;
		color = source.color;
		alpha = source.alpha;
		super.draw();
	}

	public static function attach(state:FlxState):Void
	{
		clear(state);
		final px = FullScreenScaleMode.padX;
		final py = FullScreenScaleMode.padY;
		if (!FullScreenScaleMode.active || (px <= 0 && py <= 0))
			return;
		widenFlat(state);
		final bg = findBackground(state);
		if (bg == null)
			return;

		final w = FlxG.width + px * 2;
		final h = FlxG.height + py * 2;
		final cam = new FlxCamera(-px, -py, w, h);
		cam.bgColor = FlxColor.BLACK;
		FlxG.cameras.add(cam, false);
		FlxG.cameras.list.remove(cam);
		FlxG.cameras.list.unshift(cam); // keeps `cameras.list[last]` pointing at the state's own camera
		FlxG.game.setChildIndex(cam.flashSprite, 0);
		FullScreenScaleMode.protect(cam);

		coverBars(bg, px, py);
		final copy = new BarBackdrop(bg, w, h);
		copy.cameras = [cam];
		state.insert(0, copy);
		current = copy;
		currentCam = cam;
	}

	static function coverBars(bg:FlxSprite, px:Int, py:Int):Void
	{
		final cx = bg.x + bg.width / 2;
		final cy = bg.y + bg.height / 2;
		final needW = 2 * Math.max(cx + px, FlxG.width + px - cx);
		final needH = 2 * Math.max(cy + py, FlxG.height + py - cy);
		final curW = Math.abs(bg.frameWidth * bg.scale.x);
		final curH = Math.abs(bg.frameHeight * bg.scale.y);
		final k = Math.max(1, Math.max(needW / Math.max(1, curW), needH / Math.max(1, curH)));
		if (k > 1.001)
			bg.scale.set(bg.scale.x * k, bg.scale.y * k);
	}

	static final solidKey:EReg = ~/^\d+x\d+:/;

	public static function widenFlat(group:FlxGroup):Void
	{
		final px = FullScreenScaleMode.padX;
		final py = FullScreenScaleMode.padY;
		if (!FullScreenScaleMode.active || (px <= 0 && py <= 0))
			return;
		for (member in group.members)
		{
			if (member == null || !member.exists)
				continue;
			if (Std.isOfType(member, FlxGroup))
			{
				widenFlat(cast member);
				continue;
			}
			final spr:FlxSprite = Std.isOfType(member, FlxSprite) ? cast member : null;
			if (spr == null || spr.frames == null || spr.scrollFactor.x != 0 || spr.scrollFactor.y != 0 || spr.graphic == null
				|| spr.graphic.key == null || !solidKey.match(spr.graphic.key) || Std.isOfType(spr, flixel.text.FlxText))
				continue;
			final cam = spr.camera;
			if (cam == null || cam.width != FlxG.width)
				continue;
			final w = Math.abs(spr.frameWidth * spr.scale.x);
			final h = Math.abs(spr.frameHeight * spr.scale.y);
			if (px > 0 && w >= FlxG.width * 0.95)
			{
				final cx = spr.x + spr.width / 2;
				final need = 2 * Math.max(cx + px, FlxG.width + px - cx);
				if (need > w * 1.001)
					spr.scale.x *= need / w;
			}
			if (py > 0 && h >= FlxG.height * 0.95)
			{
				final cy = spr.y + spr.height / 2;
				final need = 2 * Math.max(cy + py, FlxG.height + py - cy);
				if (need > h * 1.001)
					spr.scale.y *= need / h;
			}
		}
	}

	static var current:BarBackdrop;
	static var currentCam:FlxCamera;

	static function clear(state:FlxState):Void
	{
		if (current != null)
		{
			state.remove(current, true);
			current.destroy();
		}
		if (currentCam != null && FlxG.cameras.list.contains(currentCam))
			FlxG.cameras.remove(currentCam, true);
		current = null;
		currentCam = null;
	}

	static function findBackground(state:FlxState):Null<FlxSprite>
	{
		for (member in state.members)
		{
			final spr:FlxSprite = Std.isOfType(member, FlxSprite) ? cast member : null;
			if (spr != null && spr.exists && spr.visible && spr.frames != null && spr.camera == FlxG.camera
				&& Math.abs(spr.frameWidth * spr.scale.x) >= FlxG.width * 0.9 && Math.abs(spr.frameHeight * spr.scale.y) >= FlxG.height * 0.9)
				return spr;
		}
		return null;
	}

	public static function fixFixedSprites(state:FlxState, cam:FlxCamera):Void
	{
		final px = FullScreenScaleMode.padX;
		final py = FullScreenScaleMode.padY;
		if (!FullScreenScaleMode.active || (px <= 0 && py <= 0))
			return;
		walk(state, cam, px, py, true);

		final ps = PlayState.instance;
		for (hud in [ps.camHUD, ps.camOther])
		{
			if (hud == null)
				continue;
			hud.x = 0;
			hud.y = 0;
			hud.width = FlxG.width;
			hud.height = FlxG.height;
		}
	}

	static function walk(group:FlxGroup, cam:FlxCamera, px:Int, py:Int, onCam:Bool):Void
	{
		for (member in group.members)
		{
			if (member == null)
				continue;
			if (Std.isOfType(member, FlxGroup))
			{
				final g:FlxGroup = cast member;
				final gc = g._cameras;
				walk(g, cam, px, py, (gc != null && gc.length > 0) ? gc.contains(cam) : onCam);
				continue;
			}
			final spr:FlxSprite = Std.isOfType(member, FlxSprite) ? cast member : null;
			if (spr == null)
				continue;
			final sc = spr._cameras;
			if (!((sc != null && sc.length > 0) ? sc.contains(cam) : onCam))
				continue;
			if (spr.scrollFactor.x == 0 && spr.frames != null && Math.abs(spr.frameWidth * spr.scale.x) >= FlxG.width * 0.9)
			{
				final k = Math.max((FlxG.width + px * 2) / FlxG.width, (FlxG.height + py * 2) / FlxG.height);
				spr.scale.set(spr.scale.x * k, spr.scale.y * k);
			}
			if (spr.scrollFactor.x == 0)
				spr.x += px;
			if (spr.scrollFactor.y == 0)
				spr.y += py;
		}
	}
}
