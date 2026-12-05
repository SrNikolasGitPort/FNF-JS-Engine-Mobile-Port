package mobile.backend;

import flixel.FlxG;
import lime.graphics.Image;

// Where the frames of Render Mode go on a phone: a hardware encoded mp4 with sound on Android,
// a Motion JPEG avi (no sound) on iOS.
class MobileRecorder
{
	public static inline var VIDEO_BITRATE:Int = 8000000;

	final path:String;
	final width:Int;
	final height:Int;
	final fps:Int;

	#if android
	static final jBegin = lime.system.JNI.createStaticMethod('com/sranaiko/render/Mp4Encoder', 'begin', '(Ljava/lang/String;IIII)Z');
	static final jFrame = lime.system.JNI.createStaticMethod('com/sranaiko/render/Mp4Encoder', 'frame', '(Ljava/lang/String;I)Z');
	static final jFinish = lime.system.JNI.createStaticMethod('com/sranaiko/render/Mp4Encoder', 'finish', '(Ljava/lang/String;Ljava/lang/String;II)Z');

	final tempDir:String;
	final pcm:sys.io.FileOutput;
	final audio:RenderAudio;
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
		audio = new RenderAudio([FlxG.sound.music, PlayState.instance.vocals, PlayState.instance.opponentVocals]);
		pcm = sys.io.File.write(tempDir + 'audio.pcm', true);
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
		#else
		avi.close();
		#end
	}
}
