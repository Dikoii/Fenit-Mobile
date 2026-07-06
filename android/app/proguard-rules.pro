# tflite_flutter references the optional GPU delegate, which isn't bundled.
# Safe to ignore at R8 time -- app falls back to CPU delegate at runtime.
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options
-dontwarn org.tensorflow.lite.gpu.**
