export '../services/auth_service.dart';
export '../services/language_controller.dart';
export '../models/user_profile.dart';
export '../models/family_member.dart';
export '../models/measurements.dart';
export '../services/scan_flow.dart';

import '../models/family_member.dart';
import '../models/user_profile.dart';
import '../services/language_controller.dart';

class AppStrings {
  AppStrings._();

  static String _t(String en, String ne) => LanguageController.instance.isNepali ? ne : en;

  static const String appName = "NAAP";
  static const String appNameNepali = "नाप";
  static const String fromTeam = "from Team NAAP";

  // Onboarding (US-009)
  static const List<String> onboardingTitles = [
    "Know your size from two photos",
    "See clothes on your own avatar",
    "Buy the size that fits",
  ];
  static const List<String> onboardingBodies = [
    "Stand in front of your phone camera. NAAP turns two photos into your body measurements.",
    "Your measurements build an avatar, so you can check how clothes sit before you buy.",
    "Every item shows the size that matches you, so you guess less and return less.",
  ];
  static const String next = "Next";
  static const String skip = "Skip";
  static const String getStarted = "Get started";

  // Sign up / log in (US-001 to US-004)
  static const String createAccount = "Create account";
  static const String logIn = "Log in";
  static const String fullName = "Full name";
  static const String email = "Email";
  static const String password = "Password";
  static const String passwordRule = "Use 8 or more characters with at least one number.";
  static const String continueWithGoogle = "Continue with Google";
  static const String haveAccount = "I already have an account";
  static const String noAccount = "Create a new account";
  static const String emailTaken = "This email already has an account.";
  static const String goToLogin = "Log in instead";
  static const String wrongCredentials = "Email or password is incorrect.";
  static const String forgotPassword = "Forgot password?";
  static const String sendLink = "Send link";
  static const String resetSentMessage =
      "If an account exists for this email, we've sent a link to reset the password. The link works for 30 minutes.";
  static const String resetExpired = "This reset link has expired. Ask for a new one.";
  static const String newPassword = "New password";
  static const String confirmPassword = "Confirm new password";
  static const String passwordsDontMatch = "Passwords do not match";
  static const String passwordChanged = "Password changed";

  // Verification (US-007)
  static const String verifyBanner = "Check your inbox to verify your email.";
  static const String resendEmail = "Resend email";
  static const String verificationSent = "Verification email sent";
  static const String emailVerified = "Email verified";

  // Logout (US-006)
  static const String logOut = "Log out";
  static const String logOutQuestion = "Log out of NAAP?";
  static const String logOutBody = "Your measurements stay saved to your account.";
  static const String cancel = "Cancel";

  // Change password (US-008)
  static const String changePassword = "Change password";
  static const String currentPassword = "Current password";
  static const String save = "Save";

  // Profile setup (US-011)
  static const String aboutYou = "Tell us about you";
  static const String dateOfBirth = "Date of birth";
  static const String addPhoto = "Add photo (optional)";
  static const String underAge = "NAAP is for users aged 18 and over.";
  static const String continueText = "Continue";

  // Height (US-012)
  static const String howTall = "How tall are you?";
  static const String heightHelp = "Your height sets the scale for photo measurements.";
  static const String heightOutOfRange = "Please check your height. It should be between 100 cm and 230 cm.";
  static const String centimetres = "cm";
  static const String feetInches = "ft / in";

