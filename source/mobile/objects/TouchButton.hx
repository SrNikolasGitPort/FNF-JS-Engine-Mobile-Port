package mobile.objects;

import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import mobile.MobileInput;

class TouchButton extends FlxSprite
{
	public var id:Int;

	public var priority:Int = 0;

	public var exclusive:Bool = false;

	public var touchEnabled:Bool = true;

	public var hitPadding:Float = 0;

	public var startOnly:Bool = false;

	public var followColumn:Bool = false;

	public var keyCode:Int = -1;

	public var sticky:Bool = false;

	public var latched:Bool = false;

	public var idleAlpha:Float = 0.6;
	public var pressedAlpha:Float = 1.0;

	public var pressedScale:Float = 0.92;

	var wasPressed:Bool = false;
	var baseX:Float = 1;
	var baseY:Float = 1;

	public function new(x:Float, y:Float, id:Int, graphic:FlxGraphic, w:Int = 0, h:Int = 0)
	{
		super(x, y);
		this.id = id;
		loadGraphic(graphic);
		if (w > 0 && h > 0)
			fit(w, h);
		else
		{
			baseX = scale.x;
			baseY = scale.y;
		}
		scrollFactor.set();
		moves = false;
		immovable = true;
		alpha = idleAlpha;
		antialiasing = true;
		MobileInput.register(this);
	}

	public function fit(w:Int, h:Int):Void
	{
		setGraphicSize(w, h);
		updateHitbox();
		baseX = scale.x;
		baseY = scale.y;
	}

	public inline function containsColumn(px:Float):Bool
	{
		return px >= x && px < x + width;
	}

	public inline function containsView(px:Float, py:Float):Bool
	{
		return px >= x - hitPadding && px <= x + width + hitPadding && py >= y - hitPadding && py <= y + height + hitPadding;
	}

	override function update(elapsed:Float):Void
	{
		final isPressed = MobileInput.pressed(id) && touchEnabled;
		if (isPressed != wasPressed)
		{
			wasPressed = isPressed;
			alpha = isPressed ? pressedAlpha : idleAlpha;
			final s = isPressed ? pressedScale : 1.0;
			scale.set(baseX * s, baseY * s);
		}
	}

	public function setIdleAlpha(value:Float):Void
	{
		idleAlpha = value;
		if (!wasPressed)
			alpha = value;
	}

	override function destroy():Void
	{
		MobileInput.unregister(this);
		MobileInput.freeId(id);
		super.destroy();
	}
}
