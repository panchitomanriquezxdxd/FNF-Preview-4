package funkin.mobile.ui.mainmenu;

import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxTextBorderStyle;
import flixel.util.FlxColor;
import funkin.audio.FunkinSound;
import funkin.util.HapticUtil;
import funkin.util.TouchUtil;

/**
 * Small touch target used on mobile builds to open the debug menu.
 *
 * It draws itself with `FlxText` so the entry point is always available,
 * even in stripped down mod builds.
 */
@:nullSafety
class FunkinDebugButton extends FlxText
{
  public static inline var WIDTH:Int = 150;
  public static inline var HEIGHT:Int = 56;

  var callback:Null<Void->Void>;

  public function new(x:Float, y:Float, ?callback:Void->Void):Void
  {
    super(x, y, WIDTH, 'DEBUG', 22);
    this.callback = callback;

    setFormat(funkin.assets.Paths.font('ui/fonts/VCR OSD Mono'), 22, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE,
      FlxColor.BLACK);
    backgroundColor = FlxColor.fromRGB(40, 40, 40, 210);
    alignment = FlxTextAlign.CENTER;
    scrollFactor.set();
    updateHitbox();
  }

  override function update(elapsed:Float):Void
  {
    super.update(elapsed);

    #if FEATURE_TOUCH_CONTROLS
    if (active && visible && TouchUtil.justReleased && TouchUtil.overlapsComplex(this))
    {
      HapticUtil.vibrate(0, 0.02, 0.5);
      FunkinSound.playOnce(funkin.assets.Paths.sound('ui/main-menu/confirm-menu'));
      if (callback != null) callback();
    }
    #end
  }
}
