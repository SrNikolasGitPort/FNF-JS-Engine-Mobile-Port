package mobile.options;

import mobile.MobileControls;
import mobile.objects.Hitbox;
import options.BaseOptionsMenu;
import options.Option;

class MobileOptionsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Mobile Options';
		rpcTitle = 'Mobile Options Menu';

		var option:Option = new Option('Screen:', 'Ratio: the normal 16:9 picture, with black bars on wide phones.\nFull Screen: same picture and HUD, but the scenery fills the bars (no zoom, nothing cut).\nStretched: distorts the picture to fill the display.', 'mobileScaleMode', 'string',
			'Ratio', ['Ratio', 'Full Screen', 'Stretched']);
		option.onChange = function()
		{
			MobileControls.applyScaleMode();
			MobileControls.reload();
			refresh();
		};
		addOption(option);


		option = new Option('Pad Opacity', 'How visible the menu buttons (D-pad, A, B, X, Y...) are.\n0% = invisible but they still work.', 'mobilePadAlpha', 'percent', 0.6);
		option.scrollSpeed = 1;
		option.minValue = 0;
		option.maxValue = 1;
		option.changeValue = 0.05;
		option.decimals = 2;
		option.onChange = refresh;
		addOption(option);

		option = new Option('Hitbox Opacity', 'How visible the four lanes are while playing.\n0% = invisible but they still work.', 'hitboxAlpha', 'percent', 0.35);
		option.scrollSpeed = 1;
		option.minValue = 0;
		option.maxValue = 1;
		option.changeValue = 0.05;
		option.decimals = 2;
		option.onChange = refresh;
		addOption(option);

		option = new Option('Hitbox Position:', 'Full uses the whole screen height, Bottom only the lower part (fewer accidental taps).\nIgnored when you use Extra Buttons.', 'hitboxPosition',
			'string', 'Full', ['Full', 'Bottom']);
		addOption(option);

		option = new Option('Hide Hitbox Hints', 'Never draws the lanes while playing (not even when you touch them).\nThey still work, you just play on the note strums.', 'hideHitboxHints',
			'bool', false);
		addOption(option);

		option = new Option('Hide Pause Button', 'Takes the pause button off the screen during songs.\nYou can still pause with the Back button or gesture of your phone.', 'hidePauseButton',
			'bool', false);
		addOption(option);

		option = new Option('Extra Buttons:', 'Flat buttons next to the lanes, for mods that need keys like Space.\nThe lanes get smaller to make room for them.', 'extraButtons', 'int', 0);
		option.minValue = 0;
		option.maxValue = 4;
		option.changeValue = 1;
		addOption(option);

		option = new Option('Extra Buttons Position:', 'Bottom: a row under the lanes. Top: a row above them.\nMiddle: a fifth column between the lanes, like 5K.', 'extraPosition',
			'string', 'Bottom', ['Bottom', 'Top', 'Middle']);
		addOption(option);

		for (i in 1...5)
		{
			option = new Option('Extra Button $i Key:', 'The key that extra button $i presses.', 'extraKey$i', 'string', Reflect.field(ClientPrefs, 'extraKey$i'), Hitbox.KEY_NAMES);
			addOption(option);
		}

		option = new Option('Allow Phone Screensaver', 'If checked, the phone may go to sleep while the game is idle\n(the time depends on your phone settings).', 'screensaver', 'bool', false);
		option.onChange = mobile.backend.ScreenTimeout.apply;
		addOption(option);

		option = new Option('Chart Editor in Pause', 'Adds a Chart Editor button to the pause menu, so you can open the chart of the song you are playing.', 'chartEditorInPause', 'bool', false);
		addOption(option);

		option = new Option('Voice Load Log', 'Only for testing, meant for the Main Porter.\nShows on screen, when a song starts, how the opponent voice was loaded.\nLeave it off.', 'voiceLog', 'bool', false);
		addOption(option);

		option = new Option('FPS Info Size', 'How big the FPS counter and its info are.\nIt follows the size of your screen, so 100% looks the same on every phone.', 'fpsInfoSize', 'int', 100);
		option.minValue = 50;
		option.maxValue = 250;
		option.changeValue = 10;
		option.scrollSpeed = 60;
		option.displayFormat = '%v%';
		option.onChange = refreshFps;
		addOption(option);

		option = new Option('Show Device Info', 'Adds your device name, Android version and 32/64 bits under the FPS counter.', 'showDeviceInfo', 'bool', false);
		option.onChange = refreshFps;
		addOption(option);

		super();
	}

	function refreshFps():Void
	{
		if (Main.fpsVar == null)
			return;
		Main.fpsVar.fit();
		Main.fpsVar.updateText();
	}

	function refresh():Void
	{
		if (MobileControls.instance != null)
			MobileControls.instance.refresh();
	}
}
