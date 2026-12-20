// ----------------------------------------------------------
//  AClipboardDriverAndroidNative
//
//  @copyright Arboreus (http://arboreus.systems)
//  @author Alexandr Kirilov (http://alexandr.kirilov.me)
//  @created 20/12/2026
//
//  Native clipboard part used by aclipboarddriverandroid.cpp (JNI).
//  Registered in the application Android sources by symlink
//  (AFileSystem fCreateSymlinksForTarget, called from the main project).
//  Android API 30+.
//
//  Sensitive clip expiry needs ExpireReceiver in the application
//  manifest: declared in Driver/Android/AndroidManifest.xml, packed into
//  aclipboard.aar and linked into the package libs/ folder by
//  fAndroidAddLibrary (ACMake AAndroid.cmake), merged into the
//  application manifest by Gradle.
//
//  Destruction: when the Qt activity finishes (back from the root
//  screen, QCoreApplication::quit(), Activity.finish()), the clipboard is
//  cleared right away through Application.ActivityLifecycleCallbacks,
//  whatever expiry is pending for its content.
//
//  Minified builds: JNI entry points and ExpireReceiver are kept by the
//  R8 / ProGuard rules of Driver/Android/consumer-rules.pro (proguard.txt
//  of aclipboard.aar).
// ----------------------------------------------------------

package systems.arboreus.aclipboard;

import android.app.Activity;
import android.app.AlarmManager;
import android.app.Application;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.ClipData;
import android.content.ClipDescription;
import android.content.ClipboardManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.os.PersistableBundle;
import android.os.SystemClock;
import android.text.TextUtils;
import android.util.Log;

import java.nio.CharBuffer;
import java.util.Arrays;

public final class AClipboardDriverAndroidNative {

	private static final String cTag = "AClipboard";

	// Clip labels
	private static final String cLabelText = "text";
	private static final String cLabelSensitive = "password";

	// ClipDescription.EXTRA_IS_SENSITIVE (API 33). The same key is the
	// documented way to flag sensitive content below API 33, so the
	// literal is used to keep it working with any compileSdk.
	private static final String cExtraIsSensitive = "android.content.extra.IS_SENSITIVE";

	// Expiry alarm: one at a time (same request code, a new one replaces
	// the previous), the clip timestamp travels in the intent
	private static final String cExpireAction = "systems.arboreus.aclipboard.action.EXPIRE";
	private static final String cExpireTimestamp = "systems.arboreus.aclipboard.extra.TIMESTAMP";
	private static final int cExpireRequest = 0x41434C50;

	private static boolean gExpireReceiverChecked = false;

	// Destruction hook, registered once per process
	private static DestroyCallbacks gDestroyCallbacks = null;

	private AClipboardDriverAndroidNative() {}


	// ----------------------------------------
	// Expiry receiver: started by AlarmManager, also when the app is in
	// the background or its process was killed (Android starts it for
	// the broadcast). Clears the clipboard unless another clip replaced
	// the sensitive one (ClipDescription timestamp). The clipboard can't
	// be read in the background (Android 10+ gives read access to the
	// focused app only), then it is cleared without that check: a
	// sensitive item left behind is worse than losing a later copy.

	public static final class ExpireReceiver extends BroadcastReceiver {

		@Override
		public void onReceive(Context inContext, Intent inIntent) {

			if (inIntent == null || !cExpireAction.equals(inIntent.getAction())) return;

			ClipboardManager oManager = fManager(inContext);
			if (oManager == null) return;

			long oTimestamp = inIntent.getLongExtra(cExpireTimestamp, 0);
			long oCurrent = fTimestamp(oManager);
			if (oTimestamp != 0 && oCurrent != 0 && oCurrent != oTimestamp) return;

			fClear(oManager);
		}
	}


	// ----------------------------------------
	// Destruction hook: the clipboard is cleared at once when the Qt
	// activity (the activity class the library was first called from)
	// is destroyed because it finishes, not on a configuration change
	// recreation nor when the system reclaims a background activity.
	// Any pending expiry is cancelled with it (mClear). A process killed
	// without onDestroy (swiped away in the background, low memory) is
	// left to the expiry alarm.

	private static final class DestroyCallbacks implements Application.ActivityLifecycleCallbacks {

		private final Context pContext;
		private final Class<?> pActivityClass;

