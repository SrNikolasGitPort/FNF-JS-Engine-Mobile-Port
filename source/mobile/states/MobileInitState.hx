package mobile.states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import mobile.backend.AssetExtractor;
import mobile.backend.StorageUtil;

class MobileInitState extends FlxState
{
	var extractor:AssetExtractor;
	var bar:FlxSprite;
	var barBack:FlxSprite;
	var title:FlxText;
	var info:FlxText;
	var counter:FlxText;
	var current:FlxText;
	var log:FlxText;
	var skipFrames:Int = 2;
	var waitingForAccess:Bool = false;
	var failed:Bool = false;
	var accessTimer:Float = 0;
	var asked:Bool = false;

	override function create():Void
	{
		super.create();
		FlxG.autoPause = false;
		bgColor = 0xFF101018;

		waitingForAccess = !StorageUtil.hasAccess();
		if (!waitingForAccess)
			StorageUtil.setup(true);

		if (!waitingForAccess && !AssetExtractor.needed())
		{
			FlxG.switchState(() -> new InitState());
			return;
		}

		if (!waitingForAccess)
			extractor = new AssetExtractor();

		title = new FlxText(0, 70, FlxG.width, waitingForAccess ? "Storage access needed" : "Preparing game files", 40);
		title.alignment = CENTER;
		add(title);

		info = new FlxText(60, 150, FlxG.width - 120, waitingForAccess ? "The game keeps its files in the\n.JSEMobile folder (assets and mods).\nAllow access to files, then come back.\n\nTap the screen to open the permission screen again." : "This only happens the first time\n(and after an update).", 24);
		info.alignment = CENTER;
		info.color = 0xFFAAAAAA;
		add(info);

		barBack = new FlxSprite((FlxG.width - 760) / 2, 340).makeGraphic(760, 28, 0xFF2A2A38);
		add(barBack);
		bar = new FlxSprite(barBack.x, barBack.y).makeGraphic(760, 28, 0xFF5CE08A);
		bar.origin.set(0, 0);
		bar.scale.x = 0;
		add(bar);

		counter = new FlxText(0, 380, FlxG.width, '', 22);
		counter.alignment = CENTER;
		counter.color = 0xFFCCCCCC;
		add(counter);

		current = new FlxText(60, 420, FlxG.width - 120, '', 24);
		current.alignment = CENTER;
		add(current);

		log = new FlxText(120, 480, FlxG.width - 240, '', 18);
		log.color = 0xFF8A8AA0;
		add(log);
	}

	static function shorten(text:String, max:Int = 64):String
		return text.length <= max ? text : '...' + text.substr(text.length - max + 3);

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (waitingForAccess)
		{
			accessTimer += elapsed;
			if (!asked && accessTimer > 0.5)
			{
				asked = true;
				StorageUtil.requestAccess();
			}
			else if (FlxG.mouse.justPressed || FlxG.touches.justStarted().length > 0)
				StorageUtil.requestAccess();

			if (asked && accessTimer > 1 && StorageUtil.hasAccess())
			{
				waitingForAccess = false;
				StorageUtil.setup(true);
				if (!AssetExtractor.needed())
				{
					FlxG.switchState(() -> new InitState());
					return;
				}
				extractor = new AssetExtractor();
				title.text = "Preparing game files";
				info.text = "This only happens the first time\n(and after an update).";
			}
			return;
		}

		if (extractor == null)
		{
			if (failed && FlxG.touches.justStarted().length > 0)
				FlxG.switchState(() -> new MobileInitState());
			return;
		}

		if (skipFrames > 0)
		{
			skipFrames--;
			return;
		}

		extractor.step();

		final progress = extractor.total == 0 ? 1.0 : extractor.done / extractor.total;
		bar.scale.x = progress;
		title.text = 'Preparing game files  ${Std.int(progress * 100)}%';
		counter.text = '${extractor.done} of ${extractor.total} files  -  ${AssetExtractor.formatSize(Std.int(extractor.bytesDone))}';
		current.text = '${extractor.currentKind}: ${shorten(extractor.currentFile)}';
		log.text = extractor.recent.map(line -> shorten(line, 80)).join('\n');

		if (extractor.error != null)
		{
			title.text = "Something went wrong";
			title.color = FlxColor.RED;
			info.text = extractor.error + '\n\nTap the screen to try again.';
			info.color = FlxColor.WHITE;
			failed = true;
			extractor = null;
		}
		else if (extractor.finished)
		{
			extractor = null;
			FlxG.switchState(() -> new InitState());
		}
	}
}
