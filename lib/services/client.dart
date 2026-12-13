import 'package:http/http.dart' as http;

import 'client_io.dart' if (dart.library.js_interop) 'client_web.dart' as impl;

/// No navegador usa Fetch (streaming de verdade); no desktop/mobile, IOClient.
http.Client createHttpClient() => impl.createClient();