  // Sprint 2 Strings
  static String get fitSlim => _t("Slim", "स्लिम");
  static String get fitRegular => _t("Regular", "नियमित");
  static String get fitRelaxed => _t("Relaxed", "खुला");
  static String hi(String name) => _t("Hi, $name", "नमस्ते, $name");
  static String get pickedForYou => _t("Picked for you", "तपाईंका लागि छानिएका");
  static String get popularNow => _t("Popular now", "अहिले लोकप्रिय");
  static String get chest => _t("Chest", "छाती");
  static String get waist => _t("Waist", "कम्मर");
  static String get hip => _t("Hip", "हिप");
  static String get shoulder => _t("Shoulder", "काँध");
  static String get inseam => _t("Inside leg", "भित्री खुट्टा");
  static String get sleeve => _t("Sleeve", "बाहुला");
  static String get measurements => _t("Measurements", "नाप");
  static String get sampleNote =>
      _t("Based on sample measurements. Do a body scan for your real sizes.", "नमुना नापमा आधारित। सही साइजका लागि बडी स्क्यान गर्नुहोस्।");
  static String measuredOn(String date) => _t("Measured on $date", "$date मा नापिएको");
  static String price(int p) => _t("Rs. $p", "रु. $p");
  static String get scanToSeeSize => _t("Scan your body to see your size", "साइज हेर्न बडी स्क्यान गर्नुहोस्");
  static String get yourSize => _t("Your size", "तपाईंको साइज");
  static String fitLabel(String fit) => _t("$fit fit", "$fit फिट");
  static String get sizes => _t("Sizes", "साइजहरू");
  static String get editHeight => _t("Edit height", "उचाइ सच्याउनुहोस्");
  static String get editProfile => _t("Edit profile", "प्रोफाइल सच्याउनुहोस्");
  static String get requestBrand => _t("Request brand", "ब्रान्ड अनुरोध गर्नुहोस्");
  static String get brandName => _t("Brand name", "ब्रान्डको नाम");
  static String get send => "Send";
  static String brandRequested(String name) => _t("Requested $name", "$name अनुरोध गरियो");
  static String get whichBrands => _t("Which brands do you wear?", "तपाईं कुन ब्रान्ड लगाउनुहुन्छ?");
  static String get brandsHelp => _t("We use your brands to adjust size recommendations.", "साइज सिफारिस मिलाउन हामी तपाईंको ब्रान्ड प्रयोग गर्छौं।");
  static String continueWithCount(int count) => _t("Continue ($count)", "जारी राख्नुहोस् ($count)");
  static String get cantFindIt => _t("Can't find your brand?", "तपाईंको ब्रान्ड फेला परेन?");
  static String get searchBrands => _t("Search brands", "ब्रान्ड खोज्नुहोस्");
  static String get noBrandsMatch => _t("No brands match your search", "तपाईंको खोजीसँग मिल्ने ब्रान्ड छैन");
  static String get runsSmall => _t("Runs small", "साइज सानो आउँछ");
  static String get runsLarge => _t("Runs large", "साइज ठूलो आउँछ");
  static String get trueToSize => _t("True to size", "साइज ठीक आउँछ");
  static String get sizeGuide => _t("Size guide", "साइज गाइड");
  static String get yourBrands => "Your brands";
  static String get brands => "Brands";
  static String get otherBrands => "Other brands";
  static String get seeAllMeasurements => _t("See all measurements", "सबै नाप हेर्नुहोस्");
  static String get yourSizes => _t("Your sizes", "तपाईंको साइज");
  static String get tops => _t("Tops", "माथिल्लो लुगा");
  static String get jeans => _t("Jeans", "जिन्स");
  static String get dresses => _t("Dresses", "ड्रेस");
  static String get noScanTitle => _t("Find your size", "आफ्नो साइज पत्ता लगाउनुहोस्");
  static String get noScanBody =>
      _t("Take two photos and we'll work out your measurements.", "दुई फोटो खिच्नुहोस्, हामी तपाईंको नाप निकाल्छौं।");
  static String get startBodyScan => _t("Start body scan", "बडी स्क्यान सुरु गर्नुहोस्");
  static const List<String> monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
  static String get enterEmail => _t("Enter your email", "तपाईंको इमेल लेख्नुहोस्");
  static String get invalidEmail => _t("Invalid email address", "अमान्य इमेल ठेगाना");
  static String get passwordTooShort => _t("Password is too short", "पासवर्ड धेरै छोटो छ");
  static String get passwordNeedsNumber => _t("Password needs at least one number", "पासवर्डमा कम्तीमा एउटा अंक हुनुपर्छ");
  static String get enterName => _t("Enter your name", "तपाईंको नाम लेख्नुहोस्");
  static String get nameTooShort => _t("Name is too short", "नाम धेरै छोटो छ");
  static String get youreOffline =>
      _t("You're offline. Showing your saved sizes.", "इन्टरनेट छैन। सेभ गरिएको साइज देखाउँदै।");
  static String get googleNeedsFirebase => _t("Google sign-in needs Firebase configuration.", "गुगल लगइनलाई फायरबेस कन्फिगरेसन चाहिन्छ।");
  static String get welcomeBack => _t("Welcome back", "पुनः स्वागत छ");
  static String get logInToSee => _t("Log in to see your sizes", "आफ्नो साइज हेर्न लग इन गर्नुहोस्");
  static String get enterPassword => _t("Enter password", "पासवर्ड लेख्नुहोस्");
  static String get photoError => _t("Could not load photo", "फोटो लोड गर्न सकिएन");
  static String get pickDateOfBirth => _t("Pick date of birth", "जन्म मिति छान्नुहोस्");
  static String get tapToChoose => _t("Tap to choose", "छान्नुहोस्");
  static String get createYourAccount => _t("Create your account", "खाता खोल्नुहोस्");
  static String get measurementsPrivate => _t("Your measurements stay private", "तपाईंको नाप गोप्य रहन्छ");
  static String get orWithEmail => _t("Or with email", "वा इमेलबाट");
  static String get typeYourHeight => _t("Type your height", "उचाइ लेख्नुहोस्");
  static String get tapToType => _t("Tap to type", "लेख्न थिच्नुहोस्");
  static String tooManyTries(String time) => _t("Too many tries. Try again in $time.", "धेरै प्रयास गरियो। $time मा फेरि प्रयास गर्नुहोस्।");
  static String get feedbackThanks =>
      _t("Thank you. Your feedback helps us make NAAP better.", "धन्यवाद। तपाईंको सुझावले नाप अझ राम्रो बनाउँछ।");
  static String get helpAndFeedback => _t("Help and feedback", "सहयोग र सुझाव");
  static String get commonQuestions => _t("Common questions", "धेरै सोधिने प्रश्न");
  static String get searchHelp => _t("Search questions", "प्रश्न खोज्नुहोस्");
  static String get noHelpMatch => _t("No questions match your search.", "खोजसँग मिल्ने प्रश्न भेटिएन।");
  static String get replayGuide => _t("Show the Home guide again", "गृह गाइड फेरि हेर्नुहोस्");
  static String get sendFeedback => _t("Send us feedback", "सुझाव पठाउनुहोस्");
  static String get feedbackHint =>
      _t("Tell us what went wrong or what you'd like to see.", "के बिग्रियो वा के थप्न चाहनुहुन्छ, लेख्नुहोस्।");

