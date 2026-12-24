/* -------------------------------------------------------------------
 *  @doc
 *  @notice Application picker for sensitive text
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 22/12/2026
 * */// --------------------------------------------------------------

package systems.arboreus.ashare;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ComponentName;
import android.content.Intent;
import android.content.pm.ActivityInfo;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.content.res.Configuration;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.view.WindowManager;
import android.widget.ArrayAdapter;
import android.widget.ImageView;
import android.widget.TextView;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;


// -----------
/*
	Application picker for sensitive text. Replaces the system share sheet,
	which shows a preview of the text and a copy button. One object is used for
	one sharing, on the Android main thread only.

	Protection of the text:
	- only allowed applications are offered, an empty list allows none;
	- the target is always chosen by the user, even when it is the only one;
	- no preview, no clipboard, no file, no log;
	- no screenshots and screen recording of the dialog;
	- no touches through overlays: they are hidden on API 31 and later when the
	  application has the permission HIDE_OVERLAY_WINDOWS, and touches covered
	  by them are ignored on every version;
	- explicit intent in a separate task not shown in Recents;
	- text bytes wiped when the picker is closed.

	Entry of the list of allowed applications:
	- "<package>": the application with this package name. The name alone
	  doesn't prove who made the application: when the real one is not
	  installed, a sideloaded one can take its name;
	- "<package>@<SHA-256>": the same, but also signed with this certificate.
	  64 hexadecimal digits, with or without ":", as printed by
	  "apksigner verify --print-certs" and by keytool. Several entries of one
	  package: any of the certificates. When a package has an entry with a
	  certificate, its entries without one and "*" don't allow it. A malformed
	  certificate matches nothing;
	- "*": every application, best effort only. Clipboard, note and cloud
	  applications can't be recognized reliably, see mIsClipboard. For secrets
	  list the packages, with certificates.

	Only the byte array can be wiped. The string made for the intent is
	immutable and stays in memory until it is collected. The chosen application
	gets its own copy of the text and is responsible for it.
*/

final class AShareSecurePicker {

	// The only way to allow every application: an empty list allows none
	private static final String A_ALLOWED_ALL = "*";

	// Between the package and the certificate, not possible in a package name
	private static final char A_CERTIFICATE_SEPARATOR = '@';

	private final Activity pActivity;
	private final long pSessionId;
	private final byte[] pText;
	private final String pTitle;

	// Package name -> its certificates, no certificates: any is accepted
	private final Map<String, List<byte[]>> pAllowed;


	// -----------
	/*
		Takes the activity, the text in UTF-8, the title shown instead of the
		text, and the allowed applications separated by "\n".

		The array is not copied: it is wiped by the picker.
	*/

	AShareSecurePicker(Activity inActivity, long inSessionId, byte[] inText, String inTitle, String inAllowed) {

		pActivity = inActivity;
		pSessionId = inSessionId;
		pText = inText;
		pTitle = inTitle;
		pAllowed = mParse(inAllowed);
	}


	// -----------
	/*
		Shows the dialog with the allowed applications.

		Ends the sharing with an error and wipes the text when the list of
		allowed packages is empty, when none of the targets is available, or when
		the dialog can't be shown. A closed dialog is reported as a cancel.

		Every exception ends here: one thrown further would leave the text in
		memory and the sharing never finished.
	*/

	void mShow() {

		try {
			mOpen();
		} catch (RuntimeException oException) {
			mWipe();
			AShareAndroid.mFail(
				AShareAndroid.A_ERROR_SYSTEM,
				"Picker can't be shown: " + oException.getClass().getSimpleName()
			);
		}
	}


	// -----------
	/*
		Creates and shows the dialog. Can throw a RuntimeException, the dialog is
		not on the screen then.
	*/

	private void mOpen() {

		if (pAllowed.isEmpty()) {
			mWipe();
			AShareAndroid.mFail(
				AShareAndroid.A_ERROR_NO_ALLOWED_TARGETS,
				"No list of allowed activities for the sensitive text"
			);
			return;
		}

		List<ResolveInfo> oTargets = mTargets();
		if (oTargets.isEmpty()) {
			mWipe();
			AShareAndroid.mFail(
				AShareAndroid.A_ERROR_NO_MATCHING_TARGET,
				pAllowed.containsKey(A_ALLOWED_ALL)
					? "No application to share text with"
					: "None of the allowed applications is installed and has the required certificate"
			);
			return;
		}

		int oNight = pActivity.getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
		int oTheme = (oNight == Configuration.UI_MODE_NIGHT_YES)
			? android.R.style.Theme_DeviceDefault_Dialog_Alert
			: android.R.style.Theme_DeviceDefault_Light_Dialog_Alert;

		AlertDialog.Builder oBuilder = new AlertDialog.Builder(pActivity, oTheme);
		AlertDialog oDialog = oBuilder
			.setTitle(pTitle)
			.setAdapter(new Adapter(oBuilder, oTargets), (inDialog, inIndex) -> mSend(oTargets.get(inIndex)))
			.setNegativeButton(android.R.string.cancel, null)
			.create();

		// After mSend: does nothing when an application was chosen or another sharing began
		oDialog.setOnDismissListener((inDialog) -> {
			mWipe();
			AShareAndroid.mFinish(pSessionId, false, "");
		});

		Window oWindow = oDialog.getWindow();
		if (oWindow == null) {
			// Not shown without FLAG_SECURE
			throw new IllegalStateException("No window");
		}
		oWindow.addFlags(WindowManager.LayoutParams.FLAG_SECURE);
		mHideOverlays(oWindow);

		try {
			oDialog.show();
			// The whole dialog with its list and buttons. The content is created by
			// show(), no touch is delivered before the end of this call
			oDialog.getListView().setFilterTouchesWhenObscured(true);
			oWindow.getDecorView().setFilterTouchesWhenObscured(true);
		} catch (RuntimeException oException) {
			// The error is reported by mShow. A late cancel of this dialog could
			// finish the next sharing
			oDialog.setOnDismissListener(null);
			oDialog.dismiss();
			throw oException;
		}
	}


