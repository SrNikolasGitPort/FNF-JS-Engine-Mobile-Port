package mobile.backend;

#if ios
@:build(mobile.backend.IosMp4Build.build())
@:include("srmp4.h")
extern class IosMp4
{
	@:native("srMp4Begin")
	static function begin(path:cpp.ConstCharStar, width:Int, height:Int, fps:Int, bitrate:Int, withAudio:Int):Int;

	@:native("srMp4Frame")
	static function frame(rgba:cpp.RawConstPointer<cpp.UInt8>, index:Int):Int;

	@:native("srMp4Audio")
	static function audio(pcm:cpp.RawConstPointer<cpp.UInt8>, bytes:Int):Int;

	@:native("srMp4Finish")
	static function finish():Int;
}
#end
