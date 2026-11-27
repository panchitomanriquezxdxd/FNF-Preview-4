package funkin.util;

#if FEATURE_HAXEUI
import flixel.FlxG;
import haxe.ui.containers.dialogs.Dialog;
import haxe.ui.core.Screen;
import haxe.ui.tooltips.ToolTipRegionOptions;
import haxe.ui.util.Color as HaxeUIColor;

/**
 * Utility functions for working with HaxeUI.
 */
@:nullSafety
class HaxeUIUtil
{
  /**
   * Builds a ToolTipRegionOptions object with the specified text and positioning parameters.
   *
   * @param text The text to display in the tooltip.
   * @param left The left position of the tooltip.
   * @param top The top position of the tooltip.
   * @param width The width of the tooltip.
   * @param height The height of the tooltip.
   * @return A ToolTipRegionOptions object configured with the provided parameters.
   */
  public static function buildTooltip(text:String, left:Float = 0.0, top:Float = 0.0, width:Float = 0.0, height:Float = 0.0):ToolTipRegionOptions
  {
    return {
      tipData: {
        text: text
      },
      left: left,
      top: top,
      width: width,
      height: height
    }
  }

  /**
   * Builds HTML-styled text from an array of text components
   * @param components A list of text components to build
   * @return The HTML-styled text
   */
  public static function buildStyledHTML(components:Array<TextComponent>):String
  {
    var result:String = '';
    for (component in components)
    {
      var part:String = '${component.text}';

      // font color is sadly the only supported thing in HaxeUI
      if (component.color != null)
      {
        part = '<font color="${component.color.toHex()}">${component.text}</font>';
      }

      result += part;
    }
    return result;
  }

  public static function isModalDialogOpen():Bool
  {
    if (Screen.instance == null) return false;

    for (component in Screen.instance.rootComponents)
    {
      if (Std.isOfType(component, Dialog) && cast(component, Dialog).modal) return true;
    }
    return false;
  }

  #if mobile
  /**
   * Replays pointer state as OpenFL mouse events so HaxeUI's Flixel backend
   * (which only listens for mouse events) reacts to Android touches.
   */
  public static function processTouchInput(x:Float, y:Float, justDown:Bool, justUp:Bool, moved:Bool, secondary:Bool, scrollDelta:Int, ctrl:Bool,
    shift:Bool):Void
  {
    if (justDown) dispatch(secondary ? openfl.events.MouseEvent.RIGHT_MOUSE_DOWN : openfl.events.MouseEvent.MOUSE_DOWN, x, y, true, ctrl, shift);
    if (moved) dispatch(openfl.events.MouseEvent.MOUSE_MOVE, x, y, justDown || secondary, ctrl, shift);
    if (justUp) dispatch(secondary ? openfl.events.MouseEvent.RIGHT_MOUSE_UP : openfl.events.MouseEvent.MOUSE_UP, x, y, false, ctrl, shift);

    if (scrollDelta != 0)
    {
      final event = buildEvent(openfl.events.MouseEvent.MOUSE_WHEEL, x, y, false, ctrl, shift);
      event.deltaY = scrollDelta > 0 ? 1 : -1;
      FlxG.stage.dispatchEvent(event);
    }
  }

  static function dispatch(type:String, x:Float, y:Float, buttonDown:Bool, ctrl:Bool, shift:Bool):Void
  {
    FlxG.stage.dispatchEvent(buildEvent(type, x, y, buttonDown, ctrl, shift));
  }

  static function buildEvent(type:String, x:Float, y:Float, buttonDown:Bool, ctrl:Bool, shift:Bool):openfl.events.MouseEvent
  {
    final event = new openfl.events.MouseEvent(type, true, false, x, y);
    event.stageX = x;
    event.stageY = y;
    event.ctrlKey = ctrl;
    event.shiftKey = shift;
    event.buttonDown = buttonDown;
    return event;
  }
  #end
}

/**
 * A simplified object for building styled text.
 */
typedef TextComponent =
{
  /**
   * The text to display.
   */
  text:String,

  /**
   * The color of the text.
   */
  ?color:HaxeUIColor
};

#end
