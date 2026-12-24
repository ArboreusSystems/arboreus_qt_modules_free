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
//  screen, QCoreApplication::quit(), Activity.finish()), a sensitive clip
//  is cleared right away through Application.ActivityLifecycleCallbacks,
//  whatever expiry is pending for it. Any other clip is left alone.
//
//  Exceptions: ClipboardManager reports system side failures (too large
//  binder transaction, dead system process) as plain RuntimeException and
//  refusals as SecurityException, so RuntimeException is caught around
//  its calls.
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
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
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

	// Expiry alarm: one at a time (same request code, a new one replaces
	// the previous), the clip timestamp travels in the intent
	private static final String cExpireAction = "systems.arboreus.aclipboard.action.EXPIRE";
	private static final String cExpireTimestamp = "systems.arboreus.aclipboard.extra.TIMESTAMP";
	private static final int cExpireRequest = 0x41434C50;

	private static boolean gExpireReceiverChecked = false;

	// In-process expiry alarm, null when none is pending
	private static AlarmManager.OnAlarmListener gExpireListener = null;

	// Last sensitive clip set by this process. Its timestamp is 0 when it
	// could not be read back.
	private static boolean gSensitive = false;
	private static long gSensitiveTimestamp = 0;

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

			fExpire(inContext, oManager, inIntent.getLongExtra(cExpireTimestamp, 0));
		}
	}


	// ----------------------------------------
	// Destruction hook: a sensitive clip is cleared at once when the Qt
	// activity (the activity class the library was first called from)
	// is destroyed because it finishes, not on a configuration change
	// recreation nor when the system reclaims a background activity.
	// Any pending expiry is cancelled with it. A process killed without
	// onDestroy (swiped away in the background, low memory) is left to the
	// expiry alarm.
	// The clip can be identified only while the app has the focus, which is
	// gone in onActivityDestroyed: a clip replaced by another app is
	// noticed in onActivityPaused and onActivityResumed, when it can be read
	// there.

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

			mClearSensitive(pContext);
		}

		@Override public void onActivityCreated(Activity inActivity, Bundle inState) {}
		@Override public void onActivityStarted(Activity inActivity) {}
		@Override
		public void onActivityResumed(Activity inActivity) {

			if (inActivity.getClass() == pActivityClass) fSensitiveCheck(pContext);
		}

		@Override
		public void onActivityPaused(Activity inActivity) {

			if (inActivity.getClass() == pActivityClass) fSensitiveCheck(pContext);
		}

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

	// Alarms outlive the activity: they are bound to the application
	private static Context fApplicationContext(Context inContext) {

		Context oApplication = inContext.getApplicationContext();
		return oApplication == null ? inContext : oApplication;
	}

	private static ClipData fSensitiveClip(CharSequence inText) {

		ClipData oClip = ClipData.newPlainText(cLabelSensitive, inText);

		PersistableBundle oExtras = new PersistableBundle();
		// Compile-time constant (compileSdk 33+), inlined: works on API 30-32
		oExtras.putBoolean(ClipDescription.EXTRA_IS_SENSITIVE, true);
		oClip.getDescription().setExtras(oExtras);

		return oClip;
	}

	private static long fTimestamp(ClipboardManager inManager) {

		try {
			ClipDescription oDescription = inManager.getPrimaryClipDescription();
			return oDescription == null ? 0 : oDescription.getTimestamp();
		} catch (RuntimeException oException) {
			return 0;
		}
	}

	// Removes the primary clip. If the clip is still there (vendor
	// implementation refusing or ignoring the call), it is replaced with an
	// empty clip marked as sensitive. Writing is allowed in the background,
	// reading is not (Android 10+): there the check is skipped.
	private static boolean fClear(ClipboardManager inManager) {

		boolean oLeft = false;
		try {
			inManager.clearPrimaryClip();
			oLeft = inManager.hasPrimaryClip();
		} catch (RuntimeException oException) {
			Log.w(cTag, "Can't clear the clipboard: " + oException.getClass().getSimpleName());
			oLeft = true;
		}
		if (!oLeft) return true;

		try {
			inManager.setPrimaryClip(fSensitiveClip(""));
			return true;
		} catch (RuntimeException oException) {
			Log.w(cTag, "Can't replace the clipboard content: " + oException.getClass().getSimpleName());
			return false;
		}
	}

	private static synchronized void fSensitiveForget() {

		gSensitive = false;
		gSensitiveTimestamp = 0;
	}

	// Forgets the sensitive clip, with its pending expiry, if another clip
	// is known to have replaced it. When the clipboard can't be read (no
	// focus) it is assumed to be still there.
	private static synchronized boolean fSensitiveCheck(Context inContext) {

		if (!gSensitive) return false;

		ClipboardManager oManager = fManager(inContext);
		if (oManager == null) return false;

		if (fReplaced(oManager, gSensitiveTimestamp)) {
			fSensitiveForget();
			fExpireCancel(inContext);
			return false;
		}
		return true;
	}

	private static boolean fReplaced(ClipboardManager inManager, long inTimestamp) {

		long oCurrent = fTimestamp(inManager);
		return inTimestamp != 0 && oCurrent != 0 && oCurrent != inTimestamp;
	}

	// Expiry time reached (in-process or broadcast alarm, whichever comes
	// first). After a failed clear the state is kept: the other alarm and
	// the destruction hook try again.
	private static synchronized void fExpire(Context inContext, ClipboardManager inManager, long inTimestamp) {

		// Late alarm of an older sensitive clip: the newer one has its own
		if (gSensitive && gSensitiveTimestamp != inTimestamp) return;

		if (!fReplaced(inManager, inTimestamp) && !fClear(inManager)) return;

		fSensitiveForget();
		fExpireCancel(inContext);
	}

	private static PendingIntent fExpireIntent(Context inContext, long inTimestamp, int inFlags) {

		Context oContext = fApplicationContext(inContext);
		Intent oIntent = new Intent(oContext, ExpireReceiver.class);
		oIntent.setAction(cExpireAction);
		oIntent.putExtra(cExpireTimestamp, inTimestamp);

		return PendingIntent.getBroadcast(
			oContext, cExpireRequest, oIntent, inFlags | PendingIntent.FLAG_IMMUTABLE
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

		AlarmManager oAlarms = fApplicationContext(inContext).getSystemService(AlarmManager.class);

		if (gExpireListener != null) {
			if (oAlarms != null) oAlarms.cancel(gExpireListener);
			gExpireListener = null;
		}

		PendingIntent oIntent = fExpireIntent(inContext, 0, PendingIntent.FLAG_NO_CREATE);
		if (oIntent == null) return;

		if (oAlarms != null) oAlarms.cancel(oIntent);
		oIntent.cancel();
	}

	// Two alarms, the first one delivered clears the clip:
	// - a broadcast, delivered also in Doze and after the process was killed.
	//   Exact where the system allows it: always on Android 11, later only
	//   if the application holds SCHEDULE_EXACT_ALARM or USE_EXACT_ALARM (its
	//   own decision, see AndroidManifest.xml). Else inexact: it may come
	//   minutes late;
	// - an in-process listener, exact without any permission, but deferred
	//   in Doze and lost with the process. It covers the usual short expiry,
	//   over before the device enters Doze.
	private static synchronized void fExpireSchedule(Context inContext, int inExpireTime, long inTimestamp) {

		fExpireCancel(inContext);
		if (inExpireTime <= 0) return;

		fExpireCheckReceiver(inContext);

		final Context oContext = fApplicationContext(inContext);
		AlarmManager oAlarms = oContext.getSystemService(AlarmManager.class);
		if (oAlarms == null) return;

		long oTime = SystemClock.elapsedRealtime() + inExpireTime * 1000L;

		try {
			fExpireScheduleBroadcast(oAlarms, oTime, fExpireIntent(
				oContext, inTimestamp, PendingIntent.FLAG_UPDATE_CURRENT
			));
		} catch (RuntimeException oException) {
			Log.w(cTag, "Can't schedule the expiry broadcast: " + oException.getClass().getSimpleName());
		}

		AlarmManager.OnAlarmListener oListener = new AlarmManager.OnAlarmListener() {
			@Override
			public void onAlarm() {
				fExpireListener(this, oContext, inTimestamp);
			}
		};
		try {
			oAlarms.setExact(
				AlarmManager.ELAPSED_REALTIME_WAKEUP, oTime, cTag, oListener,
				new Handler(Looper.getMainLooper())
			);
			gExpireListener = oListener;
		} catch (RuntimeException oException) {
			Log.w(cTag, "Can't schedule the in-process expiry: " + oException.getClass().getSimpleName());
		}
	}

	private static void fExpireScheduleBroadcast(AlarmManager inAlarms, long inTime, PendingIntent inIntent) {

		if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || inAlarms.canScheduleExactAlarms()) {
			try {
				inAlarms.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, inTime, inIntent);
				return;
			} catch (SecurityException oException) {
				// Permission revoked meanwhile: inexact alarm below
			}
		}
		inAlarms.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, inTime, inIntent);
	}

	// A listener already queued when it was cancelled is ignored
	private static synchronized void fExpireListener(AlarmManager.OnAlarmListener inListener, Context inContext, long inTimestamp) {

		if (gExpireListener != inListener) return;
		gExpireListener = null;

		ClipboardManager oManager = fManager(inContext);
		if (oManager != null) fExpire(inContext, oManager, inTimestamp);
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
	// pending expiry included, and cancels that expiry. If the system
	// refuses, returns false and leaves the expiry pending.

	public static synchronized boolean mClear(Context inContext) {

		ClipboardManager oManager = fManager(inContext);
		if (oManager == null) return false;

		if (!fClear(oManager)) return false;

		fSensitiveForget();
		fExpireCancel(inContext);
		return true;
	}


	// ----------------------------------------
	// Clear sensitive: as Clear, only if a sensitive clip was set by this
	// process and no other clip is known to have replaced it. Returns true
	// if it was cleared.

	public static synchronized boolean mClearSensitive(Context inContext) {

		if (inContext == null) return false;
		return fSensitiveCheck(inContext) && mClear(inContext);
	}


	// ----------------------------------------
	// Regular copy: replaces a sensitive clip, its pending expiry is
	// cancelled. Returns false, leaving the clipboard and that expiry as
	// they are, if the system refuses the clip (e.g. too large).

	public static synchronized boolean mCopyText(Context inContext, String inText) {

		ClipboardManager oManager = fManager(inContext);
		if (oManager == null || inText == null) return false;

		fDestroyRegister(inContext);
		try {
			oManager.setPrimaryClip(ClipData.newPlainText(cLabelText, inText));
		} catch (RuntimeException oException) {
			Log.w(cTag, "Can't copy text: " + oException.getClass().getSimpleName());
			return false;
		}
		fSensitiveForget();
		fExpireCancel(inContext);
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

	public static synchronized boolean mCopyTextSensitive(Context inContext, char[] inText, int inExpireTime) {

		try {
			ClipboardManager oManager = fManager(inContext);
			if (oManager == null || inText == null) return false;

			fDestroyRegister(inContext);
			oManager.setPrimaryClip(fSensitiveClip(CharBuffer.wrap(inText)));
			gSensitive = true;
			gSensitiveTimestamp = fTimestamp(oManager);
			fExpireSchedule(inContext, inExpireTime, gSensitiveTimestamp);
			return true;
		} catch (RuntimeException oException) {
			Log.w(cTag, "Can't copy sensitive text: " + oException.getClass().getSimpleName());
			return false;
		} finally {
			if (inText != null) Arrays.fill(inText, '\0');
		}
	}


	// ----------------------------------------
	// Regular paste: first item coerced to text. Null when the clip can't
	// be read, e.g. a content URI the app has no access to.

	public static String mPastText(Context inContext) {

		ClipboardManager oManager = fManager(inContext);
		if (oManager == null) return null;

		try {
			ClipData oClip = oManager.getPrimaryClip();
			if (oClip == null || oClip.getItemCount() <= 0) return null;

			CharSequence oText = oClip.getItemAt(0).coerceToText(inContext);
			return oText == null ? null : oText.toString();
		} catch (RuntimeException oException) {
			Log.w(cTag, "Can't paste text: " + oException.getClass().getSimpleName());
			return null;
		}
	}


	// ----------------------------------------
	// Sensitive paste: text/plain clips only, the item's own text only (no
	// coerceToText, so no content URI / intent resolving through other
	// apps' providers). Returned as char[] so the caller can zero it.
	// The clipboard is cleared right after reading; synchronized with the
	// copy functions, so a text copied meanwhile by another thread is not
	// the one cleared.

	public static synchronized char[] mPastTextSensitive(Context inContext) {

		ClipboardManager oManager = fManager(inContext);
		if (oManager == null) return null;

		char[] oOutput = null;
		try {
			ClipDescription oDescription = oManager.getPrimaryClipDescription();
			if (oDescription == null || !oDescription.hasMimeType(ClipDescription.MIMETYPE_TEXT_PLAIN)) return null;

			ClipData oClip = oManager.getPrimaryClip();
			if (oClip == null || oClip.getItemCount() <= 0) return null;

			CharSequence oText = oClip.getItemAt(0).getText();
			if (oText == null) return null;

			oOutput = new char[oText.length()];
			TextUtils.getChars(oText, 0, oText.length(), oOutput, 0);
		} catch (RuntimeException oException) {
			Log.w(cTag, "Can't paste sensitive text: " + oException.getClass().getSimpleName());
			if (oOutput != null) Arrays.fill(oOutput, '\0');
			return null;
		}

		mClear(inContext);
		return oOutput;
	}
}
