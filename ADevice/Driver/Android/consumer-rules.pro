# ----------------------------------------------------------
#  ADevice consumer R8 / ProGuard rules
#
#  Packed into adevice.aar as proguard.txt by fAddAndroidLibrary
#  (ACMake AAndroid.cmake, PROGUARD argument).
# ----------------------------------------------------------


# JNI entry points: adevicedriverandroid.cpp looks the class and its
# methods up by name and signature (_A_ADEVICE_ANDROID_JAVA_CLASS).
# Nothing in Java calls them, so R8 would remove or rename them.
-keep class systems.arboreus.adevice.ADeviceDriverAndroidNative {
	public static <methods>;
}
