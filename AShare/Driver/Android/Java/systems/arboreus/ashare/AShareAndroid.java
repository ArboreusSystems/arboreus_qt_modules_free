/* -------------------------------------------------------------------
 *  @doc
 *  @notice Android part of AShare: sharing, received text queue, JNI bridge
 *
 *  @copyright Arboreus (http://arboreus.systems)
 *  @author Alexandr Kirilov (http://alexandr.kirilov.me)
 *  @created 22/12/2026
 * */// --------------------------------------------------------------

package systems.arboreus.ashare;

import android.app.Activity;
import android.app.Application;
import android.app.PendingIntent;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.WindowManager;

import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.Arrays;


// -----------
/*
	Coordinator of sharing on Android and the bridge between Java and C++. The
	C++ side is AShareDriverAndroid (asharedriverandroid.cpp).

	The other classes of the package:
	- AShareSecurePicker: application picker for sensitive text;
	- AShareReceiveActivity: receives text shared by other applications;
	- AShareChosenReceiver: receives the target chosen in the system share
	  sheet.

	The whole state is static and is used on the Android main thread only, so it
	has no locks. The public methods can be called from any thread: they post
	their work to the main thread and return at once. Calls made one after
	another from the same thread are executed in the same order.

	Only one sharing is possible at a time. Every sharing that was started ends
	with one call of nativeFinished or nativeError.
*/

public final class AShareAndroid {

	// Time for the choice broadcast to arrive after the share sheet is closed
	private static final long A_CHOICE_DELAY = 1000;

	// Numeric values match ARB::AEnumShareError::AShareError in aenumshareerror.h
	static final int A_ERROR_ALREADY_IN_PROGRESS = 4;
	static final int A_ERROR_NO_ALLOWED_TARGETS = 5;
	static final int A_ERROR_NO_MATCHING_TARGET = 6;
	static final int A_ERROR_TARGET_UNAVAILABLE = 7;
	static final int A_ERROR_NO_PRESENTER = 8;
	static final int A_ERROR_SYSTEM = 12;

	// Texts kept until mInit, the oldest one is dropped
	private static final int A_INBOX_LIMIT = 8;

	private static final Handler pHandler = new Handler(Looper.getMainLooper());
	private static final ArrayDeque<String> pInbox = new ArrayDeque<>();

	private static volatile int pMaxIncomingTextBytes = 256 * 1024;
	private static boolean pIsReady = false;
	private static boolean pIsSharing = false;
	private static long pSessionId = 0;
	private static Watcher pWatcher = null;


	// -----------
	/*
		Not used: the class has static members only.
	*/

	private AShareAndroid() {}


	// -----------
	/*
		Callbacks implemented in asharedriverandroid.cpp and registered by the
		constructor of AShareDriverAndroid. The names and the types must be the
		same in both files. Called on the Android main thread, C++ passes them to
		the Qt thread by a queued call.

		- nativeTextReceived: text from another application, signal
		  sgTextReceived;
		- nativeFinished: true and the package name of the target, or false and
		  an empty string after a cancel, signal sgFinished;
		- nativeError: message for the developer, never contains the text, signal
		  sgError.
	*/

	private static native void nativeTextReceived(String inText);
	private static native void nativeFinished(boolean inCompleted, String inActivityType);
	private static native void nativeError(int inCode, String inMessage);


	// -----------
	/*
		Starts delivery of received text. The text received before this call is
		delivered at once, in the order it came.
	*/

	public static void mInit() {

		pHandler.post(() -> {
			pIsReady = true;
			while (!pInbox.isEmpty()) {
				nativeTextReceived(pInbox.poll());
			}
		});
	}


	// -----------
	/*
		Shares text with the system share sheet. The text is UTF-8.

		The application itself is excluded from the targets. The chosen target is
		reported by AShareChosenReceiver. The share sheet doesn't report a
		cancel, it is detected by Watcher.

		A completed sharing means that a target was chosen: Android doesn't
		report whether the target has really sent the text.
	*/

