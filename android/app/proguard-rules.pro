# HR360 ProGuard Rules for Security and Obfuscation

# Keep Flutter Engine
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }

# Keep Firebase and Security Libraries
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class androidx.biometric.** { *; }
-keep class androidx.security.crypto.** { *; }

# Keep encryption and security classes
-keep class javax.crypto.** { *; }
-keep class java.security.** { *; }

# Keep model classes (data models)
-keep class * implements java.io.Serializable { *; }
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

# Keep JSON serialization
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Remove debug information
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
}

# Obfuscation settings
-dontusemixedcaseclassnames
-dontskipnonpubliclibraryclasses
-verbose
-optimizations !code/simplification/arithmetic,!code/simplification/cast,!field/*,!class/merging/*
-optimizationpasses 5
-allowaccessmodification

# Security: Remove stack traces in production
-renamesourcefileattribute SourceFile
-keepattributes SourceFile,LineNumberTable

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Network security
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn javax.annotation.**
-dontwarn org.conscrypt.**

# Keep WebView related classes
-keepclassmembers class fqcn.of.javascript.interface.for.webview {
   public *;
}

# Keep custom exceptions for error handling
-keep public class * extends java.lang.Exception

# Remove sensitive information from crash reports
-assumenosideeffects class java.lang.System {
    public static void setProperty(java.lang.String, java.lang.String);
    public static java.lang.String getProperty(java.lang.String);
}

# SSL/TLS Security
-keep class org.apache.http.** { *; }
-keep class javax.net.ssl.** { *; }

# Additional security measures
-printmapping mapping.txt
-printusage usage.txt
-printseeds seeds.txt