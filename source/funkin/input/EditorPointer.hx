package funkin.input;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxPoint;
import flixel.input.touch.FlxTouch;
import funkin.util.TouchUtil;
#if mobile && FEATURE_HAXEUI
import funkin.util.HaxeUIUtil;
#end

/**
 * Pointer state shared by the debug editors.
 *
 * On desktop this mirrors `FlxG.mouse`. On mobile it is driven by touches:
 *
 *  - one finger tap / drag: left mouse button
 *  - two finger drag: middle mouse drag (pan) and wheel scrolling
 *  - pinch: `pinchScale`
 *  - two finger tap: right click (erase / context menu)
 *  - `secondaryMode`, `shift`, `ctrl` and `alt`: virtual buttons supplied by
 *    the on-screen editor toolbar
 *
 * Call `update()` once per frame, before editor input handling.
 */
@:nullSafety
class EditorPointer
{
  public static var screenX(default, null):Float = 0;
  public static var screenY(default, null):Float = 0;
  public static var gameX(default, null):Float = 0;
  public static var gameY(default, null):Float = 0;
  public static var x(default, null):Float = 0;
  public static var y(default, null):Float = 0;

  public static var justPressed(default, null):Bool = false;
  public static var pressed(default, null):Bool = false;
  public static var justReleased(default, null):Bool = false;
  public static var released(get, null):Bool;
  public static var justMoved(get, null):Bool;

  static function get_released():Bool
  {
    return justReleased;
  }

  static function get_justMoved():Bool
  {
    return deltaX != 0 || deltaY != 0;
  }

  public static var justPressedRight(default, null):Bool = false;
  public static var pressedRight(default, null):Bool = false;
  public static var justReleasedRight(default, null):Bool = false;

  public static var justPressedMiddle(default, null):Bool = false;
  public static var pressedMiddle(default, null):Bool = false;
  public static var justReleasedMiddle(get, null):Bool;

  static function get_justReleasedMiddle():Bool
  {
    return false;
  }

  public static var deltaX(default, null):Float = 0;
  public static var deltaY(default, null):Float = 0;
  public static var scrollDelta(default, null):Int = 0;
  public static var scrollDeltaX(default, null):Int = 0;
  public static var pinchScale(default, null):Float = 1.0;

  /** Virtual modifiers toggled from the on-screen editor toolbar. */
  public static var shift:Bool = false;
  public static var ctrl:Bool = false;
  public static var alt:Bool = false;

  /** When enabled, single taps act as right clicks. */
  public static var secondaryMode:Bool = false;

  static final _viewPoint:FlxPoint = FlxPoint.get();
  static final _worldPoint:FlxPoint = FlxPoint.get();
  static var _lastX:Float = 0;
  static var _lastY:Float = 0;
  static var _primaryHeld:Bool = false;
  static var _secondaryHeld:Bool = false;
  static var _middleHeld:Bool = false;
  static var _twoFingerActive:Bool = false;
  static var _twoFingerMoved:Bool = false;
  static var _twoFingerTapPending:Bool = false;
  static var _twoFingerStartTime:Float = 0;
  static var _twoFingerStartX:Float = 0;
  static var _twoFingerStartY:Float = 0;
  static var _pinchDistance:Float = 0;
  static var _lastMiddleY:Float = 0;
  static var _lastMiddleX:Float = 0;
  static var _lastTouchCount:Int = 0;

  public static function update(elapsed:Float):Void
  {
    justPressed = false;
    justReleased = false;
    justPressedRight = false;
    justReleasedRight = false;
    justPressedMiddle = false;
    pressed = false;
    pressedRight = false;
    pressedMiddle = false;
    scrollDelta = 0;
    scrollDeltaX = 0;
    pinchScale = 1.0;

    #if mobile
    updateTouch();
    #else
    updateMouse();
    #end

    deltaX = screenX - _lastX;
    deltaY = screenY - _lastY;
    _lastX = screenX;
    _lastY = screenY;

    #if mobile && FEATURE_HAXEUI
    // HaxeUI's Flixel backend listens to mouse events, not touch events.
    HaxeUIUtil.processTouchInput(screenX, screenY, justPressed || justPressedRight, justReleased || justReleasedRight,
      (deltaX != 0 || deltaY != 0) && (pressed || pressedMiddle || justReleased), secondaryMode || justPressedRight,
      scrollDelta, get_ctrlKey(), get_shiftKey());
    #end
  }