		DestroyCallbacks(Context inContext, Class<?> inActivityClass) {
			pContext = inContext;
			pActivityClass = inActivityClass;
		}

		@Override
		public void onActivityDestroyed(Activity inActivity) {

			if (inActivity.getClass() != pActivityClass) return;
			if (!inActivity.isFinishing() || inActivity.isChangingConfigurations()) return;

			mClear(pContext);
		}

		@Override public void onActivityCreated(Activity inActivity, Bundle inState) {}
		@Override public void onActivityStarted(Activity inActivity) {}
		@Override public void onActivityResumed(Activity inActivity) {}
		@Override public void onActivityPaused(Activity inActivity) {}
		@Override public void onActivityStopped(Activity inActivity) {}
		@Override public void onActivitySaveInstanceState(Activity inActivity, Bundle inState) {}
	}

	// Qt passes its activity as context (QAndroidApplication::context()).
	// A service context (no activity) has nothing to finish: no hook.
	private static synchronized void fDestroyRegister(Context inContext) {

		if (gDestroyCallbacks != null || !(inContext instanceof Activity)) return;

		Application oApplication = ((Activity) inContext).getApplication();
		if (oApplication == null) return;

		gDestroyCallbacks = new DestroyCallbacks(oApplication, inContext.getClass());
		oApplication.registerActivityLifecycleCallbacks(gDestroyCallbacks);
	}


	// ----------------------------------------
	// Helpers

	private static ClipboardManager fManager(Context inContext) {

		if (inContext == null) return null;
		return (ClipboardManager) inContext.getSystemService(Context.CLIPBOARD_SERVICE);
	}

	private static ClipData fSensitiveClip(CharSequence inText) {

		ClipData oClip = ClipData.newPlainText(cLabelSensitive, inText);

		PersistableBundle oExtras = new PersistableBundle();
		oExtras.putBoolean(cExtraIsSensitive, true);
		oClip.getDescription().setExtras(oExtras);

		return oClip;
	}

	private static long fTimestamp(ClipboardManager inManager) {

		try {
			ClipDescription oDescription = inManager.getPrimaryClipDescription();
			return oDescription == null ? 0 : oDescription.getTimestamp();
		} catch (SecurityException oException) {
			return 0;
		}
	}

	// Removes the primary clip. If the clip is still there (vendor
	// implementation ignoring the call), it is replaced with an empty
	// clip marked as sensitive. Writing is allowed in the background,
	// reading is not (Android 10+): there the check is skipped.
	private static void fClear(ClipboardManager inManager) {

		inManager.clearPrimaryClip();

		boolean oLeft = false;
		try {
			oLeft = inManager.hasPrimaryClip();
		} catch (SecurityException oException) {
			oLeft = false;
		}
		if (oLeft) {
			inManager.setPrimaryClip(fSensitiveClip(""));
		}
	}

	private static PendingIntent fExpireIntent(Context inContext, long inTimestamp, int inFlags) {

		Intent oIntent = new Intent(inContext, ExpireReceiver.class);
		oIntent.setAction(cExpireAction);
		oIntent.putExtra(cExpireTimestamp, inTimestamp);

		return PendingIntent.getBroadcast(
			inContext, cExpireRequest, oIntent, inFlags | PendingIntent.FLAG_IMMUTABLE
		);
	}

	private static void fExpireCheckReceiver(Context inContext) {

		if (gExpireReceiverChecked) return;
		gExpireReceiverChecked = true;

		try {
			inContext.getPackageManager().getReceiverInfo(
				new ComponentName(inContext, ExpireReceiver.class), 0
			);
		} catch (PackageManager.NameNotFoundException oException) {
			Log.w(cTag, "ExpireReceiver not in the application manifest (aclipboard.aar not in the package libs/ folder?), sensitive clips won't expire");
		}
	}

	private static synchronized void fExpireCancel(Context inContext) {

		PendingIntent oIntent = fExpireIntent(inContext, 0, PendingIntent.FLAG_NO_CREATE);
		if (oIntent == null) return;

		AlarmManager oAlarms = inContext.getSystemService(AlarmManager.class);
		if (oAlarms != null) oAlarms.cancel(oIntent);
		oIntent.cancel();
	}

