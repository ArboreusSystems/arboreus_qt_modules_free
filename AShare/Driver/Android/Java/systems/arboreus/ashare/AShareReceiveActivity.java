/* -------------------------------------------------------------------
 *  @doc
 *  @notice Receives text from other applications and opens the application
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 22/12/2026
 * */// --------------------------------------------------------------

package systems.arboreus.ashare;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.util.Log;

import java.nio.charset.StandardCharsets;


// -----------
/*
	Receives text shared by other applications and opens this one. Declared in
	AndroidManifest.xml with an intent filter: this is how the application gets
	into the system share sheet.

	Has no window. The text stays in the memory of the process: the launch
	intent of the application doesn't contain it.

	The activity is exported, so any application can start it with any data. The
	sender is not known: the text has to be treated as untrusted input.
*/

public final class AShareReceiveActivity extends Activity {

	// Configurable via AShareAndroid.mSetMaxIncomingTextBytes (default 256 KiB)


	// -----------
	/*
		Passes the text to AShareAndroid, opens the application and finishes.

		A recreated activity is ignored: its text was already received. Without
		an acceptable text the application is not opened.
	*/

	@Override
	protected void onCreate(Bundle inState) {

		super.onCreate(inState);

		String oText = (inState == null) ? mText(getIntent()) : "";
		if (!oText.isEmpty()) {

			AShareAndroid.mReceive(oText);

			// The same intent as from the launcher: starts the application or
			// brings its existing task to the front
			Intent oLaunch = getPackageManager().getLaunchIntentForPackage(getPackageName());
			if (oLaunch != null) {
				startActivity(oLaunch);
			}
		}

		finish();
	}


	// -----------
	/*
		Returns the text of the intent, or an empty string when there is no
		acceptable one:
		- the action is not ACTION_SEND;
		- there is no text or the extras are malformed;
		- the text is longer than A_TEXT_LIMIT. It is refused, not cut, and the
		  log gets a warning without the text.
	*/

	private static String mText(Intent inIntent) {

		if (inIntent == null || !Intent.ACTION_SEND.equals(inIntent.getAction())) {
			return "";
		}
		try {
			CharSequence oText = inIntent.getCharSequenceExtra(Intent.EXTRA_TEXT);
			if (oText == null) {
				return "";
			}

			final int oLimit = AShareAndroid.mMaxIncomingTextBytes();

			// Not cut: a part of the text would look like the whole one. A char is
			// at least one byte: a long text is refused without a conversion
			if (oText.length() > oLimit) {
				Log.w("AShare", "Text is not received: too long");
				return "";
			}
			String oResult = oText.toString();
			if (oResult.getBytes(StandardCharsets.UTF_8).length > oLimit) {
				Log.w("AShare", "Text is not received: too long");
				return "";
			}
			return oResult;
		} catch (RuntimeException oException) {
			// Malformed extras from another application
			return "";
		}
	}
}
