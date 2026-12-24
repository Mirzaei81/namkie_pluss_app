// ============================================================
// RecycleLink — API Configuration
// آدرس بک‌اند و WebSocket. در زمان build می‌توانید override کنید:
//   flutter build apk --release \
//     --dart-define=API_BASE_URL=https://api.your-domain.com \
//     --dart-define=WS_URL=wss://api.your-domain.com
// ============================================================
class ApiConfig {
  /// Base URL of REST API (no trailing slash)
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://namakiplus.ir',
    // 10.0.2.2:4000
  );
  static const isSupabase = false;
  static const validStatus = ["completed", "paid", "accepted"];
  static const delimeter = '،';

  /// Base URL for Socket.IO connection
  static const String wsUrl = String.fromEnvironment(
    'WS_URL',
    defaultValue: 'http://localhost:1234',
  );

  /// HTTP request timeout
  static const Duration timeout = Duration(seconds: 25);
  static const Duration pullDuration = Duration(seconds: 5);

  /// Number of automatic retries for transient errors
  static const int maxRetries = 2;
  static const int maxMapCalls = 50;
  static const Duration mapCallDuration = Duration(days: 1);

  /// API version
  static const String appVersion = '2.0.0';

  /// Persistent storage keys
  static const String kTokenKey = 'rl_user_token';
  static const String kUserKey = 'rl_user_profile';
  static const String kFcmKey = 'rl_fcm_token';

  // ---------- Endpoints ----------
  static const otpRequest = '/api/otp/request';
  static const otpVerify = '/api/otp/verify';
  static const otpResend = '/api/otp/resend';

  static const publicConfig = '/api/public/config';
  static const publicMe = '/api/public/me';
  static const publicCategories = '/api/public/categories';
  static const publicHealth = '/api/public/health';
  static const publicNearby = '/api/public/requests/nearby';

  static const requestsList = '/api/requests';
  static const requestsAll = '/api/requests?all=true';
  static const requestsCreate = '/api/requests';
  static const requestsUpadre = '/api/requests';
  static const requestDetail = '/api/requests/'; // + :id

  static const paymentsInit = '/api/payments/init';
  static const paymentsHistory = '/api/payments/history';
  static const paymentsWallet = '/api/payments/wallet';

  static const mapProviders = '/api/maps/providers';
  static const mapReverse = '/api/maps/reverse';
  static const mapSearch = '/api/maps/search';
  static const mapDirection = '/api/maps/direction';
  static const mapTile = '/api/maps/tile'; // /:provider/:z/:x/:y.png

  static const uploadImage = '/api/uploads/image';

  static const chatRoom = '/api/chat/'; // + :requestId
  static const ticketchatRoom = '/api/chat/ticket/'; // + :ticketId
  static const ticket = "/api/public/ticket/";

  static const notificationsList = '/api/notifications';
  static const notificationsRead = '/api/notifications/mark-all-read';

  static const walletWithdraw = '/api/payments/wallet/withdraw';
  static const requestsAccepted = '/api/requests/accepted';

  // ---------- map.ir Configuration ----------
  // Per project requirement, the map.ir API key may be configured here.
  // SECURITY: prefer using the server-side proxy (mapTile/mapReverse/...)
  // rather than embedding a real key in the app binary.
  // Leave EMPTY to route everything through the backend proxy (recommended).
  static const String mapIrApiKey = String.fromEnvironment(
    'MAPIR_API_KEY',
    defaultValue: '',
  );
}
