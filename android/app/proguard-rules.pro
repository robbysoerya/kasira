# Flutter & Plugin R8/ProGuard rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep SQLite3 / FFI native symbols
-keep class * extends com.sun.jna.** { *; }

# Keep Huawei HMS Account & Drive classes when built in hms flavor
-ignorewarnings
-keepattributes *Annotation*
-keepattributes Exceptions
-keepattributes InnerClasses
-keepattributes Signature
-keep class com.huawei.hms.** { *; }
-keep class com.huawei.agconnect.** { *; }
