package mobile.backend;

#if (android && cpp)
@:cppFileCode('
#include <stdio.h>
#include <stdint.h>
#include <sys/types.h>

#if defined(__ANDROID_API__) && __ANDROID_API__ < 24 && !defined(__LP64__)
extern "C" {
int fseeko64(FILE* file, off64_t offset, int whence) { return fseek(file, (long)offset, whence); }
off64_t ftello64(FILE* file) { return (off64_t)ftell(file); }
}
#endif
')
@:keep
#end
class AndroidLibcShims
{
	public static function init():Void {}
}
