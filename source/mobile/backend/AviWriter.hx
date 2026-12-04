package mobile.backend;

import haxe.io.Bytes;
import sys.io.File;
import sys.io.FileOutput;

// Writes a Motion JPEG .avi one frame at a time.
//
// Render Mode on a phone cannot pipe frames to FFmpeg (there is no ffmpeg there), so each frame is
// compressed to a JPEG and put straight into an AVI. Players like VLC and MX Player open it, and so
// does FFmpeg if the file has to be converted to MP4 later.
//
// The sizes in the header are not known until the last frame, so they are patched in close().
class AviWriter
{
	static inline var HEADER_SIZE:Int = 12 + 12 + 8 + 56 + 12 + 8 + 56 + 8 + 40 + 12;

	final out:FileOutput;
	final width:Int;
	final height:Int;
	final fps:Int;
	final sizes:Array<Int> = [];
	var bytesWritten:Int = 0;
	var largestFrame:Int = 0;
	var closed:Bool = false;

	public var frames(get, never):Int;

	inline function get_frames():Int
		return sizes.length;

	public function new(path:String, width:Int, height:Int, fps:Int)
	{
		this.width = width;
		this.height = height;
		this.fps = fps;
		out = File.write(path, true);
		out.write(header());
	}

	public function addFrame(jpeg:Bytes):Void
	{
		if (closed)
			return;
		out.writeString('00dc');
		out.writeInt32(jpeg.length);
		out.write(jpeg);
		final pad = jpeg.length & 1;
		if (pad == 1)
			out.writeByte(0);
		sizes.push(jpeg.length);
		bytesWritten += 8 + jpeg.length + pad;
		if (jpeg.length > largestFrame)
			largestFrame = jpeg.length;
	}

	public function close():Void
	{
		if (closed)
			return;
		closed = true;

		// the index: where every frame is, counted from the 'movi' tag
		out.writeString('idx1');
		out.writeInt32(sizes.length * 16);
		var offset = 4;
		for (size in sizes)
		{
			out.writeString('00dc');
			out.writeInt32(0x10); // key frame
			out.writeInt32(offset);
			out.writeInt32(size);
			offset += 8 + size + (size & 1);
		}
		final fileSize = HEADER_SIZE + bytesWritten + 8 + sizes.length * 16;

		// patch what was unknown at the start
		out.seek(4, SeekBegin);
		out.writeInt32(fileSize - 8);
		out.seek(48, SeekBegin); // avih: total frames
		out.writeInt32(sizes.length);
		out.seek(140, SeekBegin); // strh: length
		out.writeInt32(sizes.length);
		out.seek(216, SeekBegin); // size of the movi list
		out.writeInt32(4 + bytesWritten);
		out.close();
	}

	function header():Bytes
	{
		final b = new haxe.io.BytesOutput();
		final strlSize = 4 + (8 + 56) + (8 + 40);
		final hdrlSize = 4 + (8 + 56) + (8 + strlSize);

		b.writeString('RIFF');
		b.writeInt32(0); // patched in close()
		b.writeString('AVI ');

		b.writeString('LIST');
		b.writeInt32(hdrlSize);
		b.writeString('hdrl');

		// main header
		b.writeString('avih');
		b.writeInt32(56);
		b.writeInt32(Std.int(1000000 / fps)); // microseconds per frame
		b.writeInt32(0); // max bytes per second
		b.writeInt32(0);
		b.writeInt32(0x10); // has an index
		b.writeInt32(0); // total frames, patched in close()
		b.writeInt32(0);
		b.writeInt32(1); // one stream
		b.writeInt32(0x100000);
		b.writeInt32(width);
		b.writeInt32(height);
		for (i in 0...4)
			b.writeInt32(0);

		// the video stream
		b.writeString('LIST');
		b.writeInt32(strlSize);
		b.writeString('strl');

		b.writeString('strh');
		b.writeInt32(56);
		b.writeString('vids');
		b.writeString('MJPG');
		b.writeInt32(0);
		b.writeInt32(0); // priority + language
		b.writeInt32(0);
		b.writeInt32(1); // scale
		b.writeInt32(fps); // rate
		b.writeInt32(0);
		b.writeInt32(0); // length, patched in close()
		b.writeInt32(0x100000);
		b.writeInt32(-1); // quality
		b.writeInt32(0);
		b.writeInt16(0);
		b.writeInt16(0);
		b.writeInt16(width);
		b.writeInt16(height);

		b.writeString('strf');
		b.writeInt32(40);
		b.writeInt32(40);
		b.writeInt32(width);
		b.writeInt32(height);
		b.writeInt16(1);
		b.writeInt16(24);
		b.writeString('MJPG');
		b.writeInt32(width * height * 3);
		for (i in 0...4)
			b.writeInt32(0);

		b.writeString('LIST');
		b.writeInt32(0); // size of the frames, patched in close()
		b.writeString('movi');
		return b.getBytes();
	}
}