  static function updateMouse():Void
  {
    screenX = FlxG.mouse.viewX;
    screenY = FlxG.mouse.viewY;
    gameX = FlxG.mouse.gameX;
    gameY = FlxG.mouse.gameY;
    x = FlxG.mouse.x;
    y = FlxG.mouse.y;

    justPressed = FlxG.mouse.justPressed;
    pressed = FlxG.mouse.pressed;
    justReleased = FlxG.mouse.justReleased;

    justPressedRight = FlxG.mouse.justPressedRight;
    pressedRight = FlxG.mouse.pressedRight;
    justReleasedRight = FlxG.mouse.justReleasedRight;

    justPressedMiddle = FlxG.mouse.justPressedMiddle;
    pressedMiddle = FlxG.mouse.pressedMiddle;

    scrollDelta = Std.int(FlxG.mouse.deltaWheel.y);
    scrollDeltaX = Std.int(FlxG.mouse.deltaWheel.x);
  }

  static function updateTouch():Void
  {
    final touches = FlxG.touches.list;
    final count = touches.length;
    final primary:Null<FlxTouch> = count > 0 ? touches[0] : null;
    final second:Null<FlxTouch> = count > 1 ? touches[1] : null;

    if (count >= 2 && primary != null && second != null)
    {
      primary.getViewPosition(FlxG.camera, _viewPoint);
      final ax = _viewPoint.x;
      final ay = _viewPoint.y;
      second.getViewPosition(FlxG.camera, _viewPoint);
      final bx = _viewPoint.x;
      final by = _viewPoint.y;

      final midX = (ax + bx) / 2;
      final midY = (ay + by) / 2;

      if (!_twoFingerActive)
      {
        _twoFingerActive = true;
        _twoFingerMoved = false;
        _twoFingerStartTime = haxe.Timer.stamp();
        _twoFingerStartX = midX;
        _twoFingerStartY = midY;
        _lastMiddleX = midX;
        _lastMiddleY = midY;
      }
      else if (Math.abs(midX - _twoFingerStartX) > 24 || Math.abs(midY - _twoFingerStartY) > 24)
      {
        _twoFingerMoved = true;
      }

      final distance = Math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));
      if (_pinchDistance > 0) pinchScale = distance / _pinchDistance;
      _pinchDistance = distance;

      scrollDelta = Std.int((midY - _lastMiddleY) / 10);
      scrollDeltaX = Std.int((midX - _lastMiddleX) / 10);
      _lastMiddleX = midX;
      _lastMiddleY = midY;

      // Two fingers are a pan / zoom gesture, not note placement.
      _primaryHeld = false;
      _secondaryHeld = false;
      pressed = false;
      pressedRight = false;
      justPressedMiddle = !_middleHeld;
      pressedMiddle = true;
      _middleHeld = true;

