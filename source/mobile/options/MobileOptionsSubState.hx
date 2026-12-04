package mobile.options;

import mobile.MobileControls;
import mobile.objects.Hitbox;
import options.BaseOptionsMenu;
import options.Option;

// "Mobile Options": everything about the touch controls.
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

		super();
	}

	function refresh():Void
	{
		if (MobileControls.instance != null)
			MobileControls.instance.refresh();
	}
}