  static String get scanPhotoBlurry =>
      _t("This photo looks blurry. Tap Retake to take a clearer shot.",
          "यो फोटो धमिलो देखिन्छ। स्पष्ट फोटो खिच्न फेरि थिच्नुहोस्।");
  static String get enterManually => _t("Enter measurements by hand", "नाप हातैले राख्नुहोस्");

  static String get bodyScan => "Body scan";
  static String get scanIntroBody => _t(
      "Take a front photo and a side photo. NAAP works out your measurements on your phone in under a minute.",
      "अगाडिबाट र छेउबाट एउटा-एउटा फोटो खिच्नुहोस्। नापले एक मिनेटभित्र तपाईंको फोनमै नाप निकाल्छ।");
  static String get useSampleMeasurements => _t("Use sample measurements (demo)", "नमुना नाप राख्नुहोस् (डेमो)");
  static String get scanTooSlow => _t("This took longer than a minute. Please try again.",
      "एक मिनेटभन्दा बढी लाग्यो। फेरि प्रयास गर्नुहोस्।");
  static String get scanNoBody => _t("We couldn't find your whole body in the photos. Retake them with your feet in the frame.",
      "फोटोमा पूरै शरीर भेटिएन। खुट्टा फ्रेममा राखेर फेरि खिच्नुहोस्।");
  static String get yourMeasurements => _t("Your measurements", "तपाईंको नाप");
  static String get demoData => _t("Demo data", "डेमो डाटा");
  static String get scanDemoNote => _t("Your body wasn't measured from the photos, so these values come from your height.",
      "फोटोबाट नाप निकालिएन, त्यसैले यी मान तपाईंको उचाइबाट हुन्।");
  static String get scanEstimateNote => _t("These are estimates from your photos. You can correct them by hand.",
      "यी तपाईंको फोटोबाट निकालिएको अनुमान हुन्। हातैले सच्याउन सक्नुहुन्छ।");
  static String get done => _t("Done", "सकियो");
  static String get scanHistory => _t("Scan history", "स्क्यान इतिहास");
  static String get tipWearTitle => _t("Wear fitted clothes", "शरीरमा मिल्ने लुगा लगाउनुहोस्");
  static String get tipWearBody => _t("Tight tops and leggings or shorts work best. Tie long hair up.",
      "टाइट माथिल्लो लुगा र लेगिङ्स वा सर्ट राम्रो हुन्छ। लामो कपाल बाँध्नुहोस्।");
  static String get tipLightTitle => _t("Use bright, even light", "उज्यालो, बराबर प्रकाश राख्नुहोस्");
  static String get tipLightBody => _t("Face a window or a ceiling light. Avoid a bright window behind you.",
      "झ्याल वा बत्तीतिर फर्कनुहोस्। पछाडि चम्किलो झ्याल नपरोस्।");
  static String get tipDistanceTitle => _t("Stand 2 to 3 metres away", "२ देखि ३ मिटर टाढा उभिनुहोस्");
  static String get tipDistanceBody => _t("Prop your phone upright at waist height so your whole body fits.",
      "फोन कम्मरको उचाइमा ठाडो राख्नुहोस्, पूरै शरीर देखियोस्।");
  static String get scanTipsTitle => _t("Before you start", "सुरु गर्नुअघि");
  static String get skipTips => _t("Skip tips", "सुझाव छोड्नुहोस्");
  static String get openCamera => _t("Open camera", "क्या메라 खोल्नुहोस्");
  static String get stepLandmarks => _t("Finding body landmarks", "शरीरका बिन्दु खोज्दै");
  static String get stepMeasuring => _t("Measuring", "नाप्दै");
  static String get stepAvatar => _t("Building the avatar", "अवतार बनाउँदै");
  static String get processingTitle => _t("Working out your measurements", "तपाईंको नाप निकाल्दै");
  static String get scanFailed => _t("We couldn't finish your scan", "स्क्यान पूरा गर्न सकिएन");
  static String get retakePhotos => _t("Retake photos", "फोटो फेरि खिच्नुहोस्");
  static String stepOf(int page, int total) => _t("Step $page of $total", "चरण $page / $total");
  static String get tabTryOn => _t("Try-On", "लगाएर हेर्नुहोस्");

