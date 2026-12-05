package mobile.backend;

import flixel.system.FlxSound;
import haxe.io.Bytes;

typedef Source =
{
	var data:Bytes;
	var channels:Int;
	var rate:Int;
	var frames:Int;
}

// Builds the sound of a rendered video from the song files (Inst + Voices), since the game itself plays them muted while rendering.
class RenderAudio
{
	public static inline var RATE:Int = 44100;

	final sources:Array<Source> = [];

	public var empty(get, never):Bool;

	inline function get_empty():Bool
		return sources.length == 0;

	public function new(sounds:Array<FlxSound>)
	{
		for (sound in sounds)
		{
			if (sound == null)
				continue;
			@:privateAccess final snd = sound._sound;
			if (snd == null)
				continue;
			@:privateAccess final buffer = snd.__buffer;
			if (buffer == null || buffer.data == null || buffer.bitsPerSample != 16 || buffer.channels < 1)
				continue;
			final bytes = buffer.data.buffer;
			sources.push({
				data: bytes,
				channels: buffer.channels,
				rate: buffer.sampleRate,
				frames: Std.int(bytes.length / (2 * buffer.channels))
			});
		}
	}

	inline function sample(src:Source, frame:Int, channel:Int):Int
	{
		final v = src.data.getUInt16((frame * src.channels + (channel < src.channels ? channel : 0)) * 2);
		return v >= 0x8000 ? v - 0x10000 : v;
	}

	// count stereo frames covering the song time from fromMs to toMs
	public function mix(fromMs:Float, toMs:Float, count:Int):Bytes
	{
		final out = Bytes.alloc(count * 4);
		for (j in 0...count)
		{
			final t = fromMs + (toMs - fromMs) * j / count;
			var left = 0.0;
			var right = 0.0;
			if (t >= 0)
				for (src in sources)
				{
					final pos = t * src.rate / 1000;
					final i = Std.int(pos);
					if (i >= src.frames - 1)
						continue;
					final f = pos - i;
					left += sample(src, i, 0) * (1 - f) + sample(src, i + 1, 0) * f;
					right += sample(src, i, 1) * (1 - f) + sample(src, i + 1, 1) * f;
				}
			out.setUInt16(j * 4, Std.int(Math.max(-32768, Math.min(32767, left))) & 0xFFFF);
			out.setUInt16(j * 4 + 2, Std.int(Math.max(-32768, Math.min(32767, right))) & 0xFFFF);
		}
		return out;
	}
}
