package mobile.objects;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;
import openfl.utils.Assets as OpenFlAssets;
#if sys
import sys.FileSystem;
#end

// Images for the touch controls. They are normal PNGs in assets/preload/images/mobile,
// so they can be edited or replaced from a mod (mods/images/mobile/).
//
// They are kept here and not in Paths' cache because Paths.clearStoredMemory()
// would free them in the middle of a song.
@:access(flixel.system.frontEnds.BitmapFrontEnd)
class MobileImages
{
	static final store:Map<String, FlxGraphic> = [];

	// dir: 0 = up, 1 = down, 2 = left, 3 = right
	public static function arrow(dir:Int):FlxGraphic
		return load('arrow_' + ['up', 'down', 'left', 'right'][dir]);

	// letter: a, b, x, y, c, z or e
	public static function button(letter:String):FlxGraphic
		return load('button_' + letter.toLowerCase());

	public static function pill():FlxGraphic
		return load('pill');

	public static function pause():FlxGraphic
		return load('pause');

	// style: 0 = gradient, 1 = flat, 2 = outline
	public static function lane(style:Int):FlxGraphic
		return load('lane_' + ['gradient', 'flat', 'outline'][style]);

	static function load(name:String):FlxGraphic
	{
		final old = store.get(name);
		if (old != null && !old.isDestroyed)
			return old;

		final key = 'images/mobile/$name.png';
		final file = Paths.getPath(key, IMAGE, null, true);
		var bitmap:BitmapData = null;
		#if MODS_ALLOWED
		if (FileSystem.exists(file))
			bitmap = BitmapData.fromFile(file);
		else
		#end
		if (OpenFlAssets.exists(file, IMAGE))
			bitmap = OpenFlAssets.getBitmapData(file);

		// a missing file should not take the whole touch layer down
		if (bitmap == null)
			bitmap = new BitmapData(64, 64, true, 0xB0FFFFFF);

		final graphic = FlxGraphic.fromBitmapData(bitmap, false, 'mobile_$name', true);
		graphic.persist = true;
		FlxG.bitmap.removeKey('mobile_$name');
		store.set(name, graphic);
		return graphic;
	}
}
