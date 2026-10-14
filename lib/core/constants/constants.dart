const String cairoFonts = "Cairo";
const String ibmFonts = "IBM";

String companyName = '';
String companyId = '';
String kpassAdmin = '';

List<String> companyPhones = [];
List<String> companyBranches = [];
String ordersInfo = '';
String KnewClient = "NewClient";

late var monthYear;
bool isAdmin = false;
bool firstTime = false;
bool newClient = true;
bool screenActive = false;
String? currentTillId;
bool connected = true;
bool get isOnline => connected;

const String kpassCash = "cashier password";
