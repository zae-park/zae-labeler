// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get app_title => 'Zae-Labeler: डेटा लेबलिंग ऐप';

  @override
  String get common_ok => 'ठीक है';

  @override
  String get common_cancel => 'रद्द करें';

  @override
  String get common_error => 'त्रुटि';

  @override
  String get common_warning => 'चेतावनी';

  @override
  String get common_loading => 'लोड हो रहा है';

  @override
  String get common_success => 'सफल';

  @override
  String get splashPage_start => 'शुरू करने के लिए क्लिक करें';

  @override
  String get splashPage_error =>
      'यह ईमेल पहले से पंजीकृत है। कृपया कोई दूसरा लॉगिन तरीका आज़माएँ।';

  @override
  String get splashPage_google => 'Google से लॉगिन';

  @override
  String get splashPage_github => 'GitHub से लॉगिन';

  @override
  String get splashPage_guest => 'मेहमान के रूप में लॉगिन';

  @override
  String get splashPage_guest_guide => 'मेहमान मोड';

  @override
  String get splashPage_guest_message =>
      'मेहमान मोड बाहरी लिंक (नाइटली संस्करण) पर ले जाता है।\nमेहमान मोड में आपका काम ब्राउज़र में सहेजा जाता है और मिट सकता है।\nक्या आप आगे बढ़ना चाहते हैं?';

  @override
  String get splashPage_guest_cancel => 'नहीं';

  @override
  String get splashPage_guest_confirm => 'हाँ';

  @override
  String get projectList_title => 'प्रोजेक्ट';

  @override
  String get projectList_empty =>
      'कोई प्रोजेक्ट नहीं है। कृपया एक प्रोजेक्ट बनाएँ।';

  @override
  String get appbar_refresh => 'रीफ़्रेश';

  @override
  String get appbar_language => 'भाषा चुनें';

  @override
  String get appbar_project_create => 'प्रोजेक्ट बनाएँ';

  @override
  String get appbar_project_import => 'प्रोजेक्ट आयात करें';

  @override
  String get projectTile_mode => 'मोड';

  @override
  String get projectTile_label => 'लेबलिंग';

  @override
  String get projectTile_edit => 'संपादित करें';

  @override
  String get projectTile_download => 'प्रोजेक्ट फ़ाइल डाउनलोड करें';

  @override
  String get projectTile_delete => 'हटाएँ';

  @override
  String get projectTile_deleteEnsure =>
      'क्या आप सच में यह प्रोजेक्ट हटाना चाहते हैं?';

  @override
  String get projectTile_deleteMessage => 'प्रोजेक्ट हटा दिया गया';

  @override
  String get configPage_title_create => 'नया प्रोजेक्ट';

  @override
  String get configPage_title_edit => 'प्रोजेक्ट संपादित करें';

  @override
  String get configPage_project_name => 'प्रोजेक्ट का नाम';

  @override
  String get configPage_labeling_mode => 'लेबलिंग का प्रकार';

  @override
  String get configPage_classes => 'क्लास';

  @override
  String get configPage_dataList => 'डेटा सूची';

  @override
  String get configPage_confirm => 'पुष्टि करें';

  @override
  String get progressBar_complete => 'लेबल वाले';

  @override
  String get progressBar_incomplete => 'खाली';

  @override
  String get progressBar_warning => 'चेतावनी';

  @override
  String labeling_status_summary(
    Object complete,
    Object warning,
    Object incomplete,
  ) {
    return 'लेबल वाले: $complete  |  चेतावनी: $warning  |  खाली: $incomplete';
  }

  @override
  String get navigation_prev => 'पिछला';

  @override
  String get navigation_next => 'अगला';

  @override
  String get project_name => 'प्रोजेक्ट का नाम';

  @override
  String get labeling_mode => 'लेबलिंग का प्रकार';

  @override
  String get add_class => 'क्लास जोड़ें';

  @override
  String get class_list => 'क्लास सूची';

  @override
  String get save_project => 'प्रोजेक्ट सहेजें';

  @override
  String get select_directory => 'फ़ोल्डर चुनें';

  @override
  String get upload_file => 'फ़ाइल अपलोड करें';

  @override
  String get message_import_project_failed => 'प्रोजेक्ट आयात नहीं हो सका।';

  @override
  String get message_import_project_success => 'प्रोजेक्ट आयात हो गया।';

  @override
  String get common_retry => 'फिर से कोशिश करें';

  @override
  String get common_add => 'जोड़ें';

  @override
  String get app_startFailed => 'ऐप शुरू नहीं हो सका।';

  @override
  String get appbar_theme => 'थीम';

  @override
  String get appbar_refreshProgress => 'प्रगति रीफ़्रेश करें';

  @override
  String get theme_system => 'सिस्टम';

  @override
  String get theme_light => 'लाइट';

  @override
  String get theme_dark => 'डार्क';

  @override
  String get mode_singleClassification => 'हर आइटम का वर्गीकरण (एक चुनें)';

  @override
  String get mode_multiClassification => 'हर आइटम का वर्गीकरण (कई)';

  @override
  String get mode_crossClassification => 'जोड़ियों की तुलना';

  @override
  String get mode_singleClassSegmentation => 'क्षेत्र रंगें (हाँ/नहीं)';

  @override
  String get mode_multiClassSegmentation => 'क्षेत्र रंगें (कई क्लास)';

  @override
  String projectList_loadFailed(String error) {
    return 'प्रोजेक्ट लोड नहीं हो सके: $error';
  }

  @override
  String projectTile_downloadFailed(String error) {
    return 'डाउनलोड विफल: $error';
  }

  @override
  String get configPage_className => 'क्लास का नाम';

  @override
  String get configPage_selectFiles => 'फ़ाइलें चुनें';

  @override
  String get configPage_selectDirectory => 'डेटा फ़ोल्डर चुनें';

  @override
  String get configPage_saving => 'सहेजा जा रहा है…';

  @override
  String get configPage_saveFailed => 'प्रोजेक्ट सहेजा नहीं जा सका।';

  @override
  String configPage_created(String name) {
    return 'प्रोजेक्ट \"$name\" बनाया गया।';
  }

  @override
  String configPage_updated(String name) {
    return 'प्रोजेक्ट \"$name\" अपडेट किया गया।';
  }

  @override
  String get configPage_nameRequired => 'कृपया प्रोजेक्ट का नाम लिखें।';

  @override
  String get labeling_initFailed => 'लेबलिंग स्क्रीन नहीं खुल सकी।';

  @override
  String get labeling_noData => 'लेबल करने के लिए कोई डेटा नहीं है।';

  @override
  String get labeling_crossNeedsTwo =>
      'क्रॉस वर्गीकरण के लिए कम से कम दो डेटा चाहिए।';

  @override
  String get labeling_exportZip => 'लेबल डाउनलोड करें (ZIP)';

  @override
  String get labeling_exportDone => 'लेबल निर्यात हो गए।';

  @override
  String labeling_exportFailed(String error) {
    return 'निर्यात विफल: $error';
  }

  @override
  String labeling_position(String position, String name) {
    return 'आइटम $position, $name';
  }

  @override
  String get segmentation_eraser => 'इरेज़र';

  @override
  String get segmentation_clear => 'लेबल मिटाएँ';

  @override
  String get viewer_noImage => 'दिखाने के लिए कोई छवि नहीं है।';

  @override
  String get viewer_noJson => 'कोई JSON लोड नहीं है।';

  @override
  String get viewer_emptyJson => 'यह JSON खाली है।';

  @override
  String get viewer_unsupported => 'यह फ़ाइल प्रकार समर्थित नहीं है।';

  @override
  String get notFound_title => 'पेज नहीं मिला';

  @override
  String get notFound_message =>
      'यह पेज मौजूद नहीं है।\n5 सेकंड में होम पर जा रहे हैं।';

  @override
  String get notFound_goHome => 'अभी होम पर जाएँ';

  @override
  String get common_close => 'बंद करें';

  @override
  String get labeling_classes => 'क्लास';

  @override
  String get labeling_autoAdvance => 'लेबल करने के बाद अगले पर जाएँ';

  @override
  String get labeling_nextIncomplete => 'अगला बिना लेबल';

  @override
  String get labeling_allComplete => 'सभी आइटम लेबल हो चुके हैं।';

  @override
  String get labeling_saving => 'सहेजा जा रहा है…';

  @override
  String get labeling_saved => 'सहेजा गया';

  @override
  String get labeling_saveFailed => 'सहेजना विफल';

  @override
  String get labeling_shortcuts => 'कीबोर्ड शॉर्टकट';

  @override
  String get labeling_source => 'संदर्भ';

  @override
  String get labeling_target => 'तुलना';

  @override
  String get shortcut_prevNext => 'पिछला / अगला आइटम';

  @override
  String get shortcut_firstLast => 'पहला / आखिरी आइटम';

  @override
  String get shortcut_nextIncomplete => 'बिना लेबल वाला अगला आइटम';

  @override
  String get shortcut_selectClass => 'क्लास 1–9 चुनें';

  @override
  String get shortcut_help => 'शॉर्टकट दिखाएँ';

  @override
  String get shortcut_zoom => 'ज़ूम इन/आउट (व्हील से खींचकर खिसकाएँ)';

  @override
  String get shortcut_eraser => 'इरेज़र चालू/बंद';

  @override
  String get shortcut_segTools => 'ब्रश / भरण / किनारा ट्रेस';

  @override
  String get shortcut_edgeClose => 'किनारा ट्रेस: भरें / रद्द करें';

  @override
  String get shortcut_brush => 'ब्रश छोटा / बड़ा';

  @override
  String get shortcut_undoRedo => 'पूर्ववत / फिर से करें';

  @override
  String get segmentation_brushSize => 'ब्रश का आकार';

  @override
  String get segmentation_resolution => 'मास्क की बारीकी (प्रति भुजा सेल)';

  @override
  String get segmentation_toolBrush => 'ब्रश';

  @override
  String get segmentation_toolFill => 'भरण';

  @override
  String get segmentation_toolEdge => 'किनारा ट्रेस';

  @override
  String get segmentation_fillHint =>
      'किसी बिंदु पर क्लिक करें — भरण जुड़े हुए मिलते-जुलते सेल तक फैल जाएगा।';

  @override
  String get segmentation_fillByColor => 'छवि का रंग';

  @override
  String get segmentation_fillByMask => 'रंगा हुआ हिस्सा';

  @override
  String get segmentation_tolerance => 'रंग सहनशीलता';

  @override
  String get segmentation_edgeHint =>
      'किसी वस्तु के किनारे पर बिंदु क्लिक करें; रेखा किनारे से चिपक जाएगी। अंदर भरने के लिए पहले बिंदु पर क्लिक करें या Enter दबाएँ। Backspace आखिरी बिंदु हटाता है, Esc रद्द करता है।';

  @override
  String get segmentation_edgeClose => 'रूपरेखा भरें';

  @override
  String get segmentation_opacity => 'मास्क की अपारदर्शिता';

  @override
  String get segmentation_undo => 'पूर्ववत करें';

  @override
  String get segmentation_redo => 'फिर से करें';

  @override
  String get segmentation_clearConfirm => 'इस आइटम के सभी लेबल मिटाएँ?';

  @override
  String get projectList_new => 'नया प्रोजेक्ट';

  @override
  String get projectList_search => 'प्रोजेक्ट खोजें';

  @override
  String get projectList_sort => 'क्रम';

  @override
  String get sort_default => 'डिफ़ॉल्ट क्रम';

  @override
  String get sort_name => 'नाम';

  @override
  String projectList_noMatch(String query) {
    return '\"$query\" से मेल खाता कोई प्रोजेक्ट नहीं है।';
  }

  @override
  String get projectList_emptyTitle => 'अभी कोई प्रोजेक्ट नहीं';

  @override
  String get projectList_emptyBody =>
      'प्रोजेक्ट में वे चित्र या टेक्स्ट होते हैं जिन्हें आप लेबल करना चाहते हैं, और वे नाम जो आप लगाएँगे। नए हैं? पहले नमूना आज़माएँ।';

  @override
  String projectTile_dataCount(int count) {
    return '$count आइटम';
  }

  @override
  String projectTile_classCount(int count) {
    return '$count क्लास';
  }

  @override
  String get projectTile_more => 'और विकल्प';

  @override
  String get projectTile_files => 'एक्सपोर्ट और बैकअप';

  @override
  String get projectTile_exportHint => 'COCO, YOLO और अन्य ट्रेनिंग फ़ॉर्मैट';

  @override
  String get projectTile_downloadHint =>
      'सेटिंग और लेबल एक फ़ाइल में, दूसरे डिवाइस पर आयात के लिए';

  @override
  String projectTile_progress(int complete, int total) {
    return 'लेबल $complete / $total';
  }

  @override
  String get account_signedOut => 'लॉगिन नहीं है';

  @override
  String get account_localOnly =>
      'प्रोजेक्ट केवल इसी डिवाइस पर सहेजे जाते हैं।';

  @override
  String get account_syncInfo =>
      'लॉगिन करें और अपने प्रोजेक्ट व लेबल किसी भी डिवाइस पर जारी रखें।\nडेटा फ़ाइलें हर डिवाइस पर अलग रहती हैं।';

  @override
  String get account_signIn => 'लॉगिन';

  @override
  String get account_signOut => 'लॉगआउट';

  @override
  String get account_signOutConfirm =>
      'लॉगआउट करें? आपके खाते में सहेजे प्रोजेक्ट वहीं रहेंगे।';

  @override
  String get account_google => 'Google से जारी रखें';

  @override
  String get account_github => 'GitHub से जारी रखें';

  @override
  String get account_menu => 'खाता';

  @override
  String get settings_title => 'सेटिंग';

  @override
  String get settings_appearance => 'रूप-रंग';

  @override
  String get settings_language => 'भाषा';

  @override
  String get settings_labeling => 'लेबलिंग';

  @override
  String get settings_about => 'ऐप के बारे में';

  @override
  String get settings_build => 'बिल्ड';

  @override
  String get settings_help => 'स्वागत गाइड फिर से देखें';

  @override
  String get common_back => 'वापस';

  @override
  String get configPage_stepBasics => 'नाम और प्रकार';

  @override
  String get configPage_stepData => 'डेटा';

  @override
  String get configPage_create => 'प्रोजेक्ट बनाएँ';

  @override
  String get configPage_classHint =>
      'क्लास वे नाम हैं जो आप आइटम पर लगाएँगे (जैसे बिल्ली, कुत्ता)। एक लिखकर Enter दबाएँ, या कॉमा से अलग सूची पेस्ट करें।';

  @override
  String get configPage_classOrderHint =>
      'नाम बदलने के लिए उस पर टैप करें, क्रम बदलने के लिए खींचें। पहले नौ को 1–9 शॉर्टकट मिलते हैं।';

  @override
  String get configPage_noClasses => 'अभी कोई क्लास नहीं।';

  @override
  String get configPage_noData =>
      'अभी कोई डेटा नहीं। जिन फ़ाइलों को लेबल करना है उन्हें जोड़ें।';

  @override
  String get configPage_clearData => 'सब हटाएँ';

  @override
  String configPage_clearDataConfirm(int count) {
    return 'इस प्रोजेक्ट से सभी $count आइटम हटाएँ?';
  }

  @override
  String get configPage_modeChangeTitle => 'लेबलिंग का प्रकार बदलें?';

  @override
  String configPage_modeChangeBody(int count) {
    return 'सहेजे गए $count लेबल हट जाएँगे। इसे पूर्ववत नहीं किया जा सकता।';
  }

  @override
  String get configPage_modeChange => 'प्रकार बदलें';

  @override
  String get mode_desc_singleClassification =>
      'हर आइटम के लिए ठीक एक क्लास चुनें।';

  @override
  String get mode_desc_multiClassification =>
      'हर आइटम के लिए कितनी भी क्लास चुनें।';

  @override
  String get mode_desc_crossClassification =>
      'दो आइटम की तुलना करें और उनका संबंध लेबल करें।';

  @override
  String get mode_desc_singleClassSegmentation =>
      'जहाँ एक क्लास है वहाँ रंगें (बाइनरी मास्क)।';

  @override
  String get mode_desc_multiClassSegmentation =>
      'क्षेत्र रंगें; हर पिक्सेल को कई में से एक क्लास मिलती है।';

  @override
  String get fileType_image => 'छवियाँ';

  @override
  String get fileType_series => 'टाइम सीरीज़';

  @override
  String get fileType_object => 'JSON';

  @override
  String get fileType_other => 'अन्य';

  @override
  String get splash_tagline => 'डेटा लेबलिंग, सीधे आपके ब्राउज़र में';

  @override
  String get splash_continueGuest => 'लॉगिन किए बिना जारी रखें';

  @override
  String get splash_guestInfo =>
      'लॉगिन किए बिना, प्रोजेक्ट और लेबल केवल इसी ब्राउज़र में सहेजे जाते हैं।';

  @override
  String splash_conflict(String email) {
    return '$email किसी दूसरे लॉगिन तरीके से पंजीकृत है। पहले उसी तरीके से लॉगिन करें।';
  }

  @override
  String get common_gotIt => 'समझ गया';

  @override
  String get export_title => 'लेबल निर्यात करें';

  @override
  String get export_formats => 'फ़ॉर्मैट';

  @override
  String get export_formatsHint =>
      'एक या अधिक चुनें। कई फ़ॉर्मैट एक ZIP में बंडल होते हैं।';

  @override
  String get export_options => 'विकल्प';

  @override
  String get export_includeData => 'मूल डेटा फ़ाइलें शामिल करें';

  @override
  String get export_includeDataHint =>
      'इन्हें ZIP के data/ फ़ोल्डर में जोड़ता है।';

  @override
  String get export_labeledOnly => 'केवल लेबल किए गए आइटम';

  @override
  String get export_resultZip => 'आपको एक ZIP फ़ाइल मिलेगी।';

  @override
  String get export_resultSingle => 'आपको एक फ़ाइल मिलेगी।';

  @override
  String get export_browserNote =>
      'फ़ाइलें आपके ब्राउज़र में बनती हैं और कहीं अपलोड नहीं होतीं।';

  @override
  String get export_run => 'निर्यात करें';

  @override
  String get export_running => 'तैयार हो रहा है…';

  @override
  String export_done(String name) {
    return '$name निर्यात हो गया।';
  }

  @override
  String get export_noFormat => 'कम से कम एक फ़ॉर्मैट चुनें।';

  @override
  String get fmt_appJson => 'ZAE Labeler JSON';

  @override
  String get fmt_appJson_desc =>
      'सब कुछ वाला ऐप फ़ॉर्मैट; फिर से आयात किया जा सकता है।';

  @override
  String get fmt_csv => 'CSV';

  @override
  String get fmt_csv_desc =>
      'हर आइटम की एक पंक्ति (आकार मोड में हर बॉक्स, पॉलीगॉन या वस्तु की)। Excel में खुलती है।';

  @override
  String get fmt_jsonl => 'JSON Lines';

  @override
  String get fmt_jsonl_desc =>
      'हर पंक्ति में एक आइटम, स्क्रिप्ट के लिए सुविधाजनक।';

  @override
  String get fmt_oneHotCsv => 'वन-हॉट CSV';

  @override
  String get fmt_oneHotCsv_desc =>
      'हर क्लास का 0/1 कॉलम, ट्रेनिंग के लिए तैयार।';

  @override
  String get fmt_classFolders => 'क्लास के अनुसार फ़ोल्डर';

  @override
  String get fmt_classFolders_desc =>
      'मूल फ़ाइलें क्लास फ़ोल्डरों में बँटी हुई, छवि वर्गीकरण ट्रेनिंग के लिए।';

  @override
  String get fmt_pairCsv => 'जोड़ी CSV';

  @override
  String get fmt_pairCsv_desc => 'हर पंक्ति में संदर्भ, तुलना फ़ाइल और संबंध।';

  @override
  String get fmt_maskPng => 'मास्क PNG';

  @override
  String get fmt_maskPng_desc =>
      'मूल छवि आकार के मास्क; पिक्सेल मान = क्लास संख्या (classes.csv देखें)।';

  @override
  String get fmt_coco => 'COCO JSON';

  @override
  String get fmt_coco_desc =>
      'COCO एनोटेशन: सेगमेंटेशन के लिए RLE मास्क, बॉक्स, पॉलीगॉन या कीपॉइंट।';

  @override
  String get sync_title => 'क्लाउड सिंक';

  @override
  String get sync_desc =>
      'आपका काम हमेशा पहले इसी ब्राउज़र में सहेजा जाता है। सिंक चालू होने पर, बदलाव तब अपलोड होते हैं जब आप \"अभी सिंक करें\" दबाते हैं, लेबलिंग स्क्रीन छोड़ते हैं या टैब बदलते हैं।';

  @override
  String get sync_needSignIn => 'क्लाउड सिंक के लिए लॉगिन करें।';

  @override
  String get sync_now => 'अभी सिंक करें';

  @override
  String get sync_syncing => 'सिंक हो रहा है…';

  @override
  String sync_lastSynced(String time) {
    return 'पिछला सिंक $time';
  }

  @override
  String get sync_never => 'अभी सिंक नहीं हुआ';

  @override
  String sync_pending(int count) {
    return '$count प्रोजेक्ट में अपलोड होने वाले बदलाव हैं';
  }

  @override
  String get sync_upToDate => 'अद्यतन है';

  @override
  String sync_failed(String error) {
    return 'सिंक विफल: $error';
  }

  @override
  String get sync_done => 'सिंक हो गया';

  @override
  String get sync_off => 'क्लाउड सिंक बंद है';

  @override
  String get session_title => 'लॉगिन बनाए रखें';

  @override
  String get session_hint =>
      'इतने समय तक ऐप इस्तेमाल न करने पर लॉगआउट कर देता है।';

  @override
  String get session_browser => 'ब्राउज़र बंद होने तक';

  @override
  String get session_days1 => '1 दिन';

  @override
  String get session_days7 => '7 दिन';

  @override
  String get session_days30 => '30 दिन';

  @override
  String get session_forever => 'जब तक मैं लॉगआउट न करूँ';

  @override
  String get session_clearOnSignOut =>
      'लॉगआउट पर इस डिवाइस के प्रोजेक्ट मिटाएँ';

  @override
  String get session_clearHint =>
      'बदलाव पहले अपलोड होते हैं। डेटा फ़ाइलें (छवियाँ आदि) क्लाउड में नहीं हैं, उन्हें फिर से चुनना होगा।';

  @override
  String get session_clearNeedsSync =>
      'कुछ भी न खोए, इसलिए इसके लिए क्लाउड सिंक चालू करें।';

  @override
  String get session_signOutSyncFailed =>
      'बदलाव अपलोड नहीं हो सके, इसलिए आप अभी भी लॉगिन हैं और कुछ नहीं मिटाया गया।';

  @override
  String get session_cleared =>
      'लॉगआउट किया और इस डिवाइस के प्रोजेक्ट मिटा दिए।';

  @override
  String get data_linkFolder => 'फ़ोल्डर लिंक करें';

  @override
  String get data_linkFolderHint =>
      'कॉपी किए बिना सीधे फ़ोल्डर से फ़ाइलें पढ़ता है (Chrome, Edge)।';

  @override
  String get data_filesHint => 'फ़ाइलों को इस ब्राउज़र में कॉपी करता है।';

  @override
  String get data_addUrls => 'URL जोड़ें';

  @override
  String get data_urlsTitle => 'URL से डेटा जोड़ें';

  @override
  String get data_urlsHint =>
      'हर पंक्ति में एक http(s) पता। सर्वर को इस साइट से पहुँच की अनुमति देनी होगी (CORS)।';

  @override
  String data_added(int count) {
    return '$count आइटम जोड़े गए।';
  }

  @override
  String get folder_gateTitle => 'लिंक किए गए फ़ोल्डर तक पहुँच दें';

  @override
  String get folder_gateBody =>
      'यह प्रोजेक्ट आपके कंप्यूटर के फ़ोल्डर से सीधे फ़ाइलें पढ़ता है। ब्राउज़र फिर से शुरू होने पर यह एक बार फिर अनुमति माँगता है।';

  @override
  String get folder_allow => 'पहुँच दें';

  @override
  String get folder_relink => 'फ़ोल्डर फिर से लिंक करें';

  @override
  String get folder_missing =>
      'इस ब्राउज़र में इस फ़ोल्डर का लिंक नहीं है (जैसे प्रोजेक्ट दूसरे डिवाइस पर बना था)। वही फ़ोल्डर फिर से चुनें।';

  @override
  String get folder_unsupported =>
      'यह ब्राउज़र लिंक किए गए फ़ोल्डर नहीं खोल सकता। कंप्यूटर पर Chrome या Edge इस्तेमाल करें।';

  @override
  String get folder_continue => 'इनके बिना जारी रखें';

  @override
  String get folder_ready => 'तैयार';

  @override
  String get folder_unknown => 'लिंक किया गया फ़ोल्डर';

  @override
  String get mode_boundingBox => 'बॉक्स';

  @override
  String get mode_desc_boundingBox =>
      'वस्तुओं के चारों ओर बॉक्स बनाएँ और हर एक को क्लास दें।';

  @override
  String get fmt_yolo => 'YOLO';

  @override
  String get fmt_yolo_desc =>
      'हर छवि की एक .txt (बॉक्स; पॉलीगॉन YOLO-seg के रूप में; कीपॉइंट YOLO-pose के रूप में), साथ में classes.txt।';

  @override
  String get bbox_boxes => 'बॉक्स';

  @override
  String get bbox_hint =>
      'खींचकर बनाएँ, टैप करके चुनें (ओवरलैप हो तो फिर टैप करें), आकार बदलने के लिए हैंडल या किनारे खींचें, खिसकाने के लिए अंदर से';

  @override
  String get bbox_noBoxes => 'अभी कोई बॉक्स नहीं। बनाने के लिए छवि पर खींचें।';

  @override
  String get bbox_clear => 'बॉक्स मिटाएँ';

  @override
  String get bbox_clearConfirm => 'इस आइटम के सभी बॉक्स हटाएँ?';

  @override
  String get shortcut_deleteBox => 'चुना गया बॉक्स हटाएँ';

  @override
  String get shortcut_deselect => 'चयन हटाएँ';

  @override
  String get shortcut_boxClass =>
      'क्लास तय करें (चुने गए बॉक्स की भी बदलती है)';

  @override
  String get review_title => 'समीक्षा और आँकड़े';

  @override
  String get review_needsFix => 'सुधार चाहिए';

  @override
  String get review_note => 'नोट';

  @override
  String get review_noteHint => 'क्या सुधारना है? (वैकल्पिक)';

  @override
  String get review_approved => 'स्वीकृत';

  @override
  String get review_approve => 'स्वीकृत करें';

  @override
  String get review_markNeedsFix => 'सुधार चाहिए';

  @override
  String get review_clear => 'निशान हटाएँ';

  @override
  String get review_markTooltip => 'समीक्षा निशान';

  @override
  String get review_unreviewed => 'बिना समीक्षा';

  @override
  String get review_all => 'सभी';

  @override
  String get review_overview => 'सारांश';

  @override
  String get review_classes => 'क्लास वितरण';

  @override
  String get review_items => 'आइटम';

  @override
  String review_itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
    );
    return '$_temp0';
  }

  @override
  String review_boxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बॉक्स',
      one: '1 बॉक्स',
    );
    return '$_temp0';
  }

  @override
  String review_cellsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सेल',
      one: '1 सेल',
    );
    return '$_temp0';
  }

  @override
  String get review_unknownClass => 'प्रोजेक्ट की क्लास में नहीं';

  @override
  String get review_allClasses => 'सभी क्लास';

  @override
  String get review_search => 'नाम से खोजें';

  @override
  String get review_noMatch => 'फ़िल्टर से मेल खाता कोई आइटम नहीं।';

  @override
  String get review_approveShown => 'दिखाए गए स्वीकृत करें';

  @override
  String review_approveShownConfirm(Object count) {
    return 'इस सूची के $count लेबल किए गए आइटम स्वीकृत करें?';
  }

  @override
  String get review_nothingToApprove =>
      'इस सूची में कोई लेबल किया हुआ, बिना समीक्षा वाला आइटम नहीं।';

  @override
  String get review_noLabel => 'कोई लेबल नहीं';

  @override
  String review_reviewedOf(Object done, Object total) {
    return '$done / $total की समीक्षा हुई';
  }

  @override
  String get review_status => 'स्थिति';

  @override
  String get review_reviewFilter => 'समीक्षा';

  @override
  String get review_clearFilters => 'फ़िल्टर हटाएँ';

  @override
  String get status_complete => 'लेबल किया';

  @override
  String get status_warning => 'चेतावनी';

  @override
  String get status_incomplete => 'खाली';

  @override
  String get shortcut_reviewApprove =>
      'स्वीकृत चिह्नित करें (हटाने के लिए फिर दबाएँ)';

  @override
  String get shortcut_reviewNeedsFix =>
      'सुधार चाहिए चिह्नित करें (हटाने के लिए फिर दबाएँ)';

  @override
  String get review_class => 'क्लास';

  @override
  String get export_approvedOnly => 'केवल स्वीकृत आइटम';

  @override
  String export_approvedOnlyHint(int count) {
    return 'समीक्षा में स्वीकृत $count आइटम';
  }

  @override
  String get review_aiSuggested => 'AI ड्राफ़्ट';

  @override
  String get agent_title => 'AI एजेंट जोड़ें';

  @override
  String get agent_intro =>
      'जिस AI एजेंट को आप पहले से इस्तेमाल करते हैं (Claude, Cursor, VS Code आदि) उसे अपना डेटा देखने और लेबल सुझाने दें। एजेंट इस कंप्यूटर पर एक छोटे हेल्पर के ज़रिए सीधे इस टैब से जुड़ता है — बीच में कोई सर्वर नहीं। एजेंट जो छवियाँ देखता है वे उसकी AI सेवा को भेजी जाती हैं।';

  @override
  String get agent_toggle => 'यह टैब जोड़ें';

  @override
  String get agent_statusOff => 'बंद';

  @override
  String get agent_statusSearching =>
      'एजेंट ऐप का इंतज़ार है। नीचे से अपने एजेंट में zae-labeler जोड़ें और ऐप खुला रखें।';

  @override
  String agent_statusConnected(String client) {
    return '$client से जुड़ा है';
  }

  @override
  String get agent_statusConnectedUnknown => 'जुड़ा है';

  @override
  String get agent_statusReplaced =>
      'किसी दूसरे zae-labeler टैब ने कनेक्शन ले लिया।';

  @override
  String get agent_statusUnsupported =>
      'इसे कंप्यूटर पर इस्तेमाल करें: डेस्कटॉप ब्राउज़र (Chrome, Edge) या डेस्कटॉप ऐप।';

  @override
  String get agent_takeBack => 'यह टैब इस्तेमाल करें';

  @override
  String get agent_permissionHint =>
      'पहली बार ब्राउज़र स्थानीय नेटवर्क के डिवाइस तक पहुँच की अनुमति माँग सकता है। अनुमति दें चुनें — यह केवल इस कंप्यूटर के एजेंट हेल्पर से बात करता है।';

  @override
  String get agent_installTitle => '1. अपने एजेंट में zae-labeler जोड़ें';

  @override
  String get agent_installOnce =>
      'हर ऐप के लिए एक बार। जिसे आप इस्तेमाल करते हैं उसे चुनें।';

  @override
  String get agent_claudeDesktopDesc =>
      'एक्सटेंशन डाउनलोड करके फ़ाइल खोलें — Claude Desktop उसे इंस्टॉल कर देगा।';

  @override
  String get agent_download => 'एक्सटेंशन डाउनलोड करें';

  @override
  String get agent_deepLinkDesc =>
      'ऐप खुलता है और zae-labeler जोड़ने के लिए पूछता है। कुछ न हो तो पहले ऐप इंस्टॉल करें।';

  @override
  String agent_addTo(String app) {
    return '$app में जोड़ें';
  }

  @override
  String get agent_getApp => 'ऐप पाएँ';

  @override
  String get agent_runInTerminal => 'टर्मिनल में चलाएँ:';

  @override
  String get agent_otherApps => 'अन्य ऐप';

  @override
  String get agent_otherAppsDesc => 'इसे ऐप की MCP सर्वर सेटिंग में जोड़ें:';

  @override
  String get agent_nodeHint =>
      'Cursor, VS Code और टर्मिनल सेटअप के लिए Node.js 18 या नया चाहिए (Claude के लिए नहीं)।';

  @override
  String get agent_useTitle => '2. अपने एजेंट से कहें';

  @override
  String get agent_reviewHint =>
      'एजेंट जो लेबल सहेजता है, वे समीक्षा स्क्रीन पर \"AI ड्राफ़्ट\" के रूप में दिखते हैं ताकि आप जाँच सकें।';

  @override
  String agent_examplePrompt(String project) {
    return 'zae-labeler से मेरे प्रोजेक्ट \"$project\" के बिना लेबल वाले आइटम लेबल करो।';
  }

  @override
  String get agent_examplePromptAny =>
      'zae-labeler से मेरे प्रोजेक्ट के बिना लेबल वाले आइटम लेबल करो।';

  @override
  String get agent_askHint => 'आप प्रोजेक्ट के बारे में पूछ भी सकते हैं:';

  @override
  String agent_exampleQuestion(String project) {
    return 'zae-labeler से पूछो कि मेरा प्रोजेक्ट “$project” कहाँ तक पहुँचा है और आगे क्या करना चाहिए।';
  }

  @override
  String get agent_exampleQuestionAny =>
      'zae-labeler से पूछो कि मेरा प्रोजेक्ट कहाँ तक पहुँचा है और आगे क्या करना चाहिए।';

  @override
  String get agent_copy => 'कॉपी करें';

  @override
  String get agent_copied => 'कॉपी हो गया';

  @override
  String get agent_activity => 'गतिविधि';

  @override
  String get agent_activityEmpty => 'अभी कुछ नहीं।';

  @override
  String get agent_clear => 'साफ़ करें';

  @override
  String get data_dropHere => 'डेटा जोड़ने के लिए छोड़ें';

  @override
  String get data_dropHint =>
      'आप फ़ाइलें, फ़ोल्डर या ZIP यहाँ खींचकर भी ला सकते हैं।';

  @override
  String get predict_import => 'लेबल आयात करें';

  @override
  String get predict_formats =>
      'JSON, JSONL, CSV, COCO, YOLO, Pascal VOC, Label Studio या इनका ZIP';

  @override
  String predict_found(int count) {
    return 'आपके डेटा से मेल खाते लेबल: $count';
  }

  @override
  String predict_existing(int count) {
    return 'जिन आइटम पर पहले से लेबल है: $count';
  }

  @override
  String get predict_overwrite => 'मौजूदा लेबल बदलें';

  @override
  String get predict_approvedKept =>
      'आयात किए गए लेबल समीक्षा के लिए \"AI ड्राफ़्ट\" चिह्नित होते हैं। आपके स्वीकृत लेबल कभी नहीं बदले जाते।';

  @override
  String predict_unmatched(int count) {
    return 'इस प्रोजेक्ट में न मिले नाम: $count';
  }

  @override
  String predict_invalid(int count) {
    return 'पढ़ी न जा सकीं भविष्यवाणियाँ: $count';
  }

  @override
  String get predict_notFound => 'नहीं मिला';

  @override
  String get predict_nothing =>
      'इस प्रोजेक्ट के डेटा से मेल खाती कोई भविष्यवाणी नहीं।';

  @override
  String predict_importCount(int count) {
    return '$count आयात करें';
  }

  @override
  String predict_done(int count) {
    return '$count लेबल AI ड्राफ़्ट के रूप में आयात हुए';
  }

  @override
  String predict_failed(String error) {
    return 'फ़ाइल पढ़ी नहीं जा सकी: $error';
  }

  @override
  String get ai_autoLabel => 'AI ऑटो-लेबल';

  @override
  String get ai_keyLabel => 'Anthropic API कुंजी';

  @override
  String get ai_keyHelp =>
      'platform.claude.com पर कुंजी बनाएँ। यह केवल इसी ब्राउज़र में रहती है और लॉगआउट पर हटा दी जाती है। उपयोग का बिल कुंजी वाले खाते पर आता है।';

  @override
  String get ai_privacy =>
      'फ़ाइलें इस डिवाइस से सीधे Anthropic को भेजी जाती हैं, हमारे सर्वर से होकर नहीं।';

  @override
  String get ai_model => 'मॉडल';

  @override
  String get ai_modelHint => 'Opus सबसे सटीक है; Haiku सबसे सस्ता।';

  @override
  String get ai_forgetKey => 'कुंजी भूलें';

  @override
  String ai_scopeUnlabeled(int count) {
    return 'खाली आइटम ($count)';
  }

  @override
  String ai_scopeAll(int count) {
    return 'इंसानी लेबल समेत सभी बिना मंज़ूर आइटम ($count)';
  }

  @override
  String get ai_limit => 'कितने';

  @override
  String get ai_limitAll => 'सभी';

  @override
  String get ai_start => 'शुरू करें';

  @override
  String get ai_stop => 'रोकें';

  @override
  String ai_progress(int done, int total, int saved) {
    return '$total में से $done, $saved सहेजे';
  }

  @override
  String ai_failedCount(int count) {
    return '$count विफल';
  }

  @override
  String ai_stopped(String error) {
    return 'रुक गया: $error';
  }

  @override
  String ai_finished(int count) {
    return '$count लेबल AI ड्राफ़्ट के रूप में सहेजे गए। इस पेज पर उनकी समीक्षा करें।';
  }

  @override
  String get ai_nothing => 'लेबल करने को कुछ नहीं है।';

  @override
  String get mode_polygon => 'पॉलीगॉन';

  @override
  String get mode_desc_polygon =>
      'वस्तुओं को पॉलीगॉन से घेरें और हर एक को क्लास दें।';

  @override
  String get mode_keypoint => 'कीपॉइंट';

  @override
  String get mode_desc_keypoint =>
      'हर वस्तु पर नाम वाले बिंदु (जैसे जोड़, पहचान चिह्न) लगाएँ। क्लास ही बिंदुओं के नाम हैं।';

  @override
  String get keypoint_nameLabel => 'कीपॉइंट का नाम';

  @override
  String get keypoint_nameHint =>
      'बिंदुओं के नाम क्रम से जोड़ें, जैसे nose, left_eye, right_eye। हर वस्तु को हर एक मिलता है।';

  @override
  String review_polygonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पॉलीगॉन',
      one: '1 पॉलीगॉन',
    );
    return '$_temp0';
  }

  @override
  String get polygon_polygons => 'पॉलीगॉन';

  @override
  String get polygon_hint =>
      'बिंदु जोड़ने के लिए क्लिक करें, बंद करने के लिए पहले बिंदु पर क्लिक करें या Enter, चुनने के लिए आकार पर क्लिक करें, खिसकाने के लिए बिंदु खींचें';

  @override
  String get polygon_noPolygons =>
      'अभी कोई पॉलीगॉन नहीं। शुरू करने के लिए छवि पर क्लिक करें।';

  @override
  String get polygon_clear => 'पॉलीगॉन मिटाएँ';

  @override
  String get polygon_clearConfirm => 'इस आइटम के सभी पॉलीगॉन हटाएँ?';

  @override
  String get polygon_finish => 'आकार बंद करें';

  @override
  String get polygon_cancel => 'आकार रद्द करें';

  @override
  String polygon_points(int count) {
    return '$count बिंदु';
  }

  @override
  String get shortcut_finishPolygon => 'बन रहा आकार बंद करें';

  @override
  String get shortcut_polygonEsc => 'बन रहा आकार रद्द करें, या चयन हटाएँ';

  @override
  String get keypoint_hint =>
      'बिंदु का नाम चुनें, फिर छवि पर क्लिक करें, अगला बाकी बिंदु अपने आप चुना जाता है, खिसकाने के लिए बिंदु खींचें';

  @override
  String keypoint_object(int n) {
    return 'वस्तु $n';
  }

  @override
  String get keypoint_addObject => 'नई वस्तु';

  @override
  String get keypoint_deleteObject => 'वस्तु हटाएँ';

  @override
  String get keypoint_hidden => 'छिपा हुआ';

  @override
  String keypoint_placed(int placed, int total) {
    return '$placed/$total बिंदु';
  }

  @override
  String get keypoint_clear => 'वस्तुएँ मिटाएँ';

  @override
  String get keypoint_clearConfirm => 'इस आइटम की सभी वस्तुएँ हटाएँ?';

  @override
  String get keypoint_noNames =>
      'पहले प्रोजेक्ट सेटिंग में कीपॉइंट के नाम जोड़ें।';

  @override
  String get shortcut_deletePoint => 'चुना गया बिंदु हटाएँ';

  @override
  String get shortcut_toggleHidden =>
      'चुने गए बिंदु को छिपा / दिखता चिह्नित करें';

  @override
  String get shortcut_newObject => 'नई वस्तु शुरू करें';

  @override
  String get shortcut_deletePolygon => 'चुना गया पॉलीगॉन हटाएँ';

  @override
  String get ai_defaultModel => 'AI ऑटो-लेबल का डिफ़ॉल्ट मॉडल';

  @override
  String get ai_keySaved => 'API कुंजी इस ब्राउज़र में सहेजी गई है';

  @override
  String get ai_keyNone =>
      'कोई API कुंजी सहेजी नहीं है। समीक्षा पेज पर AI ऑटो-लेबल शुरू करते समय डालें।';

  @override
  String get agent_skillTitle => 'Claude Code स्किल (वैकल्पिक)';

  @override
  String get agent_skillDesc =>
      'लेबलिंग गाइड को Claude Code स्किल (~/.claude/skills/zae-labeler) के रूप में इंस्टॉल करता है, ताकि Claude हर बार वही कदम और नियम माने। टर्मिनल में चलाएँ:';

  @override
  String get agent_promptsHint =>
      'MCP प्रॉम्प्ट वाले एजेंट \"label_project\", \"fix_flagged\", \"project_status\" और \"review_disputes\" भी देते हैं (जैसे Claude Code में /mcp__zae-labeler__label_project)। इनमें पूरी गाइड होती है।';

  @override
  String get fileType_text => 'टेक्स्ट';

  @override
  String get mode_textSpan => 'टेक्स्ट दायरे';

  @override
  String get mode_desc_textSpan =>
      '.txt / .md दस्तावेज़ों में शब्द चुनें और उन्हें क्लास दें (नामित इकाइयाँ, कीवर्ड, निजी जानकारी…)।';

  @override
  String get textSpan_notText =>
      'यह आइटम टेक्स्ट फ़ाइल नहीं है। टेक्स्ट अंश लेबलिंग .txt और .md फ़ाइलों के साथ काम करती है।';

  @override
  String get textSpan_hint =>
      'टेक्स्ट में शब्दों पर खींचें, फिर क्लास पर क्लिक करें (या 1–9 / Enter दबाएँ)। टैग किए अंश को चुनने के लिए क्लिक करें; बदलने के लिए दूसरी क्लास चुनें या हटाने के लिए Delete दबाएँ।';

  @override
  String get textSpan_delete => 'अंश हटाएँ';

  @override
  String get textSpan_clear => 'अंश मिटाएँ';

  @override
  String get textSpan_clearConfirm => 'इस आइटम के सभी अंश हटाएँ?';

  @override
  String textSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count अंश',
      one: '1 अंश',
      zero: 'अभी कोई अंश नहीं',
    );
    return '$_temp0';
  }

  @override
  String get shortcut_tagSpan => 'चुने गए शब्द टैग करें';

  @override
  String get common_more => 'और';

  @override
  String get segmentation_advanced => 'उन्नत सेटिंग';

  @override
  String get segmentation_settings => 'टूल सेटिंग';

  @override
  String get segmentation_inputHintDesktop =>
      'व्हील: ज़ूम, Shift+व्हील: ब्रश आकार, व्हील से खींचें: खिसकाएँ, राइट-क्लिक या व्हील-क्लिक: त्वरित मेन्यू';

  @override
  String get segmentation_inputHintTouch =>
      'देर तक दबाएँ: त्वरित मेन्यू, दो उँगलियाँ: ज़ूम और खिसकाना';

  @override
  String get key_wheel => 'व्हील';

  @override
  String get key_rightClick => 'राइट-क्लिक';

  @override
  String get key_middleClick => 'व्हील-क्लिक';

  @override
  String get shortcut_brushWheel => 'ब्रश आकार (भरण: सहनशीलता)';

  @override
  String get shortcut_quickMenu => 'त्वरित टूल मेन्यू (टच: देर तक दबाएँ)';

  @override
  String get itemBrowser_title => 'आइटम';

  @override
  String get itemBrowser_open => 'आइटम देखें';

  @override
  String get itemBrowser_search => 'फ़ाइल नाम, संख्या या नोट';

  @override
  String get itemBrowser_all => 'सभी';

  @override
  String get itemBrowser_empty => 'कोई मेल खाता आइटम नहीं।';

  @override
  String get itemBrowser_list => 'सूची';

  @override
  String get itemBrowser_grid => 'थंबनेल';

  @override
  String itemBrowser_count(int shown, int total) {
    return '$total में से $shown';
  }

  @override
  String get shortcut_itemBrowser => 'आइटम देखें (खोज, फ़िल्टर)';

  @override
  String get activity_title => 'गतिविधि';

  @override
  String get activity_open => 'गतिविधि देखें';

  @override
  String get activity_progress => 'समय के साथ प्रगति';

  @override
  String get activity_noProgress =>
      'अभी कोई प्रगति दर्ज नहीं। लेबल करते समय यह रोज़ दर्ज होती है।';

  @override
  String get activity_today => 'आज';

  @override
  String get activity_yesterday => 'कल';

  @override
  String activity_todayDelta(int n) {
    return 'आज +$n';
  }

  @override
  String get activity_people => 'योगदानकर्ता';

  @override
  String get activity_everyone => 'सभी';

  @override
  String get activity_me => 'मैं (यह डिवाइस)';

  @override
  String get activity_agent => 'PC एजेंट';

  @override
  String get activity_unknownUser => 'अज्ञात उपयोगकर्ता';

  @override
  String get activity_empty => 'अभी कोई गतिविधि नहीं।';

  @override
  String get activity_loadMore => 'पुरानी गतिविधि लोड करें';

  @override
  String activity_labeled(String name) {
    return '$name लेबल किया';
  }

  @override
  String activity_cleared(String name) {
    return '$name का लेबल मिटाया';
  }

  @override
  String activity_reviewApproved(String name) {
    return '$name स्वीकृत किया';
  }

  @override
  String activity_reviewNeedsFix(String name) {
    return '$name को सुधार चाहिए चिह्नित किया';
  }

  @override
  String activity_reviewAiSuggested(String name) {
    return '$name को AI ड्राफ़्ट चिह्नित किया';
  }

  @override
  String activity_reviewCleared(String name) {
    return '$name का समीक्षा निशान हटाया';
  }

  @override
  String activity_items(int count) {
    return '$count आइटम';
  }

  @override
  String activity_predictionsImported(int count) {
    return '$count भविष्यवाणियाँ आयात कीं';
  }

  @override
  String activity_agentLabeled(int count) {
    return 'एजेंट ने $count लेबल सहेजे';
  }

  @override
  String get activity_justNow => 'अभी-अभी';

  @override
  String activity_minutesAgo(int n) {
    return '$n मिनट पहले';
  }

  @override
  String activity_hoursAgo(int n) {
    return '$n घंटे पहले';
  }

  @override
  String activity_daysAgo(int n) {
    return '$n दिन पहले';
  }

  @override
  String activity_last(String when) {
    return 'पिछली गतिविधि $when';
  }

  @override
  String activity_lastBy(String when, String who) {
    return 'पिछली गतिविधि $when, $who';
  }

  @override
  String get activity_recent => 'हाल की गतिविधि';

  @override
  String get canvas_inputHintDesktop =>
      'राइट-क्लिक / व्हील-क्लिक: त्वरित मेन्यू, व्हील: ज़ूम, व्हील से खींचें: खिसकाएँ';

  @override
  String get canvas_inputHintTouch =>
      'देर तक दबाएँ: त्वरित मेन्यू, दो उँगलियाँ: ज़ूम / खिसकाएँ';

  @override
  String get canvas_removeLastPoint => 'आखिरी बिंदु हटाएँ';

  @override
  String get canvas_objects => 'सूची';

  @override
  String get classify_swipeHint =>
      'आइटम बदलने के लिए बाएँ/दाएँ स्वाइप करें, ज़ूम के लिए पिंच करें';

  @override
  String get classify_wheelHint => 'व्हील: ज़ूम, ←/→: पिछला / अगला';

  @override
  String textSpan_tagAs(String name) {
    return '$name के रूप में टैग करें';
  }

  @override
  String get textSpan_inputHintTouch =>
      'शब्द चुनें, फिर क्लास पर टैप करें (चयन मेन्यू में भी)। चुनने के लिए हाइलाइट किए अंश पर टैप करें।';

  @override
  String get review_keyboardHint =>
      '↑↓ / J K: चलें, Enter: खोलें, A: स्वीकृत, F: सुधार चाहिए';

  @override
  String get review_swipeHint =>
      'स्वीकृत करने के लिए दाएँ, सुधार चाहिए के लिए बाएँ स्वाइप करें';

  @override
  String get configPage_changeMode => 'दूसरा प्रकार चुनें';

  @override
  String get configPage_hideModes => 'अन्य प्रकार छिपाएँ';

  @override
  String get configPage_submitShortcut => 'Ctrl/⌘+Enter';

  @override
  String get agent_heroOff => 'कनेक्शन बंद है';

  @override
  String get agent_heroOffDesc =>
      'इस टैब को इस कंप्यूटर के एजेंट ऐप से जोड़ने के लिए चालू करें।';

  @override
  String get agent_heroWaiting => 'आपके एजेंट ऐप का इंतज़ार है';

  @override
  String get agent_heroWaitingDesc =>
      'एजेंट ऐप चलने पर यह अपने आप जुड़ जाता है। अगर पहले से खुला था, तो बंद करके फिर खोलें।';

  @override
  String get agent_heroConnectedDesc =>
      'अपने एजेंट से लेबल करने को कहें — परिणाम समीक्षा में AI ड्राफ़्ट के रूप में दिखते हैं।';

  @override
  String get agent_turnOn => 'चालू करें';

  @override
  String get agent_turnOff => 'बंद करें';

  @override
  String get agent_pickApp => '1. अपना एजेंट ऐप चुनें';

  @override
  String get agent_pickAppHint =>
      'अगर Node.js नहीं है या सिर्फ़ एक ऐप जोड़ना है तो इसका इस्तेमाल करें।';

  @override
  String get agent_stepsDesktop =>
      'एक्सटेंशन डाउनलोड करें, फ़ाइल खोलें और Claude ऐप में इंस्टॉल चुनें।';

  @override
  String get agent_stepsTerminal => 'इसे टर्मिनल में पेस्ट करके चलाएँ।';

  @override
  String get agent_withSkill => 'लेबलिंग गाइड (स्किल) भी इंस्टॉल करें';

  @override
  String get agent_afterAdd =>
      'जोड़ने के बाद ज़रूरत हो तो ऐप फिर से शुरू करें — ऊपर की स्थिति \"जुड़ा है\" हो जाएगी।';

  @override
  String get agent_noNodeNeeded => 'और कुछ इंस्टॉल करने की ज़रूरत नहीं।';

  @override
  String get projectList_searchHint => 'नाम, फ़ाइल, क्लास, कार्यकर्ता, नोट';

  @override
  String projectList_matchClass(String names) {
    return 'क्लास: $names';
  }

  @override
  String projectList_matchFile(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलें: $name …',
      one: 'फ़ाइल: $name',
    );
    return '$_temp0';
  }

  @override
  String projectList_matchActor(String names) {
    return '$names ने काम किया';
  }

  @override
  String get classSuggest_addDataFirst =>
      'पहले डेटा जोड़ें, फिर हम फ़ोल्डर और फ़ाइल नामों से क्लास सुझाएँगे।';

  @override
  String get classSuggest_fromFolders => 'फ़ोल्डर नामों में मिली क्लास';

  @override
  String get classSuggest_fromFileNames => 'फ़ाइल नामों में मिली क्लास';

  @override
  String get classSuggest_useAll => 'सभी इस्तेमाल करें';

  @override
  String get collab_title => 'सहयोग';

  @override
  String get collab_roleOwner => 'मालिक';

  @override
  String get collab_roleEditor => 'संपादन';

  @override
  String get collab_roleViewer => 'देखना';

  @override
  String collab_failed(String error) {
    return 'सहयोग विफल: $error';
  }

  @override
  String get collab_started => 'सहयोग चालू है। आमंत्रण लिंक बनाकर भेजें।';

  @override
  String get collab_linkCopied => 'आमंत्रण लिंक कॉपी हो गया';

  @override
  String get collab_linksRevoked => 'सभी आमंत्रण लिंक रद्द किए गए';

  @override
  String get collab_end => 'सहयोग समाप्त करें';

  @override
  String get collab_endConfirm =>
      'कोई भी सदस्य अब यह प्रोजेक्ट नहीं खोल पाएगा। इस डिवाइस पर प्रोजेक्ट और लेबल निजी प्रोजेक्ट के रूप में रहेंगे।';

  @override
  String get collab_leave => 'प्रोजेक्ट छोड़ें';

  @override
  String collab_leaveConfirm(String name) {
    return '\"$name\" छोड़ने पर यह इस डिवाइस से भी हट जाएगा। वापस आने के लिए नया आमंत्रण चाहिए।';
  }

  @override
  String get collab_remove => 'हटाएँ';

  @override
  String collab_removeConfirm(String name) {
    return '$name को इस प्रोजेक्ट से हटाएँ?';
  }

  @override
  String get collab_needSignIn =>
      'सहयोग के लिए लॉगिन करें। लेबल उसी क्लाउड में रहते हैं जिससे आप लॉगिन करते हैं, कोई अतिरिक्त सर्वर नहीं।';

  @override
  String get collab_signIn => 'लॉगिन';

  @override
  String get collab_introTogether =>
      'एक प्रोजेक्ट की लेबलिंग कई लोगों में बाँटें। आमंत्रण लिंक संपादन या देखने की पहुँच देते हैं।';

  @override
  String get collab_introMerge =>
      'लेबल अपने आप मिल जाते हैं। अगर दो लोग सिंक के बीच एक ही आइटम बदलते हैं, तो उसे टकराव के रूप में दिखाया जाता है ताकि आप चुन सकें कौन सा लेबल रखें।';

  @override
  String get collab_introData =>
      'मालिक डेटा फ़ाइलें अपने Google Drive में रखकर सदस्यों से साझा करता है (वेब)। URL डेटा वैसे ही दिखता है।';

  @override
  String get collab_start => 'सहयोग शुरू करें';

  @override
  String collab_members(int count) {
    return '$count सदस्य';
  }

  @override
  String collab_me(String name) {
    return '$name (आप)';
  }

  @override
  String collab_labelCount(int count) {
    return '$count लेबल';
  }

  @override
  String get collab_invite => 'आमंत्रित करें';

  @override
  String get collab_inviteHint =>
      'लॉगिन करके लिंक खोलने वाला आपकी चुनी भूमिका के साथ जुड़ता है। लिंक 7 दिन तक चलते हैं।';

  @override
  String get collab_createLink => 'आमंत्रण लिंक बनाएँ';

  @override
  String get collab_copy => 'कॉपी करें';

  @override
  String get collab_linkValid =>
      '7 दिन तक मान्य, लिंक वाला कोई भी जुड़ सकता है, इसलिए इसे सिर्फ़ ज़रूरी लोगों को भेजें।';

  @override
  String get collab_revokeLinks => 'सभी आमंत्रण लिंक रद्द करें';

  @override
  String get collab_viewerNote =>
      'आपके पास देखने की पहुँच है। आप लेबल देख सकते हैं, पर इस डिवाइस पर किए बदलाव साझा नहीं होते।';

  @override
  String get collab_joinTitle => 'प्रोजेक्ट से जुड़ें';

  @override
  String get collab_joinNeedSignIn =>
      'आमंत्रण स्वीकार करने के लिए पहले लॉगिन करें। लॉगिन के तुरंत बाद आप जारी रख सकते हैं।';

  @override
  String get collab_joinField => 'आमंत्रण लिंक या कोड';

  @override
  String get collab_inviteInvalid =>
      'यह आमंत्रण लिंक अमान्य है या रद्द कर दिया गया है।';

  @override
  String get collab_inviteExpired =>
      'यह आमंत्रण लिंक समाप्त हो चुका है। नया माँगें।';

  @override
  String get collab_alreadyMember => 'आप पहले से इस प्रोजेक्ट में हैं।';

  @override
  String collab_joinBody(String inviter, String role) {
    return '$inviter ने आपको $role पहुँच के साथ आमंत्रित किया है। जुड़ने पर प्रोजेक्ट और उसके लेबल डाउनलोड होंगे।';
  }

  @override
  String get collab_join => 'जुड़ें';

  @override
  String collab_joined(String name) {
    return '\"$name\" से जुड़ गए';
  }

  @override
  String get collab_menu => 'सहयोग';

  @override
  String get collab_joinMenu => 'आमंत्रण से जुड़ें';

  @override
  String collab_badge(int count) {
    return '$count';
  }

  @override
  String get collab_viewOnly => 'केवल देखना';

  @override
  String get collab_deleteShared =>
      'इससे प्रोजेक्ट सभी सदस्यों के लिए हट जाएगा। सिर्फ़ इस डिवाइस पर रखने के लिए \"सहयोग समाप्त करें\" इस्तेमाल करें।';

  @override
  String get data_relink => 'वही फ़ाइलें फिर से जोड़ें';

  @override
  String get data_relinkHint =>
      'दूसरे डिवाइस या सहयोगी द्वारा जोड़ी गई फ़ाइलों को इस डिवाइस की उसी नाम वाली फ़ाइलों से मिलाएँ।';

  @override
  String data_relinked(int count) {
    return '$count फ़ाइलें फिर से जोड़ी गईं';
  }

  @override
  String projectList_matchNote(int count, String note, String item) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count नोट: \"$note\" ($item) और अधिक',
      one: 'नोट: \"$note\" ($item)',
    );
    return '$_temp0';
  }

  @override
  String itemBrowser_matchNote(String note) {
    return 'नोट: $note';
  }

  @override
  String get collab_signInRequired => 'लॉगिन ज़रूरी';

  @override
  String get collabSetup_title => 'सहयोग की तैयारी';

  @override
  String get collabSetup_intro =>
      'इस साझा प्रोजेक्ट को सेट करें ताकि आप इस डिवाइस पर काम कर सकें।';

  @override
  String get collabSetup_ownerIntro =>
      'डेटा अपलोड करें ताकि सदस्य काम कर सकें, और देखें इस डिवाइस पर क्या उपलब्ध है।';

  @override
  String get collabSetup_stepProject => 'प्रोजेक्ट मिल गया';

  @override
  String collabSetup_stepLabels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count लेबल मिले',
      one: '1 लेबल मिला',
      zero: 'अभी कोई लेबल नहीं',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_stepData => 'डेटा जोड़ें';

  @override
  String collabSetup_dataReady(int ready, int total) {
    return '$total में से $ready तैयार';
  }

  @override
  String get collabSetup_scanning => 'डेटा जाँचा जा रहा है…';

  @override
  String collabSetup_srcLocal(int count) {
    return 'इस डिवाइस पर $count';
  }

  @override
  String collabSetup_srcUrl(int count) {
    return 'वेब पता $count';
  }

  @override
  String collabSetup_srcCloud(int count) {
    return 'डाउनलोड के लिए तैयार $count';
  }

  @override
  String collabSetup_srcFolder(int count) {
    return 'फ़ोल्डर लिंक नहीं $count';
  }

  @override
  String collabSetup_srcMissing(int count) {
    return 'अभी साझा नहीं $count';
  }

  @override
  String get collabSetup_downloadAll => 'सब डाउनलोड करें';

  @override
  String get collabSetup_upload => 'डेटा अपलोड करें';

  @override
  String collabSetup_uploadHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इस डिवाइस के $count आइटम अभी अपलोड नहीं हुए।',
      one: 'इस डिवाइस का 1 आइटम अभी अपलोड नहीं हुआ।',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_linkFiles => 'वही फ़ाइलें जोड़ें';

  @override
  String get collabSetup_linkFolder => 'फ़ोल्डर लिंक करें';

  @override
  String get collabSetup_missingHint =>
      'मालिक के अपलोड करने पर ये उपलब्ध होंगे। अगर आपके पास वही फ़ाइलें हैं, तो खुद जोड़ लें।';

  @override
  String collabSetup_progress(int done, int total) {
    return '$done / $total';
  }

  @override
  String collabSetup_uploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलें अपलोड हुईं',
      one: '1 फ़ाइल अपलोड हुई',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_uploadSkipped(int tooLarge, int overQuota, int failed) {
    return 'छोड़े गए: बहुत बड़ी $tooLarge, Drive भरा $overQuota, पढ़ने योग्य नहीं $failed';
  }

  @override
  String collabSetup_downloaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलें डाउनलोड हुईं',
      one: '1 फ़ाइल डाउनलोड हुई',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_linked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलें जोड़ी गईं',
      one: '1 फ़ाइल जोड़ी गई',
      zero: 'कोई मेल खाती फ़ाइल नहीं',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_storageFailed => 'Google Drive तक नहीं पहुँच सके।';

  @override
  String get collabSetup_stepImport => 'पिछला काम लाएँ (वैकल्पिक)';

  @override
  String get collabSetup_importHint =>
      'अगर आपने अपने किसी प्रोजेक्ट में यही डेटा लेबल किया था, तो उसी फ़ाइल नाम वाले आइटम के लेबल ले आएँ। केवल नए लेबल ही बदलते हैं।';

  @override
  String get collabSetup_importFrom => 'प्रोजेक्ट से';

  @override
  String get collabSetup_import => 'आयात करें';

  @override
  String collabSetup_imported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count लेबल आयात हुए',
      one: '1 लेबल आयात हुआ',
      zero: 'आयात करने को कुछ नहीं',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_noCandidates =>
      'उसी प्रकार का कोई निजी प्रोजेक्ट नहीं';

  @override
  String get collabSetup_viewerImport =>
      'केवल देखने वाले सदस्य लेबल नहीं ला सकते।';

  @override
  String get collabSetup_done => 'हो गया';

  @override
  String get collabSetup_later => 'बाद में';

  @override
  String get collabSetup_resume => 'सेटअप पूरा करें';

  @override
  String get collabSetup_open => 'डेटा और सेटअप';

  @override
  String get itemBrowser_conflict => 'विवादित';

  @override
  String projectList_conflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count विवादित',
      one: '1 विवादित',
    );
    return '$_temp0';
  }

  @override
  String get collab_introDataSoon =>
      'वेब पर, डेटा फ़ाइलें मालिक के Google Drive से साझा होती हैं। बाकी जगह URL डेटा वैसे ही दिखता है और सदस्य वही फ़ाइलें खुद जोड़ते हैं।';

  @override
  String get featureRequest_button => 'यह सुविधा माँगें';

  @override
  String get featureRequest_privacy =>
      'आपका नाम और ईमेल अनुरोध के साथ संचालक को जाता है।';

  @override
  String get featureRequest_sent => 'अनुरोध भेज दिया गया। धन्यवाद!';

  @override
  String get featureRequest_already => 'माँगा गया';

  @override
  String get featureRequest_title => 'सुविधा अनुरोध';

  @override
  String get featureRequest_none => 'अभी कोई अनुरोध नहीं।';

  @override
  String get featureRequest_howTo =>
      'फ़ाइल साझा करना चालू करने के लिए: Blaze प्लान पर जाएँ, नियम डिप्लॉय करें, फिर app_config/features में collab_data को true करें।';

  @override
  String get featureRequest_collabData => 'डेटा फ़ाइल साझा करना';

  @override
  String get featureRequest_copyEmail => 'ईमेल कॉपी करें';

  @override
  String get featureRequest_dismiss => 'निपटाया गया चिह्नित करें';

  @override
  String get data_addBucket => 'क्लाउड स्टोरेज';

  @override
  String get data_addBucketHint =>
      'Amazon S3, Google Cloud Storage या NAS (S3-संगत) फ़ोल्डर जोड़ें';

  @override
  String get data_checkUrls => 'URL डेटा जाँचें';

  @override
  String get bucket_title => 'क्लाउड स्टोरेज जोड़ें';

  @override
  String get bucket_checkTitle => 'URL डेटा जाँचें';

  @override
  String get bucket_kindS3 => 'Amazon S3';

  @override
  String get bucket_kindGcs => 'Google Cloud';

  @override
  String get bucket_kindNas => 'NAS, अन्य';

  @override
  String get bucket_inputLabel => 'बकेट पता या फ़ाइल URL';

  @override
  String get bucket_inputHint =>
      'कंसोल से पता सीधे पेस्ट करें। निजी बकेट के लिए साइन किए URL की सूची पेस्ट करें।';

  @override
  String get bucket_nasHint =>
      'ब्राउज़र SMB/NFS शेयर सीधे नहीं खोल सकते। अगर NAS फ़ोल्डर इस कंप्यूटर पर माउंट है, तो उसे फ़ोल्डर के रूप में लिंक करें। नहीं तो NAS की S3-संगत सेवा चालू करें और उसका पता डालें।';

  @override
  String get bucket_paste => 'पेस्ट करें और जाँचें';

  @override
  String get bucket_check => 'जाँचें';

  @override
  String get bucket_recheck => 'फिर से जाँचें';

  @override
  String bucket_import(int count) {
    return '$count आयात करें';
  }

  @override
  String bucket_progress(int done, int total) {
    return '$total में से $done जाँचें पास हुईं';
  }

  @override
  String get bucket_step_address => 'पता';

  @override
  String get bucket_step_list => 'फ़ाइल सूची';

  @override
  String get bucket_step_files => 'फ़ाइल प्रकार';

  @override
  String get bucket_step_download => 'ब्राउज़र में डाउनलोड';

  @override
  String get bucket_step_expiry => 'लिंक की समाप्ति';

  @override
  String get bucket_waiting => 'पिछले चरण के बाद जाँचा जाएगा';

  @override
  String get bucket_running => 'जाँच हो रही है…';

  @override
  String bucket_ok_urls(int count) {
    return '$count फ़ाइल URL';
  }

  @override
  String bucket_ok_list(int count) {
    return '$count फ़ाइलें मिलीं';
  }

  @override
  String bucket_ok_files(int count) {
    return '$count फ़ाइलें आयात की जा सकती हैं';
  }

  @override
  String get bucket_ok_download => 'यह ब्राउज़र फ़ाइलें पढ़ सकता है';

  @override
  String bucket_ok_expiry(String date) {
    return '$date तक इस्तेमाल योग्य';
  }

  @override
  String get bucket_skip_list => 'छोड़ा गया: आपने फ़ाइल URL डाले हैं';

  @override
  String get bucket_skip_expiry => 'कोई समाप्ति नहीं (सार्वजनिक URL)';

  @override
  String get bucket_p_badAddress =>
      'यह पता पढ़ा नहीं जा सकता। s3://bucket/folder, gs://bucket/folder, कंसोल पता या फ़ाइल URL डालें।';

  @override
  String get bucket_p_blocked =>
      'सर्वर ने जवाब दिया, पर ब्राउज़र को पढ़ने की अनुमति नहीं है। इस ऐप के लिए CORS नहीं है या बकेट का नाम गलत है।';

  @override
  String get bucket_p_unreachable =>
      'सर्वर तक नहीं पहुँच सके। पता और कनेक्शन जाँचें। NAS HTTPS पर पहुँच योग्य होना चाहिए।';

  @override
  String get bucket_p_denied =>
      'अनुमति नहीं (निजी बकेट)। इसे सार्वजनिक करें या साइन किए URL बनाएँ।';

  @override
  String get bucket_p_notFound => 'बकेट या फ़ाइल नहीं मिली। नाम जाँचें।';

  @override
  String get bucket_p_wrongRegion =>
      'बकेट किसी दूसरे क्षेत्र में है। उसका क्षेत्र चुनें।';

  @override
  String bucket_p_httpError(int status) {
    return 'सर्वर त्रुटि (HTTP $status)';
  }

  @override
  String get bucket_p_badResponse =>
      'सूची पढ़ी नहीं जा सकी। जाँचें कि यह S3-संगत स्टोरेज है।';

  @override
  String bucket_p_noFiles(int count) {
    return '$count में कोई समर्थित फ़ाइल (छवि, CSV, JSON, टेक्स्ट) नहीं।';
  }

  @override
  String bucket_p_unsupported(int count, int skipped) {
    return '$count फ़ाइलें आयात हो सकती हैं, $skipped असमर्थित फ़ाइलें छोड़ी गईं';
  }

  @override
  String bucket_p_truncated(int count) {
    return 'बहुत ज़्यादा फ़ाइलें: केवल पहली $count आयात होंगी। फ़ोल्डर छोटा करें।';
  }

  @override
  String get bucket_p_expired =>
      'लिंक समाप्त हो चुके हैं। नए साइन किए URL बनाएँ।';

  @override
  String bucket_p_expiresSoon(String date) {
    return '$date को समाप्त होगा। इस्तेमाल जारी रखने के लिए फ़ोल्डर सार्वजनिक करें या लंबे लिंक बनाएँ।';
  }

  @override
  String get bucket_fix_publicWarn =>
      'तब लिंक वाला कोई भी इस बकेट (फ़ोल्डर) की फ़ाइलें देख सकेगा।';

  @override
  String get bucket_fix_signedHint =>
      'पूरा आउटपुट कॉपी करें, फिर \"पेस्ट करें और जाँचें\" दबाएँ। लिंक अधिकतम 7 दिन चलते हैं।';

  @override
  String get bucket_fix_gcsSignedHint =>
      'GCS को सर्विस अकाउंट चाहिए: कमांड में SERVICE_ACCOUNT_EMAIL बदलें।';

  @override
  String get bucket_fix_corsHint => 'बकेट की मौजूदा CORS सेटिंग बदल देता है।';

  @override
  String get bucket_fix_region => 'क्षेत्र';

  @override
  String get bucket_fix_folder => 'माउंट किया फ़ोल्डर लिंक करें';

  @override
  String get bucket_fix_console => 'कंसोल में अनुमतियाँ खोलें';

  @override
  String get bucket_fix_showCommand => 'कमांड दिखाएँ';

  @override
  String get bucket_copied =>
      'कॉपी हो गया। खुले टर्मिनल (CloudShell) में पेस्ट करें, Enter दबाएँ, फिर \"फिर से जाँचें\" दबाएँ।';

  @override
  String get bucket_copiedNas =>
      'कॉपी हो गया। इसे वहाँ चलाएँ जहाँ aws CLI आपके NAS तक पहुँच सके, फिर \"फिर से जाँचें\" दबाएँ।';

  @override
  String get bucket_emptyClipboard => 'क्लिपबोर्ड खाली है।';

  @override
  String get bucket_fixName_cors => 'CORS';

  @override
  String get bucket_fixName_public => 'सार्वजनिक पढ़ना';

  @override
  String get bucket_fixName_signed => 'साइन किया URL';

  @override
  String bucket_fix_copyShell(String name) {
    return '$name कमांड कॉपी करें और टर्मिनल खोलें';
  }

  @override
  String bucket_fix_copy(String name) {
    return '$name कमांड कॉपी करें';
  }

  @override
  String get bucket_importNone => 'आयात करें';

  @override
  String get bucket_regionAuto => 'क्षेत्र: अपने आप पहचानें';

  @override
  String get bucket_guideToggle => 'यह कहाँ मिलेगा?';

  @override
  String get bucket_guideConsoleS3 => 'S3 कंसोल खोलें';

  @override
  String get bucket_guideConsoleGcs => 'Cloud Storage कंसोल खोलें';

  @override
  String get bucket_guideS3_1 =>
      'AWS कंसोल में S3 → General purpose buckets खोलें।';

  @override
  String get bucket_guideS3_2 =>
      'बकेट पर क्लिक करें, फिर जिस फ़ोल्डर को आयात करना है उसे खोलें (वैकल्पिक)।';

  @override
  String get bucket_guideS3_3 =>
      'फ़ोल्डर चुनकर \"Copy S3 URI\" दबाएँ, या ब्राउज़र का पता बार वैसे ही कॉपी करें, और यहाँ पेस्ट करें।';

  @override
  String get bucket_guideS3_4 =>
      'क्षेत्र बकेट सूची के \"AWS Region\" कॉलम में है। कंसोल पता पेस्ट करने पर यह अपने आप भर जाता है।';

  @override
  String get bucket_guideGcs_1 =>
      'Google Cloud कंसोल में Cloud Storage → Buckets खोलें। ऊपर प्रोजेक्ट जाँचें।';

  @override
  String get bucket_guideGcs_2 =>
      'बकेट के नाम पर क्लिक करें और जिस फ़ोल्डर को आयात करना है उसे खोलें।';

  @override
  String get bucket_guideGcs_3 =>
      'फ़ोल्डर पथ (gs://…) के पास वाला कॉपी बटन इस्तेमाल करें, या ब्राउज़र का पता बार वैसे ही कॉपी करें, और यहाँ पेस्ट करें।';

  @override
  String get bucket_guideNas_1 =>
      'NAS के एडमिन पेज में S3-संगत सेवा चालू करें (जैसे MinIO, QNAP QuObjects)।';

  @override
  String get bucket_guideNas_2 =>
      'उस सेवा की सेटिंग में उसका पता (https://host:port) और बकेट का नाम देखें।';

  @override
  String get bucket_guideNas_3 =>
      'https://host:port/bucket/folder डालें। यह इस ब्राउज़र से HTTPS पर खुलना चाहिए।';

  @override
  String get bucket_regionTip =>
      'S3 बकेट सूची के \"AWS Region\" कॉलम में दिखता है। पक्का न हो तो ऑटो पर छोड़ दें।';

  @override
  String get data_addDrive => 'Google Drive';

  @override
  String get data_addDriveHint => 'Google Drive से चुनी फ़ाइलें आयात करें';

  @override
  String get drive_title => 'Google Drive से आयात करें';

  @override
  String get drive_intro =>
      'यह ऐप केवल आपकी चुनी फ़ाइलें पढ़ सकता है (drive.file)। पूरा फ़ोल्डर लेने के लिए उसे खोलें और फ़ाइलें एक साथ चुनें (Shift या Ctrl+A)।';

  @override
  String get drive_pick => 'Google Drive से फ़ाइलें चुनें';

  @override
  String get drive_pickAgain => 'फिर से चुनें';

  @override
  String drive_import(int count) {
    return '$count आयात करें';
  }

  @override
  String get drive_step_config => 'सेटअप';

  @override
  String get drive_step_load => 'Google घटक लोड करें';

  @override
  String get drive_step_auth => 'Google अनुमति';

  @override
  String get drive_step_pick => 'फ़ाइलें चुनें';

  @override
  String get drive_step_download => 'डाउनलोड';

  @override
  String get drive_ok_config => 'तैयार';

  @override
  String get drive_ok_load => 'लोड हो गया';

  @override
  String get drive_ok_auth => 'आपकी चुनी फ़ाइलें पढ़ने की अनुमति मिली';

  @override
  String drive_ok_pick(int count) {
    return '$count चुने गए';
  }

  @override
  String drive_ok_download(int count) {
    return '$count डाउनलोड हुए';
  }

  @override
  String drive_downloading(int done, int total) {
    return 'डाउनलोड हो रहा है $done/$total';
  }

  @override
  String drive_skipped(int count) {
    return '$count छोड़े गए (असमर्थित प्रकार या बहुत बड़ी)';
  }

  @override
  String drive_failedSome(int count) {
    return '$count डाउनलोड नहीं हो सके';
  }

  @override
  String get drive_p_notConfigured =>
      'संचालक का सेटअप चाहिए: Google OAuth क्लाइंट ID अभी सेट नहीं है।';

  @override
  String get drive_p_unsupported =>
      'Google Drive आयात केवल वेब ब्राउज़र में काम करता है।';

  @override
  String get drive_p_scriptFailed =>
      'Google घटक लोड नहीं हो सके। अपना कनेक्शन और ऐड ब्लॉकर जाँचें।';

  @override
  String get drive_p_popupBlocked =>
      'लॉगिन पॉप-अप ब्लॉक हो गया। पता बार के दाईं ओर के आइकन से पॉप-अप की अनुमति दें, फिर से चुनें।';

  @override
  String get drive_p_popupClosed =>
      'लॉगिन विंडो बंद हो गई। \"फिर से चुनें\" दबाएँ।';

  @override
  String get drive_p_consentDenied =>
      'अनुमति नहीं मिली। अनुमति स्क्रीन पर Google Drive वाला विकल्प चुनें।';

  @override
  String get drive_p_cancelled => 'कोई फ़ाइल नहीं चुनी गई।';

  @override
  String get drive_p_apiDisabled =>
      'इस ऐप के लिए Google Drive API बंद है। कृपया संचालक को बताएँ।';

  @override
  String get drive_p_noPermission =>
      'अनुमति नहीं है या समाप्त हो गई। फिर से दें।';

  @override
  String get drive_p_notFound => 'फ़ाइल नहीं मिली।';

  @override
  String get drive_p_network => 'डाउनलोड करते समय नेटवर्क त्रुटि हुई।';

  @override
  String drive_p_noUsable(int count) {
    return 'चुनी गई $count फ़ाइलों में से कोई भी आयात नहीं हो सकती (100 MB तक की छवि, CSV, JSON, टेक्स्ट)।';
  }

  @override
  String get drive_fix_retry => 'फिर से लोड करें';

  @override
  String get drive_fix_consent => 'फिर से अनुमति दें';

  @override
  String get drive_fix_enableApi => 'Drive API चालू करें (संचालक)';

  @override
  String get drive_fix_enablePicker => 'Picker API चालू करें (संचालक)';

  @override
  String get drive_adminHint =>
      'संचालक: Google Cloud कंसोल में Google Drive API और Google Picker API चालू करें, और पक्का करें कि ब्राउज़र API कुंजी दोनों की अनुमति देती है।';

  @override
  String get admin_title => 'संचालक कंसोल';

  @override
  String get admin_menu => 'संचालक कंसोल';

  @override
  String get admin_refresh => 'रीफ़्रेश';

  @override
  String get admin_summary => 'सारांश';

  @override
  String get admin_requests => 'सुविधा अनुरोध';

  @override
  String get admin_shared => 'साझा प्रोजेक्ट';

  @override
  String admin_sharedActive(int count) {
    return '7 दिनों में $count सक्रिय';
  }

  @override
  String get admin_invites => 'सक्रिय आमंत्रण';

  @override
  String get admin_users => 'उपयोगकर्ता';

  @override
  String get admin_usersHint => 'कंसोल या दैनिक सारांश देखें';

  @override
  String get admin_statsDenied =>
      'गिनती के लिए नवीनतम Firestore नियम चाहिए। डिप्लॉय करें: firebase deploy --only firestore:rules';

  @override
  String admin_statsFailed(String error) {
    return 'गिनती लोड नहीं हो सकी: $error';
  }

  @override
  String get admin_switches => 'सुविधा स्विच';

  @override
  String get admin_switchesHint =>
      'इन्हें Firestore के app_config/features में बदलें।';

  @override
  String get admin_switchCollab => 'सहयोग डेटा साझा करना (collab_data)';

  @override
  String get admin_on => 'चालू';

  @override
  String get admin_off => 'बंद';

  @override
  String get admin_edit => 'संपादित करें';

  @override
  String admin_admins(int count) {
    return '$count संचालक';
  }

  @override
  String get admin_links => 'शॉर्टकट';

  @override
  String get admin_linkUsers => 'उपयोगकर्ता (Firebase Authentication)';

  @override
  String get admin_linkFirestore => 'डेटा (Firestore)';

  @override
  String get admin_linkApis => 'सक्षम API (Google Cloud)';

  @override
  String get admin_linkOauth => 'OAuth क्लाइंट, API कुंजियाँ';

  @override
  String get admin_linkUsage => 'उपयोग और बिलिंग';

  @override
  String get admin_linkDigest => 'दैनिक सारांश Issue (GitHub)';

  @override
  String get admin_linkActions => 'वर्कफ़्लो रन (GitHub Actions)';

  @override
  String get drive_p_rateLimited =>
      'Google अभी अनुरोध सीमित कर रहा है। एक मिनट रुककर फिर से चुनें।';

  @override
  String drive_overBudget(int count, String limit) {
    return 'हर आयात में $limit से कम रखने के लिए $count छोड़े गए। बाकी अगली बार आयात करें।';
  }

  @override
  String get drive_fix_pickAgain => 'फिर से चुनें';

  @override
  String get taxo_kindTitle => 'आप क्या लेबल करेंगे?';

  @override
  String get taxo_classesTitle => 'हर लेबल की क्लास';

  @override
  String get taxo_group_item => 'पूरा डेटा';

  @override
  String get taxo_group_region => 'छवियों में क्षेत्र';

  @override
  String get taxo_group_span => 'दायरे';

  @override
  String get taxo_kind_item => 'हर आइटम का वर्गीकरण';

  @override
  String get taxo_kind_item_desc =>
      'हर फ़ाइल (छवि, टेक्स्ट, सीरीज़) को क्लास दें।';

  @override
  String get taxo_kind_pair => 'जोड़ियों की तुलना';

  @override
  String get taxo_kind_pair_desc => 'दो आइटम के संबंध को लेबल करें।';

  @override
  String get taxo_kind_mask => 'क्षेत्र रंगें';

  @override
  String get taxo_kind_mask_desc => 'ग्रिड पर पिक्सेल रंगें (सेगमेंटेशन)।';

  @override
  String get taxo_kind_box => 'बॉक्स';

  @override
  String get taxo_kind_box_desc =>
      'वस्तुओं के चारों ओर बॉक्स बनाएँ (डिटेक्शन)।';

  @override
  String get taxo_kind_polygon => 'पॉलीगॉन';

  @override
  String get taxo_kind_polygon_desc =>
      'वस्तुओं की रूपरेखा बनाएँ (इंस्टेंस सेगमेंटेशन)।';

  @override
  String get taxo_kind_point => 'कीपॉइंट';

  @override
  String get taxo_kind_point_desc => 'जोड़ जैसे नाम वाले बिंदु लगाएँ।';

  @override
  String get taxo_kind_textSpan => 'टेक्स्ट दायरे';

  @override
  String get taxo_kind_textSpan_desc =>
      'दस्तावेज़ों में शब्द चुनें (NER, निजी जानकारी…)।';

  @override
  String get taxo_kind_timeSpan => 'समय दायरे';

  @override
  String get taxo_kind_timeSpan_desc =>
      'टाइम सीरीज़ में शुरू–अंत दायरा चुनें (घटनाएँ, विसंगतियाँ)।';

  @override
  String get taxo_classes_exclusive => 'एक चुनें';

  @override
  String get taxo_classes_multiLabel => 'कई चुनें';

  @override
  String get taxo_classes_binary => 'है / नहीं है';

  @override
  String get taxo_classes_exclusive_hint => 'हर लेबल पर ठीक एक क्लास।';

  @override
  String get taxo_classes_multiLabel_hint => 'एक साथ कितनी भी क्लास।';

  @override
  String get taxo_classes_binary_hint =>
      'एक क्लास; जहाँ है वहाँ निशान लगाएँ (बाइनरी)।';

  @override
  String get taxo_fixed_attrs => 'हर निशान पर एक क्लास, साथ में वैकल्पिक टैग।';

  @override
  String get taxo_fixed => 'हर लेबल पर एक क्लास।';

  @override
  String get mode_timeSeriesSpan => 'समय दायरे';

  @override
  String get mode_desc_timeSeriesSpan =>
      '.csv सीरीज़ पर खींचकर दायरों (घटनाएँ, विसंगतियाँ, गतिविधियाँ) को क्लास दें।';

  @override
  String get timeSpan_notSeries =>
      'यह आइटम टाइम सीरीज़ नहीं है। समय दायरा लेबलिंग .csv फ़ाइलों के साथ काम करती है।';

  @override
  String get timeSpan_hint =>
      'चुनी क्लास से दायरा चिह्नित करने के लिए चार्ट पर खींचें (1–9 से क्लास चुनें)। चुनने के लिए दायरे पर क्लिक करें; बदलने के लिए दूसरी क्लास चुनें या हटाने के लिए Delete दबाएँ।';

  @override
  String get timeSpan_inputHintTouch =>
      'दायरा चिह्नित करने के लिए चार्ट पर खींचें। चुनने के लिए दायरे पर टैप करें।';

  @override
  String get timeSpan_delete => 'दायरा हटाएँ';

  @override
  String get timeSpan_clear => 'दायरे मिटाएँ';

  @override
  String get timeSpan_clearConfirm => 'इस आइटम के सभी दायरे हटाएँ?';

  @override
  String timeSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दायरे',
      one: '1 दायरा',
      zero: 'अभी कोई दायरा नहीं',
    );
    return '$_temp0';
  }

  @override
  String timeSpan_samples(int count) {
    return '$count नमूने';
  }

  @override
  String get timeSpan_zoomIn => 'ज़ूम इन';

  @override
  String get timeSpan_zoomOut => 'ज़ूम आउट';

  @override
  String get timeSpan_zoomFit => 'पूरी सीरीज़ दिखाएँ';

  @override
  String get timeSpan_zoomHintDesktop =>
      'व्हील: ज़ूम, Shift+व्हील, साइड स्क्रॉल या व्हील दबाकर खींचें: खिसकाएँ, ट्रैकपैड पर पिंच करें';

  @override
  String get timeSpan_zoomHintTouch => 'दो उंगलियाँ: ज़ूम और खिसकाना';

  @override
  String get timeSpan_overview => 'पूरी सीरीज़ — दृश्य खिसकाने के लिए खींचें';

  @override
  String get tags_title => 'टैग';

  @override
  String get tags_selectMark => 'टैग — टैग करने के लिए कोई निशान चुनें';

  @override
  String get tags_sectionTitle => 'टैग (वैकल्पिक)';

  @override
  String get tags_sectionHint =>
      'हर निशान के लिए अतिरिक्त हाँ/नहीं गुण, जैसे ढका हुआ, कटा हुआ, अनिश्चित। एक निशान की एक क्लास और कितने भी टैग होते हैं।';

  @override
  String get tags_inputHint => 'टैग जोड़ें (कॉमा या Enter)';

  @override
  String tags_remove(String name) {
    return 'टैग $name हटाएँ';
  }

  @override
  String get quality_title => 'सहयोग की गुणवत्ता';

  @override
  String get quality_noConflicts => 'कोई असहमति दर्ज नहीं।';

  @override
  String quality_conflictAgreement(int count, String percent) {
    return '$count असहमतियाँ, औसत सहमति $percent';
  }

  @override
  String get quality_member => 'सदस्य';

  @override
  String get quality_labels => 'लेबल';

  @override
  String get quality_approval => 'स्वीकृत';

  @override
  String get quality_approvalHint =>
      'इस सदस्य के समीक्षित लेबल में से स्वीकृत होने वालों का हिस्सा';

  @override
  String get quality_needsFix => 'सुधार चाहिए';

  @override
  String get quality_reviews => 'समीक्षाएँ';

  @override
  String get quality_conflicts => 'असहमतियाँ';

  @override
  String get quality_agreementHint =>
      'वे असहमतियाँ जिनमें यह सदस्य शामिल था, और उम्मीदवार लेबल औसतन कितने करीब थे (100% = एक जैसे)';

  @override
  String get quality_me => 'मैं';

  @override
  String get quality_unknown => '(अज्ञात)';

  @override
  String get collab_roleReviewer => 'समीक्षक';

  @override
  String get collab_reviewerNote =>
      'आप समीक्षक हैं: आप लेबल कर सकते हैं और उन आइटम पर निर्णय ले सकते हैं जिन पर सदस्य असहमत थे।';

  @override
  String get collab_disputeNote =>
      'जब सदस्य एक ही आइटम को अलग-अलग लेबल करते हैं, तो सर्वर तक पहले पहुँचा मान रखा जाता है और आइटम समीक्षा का इंतज़ार करता है। आप या समीक्षक समीक्षा स्क्रीन पर निर्णय लेते हैं।';

  @override
  String get dispute_title => 'असहमति';

  @override
  String get dispute_someone => 'दूसरा सदस्य';

  @override
  String dispute_openBody(String names) {
    return '$names ने अलग लेबल किया, समीक्षा बाकी';
  }

  @override
  String get dispute_serverKept =>
      'निर्णय होने तक सर्वर पर पहले पहुँचा मान रखा जाता है।';

  @override
  String get dispute_review => 'तुलना करें और तय करें';

  @override
  String get dispute_view => 'उम्मीदवार देखें';

  @override
  String get dispute_intro =>
      'नीचे हर सदस्य का लेबल दिखाया गया है। तय करने के लिए एक चुनें; निर्णय और आपका नोट सबके साथ साझा होगा।';

  @override
  String get dispute_pick => 'यही इस्तेमाल करें';

  @override
  String get dispute_acceptCurrent => 'मौजूदा से तय करें';

  @override
  String get dispute_current => 'इस डिवाइस पर मौजूदा मान';

  @override
  String get dispute_noteLabel => 'नोट (वैकल्पिक)';

  @override
  String get dispute_noteHint => 'सभी सदस्यों को दिखेगा';

  @override
  String get dispute_customHint =>
      'अपने सुधार से तय करने के लिए, लेबलिंग स्क्रीन पर लेबल बदलें, फिर \"मौजूदा से तय करें\" चुनें।';

  @override
  String get dispute_onlyResolvers => 'मालिक या समीक्षक इसे तय कर सकते हैं।';

  @override
  String get dispute_resolved => 'निर्णय सहेजा गया';

  @override
  String dispute_failed(String error) {
    return 'निर्णय सहेजा नहीं जा सका: $error';
  }

  @override
  String dispute_resolvedBy(String name) {
    return '$name ने तय किया';
  }

  @override
  String dispute_chose(String name) {
    return '$name का लेबल चुना';
  }

  @override
  String get dispute_choseCustom => 'बदला हुआ लेबल चुना';

  @override
  String dispute_note(String note) {
    return 'नोट: $note';
  }

  @override
  String get dispute_dismiss => 'समझ गया';

  @override
  String dispute_marks(int count) {
    return '$count निशान';
  }

  @override
  String get dispute_noPreview => 'पूर्वावलोकन नहीं — लेबलिंग स्क्रीन पर खोलें';

  @override
  String get review_disputed => 'विवादित';

  @override
  String export_excludeDisputed(int count) {
    return '$count विवादित आइटम छोड़ दें';
  }

  @override
  String get export_excludeDisputedHint =>
      'जिन आइटम पर सदस्य असहमत हैं, वे तय होने तक बाहर रहते हैं।';

  @override
  String get collab_doubleCheck => 'ब्लाइंड दोहरी लेबलिंग';

  @override
  String get collab_doubleCheckHint =>
      'आइटम का यह हिस्सा दो सदस्य लेबल करते हैं जो एक-दूसरे का लेबल नहीं देख सकते। मेल सहमति के रूप में दर्ज होते हैं; अंतर समीक्षा का इंतज़ार करते हैं। इससे सच्चा सहमति स्कोर (κ) मिलता है।';

  @override
  String get collab_doubleCheckOff => 'बंद';

  @override
  String collab_doubleCheckOn(int percent) {
    return '$percent% आइटम दो बार ब्लाइंड लेबल होते हैं: जब तक आप लेबल न करें, दूसरे सदस्य का लेबल छिपा रहता है।';
  }

  @override
  String dispute_checkOpenBody(String names) {
    return '$names से दोहरी लेबलिंग अलग है, समीक्षा बाकी';
  }

  @override
  String quality_doubleCheck(int count, String percent, String kappa) {
    return 'ब्लाइंड दोहरी लेबलिंग: $count, सहमति $percent, κ $kappa';
  }

  @override
  String get quality_kappaHint =>
      'κ (कोहेन का कप्पा) संयोग से परे सहमति है: 1 = पूर्ण, 0 = संयोग से बेहतर नहीं। एक-चुनाव वर्गीकरण में दिखाया जाता है।';

  @override
  String get collab_assign => 'आइटम बँटवारा';

  @override
  String get collab_assignHint =>
      'चुने गए सदस्यों में आइटम बाँटें। दोहरी जाँच के नमूने अगले सदस्य को भी जाते हैं। बँटवारा एक मार्गदर्शन है; संपादन वाला कोई भी किसी भी आइटम को लेबल कर सकता है।';

  @override
  String get collab_assignOn =>
      'आइटम बाँट दिए गए हैं। अपने आइटम देखने के लिए सूची में \"मेरे\" फ़िल्टर इस्तेमाल करें।';

  @override
  String collab_assignedCount(int count) {
    return '$count सौंपे गए';
  }

  @override
  String get itemBrowser_mine => 'मेरे';

  @override
  String get quality_assigned => 'सौंपे गए';

  @override
  String get quality_assignedHint => 'आइटम बँटवारे में लेबल किए / सौंपे गए';

  @override
  String get agent_setupTitle => 'सभी ऐप एक साथ';

  @override
  String get agent_setupDesc =>
      'इस कंप्यूटर पर Claude, Claude Code, Cursor, VS Code और Codex ढूँढता है और हर एक में zae-labeler जोड़ता है।';

  @override
  String get agent_setupNote =>
      'पूरा होने पर एजेंट ऐप बंद करके फिर खोलें। वेब पेज आपके कंप्यूटर के ऐप नहीं देख सकता, इसलिए यह एक कमांड खोज करती है।';

  @override
  String get agent_manualTitle => 'Claude Code, Codex, अन्य ऐप (टर्मिनल)';

  @override
  String get agent_claudeDesktopPart => 'Claude डेस्कटॉप ऐप';

  @override
  String get agent_claudeCodePart =>
      'Claude Code (टर्मिनल, डेस्कटॉप ऐप का Code टैब)';

  @override
  String get agent_copilotDesc =>
      'VS Code में, Agent मोड वाली GitHub Copilot चैट इन टूल्स का इस्तेमाल करती है।';

  @override
  String get agent_troubleTitle => 'कनेक्ट नहीं हो रहा?';

  @override
  String get agent_trouble1 =>
      'एजेंट ऐप पूरी तरह बंद करें (ट्रे/मेन्यू बार से भी) और फिर खोलें। हेल्पर ऐप के साथ शुरू होता है।';

  @override
  String get agent_trouble2 =>
      'Claude में Settings → Extensions में देखें कि zae-labeler चालू है, फिर नई चैट शुरू करें।';

  @override
  String get sync_permissionDenied =>
      'पहुँच बदलने से कुछ साझा प्रोजेक्ट सिंक नहीं हो सके। आपके लेबल इस डिवाइस पर सुरक्षित हैं।';

  @override
  String get agent_addTitle => '1. अपने एजेंट ऐप में zae-labeler जोड़ें';

  @override
  String get agent_addDesc =>
      'अपने ऐप का बटन दबाएँ और ऐप में पुष्टि करें। कनेक्ट न हो तो ऐप बंद करके फिर खोलें।';

  @override
  String get agent_addClaudeHint =>
      'फ़ाइल खोलें, फिर इंस्टॉल। Node.js की ज़रूरत नहीं।';

  @override
  String get agent_addAppHint => 'Cursor खुलेगा। इंस्टॉल दबाएँ।';

  @override
  String get agent_addCopilotHint => 'GitHub Copilot के लिए। VS Code खुलेगा।';

  @override
  String get agent_manualDesc =>
      'टर्मिनल टूल्स के लिए, या इस कंप्यूटर के सभी ऐप में एक साथ जोड़ने के लिए।';

  @override
  String get agent_desktopTitle => 'एक क्लिक में जोड़ें';

  @override
  String get agent_desktopDesc =>
      'इस कंप्यूटर पर Claude, Claude Code, Cursor, VS Code और Codex ढूँढकर हर एक में zae-labeler जोड़ता है। मूल सेटिंग .bak के रूप में रखी जाती हैं।';

  @override
  String get agent_desktopButton => 'एजेंट ऐप ढूँढें और जोड़ें';

  @override
  String get agent_desktopScanning => 'ऐप ढूँढे जा रहे हैं…';

  @override
  String get agent_desktopNoNode =>
      'Node.js इंस्टॉल नहीं है, इसलिए केवल नीचे वाला Claude एक्सटेंशन काम करेगा। बाकी ऐप जोड़ने के लिए Node.js 18 या नया इंस्टॉल करके फिर कोशिश करें।';

  @override
  String get agent_desktopNone =>
      'इस कंप्यूटर पर कोई एजेंट ऐप नहीं मिला। एक इंस्टॉल करके फिर कोशिश करें।';

  @override
  String get agent_desktopRestart =>
      'जोड़ना पूरा करने के लिए ऊपर के ऐप बंद करके फिर खोलें।';

  @override
  String get agent_resultAdded => 'जोड़ा गया';

  @override
  String get agent_resultUpdated => 'अपडेट किया (पहले से जुड़ा था)';

  @override
  String get agent_resultFailed => 'उसकी सेटिंग फ़ाइल नहीं बदल सके';

  @override
  String get agent_addEachTitle => 'या एक ऐप में जोड़ें';

  @override
  String get agent_otherTitle => 'अपने दूसरे ऐप भी जोड़ें';

  @override
  String get agent_otherDesc =>
      'इस कंप्यूटर पर Claude Code, Cursor, VS Code और Codex ढूँढकर हर एक में zae-labeler जोड़ता है। मूल सेटिंग .bak के रूप में रखी जाती हैं।';

  @override
  String get agent_otherButton => 'दूसरे ऐप ढूँढें और जोड़ें';

  @override
  String get agent_setupFailed =>
      'हेल्पर तक नहीं पहुँच सके। एजेंट ऐप में zae-labeler अपडेट करें (फिर से जोड़ें) और दोबारा कोशिश करें।';

  @override
  String get agent_useNowTitle => 'अपने एजेंट से कहें';

  @override
  String get agent_addEachDesc => 'Claude एक्सटेंशन या Cursor / VS Code बटन।';

  @override
  String get agent_addDescWeb =>
      'अपने ऐप का बटन दबाएँ और ऐप में पुष्टि करें। एक ऐप जुड़ जाने पर, बाकी यहाँ एक बटन से जोड़ सकते हैं।';

  @override
  String get agent_noAgentHint =>
      'एजेंट ऐप नहीं है? आप अपनी API कुंजी से भी लेबल कर सकते हैं: समीक्षा → AI ऑटो-लेबलिंग (✨)।';

  @override
  String get agent_resultExtension => 'Claude एक्सटेंशन से जुड़ा';

  @override
  String get agent_trouble3 =>
      'हो सके तो Chrome या Edge इस्तेमाल करें। Cursor, VS Code, Claude Code और Codex को Node.js 18 या नया भी चाहिए।';

  @override
  String agent_restartApps(String apps) {
    return 'जोड़ना पूरा करने के लिए $apps बंद करके फिर खोलें।';
  }

  @override
  String get agent_pressedHint =>
      'ऐप में पुष्टि करें। जुड़ने पर यह हरा हो जाएगा।';

  @override
  String get agent_stepPermission => 'ब्राउज़र में अनुमति दें';

  @override
  String get agent_stepPermissionDone => 'अनुमति दी गई';

  @override
  String get agent_stepPermissionDenied =>
      'ब्लॉक है — जारी रखने के लिए अनुमति दें';

  @override
  String get agent_permissionDeniedHow =>
      'पता बार के बाईं ओर के आइकन → साइट सेटिंग → \"लोकल नेटवर्क एक्सेस\" को अनुमति दें, फिर वापस आएँ।';

  @override
  String get agent_checkAgain => 'फिर से जाँचें';

  @override
  String get agent_stepAdd => 'अपने एजेंट ऐप में जोड़ें';

  @override
  String get agent_stepAddTodo => 'अपने ऐप का बटन दबाएँ';

  @override
  String get agent_stepAddPressed => 'ऐप में आपकी पुष्टि का इंतज़ार';

  @override
  String get agent_stepAddDone => 'जोड़ा गया';

  @override
  String get agent_stepConnect => 'ऐप से जुड़ें';

  @override
  String get agent_stepConnectWaiting => 'एजेंट ऐप का इंतज़ार…';

  @override
  String get agent_stepAsk => 'अपने एजेंट से कहें';

  @override
  String get agent_stepAskTodo => 'इसे अपने एजेंट में पेस्ट करें';

  @override
  String get agent_stepAskDone => 'आपका एजेंट काम कर रहा है';

  @override
  String get agent_allDone => 'सब तैयार';

  @override
  String get agent_stepPermissionAsk => 'ब्राउज़र पूछे तो अनुमति दें दबाएँ';

  @override
  String get splash_featClassify => 'आइटम वर्गीकरण';

  @override
  String get splash_featBox => 'बॉक्स बनाएँ';

  @override
  String get splash_featSeg => 'क्षेत्र रंगें';

  @override
  String get splash_featAgent => 'AI ऑटो-लेबलिंग';

  @override
  String get splash_or => 'या';

  @override
  String get splash_subline => 'आपका डेटा कभी आपके डिवाइस से बाहर नहीं जाता।';

  @override
  String get splash_featPolygon => 'पॉलीगॉन आउटलाइन';

  @override
  String get splash_featKeypoint => 'कीपॉइंट लगाएँ';

  @override
  String get splash_featTimeseries => 'टेक्स्ट, समय दायरे';

  @override
  String get splash_featCollab => 'साथ मिलकर लेबल करें';

  @override
  String get splash_featReview => 'समीक्षा और तुलना';

  @override
  String get splash_featExport => 'COCO और YOLO में एक्सपोर्ट';

  @override
  String get common_clear => 'साफ़ करें';

  @override
  String get projectList_statProjects => 'प्रोजेक्ट';

  @override
  String get projectList_statActive => 'चालू';

  @override
  String projectList_statDone(int percent) {
    return 'लेबल किए ($percent%)';
  }

  @override
  String data_acceptsTitle(String kind) {
    return '$kind जो डेटा खोल सकता है';
  }

  @override
  String data_skippedByFormat(int count, String kind) {
    return '$count फ़ाइलें छोड़ी गईं जिन्हें $kind नहीं खोल सकता।';
  }

  @override
  String data_incompatible(int count, String kind) {
    return '$count आइटम $kind में नहीं खुल सकते।';
  }

  @override
  String get data_removeIncompatible => 'इन्हें हटाएँ';

  @override
  String data_removedIncompatible(int count) {
    return '$count आइटम हटाए गए।';
  }

  @override
  String get data_incompatibleRow => 'इस लेबलिंग प्रकार में नहीं खुल सकता';

  @override
  String labeling_incompatibleTitle(String kind) {
    return '$kind यह फ़ाइल नहीं खोल सकता';
  }

  @override
  String labeling_incompatibleBody(String type) {
    return '$type फ़ाइलें यहाँ लेबल नहीं हो सकतीं। प्रोजेक्ट सेटिंग में हटाएँ या अगले आइटम पर जाएँ।';
  }

  @override
  String get keypoint_pointsTitle => 'बिंदु';

  @override
  String get segmentation_toolsTitle => 'टूल';

  @override
  String get status_aiDraft => 'AI ड्राफ़्ट';

  @override
  String labeling_aiDraftTitle(String agent) {
    return '$agent का सुझाव';
  }

  @override
  String get labeling_aiDraftBody =>
      'इसे जाँचें। सही हो तो पुष्टि करें; नहीं तो ठीक करके पुष्टि करें।';

  @override
  String get labeling_aiDraftEdited => 'बदला गया';

  @override
  String get labeling_aiConfirmNext => 'पुष्टि करें और आगे';

  @override
  String get review_aiAccuracy => 'AI ड्राफ़्ट की सटीकता';

  @override
  String review_aiAcceptRate(int percent, int count) {
    return '$percent% जैसे के तैसे रखे गए ($count स्वीकृत)';
  }

  @override
  String get review_aiNoneConfirmed => 'अभी कोई स्वीकृत नहीं';

  @override
  String get review_aiAsIs => 'जैसा था वैसा';

  @override
  String get review_aiEdited => 'किसी व्यक्ति ने बदला';

  @override
  String get review_aiPending => 'प्रतीक्षा में';

  @override
  String get agent_disconnectTitle => 'डिस्कनेक्ट करें';

  @override
  String get agent_disconnectDesc =>
      'इस कंप्यूटर के एजेंट ऐप (Claude, Cursor, VS Code, Codex) से zae-labeler हटाता है और यहाँ कनेक्शन बंद करता है। आपकी एजेंट सदस्यता रद्द नहीं होती।';

  @override
  String get agent_disconnectButton => 'एजेंट ऐप से डिस्कनेक्ट करें';

  @override
  String get agent_disconnectConfirmTitle => 'अपने एजेंट डिस्कनेक्ट करें?';

  @override
  String get agent_disconnectConfirmBody =>
      'एजेंट अब आपके प्रोजेक्ट नहीं पढ़ पाएँगे और लेबल नहीं जोड़ पाएँगे। आपके प्रोजेक्ट और लेबल बने रहेंगे, और आप कभी भी फिर जोड़ सकते हैं।';

  @override
  String get agent_disconnectConfirm => 'डिस्कनेक्ट करें';

  @override
  String get agent_disconnectManual =>
      'हेल्पर के बिना ब्राउज़र ऐप सेटिंग नहीं बदल सकता। इसे टर्मिनल में चलाएँ, या हर ऐप की MCP सेटिंग से \"zae-labeler\" हटाएँ।';

  @override
  String get agent_disconnectFailed =>
      'हेल्पर तक नहीं पहुँच सके। नीचे की कमांड आज़माएँ।';

  @override
  String get agent_disconnectNone =>
      'इस कंप्यूटर पर कोई एजेंट ऐप जुड़ा नहीं था।';

  @override
  String agent_disconnectRestart(String apps) {
    return 'डिस्कनेक्ट पूरा करने के लिए $apps बंद करके फिर खोलें।';
  }

  @override
  String get agent_resultRemoved => 'डिस्कनेक्ट हो गया';

  @override
  String get agent_resultNotRegistered => 'जुड़ा नहीं था';

  @override
  String get agent_resultRemoveExtension =>
      'Claude में हटाएँ: Settings → Extensions → zae-labeler';

  @override
  String collabSetup_shareRequested(String email) {
    return 'आपका Google खाता ($email) सहेजा गया। मालिक के ऐप खोलकर फ़ोल्डर साझा करने पर आप डाउनलोड कर सकेंगे।';
  }

  @override
  String collabSetup_sharedMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Drive फ़ोल्डर $count सदस्यों के साथ साझा किया',
      one: 'Drive फ़ोल्डर 1 सदस्य के साथ साझा किया',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_shareMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सदस्यों के साथ साझा करें',
      one: '1 सदस्य के साथ साझा करें',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_shareMembersHint =>
      'Google Drive जोड़ चुके सदस्य इंतज़ार कर रहे हैं। उन्हें आपके प्रोजेक्ट फ़ोल्डर की देखने की पहुँच मिलेगी।';

  @override
  String get collabSetup_ownerUploads =>
      'मालिक डेटा फ़ाइलें अपने Google Drive पर अपलोड करके साझा करता है।';

  @override
  String get collabSetup_memberDriveHint =>
      'डाउनलोड के लिए आप अपना Google खाता जोड़ेंगे। पहली बार Drive विंडो में सभी फ़ाइलें चुनें (ऐप केवल चुनी गई फ़ाइलें पढ़ता है)।';

  @override
  String get collabSetup_driveWebOnly =>
      'डेटा फ़ाइलें वेब पर Google Drive से साझा होती हैं। यहाँ वही फ़ाइलें खुद जोड़ें।';

  @override
  String get collabSetup_linkShare => 'लिंक वाला कोई भी डाउनलोड कर सकता है';

  @override
  String get collabSetup_linkShareHint =>
      'सदस्य Google में लॉगिन किए बिना डाउनलोड करते हैं। फ़ोल्डर लिंक जानने वाला कोई भी फ़ाइलें देख सकता है।';

  @override
  String collabSetup_driveUsage(String size) {
    return 'मालिक के Google Drive में $size संग्रहीत';
  }

  @override
  String get drive_p_quotaExceeded => 'आपका Google Drive स्टोरेज भर गया है।';

  @override
  String get driveBackup_title => 'Google Drive बैकअप';

  @override
  String get driveBackup_intro =>
      'इस प्रोजेक्ट की डेटा फ़ाइलें अपने Google Drive के \'ZAE Labeler\' फ़ोल्डर में रखें और दूसरे डिवाइस पर डाउनलोड करें।';

  @override
  String get driveBackup_connect => 'Google Drive जोड़ें';

  @override
  String driveBackup_status(int here, int drive, int total) {
    return 'यह डिवाइस $here, Drive $drive, कुल $total';
  }

  @override
  String driveBackup_upload(int count) {
    return 'Drive पर अपलोड करें ($count)';
  }

  @override
  String driveBackup_download(int count) {
    return 'यहाँ डाउनलोड करें ($count)';
  }

  @override
  String get driveBackup_synced => 'सब कुछ सिंक है।';

  @override
  String driveBackup_missing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम न इस डिवाइस पर हैं न Drive में।',
      one: '1 आइटम न इस डिवाइस पर है न Drive में।',
    );
    return '$_temp0';
  }

  @override
  String get driveBackup_webOnly => 'Google Drive बैकअप वेब पर उपलब्ध है।';

  @override
  String get projectTile_drive => 'Google Drive बैकअप';

  @override
  String get projectTile_driveHint => 'अपने डिवाइस के बीच डेटा फ़ाइलें भेजें';

  @override
  String get fmt_vocXml => 'Pascal VOC XML';

  @override
  String get fmt_vocXml_desc =>
      'Annotations/ में हर छवि की एक XML (पिक्सेल बॉक्स)। TensorFlow, MMDetection और ज़्यादातर डिटेक्शन टूल्स के साथ काम करता है।';

  @override
  String get fmt_conll => 'CoNLL (BIO)';

  @override
  String get fmt_conll_desc =>
      'हर पंक्ति में एक टोकन और B-/I-/O टैग, वाक्यों के बीच खाली पंक्ति। NER ट्रेनिंग के लिए।';

  @override
  String get fmt_labelStudio => 'Label Studio JSON';

  @override
  String get fmt_labelStudio_desc =>
      'Label Studio द्वारा आयात योग्य कार्य सूची, किसी दूसरे लेबलिंग टूल में जारी रखने के लिए।';

  @override
  String get fmt_huggingFace => 'Hugging Face डेटासेट';

  @override
  String get fmt_huggingFace_desc =>
      'datasets.load_dataset(\"imagefolder\") के लिए फ़ाइलें + metadata.jsonl; टेक्स्ट अंशों के लिए tokens और ner_tags।';

  @override
  String get prediction_asConfirmed => 'पुष्ट लेबल के रूप में सहेजें';

  @override
  String predict_newClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count क्लास इस प्रोजेक्ट में नई हैं',
      one: '1 क्लास इस प्रोजेक्ट में नई है',
    );
    return '$_temp0';
  }

  @override
  String get predict_addClasses => 'इन्हें प्रोजेक्ट की क्लास में जोड़ें';

  @override
  String predict_skipNewClass(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इन्हें इस्तेमाल करने वाले $count आइटम छोड़े जाएँगे',
      one: 'इन्हें इस्तेमाल करने वाला 1 आइटम छोड़ा जाएगा',
    );
    return '$_temp0';
  }

  @override
  String get predict_confirmedKept =>
      'सामान्य लेबल के रूप में सहेजे जाते हैं (AI ड्राफ़्ट निशान नहीं)। आपके स्वीकृत लेबल नहीं बदलते।';

  @override
  String get export_preview => 'पूर्वावलोकन';

  @override
  String get export_previewEmpty =>
      'अभी कोई लेबल नहीं — खाली निर्यात ऐसा दिखता है।';

  @override
  String get export_previewFailed => 'पूर्वावलोकन नहीं बन सका।';

  @override
  String export_previewMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'और $count फ़ाइलें',
      one: 'और 1 फ़ाइल',
    );
    return '$_temp0';
  }

  @override
  String common_showAllCount(int count) {
    return 'सभी दिखाएँ ($count)';
  }

  @override
  String get common_collapse => 'कम दिखाएँ';

  @override
  String projectImport_withLabels(String name, int count) {
    return '$name को $count लेबल के साथ आयात किया।';
  }

  @override
  String get bbox_classForNew => 'नया बॉक्स';

  @override
  String get bbox_classForSelected => 'यह बॉक्स';

  @override
  String get bbox_nextBox => 'अगला बॉक्स (Tab)';

  @override
  String get bbox_duplicate => 'डुप्लिकेट';

  @override
  String get bbox_zoomToBox => 'बॉक्स पर ज़ूम करें';

  @override
  String get bbox_reviewDone => 'आपने सभी बॉक्स देख लिए';

  @override
  String get shortcut_nudgeBox =>
      'चुने गए बॉक्स को थोड़ा खिसकाएँ (Shift: बड़े कदम)';

  @override
  String get shortcut_cycleBoxes => 'ज़ूम करके एक-एक बॉक्स देखें';

  @override
  String get guide_title => 'लेबल कैसे करें';

  @override
  String get guide_open => 'कैसे करें, देखें';

  @override
  String guide_banner(String kind) {
    return '$kind लेबलिंग में नए हैं? एक मिनट का टूर लें';
  }

  @override
  String get guide_next => 'आगे';

  @override
  String get guide_prev => 'पीछे';

  @override
  String get guide_done => 'शुरू करें';

  @override
  String get guide_skip => 'छोड़ें';

  @override
  String get guide_sampleClasses => 'कार,व्यक्ति,सिग्नल';

  @override
  String get guide_box1_t => 'खींचकर बनाएँ';

  @override
  String get guide_box1_b =>
      'क्लास चुनें, फिर वस्तु के एक कोने से सामने वाले कोने तक खींचें।';

  @override
  String get guide_box2_t => 'क्लास तुरंत ठीक करें';

  @override
  String get guide_box2_b =>
      'गलत क्लास चुनी? उस बॉक्स के टैग पर टैप करके सही चुनें।';

  @override
  String get guide_box3_t => 'टैप करके चुनें, फिर ठीक करें';

  @override
  String get guide_box3_b =>
      'बॉक्स पर टैप करने से हैंडल दिखते हैं। खींचकर आकार या जगह बदलें, चिप पर टैप करके क्लास बदलें।';

  @override
  String get guide_box4_t => 'ओवरलैप बॉक्स चुनना';

  @override
  String get guide_box4_b =>
      'जहाँ बॉक्स ओवरलैप हों वहाँ टैप करने पर पहले सबसे छोटा चुना जाता है। उसी जगह फिर टैप करके बारी-बारी से बदलें।';

  @override
  String get guide_box5_t => 'एक-एक करके जाँचें';

  @override
  String get guide_box5_b =>
      '\"अगला बॉक्स\" हर बॉक्स पर बारी-बारी से ज़ूम करता है — AI ड्राफ़्ट या किसी और का काम जाँचने में उपयोगी।';

  @override
  String get guide_zoom_t => 'सटीकता के लिए ज़ूम करें';

  @override
  String get guide_zoom_bTouch =>
      'ज़ूम और खिसकाने के लिए दो उँगलियों से पिंच करें। बनाते या आकार बदलते समय एक मैग्निफ़ायर आपकी उँगली के नीचे का हिस्सा दिखाता है। त्वरित मेन्यू के लिए देर तक दबाएँ।';

  @override
  String get guide_zoom_bDesktop =>
      'ज़ूम के लिए स्क्रॉल करें और खिसकाने के लिए व्हील दबाकर खींचें (ट्रैकपैड पर पिंच)। त्वरित मेन्यू के लिए राइट-क्लिक करें।';

  @override
  String get guide_nav_t => 'अगले आइटम पर';

  @override
  String get guide_nav_bTouch =>
      'नीचे \"अगला\" इस्तेमाल करें। पूरी आइटम सूची के लिए बीच वाले काउंटर पर टैप करें। सब कुछ अपने आप सहेजा जाता है।';

  @override
  String get guide_nav_bDesktop =>
      'चलने के लिए ← → और बिना लेबल वाले अगले आइटम के लिए N। सभी शॉर्टकट के लिए ? दबाएँ। सब कुछ अपने आप सहेजा जाता है।';

  @override
  String get guide_poly1_t => 'रूपरेखा के लिए बिंदु क्लिक करें';

  @override
  String get guide_poly1_b =>
      'वस्तु की रूपरेखा पर टैप करें। आकार बंद करने के लिए पहले बिंदु पर फिर टैप करें।';

  @override
  String get guide_poly2_t => 'बिंदु और आकार ठीक करें';

  @override
  String get guide_poly2_b =>
      'आकार चुनने के लिए टैप करें, फिर बिंदु खिसकाने के लिए उसे खींचें, या पूरा आकार खिसकाने के लिए अंदर से खींचें।';

  @override
  String get guide_point1_t => 'नाम वाले बिंदु क्रम से लगाएँ';

  @override
  String get guide_point1_b =>
      'बिंदु का नाम चुनें और छवि पर टैप करें। अगला खाली बिंदु अपने आप चुना जाता है।';

  @override
  String get guide_point2_t => 'बिंदु खिसकाएँ';

  @override
  String get guide_point2_b =>
      'लगाए गए बिंदु को खींचकर खिसकाएँ। छिपे बिंदुओं को ढका हुआ चिह्नित किया जा सकता है।';

  @override
  String get guide_mask1_t => 'ब्रश से रंगें';

  @override
  String get guide_mask1_b =>
      'क्लास चुनें और वस्तु पर रंग करें। बाहर फैले हिस्से के लिए इरेज़र इस्तेमाल करें।';

  @override
  String get guide_mask2_t => 'भरण और किनारा ट्रेस';

  @override
  String get guide_mask2_b =>
      'भरण टैप की गई जगह का मिलता-जुलता हिस्सा एक बार में रंग देता है। किनारा ट्रेस बिंदु लगाते समय सीमा से चिपकता है और अंदर भरता है।';

  @override
  String get guide_cls1_t => 'क्लास चुनें';

  @override
  String get guide_cls1_b =>
      'सही क्लास पर टैप करें और आप अगले आइटम पर पहुँच जाएँगे (सेटिंग में बंद कर सकते हैं)।';

  @override
  String get guide_text1_t => 'शब्दों पर खींचें';

  @override
  String get guide_text1_b =>
      'टेक्स्ट में शब्दों पर खींचें, फिर क्लास पर टैप करें।';

  @override
  String get guide_text2_t => 'अंश संपादित करें';

  @override
  String get guide_text2_b =>
      'चिह्नित अंश चुनने के लिए टैप करें। बदलने के लिए दूसरी क्लास पर टैप करें, या उसे हटाएँ।';

  @override
  String get guide_series1_t => 'चार्ट पर दायरा खींचें';

  @override
  String get guide_series1_b =>
      'क्लास चुनें और दायरा चिह्नित करने के लिए चार्ट पर खींचें।';

  @override
  String get guide_series2_t => 'दायरा संपादित करें';

  @override
  String get guide_series2_b =>
      'चिह्नित दायरा चुनने के लिए टैप करें। बदलने के लिए दूसरी क्लास पर टैप करें, या उसे हटाएँ।';

  @override
  String get guide_title_project => 'प्रोजेक्ट बनाना';

  @override
  String get guide_title_review => 'समीक्षा स्क्रीन का उपयोग';

  @override
  String get guide_title_collab => 'साथ मिलकर काम करना';

  @override
  String get guide_pc1_t => 'नाम और लेबलिंग प्रकार';

  @override
  String get guide_pc1_b =>
      'नाम दें और काम का प्रकार चुनें। केवल उस प्रकार के अनुकूल डेटा लिया जाता है।';

  @override
  String get guide_pc2_t => 'डेटा जोड़ें';

  @override
  String get guide_pc2_bTouch =>
      '\"फ़ाइलें चुनें\" या \"फ़ोल्डर चुनें\" इस्तेमाल करें। ZIP खुल जाते हैं, और आप वेब पतों की सूची भी पेस्ट कर सकते हैं। डेटा इसी डिवाइस पर रहता है।';

  @override
  String get guide_pc2_bDesktop =>
      'फ़ाइलें, फ़ोल्डर या ZIP विंडो पर खींचें, या बटन इस्तेमाल करें। आप वेब पतों की सूची भी पेस्ट कर सकते हैं। डेटा इसी डिवाइस पर रहता है।';

  @override
  String get guide_pc3_t => 'क्लास (नाम) तय करें';

  @override
  String get guide_pc3_b =>
      'फ़ाइल नामों से मिले सुझावों पर टैप करके जोड़ें, खींचकर क्रम बदलें। पहले नौ के लिए 1–9 कुंजियां हैं।';

  @override
  String get guide_pc4_t => 'लेबलिंग शुरू करें';

  @override
  String get guide_pc4_b =>
      'शुरू करने के लिए प्रोजेक्ट कार्ड पर \"लेबलिंग\" टैप करें। काम अपने-आप सेव होता है।';

  @override
  String get guide_rv1_t => 'एक नज़र में देखें';

  @override
  String get guide_rv1_b =>
      'सारांश दिखाता है कितना लेबल हुआ। फ़िल्टर से सिर्फ़ ज़रूरी आइटम देखें।';

  @override
  String get guide_rv2_t => 'स्वीकृत या चिह्नित करें';

  @override
  String get guide_rv2_bTouch =>
      'स्वीकृत करने के लिए आइटम दाएँ, सुधार के लिए बाएँ स्वाइप करें। निशान पर नोट छोड़ सकते हैं।';

  @override
  String get guide_rv2_bDesktop =>
      '↑↓ से चलें, स्वीकृत के लिए A और चिह्नित करने के लिए F दबाएँ। Enter आइटम खोलता है ताकि आप तुरंत ठीक कर सकें।';

  @override
  String get guide_rv3_t => 'AI ड्राफ़्ट';

  @override
  String get guide_rv3_b =>
      'AI के लगाए या दूसरे टूल से लाए गए लेबल \"AI ड्राफ़्ट\" दिखते हैं। हर एक खोलें, सही हो तो स्वीकृत करें, नहीं तो ठीक करें।';

  @override
  String get guide_rv4_t => 'निर्यात';

  @override
  String get guide_rv4_b =>
      'फ़ॉर्मैट चुनें, पूर्वावलोकन देखें और डाउनलोड करें। कई चुनें तो वे एक ZIP में आते हैं।';

  @override
  String get guide_cb1_t => 'आमंत्रण लिंक भेजें';

  @override
  String get guide_cb1_b =>
      'भूमिका चुनें और आमंत्रण लिंक बनाएं। यह 7 दिन तक चलता है।';

  @override
  String get guide_cb2_t => 'भूमिकाएँ';

  @override
  String get guide_cb2_b =>
      'संपादन: लेबल कर सकते हैं। समीक्षा: असहमति भी सुलझा सकते हैं। देखना: केवल पढ़ना। सदस्य सूची में कभी भी बदलें।';

  @override
  String get guide_cb3_t => 'डेटा साझा करें';

  @override
  String get guide_cb3_b =>
      'मालिक डेटा अपने Google Drive पर अपलोड करता है और सदस्य डाउनलोड करते हैं। जिन सदस्यों के पास पहले से फ़ाइलें हैं वे सीधे जोड़ सकते हैं।';

  @override
  String get guide_cb4_t => 'असहमति सुलझाएँ';

  @override
  String get guide_cb4_b =>
      'जब दो लोग एक ही आइटम को अलग लेबल करते हैं तो वह \"समीक्षा बाकी\" में जाता है। मालिक या समीक्षक समीक्षा स्क्रीन पर चुनता है कि कौन सा रखना है।';

  @override
  String get guide_sampleProject => 'सड़क की वस्तुएँ';

  @override
  String get askAi_title => 'AI से पूछें';

  @override
  String get askAi_intro =>
      'इस प्रोजेक्ट (प्रगति, कम उदाहरण वाली क्लास, पहले क्या देखें, टीम की गुणवत्ता) या ऐप के इस्तेमाल के बारे में पूछें।';

  @override
  String get askAi_privacy =>
      'प्रोजेक्ट का नाम, क्लास, गिनती, फ़ाइल नाम और लेबल इस डिवाइस से Anthropic को भेजे जाते हैं। आपकी डेटा फ़ाइलें नहीं भेजी जातीं। शुल्क कुंजी वाले खाते से लिया जाता है।';

  @override
  String get askAi_hint => 'सवाल लिखें';

  @override
  String get askAi_send => 'भेजें';

  @override
  String get askAi_new => 'नई बातचीत';

  @override
  String get askAi_thinking => 'सोच रहा है…';

  @override
  String askAi_usingTool(String tool) {
    return '$tool देख रहा है…';
  }

  @override
  String askAi_usedTools(String tools) {
    return 'देखी गई जानकारी: $tools';
  }

  @override
  String get askAi_toolStatus => 'प्रगति';

  @override
  String get askAi_toolProject => 'प्रोजेक्ट सेटिंग';

  @override
  String get askAi_toolQuality => 'टीम की गुणवत्ता';

  @override
  String get askAi_toolActivity => 'हाल का काम';

  @override
  String get askAi_toolItems => 'आइटम सूची';

  @override
  String get askAi_q1 => 'यह प्रोजेक्ट कहाँ तक पहुँचा है और आगे क्या करूँ?';

  @override
  String get askAi_q2 => 'क्या किसी क्लास में उदाहरण कम हैं?';

  @override
  String get askAi_q3 => 'पहले क्या रिव्यू करूँ?';

  @override
  String get askAi_q4 => 'टीम के लेबल की गुणवत्ता कैसी है?';

  @override
  String get askAi_truncated => 'जवाब लंबा था, इसलिए कट गया।';

  @override
  String get askAi_keyNeeded =>
      'AI से पूछने के लिए अपनी Anthropic API कुंजी जोड़ें।';

  @override
  String get askAi_saveKey => 'कुंजी सहेजें';

  @override
  String get askAi_errorAuth => 'API कुंजी अस्वीकार हुई। कुंजी जाँचें।';

  @override
  String get askAi_errorNetwork =>
      'Anthropic से कनेक्ट नहीं हो सका। इंटरनेट कनेक्शन जाँचें।';

  @override
  String get askAi_errorBusy =>
      'Anthropic व्यस्त है। थोड़ी देर बाद फिर कोशिश करें।';

  @override
  String get askAi_errorRefusal =>
      'Claude ने इस सवाल का जवाब नहीं दिया। दूसरे तरीके से पूछें।';

  @override
  String askAi_error(String error) {
    return 'जवाब नहीं मिला: $error';
  }

  @override
  String get driveAuto_switch => 'अपने-आप बैकअप';

  @override
  String get driveAuto_switchHint =>
      'Drive कनेक्ट रहने पर नई फ़ाइलें तुरंत अपलोड होती हैं। दूसरे डिवाइस पर खोलने पर गायब फ़ाइलें डाउनलोड करने को कहा जाता है।';

  @override
  String driveAuto_uploading(int done, int total) {
    return 'Drive पर अपलोड हो रहा है $done/$total';
  }

  @override
  String driveAuto_downloading(int done, int total) {
    return 'Drive से डाउनलोड हो रहा है $done/$total';
  }

  @override
  String get driveAuto_failed => 'Drive सिंक नहीं हो सका।';

  @override
  String driveAuto_missingHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इस डिवाइस पर $count फ़ाइलें नहीं हैं।',
      one: 'इस डिवाइस पर 1 फ़ाइल नहीं है।',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_download => 'Drive से डाउनलोड करें';

  @override
  String driveAuto_notUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलें अभी Drive पर नहीं हैं।',
      one: '1 फ़ाइल अभी Drive पर नहीं है।',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_connectUpload => 'कनेक्ट करके अपलोड करें';

  @override
  String get myPage_title => 'मेरा पेज';

  @override
  String get myPage_work => 'मेरा काम';

  @override
  String get myPage_noWork => 'इस डिवाइस पर अभी कोई काम दर्ज नहीं है।';

  @override
  String get myPage_last7 => 'पिछले 7 दिन';

  @override
  String get myPage_last30 => 'पिछले 30 दिन';

  @override
  String get myPage_activeDays => 'काम वाले दिन (30 दिन)';

  @override
  String myPage_breakdown(int labels, int reviews, int ai) {
    return 'पिछले 30 दिन: लेबल $labels, रिव्यू $reviews, AI और एजेंट $ai';
  }

  @override
  String myPage_lastWork(String when) {
    return 'आख़िरी काम $when';
  }

  @override
  String get myPage_workHint =>
      'इस डिवाइस पर रखे काम के इतिहास से गिना जाता है।';

  @override
  String get myPage_twoWeeksAgo => '2 हफ़्ते पहले';

  @override
  String get myPage_today => 'आज';

  @override
  String myPage_projects(int count) {
    return 'मेरे प्रोजेक्ट ($count)';
  }

  @override
  String get myPage_noProjects => 'अभी कोई प्रोजेक्ट नहीं है।';

  @override
  String myPage_progress(int done, int total) {
    return 'लेबल $done/$total';
  }

  @override
  String get myPage_personal => 'निजी';

  @override
  String get myPage_shared => 'साझा';

  @override
  String myPage_myWork(int count) {
    return 'मेरा काम $count (30 दिन)';
  }

  @override
  String get myPage_device => 'यह डिवाइस';

  @override
  String myPage_deviceCounts(int projects, int items) {
    return '$projects प्रोजेक्ट, $items आइटम';
  }

  @override
  String myPage_storage(String used, String quota) {
    return 'इस ब्राउज़र में $quota में से $used इस्तेमाल';
  }

  @override
  String get myPage_persisted =>
      'जगह कम होने पर भी ब्राउज़र यह डेटा नहीं मिटाएगा।';

  @override
  String get myPage_notPersisted =>
      'जगह कम होने पर ब्राउज़र यह डेटा मिटा सकता है। कॉपी रखने के लिए क्लाउड सिंक चालू करें।';

  @override
  String get myPage_deviceHint =>
      'डेटा फ़ाइलें (इमेज, टेक्स्ट आदि) Google Drive में बैकअप न करने पर सिर्फ़ इस डिवाइस पर रहती हैं।';

  @override
  String get myPage_persist => 'ब्राउज़र से डेटा रखने को कहें';

  @override
  String get myPage_persistDenied =>
      'इस बार ब्राउज़र ने अनुमति नहीं दी। ब्राउज़र साइट के इस्तेमाल के आधार पर तय करता है।';

  @override
  String get clearDevice_title => 'यह डिवाइस खाली करें';

  @override
  String get clearDevice_confirm =>
      'पहले सभी बदलाव अपलोड होंगे, फिर इस डिवाइस के प्रोजेक्ट, लेबल और डेटा फ़ाइलें हटाकर प्रोजेक्ट और लेबल क्लाउड से दोबारा लिए जाएँगे। जो डेटा फ़ाइलें Google Drive में नहीं हैं, उन्हें फिर से चुनना होगा।';

  @override
  String get clearDevice_action => 'खाली करें';

  @override
  String get clearDevice_done =>
      'यह डिवाइस खाली करके आपके प्रोजेक्ट दोबारा ले लिए गए।';

  @override
  String get clearDevice_failed =>
      'बदलाव अपलोड नहीं हो सके, इसलिए कुछ नहीं हटाया गया।';

  @override
  String get clearDevice_hint =>
      'जगह खाली करता है। प्रोजेक्ट और लेबल क्लाउड से वापस आते हैं।';

  @override
  String get askAi_toolHowTo => 'उपयोग गाइड';

  @override
  String get askAi_q5 => 'इस प्रोजेक्ट को YOLO में कैसे एक्सपोर्ट करूँ?';

  @override
  String get feedback_menu => 'राय या अनुरोध भेजें';

  @override
  String get feedback_title => 'राय और अनुरोध';

  @override
  String get feedback_intro =>
      'बताइए आपको क्या चाहिए या क्या असुविधाजनक लगा। डेवलपर हर संदेश पढ़ता है।';

  @override
  String get feedback_kindFeature => 'फ़ीचर';

  @override
  String get feedback_kindProblem => 'समस्या';

  @override
  String get feedback_kindOther => 'अन्य';

  @override
  String get feedback_hint =>
      'क्या मदद करेगा? जैसे: \"डेस्कटॉप ऐप से भी डेटा फ़ाइलें Google Drive में रखना चाहता हूँ।\"';

  @override
  String get feedback_privacy =>
      'जवाब देने के लिए खाते का ईमेल, डिवाइस का प्रकार और ऐप की भाषा साथ भेजी जाती है। दूसरे उपयोगकर्ता इसे नहीं देखते।';

  @override
  String get feedback_send => 'भेजें';

  @override
  String get feedback_sent => 'धन्यवाद! आपका संदेश भेज दिया गया।';

  @override
  String get feedback_failed =>
      'भेजा नहीं जा सका। कनेक्शन जाँचकर फिर कोशिश करें।';

  @override
  String get feedback_signInNeeded =>
      'ऐप से भेजने के लिए साइन इन करें, ताकि हम जवाब दे सकें।';

  @override
  String get feedback_github => 'इसके बजाय GitHub पर लिखें';

  @override
  String get feedback_githubPublic =>
      'GitHub issues सार्वजनिक होते हैं: निजी जानकारी या डेटा न लिखें।';

  @override
  String get feedback_none => 'अभी कोई संदेश नहीं।';

  @override
  String get feedback_adminSection => 'राय और अनुरोध';

  @override
  String get feedback_wantDesktopDrive => 'डेस्कटॉप ऐप में भी चाहिए';

  @override
  String get feedback_desktopDriveText =>
      'मैं डेस्कटॉप ऐप से भी डेटा फ़ाइलें Google Drive में रखना चाहता हूँ।';

  @override
  String askAi_actApprove(Object count) {
    return '$count आइटम को स्वीकृत चिह्नित करें';
  }

  @override
  String askAi_actNeedsFix(Object count) {
    return '$count आइटम को सुधार ज़रूरी के रूप में लौटाएँ';
  }

  @override
  String askAi_actClear(Object count) {
    return '$count आइटम के समीक्षा चिह्न हटाएँ';
  }

  @override
  String askAi_actOpen(Object name) {
    return 'लेबलिंग स्क्रीन पर खोलें: $name';
  }

  @override
  String get askAi_actAutoLabel =>
      'बिना लेबल वाले आइटम के लिए AI ऑटो-लेबलिंग खोलें';

  @override
  String askAi_actNote(Object note) {
    return 'नोट: $note';
  }

  @override
  String askAi_actMore(Object count) {
    return 'और $count';
  }

  @override
  String askAi_actSkipped(Object count) {
    return '$count आइटम छोड़ दिए गए (नहीं मिले, अभी लेबल नहीं, या पहले से चिह्नित)।';
  }

  @override
  String get askAi_actRun => 'चलाएँ';

  @override
  String get askAi_actOpenButton => 'खोलें';

  @override
  String get askAi_actDismiss => 'अभी नहीं';

  @override
  String get askAi_actDone => 'हो गया।';

  @override
  String get askAi_actDismissed => 'नहीं चलाया।';

  @override
  String get askAi_actFailed =>
      'नहीं चल सका। समीक्षा और आँकड़े पेज से फिर कोशिश करें।';

  @override
  String get askAi_toolPropose => 'सुझाव';

  @override
  String get projectTile_askAiHint =>
      'प्रगति, गुणवत्ता और इस्तेमाल के बारे में पूछें';

  @override
  String get feedback_respond => 'स्थिति और जवाब';

  @override
  String get feedback_delete => 'हटाएँ';

  @override
  String get feedback_statusReceived => 'मिला';

  @override
  String get feedback_statusReviewing => 'समीक्षा में';

  @override
  String get feedback_statusPlanned => 'योजना में';

  @override
  String get feedback_statusDone => 'पूरा';

  @override
  String get feedback_statusDeclined => 'योजना में नहीं';

  @override
  String get feedback_replyHint =>
      'भेजने वाले को दिखने वाला एक पंक्ति का जवाब (वैकल्पिक)';

  @override
  String get feedback_replyVisible =>
      'जवाब भेजने वाले के मेरा पेज पर दिखता है। आपका ईमेल नहीं दिखता।';

  @override
  String get feedback_replySave => 'सहेजें';

  @override
  String get feedback_requestThis => 'मुझे यह चाहिए';

  @override
  String get feedback_mineTitle => 'मेरी राय';

  @override
  String get feedback_mineSend => 'राय भेजें';

  @override
  String get feedback_mineEmpty =>
      'आपने अभी तक कोई राय नहीं भेजी है। जो असुविधाजनक लगे या जो सुविधा चाहिए, बताएँ।';

  @override
  String get feedback_mineIntro => 'आपकी भेजी राय और उसकी स्थिति।';

  @override
  String feedback_mineReply(Object reply) {
    return 'जवाब: $reply';
  }

  @override
  String get feedback_wantFormat => 'मुझे दूसरे फ़ाइल प्रकार चाहिए';

  @override
  String feedback_dataFormatText(Object kind) {
    return 'मैं $kind में ये फ़ाइलें जोड़ना चाहता/चाहती हूँ: ';
  }

  @override
  String get feedback_noFormat => 'आपका फ़ॉर्मैट नहीं दिख रहा?';

  @override
  String get feedback_exportFormatText =>
      'मैं इस फ़ॉर्मैट में एक्सपोर्ट करना चाहता/चाहती हूँ: ';

  @override
  String get feedback_importFormatText =>
      'मैं इस फ़ॉर्मैट के अनुमान इम्पोर्ट करना चाहता/चाहती हूँ: ';

  @override
  String get feedback_wantMode => 'आपकी ज़रूरत की लेबलिंग नहीं दिख रही?';

  @override
  String get feedback_labelingModeText =>
      'मैं इस तरह की लेबलिंग करना चाहता/चाहती हूँ: ';

  @override
  String get askAi_actRequest => 'सुविधा अनुरोध भेजें';

  @override
  String get feedback_wait =>
      'कृपया दोबारा भेजने से पहले थोड़ा रुकें (एक मिनट में एक बार)।';

  @override
  String get feedback_duplicate => 'यह राय हमें पहले ही मिल चुकी है। धन्यवाद!';

  @override
  String get feedback_guestNote =>
      'आप बिना साइन इन किए भेज सकते हैं। जवाब इस डिवाइस के मेरा पेज में \"मेरी राय\" में दिखेंगे।';

  @override
  String get feedback_report => 'बताएँ';

  @override
  String feedback_errorText(Object message) {
    return 'यह गड़बड़ी हुई: $message';
  }

  @override
  String agentProposal_title(Object count) {
    return 'एजेंट के सुझाव ($count बाकी)';
  }

  @override
  String timeSpan_formatColumn(String column, int total) {
    return '$total कॉलम में से केवल $column कॉलम दिखाया गया है';
  }

  @override
  String timeSpan_columnNth(int n) {
    return '$nवें';
  }

  @override
  String get timeSpan_formatIndex => 'समय या क्रमांक जैसा कॉलम छोड़ा गया';

  @override
  String timeSpan_formatSkipped(int count) {
    return '$count खाली या गैर-संख्या सेल छोड़े गए';
  }

  @override
  String timeSpan_formatRagged(int count) {
    return '$count पंक्तियों में सेल की संख्या अलग है';
  }

  @override
  String get nav_guide => 'गाइड';

  @override
  String get nav_feedback => 'राय';

  @override
  String get nav_admin => 'संचालक';

  @override
  String get nav_label => 'मुख्य मेनू';

  @override
  String get projectTile_notStarted => 'शुरू नहीं';

  @override
  String projectTile_members(int count) {
    return '$count सदस्य';
  }

  @override
  String get nav_agent => 'PC एजेंट';

  @override
  String get projectList_newMenu => 'प्रोजेक्ट जोड़ने के और तरीके';

  @override
  String get projectList_createNew => 'नया बनाएँ';

  @override
  String get nav_todo => 'करने को';

  @override
  String get nav_activity => 'गतिविधि';

  @override
  String get todo_attention => 'ध्यान दें';

  @override
  String get todo_continue => 'जहाँ छोड़ा था वहीं से';

  @override
  String todo_conflicts(int count) {
    return '$count लेबल टकराव';
  }

  @override
  String todo_warnings(int count) {
    return '$count आइटम पर चेतावनी';
  }

  @override
  String get todo_setup => 'सहयोग सेटअप पूरा करें';

  @override
  String get todo_empty => 'अभी करने को कुछ नहीं है।';

  @override
  String get todo_emptyHint =>
      'जिन प्रोजेक्ट पर आपने लेबलिंग शुरू की है, वे यहाँ दिखेंगे ताकि आप आगे जारी रख सकें।';

  @override
  String get activityFeed_hint => 'सभी प्रोजेक्ट का हाल का काम';

  @override
  String todo_remaining(int count) {
    return '$count बाकी';
  }

  @override
  String get todo_resume => 'जारी रखें';

  @override
  String get todo_recent => 'हाल की गतिविधि';

  @override
  String get todo_seeAll => 'सब देखें';

  @override
  String get todo_allClear => 'जाँचने को कुछ नहीं है।';

  @override
  String get todo_noContinue =>
      'जिन प्रोजेक्ट पर लेबलिंग शुरू करेंगे, वे यहाँ दिखेंगे।';

  @override
  String get todo_goProjects => 'प्रोजेक्ट पर जाएँ';

  @override
  String get nav_models => 'मॉडल';

  @override
  String get hub_title => 'AI मॉडल';

  @override
  String get hub_intro =>
      'लेबलिंग में मदद करने वाला AI जोड़ें और उसे प्रोजेक्ट पर लागू करें।';

  @override
  String get hub_connected => 'जुड़ा हुआ AI';

  @override
  String get hub_claudeTitle => 'Claude (Anthropic API)';

  @override
  String get hub_claudeDesc =>
      'इमेज और टेक्स्ट देखकर लेबल सुझाता है। आपकी API कुंजी से इसी डिवाइस से सीधे चलता है।';

  @override
  String get hub_keySet => 'कुंजी जोड़ें';

  @override
  String get hub_keyChange => 'कुंजी बदलें';

  @override
  String get hub_agentTitle => 'PC एजेंट (MCP)';

  @override
  String get hub_agentDesc =>
      'आप जो एजेंट पहले से इस्तेमाल करते हैं (Claude Desktop, Cursor आदि) वह डेटा देखकर लेबल सुझाए।';

  @override
  String get hub_agentOpen => 'कनेक्शन सेटिंग';

  @override
  String get hub_importTitle => 'अपने मॉडल की भविष्यवाणियाँ';

  @override
  String get hub_importDesc =>
      'खुद चलाए मॉडल के नतीजे (COCO, YOLO, JSON आदि) लाएँ और समीक्षा स्क्रीन पर जाँचें।';

  @override
  String get hub_pickProject => 'प्रोजेक्ट चुनें';

  @override
  String get hub_apply => 'प्रोजेक्ट पर लागू करें';

  @override
  String get hub_importPredictions => 'भविष्यवाणियाँ लाएँ';

  @override
  String get hub_unsupportedMode =>
      'इस प्रकार के लिए अभी AI ऑटो-लेबलिंग उपलब्ध नहीं है';

  @override
  String get hub_noProjects => 'प्रोजेक्ट बनाएँ, फिर यहाँ AI लागू करें।';

  @override
  String get hub_statusReady => 'तैयार';

  @override
  String get hub_statusNeedsKey => 'कुंजी चाहिए';

  @override
  String get hub_statusOff => 'जुड़ा नहीं';

  @override
  String get hub_statusUnsupported => 'केवल कंप्यूटर पर';

  @override
  String get local_title => 'ओपन मॉडल';

  @override
  String get local_intro =>
      'Apache/MIT मॉडल जो इसी ब्राउज़र में डाउनलोड होते हैं। आपकी फ़ाइलें डिवाइस से बाहर नहीं जातीं।';

  @override
  String get local_runsHere =>
      'यह इसी डिवाइस पर चलता है और आपकी फ़ाइलें कहीं नहीं भेजता। पहली बार मॉडल डाउनलोड होने में समय लगता है।';

  @override
  String get local_taskClassify => 'वर्गीकरण';

  @override
  String get local_taskDetect => 'बॉक्स';

  @override
  String get local_taskCoco => 'बॉक्स, 80 वस्तुएँ';

  @override
  String get local_descClassify =>
      'बिना ट्रेनिंग, सिर्फ़ क्लास नामों से इमेज वर्गीकृत करता है।';

  @override
  String get local_descDetect =>
      'क्लास नामों से वस्तुएँ ढूँढकर बॉक्स बनाता है।';

  @override
  String get local_descCoco =>
      '80 आम वस्तुएँ (person, car, dog…) ढूँढता है। क्लास नाम अंग्रेज़ी में रखें।';

  @override
  String local_sizeApprox(int mb) {
    return 'लगभग $mb MB';
  }

  @override
  String local_size(int mb) {
    return '$mb MB';
  }

  @override
  String get local_download => 'डाउनलोड';

  @override
  String get local_remove => 'हटाएँ';

  @override
  String local_downloading(int pct) {
    return 'डाउनलोड हो रहा है $pct%';
  }

  @override
  String get local_ready => 'डाउनलोड हुआ';

  @override
  String get local_failed => 'डाउनलोड नहीं हुआ';

  @override
  String get local_webOnly => 'वेब ऐप (Chrome, Edge) में उपलब्ध।';

  @override
  String get local_desktopHint =>
      'वहाँ पहले AI से लेबल करवाएँ; लेबल इस ऐप और फ़ोन में सिंक होंगे, और Drive बैकअप से फ़ाइलें भी आएँगी।';

  @override
  String get segmentation_toolSmart => 'AI चयन';

  @override
  String get segmentation_smartHint =>
      'वस्तु पर टैप करें, AI उसका क्षेत्र रंग देगा। सुधारने के लिए और बिंदु जोड़ें।';

  @override
  String segmentation_smartModel(String model) {
    return '$model (CPU)';
  }

  @override
  String get segmentation_smartBusy => 'क्षेत्र ढूँढ रहे हैं…';

  @override
  String segmentation_smartFailed(String error) {
    return 'AI चयन विफल: $error';
  }

  @override
  String get local_taskSegment => 'क्षेत्र';

  @override
  String get local_descSegment =>
      'AI चयन टूल के लिए: वस्तु पर टैप करें, क्षेत्र मिल जाएगा।';

  @override
  String get segmentation_smartAdd => 'जोड़ें';

  @override
  String get segmentation_smartSubtract => 'घटाएँ';

  @override
  String segmentation_smartPoints(int count) {
    return '$count बिंदु';
  }

  @override
  String get segmentation_smartDone => 'पूरा';

  @override
  String get segmentation_smartCancel => 'रद्द करें';

  @override
  String segmentation_smartModelGpu(String model) {
    return '$model (GPU)';
  }

  @override
  String get shortcut_smartSubtract => 'AI चयन: हिस्सा घटाएँ';

  @override
  String get key_click => 'क्लिक';

  @override
  String get local_gpuTitle => 'GPU त्वरण (WebGPU)';

  @override
  String get local_gpuDesc =>
      'तेज़, पर डाउनलोड लगभग 4 गुना बड़ा। विफल होने पर CPU पर चलता है।';

  @override
  String get local_gpuUnavailable =>
      'यह ब्राउज़र समर्थित नहीं; CPU पर चलता है।';

  @override
  String get local_gpuPhone => 'फ़ोन पर डिफ़ॉल्ट रूप से बंद।';

  @override
  String get local_deviceTitle => 'यह डिवाइस:';

  @override
  String local_deviceGpu(String name) {
    return 'GPU $name';
  }

  @override
  String local_deviceMemory(String gb) {
    return '$gb GB मेमोरी';
  }

  @override
  String local_deviceFree(String size) {
    return '$size खाली';
  }

  @override
  String get local_fitOk => 'इस डिवाइस पर चलना चाहिए';

  @override
  String get local_fitHard => 'यहाँ भारी पड़ सकता है';

  @override
  String get local_whyNoSpace => 'जगह कम है';

  @override
  String get local_whyLowSpace => 'जगह कम पड़ सकती है';

  @override
  String get local_whyLowMemory => 'मेमोरी कम पड़ सकती है';

  @override
  String get local_whyPhone => 'फ़ोन के लिए भारी हो सकता है';

  @override
  String get local_whySlowCpu => 'GPU के बिना धीमा हो सकता है';

  @override
  String get local_test => 'टेस्ट रन';

  @override
  String get local_testRunning => 'टेस्ट चल रहा है…';

  @override
  String local_testOk(String sec, String device) {
    return 'टेस्ट पास, $sec सेकंड, $device';
  }

  @override
  String local_testFailed(String error) {
    return 'टेस्ट विफल: $error';
  }

  @override
  String get projectList_statToday => 'आज लेबल किए';

  @override
  String get projectList_statAttention => 'जाँचने हैं';

  @override
  String todo_todayDone(int count) {
    return 'आज $count लेबल किए';
  }

  @override
  String todo_moreActive(int count) {
    return '$count और जारी';
  }

  @override
  String get local_groupClassify => 'हर आइटम का वर्गीकरण';

  @override
  String get local_groupBox => 'बॉक्स';

  @override
  String get local_groupRegion => 'क्षेत्र रंगें, पॉलीगॉन';

  @override
  String local_groupFits(int count) {
    return 'आपके $count प्रोजेक्ट में काम आएगा';
  }

  @override
  String get local_groupNoFit => 'अभी कोई मेल खाता प्रोजेक्ट नहीं';

  @override
  String get local_recommended => 'सुझाया गया';

  @override
  String hub_lastUse(String project, int count, String when) {
    return 'पिछला उपयोग: $project, $count सुझाव, $when';
  }

  @override
  String get configPage_defaultName => 'नया प्रोजेक्ट';

  @override
  String configPage_classExamples(String examples) {
    return 'जैसे: $examples';
  }

  @override
  String get configPage_useExamples => 'ये उदाहरण भरें';

  @override
  String get configPage_needClass =>
      'प्रोजेक्ट बनाने के लिए कम से कम एक क्लास जोड़ें।';

  @override
  String get configPage_noDataTitle => 'बिना डेटा के आगे बढ़ें?';

  @override
  String get configPage_noDataBody =>
      'अभी लेबल करने के लिए कोई फ़ाइल नहीं है। आप बाद में प्रोजेक्ट सेटिंग में जोड़ सकते हैं।';

  @override
  String get configPage_addDataNow => 'डेटा जोड़ें';

  @override
  String get configPage_skipData => 'बाद में जोड़ें';

  @override
  String get projectTile_addData => 'डेटा जोड़ें';

  @override
  String get projectTile_noData => 'अभी डेटा नहीं';

  @override
  String get projectList_trySample => 'नमूने से आज़माएँ';

  @override
  String get projectList_trySampleHint =>
      '9 आकृति चित्र, लगभग एक मिनट। बाद में हटा सकते हैं।';

  @override
  String get sample_name => 'नमूना: आकृतियाँ';

  @override
  String get sample_circle => 'वृत्त';

  @override
  String get sample_square => 'वर्ग';

  @override
  String get sample_triangle => 'त्रिभुज';

  @override
  String get review_changedSinceApproval =>
      'स्वीकृति के बाद लेबल बदल गया। कृपया फिर से समीक्षा करें।';

  @override
  String get review_changedShort => 'स्वीकृति के बाद बदला';

  @override
  String projectTile_approved(int approved) {
    return 'स्वीकृत $approved';
  }

  @override
  String projectTile_changed(int count) {
    return 'मंज़ूरी के बाद बदले $count';
  }

  @override
  String projectList_statApproved(int percent) {
    return 'स्वीकृत ($percent%)';
  }

  @override
  String get submit_action => 'जमा करें';

  @override
  String get submit_title => 'समीक्षा के लिए जमा करें';

  @override
  String get submit_hint =>
      'समीक्षक केवल वही देखते हैं जो आप जमा करते हैं। जमा करने के बाद लेबल बदलें तो फिर से जमा करें।';

  @override
  String get submit_selectAll => 'सभी चुनें';

  @override
  String submit_button(int count) {
    return '$count जमा करें';
  }

  @override
  String get submit_none => 'जमा करने के लिए कुछ नया नहीं है';

  @override
  String submit_done(int count) {
    return '$count जमा किए';
  }

  @override
  String get submit_failed =>
      'जमा नहीं हो सका। कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get submit_warning => 'समस्या है';

  @override
  String get submit_resubmit => 'जमा करने के बाद बदला';

  @override
  String get submit_submitted => 'जमा किया';

  @override
  String get submit_withdraw => 'वापस लें';

  @override
  String get submit_current => 'यह आइटम जमा करें';

  @override
  String get review_submitted => 'जमा किए गए';

  @override
  String review_submittedBy(String name) {
    return '$name ने जमा किया';
  }

  @override
  String get labeling_export => 'निर्यात';

  @override
  String get projectTile_continue => 'जारी रखें';

  @override
  String get activity_trendSoon =>
      'दो दिन का रिकॉर्ड होने पर रुझान रेखा दिखेगी।';

  @override
  String get common_undo => 'पूर्ववत करें';

  @override
  String review_approvedOne(String name) {
    return 'स्वीकृत: $name';
  }

  @override
  String review_approvedMany(int count) {
    return '$count आइटम स्वीकृत';
  }

  @override
  String get review_viewList => 'सूची';

  @override
  String get review_viewGrid => 'ग्रिड';

  @override
  String get review_viewByClass => 'वर्ग के अनुसार';

  @override
  String get review_previewEmpty => 'किसी आइटम को चुनें, वह यहाँ बड़ा दिखेगा';

  @override
  String get review_openInLabeling => 'लेबलिंग में खोलें';

  @override
  String get review_noPreview =>
      'इस आइटम में चित्र नहीं है। डेटा देखने के लिए इसे लेबलिंग में खोलें।';

  @override
  String review_position(int index, int total) {
    return '$total में से $index';
  }

  @override
  String get dispute_compare => 'एक साथ देखें';

  @override
  String get dispute_compareHint =>
      'हर व्यक्ति अलग रंग में। दिखाने या छिपाने के लिए नाम पर टैप करें।';

  @override
  String projectTile_submitted(int count) {
    return '$count जमा';
  }

  @override
  String get projectTile_submittedTip =>
      'समीक्षा के लिए भेजे गए लेबल जिन्हें अभी किसी ने स्वीकृत नहीं किया';

  @override
  String get common_save => 'सहेजें';

  @override
  String get review_noteTitle => 'सुधार नोट';

  @override
  String get review_noteDelete => 'नोट हटाएँ';

  @override
  String get review_reasonClass => 'गलत क्लास';

  @override
  String get review_reasonBounds => 'किनारे सही नहीं';

  @override
  String get review_reasonMissing => 'निशान छूटा';

  @override
  String get review_reasonExtra => 'फालतू निशान';

  @override
  String get review_reasonUnclear => 'तय करना कठिन';

  @override
  String get review_notePeek => 'नोट';

  @override
  String get local_fitNote =>
      'ब्राउज़र से मिली डिवाइस जानकारी (मेमोरी, जगह) पर आधारित अनुमान। पक्का जानने के लिए टेस्ट चलाएँ।';

  @override
  String get review_addNote => 'नोट जोड़ें';

  @override
  String get review_editNote => 'नोट बदलें';

  @override
  String get firstSteps_title => 'शुरुआत करें';

  @override
  String get firstSteps_body =>
      'ये चार चरण एक बार आज़माएँ, पूरा तरीका समझ आ जाएगा।';

  @override
  String get firstSteps_create => 'प्रोजेक्ट बनाएँ';

  @override
  String get firstSteps_label => 'लेबल लगाएँ';

  @override
  String get firstSteps_review => 'लेबल जाँचें';

  @override
  String get firstSteps_export => 'एक्सपोर्ट करें';

  @override
  String get firstSteps_go => 'आज़माएँ';

  @override
  String get firstSteps_allDone =>
      'आपने सभी चरण आज़मा लिए। अब अपने डेटा से शुरू करें।';

  @override
  String get firstSteps_showOnList => 'प्रोजेक्ट सूची में फिर दिखाएँ';

  @override
  String get tip_review =>
      'यहाँ आप लेबल स्वीकृत करते हैं या सुधार के लिए चिह्नित करते हैं। पहली बार? पहले तरीका देख लें।';

  @override
  String get tip_project =>
      'डेटा जोड़ें, फिर लगाने वाले नाम (क्लास) तय करें, और लेबलिंग शुरू करें। पहला प्रोजेक्ट? पहले तरीका देख लें।';

  @override
  String get firstSteps_createHint => 'डेटा और नाम एक साथ रखें';

  @override
  String get firstSteps_labelHint => 'हर आइटम के लिए सही नाम चुनें';

  @override
  String get firstSteps_reviewHint =>
      'सही को स्वीकृत करें, गलत को चिह्नित करें';

  @override
  String get firstSteps_exportHint =>
      'ट्रेनिंग के लिए फ़ाइलें लें (COCO, YOLO…)';

  @override
  String get projectList_orOwnData => 'या अपने डेटा से शुरू करें';

  @override
  String get data_pickFolder => 'फ़ोल्डर चुनें';

  @override
  String get data_pickFiles => 'फ़ाइलें चुनें';

  @override
  String get data_moreSources => 'कहीं और से';

  @override
  String get data_dropTitle => 'फ़ोल्डर या फ़ाइलें यहाँ खींचकर छोड़ें';

  @override
  String get data_addTitle => 'लेबल करने वाला डेटा जोड़ें';

  @override
  String get data_sourceBodyFolder =>
      'फ़ोल्डर बिना कॉपी किए वहीं से पढ़ा जाता है। चुनी गई फ़ाइलें इसी ब्राउज़र में रहती हैं। ZIP भी चलेगा।';

  @override
  String get data_sourceBodyFiles =>
      'चुनी गई फ़ाइलें इसी ब्राउज़र में रहती हैं। ZIP भी चलेगा।';

  @override
  String get data_dropMore =>
      'और जोड़ने के लिए इस पेज पर कहीं भी खींचकर छोड़ें।';

  @override
  String data_classesFoundFolders(int count) {
    return 'फ़ोल्डर नामों में $count क्लास सुझाव मिले।';
  }

  @override
  String data_classesFoundFiles(int count) {
    return 'फ़ाइल नामों में $count क्लास सुझाव मिले।';
  }

  @override
  String data_classesAdded(int count) {
    return 'नामों से मिली $count क्लास जोड़ दी गईं। अगले चरण में बदल सकते हैं।';
  }

  @override
  String get data_useAsClasses => 'क्लास बनाएँ';

  @override
  String quick_ready(int count, int classes) {
    return '$count आइटम और फ़ोल्डर नामों से मिली $classes क्लास जोड़ दी गईं। जाँचें और बनाएँ दबाएँ। नाम और लेबलिंग प्रकार चरण 1 में बदल सकते हैं।';
  }

  @override
  String quick_readyNoClass(int count) {
    return '$count आइटम जोड़ दिए गए। लगाने वाली क्लास (नाम) तय करें और बनाएँ दबाएँ।';
  }

  @override
  String get projectList_quickFolder => 'फ़ोल्डर से शुरू करें';

  @override
  String get projectList_quickFiles => 'फ़ाइलों से शुरू करें';

  @override
  String get projectList_quickHint =>
      'फ़ोल्डर का नाम प्रोजेक्ट का नाम और सब-फ़ोल्डर के नाम क्लास बन जाते हैं। इस पेज पर फ़ोल्डर खींचकर भी छोड़ सकते हैं।';

  @override
  String get projectList_dropToStart => 'छोड़ते ही नया प्रोजेक्ट शुरू होगा';

  @override
  String get class_rename => 'क्लास का नाम बदलें';

  @override
  String class_renamedLabels(int count) {
    return '$count लेबल में भी नाम बदल दिया।';
  }

  @override
  String class_deleteTitle(String name) {
    return 'क्लास \"$name\" हटाएँ?';
  }

  @override
  String class_deleteInUse(int count) {
    return '$count लेबल इस क्लास का उपयोग करते हैं। वे बने रहेंगे, पर उनका नाम क्लास सूची में नहीं होगा। केवल नाम बदलना हो तो हटाने के बजाय नाम बदलें।';
  }

  @override
  String data_showFiles(int count) {
    return 'फ़ाइलें दिखाएँ ($count)';
  }

  @override
  String get ai_examplesTitle => 'इंसानों के लेबल से सीखें';

  @override
  String ai_examplesOn(int count) {
    return 'लोगों के बनाए $count लेबल उदाहरण के रूप में साथ भेजता है, ताकि AI इस प्रोजेक्ट के नियम माने। हर अनुरोध बड़ा होता है, पर दूसरे आइटम से उदाहरण कैश हो जाते हैं और खर्च घटता है।';
  }

  @override
  String ai_examplesLocal(int count) {
    return 'लोगों के बनाए $count लेबल से सीखता है कि इस प्रोजेक्ट में हर क्लास कैसी दिखती है।';
  }

  @override
  String get ai_examplesNone =>
      'अभी तक लोगों के बनाए या मंज़ूर किए लेबल नहीं हैं। कुछ आइटम लेबल करने के बाद AI उन्हें उदाहरण के रूप में इस्तेमाल करेगा।';

  @override
  String get ai_examplesNeedAll =>
      'इस मॉडल के साथ उदाहरण इस्तेमाल करने के लिए हर क्लास का कम से कम एक आइटम लेबल करें।';

  @override
  String ai_checkButton(int count) {
    return 'पहले $count इंसानी लेबल पर आज़माएँ';
  }

  @override
  String get ai_checkHint =>
      'जो लेबल उदाहरण में नहीं हैं उन पर AI चलाकर तुलना करता है। कुछ भी सेव नहीं होता।';

  @override
  String get ai_checkRunning => 'इंसानी लेबल से तुलना हो रही है';

  @override
  String ai_checkResult(int agreed, int total) {
    return '$total इंसानी लेबल में से $agreed मेल खाए।';
  }

  @override
  String ai_checkFailed(int count) {
    return '$count की जाँच नहीं हो सकी।';
  }

  @override
  String ai_examplesThreshold(int count) {
    return 'लोगों के लेबल किए $count आइटम पर मॉडल पहले चलाकर, हर क्लास के लिए बॉक्स रखने का न्यूनतम स्कोर तय करता है।';
  }

  @override
  String ai_scopeAiDrafts(int count) {
    return 'बिना जाँचे AI ड्राफ़्ट दोबारा करें ($count)';
  }

  @override
  String get ai_scopeAllHint =>
      'लोगों के बनाए या सुधारे लेबल भी AI के जवाब से बदल जाते हैं।';

  @override
  String get ai_overwriteTitle => 'इंसानी लेबल बदलें?';

  @override
  String ai_overwriteBody(int count) {
    return 'लोगों के बनाए या सुधारे $count लेबल AI के जवाब से बदल जाएँगे। बाद में इसे पूर्ववत कर सकते हैं।';
  }

  @override
  String get ai_overwriteConfirm => 'बदलें';

  @override
  String get ai_undo => 'यह AI ड्राफ़्ट पूर्ववत करें';

  @override
  String ai_undone(int count) {
    return '$count आइटम AI ड्राफ़्ट से पहले जैसे कर दिए।';
  }

  @override
  String ai_undoKept(int count) {
    return '$count को वैसा ही छोड़ा क्योंकि बाद में किसी ने उन्हें बदला या मंज़ूर किया।';
  }

  @override
  String get labeling_aiDraftBodyWorker =>
      'सही है तो वैसा ही छोड़ें, गलत है तो सुधारें। जमा करने के बाद समीक्षक मंज़ूर करेगा।';

  @override
  String get labeling_aiNext => 'अगला';

  @override
  String get ai_reviewNow => 'अभी जाँचें';

  @override
  String get review_discardDrafts => 'दिख रहे AI ड्राफ़्ट हटाएँ';

  @override
  String review_discardDraftsConfirm(int count) {
    return 'जिन $count AI ड्राफ़्ट को किसी ने नहीं बदला, उनके लेबल हटाएँ? लोगों के सुधारे ड्राफ़्ट बने रहेंगे।';
  }

  @override
  String get review_discard => 'हटाएँ';

  @override
  String review_discarded(int count) {
    return '$count AI ड्राफ़्ट हटा दिए।';
  }

  @override
  String get submit_aiDraft => 'AI ड्राफ़्ट जैसा है (अभी नहीं देखा)';

  @override
  String get stage_empty => 'खाली';

  @override
  String get stage_aiDraft => 'AI ड्राफ़्ट';

  @override
  String get stage_labeled => 'लेबल किया';

  @override
  String get stage_submitted => 'जमा किया';

  @override
  String get stage_needsFix => 'सुधार ज़रूरी';

  @override
  String get stage_approved => 'स्वीकृत';

  @override
  String get stage_changed => 'स्वीकृति के बाद बदला';

  @override
  String get labeling_changedTitle => 'यह लेबल स्वीकृति के बाद बदला गया है';

  @override
  String get labeling_changedBody =>
      'ऐसे ही छोड़ने पर समीक्षक इसे फिर से जांचेंगे।';

  @override
  String get review_sortLowConfidence => 'कम भरोसे वाले पहले';

  @override
  String review_confidence(int percent) {
    return 'भरोसा $percent%';
  }

  @override
  String get review_noScore => 'कोई स्कोर नहीं';

  @override
  String get labeling_needsFixTitle => 'समीक्षक ने सुधार मांगा है';

  @override
  String get labeling_needsFixBody =>
      'लेबल ठीक करें, फिर समीक्षक इसे दोबारा जांचेंगे।';

  @override
  String get labeling_needsFixSubmit =>
      'लेबल ठीक करके इसे समीक्षा के लिए फिर से जमा करें।';

  @override
  String get labeling_fixedTitle => 'ठीक किया, समीक्षक का इंतज़ार है';

  @override
  String get labeling_fixedBody =>
      'समीक्षक के स्वीकार करते ही यह पूरा हो जाएगा।';

  @override
  String get labeling_fixedSubmit =>
      'इसे फिर से जमा करें ताकि समीक्षक स्वीकार कर सकें।';

  @override
  String get review_fixedSinceFlag => 'अनुरोध के बाद ठीक किया';

  @override
  String export_unreviewedWarn(int ai, int fix) {
    return 'बिना जांचे $ai AI ड्राफ़्ट और सुधार ज़रूरी $fix आइटम भी शामिल होंगे।';
  }

  @override
  String get cycle_review => 'समीक्षा';

  @override
  String get cycle_byHand => 'खुद लेबल करें';

  @override
  String get cycle_fixAgain => 'ठीक करके फिर भेजें';

  @override
  String get cycle_changed => 'स्वीकृति के बाद बदलने पर फिर समीक्षा';

  @override
  String get guide_cycle_t => 'लेबलिंग से स्वीकृति तक';

  @override
  String get guide_cycle_b =>
      'सुधार के लिए लौटा आइटम ठीक करने पर फिर समीक्षा में जाता है। स्वीकृत लेबल बदलने पर फिर समीक्षा होती है।';

  @override
  String get firstSteps_cycle => 'प्रवाह देखें';

  @override
  String get flow_kind => 'नाम और प्रकार';

  @override
  String get flow_data => 'डेटा';

  @override
  String get flow_classes => 'क्लास';

  @override
  String get flow_labeling => 'लेबलिंग';

  @override
  String get flow_suggest => 'नामों से सुझाव';

  @override
  String get flow_invite => 'आमंत्रण लिंक';

  @override
  String get flow_submit => 'जमा करें';

  @override
  String get flow_readOnly => 'केवल पढ़ना';

  @override
  String get flow_agent => 'PC एजेंट';

  @override
  String get flow_import => 'अनुमान लाएं';

  @override
  String get flow_examples => 'मानव उदाहरण';

  @override
  String get flow_checkFix => 'जांचें या सुधारें';

  @override
  String get guide_pc0_t => 'प्रोजेक्ट एक नज़र में';

  @override
  String get guide_pc0_b =>
      'बनाएं, लेबल करें, समीक्षा करें और एक्सपोर्ट करें। पहले डेटा जोड़ें तो फ़ाइल नामों से क्लास के सुझाव मिलते हैं।';

  @override
  String get guide_cb0_t => 'साथ काम एक नज़र में';

  @override
  String get guide_cb0_b =>
      'मालिक लिंक से सदस्यों को बुलाते हैं। संपादक जो जमा करते हैं, समीक्षक उसे स्वीकार करते हैं या लौटाते हैं।';

  @override
  String get guide_ai0_t => 'AI ड्राफ़्ट एक नज़र में';

  @override
  String get guide_ai0_b =>
      'किसी भी तरीके से चलाएं, नतीजे AI ड्राफ़्ट बनकर आते हैं। कोई व्यक्ति जांचे या सुधारे तो वे लेबल बनते हैं। कुछ मानव लेबल उदाहरण के रूप में देने से AI बेहतर मेल खाता है।';

  @override
  String get guide_title_ai => 'AI ड्राफ़्ट का उपयोग';
}