  // Additional style, help, fit, change password, reset password strings
  static String get styleCasual => "Casual";
  static String get styleFormal => "Formal";
  static String get styleEthnic => "Ethnic";
  static String get styleSporty => "Sporty";
  static String get styleStreet => "Street";
  static String get styleMinimal => "Minimal";
  static String get enterCurrentPassword => "Enter current password";
  static String get differentPassword => "New password must be different";
  static String get resetYourPassword => "Reset your password";
  static String get resetIntro => "Enter your new password below.";
  static String get openResetLinkDemo => "Open reset link (Demo)";
  static List<String> get guideTitles => [bodyScan, tabTryOn, sizeGuide];
  static List<String> get guideBodies => ["Guide body 1", "Guide body 2", "Guide body 3"];
  static String get gotIt => "Got it";
  static String get passwordChangedLogIn => "Password changed successfully. Please log in.";
  static String get chooseNewPassword => "Choose a new password";
  static String get fitSlimHelp => "Fits close to the body";
  static String get fitRegularHelp => "Standard comfortable fit";
  static String get fitRelaxedHelp => "Looser fit";
  static String get howDoYouLikeFit => "How do you like your clothes to fit?";
  static String get fitHelp => "This adjusts our size recommendations.";
  static String get chooseLanguage => "Choose language";
  static String get languageHelp => "Select your preferred language.";
  static String get whatDoYouWear => "What styles do you wear?";
  static String get stylesHelp => "Select your favorite style tags.";
  static String get logInAgain => "Please log in again.";
  static String get wrongCurrentPassword => "Current password is incorrect.";
  static String pageOf(int page, int total) => "Page $page of $total";
  static String resendIn(int seconds) => "Resend in ${seconds}s";
  static String get markVerifiedDemo => "Verify email (Demo)";
  static String get notifications => "Notifications";
  static String unreadCount(int n) => "$n unread";
  static String get unread => "Unread";
  static String get noNotifications => "No notifications";
  static String priceDropTitle(String item) => "Price drop on $item";
  static String get priceDropBody => "Item price dropped";
  static String backInStockTitle(String item) => "$item back in stock";
  static String get backInStockBody => "Item available";
  static String get newArrivalTitle => "New arrivals";
  static String get newArrivalBody => "Check out new items";
  static String minutesAgo(int n) => "${n}m ago";
  static String hoursAgo(int n) => "${n}h ago";
  static String daysAgo(int n) => "${n}d ago";
  static String get preferences => "Preferences";
  static String get account => "Account";
  static String bornOn(String date) => "Born on $date";
  static String get dateNotSet => "Date not set";
  static String get sprintNote => "Sprint feature";

