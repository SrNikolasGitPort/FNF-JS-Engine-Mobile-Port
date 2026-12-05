package mobile.backend;

import haxe.io.Path;
#if sys
import sys.FileSystem;
#end

class StorageUtil
{
	public static inline var FOLDER_NAME:String = '.JSEMobile';

	public static var directory(default, null):String = '';

	public static function init():Void
	{
		#if ios
		setup(true);
		#end
		#if android
		setup(hasAccess());
		#end
	}

	public static function renderDirectory():String
	{
		#if android
		return hasAccess() ? '/storage/emulated/0/Movies/JS Engine/' : directory + 'renders/';
		#else
		return directory + 'renders/';
		#end
	}

	public static function hasAccess():Bool
	{
		#if android
		try
		{
			if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R)
				return android.os.Environment.isExternalStorageManager();
			return android.Permissions.getGrantedPermissions().contains('android.permission.WRITE_EXTERNAL_STORAGE');
		}
		catch (e) {}
		return false;
		#else
		return true;
		#end
	}

	public static function requestAccess():Void
	{
		#if android
		try
		{
			if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R)
				android.Settings.requestSetting('MANAGE_APP_ALL_FILES_ACCESS_PERMISSION');
			else
				android.Permissions.requestPermissions(['READ_EXTERNAL_STORAGE', 'WRITE_EXTERNAL_STORAGE']);
		}
		catch (e) {}
		#end
	}

	public static function setup(shared:Bool):Void
	{
		#if ios
		directory = Path.addTrailingSlash(Path.addTrailingSlash(lime.system.System.documentsDirectory) + 'JSEMobile');
		for (folder in [directory, directory + 'mods', directory + 'crash'])
			if (!FileSystem.exists(folder))
				try FileSystem.createDirectory(folder) catch (e) {}
		try Sys.setCwd(directory) catch (e) {}
		#end
		#if android
		directory = '';
		if (shared)
		{
			try
			{
				final root = android.os.Environment.getExternalStorageDirectory();
				if (root != null && root != '')
				{
					final dir = Path.addTrailingSlash(Path.addTrailingSlash(root) + FOLDER_NAME);
					if (!FileSystem.exists(dir))
						FileSystem.createDirectory(dir);
					if (FileSystem.isDirectory(dir))
						directory = dir;
				}
			}
			catch (e) {}
		}
		if (directory == '')
			directory = fallback();

		for (folder in [directory, directory + 'mods', directory + 'crash'])
			if (!FileSystem.exists(folder))
				try FileSystem.createDirectory(folder) catch (e) {}
		try Sys.setCwd(directory) catch (e) {}
		#end
	}

	#if android
	static function fallback():String
	{
		var dir:String = null;
		try
		{
			dir = android.content.Context.getExternalFilesDir(null);
		}
		catch (e) {}

		if (dir == null || dir == '')
		{
			try
			{
				dir = android.content.Context.getFilesDir();
			}
			catch (e) {}
		}
		if (dir == null || dir == '')
			dir = lime.system.System.applicationStorageDirectory;

		return Path.addTrailingSlash(dir);
	}
	#end
}
