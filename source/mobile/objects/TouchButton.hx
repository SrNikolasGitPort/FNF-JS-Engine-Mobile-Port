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

	public var keyCode:Int = -1;

	public var sticky:Bool = false;

	public var latched:Bool = false;

	public var caption(default, null):flixel.text.FlxText;

	var captionAbove:Bool = false;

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

	public function setLabel(text:String, size:Int = 20, above:Bool = false):Void
	{
		if (text == null || text == '')
			return;
		if (caption == null)
		{
			caption = new flixel.text.FlxText(0, 0, 0, text, size);
			caption.setFormat(Paths.font('vcr.ttf'), size, 0xFFFFFFFF, CENTER, OUTLINE, 0xFF000000);
			caption.borderSize = 2;
			caption.scrollFactor.set();
			caption.antialiasing = ClientPrefs.globalAntialiasing;
		}
		else
		{
			caption.text = text;
			caption.size = size;
		}
		captionAbove = above;
	}

	override function draw():Void
	{
		super.draw();
		if (caption != null && visible)
		{
			caption.cameras = cameras;
			caption.alpha = alpha <= 0 ? 0 : Math.min(1, alpha + 0.25);
			caption.x = x + (width - caption.width) * .5;
			caption.y = captionAbove ? y - caption.height + 4 : y + (height - caption.height) * .5;
			caption.draw();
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
		if (caption != null)
			caption.destroy();
		caption = null;
		super.destroy();
	}
}
