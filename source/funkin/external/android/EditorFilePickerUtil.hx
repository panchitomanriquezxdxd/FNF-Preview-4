package funkin.external.android;

#if android
import flixel.util.FlxSignal;
import funkin.external.android.CallbackUtil;
import funkin.external.android.JNIUtil;
import funkin.util.FileUtil;
import haxe.io.Path;
import lime.utils.Bytes;

/**
 * Haxe side of the Android Storage Access Framework editor bridge.
 *
 * Editors keep using byte/path based IO; this utility only replaces the
 * desktop file dialogs with `ACTION_OPEN_DOCUMENT` / `ACTION_CREATE_DOCUMENT`.
 */
@:nullSafety
class EditorFilePickerUtil
{
  public static var onOpened(default, null):FlxTypedSignal<String->Void> = new FlxTypedSignal<String->Void>();
  public static var onSaved(default, null):FlxTypedSignal<String->Void> = new FlxTypedSignal<String->Void>();
  public static var onCancelled(default, null):FlxSignal = new FlxSignal();

  static var initialized:Bool = false;

  public static function init():Void
  {
    if (initialized) return;
    initialized = true;

    CallbackUtil.onEditorDocumentOpened.add(onOpened.dispatch);
    CallbackUtil.onEditorDocumentSaved.add(onSaved.dispatch);
    CallbackUtil.onEditorDocumentCancelled.add(onCancelled.dispatch);
  }

  public static function openDocument(?mimeType:String):Void
  {
    init();

    final method:Null<Dynamic> = JNIUtil.createStaticMethod('funkin/extension/EditorFilePickerExtension', 'openDocument',
      '(Ljava/lang/String;)V');

    if (method != null) method(mimeType ?? '*/*');
    else onCancelled.dispatch();
  }

  public static function saveDocument(data:Bytes, suggestedName:String, ?mimeType:String):Void
  {
    init();

    final tempDir = FileUtil.getTempDir();
    if (tempDir == null)
    {
      onCancelled.dispatch();
      return;
    }

    final cacheDir = Path.addTrailingSlash(Path.join([tempDir, 'editor-documents']));
    FileUtil.createDirIfNotExists(cacheDir);

    final fileName = '${Date.now().getTime()}_${sanitizeName(suggestedName)}';
    final cachePath = Path.join([cacheDir, fileName]);
    Bytes.toFile(cachePath, data);

    final method:Null<Dynamic> = JNIUtil.createStaticMethod('funkin/extension/EditorFilePickerExtension', 'createDocument',
      '(Ljava/lang/String;Ljava/lang/String;)V');

    if (method != null) method(mimeType ?? '*/*', cachePath);
    else onCancelled.dispatch();
  }

  static function sanitizeName(name:String):String
  {
    var result = name;
    for (bad in ['/', '\\', ':', '*', '?', '"', '<', '>', '|'])
    {
      result = StringTools.replace(result, bad, '_');
    }

    if (result == '' || result == '.' || result == '..') result = 'export.bin';
    return result;
  }
}
#end
