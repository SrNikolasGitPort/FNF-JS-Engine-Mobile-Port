package mobile;

import flixel.FlxCamera;
import flixel.FlxState;
import flixel.util.FlxColor;
import mobile.MobileInput;
import mobile.backend.KeyboardWatcher;
import mobile.objects.Hitbox;
import mobile.objects.KeyPad;
import mobile.objects.VirtualPad;

@:access(flixel.FlxGame)
class MobileControls
{
	public static var instance(default, null):MobileControls;

	public var camera(default, null):FlxCamera;
	public var pad(default, null):VirtualPad;
	public var hitbox(default, null):Hitbox;
	public var keypad(default, null):KeyPad;

	public var rightBar(default, null):FlxCamera;

	public var cutsceneMode:Bool = false;

	public var touchOnly:Bool = false;

	var state:FlxState;
	var lastShowPad:Null<Bool> = null;
	var lastMode:Int = -1;
	var lastKeys:Null<Bool> = null;

	public static function applyScaleMode():Void
	{
		if (ClientPrefs.mobileScaleMode == 'Fill')
			ClientPrefs.mobileScaleMode = 'Stretched';

		if (ClientPrefs.mobileScaleMode != 'Full Screen')
			FullScreenScaleMode.deactivate();

		switch (ClientPrefs.mobileScaleMode)
		{
			case 'Stretched':
				if (!Std.isOfType(FlxG.scaleMode, flixel.system.scaleModes.FillScaleMode))
					FlxG.scaleMode = new flixel.system.scaleModes.FillScaleMode();
			case 'Full Screen':
				if (!Std.isOfType(FlxG.scaleMode, FullScreenScaleMode))
					FlxG.scaleMode = new FullScreenScaleMode();
			default:
				if (Type.getClass(FlxG.scaleMode) != flixel.system.scaleModes.RatioScaleMode)
					FlxG.scaleMode = new flixel.system.scaleModes.RatioScaleMode();
		}
	}

	public static var viewX(default, null):Int = 0;
	public static var viewY(default, null):Int = 0;
	public static var viewW(default, null):Int = 1280;
	public static var viewH(default, null):Int = 720;

	static function computeView():Void
	{
		{
			viewX = viewY = 0;
			viewW = FlxG.width;
			viewH = FlxG.height;
		}
	}

	public static function barWidth():Float
	{
		final mode = FlxG.scaleMode;
		return (mode != null && mode.scale != null && mode.scale.x > 0) ? Math.max(0, mode.offset.x / mode.scale.x) : 0;
	}

	public static function onStateSwitched():Void
	{
		final state = FlxG.state;
		var padMode:PadMode = NONE;
		var withHitbox = false;
		if (Std.isOfType(state, MusicBeatState))
		{
			final beat:MusicBeatState = cast state;
			padMode = beat.mobilePadMode;
			withHitbox = beat.mobileHitbox;
		}
		attach(state, padMode, withHitbox);

		try
		{
			if (instance != null)
				for (c in [instance.camera, instance.rightBar])
					FullScreenScaleMode.protect(c);
			if (Std.isOfType(state, PlayState))
				mobile.objects.BarBackdrop.fixFixedSprites(state, PlayState.instance.camGame);
			else
				mobile.objects.BarBackdrop.attach(state);
		}
		catch (e:Dynamic)
		{
			trace('Full Screen fill skipped: $e');
		}
	}

	static function keyPresetOf(state:FlxState):Null<Array<mobile.objects.KeyPad.KeySpec>>
		return KeyPad.presetFor(Type.getClassName(Type.getClass(state)));

	public static function attach(state:FlxState, padMode:PadMode, withHitbox:Bool):MobileControls
	{
		detach();
		MobileInput.init();
		KeyboardWatcher.init();
		final keys = keyPresetOf(state);
		instance = new MobileControls(state, keys != null ? NONE : padMode, withHitbox, keys);
		return instance;
	}

	public static function detach():Void
	{
		if (instance != null)
			instance.destroy();
		instance = null;
	}

	function new(state:FlxState, padMode:PadMode, withHitbox:Bool, ?keys:Array<mobile.objects.KeyPad.KeySpec>)
	{
		this.state = state;

		computeView();
		camera = new FlxCamera(viewX, viewY, viewW, viewH);
		camera.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camera, false);
		FlxG.cameras.list.remove(camera);
		FlxG.cameras.list.unshift(camera);

		if (padMode != NONE || withHitbox)
		{
			pad = new VirtualPad(padMode == NONE ? FULL : padMode, ClientPrefs.mobilePadAlpha);
			pad.assignCamera(camera);
			state.add(pad);
		}