      screenX = midX;
      screenY = midY;
      gameX = midX;
      gameY = midY;
      primary.getWorldPosition(FlxG.camera, _worldPoint);
      x = _worldPoint.x;
      y = _worldPoint.y;
    }
    else
    {
      // A quick two finger tap is the Android equivalent of a right click.
      if (_twoFingerActive && count == 0 && !_twoFingerMoved && haxe.Timer.stamp() - _twoFingerStartTime < 0.4)
      {
        _twoFingerTapPending = true;
      }
      _twoFingerActive = false;
      _twoFingerMoved = false;
      _pinchDistance = 0;
      _middleHeld = false;
      pressedMiddle = false;
    }

    if (primary == null)
    {
      if (_twoFingerTapPending)
      {
        justPressedRight = true;
        pressedRight = true;
        justReleasedRight = true;
        _twoFingerTapPending = false;
      }
      else
      {
        justReleased = _primaryHeld;
        justReleasedRight = _secondaryHeld;
      }
      pressed = false;
      pressedRight = false;
      _primaryHeld = false;
      _secondaryHeld = false;
      _lastTouchCount = count;
      return;
    }

    primary.getViewPosition(FlxG.camera, _viewPoint);
    screenX = _viewPoint.x;
    screenY = _viewPoint.y;
    gameX = screenX;
    gameY = screenY;
    primary.getWorldPosition(FlxG.camera, _worldPoint);
    x = _worldPoint.x;
    y = _worldPoint.y;

    // Ignore the frame where the second finger lifted; it belongs to the gesture.
    final ignorePrimary:Bool = _lastTouchCount >= 2;
    _lastTouchCount = count;
    if (ignorePrimary) return;

    if (primary.justPressed)
    {
      _twoFingerTapPending = false;
      if (secondaryMode || ctrl)
      {
        justPressedRight = true;
        pressedRight = true;
        _secondaryHeld = true;
      }
      else
      {
        justPressed = true;
        pressed = true;
        _primaryHeld = true;
      }
    }
    else if (primary.pressed)
    {
      pressed = _primaryHeld;
      pressedRight = _secondaryHeld;
    }
    else if (primary.justReleased)
    {
      justReleased = _primaryHeld;
      justReleasedRight = _secondaryHeld;
      pressed = false;
      pressedRight = false;
      _primaryHeld = false;
      _secondaryHeld = false;
    }
  }

  public static function overlaps(object:FlxBasic, ?camera:FlxCamera):Bool
  {
    #if mobile
    return TouchUtil.overlaps(object, camera);
    #else
    return FlxG.mouse.overlaps(object, camera);
    #end
  }

  public static function getWorldPoint(?camera:FlxCamera, ?point:FlxPoint):FlxPoint
  {
    final result = point ?? new FlxPoint();

    #if mobile
    final touch = TouchUtil.touch;
    if (touch != null) touch.getWorldPosition(camera ?? FlxG.camera, result);
    #else
    FlxG.mouse.getWorldPosition(camera, result);
    #end

    return result;
  }

  public static function getViewPoint(?camera:FlxCamera, ?point:FlxPoint):FlxPoint
  {
    final result = point ?? new FlxPoint();

    #if mobile
    final touch = TouchUtil.touch;
    if (touch != null) touch.getViewPosition(camera ?? FlxG.camera, result);
    #else
    FlxG.mouse.getViewPosition(camera, result);
    #end

    return result;
  }

  /** Desktop reads the real keyboard so existing shortcuts keep working. */
  public static function get_shiftKey():Bool
  {
    #if mobile
    return shift;
    #else
    return FlxG.keys.pressed.SHIFT || shift;
    #end
  }

  public static function get_ctrlKey():Bool
  {
    #if mobile
    return ctrl;
    #else
    return FlxG.keys.pressed.CONTROL || FlxG.keys.pressed.WINDOWS || ctrl;
    #end
  }

  public static function get_altKey():Bool
  {
    #if mobile
    return alt;
    #else
    return FlxG.keys.pressed.ALT || alt;
    #end
  }

  /** Reset transient state when leaving an editor. */
  public static function reset():Void
  {
    _primaryHeld = false;
    _secondaryHeld = false;
    _middleHeld = false;
    _twoFingerActive = false;
    _twoFingerTapPending = false;
    _lastTouchCount = 0;
    pressed = false;
    pressedRight = false;
    pressedMiddle = false;
    shift = false;
    ctrl = false;
    alt = false;
    secondaryMode = false;
  }
}
