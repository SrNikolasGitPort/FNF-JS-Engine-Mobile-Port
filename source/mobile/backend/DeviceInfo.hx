package mobile.backend;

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

	public static function totalRamMB():Int
	{
		#if android
		try
		{
			for (line in sys.io.File.getContent('/proc/meminfo').split('\n'))
				if (StringTools.startsWith(line, 'MemTotal:'))
				{
					final parts = line.split(' ').filter(part -> part != '');
					return Std.int(Std.parseInt(parts[1]) / 1024);
				}
		}
		catch (e:Dynamic)
			trace('could not read the total memory: $e');
		#end
		return 4096;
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
}
