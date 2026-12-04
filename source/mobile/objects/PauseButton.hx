package mobile.objects;

import flixel.FlxSprite;
import mobile.MobileInput;

// The pause button from Friday Night Funkin' (the sheet and the circle behind it come from the game).
// It is a normal exclusive touch button, so tapping it never hits a note.
class PauseButton extends TouchButton
{
	// the circle behind the button, drawn very faint
	final circle:FlxSprite;
	var held:Bool = false;

	public function new(x:Float, y:Float)
	{
		super(x, y, PAUSE, MobileImages.pill());
		priority = 10;
		exclusive = true;
		hitPadding = 14;
		pressedScale = 1; // the sheet has its own pressed frame
		setIdleAlpha(1);

		final atlas = MobileImages.pauseAtlas();
		if (atlas != null)
		{
			frames = atlas;
			animation.addByIndices('idle', 'pause', [0], '', 24, false);
			animation.addByIndices('hold', 'pause', [5], '', 24, false);
			animation.play('idle');
		}
		fit(98, 90);

		circle = new FlxSprite(0, 0, MobileImages.pauseCircle());
		circle.scrollFactor.set();
		circle.antialiasing = true;
		circle.alpha = 0.1;
		circle.scale.set(0.84, 0.8);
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
				animation.play(down ? 'hold' : 'idle', true);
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