		final bar = Math.floor(barWidth());
		if (withHitbox && bar >= Hitbox.SIDE_MIN)
		{
			rightBar = sideCamera(FlxG.width, bar);
		}

		if (withHitbox)
		{
			hitbox = new Hitbox(ClientPrefs.hitboxAlpha, ClientPrefs.extraButtons, ClientPrefs.extraPosition, ClientPrefs.hitboxPosition == 'Bottom',
				ClientPrefs.hideHitboxHints, !ClientPrefs.hidePauseButton || Std.isOfType(state, editors.EditorPlayState));
			hitbox.assignCamera(camera);
			if (rightBar != null)
				hitbox.moveToBars(rightBar, bar);
			state.add(hitbox);
			if (hitbox.pauseButton != null && Std.isOfType(state, editors.EditorPlayState))
				MobileInput.bindKey(hitbox.pauseButton, flixel.input.keyboard.FlxKey.ESCAPE);
		}

		if (keys != null)
		{
			keypad = new KeyPad(keys, Math.max(ClientPrefs.mobilePadAlpha, 0.45));
			keypad.assignCamera(camera);
			state.add(keypad);
		}

		FlxG.signals.preUpdate.add(onPreUpdate);
		onPreUpdate();
	}

	static function sideCamera(x:Float, width:Float):FlxCamera
	{
		final cam = new FlxCamera(Std.int(x), 0, Std.int(width), FlxG.height);
		cam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(cam, false);
		FlxG.cameras.list.remove(cam);
		FlxG.cameras.list.unshift(cam);
		return cam;
	}

	static inline function substateOpen():Bool
		return FlxG.state != null && FlxG.state.subState != null && !inTransition();

	static inline function inTransition():Bool
		return FlxG.state != null && Std.isOfType(FlxG.state.subState, CustomFadeTransition);

	function onPreUpdate():Void
	{
		final game = FlxG.game;
		final top = game.getChildIndex(game._inputContainer) - 1;
		if (game.getChildIndex(camera.flashSprite) != top)
			game.setChildIndex(camera.flashSprite, top);
		if (rightBar != null && game.getChildIndex(rightBar.flashSprite) != top - 1)
			game.setChildIndex(rightBar.flashSprite, top - 1);

		keepPadDrawn();
		KeyboardWatcher.poll();

		final fading = inTransition();
		final away = touchOnly || KeyboardWatcher.attached;

		if (keypad != null && lastKeys != !away)
		{
			lastKeys = !away;
			keypad.setActive(!away);
			if (away)
				MobileInput.releaseAll();
		}

		if (hitbox == null)
		{
			final padOn = !away && !fading;
			if (pad != null && lastShowPad != padOn)
			{
				lastShowPad = padOn;
				pad.setActive(padOn);
				if (!padOn)
					MobileInput.releaseAll();
			}
			return;
		}

		final showPad = !away && !fading && (substateOpen() || cutsceneMode);
		final showHitbox = !away && !fading && !showPad;
		final mode = (away || fading) ? 2 : (showPad ? 1 : 0);
		if (mode == lastMode)
			return;
		lastMode = mode;
		lastShowPad = showPad;

		hitbox.setActive(showHitbox);
		if (pad != null)
			pad.setActive(showPad);
		if (showPad || away || fading)
			MobileInput.releaseAll();
	}

	var drawnBy:FlxState;

	function keepPadDrawn():Void
	{
		if (pad == null || state == null)
			return;
		final sub = state.subState;
		if (drawnBy != null && drawnBy != sub)
		{
			drawnBy.remove(pad, true);
			drawnBy = null;
			if (state.members.indexOf(pad) < 0)
				state.add(pad);
		}
		if (sub != null && !state.persistentDraw && drawnBy == null)
		{
			state.remove(pad, true);
			sub.add(pad);
			drawnBy = sub;
		}
	}

	public static function reload():Void
	{
		if (instance != null)
			onStateSwitched();
	}

	public function refresh():Void
	{
		if (pad != null)
			pad.setAlpha(ClientPrefs.mobilePadAlpha);
	}

	function destroy():Void
	{
		FlxG.signals.preUpdate.remove(onPreUpdate);
		if (state != null && state == FlxG.state)
		{
			for (obj in [cast pad, cast hitbox, cast keypad])
			{
				final o:flixel.FlxBasic = obj;
				if (o != null)
				{
					state.remove(o, true);
					o.destroy();
				}
			}
			for (cam in [camera, rightBar])
				if (cam != null && FlxG.cameras.list.contains(cam))
					FlxG.cameras.remove(cam, true);
		}
		pad = null;
		hitbox = null;
		keypad = null;
		MobileInput.backIsEscape = false;
		state = null;
		camera = null;
		rightBar = null;
		MobileInput.releaseAll();
	}
}