  // Promo items
  static String get promoNewTitle => _t("New this week", "यो हप्ता नयाँ");
  static String get promoNewBody => _t("Fresh arrivals picked for your size", "तपाईंको साइजका नयाँ लुगा");
  static String get promoEthnicTitle => _t("Festival wear", "चाडपर्वको पहिरन");
  static String get promoEthnicBody => _t("Kurtas and dresses for the season", "यो सिजनका कुर्ता र ड्रेस");
  static String get promoSportTitle => _t("Gym ready", "जिमका लागि तयार");
  static String get promoSportBody => _t("Training wear that moves with you", "सजिलै चल्ने खेलकुद पहिरन");

  // Main tabs
  static String get tabHome => _t("Home", "गृह");
  static String get tabExplore => _t("Explore", "खोज्नुहोस्");
  static String get tabSaved => _t("Saved", "सेभ गरिएका");
  static String get tabProfile => _t("Profile", "प्रोफाइल");
  static String get comingSoon => _t("Coming soon", "छिट्टै आउँदैछ");

  // Camera permissions & checks
  static String get cameraOffTitle => _t("Camera access is off", "क्यामेरा अनुमति बन्द छ");
  static String get cameraWhyTitle => _t("NAAP needs your camera", "नापलाई क्यामेरा चाहिन्छ");
  static String get cameraOffBody => _t("To scan, open Settings and allow camera access.", "स्क्यान गर्न सेटिङमा गएर क्यामेरा अनुमति दिनुहोस्।");
  static String get cameraWhyBody => _t("Camera is used to take photos for your body scan.", "तपाईंको बडी स्क्यानका लागि फोटो खिच्न क्यामेरा प्रयोग हुन्छ।");
  static String get cameraWhyPrivacy => _t("Photos are measured on your phone and deleted afterwards.", "फोटो फोनमै नापिन्छन् र त्यसपछि मेटिन्छन्।");
  static String get openSettings => _t("Open settings", "सेटिङ खोल्नुहोस्");
  static String get manualSaved => _t("Measurements saved", "नाप सेभ भयो");
  static String get manualTitle => _t("Enter measurements", "नाप लेख्नुहोस्");
  static String get checkValue => _t("Check this value", "यो मान जाँच गर्नुहोस्");
  static String get checkLight => _t("Good light", "राम्रो उज्यालो");
  static String get findMoreLight => _t("Find more light", "उज्यालो ठाउँ खोज्नुहोस्");
  static String get checkUpright => _t("Phone upright", "फोन ठाडो");
  static String get holdUpright => _t("Hold phone upright", "फोन ठाडो समात्नुहोस्");
  static String get frontPhoto => _t("Front photo", "अगाडिको फोटो");
  static String get sidePhoto => _t("Side photo", "छेउको फोटो");
  static String get frontPhotoHint => _t("Face the camera with your arms slightly away.", "हात अलिकति टाढा राखेर क्यामेरातिर फर्कनुहोस्।");
  static String get sidePhotoHint => _t("Turn to your right and stand straight.", "दायाँतिर फर्केर सिधा उभिनुहोस्।");
  static String get holdStill => _t("Hold still", "नहल्लिनुहोस्");
  static String get closeScan => _t("Close scan", "स्क्यान बन्द गर्नुहोस्");
  static String get takePhoto => _t("Take photo", "फोटो खिच्नुहोस्");
  static String get notSet => _t("Not set", "राखिएको छैन");
  static String get height => _t("Height", "उचाइ");
  static String get fit => _t("Fit", "फिट");
  static String get styles => _t("Styles", "शैलीहरू");
  static String get noneChosen => _t("None chosen", "कुनै छैन");
  static String get language => _t("Language", "भाषा");
  static String get english => _t("English", "English");
  static String get nepali => _t("नेपाली", "नेपाली");
  static String get standInView => _t("Stand in view", "देखिने गरी उभिनुहोस्");
  static String get stepBackFeet => _t("Step back", "पछाडि सर्नुहोस्");
  static String get moveCloser => _t("Move closer", "नजिक आउनुहोस्");
  static String get moveIntoOutline => _t("Move into outline", "रेखाभित्र आउनुहोस्");
  static String get checkInOutline => _t("In outline", "रेखाभित्र");
  static String editMeasure(String label) => _t("Edit $label", "$label सच्याउनुहोस्");
  static String get enterANumber => _t("Enter a number", "अंक लेख्नुहोस्");
  static String valueRange(String low, String high) => _t("Between $low and $high", "$low देखि $high बीचमा");
  static String measureName(String key) => key;
  static String howToMeasure(String label) => _t("How to measure $label", "$label कसरी नाप्ने");

