import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_zh.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('es'),
    Locale('hi'),
    Locale('ja'),
    Locale('ko'),
    Locale('zh'),
  ];

  /// No description provided for @app_title.
  ///
  /// In en, this message translates to:
  /// **'Zae-Labeler: Data Labeling App'**
  String get app_title;

  /// No description provided for @common_ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get common_ok;

  /// No description provided for @common_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get common_cancel;

  /// No description provided for @common_error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get common_error;

  /// No description provided for @common_warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get common_warning;

  /// No description provided for @common_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get common_loading;

  /// No description provided for @common_success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get common_success;

  /// No description provided for @splashPage_start.
  ///
  /// In en, this message translates to:
  /// **'Click to Start'**
  String get splashPage_start;

  /// No description provided for @splashPage_error.
  ///
  /// In en, this message translates to:
  /// **'e-mail is already registered. Please try another authentication method.'**
  String get splashPage_error;

  /// No description provided for @splashPage_google.
  ///
  /// In en, this message translates to:
  /// **'Google Login'**
  String get splashPage_google;

  /// No description provided for @splashPage_github.
  ///
  /// In en, this message translates to:
  /// **'Github Login'**
  String get splashPage_github;

  /// No description provided for @splashPage_guest.
  ///
  /// In en, this message translates to:
  /// **'Guest Login'**
  String get splashPage_guest;

  /// No description provided for @splashPage_guest_guide.
  ///
  /// In en, this message translates to:
  /// **'Guest Mode'**
  String get splashPage_guest_guide;

  /// No description provided for @splashPage_guest_message.
  ///
  /// In en, this message translates to:
  /// **'Guest mode redirects to external links, which are nightly versions. \nIn guest mode, your work is saved in the web browser, and your work may be deleted. \nDo you want to move?'**
  String get splashPage_guest_message;

  /// No description provided for @splashPage_guest_cancel.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get splashPage_guest_cancel;

  /// No description provided for @splashPage_guest_confirm.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get splashPage_guest_confirm;

  /// No description provided for @projectList_title.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectList_title;

  /// No description provided for @projectList_empty.
  ///
  /// In en, this message translates to:
  /// **'No projects available. Please create a project.'**
  String get projectList_empty;

  /// No description provided for @appbar_refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get appbar_refresh;

  /// No description provided for @appbar_language.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get appbar_language;

  /// No description provided for @appbar_project_create.
  ///
  /// In en, this message translates to:
  /// **'Create Project'**
  String get appbar_project_create;

  /// No description provided for @appbar_project_import.
  ///
  /// In en, this message translates to:
  /// **'Import Project'**
  String get appbar_project_import;

  /// No description provided for @projectTile_mode.
  ///
  /// In en, this message translates to:
  /// **'MODE'**
  String get projectTile_mode;

  /// No description provided for @projectTile_label.
  ///
  /// In en, this message translates to:
  /// **'Labeling'**
  String get projectTile_label;

  /// No description provided for @projectTile_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get projectTile_edit;

  /// No description provided for @projectTile_download.
  ///
  /// In en, this message translates to:
  /// **'Download project file'**
  String get projectTile_download;

  /// No description provided for @projectTile_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get projectTile_delete;

  /// No description provided for @projectTile_deleteEnsure.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete the project?'**
  String get projectTile_deleteEnsure;

  /// No description provided for @projectTile_deleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Project deleted successfully'**
  String get projectTile_deleteMessage;

  /// No description provided for @configPage_title_create.
  ///
  /// In en, this message translates to:
  /// **'Create New Project'**
  String get configPage_title_create;

  /// No description provided for @configPage_title_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit Project'**
  String get configPage_title_edit;

  /// No description provided for @configPage_project_name.
  ///
  /// In en, this message translates to:
  /// **'Project Name'**
  String get configPage_project_name;

  /// No description provided for @configPage_labeling_mode.
  ///
  /// In en, this message translates to:
  /// **'Labeling Mode'**
  String get configPage_labeling_mode;

  /// No description provided for @configPage_classes.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get configPage_classes;

  /// No description provided for @configPage_dataList.
  ///
  /// In en, this message translates to:
  /// **'Data List'**
  String get configPage_dataList;

  /// No description provided for @configPage_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get configPage_confirm;

  /// No description provided for @progressBar_complete.
  ///
  /// In en, this message translates to:
  /// **'labeled'**
  String get progressBar_complete;

  /// No description provided for @progressBar_incomplete.
  ///
  /// In en, this message translates to:
  /// **'not labeled'**
  String get progressBar_incomplete;

  /// No description provided for @progressBar_warning.
  ///
  /// In en, this message translates to:
  /// **'warning'**
  String get progressBar_warning;

  /// 라벨링 진행 요약
  ///
  /// In en, this message translates to:
  /// **'Labeled: {complete}  |  Warning: {warning}  |  Not labeled: {incomplete}'**
  String labeling_status_summary(
    Object complete,
    Object warning,
    Object incomplete,
  );

  /// No description provided for @navigation_prev.
  ///
  /// In en, this message translates to:
  /// **'Prev'**
  String get navigation_prev;

  /// No description provided for @navigation_next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get navigation_next;

  /// No description provided for @project_name.
  ///
  /// In en, this message translates to:
  /// **'Project Name'**
  String get project_name;

  /// No description provided for @labeling_mode.
  ///
  /// In en, this message translates to:
  /// **'Labeling Mode'**
  String get labeling_mode;

  /// No description provided for @add_class.
  ///
  /// In en, this message translates to:
  /// **'Add Class'**
  String get add_class;

  /// No description provided for @class_list.
  ///
  /// In en, this message translates to:
  /// **'Class List'**
  String get class_list;

  /// No description provided for @save_project.
  ///
  /// In en, this message translates to:
  /// **'Save Project'**
  String get save_project;

  /// No description provided for @select_directory.
  ///
  /// In en, this message translates to:
  /// **'Select Directory'**
  String get select_directory;

  /// No description provided for @upload_file.
  ///
  /// In en, this message translates to:
  /// **'Upload File'**
  String get upload_file;

  /// No description provided for @message_import_project_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to import project.'**
  String get message_import_project_failed;

  /// No description provided for @message_import_project_success.
  ///
  /// In en, this message translates to:
  /// **'Project imported successfully.'**
  String get message_import_project_success;

  /// No description provided for @common_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get common_retry;

  /// No description provided for @common_add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get common_add;

  /// No description provided for @app_startFailed.
  ///
  /// In en, this message translates to:
  /// **'The app couldn\'t start.'**
  String get app_startFailed;

  /// No description provided for @appbar_theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get appbar_theme;

  /// No description provided for @appbar_refreshProgress.
  ///
  /// In en, this message translates to:
  /// **'Refresh progress'**
  String get appbar_refreshProgress;

  /// No description provided for @theme_system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get theme_system;

  /// No description provided for @theme_light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get theme_light;

  /// No description provided for @theme_dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get theme_dark;

  /// No description provided for @mode_singleClassification.
  ///
  /// In en, this message translates to:
  /// **'Classify each item (pick one)'**
  String get mode_singleClassification;

  /// No description provided for @mode_multiClassification.
  ///
  /// In en, this message translates to:
  /// **'Classify each item (multiple)'**
  String get mode_multiClassification;

  /// No description provided for @mode_crossClassification.
  ///
  /// In en, this message translates to:
  /// **'Compare pairs'**
  String get mode_crossClassification;

  /// No description provided for @mode_singleClassSegmentation.
  ///
  /// In en, this message translates to:
  /// **'Paint areas (yes/no)'**
  String get mode_singleClassSegmentation;

  /// No description provided for @mode_multiClassSegmentation.
  ///
  /// In en, this message translates to:
  /// **'Paint areas (several classes)'**
  String get mode_multiClassSegmentation;

  /// No description provided for @projectList_loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load projects: {error}'**
  String projectList_loadFailed(String error);

  /// No description provided for @projectTile_downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String projectTile_downloadFailed(String error);

  /// No description provided for @configPage_className.
  ///
  /// In en, this message translates to:
  /// **'Class name'**
  String get configPage_className;

  /// No description provided for @configPage_selectFiles.
  ///
  /// In en, this message translates to:
  /// **'Select files'**
  String get configPage_selectFiles;

  /// No description provided for @configPage_selectDirectory.
  ///
  /// In en, this message translates to:
  /// **'Select data folder'**
  String get configPage_selectDirectory;

  /// No description provided for @configPage_saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get configPage_saving;

  /// No description provided for @configPage_saveFailed.
  ///
  /// In en, this message translates to:
  /// **'The project couldn\'t be saved.'**
  String get configPage_saveFailed;

  /// No description provided for @configPage_created.
  ///
  /// In en, this message translates to:
  /// **'Created project \"{name}\".'**
  String configPage_created(String name);

  /// No description provided for @configPage_updated.
  ///
  /// In en, this message translates to:
  /// **'Updated project \"{name}\".'**
  String configPage_updated(String name);

  /// No description provided for @configPage_nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a project name.'**
  String get configPage_nameRequired;

  /// No description provided for @labeling_initFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the labeling screen.'**
  String get labeling_initFailed;

  /// No description provided for @labeling_noData.
  ///
  /// In en, this message translates to:
  /// **'There is no data to label.'**
  String get labeling_noData;

  /// No description provided for @labeling_crossNeedsTwo.
  ///
  /// In en, this message translates to:
  /// **'Cross classification needs at least two data items.'**
  String get labeling_crossNeedsTwo;

  /// No description provided for @labeling_exportZip.
  ///
  /// In en, this message translates to:
  /// **'Download labels (ZIP)'**
  String get labeling_exportZip;

  /// No description provided for @labeling_exportDone.
  ///
  /// In en, this message translates to:
  /// **'Labels exported.'**
  String get labeling_exportDone;

  /// No description provided for @labeling_exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String labeling_exportFailed(String error);

  /// No description provided for @labeling_position.
  ///
  /// In en, this message translates to:
  /// **'Item {position}, {name}'**
  String labeling_position(String position, String name);

  /// No description provided for @segmentation_eraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get segmentation_eraser;

  /// No description provided for @segmentation_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear labels'**
  String get segmentation_clear;

  /// No description provided for @viewer_noImage.
  ///
  /// In en, this message translates to:
  /// **'No image to show.'**
  String get viewer_noImage;

  /// No description provided for @viewer_noJson.
  ///
  /// In en, this message translates to:
  /// **'No JSON loaded.'**
  String get viewer_noJson;

  /// No description provided for @viewer_emptyJson.
  ///
  /// In en, this message translates to:
  /// **'This JSON is empty.'**
  String get viewer_emptyJson;

  /// No description provided for @viewer_unsupported.
  ///
  /// In en, this message translates to:
  /// **'This file type isn\'t supported.'**
  String get viewer_unsupported;

  /// No description provided for @notFound_title.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFound_title;

  /// No description provided for @notFound_message.
  ///
  /// In en, this message translates to:
  /// **'This page doesn\'t exist.\nGoing home in 5 seconds.'**
  String get notFound_message;

  /// No description provided for @notFound_goHome.
  ///
  /// In en, this message translates to:
  /// **'Go home now'**
  String get notFound_goHome;

  /// No description provided for @common_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get common_close;

  /// No description provided for @labeling_classes.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get labeling_classes;

  /// No description provided for @labeling_autoAdvance.
  ///
  /// In en, this message translates to:
  /// **'Go to next after labeling'**
  String get labeling_autoAdvance;

  /// No description provided for @labeling_nextIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Next unlabeled'**
  String get labeling_nextIncomplete;

  /// No description provided for @labeling_allComplete.
  ///
  /// In en, this message translates to:
  /// **'Every item is labeled.'**
  String get labeling_allComplete;

  /// No description provided for @labeling_saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get labeling_saving;

  /// No description provided for @labeling_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get labeling_saved;

  /// No description provided for @labeling_saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get labeling_saveFailed;

  /// No description provided for @labeling_shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get labeling_shortcuts;

  /// No description provided for @labeling_source.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get labeling_source;

  /// No description provided for @labeling_target.
  ///
  /// In en, this message translates to:
  /// **'Compared'**
  String get labeling_target;

  /// No description provided for @shortcut_prevNext.
  ///
  /// In en, this message translates to:
  /// **'Previous / next item'**
  String get shortcut_prevNext;

  /// No description provided for @shortcut_firstLast.
  ///
  /// In en, this message translates to:
  /// **'First / last item'**
  String get shortcut_firstLast;

  /// No description provided for @shortcut_nextIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Next item without a label'**
  String get shortcut_nextIncomplete;

  /// No description provided for @shortcut_selectClass.
  ///
  /// In en, this message translates to:
  /// **'Select class 1–9'**
  String get shortcut_selectClass;

  /// No description provided for @shortcut_help.
  ///
  /// In en, this message translates to:
  /// **'Show shortcuts'**
  String get shortcut_help;

  /// No description provided for @shortcut_zoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom in/out (drag with wheel to pan)'**
  String get shortcut_zoom;

  /// No description provided for @shortcut_eraser.
  ///
  /// In en, this message translates to:
  /// **'Toggle eraser'**
  String get shortcut_eraser;

  /// No description provided for @shortcut_segTools.
  ///
  /// In en, this message translates to:
  /// **'Brush / fill / edge trace'**
  String get shortcut_segTools;

  /// No description provided for @shortcut_edgeClose.
  ///
  /// In en, this message translates to:
  /// **'Edge trace: fill / cancel'**
  String get shortcut_edgeClose;

  /// No description provided for @shortcut_brush.
  ///
  /// In en, this message translates to:
  /// **'Smaller / larger brush'**
  String get shortcut_brush;

  /// No description provided for @shortcut_undoRedo.
  ///
  /// In en, this message translates to:
  /// **'Undo / redo'**
  String get shortcut_undoRedo;

  /// No description provided for @segmentation_brushSize.
  ///
  /// In en, this message translates to:
  /// **'Brush size'**
  String get segmentation_brushSize;

  /// No description provided for @segmentation_resolution.
  ///
  /// In en, this message translates to:
  /// **'Mask detail (cells per side)'**
  String get segmentation_resolution;

  /// No description provided for @segmentation_toolBrush.
  ///
  /// In en, this message translates to:
  /// **'Brush'**
  String get segmentation_toolBrush;

  /// No description provided for @segmentation_toolFill.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get segmentation_toolFill;

  /// No description provided for @segmentation_toolEdge.
  ///
  /// In en, this message translates to:
  /// **'Edge trace'**
  String get segmentation_toolEdge;

  /// No description provided for @segmentation_fillHint.
  ///
  /// In en, this message translates to:
  /// **'Click a point — the fill spreads to connected similar cells.'**
  String get segmentation_fillHint;

  /// No description provided for @segmentation_fillByColor.
  ///
  /// In en, this message translates to:
  /// **'Image color'**
  String get segmentation_fillByColor;

  /// No description provided for @segmentation_fillByMask.
  ///
  /// In en, this message translates to:
  /// **'Painted area'**
  String get segmentation_fillByMask;

  /// No description provided for @segmentation_tolerance.
  ///
  /// In en, this message translates to:
  /// **'Color tolerance'**
  String get segmentation_tolerance;

  /// No description provided for @segmentation_edgeHint.
  ///
  /// In en, this message translates to:
  /// **'Click points along an object edge; the line snaps to the edge. Click the first point or press Enter to fill the inside. Backspace removes the last point, Esc cancels.'**
  String get segmentation_edgeHint;

  /// No description provided for @segmentation_edgeClose.
  ///
  /// In en, this message translates to:
  /// **'Fill outline'**
  String get segmentation_edgeClose;

  /// No description provided for @segmentation_opacity.
  ///
  /// In en, this message translates to:
  /// **'Mask opacity'**
  String get segmentation_opacity;

  /// No description provided for @segmentation_undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get segmentation_undo;

  /// No description provided for @segmentation_redo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get segmentation_redo;

  /// No description provided for @segmentation_clearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear every label on this item?'**
  String get segmentation_clearConfirm;

  /// No description provided for @projectList_new.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectList_new;

  /// No description provided for @projectList_search.
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get projectList_search;

  /// No description provided for @projectList_sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get projectList_sort;

  /// No description provided for @sort_default.
  ///
  /// In en, this message translates to:
  /// **'Default order'**
  String get sort_default;

  /// No description provided for @sort_name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sort_name;

  /// No description provided for @projectList_noMatch.
  ///
  /// In en, this message translates to:
  /// **'No projects match \"{query}\".'**
  String projectList_noMatch(String query);

  /// No description provided for @projectList_emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get projectList_emptyTitle;

  /// No description provided for @projectList_emptyBody.
  ///
  /// In en, this message translates to:
  /// **'A project holds the images or text you want to label and the names you will tag them with. New here? Try the sample first.'**
  String get projectList_emptyBody;

  /// No description provided for @projectTile_dataCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String projectTile_dataCount(int count);

  /// No description provided for @projectTile_classCount.
  ///
  /// In en, this message translates to:
  /// **'{count} classes'**
  String projectTile_classCount(int count);

  /// No description provided for @projectTile_more.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get projectTile_more;

  /// No description provided for @projectTile_files.
  ///
  /// In en, this message translates to:
  /// **'Export & backup'**
  String get projectTile_files;

  /// No description provided for @projectTile_exportHint.
  ///
  /// In en, this message translates to:
  /// **'COCO, YOLO and other training formats'**
  String get projectTile_exportHint;

  /// No description provided for @projectTile_downloadHint.
  ///
  /// In en, this message translates to:
  /// **'Settings and labels in one file, to import on another device'**
  String get projectTile_downloadHint;

  /// No description provided for @projectTile_progress.
  ///
  /// In en, this message translates to:
  /// **'Labeled {complete} / {total}'**
  String projectTile_progress(int complete, int total);

  /// No description provided for @account_signedOut.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get account_signedOut;

  /// No description provided for @account_localOnly.
  ///
  /// In en, this message translates to:
  /// **'Projects are saved on this device only.'**
  String get account_localOnly;

  /// No description provided for @account_syncInfo.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue your projects and labels on any device.\nData files stay on each device.'**
  String get account_syncInfo;

  /// No description provided for @account_signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get account_signIn;

  /// No description provided for @account_signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get account_signOut;

  /// No description provided for @account_signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out? Projects saved to your account stay there.'**
  String get account_signOutConfirm;

  /// No description provided for @account_google.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get account_google;

  /// No description provided for @account_github.
  ///
  /// In en, this message translates to:
  /// **'Continue with GitHub'**
  String get account_github;

  /// No description provided for @account_menu.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account_menu;

  /// No description provided for @settings_title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings_title;

  /// No description provided for @settings_appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settings_appearance;

  /// No description provided for @settings_language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_language;

  /// No description provided for @settings_labeling.
  ///
  /// In en, this message translates to:
  /// **'Labeling'**
  String get settings_labeling;

  /// No description provided for @settings_about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settings_about;

  /// No description provided for @settings_build.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get settings_build;

  /// No description provided for @settings_help.
  ///
  /// In en, this message translates to:
  /// **'Show the welcome guide again'**
  String get settings_help;

  /// No description provided for @common_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get common_back;

  /// No description provided for @configPage_stepBasics.
  ///
  /// In en, this message translates to:
  /// **'Name & mode'**
  String get configPage_stepBasics;

  /// No description provided for @configPage_stepData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get configPage_stepData;

  /// No description provided for @configPage_create.
  ///
  /// In en, this message translates to:
  /// **'Create project'**
  String get configPage_create;

  /// No description provided for @configPage_classHint.
  ///
  /// In en, this message translates to:
  /// **'Classes are the names you will tag items with (e.g. cat, dog). Type one and press Enter, or paste a comma-separated list.'**
  String get configPage_classHint;

  /// No description provided for @configPage_classOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a name to rename it, drag to reorder. The first nine get the 1–9 shortcuts.'**
  String get configPage_classOrderHint;

  /// No description provided for @configPage_noClasses.
  ///
  /// In en, this message translates to:
  /// **'No classes yet.'**
  String get configPage_noClasses;

  /// No description provided for @configPage_noData.
  ///
  /// In en, this message translates to:
  /// **'No data yet. Add the files you want to label.'**
  String get configPage_noData;

  /// No description provided for @configPage_clearData.
  ///
  /// In en, this message translates to:
  /// **'Remove all'**
  String get configPage_clearData;

  /// No description provided for @configPage_clearDataConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove all {count} items from this project?'**
  String configPage_clearDataConfirm(int count);

  /// No description provided for @configPage_modeChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the labeling mode?'**
  String get configPage_modeChangeTitle;

  /// No description provided for @configPage_modeChangeBody.
  ///
  /// In en, this message translates to:
  /// **'{count} saved labels will be deleted. This can\'t be undone.'**
  String configPage_modeChangeBody(int count);

  /// No description provided for @configPage_modeChange.
  ///
  /// In en, this message translates to:
  /// **'Change mode'**
  String get configPage_modeChange;

  /// No description provided for @mode_desc_singleClassification.
  ///
  /// In en, this message translates to:
  /// **'Pick exactly one class for each item.'**
  String get mode_desc_singleClassification;

  /// No description provided for @mode_desc_multiClassification.
  ///
  /// In en, this message translates to:
  /// **'Pick any number of classes for each item.'**
  String get mode_desc_multiClassification;

  /// No description provided for @mode_desc_crossClassification.
  ///
  /// In en, this message translates to:
  /// **'Compare two items at a time and label how they relate.'**
  String get mode_desc_crossClassification;

  /// No description provided for @mode_desc_singleClassSegmentation.
  ///
  /// In en, this message translates to:
  /// **'Paint where one class is present (binary mask).'**
  String get mode_desc_singleClassSegmentation;

  /// No description provided for @mode_desc_multiClassSegmentation.
  ///
  /// In en, this message translates to:
  /// **'Paint areas; each pixel gets one of several classes.'**
  String get mode_desc_multiClassSegmentation;

  /// No description provided for @fileType_image.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get fileType_image;

  /// No description provided for @fileType_series.
  ///
  /// In en, this message translates to:
  /// **'Time series'**
  String get fileType_series;

  /// No description provided for @fileType_object.
  ///
  /// In en, this message translates to:
  /// **'JSON'**
  String get fileType_object;

  /// No description provided for @fileType_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get fileType_other;

  /// No description provided for @splash_tagline.
  ///
  /// In en, this message translates to:
  /// **'Data labeling, right in your browser'**
  String get splash_tagline;

  /// No description provided for @splash_continueGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue without signing in'**
  String get splash_continueGuest;

  /// No description provided for @splash_guestInfo.
  ///
  /// In en, this message translates to:
  /// **'Without signing in, projects and labels are saved only in this browser.'**
  String get splash_guestInfo;

  /// No description provided for @splash_conflict.
  ///
  /// In en, this message translates to:
  /// **'{email} is already registered with another sign-in method. Sign in with that method first.'**
  String splash_conflict(String email);

  /// No description provided for @common_gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get common_gotIt;

  /// No description provided for @export_title.
  ///
  /// In en, this message translates to:
  /// **'Export labels'**
  String get export_title;

  /// No description provided for @export_formats.
  ///
  /// In en, this message translates to:
  /// **'Formats'**
  String get export_formats;

  /// No description provided for @export_formatsHint.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more. Several formats are bundled into one ZIP.'**
  String get export_formatsHint;

  /// No description provided for @export_options.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get export_options;

  /// No description provided for @export_includeData.
  ///
  /// In en, this message translates to:
  /// **'Include original data files'**
  String get export_includeData;

  /// No description provided for @export_includeDataHint.
  ///
  /// In en, this message translates to:
  /// **'Adds them to a data/ folder in the ZIP.'**
  String get export_includeDataHint;

  /// No description provided for @export_labeledOnly.
  ///
  /// In en, this message translates to:
  /// **'Only labeled items'**
  String get export_labeledOnly;

  /// No description provided for @export_resultZip.
  ///
  /// In en, this message translates to:
  /// **'You\'ll get one ZIP file.'**
  String get export_resultZip;

  /// No description provided for @export_resultSingle.
  ///
  /// In en, this message translates to:
  /// **'You\'ll get a single file.'**
  String get export_resultSingle;

  /// No description provided for @export_browserNote.
  ///
  /// In en, this message translates to:
  /// **'Files are made in your browser and are not uploaded anywhere.'**
  String get export_browserNote;

  /// No description provided for @export_run.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export_run;

  /// No description provided for @export_running.
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get export_running;

  /// No description provided for @export_done.
  ///
  /// In en, this message translates to:
  /// **'Exported {name}.'**
  String export_done(String name);

  /// No description provided for @export_noFormat.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one format.'**
  String get export_noFormat;

  /// No description provided for @fmt_appJson.
  ///
  /// In en, this message translates to:
  /// **'ZAE Labeler JSON'**
  String get fmt_appJson;

  /// No description provided for @fmt_appJson_desc.
  ///
  /// In en, this message translates to:
  /// **'App format with everything; can be imported again.'**
  String get fmt_appJson_desc;

  /// No description provided for @fmt_csv.
  ///
  /// In en, this message translates to:
  /// **'CSV'**
  String get fmt_csv;

  /// No description provided for @fmt_csv_desc.
  ///
  /// In en, this message translates to:
  /// **'One row per item (per box, polygon, or object for shape modes). Opens in Excel.'**
  String get fmt_csv_desc;

  /// No description provided for @fmt_jsonl.
  ///
  /// In en, this message translates to:
  /// **'JSON Lines'**
  String get fmt_jsonl;

  /// No description provided for @fmt_jsonl_desc.
  ///
  /// In en, this message translates to:
  /// **'One item per line, handy for scripts.'**
  String get fmt_jsonl_desc;

  /// No description provided for @fmt_oneHotCsv.
  ///
  /// In en, this message translates to:
  /// **'One-hot CSV'**
  String get fmt_oneHotCsv;

  /// No description provided for @fmt_oneHotCsv_desc.
  ///
  /// In en, this message translates to:
  /// **'A 0/1 column per class, ready for training.'**
  String get fmt_oneHotCsv_desc;

  /// No description provided for @fmt_classFolders.
  ///
  /// In en, this message translates to:
  /// **'Folder per class'**
  String get fmt_classFolders;

  /// No description provided for @fmt_classFolders_desc.
  ///
  /// In en, this message translates to:
  /// **'Original files sorted into class folders, for image classification training.'**
  String get fmt_classFolders_desc;

  /// No description provided for @fmt_pairCsv.
  ///
  /// In en, this message translates to:
  /// **'Pairs CSV'**
  String get fmt_pairCsv;

  /// No description provided for @fmt_pairCsv_desc.
  ///
  /// In en, this message translates to:
  /// **'Reference, compared file and relation per row.'**
  String get fmt_pairCsv_desc;

  /// No description provided for @fmt_maskPng.
  ///
  /// In en, this message translates to:
  /// **'Mask PNG'**
  String get fmt_maskPng;

  /// No description provided for @fmt_maskPng_desc.
  ///
  /// In en, this message translates to:
  /// **'Masks at the original image size; pixel value = class number (see classes.csv).'**
  String get fmt_maskPng_desc;

  /// No description provided for @fmt_coco.
  ///
  /// In en, this message translates to:
  /// **'COCO JSON'**
  String get fmt_coco;

  /// No description provided for @fmt_coco_desc.
  ///
  /// In en, this message translates to:
  /// **'COCO annotations: RLE masks for segmentation, boxes, polygons, or keypoints.'**
  String get fmt_coco_desc;

  /// No description provided for @sync_title.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync'**
  String get sync_title;

  /// No description provided for @sync_desc.
  ///
  /// In en, this message translates to:
  /// **'Your work is always saved in this browser first. With sync on, changes are uploaded when you press Sync now, leave the labeling screen or switch away from the tab.'**
  String get sync_desc;

  /// No description provided for @sync_needSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use cloud sync.'**
  String get sync_needSignIn;

  /// No description provided for @sync_now.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get sync_now;

  /// No description provided for @sync_syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get sync_syncing;

  /// No description provided for @sync_lastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced {time}'**
  String sync_lastSynced(String time);

  /// No description provided for @sync_never.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get sync_never;

  /// No description provided for @sync_pending.
  ///
  /// In en, this message translates to:
  /// **'{count} projects have changes to upload'**
  String sync_pending(int count);

  /// No description provided for @sync_upToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get sync_upToDate;

  /// No description provided for @sync_failed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed: {error}'**
  String sync_failed(String error);

  /// No description provided for @sync_done.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get sync_done;

  /// No description provided for @sync_off.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync is off'**
  String get sync_off;

  /// No description provided for @session_title.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get session_title;

  /// No description provided for @session_hint.
  ///
  /// In en, this message translates to:
  /// **'Signs you out after this long without using the app.'**
  String get session_hint;

  /// No description provided for @session_browser.
  ///
  /// In en, this message translates to:
  /// **'Until the browser closes'**
  String get session_browser;

  /// No description provided for @session_days1.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get session_days1;

  /// No description provided for @session_days7.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get session_days7;

  /// No description provided for @session_days30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get session_days30;

  /// No description provided for @session_forever.
  ///
  /// In en, this message translates to:
  /// **'Until I sign out'**
  String get session_forever;

  /// No description provided for @session_clearOnSignOut.
  ///
  /// In en, this message translates to:
  /// **'Clear this device\'s projects when signing out'**
  String get session_clearOnSignOut;

  /// No description provided for @session_clearHint.
  ///
  /// In en, this message translates to:
  /// **'Changes are uploaded first. Data files (images, etc.) are not in the cloud and must be picked again.'**
  String get session_clearHint;

  /// No description provided for @session_clearNeedsSync.
  ///
  /// In en, this message translates to:
  /// **'Turn on cloud sync to use this, so nothing is lost.'**
  String get session_clearNeedsSync;

  /// No description provided for @session_signOutSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t upload your changes, so you are still signed in and nothing was cleared.'**
  String get session_signOutSyncFailed;

  /// No description provided for @session_cleared.
  ///
  /// In en, this message translates to:
  /// **'Signed out and cleared this device\'s projects.'**
  String get session_cleared;

  /// No description provided for @data_linkFolder.
  ///
  /// In en, this message translates to:
  /// **'Link a folder'**
  String get data_linkFolder;

  /// No description provided for @data_linkFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Reads files straight from a folder without copying (Chrome, Edge).'**
  String get data_linkFolderHint;

  /// No description provided for @data_filesHint.
  ///
  /// In en, this message translates to:
  /// **'Copies the files into this browser.'**
  String get data_filesHint;

  /// No description provided for @data_addUrls.
  ///
  /// In en, this message translates to:
  /// **'Add URLs'**
  String get data_addUrls;

  /// No description provided for @data_urlsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add data by URL'**
  String get data_urlsTitle;

  /// No description provided for @data_urlsHint.
  ///
  /// In en, this message translates to:
  /// **'One http(s) address per line. The server must allow access from this site (CORS).'**
  String get data_urlsHint;

  /// No description provided for @data_added.
  ///
  /// In en, this message translates to:
  /// **'Added {count} items.'**
  String data_added(int count);

  /// No description provided for @folder_gateTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow access to the linked folder'**
  String get folder_gateTitle;

  /// No description provided for @folder_gateBody.
  ///
  /// In en, this message translates to:
  /// **'This project reads files directly from a folder on your computer. After the browser restarts it asks for permission once more.'**
  String get folder_gateBody;

  /// No description provided for @folder_allow.
  ///
  /// In en, this message translates to:
  /// **'Allow access'**
  String get folder_allow;

  /// No description provided for @folder_relink.
  ///
  /// In en, this message translates to:
  /// **'Link the folder again'**
  String get folder_relink;

  /// No description provided for @folder_missing.
  ///
  /// In en, this message translates to:
  /// **'This browser has no link to this folder (for example, the project was made on another device). Pick the same folder again.'**
  String get folder_missing;

  /// No description provided for @folder_unsupported.
  ///
  /// In en, this message translates to:
  /// **'This browser can\'t open linked folders. Use Chrome or Edge on a computer.'**
  String get folder_unsupported;

  /// No description provided for @folder_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue without them'**
  String get folder_continue;

  /// No description provided for @folder_ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get folder_ready;

  /// No description provided for @folder_unknown.
  ///
  /// In en, this message translates to:
  /// **'Linked folder'**
  String get folder_unknown;

  /// No description provided for @mode_boundingBox.
  ///
  /// In en, this message translates to:
  /// **'Boxes'**
  String get mode_boundingBox;

  /// No description provided for @mode_desc_boundingBox.
  ///
  /// In en, this message translates to:
  /// **'Draw boxes around objects and give each a class.'**
  String get mode_desc_boundingBox;

  /// No description provided for @fmt_yolo.
  ///
  /// In en, this message translates to:
  /// **'YOLO'**
  String get fmt_yolo;

  /// No description provided for @fmt_yolo_desc.
  ///
  /// In en, this message translates to:
  /// **'One .txt per image (boxes; polygons as YOLO-seg; keypoints as YOLO-pose), plus classes.txt.'**
  String get fmt_yolo_desc;

  /// No description provided for @bbox_boxes.
  ///
  /// In en, this message translates to:
  /// **'Boxes'**
  String get bbox_boxes;

  /// No description provided for @bbox_hint.
  ///
  /// In en, this message translates to:
  /// **'Drag to draw, Tap to select (tap again for overlapping boxes), Drag handles or edges to resize, inside to move'**
  String get bbox_hint;

  /// No description provided for @bbox_noBoxes.
  ///
  /// In en, this message translates to:
  /// **'No boxes yet. Drag on the image to draw one.'**
  String get bbox_noBoxes;

  /// No description provided for @bbox_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear boxes'**
  String get bbox_clear;

  /// No description provided for @bbox_clearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove every box on this item?'**
  String get bbox_clearConfirm;

  /// No description provided for @shortcut_deleteBox.
  ///
  /// In en, this message translates to:
  /// **'Delete the selected box'**
  String get shortcut_deleteBox;

  /// No description provided for @shortcut_deselect.
  ///
  /// In en, this message translates to:
  /// **'Deselect'**
  String get shortcut_deselect;

  /// No description provided for @shortcut_boxClass.
  ///
  /// In en, this message translates to:
  /// **'Set the class (also changes the selected box)'**
  String get shortcut_boxClass;

  /// No description provided for @review_title.
  ///
  /// In en, this message translates to:
  /// **'Review & stats'**
  String get review_title;

  /// No description provided for @review_needsFix.
  ///
  /// In en, this message translates to:
  /// **'Needs fix'**
  String get review_needsFix;

  /// No description provided for @review_note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get review_note;

  /// No description provided for @review_noteHint.
  ///
  /// In en, this message translates to:
  /// **'What needs fixing? (optional)'**
  String get review_noteHint;

  /// No description provided for @review_approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get review_approved;

  /// No description provided for @review_approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get review_approve;

  /// No description provided for @review_markNeedsFix.
  ///
  /// In en, this message translates to:
  /// **'Needs fix'**
  String get review_markNeedsFix;

  /// No description provided for @review_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear mark'**
  String get review_clear;

  /// No description provided for @review_markTooltip.
  ///
  /// In en, this message translates to:
  /// **'Review mark'**
  String get review_markTooltip;

  /// No description provided for @review_unreviewed.
  ///
  /// In en, this message translates to:
  /// **'Unreviewed'**
  String get review_unreviewed;

  /// No description provided for @review_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get review_all;

  /// No description provided for @review_overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get review_overview;

  /// No description provided for @review_classes.
  ///
  /// In en, this message translates to:
  /// **'Class distribution'**
  String get review_classes;

  /// No description provided for @review_items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get review_items;

  /// No description provided for @review_itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String review_itemsCount(int count);

  /// No description provided for @review_boxesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 box} other{{count} boxes}}'**
  String review_boxesCount(int count);

  /// No description provided for @review_cellsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 cell} other{{count} cells}}'**
  String review_cellsCount(int count);

  /// No description provided for @review_unknownClass.
  ///
  /// In en, this message translates to:
  /// **'Not in the project\'s classes'**
  String get review_unknownClass;

  /// No description provided for @review_allClasses.
  ///
  /// In en, this message translates to:
  /// **'All classes'**
  String get review_allClasses;

  /// No description provided for @review_search.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get review_search;

  /// No description provided for @review_noMatch.
  ///
  /// In en, this message translates to:
  /// **'No items match the filters.'**
  String get review_noMatch;

  /// No description provided for @review_approveShown.
  ///
  /// In en, this message translates to:
  /// **'Approve shown'**
  String get review_approveShown;

  /// No description provided for @review_approveShownConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mark {count} labeled items in this list as approved?'**
  String review_approveShownConfirm(Object count);

  /// No description provided for @review_nothingToApprove.
  ///
  /// In en, this message translates to:
  /// **'No labeled, unreviewed items in this list.'**
  String get review_nothingToApprove;

  /// No description provided for @review_noLabel.
  ///
  /// In en, this message translates to:
  /// **'No label'**
  String get review_noLabel;

  /// No description provided for @review_reviewedOf.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} reviewed'**
  String review_reviewedOf(Object done, Object total);

  /// No description provided for @review_status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get review_status;

  /// No description provided for @review_reviewFilter.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review_reviewFilter;

  /// No description provided for @review_clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get review_clearFilters;

  /// No description provided for @status_complete.
  ///
  /// In en, this message translates to:
  /// **'Labeled'**
  String get status_complete;

  /// No description provided for @status_warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get status_warning;

  /// No description provided for @status_incomplete.
  ///
  /// In en, this message translates to:
  /// **'Not labeled'**
  String get status_incomplete;

  /// No description provided for @shortcut_reviewApprove.
  ///
  /// In en, this message translates to:
  /// **'Mark approved (press again to clear)'**
  String get shortcut_reviewApprove;

  /// No description provided for @shortcut_reviewNeedsFix.
  ///
  /// In en, this message translates to:
  /// **'Mark needs fix (press again to clear)'**
  String get shortcut_reviewNeedsFix;

  /// No description provided for @review_class.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get review_class;

  /// No description provided for @export_approvedOnly.
  ///
  /// In en, this message translates to:
  /// **'Approved items only'**
  String get export_approvedOnly;

  /// No description provided for @export_approvedOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'{count} items marked approved in review'**
  String export_approvedOnlyHint(int count);

  /// No description provided for @review_aiSuggested.
  ///
  /// In en, this message translates to:
  /// **'AI suggestion'**
  String get review_aiSuggested;

  /// No description provided for @agent_title.
  ///
  /// In en, this message translates to:
  /// **'Connect an AI agent'**
  String get agent_title;

  /// No description provided for @agent_intro.
  ///
  /// In en, this message translates to:
  /// **'Let an AI agent you already use (Claude, Cursor, VS Code and others) look at your data and suggest labels. The agent connects to this tab through a small helper on this computer — no server in between. Images the agent looks at are sent to that agent\'s AI service.'**
  String get agent_intro;

  /// No description provided for @agent_toggle.
  ///
  /// In en, this message translates to:
  /// **'Connect this tab'**
  String get agent_toggle;

  /// No description provided for @agent_statusOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get agent_statusOff;

  /// No description provided for @agent_statusSearching.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an agent app. Add zae-labeler to your agent below and keep the app open.'**
  String get agent_statusSearching;

  /// No description provided for @agent_statusConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to {client}'**
  String agent_statusConnected(String client);

  /// No description provided for @agent_statusConnectedUnknown.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get agent_statusConnectedUnknown;

  /// No description provided for @agent_statusReplaced.
  ///
  /// In en, this message translates to:
  /// **'Another zae-labeler tab took over the connection.'**
  String get agent_statusReplaced;

  /// No description provided for @agent_statusUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Use it on a computer: a desktop browser (Chrome, Edge) or the desktop app.'**
  String get agent_statusUnsupported;

  /// No description provided for @agent_takeBack.
  ///
  /// In en, this message translates to:
  /// **'Use this tab'**
  String get agent_takeBack;

  /// No description provided for @agent_permissionHint.
  ///
  /// In en, this message translates to:
  /// **'The first time, the browser may ask to allow access to devices on your local network. Choose Allow — it only talks to the agent helper on this computer.'**
  String get agent_permissionHint;

  /// No description provided for @agent_installTitle.
  ///
  /// In en, this message translates to:
  /// **'1. Add zae-labeler to your agent'**
  String get agent_installTitle;

  /// No description provided for @agent_installOnce.
  ///
  /// In en, this message translates to:
  /// **'Once per app. Pick the one you use.'**
  String get agent_installOnce;

  /// No description provided for @agent_claudeDesktopDesc.
  ///
  /// In en, this message translates to:
  /// **'Download the extension and open the file — Claude Desktop installs it.'**
  String get agent_claudeDesktopDesc;

  /// No description provided for @agent_download.
  ///
  /// In en, this message translates to:
  /// **'Download extension'**
  String get agent_download;

  /// No description provided for @agent_deepLinkDesc.
  ///
  /// In en, this message translates to:
  /// **'Opens the app and asks to add zae-labeler. If nothing happens, install the app first.'**
  String get agent_deepLinkDesc;

  /// No description provided for @agent_addTo.
  ///
  /// In en, this message translates to:
  /// **'Add to {app}'**
  String agent_addTo(String app);

  /// No description provided for @agent_getApp.
  ///
  /// In en, this message translates to:
  /// **'Get the app'**
  String get agent_getApp;

  /// No description provided for @agent_runInTerminal.
  ///
  /// In en, this message translates to:
  /// **'Run in a terminal:'**
  String get agent_runInTerminal;

  /// No description provided for @agent_otherApps.
  ///
  /// In en, this message translates to:
  /// **'Other apps'**
  String get agent_otherApps;

  /// No description provided for @agent_otherAppsDesc.
  ///
  /// In en, this message translates to:
  /// **'Add this to the app\'s MCP server settings:'**
  String get agent_otherAppsDesc;

  /// No description provided for @agent_nodeHint.
  ///
  /// In en, this message translates to:
  /// **'Cursor, VS Code and terminal setups need Node.js 18 or later (Claude doesn\'t).'**
  String get agent_nodeHint;

  /// No description provided for @agent_useTitle.
  ///
  /// In en, this message translates to:
  /// **'2. Ask your agent'**
  String get agent_useTitle;

  /// No description provided for @agent_reviewHint.
  ///
  /// In en, this message translates to:
  /// **'Labels the agent saves are marked “AI suggestion” on the review screen for you to check.'**
  String get agent_reviewHint;

  /// No description provided for @agent_examplePrompt.
  ///
  /// In en, this message translates to:
  /// **'Use zae-labeler to label the unlabeled items in my project “{project}”.'**
  String agent_examplePrompt(String project);

  /// No description provided for @agent_examplePromptAny.
  ///
  /// In en, this message translates to:
  /// **'Use zae-labeler to label the unlabeled items in my project.'**
  String get agent_examplePromptAny;

  /// No description provided for @agent_askHint.
  ///
  /// In en, this message translates to:
  /// **'You can also ask about a project:'**
  String get agent_askHint;

  /// No description provided for @agent_exampleQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask zae-labeler where my project “{project}” stands and what I should do next.'**
  String agent_exampleQuestion(String project);

  /// No description provided for @agent_exampleQuestionAny.
  ///
  /// In en, this message translates to:
  /// **'Ask zae-labeler where my project stands and what I should do next.'**
  String get agent_exampleQuestionAny;

  /// No description provided for @agent_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get agent_copy;

  /// No description provided for @agent_copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get agent_copied;

  /// No description provided for @agent_activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get agent_activity;

  /// No description provided for @agent_activityEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet.'**
  String get agent_activityEmpty;

  /// No description provided for @agent_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get agent_clear;

  /// No description provided for @data_dropHere.
  ///
  /// In en, this message translates to:
  /// **'Drop to add data'**
  String get data_dropHere;

  /// No description provided for @data_dropHint.
  ///
  /// In en, this message translates to:
  /// **'You can also drag files, a folder or a ZIP here.'**
  String get data_dropHint;

  /// No description provided for @predict_import.
  ///
  /// In en, this message translates to:
  /// **'Import labels'**
  String get predict_import;

  /// No description provided for @predict_formats.
  ///
  /// In en, this message translates to:
  /// **'JSON, JSONL, CSV, COCO, YOLO, Pascal VOC, Label Studio or a ZIP of them'**
  String get predict_formats;

  /// No description provided for @predict_found.
  ///
  /// In en, this message translates to:
  /// **'Labels that match your data: {count}'**
  String predict_found(int count);

  /// No description provided for @predict_existing.
  ///
  /// In en, this message translates to:
  /// **'Items that already have a label: {count}'**
  String predict_existing(int count);

  /// No description provided for @predict_overwrite.
  ///
  /// In en, this message translates to:
  /// **'Replace existing labels'**
  String get predict_overwrite;

  /// No description provided for @predict_approvedKept.
  ///
  /// In en, this message translates to:
  /// **'Imported labels are marked “AI suggestion” for review. Labels you approved are never replaced.'**
  String get predict_approvedKept;

  /// No description provided for @predict_unmatched.
  ///
  /// In en, this message translates to:
  /// **'Names not found in this project: {count}'**
  String predict_unmatched(int count);

  /// No description provided for @predict_invalid.
  ///
  /// In en, this message translates to:
  /// **'Predictions that could not be read: {count}'**
  String predict_invalid(int count);

  /// No description provided for @predict_notFound.
  ///
  /// In en, this message translates to:
  /// **'not found'**
  String get predict_notFound;

  /// No description provided for @predict_nothing.
  ///
  /// In en, this message translates to:
  /// **'No predictions match this project\'s data.'**
  String get predict_nothing;

  /// No description provided for @predict_importCount.
  ///
  /// In en, this message translates to:
  /// **'Import {count}'**
  String predict_importCount(int count);

  /// No description provided for @predict_done.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} labels as AI suggestions'**
  String predict_done(int count);

  /// No description provided for @predict_failed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the file: {error}'**
  String predict_failed(String error);

  /// No description provided for @ai_autoLabel.
  ///
  /// In en, this message translates to:
  /// **'AI auto-label'**
  String get ai_autoLabel;

  /// No description provided for @ai_keyLabel.
  ///
  /// In en, this message translates to:
  /// **'Anthropic API key'**
  String get ai_keyLabel;

  /// No description provided for @ai_keyHelp.
  ///
  /// In en, this message translates to:
  /// **'Create a key at platform.claude.com. It is kept only in this browser and removed when you sign out. Usage is billed to the key\'s account.'**
  String get ai_keyHelp;

  /// No description provided for @ai_privacy.
  ///
  /// In en, this message translates to:
  /// **'The files are sent from this device straight to Anthropic, not through our servers.'**
  String get ai_privacy;

  /// No description provided for @ai_model.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get ai_model;

  /// No description provided for @ai_modelHint.
  ///
  /// In en, this message translates to:
  /// **'Opus is the most accurate; Haiku is the cheapest.'**
  String get ai_modelHint;

  /// No description provided for @ai_forgetKey.
  ///
  /// In en, this message translates to:
  /// **'Forget key'**
  String get ai_forgetKey;

  /// No description provided for @ai_scopeUnlabeled.
  ///
  /// In en, this message translates to:
  /// **'Unlabeled items ({count})'**
  String ai_scopeUnlabeled(int count);

  /// No description provided for @ai_scopeAll.
  ///
  /// In en, this message translates to:
  /// **'Everything not approved, including human labels ({count})'**
  String ai_scopeAll(int count);

  /// No description provided for @ai_limit.
  ///
  /// In en, this message translates to:
  /// **'How many'**
  String get ai_limit;

  /// No description provided for @ai_limitAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ai_limitAll;

  /// No description provided for @ai_start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get ai_start;

  /// No description provided for @ai_stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get ai_stop;

  /// No description provided for @ai_progress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}, {saved} saved'**
  String ai_progress(int done, int total, int saved);

  /// No description provided for @ai_failedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String ai_failedCount(int count);

  /// No description provided for @ai_stopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped: {error}'**
  String ai_stopped(String error);

  /// No description provided for @ai_finished.
  ///
  /// In en, this message translates to:
  /// **'Saved {count} labels as AI suggestions. Review them on this page.'**
  String ai_finished(int count);

  /// No description provided for @ai_nothing.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to label.'**
  String get ai_nothing;

  /// No description provided for @mode_polygon.
  ///
  /// In en, this message translates to:
  /// **'Polygons'**
  String get mode_polygon;

  /// No description provided for @mode_desc_polygon.
  ///
  /// In en, this message translates to:
  /// **'Outline objects with polygons and give each a class.'**
  String get mode_desc_polygon;

  /// No description provided for @mode_keypoint.
  ///
  /// In en, this message translates to:
  /// **'Keypoints'**
  String get mode_keypoint;

  /// No description provided for @mode_desc_keypoint.
  ///
  /// In en, this message translates to:
  /// **'Place named points (e.g. joints, landmarks) on each object. The classes are the point names.'**
  String get mode_desc_keypoint;

  /// No description provided for @keypoint_nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Keypoint name'**
  String get keypoint_nameLabel;

  /// No description provided for @keypoint_nameHint.
  ///
  /// In en, this message translates to:
  /// **'Add the point names in order, e.g. nose, left_eye, right_eye. Each object gets one of each.'**
  String get keypoint_nameHint;

  /// No description provided for @review_polygonsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 polygon} other{{count} polygons}}'**
  String review_polygonsCount(int count);

  /// No description provided for @polygon_polygons.
  ///
  /// In en, this message translates to:
  /// **'Polygons'**
  String get polygon_polygons;

  /// No description provided for @polygon_hint.
  ///
  /// In en, this message translates to:
  /// **'Click to add points, click the first point or press Enter to close, click a shape to select, drag a point to move it'**
  String get polygon_hint;

  /// No description provided for @polygon_noPolygons.
  ///
  /// In en, this message translates to:
  /// **'No polygons yet. Click on the image to start one.'**
  String get polygon_noPolygons;

  /// No description provided for @polygon_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear polygons'**
  String get polygon_clear;

  /// No description provided for @polygon_clearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove every polygon on this item?'**
  String get polygon_clearConfirm;

  /// No description provided for @polygon_finish.
  ///
  /// In en, this message translates to:
  /// **'Close shape'**
  String get polygon_finish;

  /// No description provided for @polygon_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel shape'**
  String get polygon_cancel;

  /// No description provided for @polygon_points.
  ///
  /// In en, this message translates to:
  /// **'{count} points'**
  String polygon_points(int count);

  /// No description provided for @shortcut_finishPolygon.
  ///
  /// In en, this message translates to:
  /// **'Close the shape being drawn'**
  String get shortcut_finishPolygon;

  /// No description provided for @shortcut_polygonEsc.
  ///
  /// In en, this message translates to:
  /// **'Cancel the shape being drawn, or deselect'**
  String get shortcut_polygonEsc;

  /// No description provided for @keypoint_hint.
  ///
  /// In en, this message translates to:
  /// **'Pick a point name, then click on the image, the next missing point is picked for you, drag a point to move it'**
  String get keypoint_hint;

  /// No description provided for @keypoint_object.
  ///
  /// In en, this message translates to:
  /// **'Object {n}'**
  String keypoint_object(int n);

  /// No description provided for @keypoint_addObject.
  ///
  /// In en, this message translates to:
  /// **'New object'**
  String get keypoint_addObject;

  /// No description provided for @keypoint_deleteObject.
  ///
  /// In en, this message translates to:
  /// **'Delete object'**
  String get keypoint_deleteObject;

  /// No description provided for @keypoint_hidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get keypoint_hidden;

  /// No description provided for @keypoint_placed.
  ///
  /// In en, this message translates to:
  /// **'{placed}/{total} points'**
  String keypoint_placed(int placed, int total);

  /// No description provided for @keypoint_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear objects'**
  String get keypoint_clear;

  /// No description provided for @keypoint_clearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove every object on this item?'**
  String get keypoint_clearConfirm;

  /// No description provided for @keypoint_noNames.
  ///
  /// In en, this message translates to:
  /// **'Add keypoint names in the project settings first.'**
  String get keypoint_noNames;

  /// No description provided for @shortcut_deletePoint.
  ///
  /// In en, this message translates to:
  /// **'Delete the selected point'**
  String get shortcut_deletePoint;

  /// No description provided for @shortcut_toggleHidden.
  ///
  /// In en, this message translates to:
  /// **'Mark the selected point hidden / visible'**
  String get shortcut_toggleHidden;

  /// No description provided for @shortcut_newObject.
  ///
  /// In en, this message translates to:
  /// **'Start a new object'**
  String get shortcut_newObject;

  /// No description provided for @shortcut_deletePolygon.
  ///
  /// In en, this message translates to:
  /// **'Delete the selected polygon'**
  String get shortcut_deletePolygon;

  /// No description provided for @ai_defaultModel.
  ///
  /// In en, this message translates to:
  /// **'Default model for AI auto-label'**
  String get ai_defaultModel;

  /// No description provided for @ai_keySaved.
  ///
  /// In en, this message translates to:
  /// **'API key saved in this browser'**
  String get ai_keySaved;

  /// No description provided for @ai_keyNone.
  ///
  /// In en, this message translates to:
  /// **'No API key saved. Enter one when you start AI auto-label on the review page.'**
  String get ai_keyNone;

  /// No description provided for @agent_skillTitle.
  ///
  /// In en, this message translates to:
  /// **'Claude Code skill (optional)'**
  String get agent_skillTitle;

  /// No description provided for @agent_skillDesc.
  ///
  /// In en, this message translates to:
  /// **'Installs a labeling guide as a Claude Code skill (~/.claude/skills/zae-labeler), so Claude follows the same steps and rules every time. Run in a terminal:'**
  String get agent_skillDesc;

  /// No description provided for @agent_promptsHint.
  ///
  /// In en, this message translates to:
  /// **'Agents that support MCP prompts also offer “label_project”, “fix_flagged”, “project_status” and “review_disputes” (for example /mcp__zae-labeler__label_project in Claude Code). They carry the full guide.'**
  String get agent_promptsHint;

  /// No description provided for @fileType_text.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get fileType_text;

  /// No description provided for @mode_textSpan.
  ///
  /// In en, this message translates to:
  /// **'Text ranges'**
  String get mode_textSpan;

  /// No description provided for @mode_desc_textSpan.
  ///
  /// In en, this message translates to:
  /// **'Select words in .txt / .md documents and tag them with a class (named entities, keywords, PII…).'**
  String get mode_desc_textSpan;

  /// No description provided for @textSpan_notText.
  ///
  /// In en, this message translates to:
  /// **'This item is not a text file. Text span labeling works with .txt and .md files.'**
  String get textSpan_notText;

  /// No description provided for @textSpan_hint.
  ///
  /// In en, this message translates to:
  /// **'Drag over words in the text, then click a class (or press 1–9 / Enter). Click a tagged span to select it; click another class to change it or press Delete to remove it.'**
  String get textSpan_hint;

  /// No description provided for @textSpan_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete span'**
  String get textSpan_delete;

  /// No description provided for @textSpan_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear spans'**
  String get textSpan_clear;

  /// No description provided for @textSpan_clearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove every span on this item?'**
  String get textSpan_clearConfirm;

  /// No description provided for @textSpan_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No spans yet} =1{1 span} other{{count} spans}}'**
  String textSpan_count(int count);

  /// No description provided for @shortcut_tagSpan.
  ///
  /// In en, this message translates to:
  /// **'Tag the selected words'**
  String get shortcut_tagSpan;

  /// No description provided for @common_more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get common_more;

  /// No description provided for @segmentation_advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings'**
  String get segmentation_advanced;

  /// No description provided for @segmentation_settings.
  ///
  /// In en, this message translates to:
  /// **'Tool settings'**
  String get segmentation_settings;

  /// No description provided for @segmentation_inputHintDesktop.
  ///
  /// In en, this message translates to:
  /// **'Wheel: zoom, Shift+wheel: brush size, wheel-drag: pan, right-click or wheel-click: quick menu'**
  String get segmentation_inputHintDesktop;

  /// No description provided for @segmentation_inputHintTouch.
  ///
  /// In en, this message translates to:
  /// **'Long-press: quick menu, two fingers: zoom and move'**
  String get segmentation_inputHintTouch;

  /// No description provided for @key_wheel.
  ///
  /// In en, this message translates to:
  /// **'Wheel'**
  String get key_wheel;

  /// No description provided for @key_rightClick.
  ///
  /// In en, this message translates to:
  /// **'Right click'**
  String get key_rightClick;

  /// No description provided for @key_middleClick.
  ///
  /// In en, this message translates to:
  /// **'Wheel click'**
  String get key_middleClick;

  /// No description provided for @shortcut_brushWheel.
  ///
  /// In en, this message translates to:
  /// **'Brush size (fill: tolerance)'**
  String get shortcut_brushWheel;

  /// No description provided for @shortcut_quickMenu.
  ///
  /// In en, this message translates to:
  /// **'Quick tool menu (touch: long-press)'**
  String get shortcut_quickMenu;

  /// No description provided for @itemBrowser_title.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get itemBrowser_title;

  /// No description provided for @itemBrowser_open.
  ///
  /// In en, this message translates to:
  /// **'Browse items'**
  String get itemBrowser_open;

  /// No description provided for @itemBrowser_search.
  ///
  /// In en, this message translates to:
  /// **'File name, number, or note'**
  String get itemBrowser_search;

  /// No description provided for @itemBrowser_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get itemBrowser_all;

  /// No description provided for @itemBrowser_empty.
  ///
  /// In en, this message translates to:
  /// **'No matching items.'**
  String get itemBrowser_empty;

  /// No description provided for @itemBrowser_list.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get itemBrowser_list;

  /// No description provided for @itemBrowser_grid.
  ///
  /// In en, this message translates to:
  /// **'Thumbnails'**
  String get itemBrowser_grid;

  /// No description provided for @itemBrowser_count.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total}'**
  String itemBrowser_count(int shown, int total);

  /// No description provided for @shortcut_itemBrowser.
  ///
  /// In en, this message translates to:
  /// **'Browse items (search, filter)'**
  String get shortcut_itemBrowser;

  /// No description provided for @activity_title.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity_title;

  /// No description provided for @activity_open.
  ///
  /// In en, this message translates to:
  /// **'View activity'**
  String get activity_open;

  /// No description provided for @activity_progress.
  ///
  /// In en, this message translates to:
  /// **'Progress over time'**
  String get activity_progress;

  /// No description provided for @activity_noProgress.
  ///
  /// In en, this message translates to:
  /// **'No progress recorded yet. It is recorded daily as you label.'**
  String get activity_noProgress;

  /// No description provided for @activity_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get activity_today;

  /// No description provided for @activity_yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get activity_yesterday;

  /// No description provided for @activity_todayDelta.
  ///
  /// In en, this message translates to:
  /// **'+{n} today'**
  String activity_todayDelta(int n);

  /// No description provided for @activity_people.
  ///
  /// In en, this message translates to:
  /// **'Contributors'**
  String get activity_people;

  /// No description provided for @activity_everyone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get activity_everyone;

  /// No description provided for @activity_me.
  ///
  /// In en, this message translates to:
  /// **'Me (this device)'**
  String get activity_me;

  /// No description provided for @activity_agent.
  ///
  /// In en, this message translates to:
  /// **'PC agent'**
  String get activity_agent;

  /// No description provided for @activity_unknownUser.
  ///
  /// In en, this message translates to:
  /// **'Unknown user'**
  String get activity_unknownUser;

  /// No description provided for @activity_empty.
  ///
  /// In en, this message translates to:
  /// **'No activity yet.'**
  String get activity_empty;

  /// No description provided for @activity_loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load older activity'**
  String get activity_loadMore;

  /// No description provided for @activity_labeled.
  ///
  /// In en, this message translates to:
  /// **'Labeled {name}'**
  String activity_labeled(String name);

  /// No description provided for @activity_cleared.
  ///
  /// In en, this message translates to:
  /// **'Cleared label on {name}'**
  String activity_cleared(String name);

  /// No description provided for @activity_reviewApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved {name}'**
  String activity_reviewApproved(String name);

  /// No description provided for @activity_reviewNeedsFix.
  ///
  /// In en, this message translates to:
  /// **'Marked {name} as needs fix'**
  String activity_reviewNeedsFix(String name);

  /// No description provided for @activity_reviewAiSuggested.
  ///
  /// In en, this message translates to:
  /// **'Marked {name} as AI suggestion'**
  String activity_reviewAiSuggested(String name);

  /// No description provided for @activity_reviewCleared.
  ///
  /// In en, this message translates to:
  /// **'Cleared review mark on {name}'**
  String activity_reviewCleared(String name);

  /// No description provided for @activity_items.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String activity_items(int count);

  /// No description provided for @activity_predictionsImported.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} predictions'**
  String activity_predictionsImported(int count);

  /// No description provided for @activity_agentLabeled.
  ///
  /// In en, this message translates to:
  /// **'Agent saved {count} labels'**
  String activity_agentLabeled(int count);

  /// No description provided for @activity_justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get activity_justNow;

  /// No description provided for @activity_minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String activity_minutesAgo(int n);

  /// No description provided for @activity_hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String activity_hoursAgo(int n);

  /// No description provided for @activity_daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} days ago'**
  String activity_daysAgo(int n);

  /// No description provided for @activity_last.
  ///
  /// In en, this message translates to:
  /// **'Last activity {when}'**
  String activity_last(String when);

  /// No description provided for @activity_lastBy.
  ///
  /// In en, this message translates to:
  /// **'Last activity {when}, {who}'**
  String activity_lastBy(String when, String who);

  /// No description provided for @activity_recent.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get activity_recent;

  /// No description provided for @canvas_inputHintDesktop.
  ///
  /// In en, this message translates to:
  /// **'Right-click / wheel-click: quick menu, Wheel: zoom, Wheel-drag: pan'**
  String get canvas_inputHintDesktop;

  /// No description provided for @canvas_inputHintTouch.
  ///
  /// In en, this message translates to:
  /// **'Long-press: quick menu, Two fingers: zoom / pan'**
  String get canvas_inputHintTouch;

  /// No description provided for @canvas_removeLastPoint.
  ///
  /// In en, this message translates to:
  /// **'Remove last point'**
  String get canvas_removeLastPoint;

  /// No description provided for @canvas_objects.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get canvas_objects;

  /// No description provided for @classify_swipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe left/right to move between items, Pinch to zoom'**
  String get classify_swipeHint;

  /// No description provided for @classify_wheelHint.
  ///
  /// In en, this message translates to:
  /// **'Wheel: zoom, ←/→: previous / next'**
  String get classify_wheelHint;

  /// No description provided for @textSpan_tagAs.
  ///
  /// In en, this message translates to:
  /// **'Tag as {name}'**
  String textSpan_tagAs(String name);

  /// No description provided for @textSpan_inputHintTouch.
  ///
  /// In en, this message translates to:
  /// **'Select words, then tap a class (also in the selection menu). Tap a highlighted span to select it.'**
  String get textSpan_inputHintTouch;

  /// No description provided for @review_keyboardHint.
  ///
  /// In en, this message translates to:
  /// **'↑↓ / J K: move, Enter: open, A: approve, F: needs fix'**
  String get review_keyboardHint;

  /// No description provided for @review_swipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to approve, left to mark needs fix'**
  String get review_swipeHint;

  /// No description provided for @configPage_changeMode.
  ///
  /// In en, this message translates to:
  /// **'Switch to another mode'**
  String get configPage_changeMode;

  /// No description provided for @configPage_hideModes.
  ///
  /// In en, this message translates to:
  /// **'Hide other modes'**
  String get configPage_hideModes;

  /// No description provided for @configPage_submitShortcut.
  ///
  /// In en, this message translates to:
  /// **'Ctrl/⌘+Enter'**
  String get configPage_submitShortcut;

  /// No description provided for @agent_heroOff.
  ///
  /// In en, this message translates to:
  /// **'Connection is off'**
  String get agent_heroOff;

  /// No description provided for @agent_heroOffDesc.
  ///
  /// In en, this message translates to:
  /// **'Turn it on to connect this tab to the agent app on this computer.'**
  String get agent_heroOffDesc;

  /// No description provided for @agent_heroWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your agent app'**
  String get agent_heroWaiting;

  /// No description provided for @agent_heroWaitingDesc.
  ///
  /// In en, this message translates to:
  /// **'It connects automatically while the agent app is running. If it was already open, quit and reopen it.'**
  String get agent_heroWaitingDesc;

  /// No description provided for @agent_heroConnectedDesc.
  ///
  /// In en, this message translates to:
  /// **'Ask your agent to label — results show up in Review as AI suggestions.'**
  String get agent_heroConnectedDesc;

  /// No description provided for @agent_turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get agent_turnOn;

  /// No description provided for @agent_turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get agent_turnOff;

  /// No description provided for @agent_pickApp.
  ///
  /// In en, this message translates to:
  /// **'1. Pick your agent app'**
  String get agent_pickApp;

  /// No description provided for @agent_pickAppHint.
  ///
  /// In en, this message translates to:
  /// **'Use this if you don\'t have Node.js or want to add just one app.'**
  String get agent_pickAppHint;

  /// No description provided for @agent_stepsDesktop.
  ///
  /// In en, this message translates to:
  /// **'Download the extension, open the file, and choose Install in the Claude app.'**
  String get agent_stepsDesktop;

  /// No description provided for @agent_stepsTerminal.
  ///
  /// In en, this message translates to:
  /// **'Paste this into a terminal and run it.'**
  String get agent_stepsTerminal;

  /// No description provided for @agent_withSkill.
  ///
  /// In en, this message translates to:
  /// **'Also install the labeling guide (skill)'**
  String get agent_withSkill;

  /// No description provided for @agent_afterAdd.
  ///
  /// In en, this message translates to:
  /// **'After adding, restart the app if needed — the status above turns to \"Connected\".'**
  String get agent_afterAdd;

  /// No description provided for @agent_noNodeNeeded.
  ///
  /// In en, this message translates to:
  /// **'No other install needed.'**
  String get agent_noNodeNeeded;

  /// No description provided for @projectList_searchHint.
  ///
  /// In en, this message translates to:
  /// **'Name, file, class, worker, note'**
  String get projectList_searchHint;

  /// No description provided for @projectList_matchClass.
  ///
  /// In en, this message translates to:
  /// **'Class: {names}'**
  String projectList_matchClass(String names);

  /// No description provided for @projectList_matchFile.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{File: {name}} other{{count} files: {name} …}}'**
  String projectList_matchFile(int count, String name);

  /// No description provided for @projectList_matchActor.
  ///
  /// In en, this message translates to:
  /// **'Worked on by {names}'**
  String projectList_matchActor(String names);

  /// No description provided for @classSuggest_addDataFirst.
  ///
  /// In en, this message translates to:
  /// **'Add data first and we\'ll suggest classes from folder and file names.'**
  String get classSuggest_addDataFirst;

  /// No description provided for @classSuggest_fromFolders.
  ///
  /// In en, this message translates to:
  /// **'Classes found in folder names'**
  String get classSuggest_fromFolders;

  /// No description provided for @classSuggest_fromFileNames.
  ///
  /// In en, this message translates to:
  /// **'Classes found in file names'**
  String get classSuggest_fromFileNames;

  /// No description provided for @classSuggest_useAll.
  ///
  /// In en, this message translates to:
  /// **'Use all'**
  String get classSuggest_useAll;

  /// No description provided for @collab_title.
  ///
  /// In en, this message translates to:
  /// **'Collaboration'**
  String get collab_title;

  /// No description provided for @collab_roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get collab_roleOwner;

  /// No description provided for @collab_roleEditor.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get collab_roleEditor;

  /// No description provided for @collab_roleViewer.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get collab_roleViewer;

  /// No description provided for @collab_failed.
  ///
  /// In en, this message translates to:
  /// **'Collaboration failed: {error}'**
  String collab_failed(String error);

  /// No description provided for @collab_started.
  ///
  /// In en, this message translates to:
  /// **'Collaboration is on. Create an invite link and send it.'**
  String get collab_started;

  /// No description provided for @collab_linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite link copied'**
  String get collab_linkCopied;

  /// No description provided for @collab_linksRevoked.
  ///
  /// In en, this message translates to:
  /// **'All invite links revoked'**
  String get collab_linksRevoked;

  /// No description provided for @collab_end.
  ///
  /// In en, this message translates to:
  /// **'End collaboration'**
  String get collab_end;

  /// No description provided for @collab_endConfirm.
  ///
  /// In en, this message translates to:
  /// **'No member will be able to open this project anymore. The project and labels on this device stay as a personal project.'**
  String get collab_endConfirm;

  /// No description provided for @collab_leave.
  ///
  /// In en, this message translates to:
  /// **'Leave project'**
  String get collab_leave;

  /// No description provided for @collab_leaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leaving \"{name}\" also removes it from this device. You\'ll need a new invite to come back.'**
  String collab_leaveConfirm(String name);

  /// No description provided for @collab_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get collab_remove;

  /// No description provided for @collab_removeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from this project?'**
  String collab_removeConfirm(String name);

  /// No description provided for @collab_needSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to collaborate. Labels are stored in the same cloud you sign in with, no extra server needed.'**
  String get collab_needSignIn;

  /// No description provided for @collab_signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get collab_signIn;

  /// No description provided for @collab_introTogether.
  ///
  /// In en, this message translates to:
  /// **'Split the labeling of one project across people. Invite links give edit or view access.'**
  String get collab_introTogether;

  /// No description provided for @collab_introMerge.
  ///
  /// In en, this message translates to:
  /// **'Labels merge on their own. If two people change the same item between syncs, it\'s flagged as a conflict so you can choose which label to keep.'**
  String get collab_introMerge;

  /// No description provided for @collab_introData.
  ///
  /// In en, this message translates to:
  /// **'The owner keeps data files in their Google Drive and shares them with members (web). URL data shows up as is.'**
  String get collab_introData;

  /// No description provided for @collab_start.
  ///
  /// In en, this message translates to:
  /// **'Start collaborating'**
  String get collab_start;

  /// No description provided for @collab_members.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String collab_members(int count);

  /// No description provided for @collab_me.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String collab_me(String name);

  /// No description provided for @collab_labelCount.
  ///
  /// In en, this message translates to:
  /// **'{count} labels'**
  String collab_labelCount(int count);

  /// No description provided for @collab_invite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get collab_invite;

  /// No description provided for @collab_inviteHint.
  ///
  /// In en, this message translates to:
  /// **'Whoever opens the link after signing in joins with the role you pick. Links work for 7 days.'**
  String get collab_inviteHint;

  /// No description provided for @collab_createLink.
  ///
  /// In en, this message translates to:
  /// **'Create invite link'**
  String get collab_createLink;

  /// No description provided for @collab_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get collab_copy;

  /// No description provided for @collab_linkValid.
  ///
  /// In en, this message translates to:
  /// **'Valid for 7 days, anyone with the link can join, so send it only to the people who need it.'**
  String get collab_linkValid;

  /// No description provided for @collab_revokeLinks.
  ///
  /// In en, this message translates to:
  /// **'Revoke all invite links'**
  String get collab_revokeLinks;

  /// No description provided for @collab_viewerNote.
  ///
  /// In en, this message translates to:
  /// **'You have view access. You can see labels, but changes made on this device aren\'t shared.'**
  String get collab_viewerNote;

  /// No description provided for @collab_joinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a project'**
  String get collab_joinTitle;

  /// No description provided for @collab_joinNeedSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in first to accept the invite. You can continue right after signing in.'**
  String get collab_joinNeedSignIn;

  /// No description provided for @collab_joinField.
  ///
  /// In en, this message translates to:
  /// **'Invite link or code'**
  String get collab_joinField;

  /// No description provided for @collab_inviteInvalid.
  ///
  /// In en, this message translates to:
  /// **'This invite link is invalid or has been revoked.'**
  String get collab_inviteInvalid;

  /// No description provided for @collab_inviteExpired.
  ///
  /// In en, this message translates to:
  /// **'This invite link has expired. Ask for a new one.'**
  String get collab_inviteExpired;

  /// No description provided for @collab_alreadyMember.
  ///
  /// In en, this message translates to:
  /// **'You\'re already in this project.'**
  String get collab_alreadyMember;

  /// No description provided for @collab_joinBody.
  ///
  /// In en, this message translates to:
  /// **'{inviter} invited you with {role} access. Joining downloads the project and its labels.'**
  String collab_joinBody(String inviter, String role);

  /// No description provided for @collab_join.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get collab_join;

  /// No description provided for @collab_joined.
  ///
  /// In en, this message translates to:
  /// **'Joined \"{name}\"'**
  String collab_joined(String name);

  /// No description provided for @collab_menu.
  ///
  /// In en, this message translates to:
  /// **'Collaboration'**
  String get collab_menu;

  /// No description provided for @collab_joinMenu.
  ///
  /// In en, this message translates to:
  /// **'Join with invite'**
  String get collab_joinMenu;

  /// No description provided for @collab_badge.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String collab_badge(int count);

  /// No description provided for @collab_viewOnly.
  ///
  /// In en, this message translates to:
  /// **'View only'**
  String get collab_viewOnly;

  /// No description provided for @collab_deleteShared.
  ///
  /// In en, this message translates to:
  /// **'This deletes the project for every member. To keep it only on this device, use \'End collaboration\'.'**
  String get collab_deleteShared;

  /// No description provided for @data_relink.
  ///
  /// In en, this message translates to:
  /// **'Reconnect same files'**
  String get data_relink;

  /// No description provided for @data_relinkHint.
  ///
  /// In en, this message translates to:
  /// **'Match files added on another device or by a collaborator with files of the same name on this device.'**
  String get data_relinkHint;

  /// No description provided for @data_relinked.
  ///
  /// In en, this message translates to:
  /// **'Reconnected {count} files'**
  String data_relinked(int count);

  /// No description provided for @projectList_matchNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Note: \"{note}\" ({item})} other{{count} notes: \"{note}\" ({item}) and more}}'**
  String projectList_matchNote(int count, String note, String item);

  /// No description provided for @itemBrowser_matchNote.
  ///
  /// In en, this message translates to:
  /// **'Note: {note}'**
  String itemBrowser_matchNote(String note);

  /// No description provided for @collab_signInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign-in required'**
  String get collab_signInRequired;

  /// No description provided for @collabSetup_title.
  ///
  /// In en, this message translates to:
  /// **'Get ready to collaborate'**
  String get collabSetup_title;

  /// No description provided for @collabSetup_intro.
  ///
  /// In en, this message translates to:
  /// **'Set up this shared project so you can work on it on this device.'**
  String get collabSetup_intro;

  /// No description provided for @collabSetup_ownerIntro.
  ///
  /// In en, this message translates to:
  /// **'Upload data so members can work on it, and check what\'s available on this device.'**
  String get collabSetup_ownerIntro;

  /// No description provided for @collabSetup_stepProject.
  ///
  /// In en, this message translates to:
  /// **'Project received'**
  String get collabSetup_stepProject;

  /// No description provided for @collabSetup_stepLabels.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No labels yet} =1{1 label received} other{{count} labels received}}'**
  String collabSetup_stepLabels(int count);

  /// No description provided for @collabSetup_stepData.
  ///
  /// In en, this message translates to:
  /// **'Connect data'**
  String get collabSetup_stepData;

  /// No description provided for @collabSetup_dataReady.
  ///
  /// In en, this message translates to:
  /// **'{ready} of {total} ready'**
  String collabSetup_dataReady(int ready, int total);

  /// No description provided for @collabSetup_scanning.
  ///
  /// In en, this message translates to:
  /// **'Checking data…'**
  String get collabSetup_scanning;

  /// No description provided for @collabSetup_srcLocal.
  ///
  /// In en, this message translates to:
  /// **'On this device {count}'**
  String collabSetup_srcLocal(int count);

  /// No description provided for @collabSetup_srcUrl.
  ///
  /// In en, this message translates to:
  /// **'Web address {count}'**
  String collabSetup_srcUrl(int count);

  /// No description provided for @collabSetup_srcCloud.
  ///
  /// In en, this message translates to:
  /// **'Ready to download {count}'**
  String collabSetup_srcCloud(int count);

  /// No description provided for @collabSetup_srcFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder not linked {count}'**
  String collabSetup_srcFolder(int count);

  /// No description provided for @collabSetup_srcMissing.
  ///
  /// In en, this message translates to:
  /// **'Not shared yet {count}'**
  String collabSetup_srcMissing(int count);

  /// No description provided for @collabSetup_downloadAll.
  ///
  /// In en, this message translates to:
  /// **'Download all'**
  String get collabSetup_downloadAll;

  /// No description provided for @collabSetup_upload.
  ///
  /// In en, this message translates to:
  /// **'Upload data'**
  String get collabSetup_upload;

  /// No description provided for @collabSetup_uploadHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item on this device isn\'t uploaded yet.} other{{count} items on this device aren\'t uploaded yet.}}'**
  String collabSetup_uploadHint(int count);

  /// No description provided for @collabSetup_linkFiles.
  ///
  /// In en, this message translates to:
  /// **'Link same files'**
  String get collabSetup_linkFiles;

  /// No description provided for @collabSetup_linkFolder.
  ///
  /// In en, this message translates to:
  /// **'Link folder'**
  String get collabSetup_linkFolder;

  /// No description provided for @collabSetup_missingHint.
  ///
  /// In en, this message translates to:
  /// **'These will be available once the owner uploads them. If you have the same files, link them yourself.'**
  String get collabSetup_missingHint;

  /// No description provided for @collabSetup_progress.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total}'**
  String collabSetup_progress(int done, int total);

  /// No description provided for @collabSetup_uploaded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Uploaded 1 file} other{Uploaded {count} files}}'**
  String collabSetup_uploaded(int count);

  /// No description provided for @collabSetup_uploadSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped: too large {tooLarge}, Drive full {overQuota}, unreadable {failed}'**
  String collabSetup_uploadSkipped(int tooLarge, int overQuota, int failed);

  /// No description provided for @collabSetup_downloaded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Downloaded 1 file} other{Downloaded {count} files}}'**
  String collabSetup_downloaded(int count);

  /// No description provided for @collabSetup_linked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No matching files} =1{Linked 1 file} other{Linked {count} files}}'**
  String collabSetup_linked(int count);

  /// No description provided for @collabSetup_storageFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach Google Drive.'**
  String get collabSetup_storageFailed;

  /// No description provided for @collabSetup_stepImport.
  ///
  /// In en, this message translates to:
  /// **'Bring previous work (optional)'**
  String get collabSetup_stepImport;

  /// No description provided for @collabSetup_importHint.
  ///
  /// In en, this message translates to:
  /// **'If you labeled the same data in a project of your own, bring over labels for items with the same file name. Only newer labels overwrite.'**
  String get collabSetup_importHint;

  /// No description provided for @collabSetup_importFrom.
  ///
  /// In en, this message translates to:
  /// **'From project'**
  String get collabSetup_importFrom;

  /// No description provided for @collabSetup_import.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get collabSetup_import;

  /// No description provided for @collabSetup_imported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to import} =1{Imported 1 label} other{Imported {count} labels}}'**
  String collabSetup_imported(int count);

  /// No description provided for @collabSetup_noCandidates.
  ///
  /// In en, this message translates to:
  /// **'No personal project of the same type'**
  String get collabSetup_noCandidates;

  /// No description provided for @collabSetup_viewerImport.
  ///
  /// In en, this message translates to:
  /// **'View-only members can\'t bring labels in.'**
  String get collabSetup_viewerImport;

  /// No description provided for @collabSetup_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get collabSetup_done;

  /// No description provided for @collabSetup_later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get collabSetup_later;

  /// No description provided for @collabSetup_resume.
  ///
  /// In en, this message translates to:
  /// **'Finish setup'**
  String get collabSetup_resume;

  /// No description provided for @collabSetup_open.
  ///
  /// In en, this message translates to:
  /// **'Data & setup'**
  String get collabSetup_open;

  /// No description provided for @itemBrowser_conflict.
  ///
  /// In en, this message translates to:
  /// **'Disputed'**
  String get itemBrowser_conflict;

  /// No description provided for @projectList_conflicts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 disputed} other{{count} disputed}}'**
  String projectList_conflicts(int count);

  /// No description provided for @collab_introDataSoon.
  ///
  /// In en, this message translates to:
  /// **'On the web, data files are shared through the owner\'s Google Drive. Elsewhere, URL data shows up as is, and members link the same files themselves.'**
  String get collab_introDataSoon;

  /// No description provided for @featureRequest_button.
  ///
  /// In en, this message translates to:
  /// **'Request this feature'**
  String get featureRequest_button;

  /// No description provided for @featureRequest_privacy.
  ///
  /// In en, this message translates to:
  /// **'Your name and email go to the operator with the request.'**
  String get featureRequest_privacy;

  /// No description provided for @featureRequest_sent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. Thanks!'**
  String get featureRequest_sent;

  /// No description provided for @featureRequest_already.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get featureRequest_already;

  /// No description provided for @featureRequest_title.
  ///
  /// In en, this message translates to:
  /// **'Feature requests'**
  String get featureRequest_title;

  /// No description provided for @featureRequest_none.
  ///
  /// In en, this message translates to:
  /// **'No requests yet.'**
  String get featureRequest_none;

  /// No description provided for @featureRequest_howTo.
  ///
  /// In en, this message translates to:
  /// **'To turn on file sharing: switch to the Blaze plan, deploy the rules, then set collab_data to true in app_config/features.'**
  String get featureRequest_howTo;

  /// No description provided for @featureRequest_collabData.
  ///
  /// In en, this message translates to:
  /// **'Data file sharing'**
  String get featureRequest_collabData;

  /// No description provided for @featureRequest_copyEmail.
  ///
  /// In en, this message translates to:
  /// **'Copy email'**
  String get featureRequest_copyEmail;

  /// No description provided for @featureRequest_dismiss.
  ///
  /// In en, this message translates to:
  /// **'Mark handled'**
  String get featureRequest_dismiss;

  /// No description provided for @data_addBucket.
  ///
  /// In en, this message translates to:
  /// **'Cloud storage'**
  String get data_addBucket;

  /// No description provided for @data_addBucketHint.
  ///
  /// In en, this message translates to:
  /// **'Connect Amazon S3, Google Cloud Storage or a NAS (S3-compatible) folder'**
  String get data_addBucketHint;

  /// No description provided for @data_checkUrls.
  ///
  /// In en, this message translates to:
  /// **'Check URL data'**
  String get data_checkUrls;

  /// No description provided for @bucket_title.
  ///
  /// In en, this message translates to:
  /// **'Connect cloud storage'**
  String get bucket_title;

  /// No description provided for @bucket_checkTitle.
  ///
  /// In en, this message translates to:
  /// **'Check URL data'**
  String get bucket_checkTitle;

  /// No description provided for @bucket_kindS3.
  ///
  /// In en, this message translates to:
  /// **'Amazon S3'**
  String get bucket_kindS3;

  /// No description provided for @bucket_kindGcs.
  ///
  /// In en, this message translates to:
  /// **'Google Cloud'**
  String get bucket_kindGcs;

  /// No description provided for @bucket_kindNas.
  ///
  /// In en, this message translates to:
  /// **'NAS, other'**
  String get bucket_kindNas;

  /// No description provided for @bucket_inputLabel.
  ///
  /// In en, this message translates to:
  /// **'Bucket address or file URLs'**
  String get bucket_inputLabel;

  /// No description provided for @bucket_inputHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the address straight from the console. For a private bucket, paste a list of signed URLs.'**
  String get bucket_inputHint;

  /// No description provided for @bucket_nasHint.
  ///
  /// In en, this message translates to:
  /// **'Browsers can\'t open SMB/NFS shares directly. If the NAS folder is mounted on this computer, link it as a folder. Otherwise turn on the NAS\'s S3-compatible service and enter its address.'**
  String get bucket_nasHint;

  /// No description provided for @bucket_paste.
  ///
  /// In en, this message translates to:
  /// **'Paste & check'**
  String get bucket_paste;

  /// No description provided for @bucket_check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get bucket_check;

  /// No description provided for @bucket_recheck.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get bucket_recheck;

  /// No description provided for @bucket_import.
  ///
  /// In en, this message translates to:
  /// **'Import {count}'**
  String bucket_import(int count);

  /// No description provided for @bucket_progress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} checks passed'**
  String bucket_progress(int done, int total);

  /// No description provided for @bucket_step_address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get bucket_step_address;

  /// No description provided for @bucket_step_list.
  ///
  /// In en, this message translates to:
  /// **'File list'**
  String get bucket_step_list;

  /// No description provided for @bucket_step_files.
  ///
  /// In en, this message translates to:
  /// **'File types'**
  String get bucket_step_files;

  /// No description provided for @bucket_step_download.
  ///
  /// In en, this message translates to:
  /// **'Download in browser'**
  String get bucket_step_download;

  /// No description provided for @bucket_step_expiry.
  ///
  /// In en, this message translates to:
  /// **'Link expiry'**
  String get bucket_step_expiry;

  /// No description provided for @bucket_waiting.
  ///
  /// In en, this message translates to:
  /// **'Checked after the previous step'**
  String get bucket_waiting;

  /// No description provided for @bucket_running.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get bucket_running;

  /// No description provided for @bucket_ok_urls.
  ///
  /// In en, this message translates to:
  /// **'{count} file URLs'**
  String bucket_ok_urls(int count);

  /// No description provided for @bucket_ok_list.
  ///
  /// In en, this message translates to:
  /// **'Found {count} files'**
  String bucket_ok_list(int count);

  /// No description provided for @bucket_ok_files.
  ///
  /// In en, this message translates to:
  /// **'{count} files can be imported'**
  String bucket_ok_files(int count);

  /// No description provided for @bucket_ok_download.
  ///
  /// In en, this message translates to:
  /// **'This browser can read the files'**
  String get bucket_ok_download;

  /// No description provided for @bucket_ok_expiry.
  ///
  /// In en, this message translates to:
  /// **'Usable until {date}'**
  String bucket_ok_expiry(String date);

  /// No description provided for @bucket_skip_list.
  ///
  /// In en, this message translates to:
  /// **'Skipped: you entered file URLs'**
  String get bucket_skip_list;

  /// No description provided for @bucket_skip_expiry.
  ///
  /// In en, this message translates to:
  /// **'No expiry (public URLs)'**
  String get bucket_skip_expiry;

  /// No description provided for @bucket_p_badAddress.
  ///
  /// In en, this message translates to:
  /// **'Can\'t read this address. Enter s3://bucket/folder, gs://bucket/folder, a console address or file URLs.'**
  String get bucket_p_badAddress;

  /// No description provided for @bucket_p_blocked.
  ///
  /// In en, this message translates to:
  /// **'The server answered, but the browser isn\'t allowed to read it. CORS for this app is missing, or the bucket name is wrong.'**
  String get bucket_p_blocked;

  /// No description provided for @bucket_p_unreachable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check the address and your connection. A NAS must be reachable over HTTPS.'**
  String get bucket_p_unreachable;

  /// No description provided for @bucket_p_denied.
  ///
  /// In en, this message translates to:
  /// **'No permission (private bucket). Make it public or create signed URLs.'**
  String get bucket_p_denied;

  /// No description provided for @bucket_p_notFound.
  ///
  /// In en, this message translates to:
  /// **'Bucket or file not found. Check the name.'**
  String get bucket_p_notFound;

  /// No description provided for @bucket_p_wrongRegion.
  ///
  /// In en, this message translates to:
  /// **'The bucket is in another region. Pick its region.'**
  String get bucket_p_wrongRegion;

  /// No description provided for @bucket_p_httpError.
  ///
  /// In en, this message translates to:
  /// **'Server error (HTTP {status})'**
  String bucket_p_httpError(int status);

  /// No description provided for @bucket_p_badResponse.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the list. Check that this is S3-compatible storage.'**
  String get bucket_p_badResponse;

  /// No description provided for @bucket_p_noFiles.
  ///
  /// In en, this message translates to:
  /// **'No supported files (images, CSV, JSON, text) among {count}.'**
  String bucket_p_noFiles(int count);

  /// No description provided for @bucket_p_unsupported.
  ///
  /// In en, this message translates to:
  /// **'{count} files can be imported, {skipped} unsupported files skipped'**
  String bucket_p_unsupported(int count, int skipped);

  /// No description provided for @bucket_p_truncated.
  ///
  /// In en, this message translates to:
  /// **'Too many files: only the first {count} are imported. Narrow the folder.'**
  String bucket_p_truncated(int count);

  /// No description provided for @bucket_p_expired.
  ///
  /// In en, this message translates to:
  /// **'The links have expired. Create new signed URLs.'**
  String get bucket_p_expired;

  /// No description provided for @bucket_p_expiresSoon.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}. To keep using it, make the folder public or create longer links.'**
  String bucket_p_expiresSoon(String date);

  /// No description provided for @bucket_fix_publicWarn.
  ///
  /// In en, this message translates to:
  /// **'Anyone with a link can then view the files in this bucket (folder).'**
  String get bucket_fix_publicWarn;

  /// No description provided for @bucket_fix_signedHint.
  ///
  /// In en, this message translates to:
  /// **'Copy the whole output, then press “Paste & check”. Links last up to 7 days.'**
  String get bucket_fix_signedHint;

  /// No description provided for @bucket_fix_gcsSignedHint.
  ///
  /// In en, this message translates to:
  /// **'GCS needs a service account: replace SERVICE_ACCOUNT_EMAIL in the command.'**
  String get bucket_fix_gcsSignedHint;

  /// No description provided for @bucket_fix_corsHint.
  ///
  /// In en, this message translates to:
  /// **'Replaces the bucket\'s existing CORS settings.'**
  String get bucket_fix_corsHint;

  /// No description provided for @bucket_fix_region.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get bucket_fix_region;

  /// No description provided for @bucket_fix_folder.
  ///
  /// In en, this message translates to:
  /// **'Link a mounted folder'**
  String get bucket_fix_folder;

  /// No description provided for @bucket_fix_console.
  ///
  /// In en, this message translates to:
  /// **'Open permissions in console'**
  String get bucket_fix_console;

  /// No description provided for @bucket_fix_showCommand.
  ///
  /// In en, this message translates to:
  /// **'Show command'**
  String get bucket_fix_showCommand;

  /// No description provided for @bucket_copied.
  ///
  /// In en, this message translates to:
  /// **'Copied. Paste it into the terminal that opened (CloudShell), press Enter, then press “Check again”.'**
  String get bucket_copied;

  /// No description provided for @bucket_copiedNas.
  ///
  /// In en, this message translates to:
  /// **'Copied. Run it where the aws CLI can reach your NAS, then press “Check again”.'**
  String get bucket_copiedNas;

  /// No description provided for @bucket_emptyClipboard.
  ///
  /// In en, this message translates to:
  /// **'The clipboard is empty.'**
  String get bucket_emptyClipboard;

  /// No description provided for @bucket_fixName_cors.
  ///
  /// In en, this message translates to:
  /// **'CORS'**
  String get bucket_fixName_cors;

  /// No description provided for @bucket_fixName_public.
  ///
  /// In en, this message translates to:
  /// **'Public read'**
  String get bucket_fixName_public;

  /// No description provided for @bucket_fixName_signed.
  ///
  /// In en, this message translates to:
  /// **'Signed URL'**
  String get bucket_fixName_signed;

  /// No description provided for @bucket_fix_copyShell.
  ///
  /// In en, this message translates to:
  /// **'Copy {name} command & open terminal'**
  String bucket_fix_copyShell(String name);

  /// No description provided for @bucket_fix_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy {name} command'**
  String bucket_fix_copy(String name);

  /// No description provided for @bucket_importNone.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get bucket_importNone;

  /// No description provided for @bucket_regionAuto.
  ///
  /// In en, this message translates to:
  /// **'Region: auto-detect'**
  String get bucket_regionAuto;

  /// No description provided for @bucket_guideToggle.
  ///
  /// In en, this message translates to:
  /// **'Where do I find this?'**
  String get bucket_guideToggle;

  /// No description provided for @bucket_guideConsoleS3.
  ///
  /// In en, this message translates to:
  /// **'Open S3 console'**
  String get bucket_guideConsoleS3;

  /// No description provided for @bucket_guideConsoleGcs.
  ///
  /// In en, this message translates to:
  /// **'Open Cloud Storage console'**
  String get bucket_guideConsoleGcs;

  /// No description provided for @bucket_guideS3_1.
  ///
  /// In en, this message translates to:
  /// **'In the AWS console, open S3 → General purpose buckets.'**
  String get bucket_guideS3_1;

  /// No description provided for @bucket_guideS3_2.
  ///
  /// In en, this message translates to:
  /// **'Click the bucket, then open the folder you want to import (optional).'**
  String get bucket_guideS3_2;

  /// No description provided for @bucket_guideS3_3.
  ///
  /// In en, this message translates to:
  /// **'Select the folder and press “Copy S3 URI”, or copy the browser\'s address bar as is, and paste it here.'**
  String get bucket_guideS3_3;

  /// No description provided for @bucket_guideS3_4.
  ///
  /// In en, this message translates to:
  /// **'The region is in the “AWS Region” column of the bucket list. Pasting a console address fills it in.'**
  String get bucket_guideS3_4;

  /// No description provided for @bucket_guideGcs_1.
  ///
  /// In en, this message translates to:
  /// **'In the Google Cloud console, open Cloud Storage → Buckets. Check the project at the top.'**
  String get bucket_guideGcs_1;

  /// No description provided for @bucket_guideGcs_2.
  ///
  /// In en, this message translates to:
  /// **'Click the bucket name and open the folder you want to import.'**
  String get bucket_guideGcs_2;

  /// No description provided for @bucket_guideGcs_3.
  ///
  /// In en, this message translates to:
  /// **'Use the copy button next to the folder path (gs://…), or copy the browser\'s address bar as is, and paste it here.'**
  String get bucket_guideGcs_3;

  /// No description provided for @bucket_guideNas_1.
  ///
  /// In en, this message translates to:
  /// **'In the NAS admin page, turn on an S3-compatible service (e.g. MinIO, QNAP QuObjects).'**
  String get bucket_guideNas_1;

  /// No description provided for @bucket_guideNas_2.
  ///
  /// In en, this message translates to:
  /// **'In that service\'s settings, find its address (https://host:port) and the bucket name.'**
  String get bucket_guideNas_2;

  /// No description provided for @bucket_guideNas_3.
  ///
  /// In en, this message translates to:
  /// **'Enter https://host:port/bucket/folder. It must open over HTTPS from this browser.'**
  String get bucket_guideNas_3;

  /// No description provided for @bucket_regionTip.
  ///
  /// In en, this message translates to:
  /// **'Shown in the “AWS Region” column of the S3 bucket list. Leave it on auto if unsure.'**
  String get bucket_regionTip;

  /// No description provided for @data_addDrive.
  ///
  /// In en, this message translates to:
  /// **'Google Drive'**
  String get data_addDrive;

  /// No description provided for @data_addDriveHint.
  ///
  /// In en, this message translates to:
  /// **'Import files you pick from Google Drive'**
  String get data_addDriveHint;

  /// No description provided for @drive_title.
  ///
  /// In en, this message translates to:
  /// **'Import from Google Drive'**
  String get drive_title;

  /// No description provided for @drive_intro.
  ///
  /// In en, this message translates to:
  /// **'This app can read only the files you pick (drive.file). To take a whole folder, open it and select the files together (Shift or Ctrl+A).'**
  String get drive_intro;

  /// No description provided for @drive_pick.
  ///
  /// In en, this message translates to:
  /// **'Pick files from Google Drive'**
  String get drive_pick;

  /// No description provided for @drive_pickAgain.
  ///
  /// In en, this message translates to:
  /// **'Pick again'**
  String get drive_pickAgain;

  /// No description provided for @drive_import.
  ///
  /// In en, this message translates to:
  /// **'Import {count}'**
  String drive_import(int count);

  /// No description provided for @drive_step_config.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get drive_step_config;

  /// No description provided for @drive_step_load.
  ///
  /// In en, this message translates to:
  /// **'Load Google components'**
  String get drive_step_load;

  /// No description provided for @drive_step_auth.
  ///
  /// In en, this message translates to:
  /// **'Google permission'**
  String get drive_step_auth;

  /// No description provided for @drive_step_pick.
  ///
  /// In en, this message translates to:
  /// **'Pick files'**
  String get drive_step_pick;

  /// No description provided for @drive_step_download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get drive_step_download;

  /// No description provided for @drive_ok_config.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get drive_ok_config;

  /// No description provided for @drive_ok_load.
  ///
  /// In en, this message translates to:
  /// **'Loaded'**
  String get drive_ok_load;

  /// No description provided for @drive_ok_auth.
  ///
  /// In en, this message translates to:
  /// **'Allowed to read the files you pick'**
  String get drive_ok_auth;

  /// No description provided for @drive_ok_pick.
  ///
  /// In en, this message translates to:
  /// **'Picked {count}'**
  String drive_ok_pick(int count);

  /// No description provided for @drive_ok_download.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {count}'**
  String drive_ok_download(int count);

  /// No description provided for @drive_downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {done}/{total}'**
  String drive_downloading(int done, int total);

  /// No description provided for @drive_skipped.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped (unsupported type or too large)'**
  String drive_skipped(int count);

  /// No description provided for @drive_failedSome.
  ///
  /// In en, this message translates to:
  /// **'{count} couldn\'t be downloaded'**
  String drive_failedSome(int count);

  /// No description provided for @drive_p_notConfigured.
  ///
  /// In en, this message translates to:
  /// **'Needs operator setup: the Google OAuth client ID isn\'t set yet.'**
  String get drive_p_notConfigured;

  /// No description provided for @drive_p_unsupported.
  ///
  /// In en, this message translates to:
  /// **'Google Drive import works in a web browser only.'**
  String get drive_p_unsupported;

  /// No description provided for @drive_p_scriptFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load Google components. Check your connection and ad blocker.'**
  String get drive_p_scriptFailed;

  /// No description provided for @drive_p_popupBlocked.
  ///
  /// In en, this message translates to:
  /// **'The sign-in pop-up was blocked. Allow pop-ups from the icon at the right of the address bar, then pick again.'**
  String get drive_p_popupBlocked;

  /// No description provided for @drive_p_popupClosed.
  ///
  /// In en, this message translates to:
  /// **'The sign-in window was closed. Press “Pick again”.'**
  String get drive_p_popupClosed;

  /// No description provided for @drive_p_consentDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission wasn\'t granted. On the permission screen, check the Google Drive item.'**
  String get drive_p_consentDenied;

  /// No description provided for @drive_p_cancelled.
  ///
  /// In en, this message translates to:
  /// **'No files were picked.'**
  String get drive_p_cancelled;

  /// No description provided for @drive_p_apiDisabled.
  ///
  /// In en, this message translates to:
  /// **'Google Drive API is off for this app. Please tell the operator.'**
  String get drive_p_apiDisabled;

  /// No description provided for @drive_p_noPermission.
  ///
  /// In en, this message translates to:
  /// **'No permission, or it expired. Grant it again.'**
  String get drive_p_noPermission;

  /// No description provided for @drive_p_notFound.
  ///
  /// In en, this message translates to:
  /// **'File not found.'**
  String get drive_p_notFound;

  /// No description provided for @drive_p_network.
  ///
  /// In en, this message translates to:
  /// **'A network error occurred while downloading.'**
  String get drive_p_network;

  /// No description provided for @drive_p_noUsable.
  ///
  /// In en, this message translates to:
  /// **'None of the {count} picked files can be imported (images, CSV, JSON, text up to 100 MB).'**
  String drive_p_noUsable(int count);

  /// No description provided for @drive_fix_retry.
  ///
  /// In en, this message translates to:
  /// **'Load again'**
  String get drive_fix_retry;

  /// No description provided for @drive_fix_consent.
  ///
  /// In en, this message translates to:
  /// **'Grant permission again'**
  String get drive_fix_consent;

  /// No description provided for @drive_fix_enableApi.
  ///
  /// In en, this message translates to:
  /// **'Turn on Drive API (operator)'**
  String get drive_fix_enableApi;

  /// No description provided for @drive_fix_enablePicker.
  ///
  /// In en, this message translates to:
  /// **'Turn on Picker API (operator)'**
  String get drive_fix_enablePicker;

  /// No description provided for @drive_adminHint.
  ///
  /// In en, this message translates to:
  /// **'Operator: in Google Cloud console, turn on Google Drive API and Google Picker API, and make sure the browser API key allows both.'**
  String get drive_adminHint;

  /// No description provided for @admin_title.
  ///
  /// In en, this message translates to:
  /// **'Operator console'**
  String get admin_title;

  /// No description provided for @admin_menu.
  ///
  /// In en, this message translates to:
  /// **'Operator console'**
  String get admin_menu;

  /// No description provided for @admin_refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get admin_refresh;

  /// No description provided for @admin_summary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get admin_summary;

  /// No description provided for @admin_requests.
  ///
  /// In en, this message translates to:
  /// **'Feature requests'**
  String get admin_requests;

  /// No description provided for @admin_shared.
  ///
  /// In en, this message translates to:
  /// **'Shared projects'**
  String get admin_shared;

  /// No description provided for @admin_sharedActive.
  ///
  /// In en, this message translates to:
  /// **'{count} active in 7 days'**
  String admin_sharedActive(int count);

  /// No description provided for @admin_invites.
  ///
  /// In en, this message translates to:
  /// **'Active invites'**
  String get admin_invites;

  /// No description provided for @admin_users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get admin_users;

  /// No description provided for @admin_usersHint.
  ///
  /// In en, this message translates to:
  /// **'See the console or the daily digest'**
  String get admin_usersHint;

  /// No description provided for @admin_statsDenied.
  ///
  /// In en, this message translates to:
  /// **'Counts need the latest Firestore rules. Deploy them: firebase deploy --only firestore:rules'**
  String get admin_statsDenied;

  /// No description provided for @admin_statsFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load counts: {error}'**
  String admin_statsFailed(String error);

  /// No description provided for @admin_switches.
  ///
  /// In en, this message translates to:
  /// **'Feature switches'**
  String get admin_switches;

  /// No description provided for @admin_switchesHint.
  ///
  /// In en, this message translates to:
  /// **'Change them in Firestore app_config/features.'**
  String get admin_switchesHint;

  /// No description provided for @admin_switchCollab.
  ///
  /// In en, this message translates to:
  /// **'Collaboration data sharing (collab_data)'**
  String get admin_switchCollab;

  /// No description provided for @admin_on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get admin_on;

  /// No description provided for @admin_off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get admin_off;

  /// No description provided for @admin_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get admin_edit;

  /// No description provided for @admin_admins.
  ///
  /// In en, this message translates to:
  /// **'{count} operators'**
  String admin_admins(int count);

  /// No description provided for @admin_links.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get admin_links;

  /// No description provided for @admin_linkUsers.
  ///
  /// In en, this message translates to:
  /// **'Users (Firebase Authentication)'**
  String get admin_linkUsers;

  /// No description provided for @admin_linkFirestore.
  ///
  /// In en, this message translates to:
  /// **'Data (Firestore)'**
  String get admin_linkFirestore;

  /// No description provided for @admin_linkApis.
  ///
  /// In en, this message translates to:
  /// **'Enabled APIs (Google Cloud)'**
  String get admin_linkApis;

  /// No description provided for @admin_linkOauth.
  ///
  /// In en, this message translates to:
  /// **'OAuth client, API keys'**
  String get admin_linkOauth;

  /// No description provided for @admin_linkUsage.
  ///
  /// In en, this message translates to:
  /// **'Usage and billing'**
  String get admin_linkUsage;

  /// No description provided for @admin_linkDigest.
  ///
  /// In en, this message translates to:
  /// **'Daily digest issues (GitHub)'**
  String get admin_linkDigest;

  /// No description provided for @admin_linkActions.
  ///
  /// In en, this message translates to:
  /// **'Workflow runs (GitHub Actions)'**
  String get admin_linkActions;

  /// No description provided for @drive_p_rateLimited.
  ///
  /// In en, this message translates to:
  /// **'Google is limiting requests right now. Wait a minute and pick again.'**
  String get drive_p_rateLimited;

  /// No description provided for @drive_overBudget.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped to stay under {limit} per import. Import the rest in another round.'**
  String drive_overBudget(int count, String limit);

  /// No description provided for @drive_fix_pickAgain.
  ///
  /// In en, this message translates to:
  /// **'Pick again'**
  String get drive_fix_pickAgain;

  /// No description provided for @taxo_kindTitle.
  ///
  /// In en, this message translates to:
  /// **'What do you label?'**
  String get taxo_kindTitle;

  /// No description provided for @taxo_classesTitle.
  ///
  /// In en, this message translates to:
  /// **'Classes per label'**
  String get taxo_classesTitle;

  /// No description provided for @taxo_group_item.
  ///
  /// In en, this message translates to:
  /// **'Whole data'**
  String get taxo_group_item;

  /// No description provided for @taxo_group_region.
  ///
  /// In en, this message translates to:
  /// **'Areas in images'**
  String get taxo_group_region;

  /// No description provided for @taxo_group_span.
  ///
  /// In en, this message translates to:
  /// **'Ranges'**
  String get taxo_group_span;

  /// No description provided for @taxo_kind_item.
  ///
  /// In en, this message translates to:
  /// **'Classify each item'**
  String get taxo_kind_item;

  /// No description provided for @taxo_kind_item_desc.
  ///
  /// In en, this message translates to:
  /// **'Give each file (image, text, series) a class.'**
  String get taxo_kind_item_desc;

  /// No description provided for @taxo_kind_pair.
  ///
  /// In en, this message translates to:
  /// **'Compare pairs'**
  String get taxo_kind_pair;

  /// No description provided for @taxo_kind_pair_desc.
  ///
  /// In en, this message translates to:
  /// **'Label how two items relate.'**
  String get taxo_kind_pair_desc;

  /// No description provided for @taxo_kind_mask.
  ///
  /// In en, this message translates to:
  /// **'Paint areas'**
  String get taxo_kind_mask;

  /// No description provided for @taxo_kind_mask_desc.
  ///
  /// In en, this message translates to:
  /// **'Paint pixels on a grid (segmentation).'**
  String get taxo_kind_mask_desc;

  /// No description provided for @taxo_kind_box.
  ///
  /// In en, this message translates to:
  /// **'Boxes'**
  String get taxo_kind_box;

  /// No description provided for @taxo_kind_box_desc.
  ///
  /// In en, this message translates to:
  /// **'Draw boxes around objects (detection).'**
  String get taxo_kind_box_desc;

  /// No description provided for @taxo_kind_polygon.
  ///
  /// In en, this message translates to:
  /// **'Polygons'**
  String get taxo_kind_polygon;

  /// No description provided for @taxo_kind_polygon_desc.
  ///
  /// In en, this message translates to:
  /// **'Outline objects (instance segmentation).'**
  String get taxo_kind_polygon_desc;

  /// No description provided for @taxo_kind_point.
  ///
  /// In en, this message translates to:
  /// **'Keypoints'**
  String get taxo_kind_point;

  /// No description provided for @taxo_kind_point_desc.
  ///
  /// In en, this message translates to:
  /// **'Place named points such as joints.'**
  String get taxo_kind_point_desc;

  /// No description provided for @taxo_kind_textSpan.
  ///
  /// In en, this message translates to:
  /// **'Text ranges'**
  String get taxo_kind_textSpan;

  /// No description provided for @taxo_kind_textSpan_desc.
  ///
  /// In en, this message translates to:
  /// **'Select words in documents (NER, PII…).'**
  String get taxo_kind_textSpan_desc;

  /// No description provided for @taxo_kind_timeSpan.
  ///
  /// In en, this message translates to:
  /// **'Time ranges'**
  String get taxo_kind_timeSpan;

  /// No description provided for @taxo_kind_timeSpan_desc.
  ///
  /// In en, this message translates to:
  /// **'Select a start–end range in a time series (events, anomalies).'**
  String get taxo_kind_timeSpan_desc;

  /// No description provided for @taxo_classes_exclusive.
  ///
  /// In en, this message translates to:
  /// **'Pick one'**
  String get taxo_classes_exclusive;

  /// No description provided for @taxo_classes_multiLabel.
  ///
  /// In en, this message translates to:
  /// **'Pick many'**
  String get taxo_classes_multiLabel;

  /// No description provided for @taxo_classes_binary.
  ///
  /// In en, this message translates to:
  /// **'Present / absent'**
  String get taxo_classes_binary;

  /// No description provided for @taxo_classes_exclusive_hint.
  ///
  /// In en, this message translates to:
  /// **'Exactly one class per label.'**
  String get taxo_classes_exclusive_hint;

  /// No description provided for @taxo_classes_multiLabel_hint.
  ///
  /// In en, this message translates to:
  /// **'Any number of classes at once.'**
  String get taxo_classes_multiLabel_hint;

  /// No description provided for @taxo_classes_binary_hint.
  ///
  /// In en, this message translates to:
  /// **'One class; mark where it is (binary).'**
  String get taxo_classes_binary_hint;

  /// No description provided for @taxo_fixed_attrs.
  ///
  /// In en, this message translates to:
  /// **'One class per mark, plus optional tags.'**
  String get taxo_fixed_attrs;

  /// No description provided for @taxo_fixed.
  ///
  /// In en, this message translates to:
  /// **'One class per label.'**
  String get taxo_fixed;

  /// No description provided for @mode_timeSeriesSpan.
  ///
  /// In en, this message translates to:
  /// **'Time ranges'**
  String get mode_timeSeriesSpan;

  /// No description provided for @mode_desc_timeSeriesSpan.
  ///
  /// In en, this message translates to:
  /// **'Drag across a .csv series to mark ranges (events, anomalies, activities) with a class.'**
  String get mode_desc_timeSeriesSpan;

  /// No description provided for @timeSpan_notSeries.
  ///
  /// In en, this message translates to:
  /// **'This item is not a time series. Time-range labeling works with .csv files.'**
  String get timeSpan_notSeries;

  /// No description provided for @timeSpan_hint.
  ///
  /// In en, this message translates to:
  /// **'Drag across the chart to mark a range with the selected class (1–9 picks a class). Click a range to select it; click another class to change it or press Delete to remove it.'**
  String get timeSpan_hint;

  /// No description provided for @timeSpan_inputHintTouch.
  ///
  /// In en, this message translates to:
  /// **'Drag across the chart to mark a range. Tap a range to select it.'**
  String get timeSpan_inputHintTouch;

  /// No description provided for @timeSpan_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete range'**
  String get timeSpan_delete;

  /// No description provided for @timeSpan_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear ranges'**
  String get timeSpan_clear;

  /// No description provided for @timeSpan_clearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove every range on this item?'**
  String get timeSpan_clearConfirm;

  /// No description provided for @timeSpan_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No ranges yet} =1{1 range} other{{count} ranges}}'**
  String timeSpan_count(int count);

  /// No description provided for @timeSpan_samples.
  ///
  /// In en, this message translates to:
  /// **'{count} samples'**
  String timeSpan_samples(int count);

  /// No description provided for @timeSpan_zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get timeSpan_zoomIn;

  /// No description provided for @timeSpan_zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get timeSpan_zoomOut;

  /// No description provided for @timeSpan_zoomFit.
  ///
  /// In en, this message translates to:
  /// **'Show whole series'**
  String get timeSpan_zoomFit;

  /// No description provided for @timeSpan_zoomHintDesktop.
  ///
  /// In en, this message translates to:
  /// **'Wheel: zoom, Shift+wheel, sideways scroll or wheel-drag: move, pinch on a trackpad'**
  String get timeSpan_zoomHintDesktop;

  /// No description provided for @timeSpan_zoomHintTouch.
  ///
  /// In en, this message translates to:
  /// **'Two fingers: zoom and move'**
  String get timeSpan_zoomHintTouch;

  /// No description provided for @timeSpan_overview.
  ///
  /// In en, this message translates to:
  /// **'Whole series — drag to move the view'**
  String get timeSpan_overview;

  /// No description provided for @tags_title.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags_title;

  /// No description provided for @tags_selectMark.
  ///
  /// In en, this message translates to:
  /// **'Tags — select a mark to tag it'**
  String get tags_selectMark;

  /// No description provided for @tags_sectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags (optional)'**
  String get tags_sectionTitle;

  /// No description provided for @tags_sectionHint.
  ///
  /// In en, this message translates to:
  /// **'Extra yes/no attributes for each mark, e.g. occluded, truncated, uncertain. A mark has one class and any number of tags.'**
  String get tags_sectionHint;

  /// No description provided for @tags_inputHint.
  ///
  /// In en, this message translates to:
  /// **'Add tags (comma or Enter)'**
  String get tags_inputHint;

  /// No description provided for @tags_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove tag {name}'**
  String tags_remove(String name);

  /// No description provided for @quality_title.
  ///
  /// In en, this message translates to:
  /// **'Collaboration quality'**
  String get quality_title;

  /// No description provided for @quality_noConflicts.
  ///
  /// In en, this message translates to:
  /// **'No disagreements recorded.'**
  String get quality_noConflicts;

  /// No description provided for @quality_conflictAgreement.
  ///
  /// In en, this message translates to:
  /// **'{count} disagreements, average agreement {percent}'**
  String quality_conflictAgreement(int count, String percent);

  /// No description provided for @quality_member.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get quality_member;

  /// No description provided for @quality_labels.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get quality_labels;

  /// No description provided for @quality_approval.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get quality_approval;

  /// No description provided for @quality_approvalHint.
  ///
  /// In en, this message translates to:
  /// **'Share of this member\'s reviewed labels that were approved'**
  String get quality_approvalHint;

  /// No description provided for @quality_needsFix.
  ///
  /// In en, this message translates to:
  /// **'Needs fix'**
  String get quality_needsFix;

  /// No description provided for @quality_reviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get quality_reviews;

  /// No description provided for @quality_conflicts.
  ///
  /// In en, this message translates to:
  /// **'Disagreements'**
  String get quality_conflicts;

  /// No description provided for @quality_agreementHint.
  ///
  /// In en, this message translates to:
  /// **'Disagreements this member was part of, and how close the candidate labels were on average (100% = same)'**
  String get quality_agreementHint;

  /// No description provided for @quality_me.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get quality_me;

  /// No description provided for @quality_unknown.
  ///
  /// In en, this message translates to:
  /// **'(unknown)'**
  String get quality_unknown;

  /// No description provided for @collab_roleReviewer.
  ///
  /// In en, this message translates to:
  /// **'Reviewer'**
  String get collab_roleReviewer;

  /// No description provided for @collab_reviewerNote.
  ///
  /// In en, this message translates to:
  /// **'You\'re a reviewer: you can label and decide items where members disagreed.'**
  String get collab_reviewerNote;

  /// No description provided for @collab_disputeNote.
  ///
  /// In en, this message translates to:
  /// **'When members label the same item differently, the value that reached the server first is kept and the item waits for review. You or a reviewer decide it on the review screen.'**
  String get collab_disputeNote;

  /// No description provided for @dispute_title.
  ///
  /// In en, this message translates to:
  /// **'Disagreement'**
  String get dispute_title;

  /// No description provided for @dispute_someone.
  ///
  /// In en, this message translates to:
  /// **'Another member'**
  String get dispute_someone;

  /// No description provided for @dispute_openBody.
  ///
  /// In en, this message translates to:
  /// **'Labeled differently by {names}, awaiting review'**
  String dispute_openBody(String names);

  /// No description provided for @dispute_serverKept.
  ///
  /// In en, this message translates to:
  /// **'The value that reached the server first is kept until it\'s decided.'**
  String get dispute_serverKept;

  /// No description provided for @dispute_review.
  ///
  /// In en, this message translates to:
  /// **'Compare & decide'**
  String get dispute_review;

  /// No description provided for @dispute_view.
  ///
  /// In en, this message translates to:
  /// **'View candidates'**
  String get dispute_view;

  /// No description provided for @dispute_intro.
  ///
  /// In en, this message translates to:
  /// **'Each member\'s label is shown below. Pick one to decide; the decision and your note are shared with everyone.'**
  String get dispute_intro;

  /// No description provided for @dispute_pick.
  ///
  /// In en, this message translates to:
  /// **'Use this'**
  String get dispute_pick;

  /// No description provided for @dispute_acceptCurrent.
  ///
  /// In en, this message translates to:
  /// **'Decide with current'**
  String get dispute_acceptCurrent;

  /// No description provided for @dispute_current.
  ///
  /// In en, this message translates to:
  /// **'Current value on this device'**
  String get dispute_current;

  /// No description provided for @dispute_noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get dispute_noteLabel;

  /// No description provided for @dispute_noteHint.
  ///
  /// In en, this message translates to:
  /// **'Visible to all members'**
  String get dispute_noteHint;

  /// No description provided for @dispute_customHint.
  ///
  /// In en, this message translates to:
  /// **'To decide with your own fix, edit the label on the labeling screen, then choose “Decide with current”.'**
  String get dispute_customHint;

  /// No description provided for @dispute_onlyResolvers.
  ///
  /// In en, this message translates to:
  /// **'The owner or a reviewer can decide this.'**
  String get dispute_onlyResolvers;

  /// No description provided for @dispute_resolved.
  ///
  /// In en, this message translates to:
  /// **'Decision saved'**
  String get dispute_resolved;

  /// No description provided for @dispute_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the decision: {error}'**
  String dispute_failed(String error);

  /// No description provided for @dispute_resolvedBy.
  ///
  /// In en, this message translates to:
  /// **'Decided by {name}'**
  String dispute_resolvedBy(String name);

  /// No description provided for @dispute_chose.
  ///
  /// In en, this message translates to:
  /// **'Chose {name}\'s label'**
  String dispute_chose(String name);

  /// No description provided for @dispute_choseCustom.
  ///
  /// In en, this message translates to:
  /// **'Chose an edited label'**
  String get dispute_choseCustom;

  /// No description provided for @dispute_note.
  ///
  /// In en, this message translates to:
  /// **'Note: {note}'**
  String dispute_note(String note);

  /// No description provided for @dispute_dismiss.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get dispute_dismiss;

  /// No description provided for @dispute_marks.
  ///
  /// In en, this message translates to:
  /// **'{count} marks'**
  String dispute_marks(int count);

  /// No description provided for @dispute_noPreview.
  ///
  /// In en, this message translates to:
  /// **'No preview — open it on the labeling screen'**
  String get dispute_noPreview;

  /// No description provided for @review_disputed.
  ///
  /// In en, this message translates to:
  /// **'Disputed'**
  String get review_disputed;

  /// No description provided for @export_excludeDisputed.
  ///
  /// In en, this message translates to:
  /// **'Leave out {count} disputed items'**
  String export_excludeDisputed(int count);

  /// No description provided for @export_excludeDisputedHint.
  ///
  /// In en, this message translates to:
  /// **'Items members disagree on stay out until they\'re decided.'**
  String get export_excludeDisputedHint;

  /// No description provided for @collab_doubleCheck.
  ///
  /// In en, this message translates to:
  /// **'Blind double labeling'**
  String get collab_doubleCheck;

  /// No description provided for @collab_doubleCheckHint.
  ///
  /// In en, this message translates to:
  /// **'This share of items is labeled by two members who can\'t see each other\'s label. Matches are recorded as agreement; differences wait for review. It gives a true agreement score (κ).'**
  String get collab_doubleCheckHint;

  /// No description provided for @collab_doubleCheckOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get collab_doubleCheckOff;

  /// No description provided for @collab_doubleCheckOn.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of items are labeled twice, blind: another member\'s label stays hidden until you label it.'**
  String collab_doubleCheckOn(int percent);

  /// No description provided for @dispute_checkOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Double labeling differs from {names}, awaiting review'**
  String dispute_checkOpenBody(String names);

  /// No description provided for @quality_doubleCheck.
  ///
  /// In en, this message translates to:
  /// **'Blind double labeling: {count}, agreement {percent}, κ {kappa}'**
  String quality_doubleCheck(int count, String percent, String kappa);

  /// No description provided for @quality_kappaHint.
  ///
  /// In en, this message translates to:
  /// **'κ (Cohen\'s kappa) is agreement beyond chance: 1 = perfect, 0 = no better than chance. Shown for single-choice classification.'**
  String get quality_kappaHint;

  /// No description provided for @collab_assign.
  ///
  /// In en, this message translates to:
  /// **'Item assignment'**
  String get collab_assign;

  /// No description provided for @collab_assignHint.
  ///
  /// In en, this message translates to:
  /// **'Split items among the chosen members. Double-check samples go to the next member too. Assignment is a guide; anyone who can edit may still label any item.'**
  String get collab_assignHint;

  /// No description provided for @collab_assignOn.
  ///
  /// In en, this message translates to:
  /// **'Items are assigned. Use the \"Mine\" filter in the item list to see yours.'**
  String get collab_assignOn;

  /// No description provided for @collab_assignedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} assigned'**
  String collab_assignedCount(int count);

  /// No description provided for @itemBrowser_mine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get itemBrowser_mine;

  /// No description provided for @quality_assigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned'**
  String get quality_assigned;

  /// No description provided for @quality_assignedHint.
  ///
  /// In en, this message translates to:
  /// **'Labeled / assigned items under item assignment'**
  String get quality_assignedHint;

  /// No description provided for @agent_setupTitle.
  ///
  /// In en, this message translates to:
  /// **'All apps at once'**
  String get agent_setupTitle;

  /// No description provided for @agent_setupDesc.
  ///
  /// In en, this message translates to:
  /// **'Finds Claude, Claude Code, Cursor, VS Code and Codex on this computer and adds zae-labeler to each.'**
  String get agent_setupDesc;

  /// No description provided for @agent_setupNote.
  ///
  /// In en, this message translates to:
  /// **'When it finishes, quit and reopen the agent app. A browser page can\'t look at the apps on your computer, so this one command does the scan.'**
  String get agent_setupNote;

  /// No description provided for @agent_manualTitle.
  ///
  /// In en, this message translates to:
  /// **'Claude Code, Codex, other apps (terminal)'**
  String get agent_manualTitle;

  /// No description provided for @agent_claudeDesktopPart.
  ///
  /// In en, this message translates to:
  /// **'Claude desktop app'**
  String get agent_claudeDesktopPart;

  /// No description provided for @agent_claudeCodePart.
  ///
  /// In en, this message translates to:
  /// **'Claude Code (terminal, desktop app\'s Code tab)'**
  String get agent_claudeCodePart;

  /// No description provided for @agent_copilotDesc.
  ///
  /// In en, this message translates to:
  /// **'In VS Code, the GitHub Copilot chat in Agent mode uses these tools.'**
  String get agent_copilotDesc;

  /// No description provided for @agent_troubleTitle.
  ///
  /// In en, this message translates to:
  /// **'Not connecting?'**
  String get agent_troubleTitle;

  /// No description provided for @agent_trouble1.
  ///
  /// In en, this message translates to:
  /// **'Quit the agent app completely (also from the tray/menu bar) and reopen it. The helper starts with the app.'**
  String get agent_trouble1;

  /// No description provided for @agent_trouble2.
  ///
  /// In en, this message translates to:
  /// **'In Claude, check Settings → Extensions that zae-labeler is on, then start a new chat.'**
  String get agent_trouble2;

  /// No description provided for @sync_permissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Some shared projects couldn\'t be synced because access changed. Your labels are safe on this device.'**
  String get sync_permissionDenied;

  /// No description provided for @agent_addTitle.
  ///
  /// In en, this message translates to:
  /// **'1. Add zae-labeler to your agent app'**
  String get agent_addTitle;

  /// No description provided for @agent_addDesc.
  ///
  /// In en, this message translates to:
  /// **'Press the button for the app you use and confirm in the app. If it doesn\'t connect, quit and reopen the app.'**
  String get agent_addDesc;

  /// No description provided for @agent_addClaudeHint.
  ///
  /// In en, this message translates to:
  /// **'Open the file, then Install. No Node.js needed.'**
  String get agent_addClaudeHint;

  /// No description provided for @agent_addAppHint.
  ///
  /// In en, this message translates to:
  /// **'Cursor opens. Press Install.'**
  String get agent_addAppHint;

  /// No description provided for @agent_addCopilotHint.
  ///
  /// In en, this message translates to:
  /// **'For GitHub Copilot. VS Code opens.'**
  String get agent_addCopilotHint;

  /// No description provided for @agent_manualDesc.
  ///
  /// In en, this message translates to:
  /// **'For terminal tools, or to add every app on this computer at once.'**
  String get agent_manualDesc;

  /// No description provided for @agent_desktopTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect with one click'**
  String get agent_desktopTitle;

  /// No description provided for @agent_desktopDesc.
  ///
  /// In en, this message translates to:
  /// **'Finds Claude, Claude Code, Cursor, VS Code and Codex on this computer and adds zae-labeler to each. Original settings are kept as .bak.'**
  String get agent_desktopDesc;

  /// No description provided for @agent_desktopButton.
  ///
  /// In en, this message translates to:
  /// **'Find and connect agent apps'**
  String get agent_desktopButton;

  /// No description provided for @agent_desktopScanning.
  ///
  /// In en, this message translates to:
  /// **'Looking for apps…'**
  String get agent_desktopScanning;

  /// No description provided for @agent_desktopNoNode.
  ///
  /// In en, this message translates to:
  /// **'Node.js isn\'t installed, so only the Claude extension below works. Install Node.js 18 or later and try again to connect the other apps.'**
  String get agent_desktopNoNode;

  /// No description provided for @agent_desktopNone.
  ///
  /// In en, this message translates to:
  /// **'No agent apps found on this computer. Install one and try again.'**
  String get agent_desktopNone;

  /// No description provided for @agent_desktopRestart.
  ///
  /// In en, this message translates to:
  /// **'Quit and reopen the apps above to finish connecting.'**
  String get agent_desktopRestart;

  /// No description provided for @agent_resultAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get agent_resultAdded;

  /// No description provided for @agent_resultUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated (was already added)'**
  String get agent_resultUpdated;

  /// No description provided for @agent_resultFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change its settings file'**
  String get agent_resultFailed;

  /// No description provided for @agent_addEachTitle.
  ///
  /// In en, this message translates to:
  /// **'Or add to one app'**
  String get agent_addEachTitle;

  /// No description provided for @agent_otherTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your other apps too'**
  String get agent_otherTitle;

  /// No description provided for @agent_otherDesc.
  ///
  /// In en, this message translates to:
  /// **'Finds Claude Code, Cursor, VS Code and Codex on this computer and adds zae-labeler to each. Original settings are kept as .bak.'**
  String get agent_otherDesc;

  /// No description provided for @agent_otherButton.
  ///
  /// In en, this message translates to:
  /// **'Find and connect other apps'**
  String get agent_otherButton;

  /// No description provided for @agent_setupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the helper. Update the agent app\'s zae-labeler (add it again) and try again.'**
  String get agent_setupFailed;

  /// No description provided for @agent_useNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask your agent'**
  String get agent_useNowTitle;

  /// No description provided for @agent_addEachDesc.
  ///
  /// In en, this message translates to:
  /// **'Claude extension or Cursor / VS Code buttons.'**
  String get agent_addEachDesc;

  /// No description provided for @agent_addDescWeb.
  ///
  /// In en, this message translates to:
  /// **'Press the button for the app you use and confirm in the app. Once one app is connected, you can add the rest here with one button.'**
  String get agent_addDescWeb;

  /// No description provided for @agent_noAgentHint.
  ///
  /// In en, this message translates to:
  /// **'No agent app? You can also label with your own API key: Review → AI auto-labeling (✨).'**
  String get agent_noAgentHint;

  /// No description provided for @agent_resultExtension.
  ///
  /// In en, this message translates to:
  /// **'Connected through the Claude extension'**
  String get agent_resultExtension;

  /// No description provided for @agent_trouble3.
  ///
  /// In en, this message translates to:
  /// **'Use Chrome or Edge if you can. Cursor, VS Code, Claude Code and Codex also need Node.js 18 or later.'**
  String get agent_trouble3;

  /// No description provided for @agent_restartApps.
  ///
  /// In en, this message translates to:
  /// **'Quit and reopen {apps} to finish connecting.'**
  String agent_restartApps(String apps);

  /// No description provided for @agent_pressedHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm in the app. This turns green once connected.'**
  String get agent_pressedHint;

  /// No description provided for @agent_stepPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow in the browser'**
  String get agent_stepPermission;

  /// No description provided for @agent_stepPermissionDone.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get agent_stepPermissionDone;

  /// No description provided for @agent_stepPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Blocked — allow it to continue'**
  String get agent_stepPermissionDenied;

  /// No description provided for @agent_permissionDeniedHow.
  ///
  /// In en, this message translates to:
  /// **'Click the icon left of the address bar → Site settings → set \"Local network access\" to Allow, then come back.'**
  String get agent_permissionDeniedHow;

  /// No description provided for @agent_checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get agent_checkAgain;

  /// No description provided for @agent_stepAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to your agent app'**
  String get agent_stepAdd;

  /// No description provided for @agent_stepAddTodo.
  ///
  /// In en, this message translates to:
  /// **'Press the button for the app you use'**
  String get agent_stepAddTodo;

  /// No description provided for @agent_stepAddPressed.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to confirm in the app'**
  String get agent_stepAddPressed;

  /// No description provided for @agent_stepAddDone.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get agent_stepAddDone;

  /// No description provided for @agent_stepConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect to the app'**
  String get agent_stepConnect;

  /// No description provided for @agent_stepConnectWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the agent app…'**
  String get agent_stepConnectWaiting;

  /// No description provided for @agent_stepAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask your agent'**
  String get agent_stepAsk;

  /// No description provided for @agent_stepAskTodo.
  ///
  /// In en, this message translates to:
  /// **'Paste this into your agent'**
  String get agent_stepAskTodo;

  /// No description provided for @agent_stepAskDone.
  ///
  /// In en, this message translates to:
  /// **'Your agent is working'**
  String get agent_stepAskDone;

  /// No description provided for @agent_allDone.
  ///
  /// In en, this message translates to:
  /// **'All set'**
  String get agent_allDone;

  /// No description provided for @agent_stepPermissionAsk.
  ///
  /// In en, this message translates to:
  /// **'Press Allow when the browser asks'**
  String get agent_stepPermissionAsk;

  /// No description provided for @splash_featClassify.
  ///
  /// In en, this message translates to:
  /// **'Classify items'**
  String get splash_featClassify;

  /// No description provided for @splash_featBox.
  ///
  /// In en, this message translates to:
  /// **'Draw boxes'**
  String get splash_featBox;

  /// No description provided for @splash_featSeg.
  ///
  /// In en, this message translates to:
  /// **'Paint areas'**
  String get splash_featSeg;

  /// No description provided for @splash_featAgent.
  ///
  /// In en, this message translates to:
  /// **'AI auto-labeling'**
  String get splash_featAgent;

  /// No description provided for @splash_or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get splash_or;

  /// No description provided for @splash_subline.
  ///
  /// In en, this message translates to:
  /// **'Your data never leaves your device.'**
  String get splash_subline;

  /// No description provided for @splash_featPolygon.
  ///
  /// In en, this message translates to:
  /// **'Polygon outlines'**
  String get splash_featPolygon;

  /// No description provided for @splash_featKeypoint.
  ///
  /// In en, this message translates to:
  /// **'Place keypoints'**
  String get splash_featKeypoint;

  /// No description provided for @splash_featTimeseries.
  ///
  /// In en, this message translates to:
  /// **'Text & time ranges'**
  String get splash_featTimeseries;

  /// No description provided for @splash_featCollab.
  ///
  /// In en, this message translates to:
  /// **'Label together'**
  String get splash_featCollab;

  /// No description provided for @splash_featReview.
  ///
  /// In en, this message translates to:
  /// **'Review & compare'**
  String get splash_featReview;

  /// No description provided for @splash_featExport.
  ///
  /// In en, this message translates to:
  /// **'Export to COCO & YOLO'**
  String get splash_featExport;

  /// No description provided for @common_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get common_clear;

  /// No description provided for @projectList_statProjects.
  ///
  /// In en, this message translates to:
  /// **'projects'**
  String get projectList_statProjects;

  /// No description provided for @projectList_statActive.
  ///
  /// In en, this message translates to:
  /// **'in progress'**
  String get projectList_statActive;

  /// No description provided for @projectList_statDone.
  ///
  /// In en, this message translates to:
  /// **'labeled ({percent}%)'**
  String projectList_statDone(int percent);

  /// No description provided for @data_acceptsTitle.
  ///
  /// In en, this message translates to:
  /// **'Data {kind} can open'**
  String data_acceptsTitle(String kind);

  /// No description provided for @data_skippedByFormat.
  ///
  /// In en, this message translates to:
  /// **'Skipped {count} files that {kind} can\'t open.'**
  String data_skippedByFormat(int count, String kind);

  /// No description provided for @data_incompatible.
  ///
  /// In en, this message translates to:
  /// **'{count} items can\'t be opened in {kind}.'**
  String data_incompatible(int count, String kind);

  /// No description provided for @data_removeIncompatible.
  ///
  /// In en, this message translates to:
  /// **'Remove them'**
  String get data_removeIncompatible;

  /// No description provided for @data_removedIncompatible.
  ///
  /// In en, this message translates to:
  /// **'Removed {count} items.'**
  String data_removedIncompatible(int count);

  /// No description provided for @data_incompatibleRow.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be opened in this labeling type'**
  String get data_incompatibleRow;

  /// No description provided for @labeling_incompatibleTitle.
  ///
  /// In en, this message translates to:
  /// **'{kind} can\'t open this file'**
  String labeling_incompatibleTitle(String kind);

  /// No description provided for @labeling_incompatibleBody.
  ///
  /// In en, this message translates to:
  /// **'{type} files can\'t be labeled here. Remove them in project settings, or skip to the next item.'**
  String labeling_incompatibleBody(String type);

  /// No description provided for @keypoint_pointsTitle.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get keypoint_pointsTitle;

  /// No description provided for @segmentation_toolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get segmentation_toolsTitle;

  /// No description provided for @status_aiDraft.
  ///
  /// In en, this message translates to:
  /// **'AI suggestion'**
  String get status_aiDraft;

  /// No description provided for @labeling_aiDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggested by {agent}'**
  String labeling_aiDraftTitle(String agent);

  /// No description provided for @labeling_aiDraftBody.
  ///
  /// In en, this message translates to:
  /// **'Check it. If it\'s right, confirm; if not, fix it and then confirm.'**
  String get labeling_aiDraftBody;

  /// No description provided for @labeling_aiDraftEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get labeling_aiDraftEdited;

  /// No description provided for @labeling_aiConfirmNext.
  ///
  /// In en, this message translates to:
  /// **'Confirm & next'**
  String get labeling_aiConfirmNext;

  /// No description provided for @review_aiAccuracy.
  ///
  /// In en, this message translates to:
  /// **'AI suggestion accuracy'**
  String get review_aiAccuracy;

  /// No description provided for @review_aiAcceptRate.
  ///
  /// In en, this message translates to:
  /// **'{percent}% kept as is ({count} confirmed)'**
  String review_aiAcceptRate(int percent, int count);

  /// No description provided for @review_aiNoneConfirmed.
  ///
  /// In en, this message translates to:
  /// **'None confirmed yet'**
  String get review_aiNoneConfirmed;

  /// No description provided for @review_aiAsIs.
  ///
  /// In en, this message translates to:
  /// **'Kept as is'**
  String get review_aiAsIs;

  /// No description provided for @review_aiEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited by a person'**
  String get review_aiEdited;

  /// No description provided for @review_aiPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get review_aiPending;

  /// No description provided for @agent_disconnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get agent_disconnectTitle;

  /// No description provided for @agent_disconnectDesc.
  ///
  /// In en, this message translates to:
  /// **'Removes zae-labeler from the agent apps on this computer (Claude, Cursor, VS Code, Codex) and turns off the connection here. Your agent subscriptions are not cancelled.'**
  String get agent_disconnectDesc;

  /// No description provided for @agent_disconnectButton.
  ///
  /// In en, this message translates to:
  /// **'Disconnect from agent apps'**
  String get agent_disconnectButton;

  /// No description provided for @agent_disconnectConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect your agents?'**
  String get agent_disconnectConfirmTitle;

  /// No description provided for @agent_disconnectConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Agents will no longer be able to read your projects or add labels. Your projects and labels stay, and you can connect again anytime.'**
  String get agent_disconnectConfirmBody;

  /// No description provided for @agent_disconnectConfirm.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get agent_disconnectConfirm;

  /// No description provided for @agent_disconnectManual.
  ///
  /// In en, this message translates to:
  /// **'The browser can\'t change app settings without the helper. Run this in a terminal, or delete \"zae-labeler\" from each app\'s MCP settings.'**
  String get agent_disconnectManual;

  /// No description provided for @agent_disconnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the helper. Try the command below.'**
  String get agent_disconnectFailed;

  /// No description provided for @agent_disconnectNone.
  ///
  /// In en, this message translates to:
  /// **'No agent app on this computer was connected.'**
  String get agent_disconnectNone;

  /// No description provided for @agent_disconnectRestart.
  ///
  /// In en, this message translates to:
  /// **'Quit and reopen {apps} to finish disconnecting.'**
  String agent_disconnectRestart(String apps);

  /// No description provided for @agent_resultRemoved.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get agent_resultRemoved;

  /// No description provided for @agent_resultNotRegistered.
  ///
  /// In en, this message translates to:
  /// **'Was not connected'**
  String get agent_resultNotRegistered;

  /// No description provided for @agent_resultRemoveExtension.
  ///
  /// In en, this message translates to:
  /// **'Remove it in Claude: Settings → Extensions → zae-labeler'**
  String get agent_resultRemoveExtension;

  /// No description provided for @collabSetup_shareRequested.
  ///
  /// In en, this message translates to:
  /// **'Saved your Google account ({email}). You can download once the owner opens the app and shares the folder.'**
  String collabSetup_shareRequested(String email);

  /// No description provided for @collabSetup_sharedMembers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Shared the Drive folder with 1 member} other{Shared the Drive folder with {count} members}}'**
  String collabSetup_sharedMembers(int count);

  /// No description provided for @collabSetup_shareMembers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Share with 1 member} other{Share with {count} members}}'**
  String collabSetup_shareMembers(int count);

  /// No description provided for @collabSetup_shareMembersHint.
  ///
  /// In en, this message translates to:
  /// **'Members who connected Google Drive are waiting. They get view access to your project folder.'**
  String get collabSetup_shareMembersHint;

  /// No description provided for @collabSetup_ownerUploads.
  ///
  /// In en, this message translates to:
  /// **'The owner uploads data files to their Google Drive and shares them.'**
  String get collabSetup_ownerUploads;

  /// No description provided for @collabSetup_memberDriveHint.
  ///
  /// In en, this message translates to:
  /// **'You\'ll connect your Google account to download. The first time, select all files in the Drive window (the app only reads files you pick).'**
  String get collabSetup_memberDriveHint;

  /// No description provided for @collabSetup_driveWebOnly.
  ///
  /// In en, this message translates to:
  /// **'Data files are shared through Google Drive on the web. Here, link the same files yourself.'**
  String get collabSetup_driveWebOnly;

  /// No description provided for @collabSetup_linkShare.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can download'**
  String get collabSetup_linkShare;

  /// No description provided for @collabSetup_linkShareHint.
  ///
  /// In en, this message translates to:
  /// **'Members download without signing in to Google. Anyone who knows the folder link can view the files.'**
  String get collabSetup_linkShareHint;

  /// No description provided for @collabSetup_driveUsage.
  ///
  /// In en, this message translates to:
  /// **'{size} stored in the owner\'s Google Drive'**
  String collabSetup_driveUsage(String size);

  /// No description provided for @drive_p_quotaExceeded.
  ///
  /// In en, this message translates to:
  /// **'Your Google Drive storage is full.'**
  String get drive_p_quotaExceeded;

  /// No description provided for @driveBackup_title.
  ///
  /// In en, this message translates to:
  /// **'Google Drive backup'**
  String get driveBackup_title;

  /// No description provided for @driveBackup_intro.
  ///
  /// In en, this message translates to:
  /// **'Keep this project\'s data files in the \'ZAE Labeler\' folder of your Google Drive and download them on your other devices.'**
  String get driveBackup_intro;

  /// No description provided for @driveBackup_connect.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive'**
  String get driveBackup_connect;

  /// No description provided for @driveBackup_status.
  ///
  /// In en, this message translates to:
  /// **'This device {here}, Drive {drive}, total {total}'**
  String driveBackup_status(int here, int drive, int total);

  /// No description provided for @driveBackup_upload.
  ///
  /// In en, this message translates to:
  /// **'Upload to Drive ({count})'**
  String driveBackup_upload(int count);

  /// No description provided for @driveBackup_download.
  ///
  /// In en, this message translates to:
  /// **'Download here ({count})'**
  String driveBackup_download(int count);

  /// No description provided for @driveBackup_synced.
  ///
  /// In en, this message translates to:
  /// **'Everything is in sync.'**
  String get driveBackup_synced;

  /// No description provided for @driveBackup_missing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item is neither on this device nor in Drive.} other{{count} items are neither on this device nor in Drive.}}'**
  String driveBackup_missing(int count);

  /// No description provided for @driveBackup_webOnly.
  ///
  /// In en, this message translates to:
  /// **'Google Drive backup is available on the web.'**
  String get driveBackup_webOnly;

  /// No description provided for @projectTile_drive.
  ///
  /// In en, this message translates to:
  /// **'Google Drive backup'**
  String get projectTile_drive;

  /// No description provided for @projectTile_driveHint.
  ///
  /// In en, this message translates to:
  /// **'Move data files between your devices'**
  String get projectTile_driveHint;

  /// No description provided for @fmt_vocXml.
  ///
  /// In en, this message translates to:
  /// **'Pascal VOC XML'**
  String get fmt_vocXml;

  /// No description provided for @fmt_vocXml_desc.
  ///
  /// In en, this message translates to:
  /// **'One XML per image in Annotations/ (pixel boxes). Works with TensorFlow, MMDetection and most detection tools.'**
  String get fmt_vocXml_desc;

  /// No description provided for @fmt_conll.
  ///
  /// In en, this message translates to:
  /// **'CoNLL (BIO)'**
  String get fmt_conll;

  /// No description provided for @fmt_conll_desc.
  ///
  /// In en, this message translates to:
  /// **'One token per line with a B-/I-/O tag, blank line between sentences. For NER training.'**
  String get fmt_conll_desc;

  /// No description provided for @fmt_labelStudio.
  ///
  /// In en, this message translates to:
  /// **'Label Studio JSON'**
  String get fmt_labelStudio;

  /// No description provided for @fmt_labelStudio_desc.
  ///
  /// In en, this message translates to:
  /// **'Task list Label Studio can import, to continue in another labeling tool.'**
  String get fmt_labelStudio_desc;

  /// No description provided for @fmt_huggingFace.
  ///
  /// In en, this message translates to:
  /// **'Hugging Face dataset'**
  String get fmt_huggingFace;

  /// No description provided for @fmt_huggingFace_desc.
  ///
  /// In en, this message translates to:
  /// **'Files + metadata.jsonl for datasets.load_dataset(\"imagefolder\"); tokens and ner_tags for text spans.'**
  String get fmt_huggingFace_desc;

  /// No description provided for @prediction_asConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Save as confirmed labels'**
  String get prediction_asConfirmed;

  /// No description provided for @predict_newClasses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class is new to this project} other{{count} classes are new to this project}}'**
  String predict_newClasses(int count);

  /// No description provided for @predict_addClasses.
  ///
  /// In en, this message translates to:
  /// **'Add them to the project classes'**
  String get predict_addClasses;

  /// No description provided for @predict_skipNewClass.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item using them will be skipped} other{{count} items using them will be skipped}}'**
  String predict_skipNewClass(int count);

  /// No description provided for @predict_confirmedKept.
  ///
  /// In en, this message translates to:
  /// **'Saved as regular labels (no AI-suggestion mark). Labels you approved are not changed.'**
  String get predict_confirmedKept;

  /// No description provided for @export_preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get export_preview;

  /// No description provided for @export_previewEmpty.
  ///
  /// In en, this message translates to:
  /// **'No labels yet — this is what an empty export looks like.'**
  String get export_previewEmpty;

  /// No description provided for @export_previewFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t build a preview.'**
  String get export_previewFailed;

  /// No description provided for @export_previewMoreFiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{and 1 more file} other{and {count} more files}}'**
  String export_previewMoreFiles(int count);

  /// No description provided for @common_showAllCount.
  ///
  /// In en, this message translates to:
  /// **'Show all ({count})'**
  String common_showAllCount(int count);

  /// No description provided for @common_collapse.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get common_collapse;

  /// No description provided for @projectImport_withLabels.
  ///
  /// In en, this message translates to:
  /// **'Imported {name} with {count} labels.'**
  String projectImport_withLabels(String name, int count);

  /// No description provided for @bbox_classForNew.
  ///
  /// In en, this message translates to:
  /// **'New box'**
  String get bbox_classForNew;

  /// No description provided for @bbox_classForSelected.
  ///
  /// In en, this message translates to:
  /// **'This box'**
  String get bbox_classForSelected;

  /// No description provided for @bbox_nextBox.
  ///
  /// In en, this message translates to:
  /// **'Next box (Tab)'**
  String get bbox_nextBox;

  /// No description provided for @bbox_duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get bbox_duplicate;

  /// No description provided for @bbox_zoomToBox.
  ///
  /// In en, this message translates to:
  /// **'Zoom to box'**
  String get bbox_zoomToBox;

  /// No description provided for @bbox_reviewDone.
  ///
  /// In en, this message translates to:
  /// **'You have gone through every box'**
  String get bbox_reviewDone;

  /// No description provided for @shortcut_nudgeBox.
  ///
  /// In en, this message translates to:
  /// **'Nudge the selected box (Shift: larger steps)'**
  String get shortcut_nudgeBox;

  /// No description provided for @shortcut_cycleBoxes.
  ///
  /// In en, this message translates to:
  /// **'Step through boxes, zoomed in'**
  String get shortcut_cycleBoxes;

  /// No description provided for @guide_title.
  ///
  /// In en, this message translates to:
  /// **'How to label'**
  String get guide_title;

  /// No description provided for @guide_open.
  ///
  /// In en, this message translates to:
  /// **'Show me how'**
  String get guide_open;

  /// No description provided for @guide_banner.
  ///
  /// In en, this message translates to:
  /// **'New to {kind} labeling? Take the one-minute tour'**
  String guide_banner(String kind);

  /// No description provided for @guide_next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get guide_next;

  /// No description provided for @guide_prev.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get guide_prev;

  /// No description provided for @guide_done.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get guide_done;

  /// No description provided for @guide_skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get guide_skip;

  /// No description provided for @guide_sampleClasses.
  ///
  /// In en, this message translates to:
  /// **'car,person,light'**
  String get guide_sampleClasses;

  /// No description provided for @guide_box1_t.
  ///
  /// In en, this message translates to:
  /// **'Drag to draw'**
  String get guide_box1_t;

  /// No description provided for @guide_box1_b.
  ///
  /// In en, this message translates to:
  /// **'Pick a class, then drag from one corner of the object to the opposite one.'**
  String get guide_box1_b;

  /// No description provided for @guide_box2_t.
  ///
  /// In en, this message translates to:
  /// **'Fix the class right away'**
  String get guide_box2_t;

  /// No description provided for @guide_box2_b.
  ///
  /// In en, this message translates to:
  /// **'Drew it with the wrong class? Tap the tag on that box and pick the right one.'**
  String get guide_box2_b;

  /// No description provided for @guide_box3_t.
  ///
  /// In en, this message translates to:
  /// **'Tap to select, then adjust'**
  String get guide_box3_t;

  /// No description provided for @guide_box3_b.
  ///
  /// In en, this message translates to:
  /// **'Tap a box for handles. Drag to resize or move; tap a chip to change its class.'**
  String get guide_box3_b;

  /// No description provided for @guide_box4_t.
  ///
  /// In en, this message translates to:
  /// **'Picking overlapping boxes'**
  String get guide_box4_t;

  /// No description provided for @guide_box4_b.
  ///
  /// In en, this message translates to:
  /// **'Tapping where boxes overlap selects the smallest one first. Tap the same spot again to cycle through them.'**
  String get guide_box4_b;

  /// No description provided for @guide_box5_t.
  ///
  /// In en, this message translates to:
  /// **'Check them one by one'**
  String get guide_box5_t;

  /// No description provided for @guide_box5_b.
  ///
  /// In en, this message translates to:
  /// **'“Next box” zooms into each box in turn — handy for checking AI suggestions or someone else’s work.'**
  String get guide_box5_b;

  /// No description provided for @guide_zoom_t.
  ///
  /// In en, this message translates to:
  /// **'Zoom in for precision'**
  String get guide_zoom_t;

  /// No description provided for @guide_zoom_bTouch.
  ///
  /// In en, this message translates to:
  /// **'Pinch with two fingers to zoom and pan. While you draw or resize, a magnifier shows what is under your finger. Long-press for the quick menu.'**
  String get guide_zoom_bTouch;

  /// No description provided for @guide_zoom_bDesktop.
  ///
  /// In en, this message translates to:
  /// **'Scroll to zoom and drag with the wheel pressed to pan (pinch on a trackpad). Right-click for the quick menu.'**
  String get guide_zoom_bDesktop;

  /// No description provided for @guide_nav_t.
  ///
  /// In en, this message translates to:
  /// **'On to the next item'**
  String get guide_nav_t;

  /// No description provided for @guide_nav_bTouch.
  ///
  /// In en, this message translates to:
  /// **'Use “Next” at the bottom. Tap the counter in the middle to open the full item list. Everything saves automatically.'**
  String get guide_nav_bTouch;

  /// No description provided for @guide_nav_bDesktop.
  ///
  /// In en, this message translates to:
  /// **'Use ← → to move and N for the next item without a label. Press ? for every shortcut. Everything saves automatically.'**
  String get guide_nav_bDesktop;

  /// No description provided for @guide_poly1_t.
  ///
  /// In en, this message translates to:
  /// **'Click points to outline'**
  String get guide_poly1_t;

  /// No description provided for @guide_poly1_b.
  ///
  /// In en, this message translates to:
  /// **'Tap along the outline of the object. Tap the first point again to close the shape.'**
  String get guide_poly1_b;

  /// No description provided for @guide_poly2_t.
  ///
  /// In en, this message translates to:
  /// **'Adjust points and shapes'**
  String get guide_poly2_t;

  /// No description provided for @guide_poly2_b.
  ///
  /// In en, this message translates to:
  /// **'Tap a shape to select it, then drag a point to move it, or drag inside to move the whole shape.'**
  String get guide_poly2_b;

  /// No description provided for @guide_point1_t.
  ///
  /// In en, this message translates to:
  /// **'Place named points in order'**
  String get guide_point1_t;

  /// No description provided for @guide_point1_b.
  ///
  /// In en, this message translates to:
  /// **'Pick a point name and tap the image. The next empty point is picked for you.'**
  String get guide_point1_b;

  /// No description provided for @guide_point2_t.
  ///
  /// In en, this message translates to:
  /// **'Move a point'**
  String get guide_point2_t;

  /// No description provided for @guide_point2_b.
  ///
  /// In en, this message translates to:
  /// **'Drag a placed point to move it. Points that are hidden can be marked as occluded.'**
  String get guide_point2_b;

  /// No description provided for @guide_mask1_t.
  ///
  /// In en, this message translates to:
  /// **'Paint with the brush'**
  String get guide_mask1_t;

  /// No description provided for @guide_mask1_b.
  ///
  /// In en, this message translates to:
  /// **'Pick a class and paint over the object. Use the eraser for any spill.'**
  String get guide_mask1_b;

  /// No description provided for @guide_mask2_t.
  ///
  /// In en, this message translates to:
  /// **'Fill and edge tracing'**
  String get guide_mask2_t;

  /// No description provided for @guide_mask2_b.
  ///
  /// In en, this message translates to:
  /// **'Fill paints the similar region you tap in one go. Edge tracing snaps to the boundary as you place points and fills the inside.'**
  String get guide_mask2_b;

  /// No description provided for @guide_cls1_t.
  ///
  /// In en, this message translates to:
  /// **'Pick a class'**
  String get guide_cls1_t;

  /// No description provided for @guide_cls1_b.
  ///
  /// In en, this message translates to:
  /// **'Tap the matching class and you move on to the next item (you can turn this off in settings).'**
  String get guide_cls1_b;

  /// No description provided for @guide_text1_t.
  ///
  /// In en, this message translates to:
  /// **'Drag across words'**
  String get guide_text1_t;

  /// No description provided for @guide_text1_b.
  ///
  /// In en, this message translates to:
  /// **'Drag across words in the text, then tap a class.'**
  String get guide_text1_b;

  /// No description provided for @guide_text2_t.
  ///
  /// In en, this message translates to:
  /// **'Edit a span'**
  String get guide_text2_t;

  /// No description provided for @guide_text2_b.
  ///
  /// In en, this message translates to:
  /// **'Tap a marked span to select it. Tap another class to change it, or delete it.'**
  String get guide_text2_b;

  /// No description provided for @guide_series1_t.
  ///
  /// In en, this message translates to:
  /// **'Drag a range on the chart'**
  String get guide_series1_t;

  /// No description provided for @guide_series1_b.
  ///
  /// In en, this message translates to:
  /// **'Pick a class and drag across the chart to mark a range.'**
  String get guide_series1_b;

  /// No description provided for @guide_series2_t.
  ///
  /// In en, this message translates to:
  /// **'Edit a range'**
  String get guide_series2_t;

  /// No description provided for @guide_series2_b.
  ///
  /// In en, this message translates to:
  /// **'Tap a marked range to select it. Tap another class to change it, or delete it.'**
  String get guide_series2_b;

  /// No description provided for @guide_title_project.
  ///
  /// In en, this message translates to:
  /// **'Creating a project'**
  String get guide_title_project;

  /// No description provided for @guide_title_review.
  ///
  /// In en, this message translates to:
  /// **'Using the review screen'**
  String get guide_title_review;

  /// No description provided for @guide_title_collab.
  ///
  /// In en, this message translates to:
  /// **'Working together'**
  String get guide_title_collab;

  /// No description provided for @guide_pc1_t.
  ///
  /// In en, this message translates to:
  /// **'Name and labeling type'**
  String get guide_pc1_t;

  /// No description provided for @guide_pc1_b.
  ///
  /// In en, this message translates to:
  /// **'Name it and pick the task type. Only data that fits the type is accepted.'**
  String get guide_pc1_b;

  /// No description provided for @guide_pc2_t.
  ///
  /// In en, this message translates to:
  /// **'Add data'**
  String get guide_pc2_t;

  /// No description provided for @guide_pc2_bTouch.
  ///
  /// In en, this message translates to:
  /// **'Use “Choose files” or “Choose folder”. ZIPs are unpacked, and you can paste a list of web addresses too. Data stays on this device.'**
  String get guide_pc2_bTouch;

  /// No description provided for @guide_pc2_bDesktop.
  ///
  /// In en, this message translates to:
  /// **'Drag files, folders or ZIPs onto the window, or use the buttons. You can paste a list of web addresses too. Data stays on this device.'**
  String get guide_pc2_bDesktop;

  /// No description provided for @guide_pc3_t.
  ///
  /// In en, this message translates to:
  /// **'Set the classes (names)'**
  String get guide_pc3_t;

  /// No description provided for @guide_pc3_b.
  ///
  /// In en, this message translates to:
  /// **'Tap suggestions from file names to add them, drag to reorder. The first nine get keys 1–9.'**
  String get guide_pc3_b;

  /// No description provided for @guide_pc4_t.
  ///
  /// In en, this message translates to:
  /// **'Start labeling'**
  String get guide_pc4_t;

  /// No description provided for @guide_pc4_b.
  ///
  /// In en, this message translates to:
  /// **'Tap “Label” on the project card to begin. Your work saves automatically.'**
  String get guide_pc4_b;

  /// No description provided for @guide_rv1_t.
  ///
  /// In en, this message translates to:
  /// **'See it at a glance'**
  String get guide_rv1_t;

  /// No description provided for @guide_rv1_b.
  ///
  /// In en, this message translates to:
  /// **'The summary shows how much is labeled. Use the filters to see only what you need.'**
  String get guide_rv1_b;

  /// No description provided for @guide_rv2_t.
  ///
  /// In en, this message translates to:
  /// **'Approve or flag'**
  String get guide_rv2_t;

  /// No description provided for @guide_rv2_bTouch.
  ///
  /// In en, this message translates to:
  /// **'Swipe an item right to approve, left to flag it for fixing. You can leave a note on a flag.'**
  String get guide_rv2_bTouch;

  /// No description provided for @guide_rv2_bDesktop.
  ///
  /// In en, this message translates to:
  /// **'Move with ↑↓, press A to approve and F to flag. Enter opens the item so you can fix it right away.'**
  String get guide_rv2_bDesktop;

  /// No description provided for @guide_rv3_t.
  ///
  /// In en, this message translates to:
  /// **'AI suggestions'**
  String get guide_rv3_t;

  /// No description provided for @guide_rv3_b.
  ///
  /// In en, this message translates to:
  /// **'Labels made by AI or brought in from another tool show as “AI draft”. Open each one to confirm or fix it.'**
  String get guide_rv3_b;

  /// No description provided for @guide_rv4_t.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get guide_rv4_t;

  /// No description provided for @guide_rv4_b.
  ///
  /// In en, this message translates to:
  /// **'Pick a format to preview and download it. Pick several and they come bundled in one ZIP.'**
  String get guide_rv4_b;

  /// No description provided for @guide_cb1_t.
  ///
  /// In en, this message translates to:
  /// **'Send an invite link'**
  String get guide_cb1_t;

  /// No description provided for @guide_cb1_b.
  ///
  /// In en, this message translates to:
  /// **'Pick a role and create an invite link. It works for 7 days.'**
  String get guide_cb1_b;

  /// No description provided for @guide_cb2_t.
  ///
  /// In en, this message translates to:
  /// **'Roles'**
  String get guide_cb2_t;

  /// No description provided for @guide_cb2_b.
  ///
  /// In en, this message translates to:
  /// **'Edit: can label. Review: can also settle disagreements. View: read only. Change it any time in the member list.'**
  String get guide_cb2_b;

  /// No description provided for @guide_cb3_t.
  ///
  /// In en, this message translates to:
  /// **'Share the data'**
  String get guide_cb3_t;

  /// No description provided for @guide_cb3_b.
  ///
  /// In en, this message translates to:
  /// **'The owner uploads data to their own Google Drive and members download it. Members who already have the files can link them directly.'**
  String get guide_cb3_b;

  /// No description provided for @guide_cb4_t.
  ///
  /// In en, this message translates to:
  /// **'Settle disagreements'**
  String get guide_cb4_t;

  /// No description provided for @guide_cb4_b.
  ///
  /// In en, this message translates to:
  /// **'When two people label the same item differently it goes to “Awaiting review”. The owner or a reviewer picks which one to keep on the review screen.'**
  String get guide_cb4_b;

  /// No description provided for @guide_sampleProject.
  ///
  /// In en, this message translates to:
  /// **'Road objects'**
  String get guide_sampleProject;

  /// No description provided for @askAi_title.
  ///
  /// In en, this message translates to:
  /// **'Ask AI'**
  String get askAi_title;

  /// No description provided for @askAi_intro.
  ///
  /// In en, this message translates to:
  /// **'Ask about this project (progress, classes that need more examples, what to review, team quality) or how to do something in the app.'**
  String get askAi_intro;

  /// No description provided for @askAi_privacy.
  ///
  /// In en, this message translates to:
  /// **'Project name, classes, counts, file names and labels are sent from this device to Anthropic. Your data files are not sent. Usage is billed to the key\'s account.'**
  String get askAi_privacy;

  /// No description provided for @askAi_hint.
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get askAi_hint;

  /// No description provided for @askAi_send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get askAi_send;

  /// No description provided for @askAi_new.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get askAi_new;

  /// No description provided for @askAi_thinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get askAi_thinking;

  /// No description provided for @askAi_usingTool.
  ///
  /// In en, this message translates to:
  /// **'Checking {tool}…'**
  String askAi_usingTool(String tool);

  /// No description provided for @askAi_usedTools.
  ///
  /// In en, this message translates to:
  /// **'Looked at: {tools}'**
  String askAi_usedTools(String tools);

  /// No description provided for @askAi_toolStatus.
  ///
  /// In en, this message translates to:
  /// **'progress'**
  String get askAi_toolStatus;

  /// No description provided for @askAi_toolProject.
  ///
  /// In en, this message translates to:
  /// **'project settings'**
  String get askAi_toolProject;

  /// No description provided for @askAi_toolQuality.
  ///
  /// In en, this message translates to:
  /// **'team quality'**
  String get askAi_toolQuality;

  /// No description provided for @askAi_toolActivity.
  ///
  /// In en, this message translates to:
  /// **'recent work'**
  String get askAi_toolActivity;

  /// No description provided for @askAi_toolItems.
  ///
  /// In en, this message translates to:
  /// **'item list'**
  String get askAi_toolItems;

  /// No description provided for @askAi_q1.
  ///
  /// In en, this message translates to:
  /// **'Where does this project stand, and what should I do next?'**
  String get askAi_q1;

  /// No description provided for @askAi_q2.
  ///
  /// In en, this message translates to:
  /// **'Are any classes short of examples?'**
  String get askAi_q2;

  /// No description provided for @askAi_q3.
  ///
  /// In en, this message translates to:
  /// **'What should I review first?'**
  String get askAi_q3;

  /// No description provided for @askAi_q4.
  ///
  /// In en, this message translates to:
  /// **'How is the team\'s label quality?'**
  String get askAi_q4;

  /// No description provided for @askAi_truncated.
  ///
  /// In en, this message translates to:
  /// **'The answer was cut off because it was long.'**
  String get askAi_truncated;

  /// No description provided for @askAi_keyNeeded.
  ///
  /// In en, this message translates to:
  /// **'To ask AI, add your Anthropic API key.'**
  String get askAi_keyNeeded;

  /// No description provided for @askAi_saveKey.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get askAi_saveKey;

  /// No description provided for @askAi_errorAuth.
  ///
  /// In en, this message translates to:
  /// **'The API key was rejected. Check the key.'**
  String get askAi_errorAuth;

  /// No description provided for @askAi_errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach Anthropic. Check your internet connection.'**
  String get askAi_errorNetwork;

  /// No description provided for @askAi_errorBusy.
  ///
  /// In en, this message translates to:
  /// **'Anthropic is busy. Try again in a moment.'**
  String get askAi_errorBusy;

  /// No description provided for @askAi_errorRefusal.
  ///
  /// In en, this message translates to:
  /// **'Claude did not answer this question. Try asking it another way.'**
  String get askAi_errorRefusal;

  /// No description provided for @askAi_error.
  ///
  /// In en, this message translates to:
  /// **'No answer: {error}'**
  String askAi_error(String error);

  /// No description provided for @driveAuto_switch.
  ///
  /// In en, this message translates to:
  /// **'Back up automatically'**
  String get driveAuto_switch;

  /// No description provided for @driveAuto_switchHint.
  ///
  /// In en, this message translates to:
  /// **'New files go to Drive while it\'s connected. Other devices offer to download what they\'re missing.'**
  String get driveAuto_switchHint;

  /// No description provided for @driveAuto_uploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading to Drive {done}/{total}'**
  String driveAuto_uploading(int done, int total);

  /// No description provided for @driveAuto_downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading from Drive {done}/{total}'**
  String driveAuto_downloading(int done, int total);

  /// No description provided for @driveAuto_failed.
  ///
  /// In en, this message translates to:
  /// **'Drive sync failed.'**
  String get driveAuto_failed;

  /// No description provided for @driveAuto_missingHere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file isn\'t on this device.} other{{count} files aren\'t on this device.}}'**
  String driveAuto_missingHere(int count);

  /// No description provided for @driveAuto_download.
  ///
  /// In en, this message translates to:
  /// **'Download from Drive'**
  String get driveAuto_download;

  /// No description provided for @driveAuto_notUploaded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file isn\'t in Drive yet.} other{{count} files aren\'t in Drive yet.}}'**
  String driveAuto_notUploaded(int count);

  /// No description provided for @driveAuto_connectUpload.
  ///
  /// In en, this message translates to:
  /// **'Connect and upload'**
  String get driveAuto_connectUpload;

  /// No description provided for @myPage_title.
  ///
  /// In en, this message translates to:
  /// **'My page'**
  String get myPage_title;

  /// No description provided for @myPage_work.
  ///
  /// In en, this message translates to:
  /// **'My work'**
  String get myPage_work;

  /// No description provided for @myPage_noWork.
  ///
  /// In en, this message translates to:
  /// **'No work recorded on this device yet.'**
  String get myPage_noWork;

  /// No description provided for @myPage_last7.
  ///
  /// In en, this message translates to:
  /// **'last 7 days'**
  String get myPage_last7;

  /// No description provided for @myPage_last30.
  ///
  /// In en, this message translates to:
  /// **'last 30 days'**
  String get myPage_last30;

  /// No description provided for @myPage_activeDays.
  ///
  /// In en, this message translates to:
  /// **'active days (30 days)'**
  String get myPage_activeDays;

  /// No description provided for @myPage_breakdown.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days: labels {labels}, reviews {reviews}, AI and agent {ai}'**
  String myPage_breakdown(int labels, int reviews, int ai);

  /// No description provided for @myPage_lastWork.
  ///
  /// In en, this message translates to:
  /// **'Last worked {when}'**
  String myPage_lastWork(String when);

  /// No description provided for @myPage_workHint.
  ///
  /// In en, this message translates to:
  /// **'Counted from the work history kept on this device.'**
  String get myPage_workHint;

  /// No description provided for @myPage_twoWeeksAgo.
  ///
  /// In en, this message translates to:
  /// **'2 weeks ago'**
  String get myPage_twoWeeksAgo;

  /// No description provided for @myPage_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get myPage_today;

  /// No description provided for @myPage_projects.
  ///
  /// In en, this message translates to:
  /// **'My projects ({count})'**
  String myPage_projects(int count);

  /// No description provided for @myPage_noProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects yet.'**
  String get myPage_noProjects;

  /// No description provided for @myPage_progress.
  ///
  /// In en, this message translates to:
  /// **'Labeled {done}/{total}'**
  String myPage_progress(int done, int total);

  /// No description provided for @myPage_personal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get myPage_personal;

  /// No description provided for @myPage_shared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get myPage_shared;

  /// No description provided for @myPage_myWork.
  ///
  /// In en, this message translates to:
  /// **'my work {count} (30 days)'**
  String myPage_myWork(int count);

  /// No description provided for @myPage_device.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get myPage_device;

  /// No description provided for @myPage_deviceCounts.
  ///
  /// In en, this message translates to:
  /// **'{projects} projects, {items} items'**
  String myPage_deviceCounts(int projects, int items);

  /// No description provided for @myPage_storage.
  ///
  /// In en, this message translates to:
  /// **'{used} used of {quota} available in this browser'**
  String myPage_storage(String used, String quota);

  /// No description provided for @myPage_persisted.
  ///
  /// In en, this message translates to:
  /// **'The browser keeps this data even when space runs low.'**
  String get myPage_persisted;

  /// No description provided for @myPage_notPersisted.
  ///
  /// In en, this message translates to:
  /// **'The browser may delete this data when space runs low. Turn on cloud sync to keep a copy.'**
  String get myPage_notPersisted;

  /// No description provided for @myPage_deviceHint.
  ///
  /// In en, this message translates to:
  /// **'Data files (images, text and so on) are kept only on this device unless you back them up to Google Drive.'**
  String get myPage_deviceHint;

  /// No description provided for @myPage_persist.
  ///
  /// In en, this message translates to:
  /// **'Ask the browser to keep this data'**
  String get myPage_persist;

  /// No description provided for @myPage_persistDenied.
  ///
  /// In en, this message translates to:
  /// **'The browser didn\'t allow it this time. It decides based on how often you use the site.'**
  String get myPage_persistDenied;

  /// No description provided for @clearDevice_title.
  ///
  /// In en, this message translates to:
  /// **'Clear this device'**
  String get clearDevice_title;

  /// No description provided for @clearDevice_confirm.
  ///
  /// In en, this message translates to:
  /// **'First upload all changes, then remove this device\'s projects, labels and data files and download projects and labels again from the cloud. Data files not backed up to Google Drive will need to be picked again.'**
  String get clearDevice_confirm;

  /// No description provided for @clearDevice_action.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearDevice_action;

  /// No description provided for @clearDevice_done.
  ///
  /// In en, this message translates to:
  /// **'Cleared this device and downloaded your projects again.'**
  String get clearDevice_done;

  /// No description provided for @clearDevice_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t upload your changes, so nothing was cleared.'**
  String get clearDevice_failed;

  /// No description provided for @clearDevice_hint.
  ///
  /// In en, this message translates to:
  /// **'Frees space. Projects and labels come back from the cloud.'**
  String get clearDevice_hint;

  /// No description provided for @askAi_toolHowTo.
  ///
  /// In en, this message translates to:
  /// **'user guide'**
  String get askAi_toolHowTo;

  /// No description provided for @askAi_q5.
  ///
  /// In en, this message translates to:
  /// **'How do I export this project as YOLO?'**
  String get askAi_q5;

  /// No description provided for @feedback_menu.
  ///
  /// In en, this message translates to:
  /// **'Send feedback or a request'**
  String get feedback_menu;

  /// No description provided for @feedback_title.
  ///
  /// In en, this message translates to:
  /// **'Feedback and requests'**
  String get feedback_title;

  /// No description provided for @feedback_intro.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you need or what felt inconvenient. The developer reads every message.'**
  String get feedback_intro;

  /// No description provided for @feedback_kindFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature'**
  String get feedback_kindFeature;

  /// No description provided for @feedback_kindProblem.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get feedback_kindProblem;

  /// No description provided for @feedback_kindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get feedback_kindOther;

  /// No description provided for @feedback_hint.
  ///
  /// In en, this message translates to:
  /// **'What would help? For example: \"I want to keep data files in Google Drive from the desktop app.\"'**
  String get feedback_hint;

  /// No description provided for @feedback_privacy.
  ///
  /// In en, this message translates to:
  /// **'Sent with your account email so we can reply, plus your device type and app language. Not shown to other users.'**
  String get feedback_privacy;

  /// No description provided for @feedback_send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get feedback_send;

  /// No description provided for @feedback_sent.
  ///
  /// In en, this message translates to:
  /// **'Thanks! Your message was sent.'**
  String get feedback_sent;

  /// No description provided for @feedback_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send it. Check your connection and try again.'**
  String get feedback_failed;

  /// No description provided for @feedback_signInNeeded.
  ///
  /// In en, this message translates to:
  /// **'Sign in to send a message from the app, so we can reply to you.'**
  String get feedback_signInNeeded;

  /// No description provided for @feedback_github.
  ///
  /// In en, this message translates to:
  /// **'Post on GitHub instead'**
  String get feedback_github;

  /// No description provided for @feedback_githubPublic.
  ///
  /// In en, this message translates to:
  /// **'GitHub issues are public: don\'t include personal details or data.'**
  String get feedback_githubPublic;

  /// No description provided for @feedback_none.
  ///
  /// In en, this message translates to:
  /// **'No messages yet.'**
  String get feedback_none;

  /// No description provided for @feedback_adminSection.
  ///
  /// In en, this message translates to:
  /// **'Feedback and requests'**
  String get feedback_adminSection;

  /// No description provided for @feedback_wantDesktopDrive.
  ///
  /// In en, this message translates to:
  /// **'I want this in the desktop app too'**
  String get feedback_wantDesktopDrive;

  /// No description provided for @feedback_desktopDriveText.
  ///
  /// In en, this message translates to:
  /// **'I\'d like to keep data files in Google Drive from the desktop app.'**
  String get feedback_desktopDriveText;

  /// No description provided for @askAi_actApprove.
  ///
  /// In en, this message translates to:
  /// **'Mark {count} items as approved'**
  String askAi_actApprove(Object count);

  /// No description provided for @askAi_actNeedsFix.
  ///
  /// In en, this message translates to:
  /// **'Send {count} items back as needs fix'**
  String askAi_actNeedsFix(Object count);

  /// No description provided for @askAi_actClear.
  ///
  /// In en, this message translates to:
  /// **'Clear review marks on {count} items'**
  String askAi_actClear(Object count);

  /// No description provided for @askAi_actOpen.
  ///
  /// In en, this message translates to:
  /// **'Open on the labeling screen: {name}'**
  String askAi_actOpen(Object name);

  /// No description provided for @askAi_actAutoLabel.
  ///
  /// In en, this message translates to:
  /// **'Open AI auto-labeling for unlabeled items'**
  String get askAi_actAutoLabel;

  /// No description provided for @askAi_actNote.
  ///
  /// In en, this message translates to:
  /// **'Note: {note}'**
  String askAi_actNote(Object note);

  /// No description provided for @askAi_actMore.
  ///
  /// In en, this message translates to:
  /// **'and {count} more'**
  String askAi_actMore(Object count);

  /// No description provided for @askAi_actSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count} items were left out (not found, no label yet, or already marked).'**
  String askAi_actSkipped(Object count);

  /// No description provided for @askAi_actRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get askAi_actRun;

  /// No description provided for @askAi_actOpenButton.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get askAi_actOpenButton;

  /// No description provided for @askAi_actDismiss.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get askAi_actDismiss;

  /// No description provided for @askAi_actDone.
  ///
  /// In en, this message translates to:
  /// **'Done.'**
  String get askAi_actDone;

  /// No description provided for @askAi_actDismissed.
  ///
  /// In en, this message translates to:
  /// **'Not run.'**
  String get askAi_actDismissed;

  /// No description provided for @askAi_actFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t run it. Try again from the Review & stats page.'**
  String get askAi_actFailed;

  /// No description provided for @askAi_toolPropose.
  ///
  /// In en, this message translates to:
  /// **'suggestion'**
  String get askAi_toolPropose;

  /// No description provided for @projectTile_askAiHint.
  ///
  /// In en, this message translates to:
  /// **'Progress, quality and how-to questions'**
  String get projectTile_askAiHint;

  /// No description provided for @feedback_respond.
  ///
  /// In en, this message translates to:
  /// **'Status & reply'**
  String get feedback_respond;

  /// No description provided for @feedback_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get feedback_delete;

  /// No description provided for @feedback_statusReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get feedback_statusReceived;

  /// No description provided for @feedback_statusReviewing.
  ///
  /// In en, this message translates to:
  /// **'Reviewing'**
  String get feedback_statusReviewing;

  /// No description provided for @feedback_statusPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get feedback_statusPlanned;

  /// No description provided for @feedback_statusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get feedback_statusDone;

  /// No description provided for @feedback_statusDeclined.
  ///
  /// In en, this message translates to:
  /// **'Not planned'**
  String get feedback_statusDeclined;

  /// No description provided for @feedback_replyHint.
  ///
  /// In en, this message translates to:
  /// **'A one-line reply the sender will see (optional)'**
  String get feedback_replyHint;

  /// No description provided for @feedback_replyVisible.
  ///
  /// In en, this message translates to:
  /// **'The reply shows on the sender\'s My page. Your email is not shown.'**
  String get feedback_replyVisible;

  /// No description provided for @feedback_replySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get feedback_replySave;

  /// No description provided for @feedback_requestThis.
  ///
  /// In en, this message translates to:
  /// **'I need this'**
  String get feedback_requestThis;

  /// No description provided for @feedback_mineTitle.
  ///
  /// In en, this message translates to:
  /// **'My feedback'**
  String get feedback_mineTitle;

  /// No description provided for @feedback_mineSend.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get feedback_mineSend;

  /// No description provided for @feedback_mineEmpty.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t sent any feedback yet. Tell us what\'s inconvenient or what you need.'**
  String get feedback_mineEmpty;

  /// No description provided for @feedback_mineIntro.
  ///
  /// In en, this message translates to:
  /// **'What you\'ve sent and where it stands.'**
  String get feedback_mineIntro;

  /// No description provided for @feedback_mineReply.
  ///
  /// In en, this message translates to:
  /// **'Reply: {reply}'**
  String feedback_mineReply(Object reply);

  /// No description provided for @feedback_wantFormat.
  ///
  /// In en, this message translates to:
  /// **'I want other file types'**
  String get feedback_wantFormat;

  /// No description provided for @feedback_dataFormatText.
  ///
  /// In en, this message translates to:
  /// **'I\'d like to add these files in {kind}: '**
  String feedback_dataFormatText(Object kind);

  /// No description provided for @feedback_noFormat.
  ///
  /// In en, this message translates to:
  /// **'Don\'t see your format?'**
  String get feedback_noFormat;

  /// No description provided for @feedback_exportFormatText.
  ///
  /// In en, this message translates to:
  /// **'I\'d like to export in this format: '**
  String get feedback_exportFormatText;

  /// No description provided for @feedback_importFormatText.
  ///
  /// In en, this message translates to:
  /// **'I\'d like to import predictions in this format: '**
  String get feedback_importFormatText;

  /// No description provided for @feedback_wantMode.
  ///
  /// In en, this message translates to:
  /// **'Don\'t see the labeling you need?'**
  String get feedback_wantMode;

  /// No description provided for @feedback_labelingModeText.
  ///
  /// In en, this message translates to:
  /// **'I\'d like to do this kind of labeling: '**
  String get feedback_labelingModeText;

  /// No description provided for @askAi_actRequest.
  ///
  /// In en, this message translates to:
  /// **'Send a feature request'**
  String get askAi_actRequest;

  /// No description provided for @feedback_wait.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment before sending again (once a minute).'**
  String get feedback_wait;

  /// No description provided for @feedback_duplicate.
  ///
  /// In en, this message translates to:
  /// **'We already have this one. Thanks!'**
  String get feedback_duplicate;

  /// No description provided for @feedback_guestNote.
  ///
  /// In en, this message translates to:
  /// **'You can send without signing in. Replies show under \"My feedback\" on My page on this device.'**
  String get feedback_guestNote;

  /// No description provided for @feedback_report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get feedback_report;

  /// No description provided for @feedback_errorText.
  ///
  /// In en, this message translates to:
  /// **'This went wrong: {message}'**
  String feedback_errorText(Object message);

  /// No description provided for @agentProposal_title.
  ///
  /// In en, this message translates to:
  /// **'Agent suggestions ({count} waiting)'**
  String agentProposal_title(Object count);

  /// No description provided for @timeSpan_formatColumn.
  ///
  /// In en, this message translates to:
  /// **'Using the {column} column of {total}'**
  String timeSpan_formatColumn(String column, int total);

  /// No description provided for @timeSpan_columnNth.
  ///
  /// In en, this message translates to:
  /// **'#{n}'**
  String timeSpan_columnNth(int n);

  /// No description provided for @timeSpan_formatIndex.
  ///
  /// In en, this message translates to:
  /// **'a time or index column was skipped'**
  String get timeSpan_formatIndex;

  /// No description provided for @timeSpan_formatSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count} empty or non-numeric cells skipped'**
  String timeSpan_formatSkipped(int count);

  /// No description provided for @timeSpan_formatRagged.
  ///
  /// In en, this message translates to:
  /// **'{count} rows have a different number of cells'**
  String timeSpan_formatRagged(int count);

  /// No description provided for @nav_guide.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get nav_guide;

  /// No description provided for @nav_feedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get nav_feedback;

  /// No description provided for @nav_admin.
  ///
  /// In en, this message translates to:
  /// **'Operator'**
  String get nav_admin;

  /// No description provided for @nav_label.
  ///
  /// In en, this message translates to:
  /// **'Main menu'**
  String get nav_label;

  /// No description provided for @projectTile_notStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get projectTile_notStarted;

  /// No description provided for @projectTile_members.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String projectTile_members(int count);

  /// No description provided for @nav_agent.
  ///
  /// In en, this message translates to:
  /// **'PC agent'**
  String get nav_agent;

  /// No description provided for @projectList_newMenu.
  ///
  /// In en, this message translates to:
  /// **'More ways to add a project'**
  String get projectList_newMenu;

  /// No description provided for @projectList_createNew.
  ///
  /// In en, this message translates to:
  /// **'Create new'**
  String get projectList_createNew;

  /// No description provided for @nav_todo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get nav_todo;

  /// No description provided for @nav_activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get nav_activity;

  /// No description provided for @todo_attention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get todo_attention;

  /// No description provided for @todo_continue.
  ///
  /// In en, this message translates to:
  /// **'Pick up where you left off'**
  String get todo_continue;

  /// No description provided for @todo_conflicts.
  ///
  /// In en, this message translates to:
  /// **'{count} label conflicts'**
  String todo_conflicts(int count);

  /// No description provided for @todo_warnings.
  ///
  /// In en, this message translates to:
  /// **'{count} items with warnings'**
  String todo_warnings(int count);

  /// No description provided for @todo_setup.
  ///
  /// In en, this message translates to:
  /// **'Finish setting up collaboration'**
  String get todo_setup;

  /// No description provided for @todo_empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do right now.'**
  String get todo_empty;

  /// No description provided for @todo_emptyHint.
  ///
  /// In en, this message translates to:
  /// **'Start labeling a project and it will show up here so you can pick it up again.'**
  String get todo_emptyHint;

  /// No description provided for @activityFeed_hint.
  ///
  /// In en, this message translates to:
  /// **'Recent work across all projects'**
  String get activityFeed_hint;

  /// No description provided for @todo_remaining.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String todo_remaining(int count);

  /// No description provided for @todo_resume.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get todo_resume;

  /// No description provided for @todo_recent.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get todo_recent;

  /// No description provided for @todo_seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get todo_seeAll;

  /// No description provided for @todo_allClear.
  ///
  /// In en, this message translates to:
  /// **'Nothing to check. All clear.'**
  String get todo_allClear;

  /// No description provided for @todo_noContinue.
  ///
  /// In en, this message translates to:
  /// **'Projects you start labeling will appear here.'**
  String get todo_noContinue;

  /// No description provided for @todo_goProjects.
  ///
  /// In en, this message translates to:
  /// **'Go to projects'**
  String get todo_goProjects;

  /// No description provided for @nav_models.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get nav_models;

  /// No description provided for @hub_title.
  ///
  /// In en, this message translates to:
  /// **'AI models'**
  String get hub_title;

  /// No description provided for @hub_intro.
  ///
  /// In en, this message translates to:
  /// **'Connect AI that helps you label, then apply it to a project.'**
  String get hub_intro;

  /// No description provided for @hub_connected.
  ///
  /// In en, this message translates to:
  /// **'Connected AI'**
  String get hub_connected;

  /// No description provided for @hub_claudeTitle.
  ///
  /// In en, this message translates to:
  /// **'Claude (Anthropic API)'**
  String get hub_claudeTitle;

  /// No description provided for @hub_claudeDesc.
  ///
  /// In en, this message translates to:
  /// **'Looks at images and text and suggests labels. Called from this device with your own API key.'**
  String get hub_claudeDesc;

  /// No description provided for @hub_keySet.
  ///
  /// In en, this message translates to:
  /// **'Add key'**
  String get hub_keySet;

  /// No description provided for @hub_keyChange.
  ///
  /// In en, this message translates to:
  /// **'Change key'**
  String get hub_keyChange;

  /// No description provided for @hub_agentTitle.
  ///
  /// In en, this message translates to:
  /// **'PC agent (MCP)'**
  String get hub_agentTitle;

  /// No description provided for @hub_agentDesc.
  ///
  /// In en, this message translates to:
  /// **'Let an agent you already use (Claude Desktop, Cursor and more) look at your data and suggest labels.'**
  String get hub_agentDesc;

  /// No description provided for @hub_agentOpen.
  ///
  /// In en, this message translates to:
  /// **'Connection settings'**
  String get hub_agentOpen;

  /// No description provided for @hub_importTitle.
  ///
  /// In en, this message translates to:
  /// **'Your model\'s predictions'**
  String get hub_importTitle;

  /// No description provided for @hub_importDesc.
  ///
  /// In en, this message translates to:
  /// **'Bring in results from a model you ran yourself (COCO, YOLO, JSON and more) and check them on the review screen.'**
  String get hub_importDesc;

  /// No description provided for @hub_pickProject.
  ///
  /// In en, this message translates to:
  /// **'Choose a project'**
  String get hub_pickProject;

  /// No description provided for @hub_apply.
  ///
  /// In en, this message translates to:
  /// **'Apply to a project'**
  String get hub_apply;

  /// No description provided for @hub_importPredictions.
  ///
  /// In en, this message translates to:
  /// **'Import predictions'**
  String get hub_importPredictions;

  /// No description provided for @hub_unsupportedMode.
  ///
  /// In en, this message translates to:
  /// **'AI auto-labeling isn\'t available for this type yet'**
  String get hub_unsupportedMode;

  /// No description provided for @hub_noProjects.
  ///
  /// In en, this message translates to:
  /// **'Create a project to apply AI here.'**
  String get hub_noProjects;

  /// No description provided for @hub_statusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get hub_statusReady;

  /// No description provided for @hub_statusNeedsKey.
  ///
  /// In en, this message translates to:
  /// **'Needs a key'**
  String get hub_statusNeedsKey;

  /// No description provided for @hub_statusOff.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get hub_statusOff;

  /// No description provided for @hub_statusUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Computer only'**
  String get hub_statusUnsupported;

  /// No description provided for @local_title.
  ///
  /// In en, this message translates to:
  /// **'Open models'**
  String get local_title;

  /// No description provided for @local_intro.
  ///
  /// In en, this message translates to:
  /// **'Apache/MIT models that download to this browser. Your files never leave this device.'**
  String get local_intro;

  /// No description provided for @local_runsHere.
  ///
  /// In en, this message translates to:
  /// **'Runs on this device; your files are not sent anywhere. The first run takes a while to download the model.'**
  String get local_runsHere;

  /// No description provided for @local_taskClassify.
  ///
  /// In en, this message translates to:
  /// **'Classify'**
  String get local_taskClassify;

  /// No description provided for @local_taskDetect.
  ///
  /// In en, this message translates to:
  /// **'Boxes'**
  String get local_taskDetect;

  /// No description provided for @local_taskCoco.
  ///
  /// In en, this message translates to:
  /// **'Boxes, 80 objects'**
  String get local_taskCoco;

  /// No description provided for @local_descClassify.
  ///
  /// In en, this message translates to:
  /// **'Classifies images by class name alone, no training.'**
  String get local_descClassify;

  /// No description provided for @local_descDetect.
  ///
  /// In en, this message translates to:
  /// **'Finds objects by class name and draws boxes.'**
  String get local_descDetect;

  /// No description provided for @local_descCoco.
  ///
  /// In en, this message translates to:
  /// **'Finds 80 common objects (person, car, dog…). Use English class names.'**
  String get local_descCoco;

  /// No description provided for @local_sizeApprox.
  ///
  /// In en, this message translates to:
  /// **'About {mb} MB'**
  String local_sizeApprox(int mb);

  /// No description provided for @local_size.
  ///
  /// In en, this message translates to:
  /// **'{mb} MB'**
  String local_size(int mb);

  /// No description provided for @local_download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get local_download;

  /// No description provided for @local_remove.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get local_remove;

  /// No description provided for @local_downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {pct}%'**
  String local_downloading(int pct);

  /// No description provided for @local_ready.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get local_ready;

  /// No description provided for @local_failed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get local_failed;

  /// No description provided for @local_webOnly.
  ///
  /// In en, this message translates to:
  /// **'Available in the web app (Chrome, Edge).'**
  String get local_webOnly;

  /// No description provided for @local_desktopHint.
  ///
  /// In en, this message translates to:
  /// **'Let AI label there first; the labels sync to this app and your phone, and Drive backup brings the files too.'**
  String get local_desktopHint;

  /// No description provided for @segmentation_toolSmart.
  ///
  /// In en, this message translates to:
  /// **'AI select'**
  String get segmentation_toolSmart;

  /// No description provided for @segmentation_smartHint.
  ///
  /// In en, this message translates to:
  /// **'Click an object and the AI paints its region. Add more points to refine.'**
  String get segmentation_smartHint;

  /// No description provided for @segmentation_smartModel.
  ///
  /// In en, this message translates to:
  /// **'{model} (CPU)'**
  String segmentation_smartModel(String model);

  /// No description provided for @segmentation_smartBusy.
  ///
  /// In en, this message translates to:
  /// **'Finding the area…'**
  String get segmentation_smartBusy;

  /// No description provided for @segmentation_smartFailed.
  ///
  /// In en, this message translates to:
  /// **'AI select failed: {error}'**
  String segmentation_smartFailed(String error);

  /// No description provided for @local_taskSegment.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get local_taskSegment;

  /// No description provided for @local_descSegment.
  ///
  /// In en, this message translates to:
  /// **'For the AI select tool: click an object to get its region.'**
  String get local_descSegment;

  /// No description provided for @segmentation_smartAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get segmentation_smartAdd;

  /// No description provided for @segmentation_smartSubtract.
  ///
  /// In en, this message translates to:
  /// **'Subtract'**
  String get segmentation_smartSubtract;

  /// No description provided for @segmentation_smartPoints.
  ///
  /// In en, this message translates to:
  /// **'{count} points'**
  String segmentation_smartPoints(int count);

  /// No description provided for @segmentation_smartDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get segmentation_smartDone;

  /// No description provided for @segmentation_smartCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get segmentation_smartCancel;

  /// No description provided for @segmentation_smartModelGpu.
  ///
  /// In en, this message translates to:
  /// **'{model} (GPU)'**
  String segmentation_smartModelGpu(String model);

  /// No description provided for @shortcut_smartSubtract.
  ///
  /// In en, this message translates to:
  /// **'AI select: subtract a part'**
  String get shortcut_smartSubtract;

  /// No description provided for @key_click.
  ///
  /// In en, this message translates to:
  /// **'click'**
  String get key_click;

  /// No description provided for @local_gpuTitle.
  ///
  /// In en, this message translates to:
  /// **'GPU acceleration (WebGPU)'**
  String get local_gpuTitle;

  /// No description provided for @local_gpuDesc.
  ///
  /// In en, this message translates to:
  /// **'Faster, but downloads are about 4× larger. Falls back to the CPU if it fails.'**
  String get local_gpuDesc;

  /// No description provided for @local_gpuUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not supported in this browser; runs on the CPU.'**
  String get local_gpuUnavailable;

  /// No description provided for @local_gpuPhone.
  ///
  /// In en, this message translates to:
  /// **'Off by default on phones.'**
  String get local_gpuPhone;

  /// No description provided for @local_deviceTitle.
  ///
  /// In en, this message translates to:
  /// **'This device:'**
  String get local_deviceTitle;

  /// No description provided for @local_deviceGpu.
  ///
  /// In en, this message translates to:
  /// **'GPU {name}'**
  String local_deviceGpu(String name);

  /// No description provided for @local_deviceMemory.
  ///
  /// In en, this message translates to:
  /// **'{gb} GB memory'**
  String local_deviceMemory(String gb);

  /// No description provided for @local_deviceFree.
  ///
  /// In en, this message translates to:
  /// **'{size} free'**
  String local_deviceFree(String size);

  /// No description provided for @local_fitOk.
  ///
  /// In en, this message translates to:
  /// **'Should run on this device'**
  String get local_fitOk;

  /// No description provided for @local_fitHard.
  ///
  /// In en, this message translates to:
  /// **'Likely too heavy here'**
  String get local_fitHard;

  /// No description provided for @local_whyNoSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough storage'**
  String get local_whyNoSpace;

  /// No description provided for @local_whyLowSpace.
  ///
  /// In en, this message translates to:
  /// **'Storage is tight'**
  String get local_whyLowSpace;

  /// No description provided for @local_whyLowMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory may run short'**
  String get local_whyLowMemory;

  /// No description provided for @local_whyPhone.
  ///
  /// In en, this message translates to:
  /// **'May be heavy for a phone'**
  String get local_whyPhone;

  /// No description provided for @local_whySlowCpu.
  ///
  /// In en, this message translates to:
  /// **'May be slow without a GPU'**
  String get local_whySlowCpu;

  /// No description provided for @local_test.
  ///
  /// In en, this message translates to:
  /// **'Test run'**
  String get local_test;

  /// No description provided for @local_testRunning.
  ///
  /// In en, this message translates to:
  /// **'Running a test…'**
  String get local_testRunning;

  /// No description provided for @local_testOk.
  ///
  /// In en, this message translates to:
  /// **'Test passed, {sec}s, {device}'**
  String local_testOk(String sec, String device);

  /// No description provided for @local_testFailed.
  ///
  /// In en, this message translates to:
  /// **'Test failed: {error}'**
  String local_testFailed(String error);

  /// No description provided for @projectList_statToday.
  ///
  /// In en, this message translates to:
  /// **'labeled today'**
  String get projectList_statToday;

  /// No description provided for @projectList_statAttention.
  ///
  /// In en, this message translates to:
  /// **'to check'**
  String get projectList_statAttention;

  /// No description provided for @todo_todayDone.
  ///
  /// In en, this message translates to:
  /// **'{count} labeled today'**
  String todo_todayDone(int count);

  /// No description provided for @todo_moreActive.
  ///
  /// In en, this message translates to:
  /// **'{count} more in progress'**
  String todo_moreActive(int count);

  /// No description provided for @local_groupClassify.
  ///
  /// In en, this message translates to:
  /// **'Classify items'**
  String get local_groupClassify;

  /// No description provided for @local_groupBox.
  ///
  /// In en, this message translates to:
  /// **'Boxes'**
  String get local_groupBox;

  /// No description provided for @local_groupRegion.
  ///
  /// In en, this message translates to:
  /// **'Paint areas & polygons'**
  String get local_groupRegion;

  /// No description provided for @local_groupFits.
  ///
  /// In en, this message translates to:
  /// **'Fits {count} of your projects'**
  String local_groupFits(int count);

  /// No description provided for @local_groupNoFit.
  ///
  /// In en, this message translates to:
  /// **'No matching project yet'**
  String get local_groupNoFit;

  /// No description provided for @local_recommended.
  ///
  /// In en, this message translates to:
  /// **'Try first'**
  String get local_recommended;

  /// No description provided for @hub_lastUse.
  ///
  /// In en, this message translates to:
  /// **'Last used: {project}, {count} suggestions, {when}'**
  String hub_lastUse(String project, int count, String when);

  /// No description provided for @configPage_defaultName.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get configPage_defaultName;

  /// No description provided for @configPage_classExamples.
  ///
  /// In en, this message translates to:
  /// **'e.g. {examples}'**
  String configPage_classExamples(String examples);

  /// No description provided for @configPage_useExamples.
  ///
  /// In en, this message translates to:
  /// **'Use these examples'**
  String get configPage_useExamples;

  /// No description provided for @configPage_needClass.
  ///
  /// In en, this message translates to:
  /// **'Add at least one class to create the project.'**
  String get configPage_needClass;

  /// No description provided for @configPage_noDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue without data?'**
  String get configPage_noDataTitle;

  /// No description provided for @configPage_noDataBody.
  ///
  /// In en, this message translates to:
  /// **'There are no files to label yet. You can add them later in project settings.'**
  String get configPage_noDataBody;

  /// No description provided for @configPage_addDataNow.
  ///
  /// In en, this message translates to:
  /// **'Add data'**
  String get configPage_addDataNow;

  /// No description provided for @configPage_skipData.
  ///
  /// In en, this message translates to:
  /// **'Add later'**
  String get configPage_skipData;

  /// No description provided for @projectTile_addData.
  ///
  /// In en, this message translates to:
  /// **'Add data'**
  String get projectTile_addData;

  /// No description provided for @projectTile_noData.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get projectTile_noData;

  /// No description provided for @projectList_trySample.
  ///
  /// In en, this message translates to:
  /// **'Try a sample'**
  String get projectList_trySample;

  /// No description provided for @projectList_trySampleHint.
  ///
  /// In en, this message translates to:
  /// **'9 shape images, about a minute. You can delete it afterwards.'**
  String get projectList_trySampleHint;

  /// No description provided for @sample_name.
  ///
  /// In en, this message translates to:
  /// **'Sample: shapes'**
  String get sample_name;

  /// No description provided for @sample_circle.
  ///
  /// In en, this message translates to:
  /// **'circle'**
  String get sample_circle;

  /// No description provided for @sample_square.
  ///
  /// In en, this message translates to:
  /// **'square'**
  String get sample_square;

  /// No description provided for @sample_triangle.
  ///
  /// In en, this message translates to:
  /// **'triangle'**
  String get sample_triangle;

  /// No description provided for @review_changedSinceApproval.
  ///
  /// In en, this message translates to:
  /// **'The label changed after it was approved. Please review it again.'**
  String get review_changedSinceApproval;

  /// No description provided for @review_changedShort.
  ///
  /// In en, this message translates to:
  /// **'Changed after approval'**
  String get review_changedShort;

  /// No description provided for @projectTile_approved.
  ///
  /// In en, this message translates to:
  /// **'Approved {approved}'**
  String projectTile_approved(int approved);

  /// No description provided for @projectTile_changed.
  ///
  /// In en, this message translates to:
  /// **'{count} changed after approval'**
  String projectTile_changed(int count);

  /// No description provided for @projectList_statApproved.
  ///
  /// In en, this message translates to:
  /// **'approved ({percent}%)'**
  String projectList_statApproved(int percent);

  /// No description provided for @submit_action.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit_action;

  /// No description provided for @submit_title.
  ///
  /// In en, this message translates to:
  /// **'Submit for review'**
  String get submit_title;

  /// No description provided for @submit_hint.
  ///
  /// In en, this message translates to:
  /// **'Reviewers only see what you submit. If you edit a label after submitting, submit it again.'**
  String get submit_hint;

  /// No description provided for @submit_selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get submit_selectAll;

  /// No description provided for @submit_button.
  ///
  /// In en, this message translates to:
  /// **'Submit {count}'**
  String submit_button(int count);

  /// No description provided for @submit_none.
  ///
  /// In en, this message translates to:
  /// **'Nothing new to submit'**
  String get submit_none;

  /// No description provided for @submit_done.
  ///
  /// In en, this message translates to:
  /// **'Submitted {count}'**
  String submit_done(int count);

  /// No description provided for @submit_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t submit. Check your connection and try again.'**
  String get submit_failed;

  /// No description provided for @submit_warning.
  ///
  /// In en, this message translates to:
  /// **'Has problems'**
  String get submit_warning;

  /// No description provided for @submit_resubmit.
  ///
  /// In en, this message translates to:
  /// **'Edited after submitting'**
  String get submit_resubmit;

  /// No description provided for @submit_submitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get submit_submitted;

  /// No description provided for @submit_withdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get submit_withdraw;

  /// No description provided for @submit_current.
  ///
  /// In en, this message translates to:
  /// **'Submit this item'**
  String get submit_current;

  /// No description provided for @review_submitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get review_submitted;

  /// No description provided for @review_submittedBy.
  ///
  /// In en, this message translates to:
  /// **'Submitted by {name}'**
  String review_submittedBy(String name);

  /// No description provided for @labeling_export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get labeling_export;

  /// No description provided for @projectTile_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get projectTile_continue;

  /// No description provided for @activity_trendSoon.
  ///
  /// In en, this message translates to:
  /// **'The trend line appears after two days of records.'**
  String get activity_trendSoon;

  /// No description provided for @common_undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get common_undo;

  /// No description provided for @review_approvedOne.
  ///
  /// In en, this message translates to:
  /// **'Approved: {name}'**
  String review_approvedOne(String name);

  /// No description provided for @review_approvedMany.
  ///
  /// In en, this message translates to:
  /// **'Approved {count} items'**
  String review_approvedMany(int count);

  /// No description provided for @review_viewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get review_viewList;

  /// No description provided for @review_viewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get review_viewGrid;

  /// No description provided for @review_viewByClass.
  ///
  /// In en, this message translates to:
  /// **'By class'**
  String get review_viewByClass;

  /// No description provided for @review_previewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pick an item to see it large here'**
  String get review_previewEmpty;

  /// No description provided for @review_openInLabeling.
  ///
  /// In en, this message translates to:
  /// **'Open in labeling'**
  String get review_openInLabeling;

  /// No description provided for @review_noPreview.
  ///
  /// In en, this message translates to:
  /// **'No picture for this item. Open it in labeling to see the data.'**
  String get review_noPreview;

  /// No description provided for @review_position.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total}'**
  String review_position(int index, int total);

  /// No description provided for @dispute_compare.
  ///
  /// In en, this message translates to:
  /// **'Overlay'**
  String get dispute_compare;

  /// No description provided for @dispute_compareHint.
  ///
  /// In en, this message translates to:
  /// **'Each person in a different color. Tap a name to show or hide.'**
  String get dispute_compareHint;

  /// No description provided for @projectTile_submitted.
  ///
  /// In en, this message translates to:
  /// **'{count} submitted'**
  String projectTile_submitted(int count);

  /// No description provided for @projectTile_submittedTip.
  ///
  /// In en, this message translates to:
  /// **'Labels sent for review that no one has approved yet'**
  String get projectTile_submittedTip;

  /// No description provided for @common_save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get common_save;

  /// No description provided for @review_noteTitle.
  ///
  /// In en, this message translates to:
  /// **'Note for the fix'**
  String get review_noteTitle;

  /// No description provided for @review_noteDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get review_noteDelete;

  /// No description provided for @review_reasonClass.
  ///
  /// In en, this message translates to:
  /// **'Wrong class'**
  String get review_reasonClass;

  /// No description provided for @review_reasonBounds.
  ///
  /// In en, this message translates to:
  /// **'Loose edges'**
  String get review_reasonBounds;

  /// No description provided for @review_reasonMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing mark'**
  String get review_reasonMissing;

  /// No description provided for @review_reasonExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra mark'**
  String get review_reasonExtra;

  /// No description provided for @review_reasonUnclear.
  ///
  /// In en, this message translates to:
  /// **'Hard to tell'**
  String get review_reasonUnclear;

  /// No description provided for @review_notePeek.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get review_notePeek;

  /// No description provided for @local_fitNote.
  ///
  /// In en, this message translates to:
  /// **'An estimate from what the browser reports about this device (memory, storage). To be sure, use Test.'**
  String get local_fitNote;

  /// No description provided for @review_addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get review_addNote;

  /// No description provided for @review_editNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get review_editNote;

  /// No description provided for @firstSteps_title.
  ///
  /// In en, this message translates to:
  /// **'Getting started'**
  String get firstSteps_title;

  /// No description provided for @firstSteps_body.
  ///
  /// In en, this message translates to:
  /// **'Try these four steps once and you will know the whole flow.'**
  String get firstSteps_body;

  /// No description provided for @firstSteps_create.
  ///
  /// In en, this message translates to:
  /// **'Create a project'**
  String get firstSteps_create;

  /// No description provided for @firstSteps_label.
  ///
  /// In en, this message translates to:
  /// **'Add labels'**
  String get firstSteps_label;

  /// No description provided for @firstSteps_review.
  ///
  /// In en, this message translates to:
  /// **'Review labels'**
  String get firstSteps_review;

  /// No description provided for @firstSteps_export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get firstSteps_export;

  /// No description provided for @firstSteps_go.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get firstSteps_go;

  /// No description provided for @firstSteps_allDone.
  ///
  /// In en, this message translates to:
  /// **'You have tried every step. Start with your own data now.'**
  String get firstSteps_allDone;

  /// No description provided for @firstSteps_showOnList.
  ///
  /// In en, this message translates to:
  /// **'Show on the project list'**
  String get firstSteps_showOnList;

  /// No description provided for @tip_review.
  ///
  /// In en, this message translates to:
  /// **'Here you approve labels or flag ones that need fixing. New to reviewing? See how it works first.'**
  String get tip_review;

  /// No description provided for @tip_project.
  ///
  /// In en, this message translates to:
  /// **'Add data, then the names (classes) to tag it with, and you can start labeling. First project? See how it works first.'**
  String get tip_project;

  /// No description provided for @firstSteps_createHint.
  ///
  /// In en, this message translates to:
  /// **'Put your data and names together'**
  String get firstSteps_createHint;

  /// No description provided for @firstSteps_labelHint.
  ///
  /// In en, this message translates to:
  /// **'Pick the right name for each item'**
  String get firstSteps_labelHint;

  /// No description provided for @firstSteps_reviewHint.
  ///
  /// In en, this message translates to:
  /// **'Approve right labels, flag wrong ones'**
  String get firstSteps_reviewHint;

  /// No description provided for @firstSteps_exportHint.
  ///
  /// In en, this message translates to:
  /// **'Download files for training (COCO, YOLO…)'**
  String get firstSteps_exportHint;

  /// No description provided for @projectList_orOwnData.
  ///
  /// In en, this message translates to:
  /// **'Or start with your own data'**
  String get projectList_orOwnData;

  /// No description provided for @data_pickFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get data_pickFolder;

  /// No description provided for @data_pickFiles.
  ///
  /// In en, this message translates to:
  /// **'Choose files'**
  String get data_pickFiles;

  /// No description provided for @data_moreSources.
  ///
  /// In en, this message translates to:
  /// **'From elsewhere'**
  String get data_moreSources;

  /// No description provided for @data_dropTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop a folder or files here'**
  String get data_dropTitle;

  /// No description provided for @data_addTitle.
  ///
  /// In en, this message translates to:
  /// **'Add the data to label'**
  String get data_addTitle;

  /// No description provided for @data_sourceBodyFolder.
  ///
  /// In en, this message translates to:
  /// **'A folder is read in place, nothing is copied. Files you choose are kept in this browser. ZIP works too.'**
  String get data_sourceBodyFolder;

  /// No description provided for @data_sourceBodyFiles.
  ///
  /// In en, this message translates to:
  /// **'Files you choose are kept in this browser. ZIP works too.'**
  String get data_sourceBodyFiles;

  /// No description provided for @data_dropMore.
  ///
  /// In en, this message translates to:
  /// **'To add more, drop them anywhere on this page.'**
  String get data_dropMore;

  /// No description provided for @data_classesFoundFolders.
  ///
  /// In en, this message translates to:
  /// **'Found {count} class ideas in the folder names.'**
  String data_classesFoundFolders(int count);

  /// No description provided for @data_classesFoundFiles.
  ///
  /// In en, this message translates to:
  /// **'Found {count} class ideas in the file names.'**
  String data_classesFoundFiles(int count);

  /// No description provided for @data_classesAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} classes from the names are set. You can change them in the next step.'**
  String data_classesAdded(int count);

  /// No description provided for @data_useAsClasses.
  ///
  /// In en, this message translates to:
  /// **'Use as classes'**
  String get data_useAsClasses;

  /// No description provided for @quick_ready.
  ///
  /// In en, this message translates to:
  /// **'Added {count} items and {classes} classes from the folder names. Check them and tap Create. You can change the name and labeling type in step 1.'**
  String quick_ready(int count, int classes);

  /// No description provided for @quick_readyNoClass.
  ///
  /// In en, this message translates to:
  /// **'Added {count} items. Set the classes (the names you will attach) and tap Create.'**
  String quick_readyNoClass(int count);

  /// No description provided for @projectList_quickFolder.
  ///
  /// In en, this message translates to:
  /// **'Start from a folder'**
  String get projectList_quickFolder;

  /// No description provided for @projectList_quickFiles.
  ///
  /// In en, this message translates to:
  /// **'Start from files'**
  String get projectList_quickFiles;

  /// No description provided for @projectList_quickHint.
  ///
  /// In en, this message translates to:
  /// **'The folder name becomes the project name and subfolder names become classes. You can also drop a folder on this page.'**
  String get projectList_quickHint;

  /// No description provided for @projectList_dropToStart.
  ///
  /// In en, this message translates to:
  /// **'Drop to start a new project'**
  String get projectList_dropToStart;

  /// No description provided for @class_rename.
  ///
  /// In en, this message translates to:
  /// **'Rename class'**
  String get class_rename;

  /// No description provided for @class_renamedLabels.
  ///
  /// In en, this message translates to:
  /// **'Also renamed it in {count} labels.'**
  String class_renamedLabels(int count);

  /// No description provided for @class_deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete class \"{name}\"?'**
  String class_deleteTitle(String name);

  /// No description provided for @class_deleteInUse.
  ///
  /// In en, this message translates to:
  /// **'{count} labels use this class. They stay, but with a name that is no longer in the class list. To keep them, rename the class instead.'**
  String class_deleteInUse(int count);

  /// No description provided for @data_showFiles.
  ///
  /// In en, this message translates to:
  /// **'Show files ({count})'**
  String data_showFiles(int count);

  /// No description provided for @ai_examplesTitle.
  ///
  /// In en, this message translates to:
  /// **'Learn from human labels'**
  String get ai_examplesTitle;

  /// No description provided for @ai_examplesOn.
  ///
  /// In en, this message translates to:
  /// **'Sends {count} labels people made as examples, so the AI follows this project\'s conventions. This makes each request larger; the examples are cached after the first item.'**
  String ai_examplesOn(int count);

  /// No description provided for @ai_examplesLocal.
  ///
  /// In en, this message translates to:
  /// **'Uses {count} labels people made to learn what each class looks like in this project.'**
  String ai_examplesLocal(int count);

  /// No description provided for @ai_examplesNone.
  ///
  /// In en, this message translates to:
  /// **'No labels made or approved by people yet. After you label a few items, the AI can use them as examples.'**
  String get ai_examplesNone;

  /// No description provided for @ai_examplesNeedAll.
  ///
  /// In en, this message translates to:
  /// **'Label at least one item of every class to use examples with this model.'**
  String get ai_examplesNeedAll;

  /// No description provided for @ai_checkButton.
  ///
  /// In en, this message translates to:
  /// **'Try on {count} human labels first'**
  String ai_checkButton(int count);

  /// No description provided for @ai_checkHint.
  ///
  /// In en, this message translates to:
  /// **'Runs the AI on labels that are not used as examples and compares. Nothing is saved.'**
  String get ai_checkHint;

  /// No description provided for @ai_checkRunning.
  ///
  /// In en, this message translates to:
  /// **'Comparing with human labels'**
  String get ai_checkRunning;

  /// No description provided for @ai_checkResult.
  ///
  /// In en, this message translates to:
  /// **'Matched {agreed} of {total} human labels.'**
  String ai_checkResult(int agreed, int total);

  /// No description provided for @ai_checkFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} could not be checked.'**
  String ai_checkFailed(int count);

  /// No description provided for @ai_examplesThreshold.
  ///
  /// In en, this message translates to:
  /// **'Runs the model on {count} items people labeled and sets, for each class, how confident it must be before a box is kept.'**
  String ai_examplesThreshold(int count);

  /// No description provided for @ai_scopeAiDrafts.
  ///
  /// In en, this message translates to:
  /// **'Redo unchecked AI drafts ({count})'**
  String ai_scopeAiDrafts(int count);

  /// No description provided for @ai_scopeAllHint.
  ///
  /// In en, this message translates to:
  /// **'Replaces labels people made or fixed.'**
  String get ai_scopeAllHint;

  /// No description provided for @ai_overwriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace human labels?'**
  String get ai_overwriteTitle;

  /// No description provided for @ai_overwriteBody.
  ///
  /// In en, this message translates to:
  /// **'{count} labels that people made or fixed will be replaced with AI answers. You can undo this run afterwards.'**
  String ai_overwriteBody(int count);

  /// No description provided for @ai_overwriteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get ai_overwriteConfirm;

  /// No description provided for @ai_undo.
  ///
  /// In en, this message translates to:
  /// **'Undo this AI run'**
  String get ai_undo;

  /// No description provided for @ai_undone.
  ///
  /// In en, this message translates to:
  /// **'Restored {count} items to how they were before the AI run.'**
  String ai_undone(int count);

  /// No description provided for @ai_undoKept.
  ///
  /// In en, this message translates to:
  /// **'{count} were left as they are because someone changed or approved them since.'**
  String ai_undoKept(int count);

  /// No description provided for @labeling_aiDraftBodyWorker.
  ///
  /// In en, this message translates to:
  /// **'If it is right, leave it; if not, fix it. A reviewer approves it after you submit.'**
  String get labeling_aiDraftBodyWorker;

  /// No description provided for @labeling_aiNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get labeling_aiNext;

  /// No description provided for @ai_reviewNow.
  ///
  /// In en, this message translates to:
  /// **'Review now'**
  String get ai_reviewNow;

  /// No description provided for @review_discardDrafts.
  ///
  /// In en, this message translates to:
  /// **'Discard shown AI drafts'**
  String get review_discardDrafts;

  /// No description provided for @review_discardDraftsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear the labels of {count} AI drafts that no one has changed? People\'s fixes are kept.'**
  String review_discardDraftsConfirm(int count);

  /// No description provided for @review_discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get review_discard;

  /// No description provided for @review_discarded.
  ///
  /// In en, this message translates to:
  /// **'Discarded {count} AI drafts.'**
  String review_discarded(int count);

  /// No description provided for @submit_aiDraft.
  ///
  /// In en, this message translates to:
  /// **'AI draft not checked yet'**
  String get submit_aiDraft;

  /// No description provided for @stage_empty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get stage_empty;

  /// No description provided for @stage_aiDraft.
  ///
  /// In en, this message translates to:
  /// **'AI draft'**
  String get stage_aiDraft;

  /// No description provided for @stage_labeled.
  ///
  /// In en, this message translates to:
  /// **'Labeled'**
  String get stage_labeled;

  /// No description provided for @stage_submitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get stage_submitted;

  /// No description provided for @stage_needsFix.
  ///
  /// In en, this message translates to:
  /// **'Needs fix'**
  String get stage_needsFix;

  /// No description provided for @stage_approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get stage_approved;

  /// No description provided for @stage_changed.
  ///
  /// In en, this message translates to:
  /// **'Changed after approval'**
  String get stage_changed;

  /// No description provided for @labeling_changedTitle.
  ///
  /// In en, this message translates to:
  /// **'This label changed after it was approved'**
  String get labeling_changedTitle;

  /// No description provided for @labeling_changedBody.
  ///
  /// In en, this message translates to:
  /// **'If you leave it like this, a reviewer will check it again.'**
  String get labeling_changedBody;

  /// No description provided for @review_sortLowConfidence.
  ///
  /// In en, this message translates to:
  /// **'Least confident first'**
  String get review_sortLowConfidence;

  /// No description provided for @review_confidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence {percent}%'**
  String review_confidence(int percent);

  /// No description provided for @review_noScore.
  ///
  /// In en, this message translates to:
  /// **'No score'**
  String get review_noScore;

  /// No description provided for @labeling_needsFixTitle.
  ///
  /// In en, this message translates to:
  /// **'The reviewer asked for a fix'**
  String get labeling_needsFixTitle;

  /// No description provided for @labeling_needsFixBody.
  ///
  /// In en, this message translates to:
  /// **'Fix the label and the reviewer will check it again.'**
  String get labeling_needsFixBody;

  /// No description provided for @labeling_needsFixSubmit.
  ///
  /// In en, this message translates to:
  /// **'Fix the label and submit it again for review.'**
  String get labeling_needsFixSubmit;

  /// No description provided for @labeling_fixedTitle.
  ///
  /// In en, this message translates to:
  /// **'Fixed, waiting for the reviewer'**
  String get labeling_fixedTitle;

  /// No description provided for @labeling_fixedBody.
  ///
  /// In en, this message translates to:
  /// **'It is done once the reviewer approves it.'**
  String get labeling_fixedBody;

  /// No description provided for @labeling_fixedSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit it again so the reviewer can approve it.'**
  String get labeling_fixedSubmit;

  /// No description provided for @review_fixedSinceFlag.
  ///
  /// In en, this message translates to:
  /// **'Fixed after the request'**
  String get review_fixedSinceFlag;

  /// No description provided for @export_unreviewedWarn.
  ///
  /// In en, this message translates to:
  /// **'{ai} unchecked AI drafts and {fix} items that need a fix will be included.'**
  String export_unreviewedWarn(int ai, int fix);

  /// No description provided for @cycle_review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get cycle_review;

  /// No description provided for @cycle_byHand.
  ///
  /// In en, this message translates to:
  /// **'Label by hand'**
  String get cycle_byHand;

  /// No description provided for @cycle_fixAgain.
  ///
  /// In en, this message translates to:
  /// **'Fix and resend'**
  String get cycle_fixAgain;

  /// No description provided for @cycle_changed.
  ///
  /// In en, this message translates to:
  /// **'Changed after approval: review again'**
  String get cycle_changed;

  /// No description provided for @guide_cycle_t.
  ///
  /// In en, this message translates to:
  /// **'From labeling to approval'**
  String get guide_cycle_t;

  /// No description provided for @guide_cycle_b.
  ///
  /// In en, this message translates to:
  /// **'Items sent back as needs fix go to review again once fixed. Changing an approved label sends it back to review.'**
  String get guide_cycle_b;

  /// No description provided for @firstSteps_cycle.
  ///
  /// In en, this message translates to:
  /// **'See the flow'**
  String get firstSteps_cycle;

  /// No description provided for @flow_kind.
  ///
  /// In en, this message translates to:
  /// **'Name and type'**
  String get flow_kind;

  /// No description provided for @flow_data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get flow_data;

  /// No description provided for @flow_classes.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get flow_classes;

  /// No description provided for @flow_labeling.
  ///
  /// In en, this message translates to:
  /// **'Labeling'**
  String get flow_labeling;

  /// No description provided for @flow_suggest.
  ///
  /// In en, this message translates to:
  /// **'Ideas from names'**
  String get flow_suggest;

  /// No description provided for @flow_invite.
  ///
  /// In en, this message translates to:
  /// **'Invite link'**
  String get flow_invite;

  /// No description provided for @flow_submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get flow_submit;

  /// No description provided for @flow_readOnly.
  ///
  /// In en, this message translates to:
  /// **'Read only'**
  String get flow_readOnly;

  /// No description provided for @flow_agent.
  ///
  /// In en, this message translates to:
  /// **'PC agent'**
  String get flow_agent;

  /// No description provided for @flow_import.
  ///
  /// In en, this message translates to:
  /// **'Import predictions'**
  String get flow_import;

  /// No description provided for @flow_examples.
  ///
  /// In en, this message translates to:
  /// **'Human examples'**
  String get flow_examples;

  /// No description provided for @flow_checkFix.
  ///
  /// In en, this message translates to:
  /// **'Check or fix'**
  String get flow_checkFix;

  /// No description provided for @guide_pc0_t.
  ///
  /// In en, this message translates to:
  /// **'The project at a glance'**
  String get guide_pc0_t;

  /// No description provided for @guide_pc0_b.
  ///
  /// In en, this message translates to:
  /// **'Set it up, label, review, export. Add data first and file names suggest your classes.'**
  String get guide_pc0_b;

  /// No description provided for @guide_cb0_t.
  ///
  /// In en, this message translates to:
  /// **'Working together at a glance'**
  String get guide_cb0_t;

  /// No description provided for @guide_cb0_b.
  ///
  /// In en, this message translates to:
  /// **'The owner invites members with a link. Reviewers approve what editors submit, or send it back.'**
  String get guide_cb0_b;

  /// No description provided for @guide_ai0_t.
  ///
  /// In en, this message translates to:
  /// **'AI drafts at a glance'**
  String get guide_ai0_t;

  /// No description provided for @guide_ai0_b.
  ///
  /// In en, this message translates to:
  /// **'Whichever way you run it, results arrive as AI drafts. A person\'s check or fix turns them into labels. A few human labels as examples help the AI match.'**
  String get guide_ai0_b;

  /// No description provided for @guide_title_ai.
  ///
  /// In en, this message translates to:
  /// **'Using AI drafts'**
  String get guide_title_ai;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'en',
    'es',
    'hi',
    'ja',
    'ko',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'hi':
      return AppLocalizationsHi();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
