// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get app_title => 'Zae-Labeler: Data Labeling App';

  @override
  String get common_ok => 'OK';

  @override
  String get common_cancel => 'Cancel';

  @override
  String get common_error => 'Error';

  @override
  String get common_warning => 'Warning';

  @override
  String get common_loading => 'Loading';

  @override
  String get common_success => 'Success';

  @override
  String get splashPage_start => 'Click to Start';

  @override
  String get splashPage_error =>
      'e-mail is already registered. Please try another authentication method.';

  @override
  String get splashPage_google => 'Google Login';

  @override
  String get splashPage_github => 'Github Login';

  @override
  String get splashPage_guest => 'Guest Login';

  @override
  String get splashPage_guest_guide => 'Guest Mode';

  @override
  String get splashPage_guest_message =>
      'Guest mode redirects to external links, which are nightly versions. \nIn guest mode, your work is saved in the web browser, and your work may be deleted. \nDo you want to move?';

  @override
  String get splashPage_guest_cancel => 'No';

  @override
  String get splashPage_guest_confirm => 'Yes';

  @override
  String get projectList_title => 'Projects';

  @override
  String get projectList_empty =>
      'No projects available. Please create a project.';

  @override
  String get appbar_refresh => 'Refresh';

  @override
  String get appbar_language => 'Select Language';

  @override
  String get appbar_project_create => 'Create Project';

  @override
  String get appbar_project_import => 'Import Project';

  @override
  String get projectTile_mode => 'MODE';

  @override
  String get projectTile_label => 'Labeling';

  @override
  String get projectTile_edit => 'Edit';

  @override
  String get projectTile_download => 'Download project file';

  @override
  String get projectTile_delete => 'Delete';

  @override
  String get projectTile_deleteEnsure =>
      'Are you sure you want to delete the project?';

  @override
  String get projectTile_deleteMessage => 'Project deleted successfully';

  @override
  String get configPage_title_create => 'Create New Project';

  @override
  String get configPage_title_edit => 'Edit Project';

  @override
  String get configPage_project_name => 'Project Name';

  @override
  String get configPage_labeling_mode => 'Labeling Mode';

  @override
  String get configPage_classes => 'Classes';

  @override
  String get configPage_dataList => 'Data List';

  @override
  String get configPage_confirm => 'Confirm';

  @override
  String get progressBar_complete => 'labeled';

  @override
  String get progressBar_incomplete => 'not labeled';

  @override
  String get progressBar_warning => 'warning';

  @override
  String labeling_status_summary(
    Object complete,
    Object warning,
    Object incomplete,
  ) {
    return 'Labeled: $complete  |  Warning: $warning  |  Not labeled: $incomplete';
  }

  @override
  String get navigation_prev => 'Prev';

  @override
  String get navigation_next => 'Next';

  @override
  String get project_name => 'Project Name';

  @override
  String get labeling_mode => 'Labeling Mode';

  @override
  String get add_class => 'Add Class';

  @override
  String get class_list => 'Class List';

  @override
  String get save_project => 'Save Project';

  @override
  String get select_directory => 'Select Directory';

  @override
  String get upload_file => 'Upload File';

  @override
  String get message_import_project_failed => 'Failed to import project.';

  @override
  String get message_import_project_success => 'Project imported successfully.';

  @override
  String get common_retry => 'Retry';

  @override
  String get common_add => 'Add';

  @override
  String get app_startFailed => 'The app couldn\'t start.';

  @override
  String get appbar_theme => 'Theme';

  @override
  String get appbar_refreshProgress => 'Refresh progress';

  @override
  String get theme_system => 'System';

  @override
  String get theme_light => 'Light';

  @override
  String get theme_dark => 'Dark';

  @override
  String get mode_singleClassification => 'Classify each item (pick one)';

  @override
  String get mode_multiClassification => 'Classify each item (multiple)';

  @override
  String get mode_crossClassification => 'Compare pairs';

  @override
  String get mode_singleClassSegmentation => 'Paint areas (yes/no)';

  @override
  String get mode_multiClassSegmentation => 'Paint areas (several classes)';

  @override
  String projectList_loadFailed(String error) {
    return 'Couldn\'t load projects: $error';
  }

  @override
  String projectTile_downloadFailed(String error) {
    return 'Download failed: $error';
  }

  @override
  String get configPage_className => 'Class name';

  @override
  String get configPage_selectFiles => 'Select files';

  @override
  String get configPage_selectDirectory => 'Select data folder';

  @override
  String get configPage_saving => 'Saving…';

  @override
  String get configPage_saveFailed => 'The project couldn\'t be saved.';

  @override
  String configPage_created(String name) {
    return 'Created project \"$name\".';
  }

  @override
  String configPage_updated(String name) {
    return 'Updated project \"$name\".';
  }

  @override
  String get configPage_nameRequired => 'Please enter a project name.';

  @override
  String get labeling_initFailed => 'Couldn\'t open the labeling screen.';

  @override
  String get labeling_noData => 'There is no data to label.';

  @override
  String get labeling_crossNeedsTwo =>
      'Cross classification needs at least two data items.';

  @override
  String get labeling_exportZip => 'Download labels (ZIP)';

  @override
  String get labeling_exportDone => 'Labels exported.';

  @override
  String labeling_exportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String labeling_position(String position, String name) {
    return 'Item $position, $name';
  }

  @override
  String get segmentation_eraser => 'Eraser';

  @override
  String get segmentation_clear => 'Clear labels';

  @override
  String get viewer_noImage => 'No image to show.';

  @override
  String get viewer_noJson => 'No JSON loaded.';

  @override
  String get viewer_emptyJson => 'This JSON is empty.';

  @override
  String get viewer_unsupported => 'This file type isn\'t supported.';

  @override
  String get notFound_title => 'Page not found';

  @override
  String get notFound_message =>
      'This page doesn\'t exist.\nGoing home in 5 seconds.';

  @override
  String get notFound_goHome => 'Go home now';

  @override
  String get common_close => 'Close';

  @override
  String get labeling_classes => 'Classes';

  @override
  String get labeling_autoAdvance => 'Go to next after labeling';

  @override
  String get labeling_nextIncomplete => 'Next unlabeled';

  @override
  String get labeling_allComplete => 'Every item is labeled.';

  @override
  String get labeling_saving => 'Saving…';

  @override
  String get labeling_saved => 'Saved';

  @override
  String get labeling_saveFailed => 'Save failed';

  @override
  String get labeling_shortcuts => 'Keyboard shortcuts';

  @override
  String get labeling_source => 'Reference';

  @override
  String get labeling_target => 'Compared';

  @override
  String get shortcut_prevNext => 'Previous / next item';

  @override
  String get shortcut_firstLast => 'First / last item';

  @override
  String get shortcut_nextIncomplete => 'Next item without a label';

  @override
  String get shortcut_selectClass => 'Select class 1–9';

  @override
  String get shortcut_help => 'Show shortcuts';

  @override
  String get shortcut_zoom => 'Zoom in/out (drag with wheel to pan)';

  @override
  String get shortcut_eraser => 'Toggle eraser';

  @override
  String get shortcut_segTools => 'Brush / fill / edge trace';

  @override
  String get shortcut_edgeClose => 'Edge trace: fill / cancel';

  @override
  String get shortcut_brush => 'Smaller / larger brush';

  @override
  String get shortcut_undoRedo => 'Undo / redo';

  @override
  String get segmentation_brushSize => 'Brush size';

  @override
  String get segmentation_resolution => 'Mask detail (cells per side)';

  @override
  String get segmentation_toolBrush => 'Brush';

  @override
  String get segmentation_toolFill => 'Fill';

  @override
  String get segmentation_toolEdge => 'Edge trace';

  @override
  String get segmentation_fillHint =>
      'Click a point — the fill spreads to connected similar cells.';

  @override
  String get segmentation_fillByColor => 'Image color';

  @override
  String get segmentation_fillByMask => 'Painted area';

  @override
  String get segmentation_tolerance => 'Color tolerance';

  @override
  String get segmentation_edgeHint =>
      'Click points along an object edge; the line snaps to the edge. Click the first point or press Enter to fill the inside. Backspace removes the last point, Esc cancels.';

  @override
  String get segmentation_edgeClose => 'Fill outline';

  @override
  String get segmentation_opacity => 'Mask opacity';

  @override
  String get segmentation_undo => 'Undo';

  @override
  String get segmentation_redo => 'Redo';

  @override
  String get segmentation_clearConfirm => 'Clear every label on this item?';

  @override
  String get projectList_new => 'New project';

  @override
  String get projectList_search => 'Search projects';

  @override
  String get projectList_sort => 'Sort';

  @override
  String get sort_default => 'Default order';

  @override
  String get sort_name => 'Name';

  @override
  String projectList_noMatch(String query) {
    return 'No projects match \"$query\".';
  }

  @override
  String get projectList_emptyTitle => 'No projects yet';

  @override
  String get projectList_emptyBody =>
      'A project holds the images or text you want to label and the names you will tag them with. New here? Try the sample first.';

  @override
  String projectTile_dataCount(int count) {
    return '$count items';
  }

  @override
  String projectTile_classCount(int count) {
    return '$count classes';
  }

  @override
  String get projectTile_more => 'More actions';

  @override
  String get projectTile_files => 'Export & backup';

  @override
  String get projectTile_exportHint => 'COCO, YOLO and other training formats';

  @override
  String get projectTile_downloadHint =>
      'Settings and labels in one file, to import on another device';

  @override
  String projectTile_progress(int complete, int total) {
    return 'Labeled $complete / $total';
  }

  @override
  String get account_signedOut => 'Not signed in';

  @override
  String get account_localOnly => 'Projects are saved on this device only.';

  @override
  String get account_syncInfo =>
      'Sign in to continue your projects and labels on any device.\nData files stay on each device.';

  @override
  String get account_signIn => 'Sign in';

  @override
  String get account_signOut => 'Sign out';

  @override
  String get account_signOutConfirm =>
      'Sign out? Projects saved to your account stay there.';

  @override
  String get account_google => 'Continue with Google';

  @override
  String get account_github => 'Continue with GitHub';

  @override
  String get account_menu => 'Account';

  @override
  String get settings_title => 'Settings';

  @override
  String get settings_appearance => 'Appearance';

  @override
  String get settings_language => 'Language';

  @override
  String get settings_labeling => 'Labeling';

  @override
  String get settings_about => 'About';

  @override
  String get settings_build => 'Build';

  @override
  String get settings_help => 'Show the welcome guide again';

  @override
  String get common_back => 'Back';

  @override
  String get configPage_stepBasics => 'Name & mode';

  @override
  String get configPage_stepData => 'Data';

  @override
  String get configPage_create => 'Create project';

  @override
  String get configPage_classHint =>
      'Classes are the names you will tag items with (e.g. cat, dog). Type one and press Enter, or paste a comma-separated list.';

  @override
  String get configPage_classOrderHint =>
      'Tap a name to rename it, drag to reorder. The first nine get the 1–9 shortcuts.';

  @override
  String get configPage_noClasses => 'No classes yet.';

  @override
  String get configPage_noData =>
      'No data yet. Add the files you want to label.';

  @override
  String get configPage_clearData => 'Remove all';

  @override
  String configPage_clearDataConfirm(int count) {
    return 'Remove all $count items from this project?';
  }

  @override
  String get configPage_modeChangeTitle => 'Change the labeling mode?';

  @override
  String configPage_modeChangeBody(int count) {
    return '$count saved labels will be deleted. This can\'t be undone.';
  }

  @override
  String get configPage_modeChange => 'Change mode';

  @override
  String get mode_desc_singleClassification =>
      'Pick exactly one class for each item.';

  @override
  String get mode_desc_multiClassification =>
      'Pick any number of classes for each item.';

  @override
  String get mode_desc_crossClassification =>
      'Compare two items at a time and label how they relate.';

  @override
  String get mode_desc_singleClassSegmentation =>
      'Paint where one class is present (binary mask).';

  @override
  String get mode_desc_multiClassSegmentation =>
      'Paint areas; each pixel gets one of several classes.';

  @override
  String get fileType_image => 'Images';

  @override
  String get fileType_series => 'Time series';

  @override
  String get fileType_object => 'JSON';

  @override
  String get fileType_other => 'Other';

  @override
  String get splash_tagline => 'Data labeling, right in your browser';

  @override
  String get splash_continueGuest => 'Continue without signing in';

  @override
  String get splash_guestInfo =>
      'Without signing in, projects and labels are saved only in this browser.';

  @override
  String splash_conflict(String email) {
    return '$email is already registered with another sign-in method. Sign in with that method first.';
  }

  @override
  String get common_gotIt => 'Got it';

  @override
  String get export_title => 'Export labels';

  @override
  String get export_formats => 'Formats';

  @override
  String get export_formatsHint =>
      'Pick one or more. Several formats are bundled into one ZIP.';

  @override
  String get export_options => 'Options';

  @override
  String get export_includeData => 'Include original data files';

  @override
  String get export_includeDataHint =>
      'Adds them to a data/ folder in the ZIP.';

  @override
  String get export_labeledOnly => 'Only labeled items';

  @override
  String get export_resultZip => 'You\'ll get one ZIP file.';

  @override
  String get export_resultSingle => 'You\'ll get a single file.';

  @override
  String get export_browserNote =>
      'Files are made in your browser and are not uploaded anywhere.';

  @override
  String get export_run => 'Export';

  @override
  String get export_running => 'Preparing…';

  @override
  String export_done(String name) {
    return 'Exported $name.';
  }

  @override
  String get export_noFormat => 'Pick at least one format.';

  @override
  String get fmt_appJson => 'ZAE Labeler JSON';

  @override
  String get fmt_appJson_desc =>
      'App format with everything; can be imported again.';

  @override
  String get fmt_csv => 'CSV';

  @override
  String get fmt_csv_desc =>
      'One row per item (per box, polygon, or object for shape modes). Opens in Excel.';

  @override
  String get fmt_jsonl => 'JSON Lines';

  @override
  String get fmt_jsonl_desc => 'One item per line, handy for scripts.';

  @override
  String get fmt_oneHotCsv => 'One-hot CSV';

  @override
  String get fmt_oneHotCsv_desc =>
      'A 0/1 column per class, ready for training.';

  @override
  String get fmt_classFolders => 'Folder per class';

  @override
  String get fmt_classFolders_desc =>
      'Original files sorted into class folders, for image classification training.';

  @override
  String get fmt_pairCsv => 'Pairs CSV';

  @override
  String get fmt_pairCsv_desc =>
      'Reference, compared file and relation per row.';

  @override
  String get fmt_maskPng => 'Mask PNG';

  @override
  String get fmt_maskPng_desc =>
      'Masks at the original image size; pixel value = class number (see classes.csv).';

  @override
  String get fmt_coco => 'COCO JSON';

  @override
  String get fmt_coco_desc =>
      'COCO annotations: RLE masks for segmentation, boxes, polygons, or keypoints.';

  @override
  String get sync_title => 'Cloud sync';

  @override
  String get sync_desc =>
      'Your work is always saved in this browser first. With sync on, changes are uploaded when you press Sync now, leave the labeling screen or switch away from the tab.';

  @override
  String get sync_needSignIn => 'Sign in to use cloud sync.';

  @override
  String get sync_now => 'Sync now';

  @override
  String get sync_syncing => 'Syncing…';

  @override
  String sync_lastSynced(String time) {
    return 'Last synced $time';
  }

  @override
  String get sync_never => 'Not synced yet';

  @override
  String sync_pending(int count) {
    return '$count projects have changes to upload';
  }

  @override
  String get sync_upToDate => 'Up to date';

  @override
  String sync_failed(String error) {
    return 'Sync failed: $error';
  }

  @override
  String get sync_done => 'Synced';

  @override
  String get sync_off => 'Cloud sync is off';

  @override
  String get session_title => 'Stay signed in';

  @override
  String get session_hint =>
      'Signs you out after this long without using the app.';

  @override
  String get session_browser => 'Until the browser closes';

  @override
  String get session_days1 => '1 day';

  @override
  String get session_days7 => '7 days';

  @override
  String get session_days30 => '30 days';

  @override
  String get session_forever => 'Until I sign out';

  @override
  String get session_clearOnSignOut =>
      'Clear this device\'s projects when signing out';

  @override
  String get session_clearHint =>
      'Changes are uploaded first. Data files (images, etc.) are not in the cloud and must be picked again.';

  @override
  String get session_clearNeedsSync =>
      'Turn on cloud sync to use this, so nothing is lost.';

  @override
  String get session_signOutSyncFailed =>
      'Couldn\'t upload your changes, so you are still signed in and nothing was cleared.';

  @override
  String get session_cleared =>
      'Signed out and cleared this device\'s projects.';

  @override
  String get data_linkFolder => 'Link a folder';

  @override
  String get data_linkFolderHint =>
      'Reads files straight from a folder without copying (Chrome, Edge).';

  @override
  String get data_filesHint => 'Copies the files into this browser.';

  @override
  String get data_addUrls => 'Add URLs';

  @override
  String get data_urlsTitle => 'Add data by URL';

  @override
  String get data_urlsHint =>
      'One http(s) address per line. The server must allow access from this site (CORS).';

  @override
  String data_added(int count) {
    return 'Added $count items.';
  }

  @override
  String get folder_gateTitle => 'Allow access to the linked folder';

  @override
  String get folder_gateBody =>
      'This project reads files directly from a folder on your computer. After the browser restarts it asks for permission once more.';

  @override
  String get folder_allow => 'Allow access';

  @override
  String get folder_relink => 'Link the folder again';

  @override
  String get folder_missing =>
      'This browser has no link to this folder (for example, the project was made on another device). Pick the same folder again.';

  @override
  String get folder_unsupported =>
      'This browser can\'t open linked folders. Use Chrome or Edge on a computer.';

  @override
  String get folder_continue => 'Continue without them';

  @override
  String get folder_ready => 'Ready';

  @override
  String get folder_unknown => 'Linked folder';

  @override
  String get mode_boundingBox => 'Boxes';

  @override
  String get mode_desc_boundingBox =>
      'Draw boxes around objects and give each a class.';

  @override
  String get fmt_yolo => 'YOLO';

  @override
  String get fmt_yolo_desc =>
      'One .txt per image (boxes; polygons as YOLO-seg; keypoints as YOLO-pose), plus classes.txt.';

  @override
  String get bbox_boxes => 'Boxes';

  @override
  String get bbox_hint =>
      'Drag to draw, Tap to select (tap again for overlapping boxes), Drag handles or edges to resize, inside to move';

  @override
  String get bbox_noBoxes => 'No boxes yet. Drag on the image to draw one.';

  @override
  String get bbox_clear => 'Clear boxes';

  @override
  String get bbox_clearConfirm => 'Remove every box on this item?';

  @override
  String get shortcut_deleteBox => 'Delete the selected box';

  @override
  String get shortcut_deselect => 'Deselect';

  @override
  String get shortcut_boxClass =>
      'Set the class (also changes the selected box)';

  @override
  String get review_title => 'Review & stats';

  @override
  String get review_needsFix => 'Needs fix';

  @override
  String get review_note => 'Note';

  @override
  String get review_noteHint => 'What needs fixing? (optional)';

  @override
  String get review_approved => 'Approved';

  @override
  String get review_approve => 'Approve';

  @override
  String get review_markNeedsFix => 'Needs fix';

  @override
  String get review_clear => 'Clear mark';

  @override
  String get review_markTooltip => 'Review mark';

  @override
  String get review_unreviewed => 'Unreviewed';

  @override
  String get review_all => 'All';

  @override
  String get review_overview => 'Overview';

  @override
  String get review_classes => 'Class distribution';

  @override
  String get review_items => 'Items';

  @override
  String review_itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String review_boxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boxes',
      one: '1 box',
    );
    return '$_temp0';
  }

  @override
  String review_cellsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cells',
      one: '1 cell',
    );
    return '$_temp0';
  }

  @override
  String get review_unknownClass => 'Not in the project\'s classes';

  @override
  String get review_allClasses => 'All classes';

  @override
  String get review_search => 'Search by name';

  @override
  String get review_noMatch => 'No items match the filters.';

  @override
  String get review_approveShown => 'Approve shown';

  @override
  String review_approveShownConfirm(Object count) {
    return 'Mark $count labeled items in this list as approved?';
  }

  @override
  String get review_nothingToApprove =>
      'No labeled, unreviewed items in this list.';

  @override
  String get review_noLabel => 'No label';

  @override
  String review_reviewedOf(Object done, Object total) {
    return '$done / $total reviewed';
  }

  @override
  String get review_status => 'Status';

  @override
  String get review_reviewFilter => 'Review';

  @override
  String get review_clearFilters => 'Clear filters';

  @override
  String get status_complete => 'Labeled';

  @override
  String get status_warning => 'Warning';

  @override
  String get status_incomplete => 'Not labeled';

  @override
  String get shortcut_reviewApprove => 'Mark approved (press again to clear)';

  @override
  String get shortcut_reviewNeedsFix => 'Mark needs fix (press again to clear)';

  @override
  String get review_class => 'Class';

  @override
  String get export_approvedOnly => 'Approved items only';

  @override
  String export_approvedOnlyHint(int count) {
    return '$count items marked approved in review';
  }

  @override
  String get review_aiSuggested => 'AI suggestion';

  @override
  String get agent_title => 'Connect an AI agent';

  @override
  String get agent_intro =>
      'Let an AI agent you already use (Claude, Cursor, VS Code and others) look at your data and suggest labels. The agent connects to this tab through a small helper on this computer — no server in between. Images the agent looks at are sent to that agent\'s AI service.';

  @override
  String get agent_toggle => 'Connect this tab';

  @override
  String get agent_statusOff => 'Off';

  @override
  String get agent_statusSearching =>
      'Waiting for an agent app. Add zae-labeler to your agent below and keep the app open.';

  @override
  String agent_statusConnected(String client) {
    return 'Connected to $client';
  }

  @override
  String get agent_statusConnectedUnknown => 'Connected';

  @override
  String get agent_statusReplaced =>
      'Another zae-labeler tab took over the connection.';

  @override
  String get agent_statusUnsupported =>
      'Use it on a computer: a desktop browser (Chrome, Edge) or the desktop app.';

  @override
  String get agent_takeBack => 'Use this tab';

  @override
  String get agent_permissionHint =>
      'The first time, the browser may ask to allow access to devices on your local network. Choose Allow — it only talks to the agent helper on this computer.';

  @override
  String get agent_installTitle => '1. Add zae-labeler to your agent';

  @override
  String get agent_installOnce => 'Once per app. Pick the one you use.';

  @override
  String get agent_claudeDesktopDesc =>
      'Download the extension and open the file — Claude Desktop installs it.';

  @override
  String get agent_download => 'Download extension';

  @override
  String get agent_deepLinkDesc =>
      'Opens the app and asks to add zae-labeler. If nothing happens, install the app first.';

  @override
  String agent_addTo(String app) {
    return 'Add to $app';
  }

  @override
  String get agent_getApp => 'Get the app';

  @override
  String get agent_runInTerminal => 'Run in a terminal:';

  @override
  String get agent_otherApps => 'Other apps';

  @override
  String get agent_otherAppsDesc =>
      'Add this to the app\'s MCP server settings:';

  @override
  String get agent_nodeHint =>
      'Cursor, VS Code and terminal setups need Node.js 18 or later (Claude doesn\'t).';

  @override
  String get agent_useTitle => '2. Ask your agent';

  @override
  String get agent_reviewHint =>
      'Labels the agent saves are marked “AI suggestion” on the review screen for you to check.';

  @override
  String agent_examplePrompt(String project) {
    return 'Use zae-labeler to label the unlabeled items in my project “$project”.';
  }

  @override
  String get agent_examplePromptAny =>
      'Use zae-labeler to label the unlabeled items in my project.';

  @override
  String get agent_askHint => 'You can also ask about a project:';

  @override
  String agent_exampleQuestion(String project) {
    return 'Ask zae-labeler where my project “$project” stands and what I should do next.';
  }

  @override
  String get agent_exampleQuestionAny =>
      'Ask zae-labeler where my project stands and what I should do next.';

  @override
  String get agent_copy => 'Copy';

  @override
  String get agent_copied => 'Copied';

  @override
  String get agent_activity => 'Activity';

  @override
  String get agent_activityEmpty => 'Nothing yet.';

  @override
  String get agent_clear => 'Clear';

  @override
  String get data_dropHere => 'Drop to add data';

  @override
  String get data_dropHint =>
      'You can also drag files, a folder or a ZIP here.';

  @override
  String get predict_import => 'Import labels';

  @override
  String get predict_formats =>
      'JSON, JSONL, CSV, COCO, YOLO, Pascal VOC, Label Studio or a ZIP of them';

  @override
  String predict_found(int count) {
    return 'Labels that match your data: $count';
  }

  @override
  String predict_existing(int count) {
    return 'Items that already have a label: $count';
  }

  @override
  String get predict_overwrite => 'Replace existing labels';

  @override
  String get predict_approvedKept =>
      'Imported labels are marked “AI suggestion” for review. Labels you approved are never replaced.';

  @override
  String predict_unmatched(int count) {
    return 'Names not found in this project: $count';
  }

  @override
  String predict_invalid(int count) {
    return 'Predictions that could not be read: $count';
  }

  @override
  String get predict_notFound => 'not found';

  @override
  String get predict_nothing => 'No predictions match this project\'s data.';

  @override
  String predict_importCount(int count) {
    return 'Import $count';
  }

  @override
  String predict_done(int count) {
    return 'Imported $count labels as AI suggestions';
  }

  @override
  String predict_failed(String error) {
    return 'Could not read the file: $error';
  }

  @override
  String get ai_autoLabel => 'AI auto-label';

  @override
  String get ai_keyLabel => 'Anthropic API key';

  @override
  String get ai_keyHelp =>
      'Create a key at platform.claude.com. It is kept only in this browser and removed when you sign out. Usage is billed to the key\'s account.';

  @override
  String get ai_privacy =>
      'The files are sent from this device straight to Anthropic, not through our servers.';

  @override
  String get ai_model => 'Model';

  @override
  String get ai_modelHint =>
      'Opus is the most accurate; Haiku is the cheapest.';

  @override
  String get ai_forgetKey => 'Forget key';

  @override
  String ai_scopeUnlabeled(int count) {
    return 'Unlabeled items ($count)';
  }

  @override
  String ai_scopeAll(int count) {
    return 'Everything not approved, including human labels ($count)';
  }

  @override
  String get ai_limit => 'How many';

  @override
  String get ai_limitAll => 'All';

  @override
  String get ai_start => 'Start';

  @override
  String get ai_stop => 'Stop';

  @override
  String ai_progress(int done, int total, int saved) {
    return '$done of $total, $saved saved';
  }

  @override
  String ai_failedCount(int count) {
    return '$count failed';
  }

  @override
  String ai_stopped(String error) {
    return 'Stopped: $error';
  }

  @override
  String ai_finished(int count) {
    return 'Saved $count labels as AI suggestions. Review them on this page.';
  }

  @override
  String get ai_nothing => 'There is nothing to label.';

  @override
  String get mode_polygon => 'Polygons';

  @override
  String get mode_desc_polygon =>
      'Outline objects with polygons and give each a class.';

  @override
  String get mode_keypoint => 'Keypoints';

  @override
  String get mode_desc_keypoint =>
      'Place named points (e.g. joints, landmarks) on each object. The classes are the point names.';

  @override
  String get keypoint_nameLabel => 'Keypoint name';

  @override
  String get keypoint_nameHint =>
      'Add the point names in order, e.g. nose, left_eye, right_eye. Each object gets one of each.';

  @override
  String review_polygonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count polygons',
      one: '1 polygon',
    );
    return '$_temp0';
  }

  @override
  String get polygon_polygons => 'Polygons';

  @override
  String get polygon_hint =>
      'Click to add points, click the first point or press Enter to close, click a shape to select, drag a point to move it';

  @override
  String get polygon_noPolygons =>
      'No polygons yet. Click on the image to start one.';

  @override
  String get polygon_clear => 'Clear polygons';

  @override
  String get polygon_clearConfirm => 'Remove every polygon on this item?';

  @override
  String get polygon_finish => 'Close shape';

  @override
  String get polygon_cancel => 'Cancel shape';

  @override
  String polygon_points(int count) {
    return '$count points';
  }

  @override
  String get shortcut_finishPolygon => 'Close the shape being drawn';

  @override
  String get shortcut_polygonEsc => 'Cancel the shape being drawn, or deselect';

  @override
  String get keypoint_hint =>
      'Pick a point name, then click on the image, the next missing point is picked for you, drag a point to move it';

  @override
  String keypoint_object(int n) {
    return 'Object $n';
  }

  @override
  String get keypoint_addObject => 'New object';

  @override
  String get keypoint_deleteObject => 'Delete object';

  @override
  String get keypoint_hidden => 'Hidden';

  @override
  String keypoint_placed(int placed, int total) {
    return '$placed/$total points';
  }

  @override
  String get keypoint_clear => 'Clear objects';

  @override
  String get keypoint_clearConfirm => 'Remove every object on this item?';

  @override
  String get keypoint_noNames =>
      'Add keypoint names in the project settings first.';

  @override
  String get shortcut_deletePoint => 'Delete the selected point';

  @override
  String get shortcut_toggleHidden =>
      'Mark the selected point hidden / visible';

  @override
  String get shortcut_newObject => 'Start a new object';

  @override
  String get shortcut_deletePolygon => 'Delete the selected polygon';

  @override
  String get ai_defaultModel => 'Default model for AI auto-label';

  @override
  String get ai_keySaved => 'API key saved in this browser';

  @override
  String get ai_keyNone =>
      'No API key saved. Enter one when you start AI auto-label on the review page.';

  @override
  String get agent_skillTitle => 'Claude Code skill (optional)';

  @override
  String get agent_skillDesc =>
      'Installs a labeling guide as a Claude Code skill (~/.claude/skills/zae-labeler), so Claude follows the same steps and rules every time. Run in a terminal:';

  @override
  String get agent_promptsHint =>
      'Agents that support MCP prompts also offer “label_project”, “fix_flagged”, “project_status” and “review_disputes” (for example /mcp__zae-labeler__label_project in Claude Code). They carry the full guide.';

  @override
  String get fileType_text => 'Text';

  @override
  String get mode_textSpan => 'Text ranges';

  @override
  String get mode_desc_textSpan =>
      'Select words in .txt / .md documents and tag them with a class (named entities, keywords, PII…).';

  @override
  String get textSpan_notText =>
      'This item is not a text file. Text span labeling works with .txt and .md files.';

  @override
  String get textSpan_hint =>
      'Drag over words in the text, then click a class (or press 1–9 / Enter). Click a tagged span to select it; click another class to change it or press Delete to remove it.';

  @override
  String get textSpan_delete => 'Delete span';

  @override
  String get textSpan_clear => 'Clear spans';

  @override
  String get textSpan_clearConfirm => 'Remove every span on this item?';

  @override
  String textSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spans',
      one: '1 span',
      zero: 'No spans yet',
    );
    return '$_temp0';
  }

  @override
  String get shortcut_tagSpan => 'Tag the selected words';

  @override
  String get common_more => 'More';

  @override
  String get segmentation_advanced => 'Advanced settings';

  @override
  String get segmentation_settings => 'Tool settings';

  @override
  String get segmentation_inputHintDesktop =>
      'Wheel: zoom, Shift+wheel: brush size, wheel-drag: pan, right-click or wheel-click: quick menu';

  @override
  String get segmentation_inputHintTouch =>
      'Long-press: quick menu, two fingers: zoom and move';

  @override
  String get key_wheel => 'Wheel';

  @override
  String get key_rightClick => 'Right click';

  @override
  String get key_middleClick => 'Wheel click';

  @override
  String get shortcut_brushWheel => 'Brush size (fill: tolerance)';

  @override
  String get shortcut_quickMenu => 'Quick tool menu (touch: long-press)';

  @override
  String get itemBrowser_title => 'Items';

  @override
  String get itemBrowser_open => 'Browse items';

  @override
  String get itemBrowser_search => 'File name, number, or note';

  @override
  String get itemBrowser_all => 'All';

  @override
  String get itemBrowser_empty => 'No matching items.';

  @override
  String get itemBrowser_list => 'List';

  @override
  String get itemBrowser_grid => 'Thumbnails';

  @override
  String itemBrowser_count(int shown, int total) {
    return '$shown of $total';
  }

  @override
  String get shortcut_itemBrowser => 'Browse items (search, filter)';

  @override
  String get activity_title => 'Activity';

  @override
  String get activity_open => 'View activity';

  @override
  String get activity_progress => 'Progress over time';

  @override
  String get activity_noProgress =>
      'No progress recorded yet. It is recorded daily as you label.';

  @override
  String get activity_today => 'Today';

  @override
  String get activity_yesterday => 'Yesterday';

  @override
  String activity_todayDelta(int n) {
    return '+$n today';
  }

  @override
  String get activity_people => 'Contributors';

  @override
  String get activity_everyone => 'Everyone';

  @override
  String get activity_me => 'Me (this device)';

  @override
  String get activity_agent => 'PC agent';

  @override
  String get activity_unknownUser => 'Unknown user';

  @override
  String get activity_empty => 'No activity yet.';

  @override
  String get activity_loadMore => 'Load older activity';

  @override
  String activity_labeled(String name) {
    return 'Labeled $name';
  }

  @override
  String activity_cleared(String name) {
    return 'Cleared label on $name';
  }

  @override
  String activity_reviewApproved(String name) {
    return 'Approved $name';
  }

  @override
  String activity_reviewNeedsFix(String name) {
    return 'Marked $name as needs fix';
  }

  @override
  String activity_reviewAiSuggested(String name) {
    return 'Marked $name as AI suggestion';
  }

  @override
  String activity_reviewCleared(String name) {
    return 'Cleared review mark on $name';
  }

  @override
  String activity_items(int count) {
    return '$count items';
  }

  @override
  String activity_predictionsImported(int count) {
    return 'Imported $count predictions';
  }

  @override
  String activity_agentLabeled(int count) {
    return 'Agent saved $count labels';
  }

  @override
  String get activity_justNow => 'just now';

  @override
  String activity_minutesAgo(int n) {
    return '$n min ago';
  }

  @override
  String activity_hoursAgo(int n) {
    return '$n h ago';
  }

  @override
  String activity_daysAgo(int n) {
    return '$n days ago';
  }

  @override
  String activity_last(String when) {
    return 'Last activity $when';
  }

  @override
  String activity_lastBy(String when, String who) {
    return 'Last activity $when, $who';
  }

  @override
  String get activity_recent => 'Recent activity';

  @override
  String get canvas_inputHintDesktop =>
      'Right-click / wheel-click: quick menu, Wheel: zoom, Wheel-drag: pan';

  @override
  String get canvas_inputHintTouch =>
      'Long-press: quick menu, Two fingers: zoom / pan';

  @override
  String get canvas_removeLastPoint => 'Remove last point';

  @override
  String get canvas_objects => 'List';

  @override
  String get classify_swipeHint =>
      'Swipe left/right to move between items, Pinch to zoom';

  @override
  String get classify_wheelHint => 'Wheel: zoom, ←/→: previous / next';

  @override
  String textSpan_tagAs(String name) {
    return 'Tag as $name';
  }

  @override
  String get textSpan_inputHintTouch =>
      'Select words, then tap a class (also in the selection menu). Tap a highlighted span to select it.';

  @override
  String get review_keyboardHint =>
      '↑↓ / J K: move, Enter: open, A: approve, F: needs fix';

  @override
  String get review_swipeHint =>
      'Swipe right to approve, left to mark needs fix';

  @override
  String get configPage_changeMode => 'Switch to another mode';

  @override
  String get configPage_hideModes => 'Hide other modes';

  @override
  String get configPage_submitShortcut => 'Ctrl/⌘+Enter';

  @override
  String get agent_heroOff => 'Connection is off';

  @override
  String get agent_heroOffDesc =>
      'Turn it on to connect this tab to the agent app on this computer.';

  @override
  String get agent_heroWaiting => 'Waiting for your agent app';

  @override
  String get agent_heroWaitingDesc =>
      'It connects automatically while the agent app is running. If it was already open, quit and reopen it.';

  @override
  String get agent_heroConnectedDesc =>
      'Ask your agent to label — results show up in Review as AI suggestions.';

  @override
  String get agent_turnOn => 'Turn on';

  @override
  String get agent_turnOff => 'Turn off';

  @override
  String get agent_pickApp => '1. Pick your agent app';

  @override
  String get agent_pickAppHint =>
      'Use this if you don\'t have Node.js or want to add just one app.';

  @override
  String get agent_stepsDesktop =>
      'Download the extension, open the file, and choose Install in the Claude app.';

  @override
  String get agent_stepsTerminal => 'Paste this into a terminal and run it.';

  @override
  String get agent_withSkill => 'Also install the labeling guide (skill)';

  @override
  String get agent_afterAdd =>
      'After adding, restart the app if needed — the status above turns to \"Connected\".';

  @override
  String get agent_noNodeNeeded => 'No other install needed.';

  @override
  String get projectList_searchHint => 'Name, file, class, worker, note';

  @override
  String projectList_matchClass(String names) {
    return 'Class: $names';
  }

  @override
  String projectList_matchFile(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files: $name …',
      one: 'File: $name',
    );
    return '$_temp0';
  }

  @override
  String projectList_matchActor(String names) {
    return 'Worked on by $names';
  }

  @override
  String get classSuggest_addDataFirst =>
      'Add data first and we\'ll suggest classes from folder and file names.';

  @override
  String get classSuggest_fromFolders => 'Classes found in folder names';

  @override
  String get classSuggest_fromFileNames => 'Classes found in file names';

  @override
  String get classSuggest_useAll => 'Use all';

  @override
  String get collab_title => 'Collaboration';

  @override
  String get collab_roleOwner => 'Owner';

  @override
  String get collab_roleEditor => 'Edit';

  @override
  String get collab_roleViewer => 'View';

  @override
  String collab_failed(String error) {
    return 'Collaboration failed: $error';
  }

  @override
  String get collab_started =>
      'Collaboration is on. Create an invite link and send it.';

  @override
  String get collab_linkCopied => 'Invite link copied';

  @override
  String get collab_linksRevoked => 'All invite links revoked';

  @override
  String get collab_end => 'End collaboration';

  @override
  String get collab_endConfirm =>
      'No member will be able to open this project anymore. The project and labels on this device stay as a personal project.';

  @override
  String get collab_leave => 'Leave project';

  @override
  String collab_leaveConfirm(String name) {
    return 'Leaving \"$name\" also removes it from this device. You\'ll need a new invite to come back.';
  }

  @override
  String get collab_remove => 'Remove';

  @override
  String collab_removeConfirm(String name) {
    return 'Remove $name from this project?';
  }

  @override
  String get collab_needSignIn =>
      'Sign in to collaborate. Labels are stored in the same cloud you sign in with, no extra server needed.';

  @override
  String get collab_signIn => 'Sign in';

  @override
  String get collab_introTogether =>
      'Split the labeling of one project across people. Invite links give edit or view access.';

  @override
  String get collab_introMerge =>
      'Labels merge on their own. If two people change the same item between syncs, it\'s flagged as a conflict so you can choose which label to keep.';

  @override
  String get collab_introData =>
      'The owner keeps data files in their Google Drive and shares them with members (web). URL data shows up as is.';

  @override
  String get collab_start => 'Start collaborating';

  @override
  String collab_members(int count) {
    return '$count members';
  }

  @override
  String collab_me(String name) {
    return '$name (you)';
  }

  @override
  String collab_labelCount(int count) {
    return '$count labels';
  }

  @override
  String get collab_invite => 'Invite';

  @override
  String get collab_inviteHint =>
      'Whoever opens the link after signing in joins with the role you pick. Links work for 7 days.';

  @override
  String get collab_createLink => 'Create invite link';

  @override
  String get collab_copy => 'Copy';

  @override
  String get collab_linkValid =>
      'Valid for 7 days, anyone with the link can join, so send it only to the people who need it.';

  @override
  String get collab_revokeLinks => 'Revoke all invite links';

  @override
  String get collab_viewerNote =>
      'You have view access. You can see labels, but changes made on this device aren\'t shared.';

  @override
  String get collab_joinTitle => 'Join a project';

  @override
  String get collab_joinNeedSignIn =>
      'Sign in first to accept the invite. You can continue right after signing in.';

  @override
  String get collab_joinField => 'Invite link or code';

  @override
  String get collab_inviteInvalid =>
      'This invite link is invalid or has been revoked.';

  @override
  String get collab_inviteExpired =>
      'This invite link has expired. Ask for a new one.';

  @override
  String get collab_alreadyMember => 'You\'re already in this project.';

  @override
  String collab_joinBody(String inviter, String role) {
    return '$inviter invited you with $role access. Joining downloads the project and its labels.';
  }

  @override
  String get collab_join => 'Join';

  @override
  String collab_joined(String name) {
    return 'Joined \"$name\"';
  }

  @override
  String get collab_menu => 'Collaboration';

  @override
  String get collab_joinMenu => 'Join with invite';

  @override
  String collab_badge(int count) {
    return '$count';
  }

  @override
  String get collab_viewOnly => 'View only';

  @override
  String get collab_deleteShared =>
      'This deletes the project for every member. To keep it only on this device, use \'End collaboration\'.';

  @override
  String get data_relink => 'Reconnect same files';

  @override
  String get data_relinkHint =>
      'Match files added on another device or by a collaborator with files of the same name on this device.';

  @override
  String data_relinked(int count) {
    return 'Reconnected $count files';
  }

  @override
  String projectList_matchNote(int count, String note, String item) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes: \"$note\" ($item) and more',
      one: 'Note: \"$note\" ($item)',
    );
    return '$_temp0';
  }

  @override
  String itemBrowser_matchNote(String note) {
    return 'Note: $note';
  }

  @override
  String get collab_signInRequired => 'Sign-in required';

  @override
  String get collabSetup_title => 'Get ready to collaborate';

  @override
  String get collabSetup_intro =>
      'Set up this shared project so you can work on it on this device.';

  @override
  String get collabSetup_ownerIntro =>
      'Upload data so members can work on it, and check what\'s available on this device.';

  @override
  String get collabSetup_stepProject => 'Project received';

  @override
  String collabSetup_stepLabels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count labels received',
      one: '1 label received',
      zero: 'No labels yet',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_stepData => 'Connect data';

  @override
  String collabSetup_dataReady(int ready, int total) {
    return '$ready of $total ready';
  }

  @override
  String get collabSetup_scanning => 'Checking data…';

  @override
  String collabSetup_srcLocal(int count) {
    return 'On this device $count';
  }

  @override
  String collabSetup_srcUrl(int count) {
    return 'Web address $count';
  }

  @override
  String collabSetup_srcCloud(int count) {
    return 'Ready to download $count';
  }

  @override
  String collabSetup_srcFolder(int count) {
    return 'Folder not linked $count';
  }

  @override
  String collabSetup_srcMissing(int count) {
    return 'Not shared yet $count';
  }

  @override
  String get collabSetup_downloadAll => 'Download all';

  @override
  String get collabSetup_upload => 'Upload data';

  @override
  String collabSetup_uploadHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items on this device aren\'t uploaded yet.',
      one: '1 item on this device isn\'t uploaded yet.',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_linkFiles => 'Link same files';

  @override
  String get collabSetup_linkFolder => 'Link folder';

  @override
  String get collabSetup_missingHint =>
      'These will be available once the owner uploads them. If you have the same files, link them yourself.';

  @override
  String collabSetup_progress(int done, int total) {
    return '$done / $total';
  }

  @override
  String collabSetup_uploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Uploaded $count files',
      one: 'Uploaded 1 file',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_uploadSkipped(int tooLarge, int overQuota, int failed) {
    return 'Skipped: too large $tooLarge, Drive full $overQuota, unreadable $failed';
  }

  @override
  String collabSetup_downloaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Downloaded $count files',
      one: 'Downloaded 1 file',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_linked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Linked $count files',
      one: 'Linked 1 file',
      zero: 'No matching files',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_storageFailed => 'Couldn\'t reach Google Drive.';

  @override
  String get collabSetup_stepImport => 'Bring previous work (optional)';

  @override
  String get collabSetup_importHint =>
      'If you labeled the same data in a project of your own, bring over labels for items with the same file name. Only newer labels overwrite.';

  @override
  String get collabSetup_importFrom => 'From project';

  @override
  String get collabSetup_import => 'Import';

  @override
  String collabSetup_imported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count labels',
      one: 'Imported 1 label',
      zero: 'Nothing to import',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_noCandidates => 'No personal project of the same type';

  @override
  String get collabSetup_viewerImport =>
      'View-only members can\'t bring labels in.';

  @override
  String get collabSetup_done => 'Done';

  @override
  String get collabSetup_later => 'Later';

  @override
  String get collabSetup_resume => 'Finish setup';

  @override
  String get collabSetup_open => 'Data & setup';

  @override
  String get itemBrowser_conflict => 'Disputed';

  @override
  String projectList_conflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count disputed',
      one: '1 disputed',
    );
    return '$_temp0';
  }

  @override
  String get collab_introDataSoon =>
      'On the web, data files are shared through the owner\'s Google Drive. Elsewhere, URL data shows up as is, and members link the same files themselves.';

  @override
  String get featureRequest_button => 'Request this feature';

  @override
  String get featureRequest_privacy =>
      'Your name and email go to the operator with the request.';

  @override
  String get featureRequest_sent => 'Request sent. Thanks!';

  @override
  String get featureRequest_already => 'Requested';

  @override
  String get featureRequest_title => 'Feature requests';

  @override
  String get featureRequest_none => 'No requests yet.';

  @override
  String get featureRequest_howTo =>
      'To turn on file sharing: switch to the Blaze plan, deploy the rules, then set collab_data to true in app_config/features.';

  @override
  String get featureRequest_collabData => 'Data file sharing';

  @override
  String get featureRequest_copyEmail => 'Copy email';

  @override
  String get featureRequest_dismiss => 'Mark handled';

  @override
  String get data_addBucket => 'Cloud storage';

  @override
  String get data_addBucketHint =>
      'Connect Amazon S3, Google Cloud Storage or a NAS (S3-compatible) folder';

  @override
  String get data_checkUrls => 'Check URL data';

  @override
  String get bucket_title => 'Connect cloud storage';

  @override
  String get bucket_checkTitle => 'Check URL data';

  @override
  String get bucket_kindS3 => 'Amazon S3';

  @override
  String get bucket_kindGcs => 'Google Cloud';

  @override
  String get bucket_kindNas => 'NAS, other';

  @override
  String get bucket_inputLabel => 'Bucket address or file URLs';

  @override
  String get bucket_inputHint =>
      'Paste the address straight from the console. For a private bucket, paste a list of signed URLs.';

  @override
  String get bucket_nasHint =>
      'Browsers can\'t open SMB/NFS shares directly. If the NAS folder is mounted on this computer, link it as a folder. Otherwise turn on the NAS\'s S3-compatible service and enter its address.';

  @override
  String get bucket_paste => 'Paste & check';

  @override
  String get bucket_check => 'Check';

  @override
  String get bucket_recheck => 'Check again';

  @override
  String bucket_import(int count) {
    return 'Import $count';
  }

  @override
  String bucket_progress(int done, int total) {
    return '$done of $total checks passed';
  }

  @override
  String get bucket_step_address => 'Address';

  @override
  String get bucket_step_list => 'File list';

  @override
  String get bucket_step_files => 'File types';

  @override
  String get bucket_step_download => 'Download in browser';

  @override
  String get bucket_step_expiry => 'Link expiry';

  @override
  String get bucket_waiting => 'Checked after the previous step';

  @override
  String get bucket_running => 'Checking…';

  @override
  String bucket_ok_urls(int count) {
    return '$count file URLs';
  }

  @override
  String bucket_ok_list(int count) {
    return 'Found $count files';
  }

  @override
  String bucket_ok_files(int count) {
    return '$count files can be imported';
  }

  @override
  String get bucket_ok_download => 'This browser can read the files';

  @override
  String bucket_ok_expiry(String date) {
    return 'Usable until $date';
  }

  @override
  String get bucket_skip_list => 'Skipped: you entered file URLs';

  @override
  String get bucket_skip_expiry => 'No expiry (public URLs)';

  @override
  String get bucket_p_badAddress =>
      'Can\'t read this address. Enter s3://bucket/folder, gs://bucket/folder, a console address or file URLs.';

  @override
  String get bucket_p_blocked =>
      'The server answered, but the browser isn\'t allowed to read it. CORS for this app is missing, or the bucket name is wrong.';

  @override
  String get bucket_p_unreachable =>
      'Can\'t reach the server. Check the address and your connection. A NAS must be reachable over HTTPS.';

  @override
  String get bucket_p_denied =>
      'No permission (private bucket). Make it public or create signed URLs.';

  @override
  String get bucket_p_notFound => 'Bucket or file not found. Check the name.';

  @override
  String get bucket_p_wrongRegion =>
      'The bucket is in another region. Pick its region.';

  @override
  String bucket_p_httpError(int status) {
    return 'Server error (HTTP $status)';
  }

  @override
  String get bucket_p_badResponse =>
      'Couldn\'t read the list. Check that this is S3-compatible storage.';

  @override
  String bucket_p_noFiles(int count) {
    return 'No supported files (images, CSV, JSON, text) among $count.';
  }

  @override
  String bucket_p_unsupported(int count, int skipped) {
    return '$count files can be imported, $skipped unsupported files skipped';
  }

  @override
  String bucket_p_truncated(int count) {
    return 'Too many files: only the first $count are imported. Narrow the folder.';
  }

  @override
  String get bucket_p_expired =>
      'The links have expired. Create new signed URLs.';

  @override
  String bucket_p_expiresSoon(String date) {
    return 'Expires $date. To keep using it, make the folder public or create longer links.';
  }

  @override
  String get bucket_fix_publicWarn =>
      'Anyone with a link can then view the files in this bucket (folder).';

  @override
  String get bucket_fix_signedHint =>
      'Copy the whole output, then press “Paste & check”. Links last up to 7 days.';

  @override
  String get bucket_fix_gcsSignedHint =>
      'GCS needs a service account: replace SERVICE_ACCOUNT_EMAIL in the command.';

  @override
  String get bucket_fix_corsHint =>
      'Replaces the bucket\'s existing CORS settings.';

  @override
  String get bucket_fix_region => 'Region';

  @override
  String get bucket_fix_folder => 'Link a mounted folder';

  @override
  String get bucket_fix_console => 'Open permissions in console';

  @override
  String get bucket_fix_showCommand => 'Show command';

  @override
  String get bucket_copied =>
      'Copied. Paste it into the terminal that opened (CloudShell), press Enter, then press “Check again”.';

  @override
  String get bucket_copiedNas =>
      'Copied. Run it where the aws CLI can reach your NAS, then press “Check again”.';

  @override
  String get bucket_emptyClipboard => 'The clipboard is empty.';

  @override
  String get bucket_fixName_cors => 'CORS';

  @override
  String get bucket_fixName_public => 'Public read';

  @override
  String get bucket_fixName_signed => 'Signed URL';

  @override
  String bucket_fix_copyShell(String name) {
    return 'Copy $name command & open terminal';
  }

  @override
  String bucket_fix_copy(String name) {
    return 'Copy $name command';
  }

  @override
  String get bucket_importNone => 'Import';

  @override
  String get bucket_regionAuto => 'Region: auto-detect';

  @override
  String get bucket_guideToggle => 'Where do I find this?';

  @override
  String get bucket_guideConsoleS3 => 'Open S3 console';

  @override
  String get bucket_guideConsoleGcs => 'Open Cloud Storage console';

  @override
  String get bucket_guideS3_1 =>
      'In the AWS console, open S3 → General purpose buckets.';

  @override
  String get bucket_guideS3_2 =>
      'Click the bucket, then open the folder you want to import (optional).';

  @override
  String get bucket_guideS3_3 =>
      'Select the folder and press “Copy S3 URI”, or copy the browser\'s address bar as is, and paste it here.';

  @override
  String get bucket_guideS3_4 =>
      'The region is in the “AWS Region” column of the bucket list. Pasting a console address fills it in.';

  @override
  String get bucket_guideGcs_1 =>
      'In the Google Cloud console, open Cloud Storage → Buckets. Check the project at the top.';

  @override
  String get bucket_guideGcs_2 =>
      'Click the bucket name and open the folder you want to import.';

  @override
  String get bucket_guideGcs_3 =>
      'Use the copy button next to the folder path (gs://…), or copy the browser\'s address bar as is, and paste it here.';

  @override
  String get bucket_guideNas_1 =>
      'In the NAS admin page, turn on an S3-compatible service (e.g. MinIO, QNAP QuObjects).';

  @override
  String get bucket_guideNas_2 =>
      'In that service\'s settings, find its address (https://host:port) and the bucket name.';

  @override
  String get bucket_guideNas_3 =>
      'Enter https://host:port/bucket/folder. It must open over HTTPS from this browser.';

  @override
  String get bucket_regionTip =>
      'Shown in the “AWS Region” column of the S3 bucket list. Leave it on auto if unsure.';

  @override
  String get data_addDrive => 'Google Drive';

  @override
  String get data_addDriveHint => 'Import files you pick from Google Drive';

  @override
  String get drive_title => 'Import from Google Drive';

  @override
  String get drive_intro =>
      'This app can read only the files you pick (drive.file). To take a whole folder, open it and select the files together (Shift or Ctrl+A).';

  @override
  String get drive_pick => 'Pick files from Google Drive';

  @override
  String get drive_pickAgain => 'Pick again';

  @override
  String drive_import(int count) {
    return 'Import $count';
  }

  @override
  String get drive_step_config => 'Setup';

  @override
  String get drive_step_load => 'Load Google components';

  @override
  String get drive_step_auth => 'Google permission';

  @override
  String get drive_step_pick => 'Pick files';

  @override
  String get drive_step_download => 'Download';

  @override
  String get drive_ok_config => 'Ready';

  @override
  String get drive_ok_load => 'Loaded';

  @override
  String get drive_ok_auth => 'Allowed to read the files you pick';

  @override
  String drive_ok_pick(int count) {
    return 'Picked $count';
  }

  @override
  String drive_ok_download(int count) {
    return 'Downloaded $count';
  }

  @override
  String drive_downloading(int done, int total) {
    return 'Downloading $done/$total';
  }

  @override
  String drive_skipped(int count) {
    return '$count skipped (unsupported type or too large)';
  }

  @override
  String drive_failedSome(int count) {
    return '$count couldn\'t be downloaded';
  }

  @override
  String get drive_p_notConfigured =>
      'Needs operator setup: the Google OAuth client ID isn\'t set yet.';

  @override
  String get drive_p_unsupported =>
      'Google Drive import works in a web browser only.';

  @override
  String get drive_p_scriptFailed =>
      'Couldn\'t load Google components. Check your connection and ad blocker.';

  @override
  String get drive_p_popupBlocked =>
      'The sign-in pop-up was blocked. Allow pop-ups from the icon at the right of the address bar, then pick again.';

  @override
  String get drive_p_popupClosed =>
      'The sign-in window was closed. Press “Pick again”.';

  @override
  String get drive_p_consentDenied =>
      'Permission wasn\'t granted. On the permission screen, check the Google Drive item.';

  @override
  String get drive_p_cancelled => 'No files were picked.';

  @override
  String get drive_p_apiDisabled =>
      'Google Drive API is off for this app. Please tell the operator.';

  @override
  String get drive_p_noPermission =>
      'No permission, or it expired. Grant it again.';

  @override
  String get drive_p_notFound => 'File not found.';

  @override
  String get drive_p_network => 'A network error occurred while downloading.';

  @override
  String drive_p_noUsable(int count) {
    return 'None of the $count picked files can be imported (images, CSV, JSON, text up to 100 MB).';
  }

  @override
  String get drive_fix_retry => 'Load again';

  @override
  String get drive_fix_consent => 'Grant permission again';

  @override
  String get drive_fix_enableApi => 'Turn on Drive API (operator)';

  @override
  String get drive_fix_enablePicker => 'Turn on Picker API (operator)';

  @override
  String get drive_adminHint =>
      'Operator: in Google Cloud console, turn on Google Drive API and Google Picker API, and make sure the browser API key allows both.';

  @override
  String get admin_title => 'Operator console';

  @override
  String get admin_menu => 'Operator console';

  @override
  String get admin_refresh => 'Refresh';

  @override
  String get admin_summary => 'Summary';

  @override
  String get admin_requests => 'Feature requests';

  @override
  String get admin_shared => 'Shared projects';

  @override
  String admin_sharedActive(int count) {
    return '$count active in 7 days';
  }

  @override
  String get admin_invites => 'Active invites';

  @override
  String get admin_users => 'Users';

  @override
  String get admin_usersHint => 'See the console or the daily digest';

  @override
  String get admin_statsDenied =>
      'Counts need the latest Firestore rules. Deploy them: firebase deploy --only firestore:rules';

  @override
  String admin_statsFailed(String error) {
    return 'Couldn\'t load counts: $error';
  }

  @override
  String get admin_switches => 'Feature switches';

  @override
  String get admin_switchesHint =>
      'Change them in Firestore app_config/features.';

  @override
  String get admin_switchCollab => 'Collaboration data sharing (collab_data)';

  @override
  String get admin_on => 'On';

  @override
  String get admin_off => 'Off';

  @override
  String get admin_edit => 'Edit';

  @override
  String admin_admins(int count) {
    return '$count operators';
  }

  @override
  String get admin_links => 'Shortcuts';

  @override
  String get admin_linkUsers => 'Users (Firebase Authentication)';

  @override
  String get admin_linkFirestore => 'Data (Firestore)';

  @override
  String get admin_linkApis => 'Enabled APIs (Google Cloud)';

  @override
  String get admin_linkOauth => 'OAuth client, API keys';

  @override
  String get admin_linkUsage => 'Usage and billing';

  @override
  String get admin_linkDigest => 'Daily digest issues (GitHub)';

  @override
  String get admin_linkActions => 'Workflow runs (GitHub Actions)';

  @override
  String get drive_p_rateLimited =>
      'Google is limiting requests right now. Wait a minute and pick again.';

  @override
  String drive_overBudget(int count, String limit) {
    return '$count skipped to stay under $limit per import. Import the rest in another round.';
  }

  @override
  String get drive_fix_pickAgain => 'Pick again';

  @override
  String get taxo_kindTitle => 'What do you label?';

  @override
  String get taxo_classesTitle => 'Classes per label';

  @override
  String get taxo_group_item => 'Whole data';

  @override
  String get taxo_group_region => 'Areas in images';

  @override
  String get taxo_group_span => 'Ranges';

  @override
  String get taxo_kind_item => 'Classify each item';

  @override
  String get taxo_kind_item_desc =>
      'Give each file (image, text, series) a class.';

  @override
  String get taxo_kind_pair => 'Compare pairs';

  @override
  String get taxo_kind_pair_desc => 'Label how two items relate.';

  @override
  String get taxo_kind_mask => 'Paint areas';

  @override
  String get taxo_kind_mask_desc => 'Paint pixels on a grid (segmentation).';

  @override
  String get taxo_kind_box => 'Boxes';

  @override
  String get taxo_kind_box_desc => 'Draw boxes around objects (detection).';

  @override
  String get taxo_kind_polygon => 'Polygons';

  @override
  String get taxo_kind_polygon_desc =>
      'Outline objects (instance segmentation).';

  @override
  String get taxo_kind_point => 'Keypoints';

  @override
  String get taxo_kind_point_desc => 'Place named points such as joints.';

  @override
  String get taxo_kind_textSpan => 'Text ranges';

  @override
  String get taxo_kind_textSpan_desc =>
      'Select words in documents (NER, PII…).';

  @override
  String get taxo_kind_timeSpan => 'Time ranges';

  @override
  String get taxo_kind_timeSpan_desc =>
      'Select a start–end range in a time series (events, anomalies).';

  @override
  String get taxo_classes_exclusive => 'Pick one';

  @override
  String get taxo_classes_multiLabel => 'Pick many';

  @override
  String get taxo_classes_binary => 'Present / absent';

  @override
  String get taxo_classes_exclusive_hint => 'Exactly one class per label.';

  @override
  String get taxo_classes_multiLabel_hint => 'Any number of classes at once.';

  @override
  String get taxo_classes_binary_hint =>
      'One class; mark where it is (binary).';

  @override
  String get taxo_fixed_attrs => 'One class per mark, plus optional tags.';

  @override
  String get taxo_fixed => 'One class per label.';

  @override
  String get mode_timeSeriesSpan => 'Time ranges';

  @override
  String get mode_desc_timeSeriesSpan =>
      'Drag across a .csv series to mark ranges (events, anomalies, activities) with a class.';

  @override
  String get timeSpan_notSeries =>
      'This item is not a time series. Time-range labeling works with .csv files.';

  @override
  String get timeSpan_hint =>
      'Drag across the chart to mark a range with the selected class (1–9 picks a class). Click a range to select it; click another class to change it or press Delete to remove it.';

  @override
  String get timeSpan_inputHintTouch =>
      'Drag across the chart to mark a range. Tap a range to select it.';

  @override
  String get timeSpan_delete => 'Delete range';

  @override
  String get timeSpan_clear => 'Clear ranges';

  @override
  String get timeSpan_clearConfirm => 'Remove every range on this item?';

  @override
  String timeSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ranges',
      one: '1 range',
      zero: 'No ranges yet',
    );
    return '$_temp0';
  }

  @override
  String timeSpan_samples(int count) {
    return '$count samples';
  }

  @override
  String get timeSpan_zoomIn => 'Zoom in';

  @override
  String get timeSpan_zoomOut => 'Zoom out';

  @override
  String get timeSpan_zoomFit => 'Show whole series';

  @override
  String get timeSpan_zoomHintDesktop =>
      'Wheel: zoom, Shift+wheel, sideways scroll or wheel-drag: move, pinch on a trackpad';

  @override
  String get timeSpan_zoomHintTouch => 'Two fingers: zoom and move';

  @override
  String get timeSpan_overview => 'Whole series — drag to move the view';

  @override
  String get tags_title => 'Tags';

  @override
  String get tags_selectMark => 'Tags — select a mark to tag it';

  @override
  String get tags_sectionTitle => 'Tags (optional)';

  @override
  String get tags_sectionHint =>
      'Extra yes/no attributes for each mark, e.g. occluded, truncated, uncertain. A mark has one class and any number of tags.';

  @override
  String get tags_inputHint => 'Add tags (comma or Enter)';

  @override
  String tags_remove(String name) {
    return 'Remove tag $name';
  }

  @override
  String get quality_title => 'Collaboration quality';

  @override
  String get quality_noConflicts => 'No disagreements recorded.';

  @override
  String quality_conflictAgreement(int count, String percent) {
    return '$count disagreements, average agreement $percent';
  }

  @override
  String get quality_member => 'Member';

  @override
  String get quality_labels => 'Labels';

  @override
  String get quality_approval => 'Approved';

  @override
  String get quality_approvalHint =>
      'Share of this member\'s reviewed labels that were approved';

  @override
  String get quality_needsFix => 'Needs fix';

  @override
  String get quality_reviews => 'Reviews';

  @override
  String get quality_conflicts => 'Disagreements';

  @override
  String get quality_agreementHint =>
      'Disagreements this member was part of, and how close the candidate labels were on average (100% = same)';

  @override
  String get quality_me => 'Me';

  @override
  String get quality_unknown => '(unknown)';

  @override
  String get collab_roleReviewer => 'Reviewer';

  @override
  String get collab_reviewerNote =>
      'You\'re a reviewer: you can label and decide items where members disagreed.';

  @override
  String get collab_disputeNote =>
      'When members label the same item differently, the value that reached the server first is kept and the item waits for review. You or a reviewer decide it on the review screen.';

  @override
  String get dispute_title => 'Disagreement';

  @override
  String get dispute_someone => 'Another member';

  @override
  String dispute_openBody(String names) {
    return 'Labeled differently by $names, awaiting review';
  }

  @override
  String get dispute_serverKept =>
      'The value that reached the server first is kept until it\'s decided.';

  @override
  String get dispute_review => 'Compare & decide';

  @override
  String get dispute_view => 'View candidates';

  @override
  String get dispute_intro =>
      'Each member\'s label is shown below. Pick one to decide; the decision and your note are shared with everyone.';

  @override
  String get dispute_pick => 'Use this';

  @override
  String get dispute_acceptCurrent => 'Decide with current';

  @override
  String get dispute_current => 'Current value on this device';

  @override
  String get dispute_noteLabel => 'Note (optional)';

  @override
  String get dispute_noteHint => 'Visible to all members';

  @override
  String get dispute_customHint =>
      'To decide with your own fix, edit the label on the labeling screen, then choose “Decide with current”.';

  @override
  String get dispute_onlyResolvers =>
      'The owner or a reviewer can decide this.';

  @override
  String get dispute_resolved => 'Decision saved';

  @override
  String dispute_failed(String error) {
    return 'Couldn\'t save the decision: $error';
  }

  @override
  String dispute_resolvedBy(String name) {
    return 'Decided by $name';
  }

  @override
  String dispute_chose(String name) {
    return 'Chose $name\'s label';
  }

  @override
  String get dispute_choseCustom => 'Chose an edited label';

  @override
  String dispute_note(String note) {
    return 'Note: $note';
  }

  @override
  String get dispute_dismiss => 'Got it';

  @override
  String dispute_marks(int count) {
    return '$count marks';
  }

  @override
  String get dispute_noPreview => 'No preview — open it on the labeling screen';

  @override
  String get review_disputed => 'Disputed';

  @override
  String export_excludeDisputed(int count) {
    return 'Leave out $count disputed items';
  }

  @override
  String get export_excludeDisputedHint =>
      'Items members disagree on stay out until they\'re decided.';

  @override
  String get collab_doubleCheck => 'Blind double labeling';

  @override
  String get collab_doubleCheckHint =>
      'This share of items is labeled by two members who can\'t see each other\'s label. Matches are recorded as agreement; differences wait for review. It gives a true agreement score (κ).';

  @override
  String get collab_doubleCheckOff => 'Off';

  @override
  String collab_doubleCheckOn(int percent) {
    return '$percent% of items are labeled twice, blind: another member\'s label stays hidden until you label it.';
  }

  @override
  String dispute_checkOpenBody(String names) {
    return 'Double labeling differs from $names, awaiting review';
  }

  @override
  String quality_doubleCheck(int count, String percent, String kappa) {
    return 'Blind double labeling: $count, agreement $percent, κ $kappa';
  }

  @override
  String get quality_kappaHint =>
      'κ (Cohen\'s kappa) is agreement beyond chance: 1 = perfect, 0 = no better than chance. Shown for single-choice classification.';

  @override
  String get collab_assign => 'Item assignment';

  @override
  String get collab_assignHint =>
      'Split items among the chosen members. Double-check samples go to the next member too. Assignment is a guide; anyone who can edit may still label any item.';

  @override
  String get collab_assignOn =>
      'Items are assigned. Use the \"Mine\" filter in the item list to see yours.';

  @override
  String collab_assignedCount(int count) {
    return '$count assigned';
  }

  @override
  String get itemBrowser_mine => 'Mine';

  @override
  String get quality_assigned => 'Assigned';

  @override
  String get quality_assignedHint =>
      'Labeled / assigned items under item assignment';

  @override
  String get agent_setupTitle => 'All apps at once';

  @override
  String get agent_setupDesc =>
      'Finds Claude, Claude Code, Cursor, VS Code and Codex on this computer and adds zae-labeler to each.';

  @override
  String get agent_setupNote =>
      'When it finishes, quit and reopen the agent app. A browser page can\'t look at the apps on your computer, so this one command does the scan.';

  @override
  String get agent_manualTitle => 'Claude Code, Codex, other apps (terminal)';

  @override
  String get agent_claudeDesktopPart => 'Claude desktop app';

  @override
  String get agent_claudeCodePart =>
      'Claude Code (terminal, desktop app\'s Code tab)';

  @override
  String get agent_copilotDesc =>
      'In VS Code, the GitHub Copilot chat in Agent mode uses these tools.';

  @override
  String get agent_troubleTitle => 'Not connecting?';

  @override
  String get agent_trouble1 =>
      'Quit the agent app completely (also from the tray/menu bar) and reopen it. The helper starts with the app.';

  @override
  String get agent_trouble2 =>
      'In Claude, check Settings → Extensions that zae-labeler is on, then start a new chat.';

  @override
  String get sync_permissionDenied =>
      'Some shared projects couldn\'t be synced because access changed. Your labels are safe on this device.';

  @override
  String get agent_addTitle => '1. Add zae-labeler to your agent app';

  @override
  String get agent_addDesc =>
      'Press the button for the app you use and confirm in the app. If it doesn\'t connect, quit and reopen the app.';

  @override
  String get agent_addClaudeHint =>
      'Open the file, then Install. No Node.js needed.';

  @override
  String get agent_addAppHint => 'Cursor opens. Press Install.';

  @override
  String get agent_addCopilotHint => 'For GitHub Copilot. VS Code opens.';

  @override
  String get agent_manualDesc =>
      'For terminal tools, or to add every app on this computer at once.';

  @override
  String get agent_desktopTitle => 'Connect with one click';

  @override
  String get agent_desktopDesc =>
      'Finds Claude, Claude Code, Cursor, VS Code and Codex on this computer and adds zae-labeler to each. Original settings are kept as .bak.';

  @override
  String get agent_desktopButton => 'Find and connect agent apps';

  @override
  String get agent_desktopScanning => 'Looking for apps…';

  @override
  String get agent_desktopNoNode =>
      'Node.js isn\'t installed, so only the Claude extension below works. Install Node.js 18 or later and try again to connect the other apps.';

  @override
  String get agent_desktopNone =>
      'No agent apps found on this computer. Install one and try again.';

  @override
  String get agent_desktopRestart =>
      'Quit and reopen the apps above to finish connecting.';

  @override
  String get agent_resultAdded => 'Added';

  @override
  String get agent_resultUpdated => 'Updated (was already added)';

  @override
  String get agent_resultFailed => 'Couldn\'t change its settings file';

  @override
  String get agent_addEachTitle => 'Or add to one app';

  @override
  String get agent_otherTitle => 'Connect your other apps too';

  @override
  String get agent_otherDesc =>
      'Finds Claude Code, Cursor, VS Code and Codex on this computer and adds zae-labeler to each. Original settings are kept as .bak.';

  @override
  String get agent_otherButton => 'Find and connect other apps';

  @override
  String get agent_setupFailed =>
      'Couldn\'t reach the helper. Update the agent app\'s zae-labeler (add it again) and try again.';

  @override
  String get agent_useNowTitle => 'Ask your agent';

  @override
  String get agent_addEachDesc =>
      'Claude extension or Cursor / VS Code buttons.';

  @override
  String get agent_addDescWeb =>
      'Press the button for the app you use and confirm in the app. Once one app is connected, you can add the rest here with one button.';

  @override
  String get agent_noAgentHint =>
      'No agent app? You can also label with your own API key: Review → AI auto-labeling (✨).';

  @override
  String get agent_resultExtension => 'Connected through the Claude extension';

  @override
  String get agent_trouble3 =>
      'Use Chrome or Edge if you can. Cursor, VS Code, Claude Code and Codex also need Node.js 18 or later.';

  @override
  String agent_restartApps(String apps) {
    return 'Quit and reopen $apps to finish connecting.';
  }

  @override
  String get agent_pressedHint =>
      'Confirm in the app. This turns green once connected.';

  @override
  String get agent_stepPermission => 'Allow in the browser';

  @override
  String get agent_stepPermissionDone => 'Allowed';

  @override
  String get agent_stepPermissionDenied => 'Blocked — allow it to continue';

  @override
  String get agent_permissionDeniedHow =>
      'Click the icon left of the address bar → Site settings → set \"Local network access\" to Allow, then come back.';

  @override
  String get agent_checkAgain => 'Check again';

  @override
  String get agent_stepAdd => 'Add to your agent app';

  @override
  String get agent_stepAddTodo => 'Press the button for the app you use';

  @override
  String get agent_stepAddPressed => 'Waiting for you to confirm in the app';

  @override
  String get agent_stepAddDone => 'Added';

  @override
  String get agent_stepConnect => 'Connect to the app';

  @override
  String get agent_stepConnectWaiting => 'Waiting for the agent app…';

  @override
  String get agent_stepAsk => 'Ask your agent';

  @override
  String get agent_stepAskTodo => 'Paste this into your agent';

  @override
  String get agent_stepAskDone => 'Your agent is working';

  @override
  String get agent_allDone => 'All set';

  @override
  String get agent_stepPermissionAsk => 'Press Allow when the browser asks';

  @override
  String get splash_featClassify => 'Classify items';

  @override
  String get splash_featBox => 'Draw boxes';

  @override
  String get splash_featSeg => 'Paint areas';

  @override
  String get splash_featAgent => 'AI auto-labeling';

  @override
  String get splash_or => 'or';

  @override
  String get splash_subline => 'Your data never leaves your device.';

  @override
  String get splash_featPolygon => 'Polygon outlines';

  @override
  String get splash_featKeypoint => 'Place keypoints';

  @override
  String get splash_featTimeseries => 'Text & time ranges';

  @override
  String get splash_featCollab => 'Label together';

  @override
  String get splash_featReview => 'Review & compare';

  @override
  String get splash_featExport => 'Export to COCO & YOLO';

  @override
  String get common_clear => 'Clear';

  @override
  String get projectList_statProjects => 'projects';

  @override
  String get projectList_statActive => 'in progress';

  @override
  String projectList_statDone(int percent) {
    return 'labeled ($percent%)';
  }

  @override
  String data_acceptsTitle(String kind) {
    return 'Data $kind can open';
  }

  @override
  String data_skippedByFormat(int count, String kind) {
    return 'Skipped $count files that $kind can\'t open.';
  }

  @override
  String data_incompatible(int count, String kind) {
    return '$count items can\'t be opened in $kind.';
  }

  @override
  String get data_removeIncompatible => 'Remove them';

  @override
  String data_removedIncompatible(int count) {
    return 'Removed $count items.';
  }

  @override
  String get data_incompatibleRow => 'Can\'t be opened in this labeling type';

  @override
  String labeling_incompatibleTitle(String kind) {
    return '$kind can\'t open this file';
  }

  @override
  String labeling_incompatibleBody(String type) {
    return '$type files can\'t be labeled here. Remove them in project settings, or skip to the next item.';
  }

  @override
  String get keypoint_pointsTitle => 'Points';

  @override
  String get segmentation_toolsTitle => 'Tools';

  @override
  String get status_aiDraft => 'AI suggestion';

  @override
  String labeling_aiDraftTitle(String agent) {
    return 'Suggested by $agent';
  }

  @override
  String get labeling_aiDraftBody =>
      'Check it. If it\'s right, confirm; if not, fix it and then confirm.';

  @override
  String get labeling_aiDraftEdited => 'Edited';

  @override
  String get labeling_aiConfirmNext => 'Confirm & next';

  @override
  String get review_aiAccuracy => 'AI suggestion accuracy';

  @override
  String review_aiAcceptRate(int percent, int count) {
    return '$percent% kept as is ($count confirmed)';
  }

  @override
  String get review_aiNoneConfirmed => 'None confirmed yet';

  @override
  String get review_aiAsIs => 'Kept as is';

  @override
  String get review_aiEdited => 'Edited by a person';

  @override
  String get review_aiPending => 'Waiting';

  @override
  String get agent_disconnectTitle => 'Disconnect';

  @override
  String get agent_disconnectDesc =>
      'Removes zae-labeler from the agent apps on this computer (Claude, Cursor, VS Code, Codex) and turns off the connection here. Your agent subscriptions are not cancelled.';

  @override
  String get agent_disconnectButton => 'Disconnect from agent apps';

  @override
  String get agent_disconnectConfirmTitle => 'Disconnect your agents?';

  @override
  String get agent_disconnectConfirmBody =>
      'Agents will no longer be able to read your projects or add labels. Your projects and labels stay, and you can connect again anytime.';

  @override
  String get agent_disconnectConfirm => 'Disconnect';

  @override
  String get agent_disconnectManual =>
      'The browser can\'t change app settings without the helper. Run this in a terminal, or delete \"zae-labeler\" from each app\'s MCP settings.';

  @override
  String get agent_disconnectFailed =>
      'Couldn\'t reach the helper. Try the command below.';

  @override
  String get agent_disconnectNone =>
      'No agent app on this computer was connected.';

  @override
  String agent_disconnectRestart(String apps) {
    return 'Quit and reopen $apps to finish disconnecting.';
  }

  @override
  String get agent_resultRemoved => 'Disconnected';

  @override
  String get agent_resultNotRegistered => 'Was not connected';

  @override
  String get agent_resultRemoveExtension =>
      'Remove it in Claude: Settings → Extensions → zae-labeler';

  @override
  String collabSetup_shareRequested(String email) {
    return 'Saved your Google account ($email). You can download once the owner opens the app and shares the folder.';
  }

  @override
  String collabSetup_sharedMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Shared the Drive folder with $count members',
      one: 'Shared the Drive folder with 1 member',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_shareMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Share with $count members',
      one: 'Share with 1 member',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_shareMembersHint =>
      'Members who connected Google Drive are waiting. They get view access to your project folder.';

  @override
  String get collabSetup_ownerUploads =>
      'The owner uploads data files to their Google Drive and shares them.';

  @override
  String get collabSetup_memberDriveHint =>
      'You\'ll connect your Google account to download. The first time, select all files in the Drive window (the app only reads files you pick).';

  @override
  String get collabSetup_driveWebOnly =>
      'Data files are shared through Google Drive on the web. Here, link the same files yourself.';

  @override
  String get collabSetup_linkShare => 'Anyone with the link can download';

  @override
  String get collabSetup_linkShareHint =>
      'Members download without signing in to Google. Anyone who knows the folder link can view the files.';

  @override
  String collabSetup_driveUsage(String size) {
    return '$size stored in the owner\'s Google Drive';
  }

  @override
  String get drive_p_quotaExceeded => 'Your Google Drive storage is full.';

  @override
  String get driveBackup_title => 'Google Drive backup';

  @override
  String get driveBackup_intro =>
      'Keep this project\'s data files in the \'ZAE Labeler\' folder of your Google Drive and download them on your other devices.';

  @override
  String get driveBackup_connect => 'Connect Google Drive';

  @override
  String driveBackup_status(int here, int drive, int total) {
    return 'This device $here, Drive $drive, total $total';
  }

  @override
  String driveBackup_upload(int count) {
    return 'Upload to Drive ($count)';
  }

  @override
  String driveBackup_download(int count) {
    return 'Download here ($count)';
  }

  @override
  String get driveBackup_synced => 'Everything is in sync.';

  @override
  String driveBackup_missing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items are neither on this device nor in Drive.',
      one: '1 item is neither on this device nor in Drive.',
    );
    return '$_temp0';
  }

  @override
  String get driveBackup_webOnly =>
      'Google Drive backup is available on the web.';

  @override
  String get projectTile_drive => 'Google Drive backup';

  @override
  String get projectTile_driveHint => 'Move data files between your devices';

  @override
  String get fmt_vocXml => 'Pascal VOC XML';

  @override
  String get fmt_vocXml_desc =>
      'One XML per image in Annotations/ (pixel boxes). Works with TensorFlow, MMDetection and most detection tools.';

  @override
  String get fmt_conll => 'CoNLL (BIO)';

  @override
  String get fmt_conll_desc =>
      'One token per line with a B-/I-/O tag, blank line between sentences. For NER training.';

  @override
  String get fmt_labelStudio => 'Label Studio JSON';

  @override
  String get fmt_labelStudio_desc =>
      'Task list Label Studio can import, to continue in another labeling tool.';

  @override
  String get fmt_huggingFace => 'Hugging Face dataset';

  @override
  String get fmt_huggingFace_desc =>
      'Files + metadata.jsonl for datasets.load_dataset(\"imagefolder\"); tokens and ner_tags for text spans.';

  @override
  String get prediction_asConfirmed => 'Save as confirmed labels';

  @override
  String predict_newClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count classes are new to this project',
      one: '1 class is new to this project',
    );
    return '$_temp0';
  }

  @override
  String get predict_addClasses => 'Add them to the project classes';

  @override
  String predict_skipNewClass(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items using them will be skipped',
      one: '1 item using them will be skipped',
    );
    return '$_temp0';
  }

  @override
  String get predict_confirmedKept =>
      'Saved as regular labels (no AI-suggestion mark). Labels you approved are not changed.';

  @override
  String get export_preview => 'Preview';

  @override
  String get export_previewEmpty =>
      'No labels yet — this is what an empty export looks like.';

  @override
  String get export_previewFailed => 'Couldn\'t build a preview.';

  @override
  String export_previewMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more files',
      one: 'and 1 more file',
    );
    return '$_temp0';
  }

  @override
  String common_showAllCount(int count) {
    return 'Show all ($count)';
  }

  @override
  String get common_collapse => 'Show less';

  @override
  String projectImport_withLabels(String name, int count) {
    return 'Imported $name with $count labels.';
  }

  @override
  String get bbox_classForNew => 'New box';

  @override
  String get bbox_classForSelected => 'This box';

  @override
  String get bbox_nextBox => 'Next box (Tab)';

  @override
  String get bbox_duplicate => 'Duplicate';

  @override
  String get bbox_zoomToBox => 'Zoom to box';

  @override
  String get bbox_reviewDone => 'You have gone through every box';

  @override
  String get shortcut_nudgeBox =>
      'Nudge the selected box (Shift: larger steps)';

  @override
  String get shortcut_cycleBoxes => 'Step through boxes, zoomed in';

  @override
  String get guide_title => 'How to label';

  @override
  String get guide_open => 'Show me how';

  @override
  String guide_banner(String kind) {
    return 'New to $kind labeling? Take the one-minute tour';
  }

  @override
  String get guide_next => 'Next';

  @override
  String get guide_prev => 'Back';

  @override
  String get guide_done => 'Get started';

  @override
  String get guide_skip => 'Skip';

  @override
  String get guide_sampleClasses => 'car,person,light';

  @override
  String get guide_box1_t => 'Drag to draw';

  @override
  String get guide_box1_b =>
      'Pick a class, then drag from one corner of the object to the opposite one.';

  @override
  String get guide_box2_t => 'Fix the class right away';

  @override
  String get guide_box2_b =>
      'Drew it with the wrong class? Tap the tag on that box and pick the right one.';

  @override
  String get guide_box3_t => 'Tap to select, then adjust';

  @override
  String get guide_box3_b =>
      'Tap a box for handles. Drag to resize or move; tap a chip to change its class.';

  @override
  String get guide_box4_t => 'Picking overlapping boxes';

  @override
  String get guide_box4_b =>
      'Tapping where boxes overlap selects the smallest one first. Tap the same spot again to cycle through them.';

  @override
  String get guide_box5_t => 'Check them one by one';

  @override
  String get guide_box5_b =>
      '“Next box” zooms into each box in turn — handy for checking AI suggestions or someone else’s work.';

  @override
  String get guide_zoom_t => 'Zoom in for precision';

  @override
  String get guide_zoom_bTouch =>
      'Pinch with two fingers to zoom and pan. While you draw or resize, a magnifier shows what is under your finger. Long-press for the quick menu.';

  @override
  String get guide_zoom_bDesktop =>
      'Scroll to zoom and drag with the wheel pressed to pan (pinch on a trackpad). Right-click for the quick menu.';

  @override
  String get guide_nav_t => 'On to the next item';

  @override
  String get guide_nav_bTouch =>
      'Use “Next” at the bottom. Tap the counter in the middle to open the full item list. Everything saves automatically.';

  @override
  String get guide_nav_bDesktop =>
      'Use ← → to move and N for the next item without a label. Press ? for every shortcut. Everything saves automatically.';

  @override
  String get guide_poly1_t => 'Click points to outline';

  @override
  String get guide_poly1_b =>
      'Tap along the outline of the object. Tap the first point again to close the shape.';

  @override
  String get guide_poly2_t => 'Adjust points and shapes';

  @override
  String get guide_poly2_b =>
      'Tap a shape to select it, then drag a point to move it, or drag inside to move the whole shape.';

  @override
  String get guide_point1_t => 'Place named points in order';

  @override
  String get guide_point1_b =>
      'Pick a point name and tap the image. The next empty point is picked for you.';

  @override
  String get guide_point2_t => 'Move a point';

  @override
  String get guide_point2_b =>
      'Drag a placed point to move it. Points that are hidden can be marked as occluded.';

  @override
  String get guide_mask1_t => 'Paint with the brush';

  @override
  String get guide_mask1_b =>
      'Pick a class and paint over the object. Use the eraser for any spill.';

  @override
  String get guide_mask2_t => 'Fill and edge tracing';

  @override
  String get guide_mask2_b =>
      'Fill paints the similar region you tap in one go. Edge tracing snaps to the boundary as you place points and fills the inside.';

  @override
  String get guide_cls1_t => 'Pick a class';

  @override
  String get guide_cls1_b =>
      'Tap the matching class and you move on to the next item (you can turn this off in settings).';

  @override
  String get guide_text1_t => 'Drag across words';

  @override
  String get guide_text1_b =>
      'Drag across words in the text, then tap a class.';

  @override
  String get guide_text2_t => 'Edit a span';

  @override
  String get guide_text2_b =>
      'Tap a marked span to select it. Tap another class to change it, or delete it.';

  @override
  String get guide_series1_t => 'Drag a range on the chart';

  @override
  String get guide_series1_b =>
      'Pick a class and drag across the chart to mark a range.';

  @override
  String get guide_series2_t => 'Edit a range';

  @override
  String get guide_series2_b =>
      'Tap a marked range to select it. Tap another class to change it, or delete it.';

  @override
  String get guide_title_project => 'Creating a project';

  @override
  String get guide_title_review => 'Using the review screen';

  @override
  String get guide_title_collab => 'Working together';

  @override
  String get guide_pc1_t => 'Name and labeling type';

  @override
  String get guide_pc1_b =>
      'Name it and pick the task type. Only data that fits the type is accepted.';

  @override
  String get guide_pc2_t => 'Add data';

  @override
  String get guide_pc2_bTouch =>
      'Use “Choose files” or “Choose folder”. ZIPs are unpacked, and you can paste a list of web addresses too. Data stays on this device.';

  @override
  String get guide_pc2_bDesktop =>
      'Drag files, folders or ZIPs onto the window, or use the buttons. You can paste a list of web addresses too. Data stays on this device.';

  @override
  String get guide_pc3_t => 'Set the classes (names)';

  @override
  String get guide_pc3_b =>
      'Tap suggestions from file names to add them, drag to reorder. The first nine get keys 1–9.';

  @override
  String get guide_pc4_t => 'Start labeling';

  @override
  String get guide_pc4_b =>
      'Tap “Label” on the project card to begin. Your work saves automatically.';

  @override
  String get guide_rv1_t => 'See it at a glance';

  @override
  String get guide_rv1_b =>
      'The summary shows how much is labeled. Use the filters to see only what you need.';

  @override
  String get guide_rv2_t => 'Approve or flag';

  @override
  String get guide_rv2_bTouch =>
      'Swipe an item right to approve, left to flag it for fixing. You can leave a note on a flag.';

  @override
  String get guide_rv2_bDesktop =>
      'Move with ↑↓, press A to approve and F to flag. Enter opens the item so you can fix it right away.';

  @override
  String get guide_rv3_t => 'AI suggestions';

  @override
  String get guide_rv3_b =>
      'Labels made by AI or brought in from another tool show as “AI draft”. Open each one to confirm or fix it.';

  @override
  String get guide_rv4_t => 'Export';

  @override
  String get guide_rv4_b =>
      'Pick a format to preview and download it. Pick several and they come bundled in one ZIP.';

  @override
  String get guide_cb1_t => 'Send an invite link';

  @override
  String get guide_cb1_b =>
      'Pick a role and create an invite link. It works for 7 days.';

  @override
  String get guide_cb2_t => 'Roles';

  @override
  String get guide_cb2_b =>
      'Edit: can label. Review: can also settle disagreements. View: read only. Change it any time in the member list.';

  @override
  String get guide_cb3_t => 'Share the data';

  @override
  String get guide_cb3_b =>
      'The owner uploads data to their own Google Drive and members download it. Members who already have the files can link them directly.';

  @override
  String get guide_cb4_t => 'Settle disagreements';

  @override
  String get guide_cb4_b =>
      'When two people label the same item differently it goes to “Awaiting review”. The owner or a reviewer picks which one to keep on the review screen.';

  @override
  String get guide_sampleProject => 'Road objects';

  @override
  String get askAi_title => 'Ask AI';

  @override
  String get askAi_intro =>
      'Ask about this project (progress, classes that need more examples, what to review, team quality) or how to do something in the app.';

  @override
  String get askAi_privacy =>
      'Project name, classes, counts, file names and labels are sent from this device to Anthropic. Your data files are not sent. Usage is billed to the key\'s account.';

  @override
  String get askAi_hint => 'Ask a question';

  @override
  String get askAi_send => 'Send';

  @override
  String get askAi_new => 'New conversation';

  @override
  String get askAi_thinking => 'Thinking…';

  @override
  String askAi_usingTool(String tool) {
    return 'Checking $tool…';
  }

  @override
  String askAi_usedTools(String tools) {
    return 'Looked at: $tools';
  }

  @override
  String get askAi_toolStatus => 'progress';

  @override
  String get askAi_toolProject => 'project settings';

  @override
  String get askAi_toolQuality => 'team quality';

  @override
  String get askAi_toolActivity => 'recent work';

  @override
  String get askAi_toolItems => 'item list';

  @override
  String get askAi_q1 =>
      'Where does this project stand, and what should I do next?';

  @override
  String get askAi_q2 => 'Are any classes short of examples?';

  @override
  String get askAi_q3 => 'What should I review first?';

  @override
  String get askAi_q4 => 'How is the team\'s label quality?';

  @override
  String get askAi_truncated => 'The answer was cut off because it was long.';

  @override
  String get askAi_keyNeeded => 'To ask AI, add your Anthropic API key.';

  @override
  String get askAi_saveKey => 'Save key';

  @override
  String get askAi_errorAuth => 'The API key was rejected. Check the key.';

  @override
  String get askAi_errorNetwork =>
      'Could not reach Anthropic. Check your internet connection.';

  @override
  String get askAi_errorBusy => 'Anthropic is busy. Try again in a moment.';

  @override
  String get askAi_errorRefusal =>
      'Claude did not answer this question. Try asking it another way.';

  @override
  String askAi_error(String error) {
    return 'No answer: $error';
  }

  @override
  String get driveAuto_switch => 'Back up automatically';

  @override
  String get driveAuto_switchHint =>
      'New files go to Drive while it\'s connected. Other devices offer to download what they\'re missing.';

  @override
  String driveAuto_uploading(int done, int total) {
    return 'Uploading to Drive $done/$total';
  }

  @override
  String driveAuto_downloading(int done, int total) {
    return 'Downloading from Drive $done/$total';
  }

  @override
  String get driveAuto_failed => 'Drive sync failed.';

  @override
  String driveAuto_missingHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files aren\'t on this device.',
      one: '1 file isn\'t on this device.',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_download => 'Download from Drive';

  @override
  String driveAuto_notUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files aren\'t in Drive yet.',
      one: '1 file isn\'t in Drive yet.',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_connectUpload => 'Connect and upload';

  @override
  String get myPage_title => 'My page';

  @override
  String get myPage_work => 'My work';

  @override
  String get myPage_noWork => 'No work recorded on this device yet.';

  @override
  String get myPage_last7 => 'last 7 days';

  @override
  String get myPage_last30 => 'last 30 days';

  @override
  String get myPage_activeDays => 'active days (30 days)';

  @override
  String myPage_breakdown(int labels, int reviews, int ai) {
    return 'Last 30 days: labels $labels, reviews $reviews, AI and agent $ai';
  }

  @override
  String myPage_lastWork(String when) {
    return 'Last worked $when';
  }

  @override
  String get myPage_workHint =>
      'Counted from the work history kept on this device.';

  @override
  String get myPage_twoWeeksAgo => '2 weeks ago';

  @override
  String get myPage_today => 'Today';

  @override
  String myPage_projects(int count) {
    return 'My projects ($count)';
  }

  @override
  String get myPage_noProjects => 'No projects yet.';

  @override
  String myPage_progress(int done, int total) {
    return 'Labeled $done/$total';
  }

  @override
  String get myPage_personal => 'Personal';

  @override
  String get myPage_shared => 'Shared';

  @override
  String myPage_myWork(int count) {
    return 'my work $count (30 days)';
  }

  @override
  String get myPage_device => 'This device';

  @override
  String myPage_deviceCounts(int projects, int items) {
    return '$projects projects, $items items';
  }

  @override
  String myPage_storage(String used, String quota) {
    return '$used used of $quota available in this browser';
  }

  @override
  String get myPage_persisted =>
      'The browser keeps this data even when space runs low.';

  @override
  String get myPage_notPersisted =>
      'The browser may delete this data when space runs low. Turn on cloud sync to keep a copy.';

  @override
  String get myPage_deviceHint =>
      'Data files (images, text and so on) are kept only on this device unless you back them up to Google Drive.';

  @override
  String get myPage_persist => 'Ask the browser to keep this data';

  @override
  String get myPage_persistDenied =>
      'The browser didn\'t allow it this time. It decides based on how often you use the site.';

  @override
  String get clearDevice_title => 'Clear this device';

  @override
  String get clearDevice_confirm =>
      'First upload all changes, then remove this device\'s projects, labels and data files and download projects and labels again from the cloud. Data files not backed up to Google Drive will need to be picked again.';

  @override
  String get clearDevice_action => 'Clear';

  @override
  String get clearDevice_done =>
      'Cleared this device and downloaded your projects again.';

  @override
  String get clearDevice_failed =>
      'Couldn\'t upload your changes, so nothing was cleared.';

  @override
  String get clearDevice_hint =>
      'Frees space. Projects and labels come back from the cloud.';

  @override
  String get askAi_toolHowTo => 'user guide';

  @override
  String get askAi_q5 => 'How do I export this project as YOLO?';

  @override
  String get feedback_menu => 'Send feedback or a request';

  @override
  String get feedback_title => 'Feedback and requests';

  @override
  String get feedback_intro =>
      'Tell us what you need or what felt inconvenient. The developer reads every message.';

  @override
  String get feedback_kindFeature => 'Feature';

  @override
  String get feedback_kindProblem => 'Problem';

  @override
  String get feedback_kindOther => 'Other';

  @override
  String get feedback_hint =>
      'What would help? For example: \"I want to keep data files in Google Drive from the desktop app.\"';

  @override
  String get feedback_privacy =>
      'Sent with your account email so we can reply, plus your device type and app language. Not shown to other users.';

  @override
  String get feedback_send => 'Send';

  @override
  String get feedback_sent => 'Thanks! Your message was sent.';

  @override
  String get feedback_failed =>
      'Couldn\'t send it. Check your connection and try again.';

  @override
  String get feedback_signInNeeded =>
      'Sign in to send a message from the app, so we can reply to you.';

  @override
  String get feedback_github => 'Post on GitHub instead';

  @override
  String get feedback_githubPublic =>
      'GitHub issues are public: don\'t include personal details or data.';

  @override
  String get feedback_none => 'No messages yet.';

  @override
  String get feedback_adminSection => 'Feedback and requests';

  @override
  String get feedback_wantDesktopDrive => 'I want this in the desktop app too';

  @override
  String get feedback_desktopDriveText =>
      'I\'d like to keep data files in Google Drive from the desktop app.';

  @override
  String askAi_actApprove(Object count) {
    return 'Mark $count items as approved';
  }

  @override
  String askAi_actNeedsFix(Object count) {
    return 'Send $count items back as needs fix';
  }

  @override
  String askAi_actClear(Object count) {
    return 'Clear review marks on $count items';
  }

  @override
  String askAi_actOpen(Object name) {
    return 'Open on the labeling screen: $name';
  }

  @override
  String get askAi_actAutoLabel => 'Open AI auto-labeling for unlabeled items';

  @override
  String askAi_actNote(Object note) {
    return 'Note: $note';
  }

  @override
  String askAi_actMore(Object count) {
    return 'and $count more';
  }

  @override
  String askAi_actSkipped(Object count) {
    return '$count items were left out (not found, no label yet, or already marked).';
  }

  @override
  String get askAi_actRun => 'Run';

  @override
  String get askAi_actOpenButton => 'Open';

  @override
  String get askAi_actDismiss => 'Not now';

  @override
  String get askAi_actDone => 'Done.';

  @override
  String get askAi_actDismissed => 'Not run.';

  @override
  String get askAi_actFailed =>
      'Couldn\'t run it. Try again from the Review & stats page.';

  @override
  String get askAi_toolPropose => 'suggestion';

  @override
  String get projectTile_askAiHint => 'Progress, quality and how-to questions';

  @override
  String get feedback_respond => 'Status & reply';

  @override
  String get feedback_delete => 'Delete';

  @override
  String get feedback_statusReceived => 'Received';

  @override
  String get feedback_statusReviewing => 'Reviewing';

  @override
  String get feedback_statusPlanned => 'Planned';

  @override
  String get feedback_statusDone => 'Done';

  @override
  String get feedback_statusDeclined => 'Not planned';

  @override
  String get feedback_replyHint =>
      'A one-line reply the sender will see (optional)';

  @override
  String get feedback_replyVisible =>
      'The reply shows on the sender\'s My page. Your email is not shown.';

  @override
  String get feedback_replySave => 'Save';

  @override
  String get feedback_requestThis => 'I need this';

  @override
  String get feedback_mineTitle => 'My feedback';

  @override
  String get feedback_mineSend => 'Send feedback';

  @override
  String get feedback_mineEmpty =>
      'You haven\'t sent any feedback yet. Tell us what\'s inconvenient or what you need.';

  @override
  String get feedback_mineIntro => 'What you\'ve sent and where it stands.';

  @override
  String feedback_mineReply(Object reply) {
    return 'Reply: $reply';
  }

  @override
  String get feedback_wantFormat => 'I want other file types';

  @override
  String feedback_dataFormatText(Object kind) {
    return 'I\'d like to add these files in $kind: ';
  }

  @override
  String get feedback_noFormat => 'Don\'t see your format?';

  @override
  String get feedback_exportFormatText =>
      'I\'d like to export in this format: ';

  @override
  String get feedback_importFormatText =>
      'I\'d like to import predictions in this format: ';

  @override
  String get feedback_wantMode => 'Don\'t see the labeling you need?';

  @override
  String get feedback_labelingModeText =>
      'I\'d like to do this kind of labeling: ';

  @override
  String get askAi_actRequest => 'Send a feature request';

  @override
  String get feedback_wait =>
      'Please wait a moment before sending again (once a minute).';

  @override
  String get feedback_duplicate => 'We already have this one. Thanks!';

  @override
  String get feedback_guestNote =>
      'You can send without signing in. Replies show under \"My feedback\" on My page on this device.';

  @override
  String get feedback_report => 'Report';

  @override
  String feedback_errorText(Object message) {
    return 'This went wrong: $message';
  }

  @override
  String agentProposal_title(Object count) {
    return 'Agent suggestions ($count waiting)';
  }

  @override
  String timeSpan_formatColumn(String column, int total) {
    return 'Using the $column column of $total';
  }

  @override
  String timeSpan_columnNth(int n) {
    return '#$n';
  }

  @override
  String get timeSpan_formatIndex => 'a time or index column was skipped';

  @override
  String timeSpan_formatSkipped(int count) {
    return '$count empty or non-numeric cells skipped';
  }

  @override
  String timeSpan_formatRagged(int count) {
    return '$count rows have a different number of cells';
  }

  @override
  String get nav_guide => 'Guide';

  @override
  String get nav_feedback => 'Feedback';

  @override
  String get nav_admin => 'Operator';

  @override
  String get nav_label => 'Main menu';

  @override
  String get projectTile_notStarted => 'Not started';

  @override
  String projectTile_members(int count) {
    return '$count members';
  }

  @override
  String get nav_agent => 'PC agent';

  @override
  String get projectList_newMenu => 'More ways to add a project';

  @override
  String get projectList_createNew => 'Create new';

  @override
  String get nav_todo => 'To do';

  @override
  String get nav_activity => 'Activity';

  @override
  String get todo_attention => 'Needs attention';

  @override
  String get todo_continue => 'Pick up where you left off';

  @override
  String todo_conflicts(int count) {
    return '$count label conflicts';
  }

  @override
  String todo_warnings(int count) {
    return '$count items with warnings';
  }

  @override
  String get todo_setup => 'Finish setting up collaboration';

  @override
  String get todo_empty => 'Nothing to do right now.';

  @override
  String get todo_emptyHint =>
      'Start labeling a project and it will show up here so you can pick it up again.';

  @override
  String get activityFeed_hint => 'Recent work across all projects';

  @override
  String todo_remaining(int count) {
    return '$count left';
  }

  @override
  String get todo_resume => 'Continue';

  @override
  String get todo_recent => 'Recent activity';

  @override
  String get todo_seeAll => 'See all';

  @override
  String get todo_allClear => 'Nothing to check. All clear.';

  @override
  String get todo_noContinue => 'Projects you start labeling will appear here.';

  @override
  String get todo_goProjects => 'Go to projects';

  @override
  String get nav_models => 'Models';

  @override
  String get hub_title => 'AI models';

  @override
  String get hub_intro =>
      'Connect AI that helps you label, then apply it to a project.';

  @override
  String get hub_connected => 'Connected AI';

  @override
  String get hub_claudeTitle => 'Claude (Anthropic API)';

  @override
  String get hub_claudeDesc =>
      'Looks at images and text and suggests labels. Called from this device with your own API key.';

  @override
  String get hub_keySet => 'Add key';

  @override
  String get hub_keyChange => 'Change key';

  @override
  String get hub_agentTitle => 'PC agent (MCP)';

  @override
  String get hub_agentDesc =>
      'Let an agent you already use (Claude Desktop, Cursor and more) look at your data and suggest labels.';

  @override
  String get hub_agentOpen => 'Connection settings';

  @override
  String get hub_importTitle => 'Your model\'s predictions';

  @override
  String get hub_importDesc =>
      'Bring in results from a model you ran yourself (COCO, YOLO, JSON and more) and check them on the review screen.';

  @override
  String get hub_pickProject => 'Choose a project';

  @override
  String get hub_apply => 'Apply to a project';

  @override
  String get hub_importPredictions => 'Import predictions';

  @override
  String get hub_unsupportedMode =>
      'AI auto-labeling isn\'t available for this type yet';

  @override
  String get hub_noProjects => 'Create a project to apply AI here.';

  @override
  String get hub_statusReady => 'Ready';

  @override
  String get hub_statusNeedsKey => 'Needs a key';

  @override
  String get hub_statusOff => 'Not connected';

  @override
  String get hub_statusUnsupported => 'Computer only';

  @override
  String get local_title => 'Open models';

  @override
  String get local_intro =>
      'Apache/MIT models that download to this browser. Your files never leave this device.';

  @override
  String get local_runsHere =>
      'Runs on this device; your files are not sent anywhere. The first run takes a while to download the model.';

  @override
  String get local_taskClassify => 'Classify';

  @override
  String get local_taskDetect => 'Boxes';

  @override
  String get local_taskCoco => 'Boxes, 80 objects';

  @override
  String get local_descClassify =>
      'Classifies images by class name alone, no training.';

  @override
  String get local_descDetect => 'Finds objects by class name and draws boxes.';

  @override
  String get local_descCoco =>
      'Finds 80 common objects (person, car, dog…). Use English class names.';

  @override
  String local_sizeApprox(int mb) {
    return 'About $mb MB';
  }

  @override
  String local_size(int mb) {
    return '$mb MB';
  }

  @override
  String get local_download => 'Download';

  @override
  String get local_remove => 'Delete';

  @override
  String local_downloading(int pct) {
    return 'Downloading $pct%';
  }

  @override
  String get local_ready => 'Downloaded';

  @override
  String get local_failed => 'Download failed';

  @override
  String get local_webOnly => 'Available in the web app (Chrome, Edge).';

  @override
  String get local_desktopHint =>
      'Let AI label there first; the labels sync to this app and your phone, and Drive backup brings the files too.';

  @override
  String get segmentation_toolSmart => 'AI select';

  @override
  String get segmentation_smartHint =>
      'Click an object and the AI paints its region. Add more points to refine.';

  @override
  String segmentation_smartModel(String model) {
    return '$model (CPU)';
  }

  @override
  String get segmentation_smartBusy => 'Finding the area…';

  @override
  String segmentation_smartFailed(String error) {
    return 'AI select failed: $error';
  }

  @override
  String get local_taskSegment => 'Region';

  @override
  String get local_descSegment =>
      'For the AI select tool: click an object to get its region.';

  @override
  String get segmentation_smartAdd => 'Add';

  @override
  String get segmentation_smartSubtract => 'Subtract';

  @override
  String segmentation_smartPoints(int count) {
    return '$count points';
  }

  @override
  String get segmentation_smartDone => 'Done';

  @override
  String get segmentation_smartCancel => 'Cancel';

  @override
  String segmentation_smartModelGpu(String model) {
    return '$model (GPU)';
  }

  @override
  String get shortcut_smartSubtract => 'AI select: subtract a part';

  @override
  String get key_click => 'click';

  @override
  String get local_gpuTitle => 'GPU acceleration (WebGPU)';

  @override
  String get local_gpuDesc =>
      'Faster, but downloads are about 4× larger. Falls back to the CPU if it fails.';

  @override
  String get local_gpuUnavailable =>
      'Not supported in this browser; runs on the CPU.';

  @override
  String get local_gpuPhone => 'Off by default on phones.';

  @override
  String get local_deviceTitle => 'This device:';

  @override
  String local_deviceGpu(String name) {
    return 'GPU $name';
  }

  @override
  String local_deviceMemory(String gb) {
    return '$gb GB memory';
  }

  @override
  String local_deviceFree(String size) {
    return '$size free';
  }

  @override
  String get local_fitOk => 'Should run on this device';

  @override
  String get local_fitHard => 'Likely too heavy here';

  @override
  String get local_whyNoSpace => 'Not enough storage';

  @override
  String get local_whyLowSpace => 'Storage is tight';

  @override
  String get local_whyLowMemory => 'Memory may run short';

  @override
  String get local_whyPhone => 'May be heavy for a phone';

  @override
  String get local_whySlowCpu => 'May be slow without a GPU';

  @override
  String get local_test => 'Test run';

  @override
  String get local_testRunning => 'Running a test…';

  @override
  String local_testOk(String sec, String device) {
    return 'Test passed, ${sec}s, $device';
  }

  @override
  String local_testFailed(String error) {
    return 'Test failed: $error';
  }

  @override
  String get projectList_statToday => 'labeled today';

  @override
  String get projectList_statAttention => 'to check';

  @override
  String todo_todayDone(int count) {
    return '$count labeled today';
  }

  @override
  String todo_moreActive(int count) {
    return '$count more in progress';
  }

  @override
  String get local_groupClassify => 'Classify items';

  @override
  String get local_groupBox => 'Boxes';

  @override
  String get local_groupRegion => 'Paint areas & polygons';

  @override
  String local_groupFits(int count) {
    return 'Fits $count of your projects';
  }

  @override
  String get local_groupNoFit => 'No matching project yet';

  @override
  String get local_recommended => 'Try first';

  @override
  String hub_lastUse(String project, int count, String when) {
    return 'Last used: $project, $count suggestions, $when';
  }

  @override
  String get configPage_defaultName => 'New project';

  @override
  String configPage_classExamples(String examples) {
    return 'e.g. $examples';
  }

  @override
  String get configPage_useExamples => 'Use these examples';

  @override
  String get configPage_needClass =>
      'Add at least one class to create the project.';

  @override
  String get configPage_noDataTitle => 'Continue without data?';

  @override
  String get configPage_noDataBody =>
      'There are no files to label yet. You can add them later in project settings.';

  @override
  String get configPage_addDataNow => 'Add data';

  @override
  String get configPage_skipData => 'Add later';

  @override
  String get projectTile_addData => 'Add data';

  @override
  String get projectTile_noData => 'No data yet';

  @override
  String get projectList_trySample => 'Try a sample';

  @override
  String get projectList_trySampleHint =>
      '9 shape images, about a minute. You can delete it afterwards.';

  @override
  String get sample_name => 'Sample: shapes';

  @override
  String get sample_circle => 'circle';

  @override
  String get sample_square => 'square';

  @override
  String get sample_triangle => 'triangle';

  @override
  String get review_changedSinceApproval =>
      'The label changed after it was approved. Please review it again.';

  @override
  String get review_changedShort => 'Changed after approval';

  @override
  String projectTile_approved(int approved) {
    return 'Approved $approved';
  }

  @override
  String projectTile_changed(int count) {
    return '$count changed after approval';
  }

  @override
  String projectList_statApproved(int percent) {
    return 'approved ($percent%)';
  }

  @override
  String get submit_action => 'Submit';

  @override
  String get submit_title => 'Submit for review';

  @override
  String get submit_hint =>
      'Reviewers only see what you submit. If you edit a label after submitting, submit it again.';

  @override
  String get submit_selectAll => 'Select all';

  @override
  String submit_button(int count) {
    return 'Submit $count';
  }

  @override
  String get submit_none => 'Nothing new to submit';

  @override
  String submit_done(int count) {
    return 'Submitted $count';
  }

  @override
  String get submit_failed =>
      'Couldn\'t submit. Check your connection and try again.';

  @override
  String get submit_warning => 'Has problems';

  @override
  String get submit_resubmit => 'Edited after submitting';

  @override
  String get submit_submitted => 'Submitted';

  @override
  String get submit_withdraw => 'Withdraw';

  @override
  String get submit_current => 'Submit this item';

  @override
  String get review_submitted => 'Submitted';

  @override
  String review_submittedBy(String name) {
    return 'Submitted by $name';
  }

  @override
  String get labeling_export => 'Export';

  @override
  String get projectTile_continue => 'Continue';

  @override
  String get activity_trendSoon =>
      'The trend line appears after two days of records.';

  @override
  String get common_undo => 'Undo';

  @override
  String review_approvedOne(String name) {
    return 'Approved: $name';
  }

  @override
  String review_approvedMany(int count) {
    return 'Approved $count items';
  }

  @override
  String get review_viewList => 'List';

  @override
  String get review_viewGrid => 'Grid';

  @override
  String get review_viewByClass => 'By class';

  @override
  String get review_previewEmpty => 'Pick an item to see it large here';

  @override
  String get review_openInLabeling => 'Open in labeling';

  @override
  String get review_noPreview =>
      'No picture for this item. Open it in labeling to see the data.';

  @override
  String review_position(int index, int total) {
    return '$index of $total';
  }

  @override
  String get dispute_compare => 'Overlay';

  @override
  String get dispute_compareHint =>
      'Each person in a different color. Tap a name to show or hide.';

  @override
  String projectTile_submitted(int count) {
    return '$count submitted';
  }

  @override
  String get projectTile_submittedTip =>
      'Labels sent for review that no one has approved yet';

  @override
  String get common_save => 'Save';

  @override
  String get review_noteTitle => 'Note for the fix';

  @override
  String get review_noteDelete => 'Delete note';

  @override
  String get review_reasonClass => 'Wrong class';

  @override
  String get review_reasonBounds => 'Loose edges';

  @override
  String get review_reasonMissing => 'Missing mark';

  @override
  String get review_reasonExtra => 'Extra mark';

  @override
  String get review_reasonUnclear => 'Hard to tell';

  @override
  String get review_notePeek => 'Note';

  @override
  String get local_fitNote =>
      'An estimate from what the browser reports about this device (memory, storage). To be sure, use Test.';

  @override
  String get review_addNote => 'Add note';

  @override
  String get review_editNote => 'Edit note';

  @override
  String get firstSteps_title => 'Getting started';

  @override
  String get firstSteps_body =>
      'Try these four steps once and you will know the whole flow.';

  @override
  String get firstSteps_create => 'Create a project';

  @override
  String get firstSteps_label => 'Add labels';

  @override
  String get firstSteps_review => 'Review labels';

  @override
  String get firstSteps_export => 'Export';

  @override
  String get firstSteps_go => 'Try it';

  @override
  String get firstSteps_allDone =>
      'You have tried every step. Start with your own data now.';

  @override
  String get firstSteps_showOnList => 'Show on the project list';

  @override
  String get tip_review =>
      'Here you approve labels or flag ones that need fixing. New to reviewing? See how it works first.';

  @override
  String get tip_project =>
      'Add data, then the names (classes) to tag it with, and you can start labeling. First project? See how it works first.';

  @override
  String get firstSteps_createHint => 'Put your data and names together';

  @override
  String get firstSteps_labelHint => 'Pick the right name for each item';

  @override
  String get firstSteps_reviewHint => 'Approve right labels, flag wrong ones';

  @override
  String get firstSteps_exportHint =>
      'Download files for training (COCO, YOLO…)';

  @override
  String get projectList_orOwnData => 'Or start with your own data';

  @override
  String get data_pickFolder => 'Choose folder';

  @override
  String get data_pickFiles => 'Choose files';

  @override
  String get data_moreSources => 'From elsewhere';

  @override
  String get data_dropTitle => 'Drop a folder or files here';

  @override
  String get data_addTitle => 'Add the data to label';

  @override
  String get data_sourceBodyFolder =>
      'A folder is read in place, nothing is copied. Files you choose are kept in this browser. ZIP works too.';

  @override
  String get data_sourceBodyFiles =>
      'Files you choose are kept in this browser. ZIP works too.';

  @override
  String get data_dropMore => 'To add more, drop them anywhere on this page.';

  @override
  String data_classesFoundFolders(int count) {
    return 'Found $count class ideas in the folder names.';
  }

  @override
  String data_classesFoundFiles(int count) {
    return 'Found $count class ideas in the file names.';
  }

  @override
  String data_classesAdded(int count) {
    return '$count classes from the names are set. You can change them in the next step.';
  }

  @override
  String get data_useAsClasses => 'Use as classes';

  @override
  String quick_ready(int count, int classes) {
    return 'Added $count items and $classes classes from the folder names. Check them and tap Create. You can change the name and labeling type in step 1.';
  }

  @override
  String quick_readyNoClass(int count) {
    return 'Added $count items. Set the classes (the names you will attach) and tap Create.';
  }

  @override
  String get projectList_quickFolder => 'Start from a folder';

  @override
  String get projectList_quickFiles => 'Start from files';

  @override
  String get projectList_quickHint =>
      'The folder name becomes the project name and subfolder names become classes. You can also drop a folder on this page.';

  @override
  String get projectList_dropToStart => 'Drop to start a new project';

  @override
  String get class_rename => 'Rename class';

  @override
  String class_renamedLabels(int count) {
    return 'Also renamed it in $count labels.';
  }

  @override
  String class_deleteTitle(String name) {
    return 'Delete class \"$name\"?';
  }

  @override
  String class_deleteInUse(int count) {
    return '$count labels use this class. They stay, but with a name that is no longer in the class list. To keep them, rename the class instead.';
  }

  @override
  String data_showFiles(int count) {
    return 'Show files ($count)';
  }

  @override
  String get ai_examplesTitle => 'Learn from human labels';

  @override
  String ai_examplesOn(int count) {
    return 'Sends $count labels people made as examples, so the AI follows this project\'s conventions. This makes each request larger; the examples are cached after the first item.';
  }

  @override
  String ai_examplesLocal(int count) {
    return 'Uses $count labels people made to learn what each class looks like in this project.';
  }

  @override
  String get ai_examplesNone =>
      'No labels made or approved by people yet. After you label a few items, the AI can use them as examples.';

  @override
  String get ai_examplesNeedAll =>
      'Label at least one item of every class to use examples with this model.';

  @override
  String ai_checkButton(int count) {
    return 'Try on $count human labels first';
  }

  @override
  String get ai_checkHint =>
      'Runs the AI on labels that are not used as examples and compares. Nothing is saved.';

  @override
  String get ai_checkRunning => 'Comparing with human labels';

  @override
  String ai_checkResult(int agreed, int total) {
    return 'Matched $agreed of $total human labels.';
  }

  @override
  String ai_checkFailed(int count) {
    return '$count could not be checked.';
  }

  @override
  String ai_examplesThreshold(int count) {
    return 'Runs the model on $count items people labeled and sets, for each class, how confident it must be before a box is kept.';
  }

  @override
  String ai_scopeAiDrafts(int count) {
    return 'Redo unchecked AI drafts ($count)';
  }

  @override
  String get ai_scopeAllHint => 'Replaces labels people made or fixed.';

  @override
  String get ai_overwriteTitle => 'Replace human labels?';

  @override
  String ai_overwriteBody(int count) {
    return '$count labels that people made or fixed will be replaced with AI answers. You can undo this run afterwards.';
  }

  @override
  String get ai_overwriteConfirm => 'Replace';

  @override
  String get ai_undo => 'Undo this AI run';

  @override
  String ai_undone(int count) {
    return 'Restored $count items to how they were before the AI run.';
  }

  @override
  String ai_undoKept(int count) {
    return '$count were left as they are because someone changed or approved them since.';
  }

  @override
  String get labeling_aiDraftBodyWorker =>
      'If it is right, leave it; if not, fix it. A reviewer approves it after you submit.';

  @override
  String get labeling_aiNext => 'Next';

  @override
  String get ai_reviewNow => 'Review now';

  @override
  String get review_discardDrafts => 'Discard shown AI drafts';

  @override
  String review_discardDraftsConfirm(int count) {
    return 'Clear the labels of $count AI drafts that no one has changed? People\'s fixes are kept.';
  }

  @override
  String get review_discard => 'Discard';

  @override
  String review_discarded(int count) {
    return 'Discarded $count AI drafts.';
  }

  @override
  String get submit_aiDraft => 'AI draft not checked yet';

  @override
  String get stage_empty => 'Empty';

  @override
  String get stage_aiDraft => 'AI draft';

  @override
  String get stage_labeled => 'Labeled';

  @override
  String get stage_submitted => 'Submitted';

  @override
  String get stage_needsFix => 'Needs fix';

  @override
  String get stage_approved => 'Approved';

  @override
  String get stage_changed => 'Changed after approval';

  @override
  String get labeling_changedTitle =>
      'This label changed after it was approved';

  @override
  String get labeling_changedBody =>
      'If you leave it like this, a reviewer will check it again.';

  @override
  String get review_sortLowConfidence => 'Least confident first';

  @override
  String review_confidence(int percent) {
    return 'Confidence $percent%';
  }

  @override
  String get review_noScore => 'No score';

  @override
  String get labeling_needsFixTitle => 'The reviewer asked for a fix';

  @override
  String get labeling_needsFixBody =>
      'Fix the label and the reviewer will check it again.';

  @override
  String get labeling_needsFixSubmit =>
      'Fix the label and submit it again for review.';

  @override
  String get labeling_fixedTitle => 'Fixed, waiting for the reviewer';

  @override
  String get labeling_fixedBody => 'It is done once the reviewer approves it.';

  @override
  String get labeling_fixedSubmit =>
      'Submit it again so the reviewer can approve it.';

  @override
  String get review_fixedSinceFlag => 'Fixed after the request';

  @override
  String export_unreviewedWarn(int ai, int fix) {
    return '$ai unchecked AI drafts and $fix items that need a fix will be included.';
  }

  @override
  String get cycle_review => 'Review';

  @override
  String get cycle_byHand => 'Label by hand';

  @override
  String get cycle_fixAgain => 'Fix and resend';

  @override
  String get cycle_changed => 'Changed after approval: review again';

  @override
  String get guide_cycle_t => 'From labeling to approval';

  @override
  String get guide_cycle_b =>
      'Items sent back as needs fix go to review again once fixed. Changing an approved label sends it back to review.';

  @override
  String get firstSteps_cycle => 'See the flow';

  @override
  String get flow_kind => 'Name and type';

  @override
  String get flow_data => 'Data';

  @override
  String get flow_classes => 'Classes';

  @override
  String get flow_labeling => 'Labeling';

  @override
  String get flow_suggest => 'Ideas from names';

  @override
  String get flow_invite => 'Invite link';

  @override
  String get flow_submit => 'Submit';

  @override
  String get flow_readOnly => 'Read only';

  @override
  String get flow_agent => 'PC agent';

  @override
  String get flow_import => 'Import predictions';

  @override
  String get flow_examples => 'Human examples';

  @override
  String get flow_checkFix => 'Check or fix';

  @override
  String get guide_pc0_t => 'The project at a glance';

  @override
  String get guide_pc0_b =>
      'Set it up, label, review, export. Add data first and file names suggest your classes.';

  @override
  String get guide_cb0_t => 'Working together at a glance';

  @override
  String get guide_cb0_b =>
      'The owner invites members with a link. Reviewers approve what editors submit, or send it back.';

  @override
  String get guide_ai0_t => 'AI drafts at a glance';

  @override
  String get guide_ai0_b =>
      'Whichever way you run it, results arrive as AI drafts. A person\'s check or fix turns them into labels. A few human labels as examples help the AI match.';

  @override
  String get guide_title_ai => 'Using AI drafts';
}