  static String get avatar => _t("Avatar", "अवतार");
  static String get avatarComing => _t("Avatar coming soon", "अवतार छिट्टै आउँदैछ");
  static String get measure => _t("Measure", "नाप");
  static String get paperNotInPhoto => _t("A4 paper not found in photo", "A4 कागज भेटिएन");
  static String get paperCornersAgain => _t("Tap four corners of paper again", "कागजका चारै कुना फेरि थिच्नुहोस्");
  static String get footTapAgain => _t("Tap heel and toe again", "कुर्कुच्चा र औंला फेरि थिच्नुहोस्");
  static String get tapHeel => _t("Tap heel", "कुर्कुच्चा थिच्नुहोस्");
  static String get tapToe => _t("Tap toe", "औंला थिच्नुहोस्");
  static String get shoeSize => _t("Shoe size", "जुत्ताको साइज");
  static String get footStep1 => _t("Step 1", "चरण १");
  static String get footStep2 => _t("Step 2", "चरण २");
  static String get footStep3 => _t("Step 3", "चरण ३");
  static String get footHowTitle => _t("Shoe size from A4 paper", "A4 कागजबाट जुत्ताको साइज");
  static String get chooseFromGallery => _t("Choose from gallery", "ग्यालेरीबाट छान्नुहोस्");
  static String get undoTap => _t("Undo", "पछाडि फर्कनुहोस्");
  static String get retakePhoto => _t("Retake photo", "फोटो फेरि खिच्नुहोस्");
  static String get usMen => _t("US men", "US पुरुष");
  static String get usWomen => _t("US women", "US महिला");
  static String get footLength => _t("Foot length", "खुट्टाको लम्बाइ");
  static String get shoeSizeNote => _t("Shoe size note", "जुत्ताको साइज नोट");
  static String get measureAgain => _t("Measure again", "फेरि नाप्नुहोस्");
  static String get progress => _t("Progress", "प्रगति");
  static String changeSinceFirst(String s) => _t("Change since first scan: $s", "पहिलो स्क्यानदेखि परिवर्तन: $s");
  static String get tapAPoint => _t("Tap a point to see details", "विवरण हेर्न बिन्दु थिच्नुहोस्");
  static String get needSecondScan => _t("Need second scan", "दोस्रो स्क्यान आवश्यक छ");
  static String get notVerifiedYet => _t("Not verified yet", "अहिलेसम्म प्रमाणित गरिएको छैन");
  static String get iveVerified => _t("I've verified", "प्रमाणित गरें");
  static String get invalidDate => _t("Invalid date", "अमान्य मिति");
  static String get futureDate => _t("Date cannot be in the future", "भविष्यको मिति राख्न पाइँदैन");
  static String get dateHint => _t("YYYY-MM-DD", "YYYY-MM-DD");
  static String get openCalendar => _t("Open calendar", "पात्रो खोल्नुहोस्");
  static String tapCorners(int n) => _t("Tap corner $n of 4", "कुना $n थिच्नुहोस्");
  static String get tryAgain => _t("Try again", "फेरि प्रयास गर्नुहोस्");

  static String get appearanceLight => _t("Light", "उज्यालो");
  static String get appearanceDark => _t("Dark", "अँध्यारो");
  static String get appearanceAuto => _t("Auto", "स्वचालित");
  static String get appearance => _t("Appearance", "रूप");
  static String get appearanceAutoHelp => _t("Follows your phone's setting", "फोनको सेटिङ अनुसार");

