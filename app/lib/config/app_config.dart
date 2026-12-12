class AppConfig {
  static const String supabaseUrl = 'https://nqwgbuzgmonafgzzojus.supabase.co';
  static const String supabasePublishableKey =
      'sb_publishable_lFajEvTQc4ABLzuckWFWLQ_54VWA8Lq';

  // Use 10.0.2.2 for Android Emulator.
  // If testing on a physical phone over Wi-Fi, replace with your PC's IPv4 (e.g., http://192.168.1.5:8000)
  // and run uvicorn with: uvicorn main:app --host 0.0.0 --reload
  static const String backendBaseUrl = 'http://10.46.33.20:8000';
}
