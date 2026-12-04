package;

import flixel.input.keyboard.FlxKey;

class StartupState extends MusicBeatState
{
	var logo:FlxSprite;
	var skipTxt:FlxText;

	var maxIntros:Int = 7;

	var canChristmas = false;
	var canAutism = false;

	private var vidSprite:VideoSprite = null;

	// true once we are on our way to the title screen, so nothing can switch the state twice
	var leaving:Bool = false;
	var introTimer:FlxTimer;
	var age:Float = 0;

	// Single exit of the intro (end of the animation, end of the video, a tap or ENTER).
	// Without this a tap could start a second switch, and the old video callbacks started yet another one.
	function goToTitle():Void
	{
		if (leaving)
			return;
		leaving = true;

		if (introTimer != null)
			introTimer.cancel();
		if (logo != null)
			FlxTween.cancelTweensOf(logo);
		if (vidSprite != null)
		{
			vidSprite.finishCallback = null;
			vidSprite.onSkip = null;
		}
		// the startup jingle must not keep playing over the title music
		for (sound in FlxG.sound.list)
			if (sound != null && sound != FlxG.sound.music)
				sound.stop();

		FlxG.switchState(TitleState.new);
	}
	private function startVideo(name:String, ?library:String = null, ?callback:Void->Void = null, canSkip:Bool = true, loop:Bool = false, playOnLoad:Bool = true)
	{
		#if VIDEOS_ALLOWED
		var foundFile:Bool = false;
		var fileName:String = Paths.video(name, library);

		#if sys
		if (FileSystem.exists(fileName))
		#else
		if (OpenFlAssets.exists(fileName))
		#end
		foundFile = true;

		if (foundFile)
		{
			vidSprite = new VideoSprite(fileName, false, canSkip, loop);

			// Finish callback
			vidSprite.finishCallback = (callback != null) ? callback.bind() : goToTitle;
			vidSprite.onSkip = (callback != null) ? callback.bind() : goToTitle;
			insert(0, vidSprite);

			if (playOnLoad)
				vidSprite.videoSprite.play();
			return vidSprite;
		}
		else {
			FlxG.log.error("Video not found: " + fileName);
			new FlxTimer().start(0.1, function(tmr:FlxTimer) {
				if (!leaving)
					doIntro();
			});
		}
		#else
		FlxG.log.warn('Platform not supported!');
		new FlxTimer().start(0.1, function(tmr:FlxTimer) {
			if (!leaving)
				doIntro();
		});
		#end
		return null;
	}

