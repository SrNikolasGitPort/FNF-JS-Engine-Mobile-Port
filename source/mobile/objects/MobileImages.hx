package mobile.objects;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import openfl.display.BitmapData;
import openfl.utils.Assets as OpenFlAssets;
#if sys
import sys.FileSystem;
#end

@:access(flixel.system.frontEnds.BitmapFrontEnd)
class MobileImages
{
	static final store:Map<String, FlxGraphic> = [];
	static final atlases:Map<String, FlxAtlasFrames> = [];

	public static function arrow(dir:Int):FlxGraphic
		return load('arrow_' + ['up', 'down', 'left', 'right'][dir]);

	public static function button(letter:String):FlxGraphic
		return load('button_' + letter.toLowerCase());

	public static function pill():FlxGraphic
		return load('pill');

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

	public static function get(name:String):FlxGraphic
		return load(name);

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

		if (bitmap == null)
			bitmap = new BitmapData(64, 64, true, 0xB0FFFFFF);

		final graphic = FlxGraphic.fromBitmapData(bitmap, false, 'mobile_$name', true);
		graphic.persist = true;
		FlxG.bitmap.removeKey('mobile_$name');
		store.set(name, graphic);
		return graphic;
	}
}
