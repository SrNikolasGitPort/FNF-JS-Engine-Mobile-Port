package mobile.objects;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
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
	static final atlases:Map<String, FlxAtlasFrames> = [];

	// dir: 0 = up, 1 = down, 2 = left, 3 = right
	public static function arrow(dir:Int):FlxGraphic
		return load('arrow_' + ['up', 'down', 'left', 'right'][dir]);

	// letter: a, b, x, y, c or z
	public static function button(letter:String):FlxGraphic
		return load('button_' + letter.toLowerCase());

	public static function pill():FlxGraphic
		return load('pill');

	// the Funkin' pause button sheet (pauseButton.png + pauseButton.xml) and the circle behind it
	public static function pauseAtlas():FlxAtlasFrames
	{
		final old = atlases.get('pauseButton');
		if (old != null && old.parent != null && !old.parent.isDestroyed)
			return old;
		final xml = readText('pauseButton.xml');
		if (xml == null)
		{
			trace('pauseButton.xml not found');
			return null;
		}
		final atlas = FlxAtlasFrames.fromSparrow(load('pauseButton'), xml);
		atlases.set('pauseButton', atlas);
		return atlas;
	}

	public static function pauseCircle():FlxGraphic
		return load('pauseCircle');

	// any image from images/mobile, without the extension (used by hitbox.xml)
	public static function get(name:String):FlxGraphic
		return load(name);

	// text file from images/mobile (mods first), null when it does not exist
	public static function readText(file:String):Null<String>
	{
		final path = Paths.getPath('images/mobile/$file', TEXT, null, true);
		#if MODS_ALLOWED
		if (FileSystem.exists(path))
			return sys.io.File.getContent(path);
		#end
		return OpenFlAssets.exists(path) ? OpenFlAssets.getText(path) : null;
	}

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
