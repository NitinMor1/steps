class AppConstants {
  // If your phone is connected to the same Wi-Fi as your PC, use your PC's IP address:
  // PC IP: 192.168.31.61
  //
  // Alternatively, if you have phone connected via USB debugging, run:
  //   adb reverse tcp:3000 tcp:3000
  // and you can use http://localhost:3000/api/v1
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://steps-g6p3.onrender.com/api/v1',
  );

  static const String appName = 'WalkIndia';

  // OAuth 2.0 Web Client ID from Google Cloud Console / Firebase Console
  // Required so that google_sign_in returns an idToken for backend verification.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '341664137958-dqa1momq65fnojcf60v603mnb644sosj.apps.googleusercontent.com',
  );
}