	public static void mShareText(Context inContext, byte[] inText) {

		pHandler.post(() -> {

			Activity oActivity = mStart(inContext);
			if (oActivity == null) {
				return;
			}

			Intent oSend = new Intent(Intent.ACTION_SEND)
				.setType("text/plain")
				.putExtra(Intent.EXTRA_TEXT, new String(inText, StandardCharsets.UTF_8));

			// The system adds the choice to the intent: mutable, explicit, not exported
			int oFlags = PendingIntent.FLAG_UPDATE_CURRENT;
			if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
				oFlags |= PendingIntent.FLAG_MUTABLE;
			}
			PendingIntent oChosen = PendingIntent.getBroadcast(
				oActivity, 0, new Intent(oActivity, AShareChosenReceiver.class), oFlags
			);

			Intent oChooser = Intent.createChooser(oSend, null, oChosen.getIntentSender());
			oChooser.putExtra(Intent.EXTRA_EXCLUDE_COMPONENTS, new ComponentName[] {
				new ComponentName(oActivity, AShareReceiveActivity.class)
			});

			pWatcher = new Watcher(oActivity);
			oActivity.getApplication().registerActivityLifecycleCallbacks(pWatcher);

			try {
				oActivity.startActivity(oChooser);
			} catch (RuntimeException oException) {
				mFail(A_ERROR_SYSTEM, "Text can't be shared: " + oException.getClass().getSimpleName());
			}
		});
	}


	// -----------
	/*
		Sets or clears FLAG_SECURE of the activity window. While it is set, the
		picture of the application in Recents is empty, and screenshots and
		screen recording are not possible. Does nothing when the context is not
		an activity.
	*/

	public static void mSetPrivacyScreenEnabled(Context inContext, boolean inIsEnabled) {

		pHandler.post(() -> {
			if (!(inContext instanceof Activity)) {
				return;
			}
			if (inIsEnabled) {
				((Activity) inContext).getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
			} else {
				((Activity) inContext).getWindow().clearFlags(WindowManager.LayoutParams.FLAG_SECURE);
			}
		});
	}


	// -----------
	/*
		Sets the maximum accepted size in UTF-8 bytes for incoming shared text.
	*/

	public static void mSetMaxIncomingTextBytes(int inBytes) {

		if (inBytes > 0) {
			pMaxIncomingTextBytes = inBytes;
		}
	}


	static int mMaxIncomingTextBytes() {

		return pMaxIncomingTextBytes;
	}


	// -----------
	/*
		Shares sensitive text with the secure picker instead of the system share
		sheet. The text is UTF-8. The title is shown instead of the text.

		The allowed packages are separated by "\n", the format of an entry is
		described in AShareSecurePicker. Null or empty allows none, the sharing
		ends with an error.

		The text, the title and the list come in one call and are never stored
		here: a sharing can't be started with the list of another one.

		The array is wiped when the picker is closed, and also when the sharing
		can't be started.
	*/

	public static void mShareTextSensitive(
		Context inContext, byte[] inText, String inTitle, String inAllowed
	) {

		pHandler.post(() -> {

			Activity oActivity = mStart(inContext);
			if (oActivity == null) {
				Arrays.fill(inText, (byte) 0);
				return;
			}
			new AShareSecurePicker(oActivity, pSessionId, inText, inTitle, inAllowed).mShow();
		});
	}


	// -----------
	/*
		Receives text from another application, called by AShareReceiveActivity.

		After mInit the text is delivered at once. Before it the text is kept in
		memory: the last A_INBOX_LIMIT texts, the oldest one is dropped, so other
		applications can't fill the memory of the process.
	*/

	static void mReceive(String inText) {

		if (pIsReady) {
			nativeTextReceived(inText);
		} else {
			while (pInbox.size() >= A_INBOX_LIMIT) {
				pInbox.poll();
			}
			pInbox.add(inText);
		}
	}


	// -----------
	/*
		Ends the current sharing with nativeFinished. Does nothing when there is
		no sharing: the picker and the watcher can call it again after the
		result.
	*/

	static void mFinish(boolean inCompleted, String inActivityType) {

		if (!pIsSharing) {
			return;
		}
		mStop();
		nativeFinished(inCompleted, inActivityType);
	}

	static void mFinish(long inSessionId, boolean inCompleted, String inActivityType) {

		if (!pIsSharing || pSessionId != inSessionId) {
			return;
		}
		mStop();
		nativeFinished(inCompleted, inActivityType);
	}


	// -----------
	/*
		Ends the current sharing with nativeError. The message must not contain
		the shared text.
	*/

	static void mFail(int inCode, String inMessage) {

		mStop();
		nativeError(inCode, inMessage);
	}


	// -----------
	/*
		Begins a sharing and returns the activity to share from.

		Reports an error and returns null when another sharing is in progress, or
		the context is not an activity, or the activity is already closing.
	*/

	private static Activity mStart(Context inContext) {

		if (pIsSharing) {
			nativeError(A_ERROR_ALREADY_IN_PROGRESS, "Sharing is already in progress");
			return null;
		}
		if (!(inContext instanceof Activity)
			|| ((Activity) inContext).isFinishing()
			|| ((Activity) inContext).isDestroyed()
		) {
			nativeError(A_ERROR_NO_PRESENTER, "No activity to share from");
			return null;
		}
		pIsSharing = true;
		++pSessionId;
		return (Activity) inContext;
	}


	// -----------
	/*
		Clears the state of the sharing and unregisters the watcher of the
		activity.
	*/

	private static void mStop() {

		pIsSharing = false;
		if (pWatcher != null) {
			pWatcher.pActivity.getApplication().unregisterActivityLifecycleCallbacks(pWatcher);
			pWatcher = null;
		}
	}


	// -----------
	/*
		Detects a cancel of the system share sheet, which is not reported by
		Android.

		The activity is paused while the share sheet is open. When it is resumed
		and no target is reported in A_CHOICE_DELAY milliseconds, the sharing is
		finished as canceled. The delay is needed because the broadcast with the
		chosen target can come after the activity is resumed.
	*/

	private static final class Watcher implements Application.ActivityLifecycleCallbacks {

		private final Activity pActivity;
		private boolean pIsPaused = false;


		// -----------
		/*
			Takes the activity from which the share sheet is opened.
		*/

		Watcher(Activity inActivity) {
			pActivity = inActivity;
		}


		// -----------
		/*
			The share sheet has covered the activity.
		*/

		@Override
		public void onActivityPaused(Activity inActivity) {
			if (inActivity == pActivity) {
				pIsPaused = true;
			}
		}


		// -----------
		/*
			The share sheet is closed: waits for the chosen target, then finishes
			the sharing as canceled. Does nothing when this sharing has already
			ended or another one has begun.
		*/

		@Override
		public void onActivityResumed(Activity inActivity) {
			if (inActivity == pActivity && pIsPaused) {
				pHandler.postDelayed(() -> {
					if (pWatcher == this) {
						mFinish(false, "");
					}
				}, A_CHOICE_DELAY);
			}
		}


		// -----------
		/*
			The activity is closed during the sharing: finished as canceled.
		*/

		@Override
		public void onActivityDestroyed(Activity inActivity) {
			if (inActivity == pActivity) {
				mFinish(false, "");
			}
		}


		// -----------
		/*
			The other callbacks are required by the interface and not used.
		*/

		@Override
		public void onActivityCreated(Activity inActivity, Bundle inState) {}

		@Override
		public void onActivityStarted(Activity inActivity) {}

		@Override
		public void onActivityStopped(Activity inActivity) {}

		@Override
		public void onActivitySaveInstanceState(Activity inActivity, Bundle inState) {}
	}
}
