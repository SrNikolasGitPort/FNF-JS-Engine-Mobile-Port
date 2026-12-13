package mobile.backend;

import flixel.FlxG;
import utils.MemoryUtil;

class DeviceInfo
{
	public static var is32Bit(get, never):Bool;

	static var _bits:Int = 0;

	static function get_is32Bit():Bool
	{
		if (_bits == 0)
		{
			#if cpp
			_bits = untyped __cpp__('(int)(sizeof(void*) * 8)');
			#else
			_bits = 64;
			#end
		}
		return _bits == 32;
	}

	public static function maxRefreshRate():Int
	{
		var best = 60;
		try
		{
			final display = lime.system.System.getDisplay(0);
			if (display != null && display.currentMode != null)
			{
				final current = display.currentMode;
				best = current.refreshRate;
				for (mode in display.supportedModes)
					if (mode.width == current.width && mode.height == current.height && mode.refreshRate > best)
						best = mode.refreshRate;
			}
		}
		catch (e:Dynamic)
			trace('could not read the display refresh rate: $e');
		return Std.int(Math.max(30, Math.min(best, 240)));
	}

	static function readProc(path:String):Null<String>
	{
		try
		{
			final file = sys.io.File.read(path, false);
			final text = file.readAll().toString();
			file.close();
			return text;
		}
		catch (e:Dynamic)
			return null;
	}

	static function kbOf(text:Null<String>, key:String):Float
	{
		if (text == null)
			return -1;
		for (line in text.split('\n'))
			if (StringTools.startsWith(line, key))
			{
				final parts = line.split(' ').filter(part -> part != '');
				if (parts.length > 1)
					return Std.parseFloat(parts[1]);
			}
		return -1;
	}

	static var ramMB:Int = 0;

	public static function totalRamMB():Int
	{
		#if android
		if (ramMB == 0)
		{
			final kb = kbOf(readProc('/proc/meminfo'), 'MemTotal:');
			ramMB = kb > 0 ? Std.int(kb / 1024) : 4096;
		}
		return ramMB;
		#else
		return 4096;
		#end
	}

	static var pssWorks:Bool = true;

	public static function appMemory():Float
	{
		#if android
		if (pssWorks)
		{
			final kb = kbOf(readProc('/proc/self/smaps_rollup'), 'Pss:');
			if (kb > 0)
				return kb * 1024;
			pssWorks = false;
		}
		#end
		return debug.mem.GetTotalMemory.getCurrentRSS();
	}

	static var cachedName:Null<String>;
	static var cachedSystem:Null<String>;

	public static function deviceName():String
	{
		if (cachedName == null)
		{
			cachedName = 'Unknown';
			#if android
			try
			{
				cachedName = lime.system.JNI.createStaticMethod('com/sranaiko/device/Info', 'model', '()Ljava/lang/String;')();
			}
			catch (e:Dynamic)
				trace('could not read the device name: $e');
			#end
		}
		return cachedName;
	}

	public static function systemLabel():String
	{
		if (cachedSystem == null)
		{
			final bits = is32Bit ? '32-bit' : '64-bit';
			#if android
			var release = '';
			try
			{
				release = lime.system.JNI.createStaticMethod('com/sranaiko/device/Info', 'release', '()Ljava/lang/String;')();
			}
			catch (e:Dynamic)
				trace('could not read the android version: $e');
			cachedSystem = 'Android ' + release + ' - ' + bits;
			#else
			cachedSystem = lime.system.System.platformName + ' ' + lime.system.System.platformVersion + ' - ' + bits;
			#end
		}
		return cachedSystem;
	}

	public static function tightenMemory():Void
	{
		#if cpp
		final ram = totalRamMB();
		cpp.vm.Gc.setTargetFreeSpacePercentage(ram <= 3072 ? 15 : (ram <= 6144 ? 25 : 40));
		#end
	}

	public static function relaxMemory():Void
	{
		#if cpp
		cpp.vm.Gc.setTargetFreeSpacePercentage(100);
		#end
	}

	@:access(flixel.system.frontEnds.BitmapFrontEnd._cache)
	public static function memoryBreakdown():String
	{
		#if cpp
		final heap = cpp.vm.Gc.memInfo(cpp.vm.Gc.MEM_INFO_USAGE);
		var textures = 0;
		var texturePixels = 0.0;
		for (graphic in FlxG.bitmap._cache)
		{
			if (graphic == null)
				continue;
			textures++;
			texturePixels += graphic.width * graphic.height;
		}
		var sounds = 0;
		var soundBytes = 0.0;
		for (sound in Paths.currentTrackedSounds)
		{
			@:privateAccess final buffer = sound == null ? null : sound.__buffer;
			if (buffer == null || buffer.data == null)
				continue;
			sounds++;
			soundBytes += buffer.data.length;
		}
		return 'Heap: ' + MemoryUtil.formatMemory(heap) + '\nTextures: ' + textures + ' (' + MemoryUtil.formatMemory(texturePixels * 4) + ')\nAudio: ' + sounds + ' (' + MemoryUtil.formatMemory(soundBytes) + ')';
		#else
		return '';
		#end
	}
}
