# ML Kit Text Recognition
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.tasks.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }

# Flutter Wrapper
-keep class com.google.mlkit.vision.text.** { *; }

# Prevent warnings
-dontwarn com.google.mlkit.**
