class AppConstants {
  // If your phone is connected to the same Wi-Fi as your PC, use your PC's IP address:
  // PC IP: 192.168.31.61
  //
  // Alternatively, if you have phone connected via USB debugging, run:
  //   adb reverse tcp:3000 tcp:3000
  // and you can use http://localhost:3000/api/v1
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://192.168.31.61:3000/api/v1',
  );

  static const String appName = 'HealthApp';
}