	// -----------
	/*
		Hides the windows of other applications over the dialog, API 31 and
		later.

		The permission HIDE_OVERLAY_WINDOWS of AndroidManifest.xml can be missing
		in the application, when its manifest removes it or is not merged. The
		dialog is shown anyway: touches covered by an overlay are still ignored.
	*/

	private static void mHideOverlays(Window inWindow) {

		if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
			return;
		}
		try {
			inWindow.setHideOverlayWindows(true);
		} catch (SecurityException oException) {
			// No text in the message
			Log.w("AShare", "No permission HIDE_OVERLAY_WINDOWS: overlays are not hidden");
		}
	}


	// -----------
	/*
		Sends the text to the chosen application, reports the result and wipes
		the text.

		The intent is explicit: no other application can get it. The title is
		sent as the subject and the title of the text. The extras are removed
		from the intent after the start.

		The certificate is checked again: the application could be replaced while
		the dialog was open.
	*/

	private void mSend(ResolveInfo inTarget) {

		ComponentName oComponent = new ComponentName(
			inTarget.activityInfo.packageName, inTarget.activityInfo.name
		);
		boolean oIsAllowed = false;
		try {
			oIsAllowed = mIsAllowed(pActivity.getPackageManager(), oComponent.getPackageName());
		} catch (RuntimeException oException) {
			Log.w("AShare", "Application can't be checked: " + oException.getClass().getSimpleName());
		}
		if (!oIsAllowed) {
			mWipe();
			AShareAndroid.mFail(
				AShareAndroid.A_ERROR_TARGET_UNAVAILABLE,
				"The chosen application is not allowed any more"
			);
			return;
		}

		Intent oIntent = new Intent(Intent.ACTION_SEND)
			.setType("text/plain")
			.setComponent(oComponent)
			.addFlags(
				Intent.FLAG_ACTIVITY_NEW_TASK
				| Intent.FLAG_ACTIVITY_MULTIPLE_TASK
				| Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
			)
			.putExtra(Intent.EXTRA_SUBJECT, pTitle)
			.putExtra(Intent.EXTRA_TITLE, pTitle)
			.putExtra(Intent.EXTRA_TEXT, new String(pText, StandardCharsets.UTF_8));

		try {
			pActivity.startActivity(oIntent);
			AShareAndroid.mFinish(pSessionId, true, oComponent.getPackageName());
		} catch (RuntimeException oException) {
			AShareAndroid.mFail(
				AShareAndroid.A_ERROR_TARGET_UNAVAILABLE,
				"Text can't be shared: " + oException.getClass().getSimpleName()
			);
		} finally {
			oIntent.replaceExtras((Bundle) null);
			mWipe();
		}
	}


	// -----------
	/*
		Returns the applications to offer, sorted by name. An activity which
		accepts plain text is offered when all of this is true:
		- it is exported;
		- its package is allowed, see mIsAllowed;
		- it belongs to another application;
		- it is not a known clipboard target, an additional check;
		- it requires no permission, or the application has this permission.
	*/

	private List<ResolveInfo> mTargets() {

		PackageManager oManager = pActivity.getPackageManager();
		List<ResolveInfo> oTargets = new ArrayList<>();

		for (ResolveInfo oInfo : mQuery(oManager)) {

			ActivityInfo oActivity = oInfo.activityInfo;
			boolean oIsAllowed = oActivity.exported
				&& !oActivity.packageName.equals(pActivity.getPackageName())
				&& !mIsClipboard(oActivity)
				&& mIsAllowed(oManager, oActivity.packageName)
				&& (oActivity.permission == null
					|| pActivity.checkSelfPermission(oActivity.permission) == PackageManager.PERMISSION_GRANTED);
			if (oIsAllowed) {
				oTargets.add(oInfo);
			}
		}

		oTargets.sort(new ResolveInfo.DisplayNameComparator(oManager));
		return oTargets;
	}


	// -----------
	/*
		Checks the package with the list. The entries of the package are used
		first, "*" only when it has none: a wrong certificate is never allowed by
		"*".

		hasSigningCertificate accepts a former certificate of a rotated key too.
	*/

	private boolean mIsAllowed(PackageManager inManager, String inPackage) {

		List<byte[]> oCertificates = pAllowed.get(inPackage);
		if (oCertificates == null) {
			return pAllowed.containsKey(A_ALLOWED_ALL);
		}
		if (oCertificates.isEmpty()) {
			return true;
		}
		for (byte[] oCertificate : oCertificates) {
			if (oCertificate.length > 0 && inManager.hasSigningCertificate(
				inPackage, oCertificate, PackageManager.CERT_INPUT_SHA256
			)) {
				return true;
			}
		}
		return false;
	}


	// -----------
	/*
		Recognizes a clipboard target by the names. A guess, not a protection: an
		application can use any name. The package name is checked only when the
		application was allowed by "*", a listed one is a decision of the caller.
	*/

	private boolean mIsClipboard(ActivityInfo inActivity) {

		String oName = inActivity.name.toLowerCase(Locale.ROOT);
		if (!pAllowed.containsKey(inActivity.packageName)) {
			oName += "\n" + inActivity.packageName.toLowerCase(Locale.ROOT);
		}
		return oName.contains("clipboard") || oName.contains("pasteboard");
	}


	// -----------
	/*
		Reads the list of allowed applications, the format is described in the
		beginning of the file. Never throws: a wrong entry allows nothing.
	*/

	private static Map<String, List<byte[]>> mParse(String inAllowed) {

		Map<String, List<byte[]>> oAllowed = new HashMap<>();
		if (inAllowed == null) {
			return oAllowed;
		}

		for (String oRawEntry : inAllowed.split("\n")) {

			String oEntry = oRawEntry.trim();
			int oIndex = oEntry.indexOf(A_CERTIFICATE_SEPARATOR);
			String oPackage = ((oIndex < 0) ? oEntry : oEntry.substring(0, oIndex)).trim();
			// "*" with a certificate has no meaning and must not become "*"
			if (oPackage.isEmpty() || (oIndex >= 0 && oPackage.equals(A_ALLOWED_ALL))) {
				continue;
			}

			List<byte[]> oCertificates = oAllowed.computeIfAbsent(oPackage, (inKey) -> new ArrayList<>());
			if (oIndex >= 0) {
				oCertificates.add(mCertificate(oEntry.substring(oIndex + 1)));
			}
		}
		return oAllowed;
	}


	// -----------
	/*
		Returns the 32 bytes of a SHA-256 written in hexadecimal digits, or an
		empty array, equal to no certificate, when it is malformed.
	*/

	private static byte[] mCertificate(String inText) {

		String oDigits = inText.replace(":", "").trim();
		if (!oDigits.matches("[0-9a-fA-F]{64}")) {
			Log.w("AShare", "Malformed SHA-256 in the list of allowed applications");
			return new byte[0];
		}

		byte[] oBytes = new byte[oDigits.length() / 2];
		for (int i = 0; i < oBytes.length; ++i) {
			oBytes[i] = (byte) Integer.parseInt(oDigits.substring(2 * i, 2 * i + 2), 16);
		}
		return oBytes;
	}


	// -----------
	/*
		Returns every activity which accepts plain text, by the call suitable for
		the version of Android. Other applications are visible because of the
		element queries of AndroidManifest.xml.
	*/

	@SuppressWarnings("deprecation")
	private static List<ResolveInfo> mQuery(PackageManager inManager) {

		Intent oIntent = new Intent(Intent.ACTION_SEND).setType("text/plain");
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
			return inManager.queryIntentActivities(
				oIntent, PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY)
			);
		}
		return inManager.queryIntentActivities(oIntent, PackageManager.MATCH_DEFAULT_ONLY);
	}


	// -----------
	/*
		Fills the bytes of the text with zeros. Can be called more than once.
	*/

	private void mWipe() {

		Arrays.fill(pText, (byte) 0);
	}


	// -----------
	/*
		List of the dialog: icon and name of every application.
	*/

	private static final class Adapter extends ArrayAdapter<ResolveInfo> {

		// -----------
		/*
			Uses the context of the dialog, so the list has the same theme.
		*/

		Adapter(AlertDialog.Builder inBuilder, List<ResolveInfo> inTargets) {
			super(inBuilder.getContext(), android.R.layout.activity_list_item, android.R.id.text1, inTargets);
		}


		// -----------
		/*
			Returns the row of one application, a row scrolled out of the list is
			reused.
		*/

		@Override
		public View getView(int inPosition, View inView, ViewGroup inParent) {

			View oView = super.getView(inPosition, inView, inParent);
			PackageManager oManager = getContext().getPackageManager();
			ResolveInfo oInfo = getItem(inPosition);

			((TextView) oView.findViewById(android.R.id.text1)).setText(oInfo.loadLabel(oManager));
			((ImageView) oView.findViewById(android.R.id.icon)).setImageDrawable(oInfo.loadIcon(oManager));
			return oView;
		}
	}
}
