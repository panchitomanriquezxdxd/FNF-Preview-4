package funkin.ui.debug;

import flixel.FlxCamera;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxTextBorderStyle;
import flixel.util.FlxColor;
import funkin.audio.FunkinSound;
import funkin.input.EditorPointer;
import funkin.util.HapticUtil;
import funkin.util.TouchUtil;
#if FEATURE_HAXEUI
import funkin.util.HaxeUIUtil;
#end

/**
 * Minimal on-screen toolbar for the debug editors. It supplies the modifier
 * keys and right-click mode that Android devices do not have.
 */
@:nullSafety
class EditorTouchControls extends FlxSpriteGroup
{
  public static inline var BUTTON_WIDTH:Int = 92;
  public static inline var BUTTON_HEIGHT:Int = 44;

  final buttons:Array<FlxText> = [];
  final callbacks:Array<Void->Void> = [];

  var shiftButton:FlxText;
  var ctrlButton:FlxText;
  var altButton:FlxText;
  var eraseButton:FlxText;
  var saveButton:Null<FlxText>;
  var exitButton:FlxText;

  public function new(x:Float, y:Float, ?exitCallback:Void->Void, ?camera:FlxCamera, ?saveCallback:Void->Void):Void
  {
    super(x, y);

    shiftButton = addButton('SHIFT', () -> EditorPointer.shift = !EditorPointer.shift);
    ctrlButton = addButton('CTRL', () -> EditorPointer.ctrl = !EditorPointer.ctrl);
    altButton = addButton('ALT', () -> EditorPointer.alt = !EditorPointer.alt);
    eraseButton = addButton('ERASE', () -> EditorPointer.secondaryMode = !EditorPointer.secondaryMode);

    if (saveCallback != null)
    {
      saveButton = addButton('SAVE', saveCallback);
    }

    exitButton = addButton('EXIT', () ->
    {
      EditorPointer.reset();
      if (exitCallback != null) exitCallback();
    });

    if (camera != null) cameras = [camera];
  }

  function addButton(label:String, callback:Void->Void):FlxText
  {
    final index = buttons.length;
    final button = new FlxText(0, index * (BUTTON_HEIGHT + 8), BUTTON_WIDTH, label, 18);
    button.setFormat(funkin.assets.Paths.font('ui/fonts/VCR OSD Mono'), 18, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE,
      FlxColor.BLACK);
    button.backgroundColor = FlxColor.fromRGB(20, 20, 20, 210);
    button.borderColor = FlxColor.WHITE;
    button.alignment = FlxTextAlign.CENTER;
    button.updateHitbox();
    button.scrollFactor.set();

    buttons.push(button);
    callbacks.push(callback);
    add(button);
    return button;
  }

  override function update(elapsed:Float):Void
  {
    super.update(elapsed);

    #if FEATURE_HAXEUI
    if (HaxeUIUtil.isModalDialogOpen()) return;
    #end

    #if FEATURE_TOUCH_CONTROLS
    if (TouchUtil.justReleased)
    {
      for (i in 0...buttons.length)
      {
        final button = buttons[i];
        if (button.alive && button.visible && TouchUtil.overlapsComplex(button))
        {
          HapticUtil.vibrate(0, 0.02, 0.5);
          FunkinSound.playOnce(funkin.assets.Paths.sound('ui/main-menu/confirm-menu'));
          callbacks[i]();
          break;
        }
      }
    }
    #end

    updateButtonStates();
  }

  function updateButtonStates():Void
  {
    shiftButton.alpha = EditorPointer.shift ? 1 : 0.65;
    ctrlButton.alpha = EditorPointer.ctrl ? 1 : 0.65;
    altButton.alpha = EditorPointer.alt ? 1 : 0.65;
    eraseButton.alpha = EditorPointer.secondaryMode ? 1 : 0.65;
    if (saveButton != null) saveButton.alpha = 0.85;
    exitButton.alpha = 0.85;
  }
}
