package funkin.extension;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.util.Log;

import org.haxe.extension.Extension;

import funkin.extension.CallbackUtil;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;

/**
 * Android Storage Access Framework bridge for the debug editors.
 *
 * Open: copies the picked document into the app cache and returns a normal
 * file path, so the existing FNFC/FNFS byte loaders keep working.
 *
 * Save: writes the cached export to the document created by the user.
 */
public class EditorFilePickerExtension
{
	private static final int REQUEST_OPEN = 0x51;
	private static final int REQUEST_SAVE = 0x52;

	private static String pendingSaveSource = null;

	public static void openDocument(String mimeType)
	{
		if (Extension.mainActivity == null)
		{
			CallbackUtil.callMethod("onEditorDocumentCancelled");
			return;
		}

		Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
		intent.addCategory(Intent.CATEGORY_OPENABLE);
		intent.setType(normalizeMime(mimeType));
		Extension.mainActivity.startActivityForResult(intent, REQUEST_OPEN);
	}

	public static void createDocument(String mimeType, String sourcePath)
	{
		if (Extension.mainActivity == null)
		{
			CallbackUtil.callMethod("onEditorDocumentCancelled");
			return;
		}

		pendingSaveSource = sourcePath;

		Intent intent = new Intent(Intent.ACTION_CREATE_DOCUMENT);
		intent.addCategory(Intent.CATEGORY_OPENABLE);
		intent.setType(normalizeMime(mimeType));
		String name = new File(sourcePath).getName();
		if (name.length() > 0) intent.putExtra(Intent.EXTRA_TITLE, name);
		Extension.mainActivity.startActivityForResult(intent, REQUEST_SAVE);
	}

	public static void handleActivityResult(int requestCode, int resultCode, Intent data)
	{
		if (requestCode == REQUEST_OPEN)
		{
			if (resultCode == Activity.RESULT_OK && data != null && data.getData() != null)
			{
				String path = copyUriToCache(data.getData());
				if (path != null) CallbackUtil.callMethod("onEditorDocumentOpened", path);
				else CallbackUtil.callMethod("onEditorDocumentCancelled");
			}
			else
			{
				CallbackUtil.callMethod("onEditorDocumentCancelled");
			}
			return;
		}

		if (requestCode == REQUEST_SAVE)
		{
			String source = pendingSaveSource;
			pendingSaveSource = null;

			if (resultCode == Activity.RESULT_OK && data != null && data.getData() != null && source != null)
			{
				// Los editores necesitan una ruta writable reutilizable, no un URI content:// de solo lectura.
				if (copyFileToUri(source, data.getData())) CallbackUtil.callMethod("onEditorDocumentSaved", source);
				else CallbackUtil.callMethod("onEditorDocumentCancelled");
			}
			else
			{
				CallbackUtil.callMethod("onEditorDocumentCancelled");
			}
		}
	}

	private static String normalizeMime(String mimeType)
	{
		return (mimeType == null || mimeType.length() == 0) ? "*/*" : mimeType;
	}

	private static File cacheDir()
	{
		File dir = new File(Extension.mainContext.getCacheDir(), "editor-documents");
		if (!dir.exists() && !dir.mkdirs()) Log.e("trace", "Failed to create editor document cache dir");
		return dir;
	}

	private static String copyUriToCache(Uri uri)
	{
		InputStream in = null;
		OutputStream out = null;

		try
		{
			in = Extension.mainContext.getContentResolver().openInputStream(uri);
			if (in == null) throw new IOException("Cannot open input stream for " + uri.toString());

			String name = uri.getLastPathSegment();
			if (name == null || name.length() == 0) name = "document";
			name = name.replaceAll("[^A-Za-z0-9._-]", "_");
			File output = new File(cacheDir(), System.currentTimeMillis() + "_" + name);

			out = new FileOutputStream(output);
			copyStream(in, out);
			out.flush();

			if (output.length() <= 0) throw new IOException("Picked document was empty");
			return output.getAbsolutePath();
		}
		catch (Throwable t)
		{
			Log.e("trace", "Failed to import editor document: " + t.getMessage());
			return null;
		}
		finally
		{
			closeQuietly(in);
			closeQuietly(out);
		}
	}

	private static boolean copyFileToUri(String sourcePath, Uri uri)
	{
		InputStream in = null;
		OutputStream out = null;

		try
		{
			in = new FileInputStream(sourcePath);
			out = Extension.mainContext.getContentResolver().openOutputStream(uri);
			if (out == null) throw new IOException("Cannot open output stream for " + uri.toString());

			copyStream(in, out);
			out.flush();
			return true;
		}
		catch (Throwable t)
		{
			Log.e("trace", "Failed to export editor document: " + t.getMessage());
			return false;
		}
		finally
		{
			closeQuietly(in);
			closeQuietly(out);
		}
	}

	private static void copyStream(InputStream in, OutputStream out) throws IOException
	{
		byte[] buffer = new byte[16384];
		int read;
		while ((read = in.read(buffer)) != -1) out.write(buffer, 0, read);
	}

	private static void closeQuietly(java.io.Closeable closeable)
	{
		if (closeable == null) return;
		try
		{
			closeable.close();
		}
		catch (IOException ignored)
		{
		}
	}
}
