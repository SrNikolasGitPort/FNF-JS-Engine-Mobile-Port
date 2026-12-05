package debug.mem;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;

class MemBuild
{
	public static function build():Array<Field>
	{
		final dir = haxe.io.Path.directory(sys.FileSystem.absolutePath(Context.resolvePath('debug/mem/build.xml'))).split('\\').join('/');
		Context.getLocalClass().get().meta.add(':buildXml', [macro $v{'<include name="' + dir + '/build.xml" />'}], Context.currentPos());
		return null;
	}
}
#end
