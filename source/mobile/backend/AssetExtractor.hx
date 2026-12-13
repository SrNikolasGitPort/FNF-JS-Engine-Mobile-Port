package mobile.backend;

import haxe.io.Path;
import lime.utils.AssetLibrary;
import lime.utils.Assets as LimeAssets;
import sys.FileSystem;
import sys.io.File;

@:access(lime.utils.Assets)
@:access(lime.utils.AssetLibrary)
class AssetExtractor
{
	static inline var STAMP_FILE:String = '.assets_stamp';
	static inline var RECENT_MAX:Int = 7;

	public var total(default, null):Int = 0;
	public var done(default, null):Int = 0;
	public var finished(default, null):Bool = false;
	public var error(default, null):Null<String> = null;
	public var currentFile(default, null):String = '';
	public var currentKind(default, null):String = '';
	public var recent(default, null):Array<String> = [];
	public var bytesDone(default, null):Float = 0;

	final queue:Array<{library:AssetLibrary, id:String}> = [];

	public function new()
	{
		for (name => library in LimeAssets.libraries)
			for (id in library.list(null))
				if (shouldExtract(id) && !library.classTypes.exists(id))
					queue.push({library: library, id: id});
		total = queue.length;
	}

	public static function kindOf(id:String):String
	{
		return switch (Path.extension(id).toLowerCase())
		{
			case 'png' | 'jpg' | 'jpeg' | 'gif': 'Image';
			case 'xml' | 'json' | 'txt' | 'csv' | 'lua' | 'hx' | 'frag' | 'vert': 'Data';
			case 'ogg' | 'mp3' | 'wav': 'Sound';
			case 'mp4' | 'webm' | 'avi': 'Video';
			case 'ttf' | 'otf': 'Font';
			default: 'File';
		}
	}

	public static function formatSize(bytes:Int):String
	{
		if (bytes < 1024)
			return bytes + ' B';
		if (bytes < 1024 * 1024)
			return Std.int(bytes / 1024) + ' KB';
		return (Math.round(bytes / 1024 / 1024 * 10) / 10) + ' MB';
	}

	static function shouldExtract(id:String):Bool
		return id.startsWith('assets/') || id.startsWith('mods/') || id.startsWith('plugins/');

	public static function needed():Bool
	{
		try
		{
			if (FileSystem.exists(STAMP_FILE) && File.getContent(STAMP_FILE) == BuildStamp.ID)
				return false;
		}
		catch (e) {}
		return true;
	}

	public function step(budget:Float = 0.05):Void
	{
		if (finished || error != null)
			return;

		final start = haxe.Timer.stamp();
		while (queue.length > 0 && haxe.Timer.stamp() - start < budget)
		{
			final item = queue.pop();
			currentFile = item.id;
			currentKind = kindOf(item.id);
			try
			{
				final size = copy(item.library, item.id);
				bytesDone += size;
				recent.push(item.id + '  ' + formatSize(size));
				if (recent.length > RECENT_MAX)
					recent.shift();
			}
			catch (e)
			{
				error = 'Could not write "${item.id}":\n${e.message}\n\nIs the phone storage full?';
				return;
			}
			done++;
		}

		if (queue.length == 0)
		{
			try
			{
				File.saveContent(STAMP_FILE, BuildStamp.ID);
			}
			catch (e)
			{
				error = 'Could not finish setup:\n${e.message}';
				return;
			}
			finished = true;
		}
	}

	static function copy(library:AssetLibrary, id:String):Int
	{
		var bytes:haxe.io.Bytes = null;
		try
			bytes = library.getBytes(id)
		catch (e)
			return 0;
		if (bytes == null)
			return 0;

		if (FileSystem.exists(id) && FileSystem.stat(id).size == bytes.length)
		{
			try
			{
				if (File.getBytes(id).compare(bytes) == 0)
					return bytes.length;
			}
			catch (e)
			{
			}
		}

		final folder = Path.directory(id);
		if (folder != '' && !FileSystem.exists(folder))
			FileSystem.createDirectory(folder);
		File.saveBytes(id, bytes);
		return bytes.length;
	}
}
