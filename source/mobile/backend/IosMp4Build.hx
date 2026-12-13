package mobile.backend;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;

class IosMp4Build
{
	public static function build():Array<Field>
	{
		final dir = haxe.io.Path.directory(sys.FileSystem.absolutePath(Context.resolvePath('mobile/backend/ios/build.xml'))).split('\\').join('/');
		Context.getLocalClass().get().meta.add(':buildXml', [macro $v{'<include name="' + dir + '/build.xml" />'}], Context.currentPos());
		return null;
	}
}
#end
