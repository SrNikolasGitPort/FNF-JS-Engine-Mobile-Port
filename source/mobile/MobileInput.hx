package mobile;

import flixel.FlxG;
import flixel.input.FlxInput;
import flixel.input.IFlxInputManager;
import mobile.objects.TouchButton;

enum abstract MobileButtonID(Int) from Int to Int
{
	var UP = 0;
	var DOWN = 1;
	var LEFT = 2;
	var RIGHT = 3;
	var A = 4;
	var B = 5;
	var X = 6;
	var Y = 7;
	var NOTE_LEFT = 8;
	var NOTE_DOWN = 9;
	var NOTE_UP = 10;
	var NOTE_RIGHT = 11;
	var PAUSE = 12;
	var BOT_ENERGY = 13;
	var C = 14;
	var Z = 15;
	var TOTAL = 16;
}

class MobileInput implements IFlxInputManager
{
	public static var instance(default, null):MobileInput;

	static final inputs:Array<FlxInput<Int>> = [for (i in 0...(MobileButtonID.TOTAL : Int)) new FlxInput<Int>(i)];
	static final down:Array<Bool> = [for (i in 0...(MobileButtonID.TOTAL : Int)) false];
	static var nextId:Int = MobileButtonID.TOTAL;
	static final keyButtons:Array<TouchButton> = [];
	static final keysDown:Map<Int, Bool> = [];
	static final buttons:Array<TouchButton> = [];
	static final claimed:Array<Bool> = [];
	static final point:flixel.math.FlxPoint = flixel.math.FlxPoint.get();
	static final live:Array<Int> = [];
	static final seenCam:Array<flixel.FlxCamera> = [];
	static final seenX:Array<Float> = [];
	static final seenY:Array<Float> = [];
	static final origin:Array<TouchButton> = [];

	public static function init():Void
	{
		if (instance != null)
			return;
		instance = new MobileInput();
		FlxG.inputs.add(instance);
		FlxG.signals.focusLost.add(releaseAll);
		mobile.backend.ScreenTimeout.init();

		final list = FlxG.inputs.list;
		list.remove(instance);
		final at = list.indexOf(FlxG.touches);
		list.insert(at >= 0 ? at + 1 : 0, instance);

		FlxG.stage.addEventListener(openfl.events.TouchEvent.TOUCH_BEGIN, onTouchBegin);
	}

	public static inline function input(id:MobileButtonID):FlxInput<Int>
		return inputs[id];

	public static inline function pressed(id:MobileButtonID):Bool
		return inputs[id].pressed;

	public static inline function justPressed(id:MobileButtonID):Bool
		return inputs[id].justPressed;

	public static inline function justReleased(id:MobileButtonID):Bool
		return inputs[id].justReleased;

	static final freeIds:Array<Int> = [];

	public static function freeId(id:Int):Void
	{
		if (id >= (MobileButtonID.TOTAL : Int) && !freeIds.contains(id))
		{
			inputs[id].reset();
			down[id] = false;
			freeIds.push(id);
		}
	}

	public static function allocId():Int
	{
		if (freeIds.length > 0)
			return freeIds.pop();
		final id = nextId++;
		inputs.push(new FlxInput<Int>(id));
		down.push(false);
		return id;
	}

	public static function bindKey(button:TouchButton, keyCode:Int):Void
	{
		button.keyCode = keyCode;
		if (!keyButtons.contains(button))
			keyButtons.push(button);
	}

	static function sendKey(keyCode:Int, isDown:Bool):Void
	{
		if (keysDown.exists(keyCode) == isDown)
			return;
		if (isDown)
			keysDown.set(keyCode, true);
		else
			keysDown.remove(keyCode);
		final type = isDown ? openfl.events.KeyboardEvent.KEY_DOWN : openfl.events.KeyboardEvent.KEY_UP;
		FlxG.stage.dispatchEvent(new openfl.events.KeyboardEvent(type, true, false, 0, keyCode));
	}

	static final pendingUp:Array<Int> = [];

	public static var backIsEscape:Bool = false;

	static function releaseKeys():Void
	{
		for (code in [for (c in keysDown.keys()) c])
			sendKey(code, false);
		for (button in keyButtons)
			button.latched = false;
	}

	public static function register(button:TouchButton):Void
	{
		if (buttons.contains(button))
			return;
		buttons.push(button);
		buttons.sort((a, b) -> b.priority - a.priority);
	}

