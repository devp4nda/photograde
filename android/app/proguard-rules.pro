# Suppress R8 warnings for unused optional ML Kit non-Latin OCR scripts.
# PhotoGrade uses only the Latin script recognizer (A-E letters & question numbers).
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
