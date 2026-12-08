package mobile.objects;

import flixel.FlxSprite;
import mobile.MobileInput;

class PauseButton extends TouchButton
{
	public static inline var SIZE:Int = 100;

	final circle:FlxSprite;
	var held:Bool = false;

	public function new(x:Float, y:Float)
	{
		super(x, y, PAUSE, MobileImages.pill());
		priority = 10;
		exclusive = true;
		startOnly = true;
		hitPadding = 18;
		pressedScale = 1;
		setIdleAlpha(1);

		final atlas = MobileImages.pauseAtlas();
		if (atlas != null)
		{
			frames = atlas;
			animation.addByIndices('idle', 'pause', [0], '', 24, false);
			animation.addByIndices('confirm', 'pause', [for (i in 6...33) i], '', 24, false);
			animation.play('idle');
		}
		fit(82, 76);

		circle = new FlxSprite(0, 0, MobileImages.pauseCircle());
		circle.scrollFactor.set();
		circle.antialiasing = true;
		circle.alpha = 0.1;
		circle.setGraphicSize(SIZE, SIZE);
		circle.updateHitbox();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		final down = MobileInput.pressed(id) && touchEnabled;
		if (down != held)
		{
			held = down;
			if (animation.exists('idle'))
				animation.play(down ? 'confirm' : 'idle', true);
		}
	}

	override function draw():Void
	{
		circle.cameras = cameras;
		circle.x = x + (width - circle.width) / 2;
		circle.y = y + (height - circle.height) / 2;
		circle.draw();
		super.draw();
	}

	override function destroy():Void
	{
		circle.destroy();
		super.destroy();
	}
}
