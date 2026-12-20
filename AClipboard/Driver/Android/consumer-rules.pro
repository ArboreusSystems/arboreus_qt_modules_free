# ----------------------------------------------------------
#  AClipboard consumer R8 / ProGuard rules
#
#  Packed into aclipboard.aar as proguard.txt by fAndroidAddLibrary
#  (ACMake AAndroid.cmake, PROGUARD argument). Gradle merges the rules of
#  every AAR in the package libs/ folder into the application's R8 run,
#  so they apply as soon as the application enables minification
#  (android.buildTypes.release.minifyEnabled true), without editing its
#  own proguard-rules.pro.
#
#  Only the entry points reached from outside Java are kept: the private
#  helpers and the lifecycle callbacks class are referenced from Java
#  and stay free for R8 to shrink, inline and rename.
# ----------------------------------------------------------


# JNI entry points: aclipboarddriverandroid.cpp looks the class and its
# methods up by name and signature (_A_ACLIPBOARD_ANDROID_JAVA_CLASS,
# "(Landroid/content/Context;)Z", ...). Nothing in Java calls them, so R8
# would remove them, rename them or rewrite their signatures.
# Every public static method is kept, a new entry point needs no rule.
-keep class systems.arboreus.aclipboard.AClipboardDriverAndroidNative {
	public static <methods>;
}

# Expiry receiver: declared by name in the library manifest and
# instantiated by the system through its public no argument constructor
# (AlarmManager broadcast). AAPT2 derives the same rule from the merged
# manifest; stated here so the receiver survives builds where it doesn't.
-keep class systems.arboreus.aclipboard.AClipboardDriverAndroidNative$ExpireReceiver {
	public <init>();
	public void onReceive(android.content.Context, android.content.Intent);
}
