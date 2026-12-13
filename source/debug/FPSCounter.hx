package debug;

import debug.mem.GetTotalMemory;
import lime.system.System as LimeSystem;
import openfl.events.Event;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

class FPSCounter extends TextField
{
  public var currentFPS(default, null):Float;

  var lastText:String = "";
  var outlineDirty:Bool = true;
  var _outlineTimer:Float = 0;

  /*
   * The current memory usage (WARNING: This might NOT your total memory usage, rather it might show the garbage collector memory if you aren't running on a C++ platform.)
   */
  public var memory(get, never):Float;

  inline function get_memory():Float
  {
    #if mobile
    return mobile.backend.DeviceInfo.appMemory();
    #else
    return GetTotalMemory.getCurrentRSS();
    #end
  }

  var mempeak(get, never):Float;

  var peakSeen:Float = 0;

  inline function get_mempeak():Float
  {
    #if mobile
    return peakSeen;
    #else
    return GetTotalMemory.getPeakRSS();
    #end
  }

  private var _framesPassed:Int = 0;
  private var _updateClock:Float = 0;
  private var _previousTime:Float = 0;

  public var align(default, set):TextFormatAlign;

  public function new(x:Float = 10, y:Float = 10, color:Int = 0x00000000)
  {
    super();

    this.x = x;
    this.y = y;

    currentFPS = 0;
    selectable = false;
    mouseEnabled = false;
    defaultTextFormat = new TextFormat("VCR OSD Mono", 14, color);
    autoSize = LEFT;
    multiline = true;
    text = "FPS: ";

    _previousTime = Main.getTime();

    FlxG.signals.gameResized.add(function(w, h) {
      align = align;
    });

    addEventListener(Event.ADDED_TO_STAGE, (e:Event) -> {
      if (align == null) align = LEFT;
    });

    addEventListener(Event.ENTER_FRAME, onEnterFrame);
  }

  var timeColor:Float = 0.0;
  var _lastRainbowPhase:Float = -1.0;

  var fpsMultiplier:Float = 1.0;
  var deltaTimeout:Float = 0.0;

  public var timeoutDelay:Float = 50;

  var now:Float = 0;

  // Event Handlers
  private function onEnterFrame(e:Event):Void
  {
    if (!ClientPrefs.showFPS) return;

    final now = Main.getTime();
    final deltaTime = Math.max(now - _previousTime, 0);
    _previousTime = now;

    _framesPassed++;
    _updateClock += deltaTime;

    if (_updateClock >= 1000)
    {
      var multiplier:Float = 1.0;

      if (Std.isOfType(FlxG.state, PlayState) && !PlayState.instance.trollingMode)
      {
        try
        {
          multiplier = PlayState.instance.playbackRate;
        }
        catch (e:Dynamic)
          multiplier = 1.0;
      }

      currentFPS = (_framesPassed / multiplier);
      currentFPS = Math.min(currentFPS, FlxG.drawFramerate);

      updateText();

      _framesPassed = 0;
      _updateClock = 0;
    }

    updateColors();
  }

  public dynamic function updateColors():Void
  {
    if (ClientPrefs.ffmpegMode) return;

    if (ClientPrefs.rainbowFPS)
    {
      timeColor = (timeColor % 360.0) + (1.0 / (ClientPrefs.framerate / 120));
      if (timeColor != _lastRainbowPhase)
      {
        _lastRainbowPhase = timeColor;
        var newColor:Int = FlxColor.fromHSB(timeColor, 1, 1);
        if (newColor != textColor) textColor = newColor;
      }
    } else
    {
      var newColor:Int = textColor;
      if (currentFPS <= ClientPrefs.framerate / 4) newColor = 0xFFFF0000;
      else if (currentFPS <= ClientPrefs.framerate / 3) newColor = 0xFFFF8000;
      else if (currentFPS <= ClientPrefs.framerate / 2) newColor = 0xFFFFFF00;
      else newColor = 0xFFFFFFFF;

      if (newColor != textColor) textColor = newColor;
    }
  }

  public dynamic function updateText():Void // so people can override it in hscript
  {
    var out = "FPS: " + (ClientPrefs.ffmpegMode ? ClientPrefs.targetFPS : Math.round(currentFPS));
    if (ClientPrefs.ffmpegMode) out += " (Rendering Mode)";

    if (ClientPrefs.showRamUsage)
    {
      final used = memory;
      #if mobile
      if (used > peakSeen) peakSeen = used;
      #end
      out += "\nMemory: " + MemoryUtil.formatMemory(used) + (ClientPrefs.showMaxRamUsage ? " / " + MemoryUtil.formatMemory(mempeak) : "");
    }
    #if mobile
    if (ClientPrefs.showDeviceInfo)
      out += "\n" + mobile.backend.DeviceInfo.deviceName() + "\n" + mobile.backend.DeviceInfo.systemLabel();
    #end
    if (ClientPrefs.debugInfo)
    {
      #if mobile
      out += '\n' + mobile.backend.DeviceInfo.memoryBreakdown();
      #end
      out += '\nCurrent state: ${Type.getClassName(Type.getClass(FlxG.state))}';
      if (FlxG.state.subState != null) out += '\nCurrent substate: ${Type.getClassName(Type.getClass(FlxG.state.subState))}';
      if (LimeSystem.platformName == LimeSystem.platformVersion
        || LimeSystem.platformVersion == null) out += '\nOS: ${LimeSystem.platformName}' #if cpp + ' ${PlatformUtil.getArch()}' #end;
      else
        out += '\nOS: ${LimeSystem.platformName}' #if cpp + ' ${PlatformUtil.getArch()}' #end + ' - ${LimeSystem.platformVersion}';

      out += '\nVersion: ${MainMenuState.psychEngineJSVersion}' #if commit + '(Commit ${MainMenuState.gitCommit})' #end;
    }

    if (out != lastText)
    {
      lastText = out;
      text = out;
    }
  }

  @:noCompletion
  private function set_align(val)
  {
    align = defaultTextFormat.align = switch (val)
    {
      default:
        this.x = 10;
        autoSize = LEFT;
        LEFT;

      case CENTER:
        this.x = (this.stage.stageWidth - this.textWidth) * 0.5;
        autoSize = CENTER;
        CENTER;

      case RIGHT:
        this.x = (this.stage.stageWidth - this.textWidth) - 10;
        autoSize = RIGHT;
        RIGHT;
    }
    fit();
    return align;
  }

  var sizeNow:Int = 0;

  /**
   * Phones: the text is kept after the black bars (never over them), away from the very corner, and its size follows the
   * height of the screen times the "FPS Info Size" option, so it reads the same on every phone.
   */
  public function fit():Void
  {
    #if mobile
    if (stage == null || FlxG.game == null) return;
    final size = Std.int(Math.max(8, Math.round(stage.stageHeight / 720 * 14 * ClientPrefs.fpsInfoSize / 100)));
    if (size != sizeNow)
    {
      sizeNow = size;
      final format = defaultTextFormat;
      format.size = size;
      format.align = LEFT;
      defaultTextFormat = format;
      setTextFormat(format);
    }
    if (filters.length == 0) filters = [new openfl.filters.GlowFilter(0x000000, 1, 5, 5, 8, 1)];
    autoSize = LEFT;
    final margin = Math.max(6, stage.stageHeight * 0.012);
    this.x = FlxG.game.x + margin;
    this.y = FlxG.game.y + margin;
    #end
  }
}