	// Inexact alarm allowed in Doze (no exact alarm permission needed):
	// the system may deliver it somewhat later than inExpireTime under
	// battery optimization, never earlier.
	private static synchronized void fExpireSchedule(Context inContext, ClipboardManager inManager, int inExpireTime) {

		fExpireCancel(inContext);
		if (inExpireTime <= 0) return;

		fExpireCheckReceiver(inContext);

		AlarmManager oAlarms = inContext.getSystemService(AlarmManager.class);
		if (oAlarms == null) return;

		PendingIntent oIntent = fExpireIntent(
			inContext, fTimestamp(inManager), PendingIntent.FLAG_UPDATE_CURRENT
		);
		oAlarms.setAndAllowWhileIdle(
			AlarmManager.ELAPSED_REALTIME_WAKEUP,
			SystemClock.elapsedRealtime() + inExpireTime * 1000L,
			oIntent
		);
	}


	// ----------------------------------------
	// Register: installs the destruction hook (idempotent). Called by the
	// C++ driver when created; the copy functions call it too, so no clip
	// is set without it.

	public static boolean mRegister(Context inContext) {

		if (inContext == null) return false;
		fDestroyRegister(inContext);
		return true;
	}


	// ----------------------------------------
	// Clear: removes the primary clip at once, a sensitive one with a
	// pending expiry included, and cancels that expiry.

	public static boolean mClear(Context inContext) {

		ClipboardManager oManager = fManager(inContext);
		if (oManager == null) return false;

		fExpireCancel(inContext);
		fClear(oManager);
		return true;
	}


	// ----------------------------------------
	// Regular copy: replaces a sensitive clip, its pending expiry is
	// cancelled.

	public static boolean mCopyText(Context inContext, String inText) {

		ClipboardManager oManager = fManager(inContext);
		if (oManager == null || inText == null) return false;

		fDestroyRegister(inContext);
		fExpireCancel(inContext);
		oManager.setPrimaryClip(ClipData.newPlainText(cLabelText, inText));
		return true;
	}


	// ----------------------------------------
	// Sensitive copy: labeled "password" and flagged with IS_SENSITIVE,
	// which keyboards (clipboard history / suggestions), the Android 13+
	// copy preview and vendor clipboard sync services use to hide the
	// content and keep it out of history and sync. The text arrives as
	// char[] and is zeroed after it was handed to the clipboard service.
	// With inExpireTime (seconds) above 0 the clip is cleared after that
	// time by ExpireReceiver, even if the app is closed meanwhile.

	public static boolean mCopyTextSensitive(Context inContext, char[] inText, int inExpireTime) {

		try {
			ClipboardManager oManager = fManager(inContext);
			if (oManager == null || inText == null) return false;

			fDestroyRegister(inContext);
			oManager.setPrimaryClip(fSensitiveClip(CharBuffer.wrap(inText)));
			fExpireSchedule(inContext, oManager, inExpireTime);
			return true;
		} finally {
			if (inText != null) Arrays.fill(inText, '\0');
		}
	}


	// ----------------------------------------
	// Regular paste: first item coerced to text

	public static String mPastText(Context inContext) {

		ClipboardManager oManager = fManager(inContext);
		if (oManager == null || !oManager.hasPrimaryClip()) return null;

		ClipData oClip = oManager.getPrimaryClip();
		if (oClip == null || oClip.getItemCount() <= 0) return null;

		CharSequence oText = oClip.getItemAt(0).coerceToText(inContext);
		return oText == null ? null : oText.toString();
	}


	// ----------------------------------------
	// Sensitive paste: text clips only, the item's own text only (no
	// coerceToText, so no content URI / intent resolving through other
	// apps' providers). Returned as char[] so the caller can zero it.
	// The clipboard is cleared right after reading.

	public static char[] mPastTextSensitive(Context inContext) {

		ClipboardManager oManager = fManager(inContext);
		if (oManager == null || !oManager.hasPrimaryClip()) return null;

		ClipDescription oDescription = oManager.getPrimaryClipDescription();
		if (oDescription == null || !oDescription.hasMimeType("text/*")) return null;

		ClipData oClip = oManager.getPrimaryClip();
		if (oClip == null || oClip.getItemCount() <= 0) return null;

		CharSequence oText = oClip.getItemAt(0).getText();
		if (oText == null) return null;

		char[] oOutput = new char[oText.length()];
		TextUtils.getChars(oText, 0, oText.length(), oOutput, 0);

		mClear(inContext);
		return oOutput;
	}
}