	override public function create():Void
	{
		#if mobile
		mobilePadMode = NONE; // tap anywhere to skip
		#end
		if (DateUtils.isChristmas()) //Only triggers if the date is between 12/16 and 12/31
		{
			canChristmas = true;
			maxIntros += 1; //JOLLY SANTA!!!
		}
		else if (DateUtils.isAprilFools()) // funny
		{
			canAutism = true;
			maxIntros += 1; //autism!!!!!!!!!!!!!!!!!!!!!!oubgrebiugerbiuegrs
			// burger
		}
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		logo = new FlxSprite().loadGraphic(Paths.image('sillyLogo', 'splash'));
		logo.scrollFactor.set();
		logo.screenCenter();
		logo.alpha = 0;
		logo.active = true;
		add(logo);

		skipTxt = new FlxText(16, FlxG.height, 0, #if mobile 'Tap To Skip' #else 'Press ENTER To Skip' #end, 16);
		// Comic Sans does not exist on phones, the default font would be used there
		skipTxt.setFormat(#if mobile Paths.font('vcr.ttf') #else "Comic Sans MS Bold" #end, 18, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
		skipTxt.borderSize = 1.5;
		skipTxt.antialiasing = true;
		skipTxt.scrollFactor.set();
		skipTxt.alpha = 0;
		skipTxt.y -= skipTxt.height + 12;
		if (vidSprite != null)
			insert(1, skipTxt);
		else
			add(skipTxt);

		FlxTween.tween(skipTxt, {alpha: 1}, 1);

		introTimer = new FlxTimer().start(0.1, function(tmr:FlxTimer) {
			if (!leaving)
				doIntro();
		});

		super.create();
	}

	function onIntroDone(?fadeDelay:Float = 0) {
		if (leaving)
			return;
		FlxTween.tween(logo, {alpha: 0}, 1, {
			startDelay: fadeDelay,
			ease: FlxEase.linear,
			onComplete: function(_) {
				goToTitle();
			}
		});
	}

	function doIntro() {
		#if debug // for testing purposes
			startVideo('broCopiedDenpa', 'splash');
		#else
		final debugShit = false;
		final theIntro:Int = FlxG.random.int(0, maxIntros);
		if (debugShit)
			startVideo('bambiStartup', 'splash'); // shit was crashing & I don't feel like making debug builds :P
		else
		{
			switch (theIntro) {
				case 0:
					FlxG.sound.play(Paths.sound('startup', 'splash'));
					logo.scale.set(0.1,0.1);
					logo.updateHitbox();
					logo.screenCenter();
					FlxTween.tween(logo, {alpha: 1, "scale.x": 1, "scale.y": 1}, 0.95, {ease: FlxEase.expoOut, onComplete: _ -> onIntroDone()});
				case 1:
					FlxG.sound.play(Paths.sound('startup', 'splash'));
					FlxG.sound.play(Paths.sound('FIREINTHEHOLE', 'splash'));
					logo.loadGraphic(Paths.image('lobotomy', 'splash'));
					logo.scale.set(0.1,0.1);
					logo.updateHitbox();
					logo.screenCenter();
					FlxTween.tween(logo, {alpha: 1, "scale.x": 1, "scale.y": 1}, 1.35, {ease: FlxEase.expoOut, onComplete: _ -> onIntroDone()});
				case 2:
					FlxG.sound.play(Paths.sound('screwedEngine', 'splash'));
					logo.loadGraphic(Paths.image('ScrewedLogo', 'splash'));
					logo.scale.set(0.1,0.1);
					logo.updateHitbox();
					logo.screenCenter();
					FlxTween.tween(logo, {alpha: 1, "scale.x": 1, "scale.y": 1}, 1.35, {ease: FlxEase.expoOut, onComplete: _ -> onIntroDone(0.6)});
				case 3:
					// secret muaahahhahhahaahha
					FlxG.sound.play(Paths.sound('tada', 'splash'));
					logo.loadGraphic(Paths.image('JavaScriptLogo', 'splash'));
					logo.scale.set(0.1,0.1);
					logo.updateHitbox();
					logo.screenCenter();
					FlxTween.tween(logo, {alpha: 1, "scale.x": 1, "scale.y": 1}, 1.35, {ease: FlxEase.expoOut, onComplete: _ -> onIntroDone(0.6)});
				case 4:
					startVideo('bambiStartup', 'splash');
				case 5:
					startVideo('broCopiedDenpa', 'splash');
				case 6:
					if (canChristmas)
					{
						FlxG.sound.play(Paths.sound('JollySanta', 'splash'));
						logo.loadGraphic(Paths.image('JollySantaLogo', 'splash'));
						logo.scale.set(0.1,0.1);
						logo.updateHitbox();
						logo.screenCenter();
						FlxTween.tween(logo, {alpha: 1, "scale.x": 1, "scale.y": 1}, 2, {ease: FlxEase.expoOut, onComplete: _ -> onIntroDone(1.5)});
					}
					else
						doIntro();

				case 7:
					if (canAutism)
					{
						FlxG.sound.play(Paths.sound('aprilFools', 'splash'));
						logo.loadGraphic(Paths.image('autism', 'splash'));
						logo.scale.set(0.1,0.1);
						logo.updateHitbox();
						logo.screenCenter();
						FlxTween.tween(logo, {alpha: 1, "scale.x": 1, "scale.y": 1}, 0.95, {ease: FlxEase.linear, onComplete: _ -> onIntroDone()});
					}
					else
						doIntro();

			}
		}
		#end
	}

	override function update(elapsed:Float)
	{
		age += elapsed;
		// The tap that closed the storage permission screen could still be seen here, so the first
		// moments ignore the touch. ENTER always works.
		final tapped = #if mobile (age > 0.6 && (FlxG.touches.justStarted().length > 0 || controls.BACK)) #else false #end;
		if (FlxG.keys.justPressed.ENTER || tapped)
			goToTitle();
		super.update(elapsed);
	}
}
