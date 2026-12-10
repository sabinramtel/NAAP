class AppStrings {
  AppStrings._();

  static String _t(String en, String ne) => en;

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
  static String hi(String name) => "Hi $name";
  static String get pickedForYou => "Picked for you";
  static String get popularNow => "Popular now";
  static String get chest => "Chest";
  static String get waist => "Waist";
  static String get hip => "Hip";
  static String get shoulder => "Shoulder";
  static String get inseam => "Inseam";
  static String get sleeve => "Sleeve";
  static String get measurements => "Measurements";
  static String get sampleNote => "Sample measurements. Scan to get your own.";
  static String measuredOn(String date) => "Measured on $date";
  static String price(int p) => "Rs. $p";
  static String get scanToSeeSize => "Scan to see your size";
  static String get yourSize => "Your size";
  static String fitLabel(String fit) => "Fit: $fit";
  static String get sizes => "Sizes";
  static String get editHeight => "Edit height";
  static String get editProfile => "Edit profile";
  static String get requestBrand => "Request brand";
  static String get brandName => "Brand name";
  static String get send => "Send";
  static String brandRequested(String name) => "Requested $name";
  static String get whichBrands => "Which brands do you wear?";
  static String get brandsHelp => "We use your brands to adjust size recommendations.";
  static String continueWithCount(int count) => "Continue ($count)";
  static String get cantFindIt => "Can't find your brand?";
  static String get searchBrands => "Search brands";
  static String get noBrandsMatch => "No brands match your search";
  static String get runsSmall => "Runs small";
  static String get runsLarge => "Runs large";
  static String get trueToSize => "True to size";
  static String get sizeGuide => "Size guide";
  static String get yourBrands => "Your brands";
  static String get brands => "Brands";
  static String get otherBrands => "Other brands";
  static String get seeAllMeasurements => "See all measurements";
  static String get yourSizes => "Your sizes";
  static String get tops => "Tops";
  static String get jeans => "Jeans";
  static String get dresses => "Dresses";
  static String get noScanTitle => "Know your exact size";
  static String get noScanBody => "Quick scan takes 30 seconds.";
  static String get startBodyScan => "Start body scan";
  static const List<String> monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
  static String get enterEmail => "Enter your email";
  static String get invalidEmail => "Invalid email address";
  static String get passwordTooShort => "Password is too short";
  static String get passwordNeedsNumber => "Password needs at least one number";
  static String get enterName => "Enter your name";
  static String get nameTooShort => "Name is too short";
  static String get youreOffline => "You are offline. Showing saved data.";
  static String get googleNeedsFirebase => "Google sign-in requires Firebase configuration.";
  static String get welcomeBack => "Welcome back";
  static String get logInToSee => "Log in to see your sizes";
  static String get enterPassword => "Enter password";
  static String get photoError => "Could not load photo";
  static String get pickDateOfBirth => "Pick date of birth";
  static String get tapToChoose => "Tap to choose";
  static String get createYourAccount => "Create your account";
  static String get measurementsPrivate => "Your measurements stay private";
  static String get orWithEmail => "Or with email";
  static String get typeYourHeight => "Type your height";
  static String get tapToType => "Tap to type";
  static String tooManyTries(String time) => "Too many tries. Try again in $time.";
  static String get feedbackThanks => "Thank you for your feedback!";
  static String get helpAndFeedback => "Help & Feedback";
  static String get commonQuestions => "Common questions";
  static String get searchHelp => "Search help questions";
  static String get noHelpMatch => "No questions match your search";
  static String get replayGuide => "Replay app guide";
  static String get sendFeedback => "Send feedback";
  static String get feedbackHint => "Tell us how we can improve...";

  static String get scanPhotoBlurry => 'This photo looks blurry. Tap Retake to take a clearer shot.';
  static String get enterManually => 'Enter measurements by hand';
  static String get measure => "Measure";

  static String get bodyScan => "Body Scan";
  static String get scanIntroBody => "Get your precise measurements with a quick camera scan.";
  static String get useSampleMeasurements => "Use sample measurements";
  static String get scanTooSlow => "Scan took too long. Please try again.";
  static String get scanNoBody => "No body detected in frame. Please stand in view.";
  static String get yourMeasurements => "Your measurements";
  static String get demoData => "Demo Data";
  static String get scanDemoNote => "Sample measurements used.";
  static String get scanEstimateNote => "Estimated from scan.";
  static String get done => "Done";
  static String get scanHistory => "Scan history";
  static String get tipWearTitle => "Wear fitted clothing";
  static String get tipWearBody => "Wear form-fitting clothes for accurate results.";
  static String get tipLightTitle => "Good lighting";
  static String get tipLightBody => "Stand in a well-lit room facing the light.";
  static String get tipDistanceTitle => "Phone distance";
  static String get tipDistanceBody => "Prop your phone up at waist height about 2 meters away.";
  static String get scanTipsTitle => "Scan Tips";
  static String get skipTips => "Skip tips";
  static String get openCamera => "Open camera";
  static String get standInView => "Stand in view";
  static String get stepBackFeet => "Step back a bit";
  static String get moveCloser => "Move closer";
  static String get moveIntoOutline => "Move into outline";
  static String get checkInOutline => "Check in outline";
  static String get tryAgain => "Try again";
  static String get stepLandmarks => "Detecting body landmarks...";
  static String get stepMeasuring => "Calculating measurements...";
  static String get stepAvatar => "Building your avatar...";
  static String get processingTitle => "Processing scan";
  static String get scanFailed => "Scan processing failed";
  static String get retakePhotos => "Retake photos";
  static String stepOf(int page, int total) => "Step $page of $total";
  static String get tabTryOn => "Try-On";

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
  static String get english => "English";
  static String get nepali => "नेपाली";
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
}
