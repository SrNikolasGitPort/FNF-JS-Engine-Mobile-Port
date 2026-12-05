package mobile.backend;

import haxe.io.Path;
import sys.FileSystem;

class PathCase
{
	static final listings:Map<String, Map<String, String>> = [];
	static var hooked:Bool = false;

	public static function resolve(path:String):Null<String>
	{
		if (FileSystem.exists(path))
			return path;

		if (!hooked)
		{
			hooked = true;
			FlxG.signals.postStateSwitch.add(clear);
		}

		final root = StorageUtil.directory;
		var current:String;
		var rest:String;
		if (root != '' && StringTools.startsWith(path, root))
		{
			current = root.substr(0, root.length - 1);
			rest = path.substr(root.length);
		}
		else
		{
			current = '';
			rest = path;
		}

		for (part in rest.split('/'))
		{
			if (part == '' || part == '.')
				continue;
			final direct = current == '' ? part : current + '/' + part;
			if (FileSystem.exists(direct))
			{
				current = direct;
				continue;
			}

			final dir = current == '' ? '.' : current;
			var names = listings.get(dir);
			if (names == null)
			{
				names = [];
				if (FileSystem.exists(dir) && FileSystem.isDirectory(dir))
					for (name in FileSystem.readDirectory(dir))
						names.set(name.toLowerCase(), name);
				listings.set(dir, names);
			}

			final real = names.get(part.toLowerCase());
			if (real == null)
				return null;
			current = current == '' ? real : current + '/' + real;
		}
		return current;
	}

	public static function clear():Void
	{
		listings.clear();
	}
}
