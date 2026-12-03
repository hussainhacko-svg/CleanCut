import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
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
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// App name shown in the home app bar and task switcher.
  ///
  /// In en, this message translates to:
  /// **'CleanCut'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @commonRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get commonRedo;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get commonReset;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAboutSection;

  /// No description provided for @settingsLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get settingsLicenses;

  /// No description provided for @homeNewProject.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get homeNewProject;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap + to pick videos and photos.'**
  String get homeEmptyBody;

  /// No description provided for @homeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your projects.'**
  String get homeLoadFailed;

  /// No description provided for @homeProjectOptions.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String homeProjectOptions(String name);

  /// Last-edited date on a project card, e.g. 26, Aug, 2023.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String projectCardDate(DateTime date);

  /// No description provided for @projectDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Project {date}'**
  String projectDefaultName(DateTime date);

  /// No description provided for @projectCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} copy'**
  String projectCopyName(String name);

  /// No description provided for @projectRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get projectRename;

  /// No description provided for @projectDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get projectDuplicate;

  /// No description provided for @projectDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get projectDelete;

  /// No description provided for @projectRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename project'**
  String get projectRenameTitle;

  /// No description provided for @projectNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get projectNameLabel;

  /// No description provided for @projectNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get projectNameEmpty;

  /// No description provided for @projectDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\"'**
  String projectDeleted(String name);

  /// No description provided for @projectActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get projectActionFailed;

  /// No description provided for @aspectSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Canvas size'**
  String get aspectSheetTitle;

  /// No description provided for @aspectOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get aspectOriginal;

  /// No description provided for @aspectRatioLabel.
  ///
  /// In en, this message translates to:
  /// **'{width}:{height}'**
  String aspectRatioLabel(int width, int height);

  /// No description provided for @mediaPickerFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open your media.'**
  String get mediaPickerFailed;

  /// No description provided for @editorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This project no longer exists.'**
  String get editorNotFound;

  /// No description provided for @editorSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your changes.'**
  String get editorSaveFailed;

  /// No description provided for @editorHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get editorHome;

  /// No description provided for @editorExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get editorExport;

  /// No description provided for @editorExportSoon.
  ///
  /// In en, this message translates to:
  /// **'Export is coming in a later update.'**
  String get editorExportSoon;

  /// No description provided for @editorPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get editorPlay;

  /// No description provided for @editorPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get editorPause;

  /// No description provided for @editorFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get editorFullscreen;

  /// No description provided for @editorExitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get editorExitFullscreen;

  /// Playback readout under the preview, e.g. 00:06 / 00:12.
  ///
  /// In en, this message translates to:
  /// **'{position} / {duration}'**
  String editorTimecode(String position, String duration);

  /// No description provided for @editorPlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play this project\'s media.'**
  String get editorPlaybackFailed;

  /// No description provided for @editorSeek.
  ///
  /// In en, this message translates to:
  /// **'Playback position'**
  String get editorSeek;

  /// No description provided for @editorToolSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming in a later update.'**
  String get editorToolSoon;

  /// No description provided for @toolAdd.
  ///
  /// In en, this message translates to:
  /// **'Add media'**
  String get toolAdd;

  /// No description provided for @toolMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get toolMusic;

  /// No description provided for @toolVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get toolVoice;

  /// No description provided for @toolText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get toolText;

  /// No description provided for @toolEffect.
  ///
  /// In en, this message translates to:
  /// **'Effect'**
  String get toolEffect;

  /// No description provided for @toolOverlay.
  ///
  /// In en, this message translates to:
  /// **'Overlay'**
  String get toolOverlay;

  /// No description provided for @toolRatio.
  ///
  /// In en, this message translates to:
  /// **'Ratio'**
  String get toolRatio;

  /// No description provided for @toolSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get toolSplit;

  /// No description provided for @toolDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get toolDuplicate;

  /// No description provided for @toolFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get toolFilters;

  /// No description provided for @toolCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get toolCrop;

  /// No description provided for @toolAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get toolAdjust;

  /// No description provided for @toolSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get toolSpeed;

  /// No description provided for @toolAnimation.
  ///
  /// In en, this message translates to:
  /// **'Animation'**
  String get toolAnimation;

  /// No description provided for @toolVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get toolVolume;

  /// No description provided for @toolDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get toolDelete;

  /// No description provided for @laneOverlay.
  ///
  /// In en, this message translates to:
  /// **'Overlay'**
  String get laneOverlay;

  /// No description provided for @laneAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get laneAudio;

  /// No description provided for @timelineMuteOriginal.
  ///
  /// In en, this message translates to:
  /// **'Mute original audio'**
  String get timelineMuteOriginal;

  /// No description provided for @panelTitle.
  ///
  /// In en, this message translates to:
  /// **'Properties'**
  String get panelTitle;

  /// No description provided for @panelNothingSelected.
  ///
  /// In en, this message translates to:
  /// **'Select a clip on the timeline to edit it.'**
  String get panelNothingSelected;

  /// No description provided for @panelClip.
  ///
  /// In en, this message translates to:
  /// **'Clip'**
  String get panelClip;

  /// No description provided for @editorSplitOutside.
  ///
  /// In en, this message translates to:
  /// **'Move the playhead over the selected clip to split it.'**
  String get editorSplitOutside;

  /// No description provided for @editorSplitTransition.
  ///
  /// In en, this message translates to:
  /// **'Splitting here would shorten a transition. Move the playhead further from it.'**
  String get editorSplitTransition;

  /// A playback speed, e.g. 0.5× or 2×.
  ///
  /// In en, this message translates to:
  /// **'{value}×'**
  String speedValue(double value);

  /// No description provided for @speedKeepPitch.
  ///
  /// In en, this message translates to:
  /// **'Keep pitch'**
  String get speedKeepPitch;

  /// No description provided for @speedTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speedTypeTitle;

  /// No description provided for @speedTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Speed (0.1–10)'**
  String get speedTypeLabel;

  /// No description provided for @speedTypeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a speed from 0.1 to 10'**
  String get speedTypeInvalid;

  /// No description provided for @speedTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to type an exact speed'**
  String get speedTypeHint;

  /// No description provided for @speedTabNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get speedTabNormal;

  /// No description provided for @speedTabCurve.
  ///
  /// In en, this message translates to:
  /// **'Curve'**
  String get speedTabCurve;

  /// No description provided for @curveNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get curveNone;

  /// No description provided for @curveCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get curveCustom;

  /// No description provided for @curveMontage.
  ///
  /// In en, this message translates to:
  /// **'Montage'**
  String get curveMontage;

  /// No description provided for @curveHero.
  ///
  /// In en, this message translates to:
  /// **'Hero'**
  String get curveHero;

  /// No description provided for @curveBullet.
  ///
  /// In en, this message translates to:
  /// **'Bullet'**
  String get curveBullet;

  /// No description provided for @curveFlashIn.
  ///
  /// In en, this message translates to:
  /// **'Flash in'**
  String get curveFlashIn;

  /// No description provided for @curveFlashOut.
  ///
  /// In en, this message translates to:
  /// **'Flash out'**
  String get curveFlashOut;

  /// No description provided for @curveEditHint.
  ///
  /// In en, this message translates to:
  /// **'Tap again to edit the curve'**
  String get curveEditHint;

  /// No description provided for @curveGraph.
  ///
  /// In en, this message translates to:
  /// **'Speed curve. Drag a point to change the speed there.'**
  String get curveGraph;

  /// No description provided for @curveAddPoint.
  ///
  /// In en, this message translates to:
  /// **'Add point'**
  String get curveAddPoint;

  /// No description provided for @curveDeletePoint.
  ///
  /// In en, this message translates to:
  /// **'Delete point'**
  String get curveDeletePoint;

  /// No description provided for @curveBackToPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get curveBackToPresets;

  /// Crop preset without a locked aspect ratio.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get cropFree;

  /// A crop aspect preset, e.g. 16:9.
  ///
  /// In en, this message translates to:
  /// **'{width}:{height}'**
  String cropAspect(int width, int height);

  /// No description provided for @cropMirror.
  ///
  /// In en, this message translates to:
  /// **'Mirror'**
  String get cropMirror;

  /// No description provided for @cropFlip.
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get cropFlip;

  /// No description provided for @cropRotate90.
  ///
  /// In en, this message translates to:
  /// **'Rotate 90°'**
  String get cropRotate90;

  /// No description provided for @cropRotation.
  ///
  /// In en, this message translates to:
  /// **'Rotation'**
  String get cropRotation;

  /// An angle in degrees, e.g. 45° or -12°.
  ///
  /// In en, this message translates to:
  /// **'{value}°'**
  String rotationValue(int value);

  /// No description provided for @rotationTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Degrees (−180 to 180)'**
  String get rotationTypeLabel;

  /// No description provided for @rotationTypeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an angle from −180 to 180'**
  String get rotationTypeInvalid;

  /// No description provided for @rotationTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to type an exact angle'**
  String get rotationTypeHint;

  /// No description provided for @cropOverlayLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop frame handles'**
  String get cropOverlayLabel;

  /// No description provided for @transformGizmoLabel.
  ///
  /// In en, this message translates to:
  /// **'Transform preview'**
  String get transformGizmoLabel;

  /// No description provided for @toolTransform.
  ///
  /// In en, this message translates to:
  /// **'Transform'**
  String get toolTransform;

  /// No description provided for @transformTabFill.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get transformTabFill;

  /// No description provided for @transformTabPosition.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get transformTabPosition;

  /// No description provided for @transformTabOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get transformTabOpacity;

  /// No description provided for @transformTabBorder.
  ///
  /// In en, this message translates to:
  /// **'Border'**
  String get transformTabBorder;

  /// No description provided for @fitModeFit.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get fitModeFit;

  /// No description provided for @fitModeFill.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get fitModeFill;

  /// No description provided for @fitModeStretch.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get fitModeStretch;

  /// No description provided for @transformX.
  ///
  /// In en, this message translates to:
  /// **'X'**
  String get transformX;

  /// No description provided for @transformY.
  ///
  /// In en, this message translates to:
  /// **'Y'**
  String get transformY;

  /// No description provided for @transformScale.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get transformScale;

  /// No description provided for @transformOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get transformOpacity;

  /// No description provided for @transformBorderWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get transformBorderWidth;

  /// No description provided for @transformBorderCorners.
  ///
  /// In en, this message translates to:
  /// **'Corners'**
  String get transformBorderCorners;

  /// A whole-number percentage, e.g. 100% or -50%.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String percentValue(int value);

  /// Allowed numeric range label in a type-to-edit dialog.
  ///
  /// In en, this message translates to:
  /// **'{min} to {max}'**
  String valueRangeLabel(String min, String max);

  /// Validation error in a type-to-edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Enter a value from {min} to {max}'**
  String valueRangeInvalid(String min, String max);

  /// No description provided for @tapToTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to type an exact value'**
  String get tapToTypeHint;

  /// Accessible label for a color swatch.
  ///
  /// In en, this message translates to:
  /// **'Color {index}'**
  String colorSwatchLabel(int index);

  /// No description provided for @ratioTabRatio.
  ///
  /// In en, this message translates to:
  /// **'Ratio'**
  String get ratioTabRatio;

  /// No description provided for @ratioTabBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get ratioTabBackground;

  /// No description provided for @backgroundColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get backgroundColor;

  /// No description provided for @backgroundGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get backgroundGradient;

  /// No description provided for @backgroundBlur.
  ///
  /// In en, this message translates to:
  /// **'Blur'**
  String get backgroundBlur;

  /// No description provided for @backgroundImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get backgroundImage;

  /// No description provided for @backgroundAngle.
  ///
  /// In en, this message translates to:
  /// **'Angle'**
  String get backgroundAngle;

  /// No description provided for @backgroundBlurAmount.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get backgroundBlurAmount;

  /// No description provided for @backgroundPickImage.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get backgroundPickImage;

  /// No description provided for @backgroundChangeImage.
  ///
  /// In en, this message translates to:
  /// **'Change image'**
  String get backgroundChangeImage;

  /// Accessible label for a gradient swatch.
  ///
  /// In en, this message translates to:
  /// **'Gradient {index}'**
  String gradientSwatchLabel(int index);

  /// Tooltip for adding a keyframe on a property slider.
  ///
  /// In en, this message translates to:
  /// **'Add {property} keyframe'**
  String keyframeAdd(String property);

  /// Tooltip for removing a keyframe on a property slider.
  ///
  /// In en, this message translates to:
  /// **'Remove {property} keyframe'**
  String keyframeRemove(String property);

  /// No description provided for @filterCategoryFilm.
  ///
  /// In en, this message translates to:
  /// **'Film'**
  String get filterCategoryFilm;

  /// No description provided for @filterCategoryVibrant.
  ///
  /// In en, this message translates to:
  /// **'Vibrant'**
  String get filterCategoryVibrant;

  /// No description provided for @filterCategoryBw.
  ///
  /// In en, this message translates to:
  /// **'B&W'**
  String get filterCategoryBw;

  /// No description provided for @filterNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get filterNone;

  /// No description provided for @filterGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get filterGold;

  /// No description provided for @filterVelvia.
  ///
  /// In en, this message translates to:
  /// **'Velvia'**
  String get filterVelvia;

  /// No description provided for @filterVintage.
  ///
  /// In en, this message translates to:
  /// **'Vintage'**
  String get filterVintage;

  /// No description provided for @filterCinema.
  ///
  /// In en, this message translates to:
  /// **'Cinema'**
  String get filterCinema;

  /// No description provided for @filterVivid.
  ///
  /// In en, this message translates to:
  /// **'Vivid'**
  String get filterVivid;

  /// No description provided for @filterSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get filterSunset;

  /// No description provided for @filterNordic.
  ///
  /// In en, this message translates to:
  /// **'Nordic'**
  String get filterNordic;

  /// No description provided for @filterPastel.
  ///
  /// In en, this message translates to:
  /// **'Pastel'**
  String get filterPastel;

  /// No description provided for @filterNoir.
  ///
  /// In en, this message translates to:
  /// **'Noir'**
  String get filterNoir;

  /// No description provided for @filterSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get filterSilver;

  /// No description provided for @filterSepia.
  ///
  /// In en, this message translates to:
  /// **'Sepia'**
  String get filterSepia;

  /// No description provided for @filterMatte.
  ///
  /// In en, this message translates to:
  /// **'Matte'**
  String get filterMatte;

  /// No description provided for @filterIntensity.
  ///
  /// In en, this message translates to:
  /// **'Intensity'**
  String get filterIntensity;

  /// No description provided for @adjustExposure.
  ///
  /// In en, this message translates to:
  /// **'Exposure'**
  String get adjustExposure;

  /// No description provided for @adjustBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get adjustBrightness;

  /// No description provided for @adjustContrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get adjustContrast;

  /// No description provided for @adjustSaturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get adjustSaturation;

  /// No description provided for @adjustWarmth.
  ///
  /// In en, this message translates to:
  /// **'Warmth'**
  String get adjustWarmth;

  /// No description provided for @adjustTint.
  ///
  /// In en, this message translates to:
  /// **'Tint'**
  String get adjustTint;

  /// No description provided for @adjustHighlights.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get adjustHighlights;

  /// No description provided for @adjustShadows.
  ///
  /// In en, this message translates to:
  /// **'Shadows'**
  String get adjustShadows;

  /// No description provided for @adjustSharpen.
  ///
  /// In en, this message translates to:
  /// **'Sharpen'**
  String get adjustSharpen;

  /// No description provided for @adjustVignette.
  ///
  /// In en, this message translates to:
  /// **'Vignette'**
  String get adjustVignette;

  /// Tooltip for resetting a single adjustment slider to zero.
  ///
  /// In en, this message translates to:
  /// **'Reset {field}'**
  String adjustResetField(String field);

  /// No description provided for @toolBlur.
  ///
  /// In en, this message translates to:
  /// **'Blur'**
  String get toolBlur;

  /// No description provided for @toolMask.
  ///
  /// In en, this message translates to:
  /// **'Mask'**
  String get toolMask;

  /// No description provided for @blurStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get blurStrength;

  /// No description provided for @maskNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get maskNone;

  /// No description provided for @maskLinear.
  ///
  /// In en, this message translates to:
  /// **'Linear'**
  String get maskLinear;

  /// No description provided for @maskMirror.
  ///
  /// In en, this message translates to:
  /// **'Mirror'**
  String get maskMirror;

  /// No description provided for @maskCircle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get maskCircle;

  /// No description provided for @maskRect.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get maskRect;

  /// No description provided for @maskHeart.
  ///
  /// In en, this message translates to:
  /// **'Heart'**
  String get maskHeart;

  /// No description provided for @maskStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get maskStar;

  /// No description provided for @maskFeather.
  ///
  /// In en, this message translates to:
  /// **'Feather'**
  String get maskFeather;

  /// No description provided for @maskRotation.
  ///
  /// In en, this message translates to:
  /// **'Rotation'**
  String get maskRotation;

  /// No description provided for @maskSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get maskSize;

  /// No description provided for @maskInvert.
  ///
  /// In en, this message translates to:
  /// **'Invert'**
  String get maskInvert;

  /// No description provided for @maskPosition.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get maskPosition;

  /// No description provided for @maskOverlayLabel.
  ///
  /// In en, this message translates to:
  /// **'Mask handles'**
  String get maskOverlayLabel;

  /// No description provided for @transitionTitle.
  ///
  /// In en, this message translates to:
  /// **'Transition'**
  String get transitionTitle;

  /// No description provided for @transitionNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get transitionNone;

  /// No description provided for @transitionCategoryBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get transitionCategoryBasic;

  /// No description provided for @transitionCategorySlide.
  ///
  /// In en, this message translates to:
  /// **'Slide'**
  String get transitionCategorySlide;

  /// No description provided for @transitionCategoryWipe.
  ///
  /// In en, this message translates to:
  /// **'Wipe'**
  String get transitionCategoryWipe;

  /// No description provided for @transitionCategoryZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get transitionCategoryZoom;

  /// No description provided for @transitionDissolve.
  ///
  /// In en, this message translates to:
  /// **'Dissolve'**
  String get transitionDissolve;

  /// No description provided for @transitionFadeBlack.
  ///
  /// In en, this message translates to:
  /// **'Fade black'**
  String get transitionFadeBlack;

  /// No description provided for @transitionFadeWhite.
  ///
  /// In en, this message translates to:
  /// **'Fade white'**
  String get transitionFadeWhite;

  /// No description provided for @transitionCircle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get transitionCircle;

  /// No description provided for @transitionSlideLeft.
  ///
  /// In en, this message translates to:
  /// **'Slide left'**
  String get transitionSlideLeft;

  /// No description provided for @transitionSlideRight.
  ///
  /// In en, this message translates to:
  /// **'Slide right'**
  String get transitionSlideRight;

  /// No description provided for @transitionSlideUp.
  ///
  /// In en, this message translates to:
  /// **'Slide up'**
  String get transitionSlideUp;

  /// No description provided for @transitionSlideDown.
  ///
  /// In en, this message translates to:
  /// **'Slide down'**
  String get transitionSlideDown;

  /// No description provided for @transitionWipeLeft.
  ///
  /// In en, this message translates to:
  /// **'Wipe left'**
  String get transitionWipeLeft;

  /// No description provided for @transitionWipeRight.
  ///
  /// In en, this message translates to:
  /// **'Wipe right'**
  String get transitionWipeRight;

  /// No description provided for @transitionWipeUp.
  ///
  /// In en, this message translates to:
  /// **'Wipe up'**
  String get transitionWipeUp;

  /// No description provided for @transitionWipeDown.
  ///
  /// In en, this message translates to:
  /// **'Wipe down'**
  String get transitionWipeDown;

  /// No description provided for @transitionZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get transitionZoomIn;

  /// No description provided for @transitionZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get transitionZoomOut;

  /// No description provided for @transitionDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get transitionDuration;

  /// A transition duration in seconds, e.g. 0.5s.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String transitionDurationValue(String seconds);

  /// No description provided for @transitionApplyAll.
  ///
  /// In en, this message translates to:
  /// **'Apply to all'**
  String get transitionApplyAll;

  /// No description provided for @transitionTooShort.
  ///
  /// In en, this message translates to:
  /// **'Clips are too short for a transition.'**
  String get transitionTooShort;

  /// Accessible label for a transition marker between two clips.
  ///
  /// In en, this message translates to:
  /// **'Transition between clips {first} and {second}'**
  String timelineTransitionBetween(int first, int second);

  /// Animation panel tab: entrance animation at the clip start.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get animationTabIn;

  /// Animation panel tab: exit animation at the clip end.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get animationTabOut;

  /// Animation panel tab: motion over the whole clip (Ken Burns, pans).
  ///
  /// In en, this message translates to:
  /// **'Combo'**
  String get animationTabCombo;

  /// No description provided for @animationNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get animationNone;

  /// No description provided for @animationFade.
  ///
  /// In en, this message translates to:
  /// **'Fade'**
  String get animationFade;

  /// No description provided for @animationZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get animationZoomIn;

  /// No description provided for @animationZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get animationZoomOut;

  /// No description provided for @animationSlideLeft.
  ///
  /// In en, this message translates to:
  /// **'Slide left'**
  String get animationSlideLeft;

  /// No description provided for @animationSlideRight.
  ///
  /// In en, this message translates to:
  /// **'Slide right'**
  String get animationSlideRight;

  /// No description provided for @animationSlideUp.
  ///
  /// In en, this message translates to:
  /// **'Slide up'**
  String get animationSlideUp;

  /// No description provided for @animationSlideDown.
  ///
  /// In en, this message translates to:
  /// **'Slide down'**
  String get animationSlideDown;

  /// No description provided for @animationSpin.
  ///
  /// In en, this message translates to:
  /// **'Spin'**
  String get animationSpin;

  /// No description provided for @animationKenBurnsIn.
  ///
  /// In en, this message translates to:
  /// **'Ken Burns in'**
  String get animationKenBurnsIn;

  /// No description provided for @animationKenBurnsOut.
  ///
  /// In en, this message translates to:
  /// **'Ken Burns out'**
  String get animationKenBurnsOut;

  /// No description provided for @animationPanLeft.
  ///
  /// In en, this message translates to:
  /// **'Pan left'**
  String get animationPanLeft;

  /// No description provided for @animationPanRight.
  ///
  /// In en, this message translates to:
  /// **'Pan right'**
  String get animationPanRight;

  /// No description provided for @animationPanUp.
  ///
  /// In en, this message translates to:
  /// **'Pan up'**
  String get animationPanUp;

  /// No description provided for @animationPanDown.
  ///
  /// In en, this message translates to:
  /// **'Pan down'**
  String get animationPanDown;

  /// Combo animation: the picture slowly rotates a few degrees.
  ///
  /// In en, this message translates to:
  /// **'Drift'**
  String get animationRotateDrift;

  /// Text Animation panel tab: whole-clip looping motions.
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get animationTabLoop;

  /// No description provided for @animationBounce.
  ///
  /// In en, this message translates to:
  /// **'Bounce'**
  String get animationBounce;

  /// No description provided for @animationPop.
  ///
  /// In en, this message translates to:
  /// **'Pop'**
  String get animationPop;

  /// Text animation that reveals one character at a time.
  ///
  /// In en, this message translates to:
  /// **'Typewriter'**
  String get animationTypewriter;

  /// No description provided for @animationLetterFade.
  ///
  /// In en, this message translates to:
  /// **'Letter fade'**
  String get animationLetterFade;

  /// No description provided for @animationWordByWord.
  ///
  /// In en, this message translates to:
  /// **'Word by word'**
  String get animationWordByWord;

  /// No description provided for @animationWipe.
  ///
  /// In en, this message translates to:
  /// **'Wipe'**
  String get animationWipe;

  /// No description provided for @animationPulse.
  ///
  /// In en, this message translates to:
  /// **'Pulse'**
  String get animationPulse;

  /// No description provided for @animationSwing.
  ///
  /// In en, this message translates to:
  /// **'Swing'**
  String get animationSwing;

  /// No description provided for @animationFloat.
  ///
  /// In en, this message translates to:
  /// **'Float'**
  String get animationFloat;

  /// No description provided for @animationShake.
  ///
  /// In en, this message translates to:
  /// **'Shake'**
  String get animationShake;

  /// No description provided for @animationFlicker.
  ///
  /// In en, this message translates to:
  /// **'Flicker'**
  String get animationFlicker;

  /// No description provided for @animationHeartbeat.
  ///
  /// In en, this message translates to:
  /// **'Heartbeat'**
  String get animationHeartbeat;

  /// Slider label: how long one loop of a text loop animation lasts.
  ///
  /// In en, this message translates to:
  /// **'Cycle'**
  String get animationLoopCycle;

  /// No description provided for @animationDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get animationDuration;

  /// An In or Out animation length in seconds, e.g. 0.5s.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String animationDurationValue(String seconds);

  /// Shown under the Combo presets instead of a duration slider.
  ///
  /// In en, this message translates to:
  /// **'Plays over the whole clip.'**
  String get animationComboHint;

  /// No description provided for @toolEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get toolEdit;

  /// No description provided for @toolStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get toolStyle;

  /// No description provided for @laneText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get laneText;

  /// No description provided for @textDefaultContent.
  ///
  /// In en, this message translates to:
  /// **'Add text'**
  String get textDefaultContent;

  /// No description provided for @textEditHint.
  ///
  /// In en, this message translates to:
  /// **'Type text...'**
  String get textEditHint;

  /// No description provided for @textEditDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get textEditDone;

  /// No description provided for @textStyleTitle.
  ///
  /// In en, this message translates to:
  /// **'Text style'**
  String get textStyleTitle;

  /// No description provided for @textTabFont.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get textTabFont;

  /// No description provided for @textTabColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get textTabColor;

  /// No description provided for @textTabSpacing.
  ///
  /// In en, this message translates to:
  /// **'Spacing'**
  String get textTabSpacing;

  /// No description provided for @textFontFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get textFontFilterAll;

  /// No description provided for @textFontFilterLatin.
  ///
  /// In en, this message translates to:
  /// **'Latin'**
  String get textFontFilterLatin;

  /// No description provided for @textFontFilterArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get textFontFilterArabic;

  /// No description provided for @textColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get textColorLabel;

  /// No description provided for @textOpacityLabel.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get textOpacityLabel;

  /// No description provided for @textSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get textSizeLabel;

  /// No description provided for @textLetterSpacingLabel.
  ///
  /// In en, this message translates to:
  /// **'Letter'**
  String get textLetterSpacingLabel;

  /// No description provided for @textLineHeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get textLineHeightLabel;

  /// No description provided for @textAlignmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Align'**
  String get textAlignmentLabel;

  /// No description provided for @textAlignLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get textAlignLeft;

  /// No description provided for @textAlignCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get textAlignCenter;

  /// No description provided for @textAlignRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get textAlignRight;

  /// No description provided for @textBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get textBold;

  /// No description provided for @textItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get textItalic;

  /// No description provided for @textUnderline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get textUnderline;

  /// No description provided for @textSplitOutside.
  ///
  /// In en, this message translates to:
  /// **'Move the playhead inside the text clip to split.'**
  String get textSplitOutside;

  /// No description provided for @textSizeValue.
  ///
  /// In en, this message translates to:
  /// **'{value}'**
  String textSizeValue(String value);

  /// No description provided for @textLetterSpacingValue.
  ///
  /// In en, this message translates to:
  /// **'{value}'**
  String textLetterSpacingValue(String value);

  /// No description provided for @textLineHeightValue.
  ///
  /// In en, this message translates to:
  /// **'{value}×'**
  String textLineHeightValue(String value);

  /// No description provided for @textSizeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a size from 2 to 35.'**
  String get textSizeInvalid;

  /// No description provided for @textLetterSpacingInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a value from -10 to 50.'**
  String get textLetterSpacingInvalid;

  /// No description provided for @textLineHeightInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a value from 0.8 to 2.5.'**
  String get textLineHeightInvalid;

  /// No description provided for @textTabPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get textTabPresets;

  /// No description provided for @textTabStroke.
  ///
  /// In en, this message translates to:
  /// **'Stroke'**
  String get textTabStroke;

  /// No description provided for @textTabShadow.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get textTabShadow;

  /// No description provided for @textTabBox.
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get textTabBox;

  /// No description provided for @textFillSolid.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get textFillSolid;

  /// No description provided for @textFillGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get textFillGradient;

  /// No description provided for @textGradientStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get textGradientStart;

  /// No description provided for @textGradientEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get textGradientEnd;

  /// No description provided for @textAngleLabel.
  ///
  /// In en, this message translates to:
  /// **'Angle'**
  String get textAngleLabel;

  /// No description provided for @textStrokeWidthLabel.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get textStrokeWidthLabel;

  /// No description provided for @textShadowDistanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get textShadowDistanceLabel;

  /// No description provided for @textShadowBlurLabel.
  ///
  /// In en, this message translates to:
  /// **'Blur'**
  String get textShadowBlurLabel;

  /// No description provided for @textBoxPaddingLabel.
  ///
  /// In en, this message translates to:
  /// **'Padding'**
  String get textBoxPaddingLabel;

  /// No description provided for @textBoxRadiusLabel.
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get textBoxRadiusLabel;

  /// No description provided for @textAddStroke.
  ///
  /// In en, this message translates to:
  /// **'Add stroke'**
  String get textAddStroke;

  /// No description provided for @textAddShadow.
  ///
  /// In en, this message translates to:
  /// **'Add shadow'**
  String get textAddShadow;

  /// No description provided for @textAddBox.
  ///
  /// In en, this message translates to:
  /// **'Add background box'**
  String get textAddBox;

  /// No description provided for @textRemoveLayer.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get textRemoveLayer;

  /// Accessibility label of one stacked text outline.
  ///
  /// In en, this message translates to:
  /// **'Stroke {index}'**
  String textStrokeLayer(int index);

  /// Accessibility label of one stacked text shadow.
  ///
  /// In en, this message translates to:
  /// **'Shadow {index}'**
  String textShadowLayer(int index);

  /// No description provided for @textPresetSave.
  ///
  /// In en, this message translates to:
  /// **'Save style'**
  String get textPresetSave;

  /// No description provided for @textPresetSaved.
  ///
  /// In en, this message translates to:
  /// **'Style saved to presets'**
  String get textPresetSaved;

  /// No description provided for @textPresetDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete saved style'**
  String get textPresetDelete;

  /// Accessibility label of a built-in text style preset tile.
  ///
  /// In en, this message translates to:
  /// **'Style preset {index}'**
  String textPresetLabel(int index);

  /// Accessibility label of a user-saved text style preset tile.
  ///
  /// In en, this message translates to:
  /// **'Saved style {index}'**
  String textSavedPresetLabel(int index);

  /// No description provided for @timelineUnmuteOriginal.
  ///
  /// In en, this message translates to:
  /// **'Unmute original audio'**
  String get timelineUnmuteOriginal;

  /// No description provided for @musicAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add audio'**
  String get musicAddTitle;

  /// No description provided for @musicFromDevice.
  ///
  /// In en, this message translates to:
  /// **'Audio from device'**
  String get musicFromDevice;

  /// No description provided for @musicFromDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import MP3, WAV, M4A and other audio files'**
  String get musicFromDeviceSubtitle;

  /// No description provided for @musicExtractFromVideo.
  ///
  /// In en, this message translates to:
  /// **'Extract from video'**
  String get musicExtractFromVideo;

  /// No description provided for @musicExtractFromVideoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use the soundtrack from a video in your gallery'**
  String get musicExtractFromVideoSubtitle;

  /// No description provided for @audioVideoNoTrack.
  ///
  /// In en, this message translates to:
  /// **'That video has no audio track.'**
  String get audioVideoNoTrack;

  /// No description provided for @audioSplitOutside.
  ///
  /// In en, this message translates to:
  /// **'Move the playhead inside the audio clip to split.'**
  String get audioSplitOutside;

  /// No description provided for @volumeLevel.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volumeLevel;

  /// No description provided for @volumeMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get volumeMute;

  /// No description provided for @volumeUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get volumeUnmute;

  /// No description provided for @volumeExtractAudio.
  ///
  /// In en, this message translates to:
  /// **'Extract audio'**
  String get volumeExtractAudio;

  /// No description provided for @volumeExtracted.
  ///
  /// In en, this message translates to:
  /// **'Audio extracted to audio track.'**
  String get volumeExtracted;

  /// No description provided for @volumeFadeIn.
  ///
  /// In en, this message translates to:
  /// **'Fade in'**
  String get volumeFadeIn;

  /// No description provided for @volumeFadeOut.
  ///
  /// In en, this message translates to:
  /// **'Fade out'**
  String get volumeFadeOut;

  /// No description provided for @volumeNoAudio.
  ///
  /// In en, this message translates to:
  /// **'Images do not have an audio track.'**
  String get volumeNoAudio;

  /// No description provided for @volumeSecondsValue.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String volumeSecondsValue(String seconds);

  /// No description provided for @volumeFadeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a duration from 0 to {max} s.'**
  String volumeFadeInvalid(String max);

  /// No description provided for @voiceoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Voiceover'**
  String get voiceoverTitle;

  /// No description provided for @voiceoverDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Voiceover'**
  String get voiceoverDefaultName;

  /// No description provided for @voiceoverTapToRecord.
  ///
  /// In en, this message translates to:
  /// **'Tap to record at the playhead'**
  String get voiceoverTapToRecord;

  /// No description provided for @voiceoverRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording…'**
  String get voiceoverRecording;

  /// No description provided for @voiceoverRecord.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get voiceoverRecord;

  /// No description provided for @voiceoverStop.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get voiceoverStop;

  /// No description provided for @voiceoverCountdown.
  ///
  /// In en, this message translates to:
  /// **'Starting in {seconds}'**
  String voiceoverCountdown(int seconds);

  /// No description provided for @voiceoverPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required to record a voiceover.'**
  String get voiceoverPermissionDenied;

  /// No description provided for @voiceoverPermissionRetry.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone'**
  String get voiceoverPermissionRetry;

  /// No description provided for @voiceoverTooShort.
  ///
  /// In en, this message translates to:
  /// **'Recording was too short to add.'**
  String get voiceoverTooShort;

  /// No description provided for @voiceoverFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not record audio.'**
  String get voiceoverFailed;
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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