	public static function unregister(button:TouchButton):Void
	{
		buttons.remove(button);
		if (keyButtons.remove(button) && button.keyCode >= 0)
		{
			button.latched = false;
			var stillUsed = false;
			for (other in keyButtons)
				if (other.keyCode == button.keyCode && (other.latched || inputs[other.id].pressed))
					stillUsed = true;
			if (!stillUsed)
				sendKey(button.keyCode, false);
		}
	}

	static final blocked:Array<Bool> = [];

	public static function releaseAll():Void
	{
		releaseKeys();
		while (blocked.length < inputs.length)
			blocked.push(false);
		for (i in 0...inputs.length)
		{
			if (inputs[i].pressed || down[i])
				blocked[i] = true;
			down[i] = false;
			inputs[i].reset();
		}
	}

	function new() {}

	static final quickTaps:Array<Int> = [];

	static function onTouchBegin(e:openfl.events.TouchEvent):Void
		quickTaps.push(e.touchPointID);

	public function update():Void
	{
		while (pendingUp.length > 0)
			sendKey(pendingUp.pop(), false);

		#if android
		if (backIsEscape && FlxG.android.justPressed.BACK)
		{
			sendKey(flixel.input.keyboard.FlxKey.ESCAPE, true);
			pendingUp.push(flixel.input.keyboard.FlxKey.ESCAPE);
		}
		#end

		for (i in 0...down.length)
			down[i] = false;

		final touches = FlxG.touches.list;
		while (claimed.length < touches.length)
		{
			claimed.push(false);
			seenCam.push(null);
			seenX.push(0);
			seenY.push(0);
			origin.push(null);
		}
		for (i in 0...touches.length)
			claimed[i] = false;

		live.resize(0);
		for (i in 0...touches.length)
		{
			final touch = touches[i];
			if (touch != null && (touch.pressed || touch.justPressed || (touch.justReleased && quickTaps.length > 0 && quickTaps.contains(touch.touchPointID))))
			{
				live.push(i);
				seenCam[i] = null;
				if (touch.justPressed || !touch.pressed)
					origin[i] = findOrigin(touch);
			}
			else
				origin[i] = null;
		}

		if (live.length > 0)
		{
			for (button in buttons)
			{
				if (!button.exists || !button.touchEnabled)
					continue;

				final camera = button.camera;
				for (i in live)
				{
					if (claimed[i] && !button.exclusive)
						continue;

					if (seenCam[i] != camera)
					{
						touches[i].getPositionInCameraView(camera, point);
						seenCam[i] = camera;
						seenX[i] = point.x;
						seenY[i] = point.y;
					}
					if (button.startOnly && origin[i] != button)
						continue;

					final from = origin[i];
					final inside = button.followColumn && from != null && from.followColumn ? button.containsColumn(seenX[i]) : button.containsView(seenX[i], seenY[i]);
					if (inside)
					{
						down[button.id] = true;
						if (button.exclusive)
							claimed[i] = true;
					}
				}
			}
		}

		if (quickTaps.length > 0)
			quickTaps.resize(0);

		while (blocked.length < down.length)
			blocked.push(false);
		for (i in 0...down.length)
		{
			if (!blocked[i])
				continue;
			if (down[i])
				down[i] = false;
			else
				blocked[i] = false;
		}

		for (i in 0...inputs.length)
		{
			final input = inputs[i];
			if (down[i] && !input.pressed)
				input.press();
			else if (!down[i] && input.pressed)
				input.release();
			input.update();
		}

		for (button in keyButtons)
		{
			final input = inputs[button.id];
			if (button.sticky)
			{
				if (input.justPressed)
				{
					button.latched = !button.latched;
					sendKey(button.keyCode, button.latched);
				}
			}
			else if (input.justPressed)
				sendKey(button.keyCode, true);
			else if (input.justReleased)
				sendKey(button.keyCode, false);
		}

	}

	static function findOrigin(touch:flixel.input.touch.FlxTouch):Null<TouchButton>
	{
		for (button in buttons)
		{
			if (!button.exists || !button.touchEnabled)
				continue;
			touch.getPositionInCameraView(button.camera, point);
			if (button.containsView(point.x, point.y))
				return button;
		}
		return null;
	}

	public function reset():Void
		releaseAll();

	public function destroy():Void
	{
		releaseAll();
		buttons.resize(0);
	}

	public function onFocus():Void {}

	public function onFocusLost():Void
		releaseAll();
}