  static String get priceNpr => _t("Price (Rs)", "मूल्य (रु)");
  static String get enterPrice => _t("Enter a price in rupees.", "रुपैयाँमा मूल्य लेख्नुहोस्।");
  static String get category => _t("Category", "किसिम");
  static String get sizesAvailable => _t("Sizes available", "उपलब्ध साइजहरू");
  static String get caption => _t("Caption", "क्याप्शन");
  static String get fabric => _t("Fabric", "कपडा");
  static String get care => _t("Care", "हेरचाह");
  static String get scanGarment => _t("Scan garment", "लुगा स्क्यान गर्नुहोस्");
  static String garmentPartName(String part) => part;
  static String get publish => _t("Publish", "प्रकाशित गर्नुहोस्");
  static String get saveDraft => _t("Save draft", "ड्राफ्ट सेभ गर्नुहोस्");
  static String get stockSaved => _t("Stock saved", "स्टक सेभ भयो");
  static String get stock => _t("Stock", "स्टक");
  static String get stockHelp => _t("Stock help", "स्टक मद्दत");
  static String get piecesLeft => _t("Pieces left", "बाँकी संख्या");

  static String get weakPassword => _t("Password is too weak.", "पासवर्ड धेरै कमजोर छ।");
  static String get needInternet => _t("Internet connection required.", "इन्टरनेट जडान आवश्यक छ।");
  static String get accountDisabled => _t("Account is disabled.", "खाता अक्षम गरिएको छ।");
  static String get somethingWentWrong => _t("Something went wrong.", "केही गडबड भयो।");
  static String get googleCancelled => _t("Google sign-in cancelled.", "गुगल लगइन रद्द गरियो।");
  static String get googleFailed => _t("Google sign-in failed.", "गुगल लगइन असफल भयो।");
  static String get googleNoPassword => _t("Google account has no password.", "गुगल खातामा पासवर्ड छैन।");

  static String shareMessage(String shop, String item, int price, String link) =>
      _t("Check out $item from $shop for Rs $price on NAAP: $link", "नापमा $shop बाट रु $price को $item हेर्नुहोस्: $link");

  static String get tailorHeading => _t("Tailor measurements", "दर्जीको नाप");
  static String get nameLabel => _t("Name", "नाम");
  static String get dateLabel => _t("Date", "मिति");
  static String get unitsLabel => _t("Units", "एकाइ");
  static String get copied => _t("Copied", "कपी भयो");
  static String get tailorSheetTitle => _t("Tailor sheet", "दर्जी पाना");
  static String get tailorSheetHelp => _t("Tailor help", "दर्जी मद्दत");
  static String get chooseAtLeastOne => _t("Choose at least one", "कम्तीमा एउटा छान्नुहोस्");
  static String get share => _t("Share", "सेयर गर्नुहोस्");
  static String get copyText => _t("Copy text", "पाठ कपी गर्नुहोस्");

  static String get shoppingFor => _t("Shopping for", "कसका लागि किन्दै");
  static String get me => _t("Me", "म");
  static String get manageFamily => _t("Manage family", "परिवार व्यवस्थापन");

  static String get fromShops => _t("From shops", "पसलहरूबाट");
  static String get noPostsYet => _t("No posts yet", "अहिलेसम्म कुनै पोस्ट छैन");
  static String get more => _t("More", "थप");
  static String get reportPost => _t("Report post", "पोस्ट रिपोर्ट गर्नुहोस्");

  static String get measurementUpdated => _t("Measurement updated", "नाप अपडेट भयो");
  static String get myMeasurements => _t("My measurements", "मेरो नाप");
  static String measurementsOf(String name) => _t("$name's measurements", "$name को नाप");
  static String get shareWithTailor => _t("Share with tailor", "दर्जीलाई सेयर गर्नुहोस्");
  static String get noMeasurementsTitle => _t("No measurements yet", "अहिलेसम्म नाप छैन");
  static String get noMeasurementsBody => _t("No measurements body", "नाप नभएको विवरण");
  static String get enterByHand => _t("Enter by hand", "हातैले राख्नुहोस्");
  static String get estimateNote => _t("Estimate note", "अनुमान नोट");
  static String get edited => _t("Edited", "सच्याइएको");
  static String get editValue => _t("Edit value", "मान सच्याउनुहोस्");

