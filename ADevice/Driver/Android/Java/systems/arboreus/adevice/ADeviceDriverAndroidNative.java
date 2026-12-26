// ----------------------------------------------------------
//  ADeviceDriverAndroidNative
//
//  @copyright Arboreus (http://arboreus.systems)
//  @author Alexandr Kirilov (http://alexandr.kirilov.me)
//  @created 26/12/2026
//
//  Native device part used by adevicedriverandroid.cpp (JNI).
//  Linked into the application Android sources by fAddAndroidLibrary
//  (ACMake AAndroid.cmake). Android API 30+, androidx.core.
//
//  Minified builds: JNI entry points are kept by the R8 / ProGuard rules
//  of Driver/Android/consumer-rules.pro (proguard.txt of adevice.aar).
// ----------------------------------------------------------

package systems.arboreus.adevice;

import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.graphics.Rect;
import android.os.Build;
import android.provider.Settings;
import android.view.Window;
import android.view.WindowInsets;
import android.view.WindowManager;

import androidx.core.view.WindowCompat;

public final class ADeviceDriverAndroidNative {

	private ADeviceDriverAndroidNative() {}


	// ----------------------------------------
	// Device type, values of AEnumDeviceType::ADeviceType: 0 undefined,
	// 1 phone, 2 tablet, 3 desktop. Desktop is a device declaring the PC
	// feature (Chromebook), tablet a screen with a smallest side of 600dp
	// or more. The whole screen is measured, also in split screen mode.

	public static int mType(Context inContext) {

		if (inContext == null) return 0;
		if (inContext.getPackageManager().hasSystemFeature(PackageManager.FEATURE_PC)) return 3;

		WindowManager oManager = inContext.getSystemService(WindowManager.class);
		if (oManager == null) return 0;

		Rect oBounds = oManager.getMaximumWindowMetrics().getBounds();
		float oDensity = inContext.getResources().getDisplayMetrics().density;

		return Math.min(oBounds.width(), oBounds.height()) / oDensity >= 600 ? 2 : 1;
	}


	// ----------------------------------------
	// Status bar style: inAppearance true for dark icons on a light status
	// bar, false for light icons. May be called from any thread, applied on
	// the Android main thread. A context without a window (service) is
	// ignored.

	public static void mStatusBarStyle(Context inContext, boolean inAppearance) {

		if (!(inContext instanceof Activity)) return;

		final Activity oActivity = (Activity) inContext;
		oActivity.runOnUiThread(new Runnable() {
			@Override
			public void run() {

				Window oWindow = oActivity.getWindow();
				if (oWindow == null) return;

				WindowCompat.getInsetsController(oWindow, oWindow.getDecorView())
					.setAppearanceLightStatusBars(inAppearance);
			}
		});
	}


	// ----------------------------------------
	// Vendor

	public static String mVendor() {

		return Build.MANUFACTURER;
	}


	// ----------------------------------------
	// Brand

	public static String mBrand() {

		return Build.BRAND;
	}


	// ----------------------------------------
	// Unique id: ANDROID_ID, unique for the device, user and application
	// signing key. Kept after reinstall, changed by a factory reset. Null
	// when not available.

	public static String mUniqueId(Context inContext) {

		if (inContext == null) return null;
		return Settings.Secure.getString(inContext.getContentResolver(), Settings.Secure.ANDROID_ID);
	}


	// ----------------------------------------
	// Keyboard height in physical pixels, 0 when the keyboard is hidden or
	// the window insets are not available

	public static int mKeyboardHeight(Context inContext) {

		if (!(inContext instanceof Activity)) return 0;

		Window oWindow = ((Activity) inContext).getWindow();
		if (oWindow == null) return 0;

		WindowInsets oInsets = oWindow.getDecorView().getRootWindowInsets();
		if (oInsets == null) return 0;

		return oInsets.getInsets(WindowInsets.Type.ime()).bottom;
	}
}
