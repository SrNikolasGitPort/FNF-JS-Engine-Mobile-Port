package mobile.backend;

import flixel.FlxG;
import lime.graphics.Image;

class MobileRecorder
{
	public static inline var VIDEO_BITRATE:Int = 8000000;

	final path:String;
	final width:Int;
	final height:Int;
	final fps:Int;

	#if android
	static final jBegin = lime.system.JNI.createStaticMethod('com/jsengine/mobile/render/Mp4Encoder', 'begin', '(Ljava/lang/String;IIII)Z');
	static final jFrame = lime.system.JNI.createStaticMethod('com/jsengine/mobile/render/Mp4Encoder', 'frame', '(Ljava/lang/String;I)Z');
	static final jFinish = lime.system.JNI.createStaticMethod('com/jsengine/mobile/render/Mp4Encoder', 'finish', '(Ljava/lang/String;Ljava/lang/String;II)Z');

	final tempDir:String;
	final pcm:sys.io.FileOutput;
	final audio:RenderAudio;
	var index:Int = 0;
	var lastMs:Float = Math.NaN;
	#elseif ios
	final audio:RenderAudio;
	var avi:AviWriter;
	var index:Int = 0;
	var lastMs:Float = Math.NaN;
	#else
	final avi:AviWriter;
	#end

	public function new(path:String, width:Int, height:Int, fps:Int)
	{
		this.path = path;
		this.width = width;
		this.height = height;
		this.fps = fps;

		#if android
		tempDir = StorageUtil.directory + 'render_tmp/';
		if (!sys.FileSystem.exists(tempDir))
			sys.FileSystem.createDirectory(tempDir);
		if (!jBegin(tempDir + 'video.mp4', width, height, fps, VIDEO_BITRATE))
			throw 'the phone could not start its video encoder';
		audio = new RenderAudio([PlayState.instance.inst, PlayState.instance.vocals, PlayState.instance.opponentVocals]);
		pcm = sys.io.File.write(tempDir + 'audio.pcm', true);
		#elseif ios
		audio = new RenderAudio([PlayState.instance.inst, PlayState.instance.vocals, PlayState.instance.opponentVocals]);
		final started = IosMp4.begin(cpp.ConstCharStar.fromString(path), width, height, fps, VIDEO_BITRATE, audio.empty ? 0 : 1) == 1;
		if (!started)
		{
			trace('The iPhone could not start the MP4 encoder, saving an .avi instead');
			avi = new AviWriter(StringTools.replace(path, '.mp4', '.avi'), width, height, fps);
		}
		#else
		avi = new AviWriter(path, width, height, fps);
		#end
	}

	public function addFrame(frame:Image):Void
	{
		if (frame.width != width || frame.height != height)
			return;

		#if android
		sys.io.File.saveBytes(tempDir + 'frame.rgba', frame.data.buffer);
		if (!jFrame(tempDir + 'frame.rgba', index))
			return;

		if (!audio.empty)
		{
			final now:Float = Conductor.songPosition;
			final from = Math.isNaN(lastMs) ? now : lastMs;
			final count = Math.round((index + 1) * RenderAudio.RATE / fps) - Math.round(index * RenderAudio.RATE / fps);
			pcm.write(audio.mix(from, now, count));
			lastMs = now;
		}
		index++;
		#elseif ios
		if (avi != null)
		{
			avi.addFrame(frame.encode(lime.graphics.ImageFileFormat.JPEG, ClientPrefs.quality));
			return;
		}

		if (!audio.empty)
		{
			final now:Float = Conductor.songPosition;
			final from = Math.isNaN(lastMs) ? now : lastMs;
			final count = Math.round((index + 1) * RenderAudio.RATE / fps) - Math.round(index * RenderAudio.RATE / fps);
			final sound = audio.mix(from, now, count);
			lastMs = now;
			IosMp4.audio(bytesOf(sound), sound.length);
		}
		if (IosMp4.frame(bytesOf(frame.data.buffer), index) == 1)
			index++;
		#else
		avi.addFrame(frame.encode(lime.graphics.ImageFileFormat.JPEG, ClientPrefs.quality));
		#end
	}

	public function close():Void
	{
		#if android
		pcm.close();
		final ok = jFinish(path, tempDir + 'audio.pcm', RenderAudio.RATE, 2);
		if (!ok)
			trace('Could not finish the video');
		for (file in ['audio.pcm', 'frame.rgba'])
			if (sys.FileSystem.exists(tempDir + file))
				sys.FileSystem.deleteFile(tempDir + file);
		#elseif ios
		if (avi != null)
			avi.close();
		else if (IosMp4.finish() != 1)
			trace('Could not finish the video');
		#else
		avi.close();
		#end
	}

	#if ios
	static inline function bytesOf(bytes:haxe.io.Bytes):cpp.RawConstPointer<cpp.UInt8>
		return cast cpp.Pointer.ofArray(bytes.getData()).raw;
	#end
}