  static String get familyProfiles => _t("Family profiles", "परिवारको प्रोफाइल");
  static String get familyHelp => _t("Family help", "परिवार मद्दत");
  static String get noFamilyYet => _t("No family members yet", "अहिलेसम्म कोही छैन");
  static String get scanThisPerson => _t("Scan this person", "यस व्यक्तिलाई स्क्यान गर्नुहोस्");
  static String get enterPersonName => _t("Enter person name", "व्यक्तिको नाम लेख्नुहोस्");
  static String get relationship => _t("Relationship", "नाता");
  static String get familyHeightHelp => _t("Family height help", "उचाइ मद्दत");
  static String get familyHeightRange => _t("Family height range", "उचाइ दायरा");
  static String get personAdded => _t("Person added", "मान्छे थपियो");
  static String nowShoppingFor(String name) => _t("Now shopping for $name", "अब $name का लागि किन्दै");
  static String deletePersonTitle(String name) => _t("Delete $name?", "$name लाई हटाउने?");
  static String get deletePersonBody => _t("This person and their measurements will be removed.", "यो मान्छे र उनको नाप मेटिनेछ।");
  static String get delete => _t("Delete", "मेटाउनुहोस्");
  static String relationName(Relation r) => switch (r) {
        Relation.spouse => _t("Spouse", "पति/पत्नी"),
        Relation.child => _t("Child", "छोराछोरी"),
        Relation.parent => _t("Parent", "आमाबुबा"),
        Relation.sibling => _t("Sibling", "दाजुभाइ/दिदीबहिनी"),
        Relation.other => _t("Other", "अन्य"),
      };
  static String get cornersNotVisible => _t("Corners not visible", "कुनाहरू देखिएनन्");

  static String get addPerson => _t("Add person", "मान्छे थप्नुहोस्");
  static String get nothingSaved => _t("Nothing saved yet", "अहिलेसम्म केही सेभ गरिएको छैन");
  static String get nothingSavedHelp => _t("Tap the heart on any item to keep it here.", "कुनै पनि सामानको मुटु थिचेर यहाँ राख्नुहोस्।");
  static String get exploreClothes => _t("Explore clothes", "लुगा हेर्नुहोस्");
  static String get soldOut => _t("Sold out", "सकियो");
  static String get garmentTapAgain => _t("Tap both ends again", "दुवै छेउ फेरि थिच्नुहोस्");
  static String get garmentValueOff => _t("Garment value off", "लुगाको मान मिलेन");
  static String tapGarmentEnd(String part, int end) => _t("Tap end $end of 2 for $part", "$part को छेउ $end/2 थिच्नुहोस्");
  static String get garmentStep1 => _t("Lay the garment flat on the floor", "लुगा भुइँमा फिँजाउनुहोस्");
  static String get garmentStep2 => _t("Put A4 paper beside it", "छेउमा A4 कागज राख्नुहोस्");
  static String get garmentStep3 => _t("Take photo from above", "माथिबाट फोटो खिच्नुहोस्");
  static String get garmentHowTitle => _t("Measure garment on floor", "भुइँमा लुगा नाप्नुहोस्");
  static String get noSleeves => _t("No sleeves", "बाहुला छैन");
  static String get garmentMeasurements => _t("Garment measurements", "लुगाको नाप");
  static String get garmentCorrectHelp => _t("Correct measurements if needed", "आवश्यक भएमा नाप सच्याउनुहोस्");
  static String get photoTooBig => _t("Photo is too big", "फोटो धेरै ठूलो छ");
  static String get draftSaved => _t("Draft saved", "ड्राफ्ट सेभ भयो");
  static String get pickASize => _t("Pick a size", "साइज छान्नुहोस्");
  static String get addAPhoto => _t("Add a photo", "फोटो थप्नुहोस्");
  static String get postPublished => _t("Post published", "पोस्ट प्रकाशित भयो");
  static String get categoryTop => _t("Top", "माथिल्लो लुगा");
  static String get categoryJeans => _t("Jeans and trousers", "जिन्स र पाइन्ट");
  static String get categoryDress => _t("Dress", "पोसाक");
  static String get addPhotos => _t("Add photos", "फोटो थप्नुहोस्");
  static String get newPost => _t("New post", "नयाँ पोस्ट");
  static String get editPost => _t("Edit post", "पोस्ट बदल्नुहोस्");
  static String get photos => _t("Photos", "फोटोहरू");
  static String photosLimit(int max) => _t("Up to $max photos", "बढीमा $max वटा फोटो");
  static String get itemName => _t("Item name", "सामानको नाम");
  static String get enterItemName => _t("Enter the item name.", "सामानको नाम लेख्नुहोस्।");
}
