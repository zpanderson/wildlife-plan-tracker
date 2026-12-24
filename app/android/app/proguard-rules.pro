# Rules for the release build's R8, which Flutter's Gradle plugin turns on
# and gives this file to when it exists.

# S14-7: google_mlkit_text_recognition names ML Kit's recognizers for four
# other scripts, which it doesn't bring and the app never asks for. R8 stops
# the build on a class it can't find.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
