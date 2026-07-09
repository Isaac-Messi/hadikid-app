import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr')
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'HadiKid'**
  String get appName;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @driver.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get driver;

  /// No description provided for @parent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get parent;

  /// No description provided for @child.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get child;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @invite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get invite;

  /// No description provided for @invited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get invited;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get sending;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @map.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get map;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @route.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get route;

  /// No description provided for @pickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickup;

  /// No description provided for @destination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destination;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @support.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get support;

  /// No description provided for @reviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviews;

  /// No description provided for @rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get rating;

  /// No description provided for @children.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get children;

  /// No description provided for @carpools.
  ///
  /// In en, this message translates to:
  /// **'Carpools'**
  String get carpools;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneNumber;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First Name'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last Name'**
  String get lastName;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @schoolName.
  ///
  /// In en, this message translates to:
  /// **'School Name'**
  String get schoolName;

  /// No description provided for @gradeClass.
  ///
  /// In en, this message translates to:
  /// **'Grade / Class'**
  String get gradeClass;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waiting;

  /// No description provided for @ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get ready;

  /// No description provided for @absent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get absent;

  /// No description provided for @arrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get arrived;

  /// No description provided for @distance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get distance;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @eta.
  ///
  /// In en, this message translates to:
  /// **'ETA'**
  String get eta;

  /// No description provided for @emergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergency;

  /// No description provided for @noEmergencyContactsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No emergency contacts available'**
  String get noEmergencyContactsAvailable;

  /// No description provided for @selectContactToCall.
  ///
  /// In en, this message translates to:
  /// **'Select a contact to call'**
  String get selectContactToCall;

  /// No description provided for @emergencyUniversal.
  ///
  /// In en, this message translates to:
  /// **'112 Emergency Hotline'**
  String get emergencyUniversal;

  /// No description provided for @emergencyPolice.
  ///
  /// In en, this message translates to:
  /// **'Police'**
  String get emergencyPolice;

  /// No description provided for @emergencyFire.
  ///
  /// In en, this message translates to:
  /// **'Fire Department'**
  String get emergencyFire;

  /// No description provided for @emergencyAmbulance.
  ///
  /// In en, this message translates to:
  /// **'Ambulance'**
  String get emergencyAmbulance;

  /// No description provided for @emergencyAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin Support'**
  String get emergencyAdmin;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English (EN)'**
  String get languageEnglish;

  /// No description provided for @languageTurkish.
  ///
  /// In en, this message translates to:
  /// **'Türkçe'**
  String get languageTurkish;

  /// No description provided for @mapTypeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get mapTypeStandard;

  /// No description provided for @mapTypeSatellite.
  ///
  /// In en, this message translates to:
  /// **'Satellite'**
  String get mapTypeSatellite;

  /// No description provided for @gpsAccuracyHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get gpsAccuracyHigh;

  /// No description provided for @gpsAccuracyLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get gpsAccuracyLow;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navCarpools.
  ///
  /// In en, this message translates to:
  /// **'Carpools'**
  String get navCarpools;

  /// No description provided for @navInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get navInbox;

  /// No description provided for @navNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get navNotifications;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to logout from your account?'**
  String get logoutConfirmMessage;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @signInYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign In Your Account'**
  String get signInYourAccount;

  /// No description provided for @signUpYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign up your account'**
  String get signUpYourAccount;

  /// No description provided for @signUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account by filling in the information below'**
  String get signUpSubtitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your information below to sign in to your account'**
  String get signInSubtitle;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMe;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? '**
  String get dontHaveAccount;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? '**
  String get alreadyHaveAccount;

  /// No description provided for @mobilePhoneNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Mobile Phone Number...'**
  String get mobilePhoneNumberHint;

  /// No description provided for @validationEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter password'**
  String get validationEnterPassword;

  /// No description provided for @validationEnterPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter phone number'**
  String get validationEnterPhoneNumber;

  /// No description provided for @validationEnterValidPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get validationEnterValidPhoneNumber;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed. Please try again.'**
  String get loginFailed;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPassword;

  /// No description provided for @oldPassword.
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get oldPassword;

  /// No description provided for @validationEnterFirstName.
  ///
  /// In en, this message translates to:
  /// **'Enter first name'**
  String get validationEnterFirstName;

  /// No description provided for @validationEnterLastName.
  ///
  /// In en, this message translates to:
  /// **'Enter last name'**
  String get validationEnterLastName;

  /// No description provided for @validationEnterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get validationEnterValidEmail;

  /// No description provided for @validationMin8Characters.
  ///
  /// In en, this message translates to:
  /// **'Min 8 characters required'**
  String get validationMin8Characters;

  /// No description provided for @validationConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password'**
  String get validationConfirmPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @agreeToHadikid.
  ///
  /// In en, this message translates to:
  /// **'I agree to HadiKid\'s'**
  String get agreeToHadikid;

  /// No description provided for @signUpTermsAgreement.
  ///
  /// In en, this message translates to:
  /// **'I agree to HadiKid\'s Terms & Conditions and Privacy Policy.'**
  String get signUpTermsAgreement;

  /// No description provided for @signUpTermsPrefix.
  ///
  /// In en, this message translates to:
  /// **'I agree to HadiKid\'s '**
  String get signUpTermsPrefix;

  /// No description provided for @signUpTermsLink.
  ///
  /// In en, this message translates to:
  /// **'Terms & Conditions'**
  String get signUpTermsLink;

  /// No description provided for @signUpTermsJoiner.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get signUpTermsJoiner;

  /// No description provided for @signUpTermsPrivacyLink.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get signUpTermsPrivacyLink;

  /// No description provided for @signUpTermsSuffix.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get signUpTermsSuffix;

  /// No description provided for @termsAndPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Terms & Conditions and Privacy Policy'**
  String get termsAndPrivacyPolicy;

  /// No description provided for @mustAgreeToTerms.
  ///
  /// In en, this message translates to:
  /// **'You must agree to the Terms & Conditions to continue.'**
  String get mustAgreeToTerms;

  /// No description provided for @registrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Registration failed.'**
  String get registrationFailed;

  /// No description provided for @otpVerification.
  ///
  /// In en, this message translates to:
  /// **'Verification Code'**
  String get otpVerification;

  /// No description provided for @otpSentToPhone.
  ///
  /// In en, this message translates to:
  /// **'A verification code has been sent to {phone}. Enter the code below to continue.'**
  String otpSentToPhone(String phone);

  /// No description provided for @enterCodeToContinue.
  ///
  /// In en, this message translates to:
  /// **'Enter the code below to continue'**
  String get enterCodeToContinue;

  /// No description provided for @resend.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get resend;

  /// No description provided for @devamEt.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get devamEt;

  /// No description provided for @validationEnter4DigitCode.
  ///
  /// In en, this message translates to:
  /// **'Please enter the 4-digit code'**
  String get validationEnter4DigitCode;

  /// No description provided for @otpResentSuccess.
  ///
  /// In en, this message translates to:
  /// **'A new OTP has been sent to your phone!'**
  String get otpResentSuccess;

  /// No description provided for @otpResendFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to resend OTP.'**
  String get otpResendFailed;

  /// No description provided for @invalidOtp.
  ///
  /// In en, this message translates to:
  /// **'Invalid OTP. Please try again.'**
  String get invalidOtp;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your registered phone number. We\'ll send you a verification code to reset your password.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPassword;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your new password below to reset your account password.'**
  String get resetPasswordSubtitle;

  /// No description provided for @resetNewPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get resetNewPasswordHint;

  /// No description provided for @resetConfirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get resetConfirmPasswordHint;

  /// No description provided for @updatePasswordButton.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get updatePasswordButton;

  /// No description provided for @createNewPasswordHere.
  ///
  /// In en, this message translates to:
  /// **'Create New Password here'**
  String get createNewPasswordHere;

  /// No description provided for @validationPasswordMin6.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get validationPasswordMin6;

  /// No description provided for @failedToSendOtp.
  ///
  /// In en, this message translates to:
  /// **'Failed to send OTP.'**
  String get failedToSendOtp;

  /// No description provided for @failedToResetPassword.
  ///
  /// In en, this message translates to:
  /// **'Failed to reset password.'**
  String get failedToResetPassword;

  /// No description provided for @congratulations.
  ///
  /// In en, this message translates to:
  /// **'Congratulations!'**
  String get congratulations;

  /// No description provided for @passwordRenewedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your password has been successfully updated!'**
  String get passwordRenewedSuccess;

  /// No description provided for @accountCreatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your HadiKid account has been successfully created!'**
  String get accountCreatedSuccess;

  /// No description provided for @welcomeToHadikid.
  ///
  /// In en, this message translates to:
  /// **'Welcome to HadiKid'**
  String get welcomeToHadikid;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s get you started. No carpools yet! Get started by creating a carpool and sending invite.'**
  String get welcomeSubtitle;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @howItWorks.
  ///
  /// In en, this message translates to:
  /// **'How It Works'**
  String get howItWorks;

  /// No description provided for @letsGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Let\'s get started'**
  String get letsGetStarted;

  /// No description provided for @appSettings.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get appSettings;

  /// No description provided for @pushNotifications.
  ///
  /// In en, this message translates to:
  /// **'Push Notifications'**
  String get pushNotifications;

  /// No description provided for @chatNotifications.
  ///
  /// In en, this message translates to:
  /// **'Chat Notifications'**
  String get chatNotifications;

  /// No description provided for @rideReminders.
  ///
  /// In en, this message translates to:
  /// **'Ride Reminders'**
  String get rideReminders;

  /// No description provided for @soundAndVibration.
  ///
  /// In en, this message translates to:
  /// **'Sound & Vibration'**
  String get soundAndVibration;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @liveTracking.
  ///
  /// In en, this message translates to:
  /// **'Live Tracking'**
  String get liveTracking;

  /// No description provided for @childPickupDropoff.
  ///
  /// In en, this message translates to:
  /// **'Child Pickup / Drop-off'**
  String get childPickupDropoff;

  /// No description provided for @mapPreferences.
  ///
  /// In en, this message translates to:
  /// **'Map Preferences'**
  String get mapPreferences;

  /// No description provided for @defaultMapType.
  ///
  /// In en, this message translates to:
  /// **'Default Map Type'**
  String get defaultMapType;

  /// No description provided for @gpsAccuracy.
  ///
  /// In en, this message translates to:
  /// **'GPS Accuracy'**
  String get gpsAccuracy;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your account? This action cannot be undone.'**
  String get deleteAccountConfirmMessage;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Delete failed'**
  String get deleteFailed;

  /// No description provided for @welcomeBackName.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}!'**
  String welcomeBackName(String name);

  /// No description provided for @homeTagline.
  ///
  /// In en, this message translates to:
  /// **'Let\'s make today\'s rides safe'**
  String get homeTagline;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActions;

  /// No description provided for @addChildBeforeCarpool.
  ///
  /// In en, this message translates to:
  /// **'Please add your child first before creating a carpool.'**
  String get addChildBeforeCarpool;

  /// No description provided for @createCarpool.
  ///
  /// In en, this message translates to:
  /// **'Create Carpool'**
  String get createCarpool;

  /// No description provided for @editCarpool.
  ///
  /// In en, this message translates to:
  /// **'Edit Carpool'**
  String get editCarpool;

  /// No description provided for @carpoolInvitations.
  ///
  /// In en, this message translates to:
  /// **'Carpool Invitations'**
  String get carpoolInvitations;

  /// No description provided for @findFamilies.
  ///
  /// In en, this message translates to:
  /// **'Find Families'**
  String get findFamilies;

  /// No description provided for @manageChildren.
  ///
  /// In en, this message translates to:
  /// **'Manage Children'**
  String get manageChildren;

  /// No description provided for @upcomingCarpools.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Carpools'**
  String get upcomingCarpools;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @noUpcomingCarpools.
  ///
  /// In en, this message translates to:
  /// **'No upcoming carpools'**
  String get noUpcomingCarpools;

  /// No description provided for @nearbyParents.
  ///
  /// In en, this message translates to:
  /// **'Nearby Parents'**
  String get nearbyParents;

  /// No description provided for @invitationSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent!'**
  String get invitationSent;

  /// No description provided for @failedToSendInvitation.
  ///
  /// In en, this message translates to:
  /// **'Failed to send invitation'**
  String get failedToSendInvitation;

  /// No description provided for @noDriver.
  ///
  /// In en, this message translates to:
  /// **'No Driver'**
  String get noDriver;

  /// No description provided for @driverIdentified.
  ///
  /// In en, this message translates to:
  /// **'Driver Identified'**
  String get driverIdentified;

  /// No description provided for @dateTbd.
  ///
  /// In en, this message translates to:
  /// **'Date TBD'**
  String get dateTbd;

  /// No description provided for @myCarpools.
  ///
  /// In en, this message translates to:
  /// **'My Carpools'**
  String get myCarpools;

  /// No description provided for @searchCarpoolsHint.
  ///
  /// In en, this message translates to:
  /// **'Search carpools...'**
  String get searchCarpoolsHint;

  /// No description provided for @noCarpoolsFound.
  ///
  /// In en, this message translates to:
  /// **'No carpools found'**
  String get noCarpoolsFound;

  /// No description provided for @filterCarpools.
  ///
  /// In en, this message translates to:
  /// **'Filter Carpools'**
  String get filterCarpools;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort By'**
  String get sortBy;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get sortOldest;

  /// No description provided for @sortAZ.
  ///
  /// In en, this message translates to:
  /// **'A - Z'**
  String get sortAZ;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @roleDriver.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get roleDriver;

  /// No description provided for @rolePassenger.
  ///
  /// In en, this message translates to:
  /// **'Passenger'**
  String get rolePassenger;

  /// No description provided for @roleOrganizer.
  ///
  /// In en, this message translates to:
  /// **'Organizer'**
  String get roleOrganizer;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @tabChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get tabChats;

  /// No description provided for @tabContactInvitations.
  ///
  /// In en, this message translates to:
  /// **'Contact Invitations'**
  String get tabContactInvitations;

  /// No description provided for @tabCarpoolInvitations.
  ///
  /// In en, this message translates to:
  /// **'Carpool Invitations'**
  String get tabCarpoolInvitations;

  /// No description provided for @searchMessagesHint.
  ///
  /// In en, this message translates to:
  /// **'Search messages...'**
  String get searchMessagesHint;

  /// No description provided for @noConversationsYet.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get noConversationsYet;

  /// No description provided for @noContactInvitations.
  ///
  /// In en, this message translates to:
  /// **'No contact invitations'**
  String get noContactInvitations;

  /// No description provided for @noCarpoolInvitations.
  ///
  /// In en, this message translates to:
  /// **'No carpool invitations'**
  String get noCarpoolInvitations;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get noNotifications;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @unreadTab.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unreadTab;

  /// No description provided for @unreadCount.
  ///
  /// In en, this message translates to:
  /// **'Unread ({count})'**
  String unreadCount(int count);

  /// No description provided for @profileNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Profile not available'**
  String get profileNotAvailable;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @verifiedParent.
  ///
  /// In en, this message translates to:
  /// **'Verified Parent'**
  String get verifiedParent;

  /// No description provided for @premiumMembership.
  ///
  /// In en, this message translates to:
  /// **'Premium Membership'**
  String get premiumMembership;

  /// No description provided for @upgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get upgrade;

  /// No description provided for @myChildren.
  ///
  /// In en, this message translates to:
  /// **'My Children'**
  String get myChildren;

  /// No description provided for @manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manage;

  /// No description provided for @noChildrenAddedYet.
  ///
  /// In en, this message translates to:
  /// **'No children added yet.'**
  String get noChildrenAddedYet;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @helpAndSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpAndSupport;

  /// No description provided for @reviewsAndRatings.
  ///
  /// In en, this message translates to:
  /// **'Reviews & Ratings'**
  String get reviewsAndRatings;

  /// No description provided for @subscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get subscriptions;

  /// No description provided for @addChild.
  ///
  /// In en, this message translates to:
  /// **'Add Child'**
  String get addChild;

  /// No description provided for @editChild.
  ///
  /// In en, this message translates to:
  /// **'Edit Child'**
  String get editChild;

  /// No description provided for @addYourChild.
  ///
  /// In en, this message translates to:
  /// **'Add Your Child'**
  String get addYourChild;

  /// No description provided for @addChildToStart.
  ///
  /// In en, this message translates to:
  /// **'Add at least one child to start using HadiKid'**
  String get addChildToStart;

  /// No description provided for @continueToHome.
  ///
  /// In en, this message translates to:
  /// **'Continue to Home'**
  String get continueToHome;

  /// No description provided for @addAnotherChild.
  ///
  /// In en, this message translates to:
  /// **'+ Add Another Child'**
  String get addAnotherChild;

  /// No description provided for @childFullName.
  ///
  /// In en, this message translates to:
  /// **'Child\'s Full Name'**
  String get childFullName;

  /// No description provided for @enterChildName.
  ///
  /// In en, this message translates to:
  /// **'Enter child\'s name'**
  String get enterChildName;

  /// No description provided for @enterSchoolName.
  ///
  /// In en, this message translates to:
  /// **'Enter school name'**
  String get enterSchoolName;

  /// No description provided for @gradeExample.
  ///
  /// In en, this message translates to:
  /// **'e.g., 3rd Grade'**
  String get gradeExample;

  /// No description provided for @gradeOptionKindergarten.
  ///
  /// In en, this message translates to:
  /// **'Kindergarten'**
  String get gradeOptionKindergarten;

  /// No description provided for @gradeOption1.
  ///
  /// In en, this message translates to:
  /// **'1st Grade'**
  String get gradeOption1;

  /// No description provided for @gradeOption2.
  ///
  /// In en, this message translates to:
  /// **'2nd Grade'**
  String get gradeOption2;

  /// No description provided for @gradeOption3.
  ///
  /// In en, this message translates to:
  /// **'3rd Grade'**
  String get gradeOption3;

  /// No description provided for @gradeOption4.
  ///
  /// In en, this message translates to:
  /// **'4th Grade'**
  String get gradeOption4;

  /// No description provided for @gradeOption5.
  ///
  /// In en, this message translates to:
  /// **'5th Grade'**
  String get gradeOption5;

  /// No description provided for @gradeOption6.
  ///
  /// In en, this message translates to:
  /// **'6th Grade'**
  String get gradeOption6;

  /// No description provided for @gradeOption7.
  ///
  /// In en, this message translates to:
  /// **'7th Grade'**
  String get gradeOption7;

  /// No description provided for @gradeOption8.
  ///
  /// In en, this message translates to:
  /// **'8th Grade'**
  String get gradeOption8;

  /// No description provided for @gradeOption9.
  ///
  /// In en, this message translates to:
  /// **'9th Grade'**
  String get gradeOption9;

  /// No description provided for @gradeOption10.
  ///
  /// In en, this message translates to:
  /// **'10th Grade'**
  String get gradeOption10;

  /// No description provided for @gradeOption11.
  ///
  /// In en, this message translates to:
  /// **'11th Grade'**
  String get gradeOption11;

  /// No description provided for @gradeOption12.
  ///
  /// In en, this message translates to:
  /// **'12th Grade'**
  String get gradeOption12;

  /// No description provided for @yourRelationship.
  ///
  /// In en, this message translates to:
  /// **'Your Relationship'**
  String get yourRelationship;

  /// No description provided for @childAddedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Child added successfully!'**
  String get childAddedSuccess;

  /// No description provided for @childUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Child updated successfully!'**
  String get childUpdatedSuccess;

  /// No description provided for @operationFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed. Please try again.'**
  String get operationFailed;

  /// No description provided for @eventTitle.
  ///
  /// In en, this message translates to:
  /// **'Event Title'**
  String get eventTitle;

  /// No description provided for @eventTitleHint.
  ///
  /// In en, this message translates to:
  /// **'E.g., Morning School Run'**
  String get eventTitleHint;

  /// No description provided for @pickupLocation.
  ///
  /// In en, this message translates to:
  /// **'Pickup Location'**
  String get pickupLocation;

  /// No description provided for @searchPickupAddress.
  ///
  /// In en, this message translates to:
  /// **'Search pickup address'**
  String get searchPickupAddress;

  /// No description provided for @searchDestinationAddress.
  ///
  /// In en, this message translates to:
  /// **'Search destination address'**
  String get searchDestinationAddress;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start Time'**
  String get startTime;

  /// No description provided for @estimatedArrivalTime.
  ///
  /// In en, this message translates to:
  /// **'Estimated Arrival Time'**
  String get estimatedArrivalTime;

  /// No description provided for @scheduleOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get scheduleOnce;

  /// No description provided for @scheduleDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get scheduleDaily;

  /// No description provided for @scheduleCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get scheduleCustom;

  /// No description provided for @selectChildrenAttending.
  ///
  /// In en, this message translates to:
  /// **'Select Children Attending'**
  String get selectChildrenAttending;

  /// No description provided for @notesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (Optional)'**
  String get notesOptional;

  /// No description provided for @notesHint.
  ///
  /// In en, this message translates to:
  /// **'Add any additional information...'**
  String get notesHint;

  /// No description provided for @noChildrenAddFirst.
  ///
  /// In en, this message translates to:
  /// **'No children found. Please add children first.'**
  String get noChildrenAddFirst;

  /// No description provided for @updateCarpool.
  ///
  /// In en, this message translates to:
  /// **'Update Carpool'**
  String get updateCarpool;

  /// No description provided for @pleaseEnterCarpoolTitle.
  ///
  /// In en, this message translates to:
  /// **'Please enter a carpool title'**
  String get pleaseEnterCarpoolTitle;

  /// No description provided for @pleaseSelectAtLeastOneChild.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one child'**
  String get pleaseSelectAtLeastOneChild;

  /// No description provided for @carpoolIdNotFound.
  ///
  /// In en, this message translates to:
  /// **'Carpool id not found'**
  String get carpoolIdNotFound;

  /// No description provided for @carpoolCreatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Carpool created successfully'**
  String get carpoolCreatedSuccess;

  /// No description provided for @carpoolUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Carpool updated successfully'**
  String get carpoolUpdatedSuccess;

  /// No description provided for @failedToCreateCarpool.
  ///
  /// In en, this message translates to:
  /// **'Failed to create carpool'**
  String get failedToCreateCarpool;

  /// No description provided for @failedToUpdateCarpool.
  ///
  /// In en, this message translates to:
  /// **'Failed to update carpool'**
  String get failedToUpdateCarpool;

  /// No description provided for @inviteCancelled.
  ///
  /// In en, this message translates to:
  /// **'Invite cancelled'**
  String get inviteCancelled;

  /// No description provided for @nearbyFamilies.
  ///
  /// In en, this message translates to:
  /// **'Nearby Families'**
  String get nearbyFamilies;

  /// No description provided for @noFamiliesNearby.
  ///
  /// In en, this message translates to:
  /// **'No families found nearby'**
  String get noFamiliesNearby;

  /// No description provided for @searchFamiliesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, school or phone...'**
  String get searchFamiliesHint;

  /// No description provided for @viewProfile.
  ///
  /// In en, this message translates to:
  /// **'View Profile'**
  String get viewProfile;

  /// No description provided for @contactList.
  ///
  /// In en, this message translates to:
  /// **'Contact List'**
  String get contactList;

  /// No description provided for @noContactsFound.
  ///
  /// In en, this message translates to:
  /// **'No contacts found'**
  String get noContactsFound;

  /// No description provided for @deleteContact.
  ///
  /// In en, this message translates to:
  /// **'Delete Contact'**
  String get deleteContact;

  /// No description provided for @deleteContactConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure to delete this contact?'**
  String get deleteContactConfirm;

  /// No description provided for @inviteToCarpool.
  ///
  /// In en, this message translates to:
  /// **'Invite to Carpool'**
  String get inviteToCarpool;

  /// No description provided for @noCarpoolsToInvite.
  ///
  /// In en, this message translates to:
  /// **'No carpools available to invite'**
  String get noCarpoolsToInvite;

  /// No description provided for @sendInvite.
  ///
  /// In en, this message translates to:
  /// **'Send Invite'**
  String get sendInvite;

  /// No description provided for @rateYourExperience.
  ///
  /// In en, this message translates to:
  /// **'Rate Your Experience'**
  String get rateYourExperience;

  /// No description provided for @editYourRating.
  ///
  /// In en, this message translates to:
  /// **'Edit Your Rating'**
  String get editYourRating;

  /// No description provided for @howWasExperience.
  ///
  /// In en, this message translates to:
  /// **'How was your carpool experience?'**
  String get howWasExperience;

  /// No description provided for @tapStarToRate.
  ///
  /// In en, this message translates to:
  /// **'Tap a star to rate'**
  String get tapStarToRate;

  /// No description provided for @submitRating.
  ///
  /// In en, this message translates to:
  /// **'Submit Rating'**
  String get submitRating;

  /// No description provided for @updateRating.
  ///
  /// In en, this message translates to:
  /// **'Update Rating'**
  String get updateRating;

  /// No description provided for @pleaseSelectRating.
  ///
  /// In en, this message translates to:
  /// **'Please select a rating before submitting'**
  String get pleaseSelectRating;

  /// No description provided for @unknownDriver.
  ///
  /// In en, this message translates to:
  /// **'Unknown Driver'**
  String get unknownDriver;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// No description provided for @verificationEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent successfully'**
  String get verificationEmailSent;

  /// No description provided for @driverPhoneNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Driver phone number not available'**
  String get driverPhoneNotAvailable;

  /// No description provided for @phoneNumberNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Phone number not available'**
  String get phoneNumberNotAvailable;

  /// No description provided for @couldNotOpenPhoneDialer.
  ///
  /// In en, this message translates to:
  /// **'Could not open phone dialer'**
  String get couldNotOpenPhoneDialer;

  /// No description provided for @chatNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Chat not available for this carpool'**
  String get chatNotAvailable;

  /// No description provided for @readyToStart.
  ///
  /// In en, this message translates to:
  /// **'Ready to Start'**
  String get readyToStart;

  /// No description provided for @readyToStartQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ready to Start?'**
  String get readyToStartQuestion;

  /// No description provided for @readyToStartMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to start this carpool trip? All members will be notified and live tracking will begin.'**
  String get readyToStartMessage;

  /// No description provided for @beforeStarting.
  ///
  /// In en, this message translates to:
  /// **'Before Starting'**
  String get beforeStarting;

  /// No description provided for @startTrip.
  ///
  /// In en, this message translates to:
  /// **'Start Trip'**
  String get startTrip;

  /// No description provided for @tripInProgress.
  ///
  /// In en, this message translates to:
  /// **'TRIP IN PROGRESS'**
  String get tripInProgress;

  /// No description provided for @carpoolTrip.
  ///
  /// In en, this message translates to:
  /// **'Carpool Trip'**
  String get carpoolTrip;

  /// No description provided for @pickedUp.
  ///
  /// In en, this message translates to:
  /// **'Picked Up'**
  String get pickedUp;

  /// No description provided for @droppedOff.
  ///
  /// In en, this message translates to:
  /// **'Dropped Off'**
  String get droppedOff;

  /// No description provided for @markAsArrived.
  ///
  /// In en, this message translates to:
  /// **'Mark as Arrived'**
  String get markAsArrived;

  /// No description provided for @pickupChecklist.
  ///
  /// In en, this message translates to:
  /// **'Pickup Checklist'**
  String get pickupChecklist;

  /// No description provided for @dropoffChecklist.
  ///
  /// In en, this message translates to:
  /// **'Drop-off Checklist'**
  String get dropoffChecklist;

  /// No description provided for @onBoard.
  ///
  /// In en, this message translates to:
  /// **'On board'**
  String get onBoard;

  /// No description provided for @waitingForPickup.
  ///
  /// In en, this message translates to:
  /// **'Waiting for pickup'**
  String get waitingForPickup;

  /// No description provided for @completeTrip.
  ///
  /// In en, this message translates to:
  /// **'Complete Trip'**
  String get completeTrip;

  /// No description provided for @confirmation.
  ///
  /// In en, this message translates to:
  /// **'Confirmation'**
  String get confirmation;

  /// No description provided for @completeThisTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete This Trip?'**
  String get completeThisTripTitle;

  /// No description provided for @searchAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Search address...'**
  String get searchAddressHint;

  /// No description provided for @confirmLocation.
  ///
  /// In en, this message translates to:
  /// **'Confirm Location'**
  String get confirmLocation;

  /// No description provided for @pleaseSelectLocation.
  ///
  /// In en, this message translates to:
  /// **'Please select a location on map or search'**
  String get pleaseSelectLocation;

  /// No description provided for @travelTime.
  ///
  /// In en, this message translates to:
  /// **'Travel Time'**
  String get travelTime;

  /// No description provided for @vehicle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get vehicle;

  /// No description provided for @calculatingArrival.
  ///
  /// In en, this message translates to:
  /// **'Calculating arrival...'**
  String get calculatingArrival;

  /// No description provided for @viewOnMap.
  ///
  /// In en, this message translates to:
  /// **'View on Map'**
  String get viewOnMap;

  /// No description provided for @trackLive.
  ///
  /// In en, this message translates to:
  /// **'Track Live'**
  String get trackLive;

  /// No description provided for @cannotTrackLiveCompleted.
  ///
  /// In en, this message translates to:
  /// **'This trip cannot be tracked live because it is COMPLETED.'**
  String get cannotTrackLiveCompleted;

  /// No description provided for @cannotTrackLiveUpcoming.
  ///
  /// In en, this message translates to:
  /// **'This trip cannot be tracked live because it has not started yet.'**
  String get cannotTrackLiveUpcoming;

  /// No description provided for @deleteCarpool.
  ///
  /// In en, this message translates to:
  /// **'Delete Carpool'**
  String get deleteCarpool;

  /// No description provided for @leaveCarpool.
  ///
  /// In en, this message translates to:
  /// **'Leave Carpool'**
  String get leaveCarpool;

  /// No description provided for @becomeADriver.
  ///
  /// In en, this message translates to:
  /// **'Become a Driver'**
  String get becomeADriver;

  /// No description provided for @youAreTheDriver.
  ///
  /// In en, this message translates to:
  /// **'You are the driver'**
  String get youAreTheDriver;

  /// No description provided for @membersCount.
  ///
  /// In en, this message translates to:
  /// **'Members ({count})'**
  String membersCount(int count);

  /// No description provided for @noMembersFound.
  ///
  /// In en, this message translates to:
  /// **'No members found'**
  String get noMembersFound;

  /// No description provided for @communityMember.
  ///
  /// In en, this message translates to:
  /// **'Community Member'**
  String get communityMember;

  /// No description provided for @typeMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get typeMessageHint;

  /// No description provided for @noMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessagesYet;

  /// No description provided for @imageSavedToGallery.
  ///
  /// In en, this message translates to:
  /// **'Image saved to gallery'**
  String get imageSavedToGallery;

  /// No description provided for @failedToSaveImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to save image'**
  String get failedToSaveImage;

  /// No description provided for @failedToSendImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to send image'**
  String get failedToSendImage;

  /// No description provided for @systemMessage.
  ///
  /// In en, this message translates to:
  /// **'System message'**
  String get systemMessage;

  /// No description provided for @requestAccepted.
  ///
  /// In en, this message translates to:
  /// **'Request accepted!'**
  String get requestAccepted;

  /// No description provided for @requestRejected.
  ///
  /// In en, this message translates to:
  /// **'Request rejected'**
  String get requestRejected;

  /// No description provided for @requestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled'**
  String get requestCancelled;

  /// No description provided for @invalidCarpoolInvitation.
  ///
  /// In en, this message translates to:
  /// **'Invalid carpool invitation'**
  String get invalidCarpoolInvitation;

  /// No description provided for @carpoolInvitationAccepted.
  ///
  /// In en, this message translates to:
  /// **'Carpool invitation accepted!'**
  String get carpoolInvitationAccepted;

  /// No description provided for @carpoolInvitationDeclined.
  ///
  /// In en, this message translates to:
  /// **'Carpool invitation declined'**
  String get carpoolInvitationDeclined;

  /// No description provided for @selectChildren.
  ///
  /// In en, this message translates to:
  /// **'Select Children'**
  String get selectChildren;

  /// No description provided for @quickReplyOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'I\'m on the way'**
  String get quickReplyOnTheWay;

  /// No description provided for @quickReplyRunningLate.
  ///
  /// In en, this message translates to:
  /// **'Running late'**
  String get quickReplyRunningLate;

  /// No description provided for @quickReplyReached.
  ///
  /// In en, this message translates to:
  /// **'Reached destination'**
  String get quickReplyReached;

  /// No description provided for @me.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get me;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @memberCount.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String memberCount(int count);

  /// No description provided for @childCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 child} other{{count} children}}'**
  String childCountLabel(int count);

  /// No description provided for @parentDistanceInfo.
  ///
  /// In en, this message translates to:
  /// **'{distance} km away • {childLabel}'**
  String parentDistanceInfo(String distance, String childLabel);

  /// No description provided for @kmAway.
  ///
  /// In en, this message translates to:
  /// **'{distance} km away'**
  String kmAway(String distance);

  /// No description provided for @arrivesInOneMinute.
  ///
  /// In en, this message translates to:
  /// **'Arrives in 1 minute'**
  String get arrivesInOneMinute;

  /// No description provided for @arrivesInTime.
  ///
  /// In en, this message translates to:
  /// **'Arrives in {time}'**
  String arrivesInTime(String time);

  /// No description provided for @arrivesInMinutes.
  ///
  /// In en, this message translates to:
  /// **'Arrives in {minutes} minutes'**
  String arrivesInMinutes(int minutes);

  /// No description provided for @driverLabel.
  ///
  /// In en, this message translates to:
  /// **'Driver: {name}'**
  String driverLabel(String name);

  /// No description provided for @ratingOutOfFive.
  ///
  /// In en, this message translates to:
  /// **'{rating} / 5'**
  String ratingOutOfFive(String rating);

  /// No description provided for @invitedParentsCount.
  ///
  /// In en, this message translates to:
  /// **'Invited Parents ({count})'**
  String invitedParentsCount(int count);

  /// No description provided for @inviteNearbyParents.
  ///
  /// In en, this message translates to:
  /// **'Invite Nearby Parents'**
  String get inviteNearbyParents;

  /// No description provided for @pleaseSelectField.
  ///
  /// In en, this message translates to:
  /// **'Please select {fieldLabel}'**
  String pleaseSelectField(String fieldLabel);

  /// No description provided for @failedWithError.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String failedWithError(String error);

  /// No description provided for @notAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get notAvailable;

  /// No description provided for @alreadyInvited.
  ///
  /// In en, this message translates to:
  /// **'Already Invited'**
  String get alreadyInvited;

  /// No description provided for @invitationPending.
  ///
  /// In en, this message translates to:
  /// **'Invitation Pending'**
  String get invitationPending;

  /// No description provided for @inviteToContact.
  ///
  /// In en, this message translates to:
  /// **'Invite to Contact'**
  String get inviteToContact;

  /// No description provided for @noBioAvailable.
  ///
  /// In en, this message translates to:
  /// **'No bio available.'**
  String get noBioAvailable;

  /// No description provided for @noReviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get noReviewsYet;

  /// No description provided for @anonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous'**
  String get anonymous;

  /// No description provided for @totalCarpools.
  ///
  /// In en, this message translates to:
  /// **'Total Carpools'**
  String get totalCarpools;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @joinedRecently.
  ///
  /// In en, this message translates to:
  /// **'Joined recently'**
  String get joinedRecently;

  /// No description provided for @validationFillAllFields.
  ///
  /// In en, this message translates to:
  /// **'Please fill all fields'**
  String get validationFillAllFields;

  /// No description provided for @profileUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully!'**
  String get profileUpdatedSuccess;

  /// No description provided for @failedToUpdateProfile.
  ///
  /// In en, this message translates to:
  /// **'Failed to update profile.'**
  String get failedToUpdateProfile;

  /// No description provided for @passwordChangedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password changed successfully!'**
  String get passwordChangedSuccess;

  /// No description provided for @failedToChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Failed to change password.'**
  String get failedToChangePassword;

  /// No description provided for @deleteChild.
  ///
  /// In en, this message translates to:
  /// **'Delete Child'**
  String get deleteChild;

  /// No description provided for @deleteChildConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove this child from your profile? This action cannot be undone.'**
  String get deleteChildConfirmMessage;

  /// No description provided for @cannotDeleteLastChildMessage.
  ///
  /// In en, this message translates to:
  /// **'This child cannot be deleted. There must be at least one child saved under your profile.'**
  String get cannotDeleteLastChildMessage;

  /// No description provided for @unableToDelete.
  ///
  /// In en, this message translates to:
  /// **'Unable to delete'**
  String get unableToDelete;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @failedToDelete.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete.'**
  String get failedToDelete;

  /// No description provided for @subscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscription;

  /// No description provided for @frequentlyAskedQuestions.
  ///
  /// In en, this message translates to:
  /// **'Frequently Asked Questions'**
  String get frequentlyAskedQuestions;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get contactSupport;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @communityGuidelines.
  ///
  /// In en, this message translates to:
  /// **'Community Guidelines'**
  String get communityGuidelines;

  /// No description provided for @failedToLoadDocument.
  ///
  /// In en, this message translates to:
  /// **'Failed to load document'**
  String get failedToLoadDocument;

  /// No description provided for @noIncomingReviews.
  ///
  /// In en, this message translates to:
  /// **'No incoming reviews yet'**
  String get noIncomingReviews;

  /// No description provided for @noOutgoingRatings.
  ///
  /// In en, this message translates to:
  /// **'You have not given any ratings yet'**
  String get noOutgoingRatings;

  /// No description provided for @averageRating.
  ///
  /// In en, this message translates to:
  /// **'Average Rating'**
  String get averageRating;

  /// No description provided for @incoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get incoming;

  /// No description provided for @outgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get outgoing;

  /// No description provided for @someone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get someone;

  /// No description provided for @carpoolChat.
  ///
  /// In en, this message translates to:
  /// **'Carpool Chat'**
  String get carpoolChat;

  /// No description provided for @youAreNowDriver.
  ///
  /// In en, this message translates to:
  /// **'You are now the driver'**
  String get youAreNowDriver;

  /// No description provided for @noDate.
  ///
  /// In en, this message translates to:
  /// **'No Date'**
  String get noDate;

  /// No description provided for @noPickupAddress.
  ///
  /// In en, this message translates to:
  /// **'No pickup address'**
  String get noPickupAddress;

  /// No description provided for @noDestinationAddress.
  ///
  /// In en, this message translates to:
  /// **'No destination address'**
  String get noDestinationAddress;

  /// No description provided for @selectAddress.
  ///
  /// In en, this message translates to:
  /// **'Select Address'**
  String get selectAddress;

  /// No description provided for @tapToSelectAddress.
  ///
  /// In en, this message translates to:
  /// **'Tap to select address on map'**
  String get tapToSelectAddress;

  /// No description provided for @schoolPreference.
  ///
  /// In en, this message translates to:
  /// **'School Preference'**
  String get schoolPreference;

  /// No description provided for @bioAbout.
  ///
  /// In en, this message translates to:
  /// **'Bio / About'**
  String get bioAbout;

  /// No description provided for @tellAboutYourselfHint.
  ///
  /// In en, this message translates to:
  /// **'Tell others about yourself...'**
  String get tellAboutYourselfHint;

  /// No description provided for @emergencyContact.
  ///
  /// In en, this message translates to:
  /// **'Emergency Contact'**
  String get emergencyContact;

  /// No description provided for @emergencyContactHint.
  ///
  /// In en, this message translates to:
  /// **'Phone Number (5XXXXXXXXX)'**
  String get emergencyContactHint;

  /// No description provided for @clickCameraToChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Click camera icon to change photo'**
  String get clickCameraToChangePhoto;

  /// No description provided for @locationServiceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location service is disabled.'**
  String get locationServiceDisabled;

  /// No description provided for @locationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission denied.'**
  String get locationPermissionDenied;

  /// No description provided for @locationPermissionPermanentlyDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission permanently denied.'**
  String get locationPermissionPermanentlyDenied;

  /// No description provided for @failedToGetLocation.
  ///
  /// In en, this message translates to:
  /// **'Failed to get location.'**
  String get failedToGetLocation;

  /// No description provided for @setNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Set New Password'**
  String get setNewPassword;

  /// No description provided for @changePasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a secure new password to protect your account.'**
  String get changePasswordSubtitle;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save Password'**
  String get savePassword;

  /// No description provided for @newPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'New passwords do not match!'**
  String get newPasswordsDoNotMatch;

  /// No description provided for @childDetails.
  ///
  /// In en, this message translates to:
  /// **'Child Details'**
  String get childDetails;

  /// No description provided for @editDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit Details'**
  String get editDetails;

  /// No description provided for @addedByRelationship.
  ///
  /// In en, this message translates to:
  /// **'Added by {relationship}'**
  String addedByRelationship(String relationship);

  /// No description provided for @dayMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get dayMonday;

  /// No description provided for @dayTuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get dayTuesday;

  /// No description provided for @dayWednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get dayWednesday;

  /// No description provided for @dayThursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get dayThursday;

  /// No description provided for @dayFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get dayFriday;

  /// No description provided for @daySaturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get daySaturday;

  /// No description provided for @daySunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get daySunday;

  /// No description provided for @datePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'mm/dd/yyyy'**
  String get datePlaceholder;

  /// No description provided for @timePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'--:--'**
  String get timePlaceholder;

  /// No description provided for @noChildrenInTrip.
  ///
  /// In en, this message translates to:
  /// **'No children in this trip'**
  String get noChildrenInTrip;

  /// No description provided for @unattended.
  ///
  /// In en, this message translates to:
  /// **'(Unattended)'**
  String get unattended;

  /// No description provided for @couldNotLoadPlaceDetails.
  ///
  /// In en, this message translates to:
  /// **'Could not load place details'**
  String get couldNotLoadPlaceDetails;

  /// No description provided for @couldNotGetAddress.
  ///
  /// In en, this message translates to:
  /// **'Could not get address for this point'**
  String get couldNotGetAddress;

  /// No description provided for @driverInfoNotFound.
  ///
  /// In en, this message translates to:
  /// **'Driver info not found in notification'**
  String get driverInfoNotFound;

  /// No description provided for @cannotRateYourself.
  ///
  /// In en, this message translates to:
  /// **'You cannot rate yourself'**
  String get cannotRateYourself;

  /// No description provided for @failedToDeleteNotification.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete notification'**
  String get failedToDeleteNotification;

  /// No description provided for @inviteDataIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Invite data incomplete'**
  String get inviteDataIncomplete;

  /// No description provided for @invitationDataInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invitation data is invalid. Please refresh and try again.'**
  String get invitationDataInvalid;

  /// No description provided for @noChildrenAddChildFirst.
  ///
  /// In en, this message translates to:
  /// **'No children found. Please add a child first.'**
  String get noChildrenAddChildFirst;

  /// No description provided for @chooseChildForCarpool.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one child for this carpool'**
  String get chooseChildForCarpool;

  /// No description provided for @addToInviteList.
  ///
  /// In en, this message translates to:
  /// **'Add to Invite List'**
  String get addToInviteList;

  /// No description provided for @searchContactsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, school or phone...'**
  String get searchContactsHint;

  /// No description provided for @inviteParentsWithChildrenOnly.
  ///
  /// In en, this message translates to:
  /// **'You can only invite parents who already added children to their profile.'**
  String get inviteParentsWithChildrenOnly;

  /// No description provided for @selectCarpoolsToInvite.
  ///
  /// In en, this message translates to:
  /// **'Select carpool(s) to invite {name}'**
  String selectCarpoolsToInvite(String name);

  /// No description provided for @writeReviewOptional.
  ///
  /// In en, this message translates to:
  /// **'Write a Review (Optional)'**
  String get writeReviewOptional;

  /// No description provided for @shareExperienceHint.
  ///
  /// In en, this message translates to:
  /// **'Share your experience with other parents...'**
  String get shareExperienceHint;

  /// No description provided for @quickFeedback.
  ///
  /// In en, this message translates to:
  /// **'Quick Feedback'**
  String get quickFeedback;

  /// No description provided for @feedbackPunctual.
  ///
  /// In en, this message translates to:
  /// **'Punctual'**
  String get feedbackPunctual;

  /// No description provided for @feedbackSafeDriver.
  ///
  /// In en, this message translates to:
  /// **'Safe Driver'**
  String get feedbackSafeDriver;

  /// No description provided for @feedbackFriendly.
  ///
  /// In en, this message translates to:
  /// **'Friendly'**
  String get feedbackFriendly;

  /// No description provided for @feedbackCleanVehicle.
  ///
  /// In en, this message translates to:
  /// **'Clean Vehicle'**
  String get feedbackCleanVehicle;

  /// No description provided for @feedbackGoodWithKids.
  ///
  /// In en, this message translates to:
  /// **'Good with Kids'**
  String get feedbackGoodWithKids;

  /// No description provided for @feedbackProfessional.
  ///
  /// In en, this message translates to:
  /// **'Professional'**
  String get feedbackProfessional;

  /// No description provided for @driverIdNotFound.
  ///
  /// In en, this message translates to:
  /// **'Driver id not found'**
  String get driverIdNotFound;

  /// No description provided for @carpoolNotFound.
  ///
  /// In en, this message translates to:
  /// **'Carpool not found'**
  String get carpoolNotFound;

  /// No description provided for @failedToLoadCarpool.
  ///
  /// In en, this message translates to:
  /// **'Failed to load carpool'**
  String get failedToLoadCarpool;

  /// No description provided for @dateTimeTbd.
  ///
  /// In en, this message translates to:
  /// **'Date & Time TBD'**
  String get dateTimeTbd;

  /// No description provided for @checklistVehicleReady.
  ///
  /// In en, this message translates to:
  /// **'Vehicle is ready and safe'**
  String get checklistVehicleReady;

  /// No description provided for @checklistSeatBelts.
  ///
  /// In en, this message translates to:
  /// **'All seat belts are working'**
  String get checklistSeatBelts;

  /// No description provided for @checklistPhoneCharged.
  ///
  /// In en, this message translates to:
  /// **'Phone is charged'**
  String get checklistPhoneCharged;

  /// No description provided for @checklistRoutePlanned.
  ///
  /// In en, this message translates to:
  /// **'Route is planned'**
  String get checklistRoutePlanned;

  /// No description provided for @childrenCount.
  ///
  /// In en, this message translates to:
  /// **'Children ({count})'**
  String childrenCount(int count);

  /// No description provided for @noChildrenForCarpool.
  ///
  /// In en, this message translates to:
  /// **'No children found for this carpool'**
  String get noChildrenForCarpool;

  /// No description provided for @noCarpools.
  ///
  /// In en, this message translates to:
  /// **'No Carpools'**
  String get noCarpools;

  /// No description provided for @gradeLabel.
  ///
  /// In en, this message translates to:
  /// **'Grade {grade}'**
  String gradeLabel(String grade);

  /// No description provided for @reviewsCount.
  ///
  /// In en, this message translates to:
  /// **'Reviews ({count})'**
  String reviewsCount(int count);

  /// No description provided for @joinedMonthYear.
  ///
  /// In en, this message translates to:
  /// **'Joined {month} {year}'**
  String joinedMonthYear(String month, String year);

  /// No description provided for @sendInviteCount.
  ///
  /// In en, this message translates to:
  /// **'Send Invite ({count})'**
  String sendInviteCount(int count);

  /// No description provided for @addToInviteListCount.
  ///
  /// In en, this message translates to:
  /// **'Add to Invite List ({count})'**
  String addToInviteListCount(int count);

  /// No description provided for @deleteCarpoolConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this carpool?'**
  String get deleteCarpoolConfirm;

  /// No description provided for @leaveCarpoolConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to leave this carpool?'**
  String get leaveCarpoolConfirm;

  /// No description provided for @noDriverAssigned.
  ///
  /// In en, this message translates to:
  /// **'No Driver Assigned'**
  String get noDriverAssigned;

  /// No description provided for @carpoolNeedsDriver.
  ///
  /// In en, this message translates to:
  /// **'This carpool needs a driver. You can volunteer to drive.'**
  String get carpoolNeedsDriver;

  /// No description provided for @volunteeredAsDriver.
  ///
  /// In en, this message translates to:
  /// **'You\'ve volunteered as the driver for this carpool.'**
  String get volunteeredAsDriver;

  /// No description provided for @removeDriverRole.
  ///
  /// In en, this message translates to:
  /// **'Remove Driver Role'**
  String get removeDriverRole;

  /// No description provided for @defaultCarpoolNotes.
  ///
  /// In en, this message translates to:
  /// **'Please be on time. Kids should bring their backpacks.'**
  String get defaultCarpoolNotes;

  /// No description provided for @removedFromDriverSeat.
  ///
  /// In en, this message translates to:
  /// **'Removed from driver seat'**
  String get removedFromDriverSeat;

  /// No description provided for @roundNotFound.
  ///
  /// In en, this message translates to:
  /// **'Round not found'**
  String get roundNotFound;

  /// No description provided for @onlyMembersCanBecomeDriver.
  ///
  /// In en, this message translates to:
  /// **'Only carpool members can become driver'**
  String get onlyMembersCanBecomeDriver;

  /// No description provided for @completeThisTripMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to complete this carpool trip?'**
  String get completeThisTripMessage;

  /// No description provided for @markChildAbsentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mark this child as absent/unattended for pickup?'**
  String get markChildAbsentConfirm;

  /// No description provided for @imageUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Image upload failed'**
  String get imageUploadFailed;

  /// No description provided for @faqCreateCarpoolQuestion.
  ///
  /// In en, this message translates to:
  /// **'How to create a carpool?'**
  String get faqCreateCarpoolQuestion;

  /// No description provided for @faqCreateCarpoolAnswer.
  ///
  /// In en, this message translates to:
  /// **'Go to the Home tab, tap the + Create Carpool button, and fill in the details.'**
  String get faqCreateCarpoolAnswer;

  /// No description provided for @faqInviteParentsQuestion.
  ///
  /// In en, this message translates to:
  /// **'How to invite parents to my carpool?'**
  String get faqInviteParentsQuestion;

  /// No description provided for @faqInviteParentsAnswer.
  ///
  /// In en, this message translates to:
  /// **'Go to Profile > My Contact List, tap a parent, then tap Invite to Carpool.'**
  String get faqInviteParentsAnswer;

  /// No description provided for @faqDriverAssignmentQuestion.
  ///
  /// In en, this message translates to:
  /// **'How does driver assignment work?'**
  String get faqDriverAssignmentQuestion;

  /// No description provided for @faqDriverAssignmentAnswer.
  ///
  /// In en, this message translates to:
  /// **'Any parent participating in the carpool can volunteer to be a driver.'**
  String get faqDriverAssignmentAnswer;

  /// No description provided for @faqTrackingQuestion.
  ///
  /// In en, this message translates to:
  /// **'How does tracking work?'**
  String get faqTrackingQuestion;

  /// No description provided for @faqTrackingAnswer.
  ///
  /// In en, this message translates to:
  /// **'Once a trip starts, live tracking is enabled. All carpool members can see the driver\'s location in real time.'**
  String get faqTrackingAnswer;

  /// No description provided for @faqAllFaqsQuestion.
  ///
  /// In en, this message translates to:
  /// **'All FAQs'**
  String get faqAllFaqsQuestion;

  /// No description provided for @liveChatSupport.
  ///
  /// In en, this message translates to:
  /// **'Live Chat Support'**
  String get liveChatSupport;

  /// No description provided for @chatWithSupportTeam.
  ///
  /// In en, this message translates to:
  /// **'Chat with our support team'**
  String get chatWithSupportTeam;

  /// No description provided for @emailSupport.
  ///
  /// In en, this message translates to:
  /// **'Email Support'**
  String get emailSupport;

  /// No description provided for @callSupport.
  ///
  /// In en, this message translates to:
  /// **'Call Support'**
  String get callSupport;

  /// No description provided for @additionalSupport.
  ///
  /// In en, this message translates to:
  /// **'Additional Support'**
  String get additionalSupport;

  /// No description provided for @hadikidSupport.
  ///
  /// In en, this message translates to:
  /// **'HadiKid Support'**
  String get hadikidSupport;

  /// No description provided for @legalInformation.
  ///
  /// In en, this message translates to:
  /// **'Legal Information'**
  String get legalInformation;

  /// No description provided for @appInformation.
  ///
  /// In en, this message translates to:
  /// **'App Information'**
  String get appInformation;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get appVersion;

  /// No description provided for @lastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last Updated'**
  String get lastUpdated;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get upToDate;

  /// No description provided for @appAlreadyUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Your app is already up to date!'**
  String get appAlreadyUpToDate;

  /// No description provided for @supportConversationNotFound.
  ///
  /// In en, this message translates to:
  /// **'Support conversation not found'**
  String get supportConversationNotFound;

  /// No description provided for @failedToOpenSupportChat.
  ///
  /// In en, this message translates to:
  /// **'Failed to open support chat'**
  String get failedToOpenSupportChat;

  /// No description provided for @couldNotOpenEmailApp.
  ///
  /// In en, this message translates to:
  /// **'Could not open email app'**
  String get couldNotOpenEmailApp;

  /// No description provided for @customerSupport.
  ///
  /// In en, this message translates to:
  /// **'Customer Support'**
  String get customerSupport;

  /// No description provided for @hadikidNoAds.
  ///
  /// In en, this message translates to:
  /// **'HadiKid Reklamsız'**
  String get hadikidNoAds;

  /// No description provided for @hadikidPremium.
  ///
  /// In en, this message translates to:
  /// **'HadiKid Premium'**
  String get hadikidPremium;

  /// No description provided for @upgradeToNoAds.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to HadiKid For No Ads'**
  String get upgradeToNoAds;

  /// No description provided for @upgradeToPremium.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to HadiKid Premium'**
  String get upgradeToPremium;

  /// No description provided for @currentlyUsingFree.
  ///
  /// In en, this message translates to:
  /// **'You\'re currently using HadiKid Free'**
  String get currentlyUsingFree;

  /// No description provided for @currentlyUsingNoAds.
  ///
  /// In en, this message translates to:
  /// **'You\'re currently using HadiKid Reklamsız'**
  String get currentlyUsingNoAds;

  /// No description provided for @currentlyUsingPremium.
  ///
  /// In en, this message translates to:
  /// **'You\'re currently using HadiKid Premium'**
  String get currentlyUsingPremium;

  /// No description provided for @validationEnterChildName.
  ///
  /// In en, this message translates to:
  /// **'Please enter child\'s name'**
  String get validationEnterChildName;

  /// No description provided for @validationEnterSchoolName.
  ///
  /// In en, this message translates to:
  /// **'Please enter school name'**
  String get validationEnterSchoolName;

  /// No description provided for @validationEnterChildGrade.
  ///
  /// In en, this message translates to:
  /// **'Please enter child\'s grade'**
  String get validationEnterChildGrade;

  /// No description provided for @childRemoved.
  ///
  /// In en, this message translates to:
  /// **'Child removed.'**
  String get childRemoved;

  /// No description provided for @addChildPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add child\'s photo'**
  String get addChildPhoto;

  /// No description provided for @changeChildPhoto.
  ///
  /// In en, this message translates to:
  /// **'Change child\'s photo'**
  String get changeChildPhoto;

  /// No description provided for @pleaseSelectDateAndTimes.
  ///
  /// In en, this message translates to:
  /// **'Please select Date, Start Time, and Arrival Time'**
  String get pleaseSelectDateAndTimes;

  /// No description provided for @pleaseSelectSchedule.
  ///
  /// In en, this message translates to:
  /// **'Please select a schedule'**
  String get pleaseSelectSchedule;

  /// No description provided for @pleaseSelectCustomDays.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one day for custom schedule'**
  String get pleaseSelectCustomDays;

  /// No description provided for @failedToLoadCarpoolDetails.
  ///
  /// In en, this message translates to:
  /// **'Failed to load carpool details'**
  String get failedToLoadCarpoolDetails;

  /// No description provided for @cannotCancelInviteUserIdMissing.
  ///
  /// In en, this message translates to:
  /// **'Cannot cancel invite — user id missing'**
  String get cannotCancelInviteUserIdMissing;

  /// No description provided for @failedToCancelInvite.
  ///
  /// In en, this message translates to:
  /// **'Failed to cancel invite'**
  String get failedToCancelInvite;

  /// No description provided for @inviteContactsWithChildrenOnly.
  ///
  /// In en, this message translates to:
  /// **'You can only select contacts who have child(ren) under their profile'**
  String get inviteContactsWithChildrenOnly;

  /// No description provided for @noChildrenAdded.
  ///
  /// In en, this message translates to:
  /// **'No children added'**
  String get noChildrenAdded;

  /// No description provided for @withinKm.
  ///
  /// In en, this message translates to:
  /// **'Within {km} km'**
  String withinKm(String km);

  /// No description provided for @allFamilies.
  ///
  /// In en, this message translates to:
  /// **'All Families'**
  String get allFamilies;

  /// No description provided for @filterByDistance.
  ///
  /// In en, this message translates to:
  /// **'Filter by Distance'**
  String get filterByDistance;

  /// No description provided for @morningSchoolRunDefault.
  ///
  /// In en, this message translates to:
  /// **'Morning School Run'**
  String get morningSchoolRunDefault;

  /// No description provided for @preferencesSection.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferencesSection;

  /// No description provided for @communitySection.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get communitySection;

  /// No description provided for @supportSection.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get supportSection;

  /// No description provided for @accountSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;

  /// No description provided for @myContactList.
  ///
  /// In en, this message translates to:
  /// **'My Contact List'**
  String get myContactList;

  /// No description provided for @verificationStatus.
  ///
  /// In en, this message translates to:
  /// **'Verification Status'**
  String get verificationStatus;

  /// No description provided for @passwordChange.
  ///
  /// In en, this message translates to:
  /// **'Password Change'**
  String get passwordChange;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @incomingTab.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get incomingTab;

  /// No description provided for @outgoingTab.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get outgoingTab;

  /// No description provided for @averageGiven.
  ///
  /// In en, this message translates to:
  /// **'Average Given'**
  String get averageGiven;

  /// No description provided for @recentReviews.
  ///
  /// In en, this message translates to:
  /// **'Recent Reviews'**
  String get recentReviews;

  /// No description provided for @highestRated.
  ///
  /// In en, this message translates to:
  /// **'Highest Rated'**
  String get highestRated;

  /// No description provided for @positiveOnly.
  ///
  /// In en, this message translates to:
  /// **'Positive Only'**
  String get positiveOnly;

  /// No description provided for @carpoolTripLabel.
  ///
  /// In en, this message translates to:
  /// **'Carpool Trip'**
  String get carpoolTripLabel;

  /// No description provided for @exploreBody1.
  ///
  /// In en, this message translates to:
  /// **'Plan your child\'s school and activity rides safely and affordably with trusted parents through your shared ride network.'**
  String get exploreBody1;

  /// No description provided for @exploreBody2.
  ///
  /// In en, this message translates to:
  /// **'Only parents from your contact list can participate in carpools and volunteer as drivers.'**
  String get exploreBody2;

  /// No description provided for @exploreMenuIntro.
  ///
  /// In en, this message translates to:
  /// **'Below you will find the names of the main menu buttons along with their use cases.'**
  String get exploreMenuIntro;

  /// No description provided for @exploreSupportPrefix.
  ///
  /// In en, this message translates to:
  /// **'For additional details, please visit our '**
  String get exploreSupportPrefix;

  /// No description provided for @exploreSupportSuffix.
  ///
  /// In en, this message translates to:
  /// **' page.'**
  String get exploreSupportSuffix;

  /// No description provided for @exploreMenuHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home:'**
  String get exploreMenuHomeTitle;

  /// No description provided for @exploreMenuHomeDesc.
  ///
  /// In en, this message translates to:
  /// **'Quick access to create carpools, manage invitations, view upcoming rides, find HadiKid parents, and track your child\'s trip in real time.'**
  String get exploreMenuHomeDesc;

  /// No description provided for @exploreMenuCarpoolTitle.
  ///
  /// In en, this message translates to:
  /// **'Carpool:'**
  String get exploreMenuCarpoolTitle;

  /// No description provided for @exploreMenuCarpoolDesc.
  ///
  /// In en, this message translates to:
  /// **'Create carpools and invite trusted parents from your contact list to coordinate safe rides for school and activities.'**
  String get exploreMenuCarpoolDesc;

  /// No description provided for @exploreMenuInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Inbox:'**
  String get exploreMenuInboxTitle;

  /// No description provided for @exploreMenuInboxDesc.
  ///
  /// In en, this message translates to:
  /// **'Send and receive messages, manage contact requests, and respond to carpool invitations.'**
  String get exploreMenuInboxDesc;

  /// No description provided for @exploreMenuNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications:'**
  String get exploreMenuNotificationsTitle;

  /// No description provided for @exploreMenuNotificationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Stay updated on upcoming carpools, trip activity, invitations, and important alerts.'**
  String get exploreMenuNotificationsDesc;

  /// No description provided for @exploreMenuProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile:'**
  String get exploreMenuProfileTitle;

  /// No description provided for @exploreMenuProfileDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage your account, children\'s information, preferences, subscriptions, support, and more.'**
  String get exploreMenuProfileDesc;

  /// No description provided for @step01Title.
  ///
  /// In en, this message translates to:
  /// **'Step - 01:'**
  String get step01Title;

  /// No description provided for @step01Desc.
  ///
  /// In en, this message translates to:
  /// **'Create a carpool between two points.'**
  String get step01Desc;

  /// No description provided for @step02Title.
  ///
  /// In en, this message translates to:
  /// **'Step - 02:'**
  String get step02Title;

  /// No description provided for @step02Desc.
  ///
  /// In en, this message translates to:
  /// **'Invite your friends to carpool with you.'**
  String get step02Desc;

  /// No description provided for @step03Title.
  ///
  /// In en, this message translates to:
  /// **'Step - 03:'**
  String get step03Title;

  /// No description provided for @step03Desc.
  ///
  /// In en, this message translates to:
  /// **'Friends join and add their child\'s location.'**
  String get step03Desc;

  /// No description provided for @step04Title.
  ///
  /// In en, this message translates to:
  /// **'Step - 04:'**
  String get step04Title;

  /// No description provided for @step04Desc.
  ///
  /// In en, this message translates to:
  /// **'Parents Volunteer to Drive. We Send reminders and optimized routes.'**
  String get step04Desc;

  /// No description provided for @hemenBasla.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get hemenBasla;

  /// No description provided for @communityWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Our\nCommunity!'**
  String get communityWelcomeTitle;

  /// No description provided for @beRespectful.
  ///
  /// In en, this message translates to:
  /// **'Be Respectful'**
  String get beRespectful;

  /// No description provided for @prioritizeSafety.
  ///
  /// In en, this message translates to:
  /// **'Prioritize Safety'**
  String get prioritizeSafety;

  /// No description provided for @beReliable.
  ///
  /// In en, this message translates to:
  /// **'Be Reliable'**
  String get beReliable;

  /// No description provided for @prohibitedBehavior.
  ///
  /// In en, this message translates to:
  /// **'Prohibited Behavior'**
  String get prohibitedBehavior;

  /// No description provided for @consequences.
  ///
  /// In en, this message translates to:
  /// **'Consequences'**
  String get consequences;

  /// No description provided for @chatPhoto.
  ///
  /// In en, this message translates to:
  /// **'📷 Photo'**
  String get chatPhoto;

  /// No description provided for @failedToAcceptInvite.
  ///
  /// In en, this message translates to:
  /// **'Failed to accept invite'**
  String get failedToAcceptInvite;

  /// No description provided for @failedToDeclineInvite.
  ///
  /// In en, this message translates to:
  /// **'Failed to decline invite'**
  String get failedToDeclineInvite;

  /// No description provided for @failedToLoadChildren.
  ///
  /// In en, this message translates to:
  /// **'Failed to load children'**
  String get failedToLoadChildren;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m ago'**
  String minutesAgo(int minutes);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours}h ago'**
  String hoursAgo(int hours);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days}d ago'**
  String daysAgo(int days);

  /// No description provided for @defaultCarpoolName.
  ///
  /// In en, this message translates to:
  /// **'Carpool'**
  String get defaultCarpoolName;

  /// No description provided for @zeroKm.
  ///
  /// In en, this message translates to:
  /// **'0 km'**
  String get zeroKm;

  /// No description provided for @distanceKmFormat.
  ///
  /// In en, this message translates to:
  /// **'{value}km'**
  String distanceKmFormat(String value);

  /// No description provided for @selectDays.
  ///
  /// In en, this message translates to:
  /// **'Select Days'**
  String get selectDays;

  /// No description provided for @member.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get member;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @chatRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get chatRoleAdmin;

  /// No description provided for @failedToUpdatePickup.
  ///
  /// In en, this message translates to:
  /// **'Failed to update pickup'**
  String get failedToUpdatePickup;

  /// No description provided for @failedToUpdateDropoff.
  ///
  /// In en, this message translates to:
  /// **'Failed to update drop-off'**
  String get failedToUpdateDropoff;

  /// No description provided for @failedToAssignDriver.
  ///
  /// In en, this message translates to:
  /// **'Failed to assign driver'**
  String get failedToAssignDriver;

  /// No description provided for @failedToRemoveDriver.
  ///
  /// In en, this message translates to:
  /// **'Failed to remove driver'**
  String get failedToRemoveDriver;

  /// No description provided for @failedToStartTrip.
  ///
  /// In en, this message translates to:
  /// **'Failed to start trip'**
  String get failedToStartTrip;

  /// No description provided for @failedToCompleteTrip.
  ///
  /// In en, this message translates to:
  /// **'Failed to complete trip'**
  String get failedToCompleteTrip;

  /// No description provided for @failedToDeleteCarpool.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete carpool'**
  String get failedToDeleteCarpool;

  /// No description provided for @failedToLeaveCarpool.
  ///
  /// In en, this message translates to:
  /// **'Failed to leave carpool'**
  String get failedToLeaveCarpool;

  /// No description provided for @roundNotFoundForCarpool.
  ///
  /// In en, this message translates to:
  /// **'Round not found for this carpool'**
  String get roundNotFoundForCarpool;

  /// No description provided for @pleaseSelectFieldFromSearch.
  ///
  /// In en, this message translates to:
  /// **'Please select {fieldLabel} from search to set map location'**
  String pleaseSelectFieldFromSearch(String fieldLabel);

  /// No description provided for @pickupLocationLower.
  ///
  /// In en, this message translates to:
  /// **'pickup location'**
  String get pickupLocationLower;

  /// No description provided for @failedToSubmitRating.
  ///
  /// In en, this message translates to:
  /// **'Failed to submit rating'**
  String get failedToSubmitRating;

  /// No description provided for @beRespectfulFeedback.
  ///
  /// In en, this message translates to:
  /// **'Be respectful and constructive in your feedback'**
  String get beRespectfulFeedback;

  /// No description provided for @invitationsSentCount.
  ///
  /// In en, this message translates to:
  /// **'{count} invitations sent!'**
  String invitationsSentCount(int count);

  /// No description provided for @shareTrackCarpool.
  ///
  /// In en, this message translates to:
  /// **'Track my carpool: {title}'**
  String shareTrackCarpool(String title);

  /// No description provided for @openInHadikid.
  ///
  /// In en, this message translates to:
  /// **'Open in HadiKid:'**
  String get openInHadikid;

  /// No description provided for @failedToMarkArrived.
  ///
  /// In en, this message translates to:
  /// **'Failed to mark arrived'**
  String get failedToMarkArrived;

  /// No description provided for @childNameAge.
  ///
  /// In en, this message translates to:
  /// **'{name}, {age} years'**
  String childNameAge(String name, String age);

  /// No description provided for @reviewsInParens.
  ///
  /// In en, this message translates to:
  /// **'({count} reviews)'**
  String reviewsInParens(String count);

  /// No description provided for @parentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} parents'**
  String parentsCount(int count);

  /// No description provided for @childrenCountLower.
  ///
  /// In en, this message translates to:
  /// **'{count} children'**
  String childrenCountLower(int count);

  /// No description provided for @onBoardCapitalized.
  ///
  /// In en, this message translates to:
  /// **'On Board'**
  String get onBoardCapitalized;

  /// No description provided for @markChildAbsentConfirmFull.
  ///
  /// In en, this message translates to:
  /// **'Mark this child as absent/unattended for pickup? This will update the checklist.'**
  String get markChildAbsentConfirmFull;

  /// No description provided for @completeThisTripMessageFull.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to complete this carpool trip? This action will stop tracking and save the ride history.'**
  String get completeThisTripMessageFull;

  /// No description provided for @monthJanuary.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get monthJanuary;

  /// No description provided for @monthFebruary.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get monthFebruary;

  /// No description provided for @monthMarch.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get monthMarch;

  /// No description provided for @monthApril.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get monthApril;

  /// No description provided for @monthMay.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get monthMay;

  /// No description provided for @monthJune.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get monthJune;

  /// No description provided for @monthJuly.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get monthJuly;

  /// No description provided for @monthAugust.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get monthAugust;

  /// No description provided for @monthSeptember.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get monthSeptember;

  /// No description provided for @monthOctober.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get monthOctober;

  /// No description provided for @monthNovember.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get monthNovember;

  /// No description provided for @monthDecember.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get monthDecember;

  /// No description provided for @monthJan.
  ///
  /// In en, this message translates to:
  /// **'Jan'**
  String get monthJan;

  /// No description provided for @monthFeb.
  ///
  /// In en, this message translates to:
  /// **'Feb'**
  String get monthFeb;

  /// No description provided for @monthMar.
  ///
  /// In en, this message translates to:
  /// **'Mar'**
  String get monthMar;

  /// No description provided for @monthApr.
  ///
  /// In en, this message translates to:
  /// **'Apr'**
  String get monthApr;

  /// No description provided for @monthMayShort.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get monthMayShort;

  /// No description provided for @monthJun.
  ///
  /// In en, this message translates to:
  /// **'Jun'**
  String get monthJun;

  /// No description provided for @monthJul.
  ///
  /// In en, this message translates to:
  /// **'Jul'**
  String get monthJul;

  /// No description provided for @monthAug.
  ///
  /// In en, this message translates to:
  /// **'Aug'**
  String get monthAug;

  /// No description provided for @monthSep.
  ///
  /// In en, this message translates to:
  /// **'Sep'**
  String get monthSep;

  /// No description provided for @monthOct.
  ///
  /// In en, this message translates to:
  /// **'Oct'**
  String get monthOct;

  /// No description provided for @monthNov.
  ///
  /// In en, this message translates to:
  /// **'Nov'**
  String get monthNov;

  /// No description provided for @monthDec.
  ///
  /// In en, this message translates to:
  /// **'Dec'**
  String get monthDec;

  /// No description provided for @vehicleMarker.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get vehicleMarker;

  /// No description provided for @school.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get school;

  /// No description provided for @subscriptionBillingDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose between monthly or yearly billing and start enjoying your premium features.'**
  String get subscriptionBillingDescription;

  /// No description provided for @subscriptionFeatureInvitationSystem.
  ///
  /// In en, this message translates to:
  /// **'Invitation and approval system'**
  String get subscriptionFeatureInvitationSystem;

  /// No description provided for @subscriptionFeatureEventCreation.
  ///
  /// In en, this message translates to:
  /// **'Event creation and participation'**
  String get subscriptionFeatureEventCreation;

  /// No description provided for @subscriptionFeatureStandardMessaging.
  ///
  /// In en, this message translates to:
  /// **'Standard messaging'**
  String get subscriptionFeatureStandardMessaging;

  /// No description provided for @subscriptionFeatureStandardNotifications.
  ///
  /// In en, this message translates to:
  /// **'Standard notifications'**
  String get subscriptionFeatureStandardNotifications;

  /// No description provided for @subscriptionFeatureAdFree.
  ///
  /// In en, this message translates to:
  /// **'Ad-free experience'**
  String get subscriptionFeatureAdFree;

  /// No description provided for @subscriptionFeatureAddedNotification.
  ///
  /// In en, this message translates to:
  /// **'Added notification'**
  String get subscriptionFeatureAddedNotification;

  /// No description provided for @subscriptionFeatureAddedMessaging.
  ///
  /// In en, this message translates to:
  /// **'Added messaging'**
  String get subscriptionFeatureAddedMessaging;

  /// No description provided for @packageDetailPage.
  ///
  /// In en, this message translates to:
  /// **'Package Details'**
  String get packageDetailPage;

  /// No description provided for @subscriptionNoAdsYearlyPrice.
  ///
  /// In en, this message translates to:
  /// **'249.99₺ / year'**
  String get subscriptionNoAdsYearlyPrice;

  /// No description provided for @subscriptionNoAdsMonthlyPrice.
  ///
  /// In en, this message translates to:
  /// **'24.99₺ / month'**
  String get subscriptionNoAdsMonthlyPrice;

  /// No description provided for @subscriptionPremiumYearlyPrice.
  ///
  /// In en, this message translates to:
  /// **'799.99₺ / year'**
  String get subscriptionPremiumYearlyPrice;

  /// No description provided for @subscriptionPremiumMonthlyPrice.
  ///
  /// In en, this message translates to:
  /// **'74.99₺ / month'**
  String get subscriptionPremiumMonthlyPrice;

  /// No description provided for @subscriptionPurchaseComingSoon.
  ///
  /// In en, this message translates to:
  /// **'In-app subscription purchase will be available soon through the App Store and Google Play.'**
  String get subscriptionPurchaseComingSoon;

  /// No description provided for @subscriptionPurchaseSuccess.
  ///
  /// In en, this message translates to:
  /// **'Subscription activated successfully.'**
  String get subscriptionPurchaseSuccess;

  /// No description provided for @subscriptionPurchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Purchase failed. Please try again.'**
  String get subscriptionPurchaseFailed;

  /// No description provided for @subscriptionProductsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Subscription products are not available right now.'**
  String get subscriptionProductsUnavailable;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get restorePurchases;

  /// No description provided for @subscriptionRestoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Purchases restored successfully.'**
  String get subscriptionRestoreSuccess;

  /// No description provided for @subscriptionRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'No active subscription found to restore.'**
  String get subscriptionRestoreFailed;

  /// No description provided for @couldNotOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Could not open link'**
  String get couldNotOpenLink;

  /// No description provided for @reviewsReceivedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Reviews Received'**
  String reviewsReceivedCount(int count);

  /// No description provided for @ratingsGivenCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Ratings Given'**
  String ratingsGivenCount(int count);

  /// No description provided for @positiveReviewsPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% positive reviews'**
  String positiveReviewsPercent(int percent);

  /// No description provided for @noWrittenReview.
  ///
  /// In en, this message translates to:
  /// **'No written review'**
  String get noWrittenReview;

  /// No description provided for @nameRatedYou.
  ///
  /// In en, this message translates to:
  /// **'{name} rated you'**
  String nameRatedYou(String name);

  /// No description provided for @youRatedName.
  ///
  /// In en, this message translates to:
  /// **'You rated {name}'**
  String youRatedName(String name);

  /// No description provided for @communityWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Our carpool community is built on trust, respect, and safety. These guidelines help create a positive experience for all parents and children.'**
  String get communityWelcomeBody;

  /// No description provided for @consequencesDescription.
  ///
  /// In en, this message translates to:
  /// **'Violations of these guidelines may result in warnings, temporary suspension, or permanent account termination depending on severity. We take all reports seriously and investigate thoroughly.'**
  String get consequencesDescription;

  /// No description provided for @hadikidSupportRequest.
  ///
  /// In en, this message translates to:
  /// **'HadiKid Support Request'**
  String get hadikidSupportRequest;

  /// No description provided for @failedToAddChild.
  ///
  /// In en, this message translates to:
  /// **'Failed to add child.'**
  String get failedToAddChild;

  /// No description provided for @failedToUpdate.
  ///
  /// In en, this message translates to:
  /// **'Failed to update.'**
  String get failedToUpdate;

  /// No description provided for @addChildPlus.
  ///
  /// In en, this message translates to:
  /// **'+ Add Child'**
  String get addChildPlus;

  /// No description provided for @userLabel.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get userLabel;

  /// No description provided for @relationshipMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get relationshipMother;

  /// No description provided for @relationshipFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get relationshipFather;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
