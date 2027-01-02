// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get app_title => 'Zae-Labeler：データラベリングアプリ';

  @override
  String get common_ok => 'OK';

  @override
  String get common_cancel => 'キャンセル';

  @override
  String get common_error => 'エラー';

  @override
  String get common_warning => '警告';

  @override
  String get common_loading => '読み込み中';

  @override
  String get common_success => '成功';

  @override
  String get splashPage_start => 'クリックして開始';

  @override
  String get splashPage_error => 'このメールアドレスは登録済みです。別の認証方法をお試しください。';

  @override
  String get splashPage_google => 'Googleでログイン';

  @override
  String get splashPage_github => 'GitHubでログイン';

  @override
  String get splashPage_guest => 'ゲストでログイン';

  @override
  String get splashPage_guest_guide => 'ゲストモード';

  @override
  String get splashPage_guest_message =>
      'ゲストモードでは外部リンク（ナイトリー版）に移動します。\nゲストモードの作業はブラウザに保存され、消える場合があります。\n移動しますか？';

  @override
  String get splashPage_guest_cancel => 'いいえ';

  @override
  String get splashPage_guest_confirm => 'はい';

  @override
  String get projectList_title => 'プロジェクト';

  @override
  String get projectList_empty => 'プロジェクトがありません。プロジェクトを作成してください。';

  @override
  String get appbar_refresh => '更新';

  @override
  String get appbar_language => '言語を選択';

  @override
  String get appbar_project_create => 'プロジェクトを作成';

  @override
  String get appbar_project_import => 'プロジェクトを読み込む';

  @override
  String get projectTile_mode => 'モード';

  @override
  String get projectTile_label => 'ラベリング';

  @override
  String get projectTile_edit => '編集';

  @override
  String get projectTile_download => 'プロジェクトファイルをダウンロード';

  @override
  String get projectTile_delete => '削除';

  @override
  String get projectTile_deleteEnsure => 'このプロジェクトを削除しますか？';

  @override
  String get projectTile_deleteMessage => 'プロジェクトを削除しました';

  @override
  String get configPage_title_create => '新しいプロジェクト';

  @override
  String get configPage_title_edit => 'プロジェクトを編集';

  @override
  String get configPage_project_name => 'プロジェクト名';

  @override
  String get configPage_labeling_mode => 'ラベリングの種類';

  @override
  String get configPage_classes => 'クラス';

  @override
  String get configPage_dataList => 'データ一覧';

  @override
  String get configPage_confirm => '確認';

  @override
  String get progressBar_complete => 'ラベルあり';

  @override
  String get progressBar_incomplete => '未入力';

  @override
  String get progressBar_warning => '警告';

  @override
  String labeling_status_summary(
    Object complete,
    Object warning,
    Object incomplete,
  ) {
    return 'ラベルあり: $complete  |  警告: $warning  |  未入力: $incomplete';
  }

  @override
  String get navigation_prev => '前へ';

  @override
  String get navigation_next => '次へ';

  @override
  String get project_name => 'プロジェクト名';

  @override
  String get labeling_mode => 'ラベリングの種類';

  @override
  String get add_class => 'クラスを追加';

  @override
  String get class_list => 'クラス一覧';

  @override
  String get save_project => 'プロジェクトを保存';

  @override
  String get select_directory => 'フォルダを選択';

  @override
  String get upload_file => 'ファイルをアップロード';

  @override
  String get message_import_project_failed => 'プロジェクトを読み込めませんでした。';

  @override
  String get message_import_project_success => 'プロジェクトを読み込みました。';

  @override
  String get common_retry => '再試行';

  @override
  String get common_add => '追加';

  @override
  String get app_startFailed => 'アプリを起動できませんでした。';

  @override
  String get appbar_theme => 'テーマ';

  @override
  String get appbar_refreshProgress => '進捗を更新';

  @override
  String get theme_system => 'システム';

  @override
  String get theme_light => 'ライト';

  @override
  String get theme_dark => 'ダーク';

  @override
  String get mode_singleClassification => '項目ごとに分類（1つ選択）';

  @override
  String get mode_multiClassification => '項目ごとに分類（複数選択）';

  @override
  String get mode_crossClassification => 'ペアを比較';

  @override
  String get mode_singleClassSegmentation => '領域を塗る（2値）';

  @override
  String get mode_multiClassSegmentation => '領域を塗る（複数クラス）';

  @override
  String projectList_loadFailed(String error) {
    return 'プロジェクトを読み込めませんでした: $error';
  }

  @override
  String projectTile_downloadFailed(String error) {
    return 'ダウンロードに失敗しました: $error';
  }

  @override
  String get configPage_className => 'クラス名';

  @override
  String get configPage_selectFiles => 'ファイルを選択';

  @override
  String get configPage_selectDirectory => 'データフォルダを選択';

  @override
  String get configPage_saving => '保存中…';

  @override
  String get configPage_saveFailed => 'プロジェクトを保存できませんでした。';

  @override
  String configPage_created(String name) {
    return 'プロジェクト「$name」を作成しました。';
  }

  @override
  String configPage_updated(String name) {
    return 'プロジェクト「$name」を更新しました。';
  }

  @override
  String get configPage_nameRequired => 'プロジェクト名を入力してください。';

  @override
  String get labeling_initFailed => 'ラベリング画面を開けませんでした。';

  @override
  String get labeling_noData => 'ラベリングするデータがありません。';

  @override
  String get labeling_crossNeedsTwo => 'ペア分類にはデータが2件以上必要です。';

  @override
  String get labeling_exportZip => 'ラベルをダウンロード（ZIP）';

  @override
  String get labeling_exportDone => 'ラベルを書き出しました。';

  @override
  String labeling_exportFailed(String error) {
    return '書き出しに失敗しました: $error';
  }

  @override
  String labeling_position(String position, String name) {
    return '$position件目、$name';
  }

  @override
  String get segmentation_eraser => '消しゴム';

  @override
  String get segmentation_clear => 'ラベルを消去';

  @override
  String get viewer_noImage => '表示する画像がありません。';

  @override
  String get viewer_noJson => 'JSONが読み込まれていません。';

  @override
  String get viewer_emptyJson => 'このJSONは空です。';

  @override
  String get viewer_unsupported => 'このファイル形式には対応していません。';

  @override
  String get notFound_title => 'ページが見つかりません';

  @override
  String get notFound_message => 'このページは存在しません。\n5秒後にホームへ移動します。';

  @override
  String get notFound_goHome => '今すぐホームへ';

  @override
  String get common_close => '閉じる';

  @override
  String get labeling_classes => 'クラス';

  @override
  String get labeling_autoAdvance => 'ラベル付け後に次へ移動';

  @override
  String get labeling_nextIncomplete => '次の未ラベル';

  @override
  String get labeling_allComplete => 'すべての項目にラベルが付きました。';

  @override
  String get labeling_saving => '保存中…';

  @override
  String get labeling_saved => '保存しました';

  @override
  String get labeling_saveFailed => '保存に失敗しました';

  @override
  String get labeling_shortcuts => 'キーボードショートカット';

  @override
  String get labeling_source => '基準';

  @override
  String get labeling_target => '比較対象';

  @override
  String get shortcut_prevNext => '前 / 次の項目';

  @override
  String get shortcut_firstLast => '最初 / 最後の項目';

  @override
  String get shortcut_nextIncomplete => 'ラベルのない次の項目';

  @override
  String get shortcut_selectClass => 'クラス 1〜9 を選択';

  @override
  String get shortcut_help => 'ショートカットを表示';

  @override
  String get shortcut_zoom => '拡大 / 縮小（ホイールでドラッグして移動）';

  @override
  String get shortcut_eraser => '消しゴムの切り替え';

  @override
  String get shortcut_segTools => 'ブラシ / 塗りつぶし / 輪郭トレース';

  @override
  String get shortcut_edgeClose => '輪郭トレース: 塗りつぶし / キャンセル';

  @override
  String get shortcut_brush => 'ブラシを小さく / 大きく';

  @override
  String get shortcut_undoRedo => '元に戻す / やり直す';

  @override
  String get segmentation_brushSize => 'ブラシのサイズ';

  @override
  String get segmentation_resolution => 'マスクの細かさ（1辺のセル数）';

  @override
  String get segmentation_toolBrush => 'ブラシ';

  @override
  String get segmentation_toolFill => '塗りつぶし';

  @override
  String get segmentation_toolEdge => '輪郭トレース';

  @override
  String get segmentation_fillHint => '点をクリックすると、つながった似たセルに塗りが広がります。';

  @override
  String get segmentation_fillByColor => '画像の色';

  @override
  String get segmentation_fillByMask => '塗った範囲';

  @override
  String get segmentation_tolerance => '色の許容範囲';

  @override
  String get segmentation_edgeHint =>
      '物体の輪郭に沿って点をクリックすると、線が輪郭に吸着します。最初の点をクリックするかEnterで内側を塗りつぶします。Backspaceで最後の点を削除、Escでキャンセルします。';

  @override
  String get segmentation_edgeClose => '輪郭を塗りつぶす';

  @override
  String get segmentation_opacity => 'マスクの不透明度';

  @override
  String get segmentation_undo => '元に戻す';

  @override
  String get segmentation_redo => 'やり直す';

  @override
  String get segmentation_clearConfirm => 'この項目のラベルをすべて消去しますか？';

  @override
  String get projectList_new => '新しいプロジェクト';

  @override
  String get projectList_search => 'プロジェクトを検索';

  @override
  String get projectList_sort => '並べ替え';

  @override
  String get sort_default => '標準の順序';

  @override
  String get sort_name => '名前';

  @override
  String projectList_noMatch(String query) {
    return '「$query」に一致するプロジェクトはありません。';
  }

  @override
  String get projectList_emptyTitle => 'まだプロジェクトがありません';

  @override
  String get projectList_emptyBody =>
      'プロジェクトは、ラベルを付けたい画像やテキストと、付ける名前をまとめたものです。初めてならサンプルから試してください。';

  @override
  String projectTile_dataCount(int count) {
    return '$count件';
  }

  @override
  String projectTile_classCount(int count) {
    return 'クラス$count個';
  }

  @override
  String get projectTile_more => 'その他の操作';

  @override
  String get projectTile_files => '書き出し、バックアップ';

  @override
  String get projectTile_exportHint => 'COCO、YOLOなどの学習用形式';

  @override
  String get projectTile_downloadHint => '設定とラベルを1つのファイルに（別の端末で読み込み用）';

  @override
  String projectTile_progress(int complete, int total) {
    return 'ラベル $complete / $total';
  }

  @override
  String get account_signedOut => 'ログインしていません';

  @override
  String get account_localOnly => 'プロジェクトはこの端末にのみ保存されます。';

  @override
  String get account_syncInfo =>
      'ログインすると、プロジェクトとラベルを別の端末でも続けて作業できます。\nデータファイルは端末ごとに保存されます。';

  @override
  String get account_signIn => 'ログイン';

  @override
  String get account_signOut => 'ログアウト';

  @override
  String get account_signOutConfirm => 'ログアウトしますか？アカウントに保存したプロジェクトはそのまま残ります。';

  @override
  String get account_google => 'Googleで続ける';

  @override
  String get account_github => 'GitHubで続ける';

  @override
  String get account_menu => 'アカウント';

  @override
  String get settings_title => '設定';

  @override
  String get settings_appearance => '表示';

  @override
  String get settings_language => '言語';

  @override
  String get settings_labeling => 'ラベリング';

  @override
  String get settings_about => 'このアプリについて';

  @override
  String get settings_build => 'ビルド';

  @override
  String get settings_help => 'はじめのガイドをもう一度見る';

  @override
  String get common_back => '戻る';

  @override
  String get configPage_stepBasics => '名前と種類';

  @override
  String get configPage_stepData => 'データ';

  @override
  String get configPage_create => 'プロジェクトを作成';

  @override
  String get configPage_classHint =>
      'クラスは項目に付ける名前です（例：猫、犬）。入力してEnterを押すか、カンマ区切りでまとめて貼り付けます。';

  @override
  String get configPage_classOrderHint =>
      '名前をタップで変更、ドラッグで並べ替え。先頭の9個に1〜9のショートカットが付きます。';

  @override
  String get configPage_noClasses => 'クラスがまだありません。';

  @override
  String get configPage_noData => 'データがまだありません。ラベリングするファイルを追加してください。';

  @override
  String get configPage_clearData => 'すべて削除';

  @override
  String configPage_clearDataConfirm(int count) {
    return 'このプロジェクトから$count件をすべて削除しますか？';
  }

  @override
  String get configPage_modeChangeTitle => 'ラベリングの種類を変更しますか？';

  @override
  String configPage_modeChangeBody(int count) {
    return '保存済みのラベル$count件が削除されます。元に戻せません。';
  }

  @override
  String get configPage_modeChange => '種類を変更';

  @override
  String get mode_desc_singleClassification => '各項目にクラスを1つだけ選びます。';

  @override
  String get mode_desc_multiClassification => '各項目にクラスをいくつでも選べます。';

  @override
  String get mode_desc_crossClassification => '2つの項目を比べて、関係にラベルを付けます。';

  @override
  String get mode_desc_singleClassSegmentation => '1つのクラスがある場所を塗ります（2値マスク）。';

  @override
  String get mode_desc_multiClassSegmentation =>
      '領域を塗り、各ピクセルに複数クラスのうち1つを割り当てます。';

  @override
  String get fileType_image => '画像';

  @override
  String get fileType_series => '時系列';

  @override
  String get fileType_object => 'JSON';

  @override
  String get fileType_other => 'その他';

  @override
  String get splash_tagline => 'データラベリングを、ブラウザでそのまま';

  @override
  String get splash_continueGuest => 'ログインせずに続ける';

  @override
  String get splash_guestInfo => 'ログインしない場合、プロジェクトとラベルはこのブラウザだけに保存されます。';

  @override
  String splash_conflict(String email) {
    return '$email は別のログイン方法で登録されています。先にその方法でログインしてください。';
  }

  @override
  String get common_gotIt => 'わかりました';

  @override
  String get export_title => 'ラベルを書き出す';

  @override
  String get export_formats => '形式';

  @override
  String get export_formatsHint => '1つ以上選んでください。複数の形式は1つのZIPにまとめます。';

  @override
  String get export_options => 'オプション';

  @override
  String get export_includeData => '元のデータファイルを含める';

  @override
  String get export_includeDataHint => 'ZIP内の data/ フォルダに入れます。';

  @override
  String get export_labeledOnly => 'ラベル付きの項目のみ';

  @override
  String get export_resultZip => 'ZIPファイル1つを受け取ります。';

  @override
  String get export_resultSingle => 'ファイル1つを受け取ります。';

  @override
  String get export_browserNote => 'ファイルはブラウザ内で作られ、どこにもアップロードされません。';

  @override
  String get export_run => '書き出す';

  @override
  String get export_running => '準備中…';

  @override
  String export_done(String name) {
    return '$name を書き出しました。';
  }

  @override
  String get export_noFormat => '形式を1つ以上選んでください。';

  @override
  String get fmt_appJson => 'ZAE Labeler JSON';

  @override
  String get fmt_appJson_desc => 'すべてを含むアプリ形式。再度読み込めます。';

  @override
  String get fmt_csv => 'CSV';

  @override
  String get fmt_csv_desc => '1項目につき1行（図形モードでは箱、ポリゴン、物体ごと）。Excelで開けます。';

  @override
  String get fmt_jsonl => 'JSON Lines';

  @override
  String get fmt_jsonl_desc => '1行に1項目。スクリプトで扱いやすい形式です。';

  @override
  String get fmt_oneHotCsv => 'One-hot CSV';

  @override
  String get fmt_oneHotCsv_desc => 'クラスごとに0/1の列。そのまま学習に使えます。';

  @override
  String get fmt_classFolders => 'クラス別フォルダ';

  @override
  String get fmt_classFolders_desc => '元ファイルをクラスごとのフォルダに分けます（画像分類の学習用）。';

  @override
  String get fmt_pairCsv => 'ペアCSV';

  @override
  String get fmt_pairCsv_desc => '1行に基準、比較ファイルと関係。';

  @override
  String get fmt_maskPng => 'マスクPNG';

  @override
  String get fmt_maskPng_desc => '元画像サイズのマスク。ピクセル値＝クラス番号（classes.csv 参照）。';

  @override
  String get fmt_coco => 'COCO JSON';

  @override
  String get fmt_coco_desc => 'COCOアノテーション：セグメンテーションはRLEマスク、ボックス、ポリゴン、キーポイント。';

  @override
  String get sync_title => 'クラウド同期';

  @override
  String get sync_desc =>
      '作業は常にまずこのブラウザに保存されます。同期をオンにすると、「今すぐ同期」を押したとき、ラベリング画面を離れたとき、タブを切り替えたときに変更がアップロードされます。';

  @override
  String get sync_needSignIn => 'クラウド同期を使うにはログインしてください。';

  @override
  String get sync_now => '今すぐ同期';

  @override
  String get sync_syncing => '同期中…';

  @override
  String sync_lastSynced(String time) {
    return '最終同期 $time';
  }

  @override
  String get sync_never => 'まだ同期していません';

  @override
  String sync_pending(int count) {
    return '$count件のプロジェクトにアップロード待ちの変更があります';
  }

  @override
  String get sync_upToDate => '最新です';

  @override
  String sync_failed(String error) {
    return '同期に失敗しました: $error';
  }

  @override
  String get sync_done => '同期しました';

  @override
  String get sync_off => 'クラウド同期はオフです';

  @override
  String get session_title => 'ログイン状態を保持';

  @override
  String get session_hint => 'アプリをこの期間使わないとログアウトします。';

  @override
  String get session_browser => 'ブラウザを閉じるまで';

  @override
  String get session_days1 => '1日';

  @override
  String get session_days7 => '7日';

  @override
  String get session_days30 => '30日';

  @override
  String get session_forever => 'ログアウトするまで';

  @override
  String get session_clearOnSignOut => 'ログアウト時にこの端末のプロジェクトを消去';

  @override
  String get session_clearHint =>
      '変更は先にアップロードされます。データファイル（画像など）はクラウドにないため、もう一度選ぶ必要があります。';

  @override
  String get session_clearNeedsSync => '何も失わないよう、使うにはクラウド同期をオンにしてください。';

  @override
  String get session_signOutSyncFailed =>
      '変更をアップロードできなかったため、ログインしたままで何も消去していません。';

  @override
  String get session_cleared => 'ログアウトし、この端末のプロジェクトを消去しました。';

  @override
  String get data_linkFolder => 'フォルダをリンク';

  @override
  String get data_linkFolderHint => 'コピーせずにフォルダから直接ファイルを読み込みます（Chrome、Edge）。';

  @override
  String get data_filesHint => 'ファイルをこのブラウザにコピーします。';

  @override
  String get data_addUrls => 'URLを追加';

  @override
  String get data_urlsTitle => 'URLでデータを追加';

  @override
  String get data_urlsHint =>
      '1行に1つの http(s) アドレス。サーバーがこのサイトからのアクセスを許可している必要があります（CORS）。';

  @override
  String data_added(int count) {
    return '$count件を追加しました。';
  }

  @override
  String get folder_gateTitle => 'リンクしたフォルダへのアクセスを許可';

  @override
  String get folder_gateBody =>
      'このプロジェクトはパソコンのフォルダから直接ファイルを読み込みます。ブラウザを再起動すると、もう一度許可を求めます。';

  @override
  String get folder_allow => 'アクセスを許可';

  @override
  String get folder_relink => 'フォルダをもう一度リンク';

  @override
  String get folder_missing =>
      'このブラウザにはこのフォルダへのリンクがありません（例: 別の端末で作ったプロジェクト）。同じフォルダをもう一度選んでください。';

  @override
  String get folder_unsupported =>
      'このブラウザではリンクしたフォルダを開けません。パソコンのChromeかEdgeを使ってください。';

  @override
  String get folder_continue => 'それらなしで続ける';

  @override
  String get folder_ready => '準備完了';

  @override
  String get folder_unknown => 'リンクしたフォルダ';

  @override
  String get mode_boundingBox => 'ボックス';

  @override
  String get mode_desc_boundingBox => '物体を箱で囲み、それぞれにクラスを付けます。';

  @override
  String get fmt_yolo => 'YOLO';

  @override
  String get fmt_yolo_desc =>
      '画像ごとに .txt（ボックス、ポリゴンは YOLO-seg、キーポイントは YOLO-pose）と classes.txt。';

  @override
  String get bbox_boxes => 'ボックス';

  @override
  String get bbox_hint => 'ドラッグで描く、タップで選択（重なりはもう一度タップ）、ハンドルや辺をドラッグでサイズ変更、内側で移動';

  @override
  String get bbox_noBoxes => 'ボックスがまだありません。画像上をドラッグして描いてください。';

  @override
  String get bbox_clear => 'ボックスを消去';

  @override
  String get bbox_clearConfirm => 'この項目のボックスをすべて削除しますか？';

  @override
  String get shortcut_deleteBox => '選択したボックスを削除';

  @override
  String get shortcut_deselect => '選択解除';

  @override
  String get shortcut_boxClass => 'クラスを指定（選択中のボックスも変更）';

  @override
  String get review_title => 'レビューと統計';

  @override
  String get review_needsFix => '要修正';

  @override
  String get review_note => 'メモ';

  @override
  String get review_noteHint => '何を直す必要がありますか？（任意）';

  @override
  String get review_approved => '承認済み';

  @override
  String get review_approve => '承認';

  @override
  String get review_markNeedsFix => '要修正';

  @override
  String get review_clear => 'マークを外す';

  @override
  String get review_markTooltip => 'レビューのマーク';

  @override
  String get review_unreviewed => '未レビュー';

  @override
  String get review_all => 'すべて';

  @override
  String get review_overview => '概要';

  @override
  String get review_classes => 'クラス分布';

  @override
  String get review_items => '項目';

  @override
  String review_itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件',
    );
    return '$_temp0';
  }

  @override
  String review_boxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ボックス$count個',
    );
    return '$_temp0';
  }

  @override
  String review_cellsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countセル',
    );
    return '$_temp0';
  }

  @override
  String get review_unknownClass => 'プロジェクトのクラスにありません';

  @override
  String get review_allClasses => 'すべてのクラス';

  @override
  String get review_search => '名前で検索';

  @override
  String get review_noMatch => '条件に合う項目がありません。';

  @override
  String get review_approveShown => '表示中をすべて承認';

  @override
  String review_approveShownConfirm(Object count) {
    return 'この一覧のラベル付き$count件を承認済みにしますか？';
  }

  @override
  String get review_nothingToApprove => 'この一覧に、ラベル付きで未レビューの項目はありません。';

  @override
  String get review_noLabel => 'ラベルなし';

  @override
  String review_reviewedOf(Object done, Object total) {
    return '$done / $total レビュー済み';
  }

  @override
  String get review_status => '状態';

  @override
  String get review_reviewFilter => 'レビュー';

  @override
  String get review_clearFilters => '絞り込みを解除';

  @override
  String get status_complete => 'ラベルあり';

  @override
  String get status_warning => '警告';

  @override
  String get status_incomplete => '未入力';

  @override
  String get shortcut_reviewApprove => '承認済みにする（もう一度押すと解除）';

  @override
  String get shortcut_reviewNeedsFix => '要修正にする（もう一度押すと解除）';

  @override
  String get review_class => 'クラス';

  @override
  String get export_approvedOnly => '承認済みの項目のみ';

  @override
  String export_approvedOnlyHint(int count) {
    return 'レビューで承認済みの項目 $count件';
  }

  @override
  String get review_aiSuggested => 'AI下書き';

  @override
  String get agent_title => 'AIエージェントを接続';

  @override
  String get agent_intro =>
      '普段使っているAIエージェント（Claude、Cursor、VS Code など）にデータを見てもらい、ラベルを提案させます。エージェントはこのパソコンの小さな補助プログラムを通じてこのタブに直接つながり、間にサーバーはありません。エージェントが見る画像は、そのエージェントのAIサービスに送られます。';

  @override
  String get agent_toggle => 'このタブを接続';

  @override
  String get agent_statusOff => 'オフ';

  @override
  String get agent_statusSearching =>
      'エージェントアプリを待っています。下の手順でエージェントに zae-labeler を追加し、アプリを開いたままにしてください。';

  @override
  String agent_statusConnected(String client) {
    return '$client に接続しました';
  }

  @override
  String get agent_statusConnectedUnknown => '接続しました';

  @override
  String get agent_statusReplaced => '別の zae-labeler タブが接続を引き継ぎました。';

  @override
  String get agent_statusUnsupported =>
      'パソコンで使ってください：デスクトップのブラウザ（Chrome、Edge）またはデスクトップアプリ。';

  @override
  String get agent_takeBack => 'このタブを使う';

  @override
  String get agent_permissionHint =>
      '初回は、ローカルネットワーク上の機器へのアクセス許可をブラウザが求めることがあります。「許可」を選んでください。このパソコンのエージェント補助プログラムとだけ通信します。';

  @override
  String get agent_installTitle => '1. エージェントに zae-labeler を追加';

  @override
  String get agent_installOnce => 'アプリごとに1回だけ。使っているものを選んでください。';

  @override
  String get agent_claudeDesktopDesc =>
      '拡張機能をダウンロードしてファイルを開くと、Claude Desktop がインストールします。';

  @override
  String get agent_download => '拡張機能をダウンロード';

  @override
  String get agent_deepLinkDesc =>
      'アプリが開き、zae-labeler の追加を確認します。何も起きない場合は、先にアプリをインストールしてください。';

  @override
  String agent_addTo(String app) {
    return '$app に追加';
  }

  @override
  String get agent_getApp => 'アプリを入手';

  @override
  String get agent_runInTerminal => 'ターミナルで実行:';

  @override
  String get agent_otherApps => 'その他のアプリ';

  @override
  String get agent_otherAppsDesc => 'アプリの MCP サーバー設定に次を追加してください:';

  @override
  String get agent_nodeHint =>
      'Cursor、VS Code、ターミナルでの設定には Node.js 18 以降が必要です（Claude は不要）。';

  @override
  String get agent_useTitle => '2. エージェントに頼む';

  @override
  String get agent_reviewHint =>
      'エージェントが保存したラベルは、レビュー画面で「AI下書き」と表示されるので確認してください。';

  @override
  String agent_examplePrompt(String project) {
    return 'zae-labeler を使って、プロジェクト「$project」の未ラベルの項目にラベルを付けて。';
  }

  @override
  String get agent_examplePromptAny =>
      'zae-labeler を使って、プロジェクトの未ラベルの項目にラベルを付けて。';

  @override
  String get agent_askHint => 'プロジェクトについて質問することもできます:';

  @override
  String agent_exampleQuestion(String project) {
    return 'zae-labeler でプロジェクト「$project」の進み具合と次にやることを教えて。';
  }

  @override
  String get agent_exampleQuestionAny =>
      'zae-labeler で私のプロジェクトの進み具合と次にやることを教えて。';

  @override
  String get agent_copy => 'コピー';

  @override
  String get agent_copied => 'コピーしました';

  @override
  String get agent_activity => 'アクティビティ';

  @override
  String get agent_activityEmpty => 'まだありません。';

  @override
  String get agent_clear => 'クリア';

  @override
  String get data_dropHere => 'ドロップしてデータを追加';

  @override
  String get data_dropHint => 'ファイル、フォルダ、ZIP をここにドラッグすることもできます。';

  @override
  String get predict_import => 'ラベルを読み込む';

  @override
  String get predict_formats =>
      'JSON、JSONL、CSV、COCO、YOLO、Pascal VOC、Label Studio またはそれらのZIP';

  @override
  String predict_found(int count) {
    return 'データと一致するラベル: $count件';
  }

  @override
  String predict_existing(int count) {
    return 'すでにラベルがある項目: $count件';
  }

  @override
  String get predict_overwrite => '既存のラベルを置き換える';

  @override
  String get predict_approvedKept =>
      '読み込んだラベルは「AI下書き」としてレビュー対象になります。承認済みのラベルが置き換わることはありません。';

  @override
  String predict_unmatched(int count) {
    return 'このプロジェクトに見つからない名前: $count件';
  }

  @override
  String predict_invalid(int count) {
    return '読み取れなかった予測: $count件';
  }

  @override
  String get predict_notFound => '見つかりません';

  @override
  String get predict_nothing => 'このプロジェクトのデータに一致する予測がありません。';

  @override
  String predict_importCount(int count) {
    return '$count件を読み込む';
  }

  @override
  String predict_done(int count) {
    return '$count件のラベルをAI下書きとして読み込みました';
  }

  @override
  String predict_failed(String error) {
    return 'ファイルを読み取れませんでした: $error';
  }

  @override
  String get ai_autoLabel => 'AI下書き';

  @override
  String get ai_keyLabel => 'Anthropic API キー';

  @override
  String get ai_keyHelp =>
      'キーは platform.claude.com で作成します。このブラウザにのみ保存され、ログアウト時に削除されます。利用料金はキーのアカウントに請求されます。';

  @override
  String get ai_privacy => 'ファイルはこの端末から直接 Anthropic に送られ、私たちのサーバーは経由しません。';

  @override
  String get ai_model => 'モデル';

  @override
  String get ai_modelHint => 'Opus が最も正確で、Haiku が最も安価です。';

  @override
  String get ai_forgetKey => 'キーを削除';

  @override
  String ai_scopeUnlabeled(int count) {
    return '未入力の項目（$count件）';
  }

  @override
  String ai_scopeAll(int count) {
    return '人のラベルも含め、承認されていないすべての項目 ($count 件)';
  }

  @override
  String get ai_limit => '件数';

  @override
  String get ai_limitAll => 'すべて';

  @override
  String get ai_start => '開始';

  @override
  String get ai_stop => '停止';

  @override
  String ai_progress(int done, int total, int saved) {
    return '$total件中$done件、$saved件保存';
  }

  @override
  String ai_failedCount(int count) {
    return '$count件失敗';
  }

  @override
  String ai_stopped(String error) {
    return '停止しました: $error';
  }

  @override
  String ai_finished(int count) {
    return '$count件のラベルをAI下書きとして保存しました。このページで確認してください。';
  }

  @override
  String get ai_nothing => 'ラベルを付ける対象がありません。';

  @override
  String get mode_polygon => 'ポリゴン';

  @override
  String get mode_desc_polygon => '物体をポリゴンで囲み、それぞれにクラスを付けます。';

  @override
  String get mode_keypoint => 'キーポイント';

  @override
  String get mode_desc_keypoint => '各物体に名前付きの点（関節、目印など）を置きます。クラスが点の名前になります。';

  @override
  String get keypoint_nameLabel => 'キーポイント名';

  @override
  String get keypoint_nameHint =>
      '点の名前を順に追加します（例: nose, left_eye, right_eye）。各物体に1つずつ付きます。';

  @override
  String review_polygonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ポリゴン$count個',
    );
    return '$_temp0';
  }

  @override
  String get polygon_polygons => 'ポリゴン';

  @override
  String get polygon_hint =>
      'クリックで点を追加、最初の点をクリックかEnterで閉じる、図形をクリックで選択、点をドラッグで移動';

  @override
  String get polygon_noPolygons => 'ポリゴンがまだありません。画像をクリックして始めてください。';

  @override
  String get polygon_clear => 'ポリゴンを消去';

  @override
  String get polygon_clearConfirm => 'この項目のポリゴンをすべて削除しますか？';

  @override
  String get polygon_finish => '図形を閉じる';

  @override
  String get polygon_cancel => '図形をキャンセル';

  @override
  String polygon_points(int count) {
    return '$count点';
  }

  @override
  String get shortcut_finishPolygon => '描いている図形を閉じる';

  @override
  String get shortcut_polygonEsc => '描いている図形をキャンセル、または選択解除';

  @override
  String get keypoint_hint => '点の名前を選んで画像をクリック、次の未配置の点が自動で選ばれます、点をドラッグで移動';

  @override
  String keypoint_object(int n) {
    return '物体 $n';
  }

  @override
  String get keypoint_addObject => '新しい物体';

  @override
  String get keypoint_deleteObject => '物体を削除';

  @override
  String get keypoint_hidden => '隠れている';

  @override
  String keypoint_placed(int placed, int total) {
    return '$placed/$total 点';
  }

  @override
  String get keypoint_clear => '物体を消去';

  @override
  String get keypoint_clearConfirm => 'この項目の物体をすべて削除しますか？';

  @override
  String get keypoint_noNames => '先にプロジェクト設定でキーポイント名を追加してください。';

  @override
  String get shortcut_deletePoint => '選択した点を削除';

  @override
  String get shortcut_toggleHidden => '選択した点を隠れている / 見えるに切り替え';

  @override
  String get shortcut_newObject => '新しい物体を始める';

  @override
  String get shortcut_deletePolygon => '選択したポリゴンを削除';

  @override
  String get ai_defaultModel => 'AI下書きの標準モデル';

  @override
  String get ai_keySaved => 'APIキーはこのブラウザに保存されています';

  @override
  String get ai_keyNone => 'APIキーが保存されていません。レビュー画面でAI下書きを始めるときに入力してください。';

  @override
  String get agent_skillTitle => 'Claude Code スキル（任意）';

  @override
  String get agent_skillDesc =>
      'ラベリングガイドを Claude Code のスキル（~/.claude/skills/zae-labeler）としてインストールし、Claude が毎回同じ手順とルールに従うようにします。ターミナルで実行:';

  @override
  String get agent_promptsHint =>
      'MCP プロンプトに対応したエージェントでは「label_project」「fix_flagged」「project_status」「review_disputes」も使えます（例: Claude Code の /mcp__zae-labeler__label_project）。ガイド全体が含まれています。';

  @override
  String get fileType_text => 'テキスト';

  @override
  String get mode_textSpan => 'テキスト範囲';

  @override
  String get mode_desc_textSpan =>
      '.txt / .md 文書の語を選んでクラスを付けます（固有表現、キーワード、個人情報など）。';

  @override
  String get textSpan_notText =>
      'この項目はテキストファイルではありません。テキスト範囲のラベリングは .txt と .md ファイルで使えます。';

  @override
  String get textSpan_hint =>
      'テキストの語をドラッグしてからクラスをクリック（または 1〜9 / Enter）。タグ付きの範囲をクリックで選択し、別のクラスで変更、Delete で削除します。';

  @override
  String get textSpan_delete => '範囲を削除';

  @override
  String get textSpan_clear => '範囲を消去';

  @override
  String get textSpan_clearConfirm => 'この項目の範囲をすべて削除しますか？';

  @override
  String textSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個の範囲',
      zero: '範囲はまだありません',
    );
    return '$_temp0';
  }

  @override
  String get shortcut_tagSpan => '選択した語にタグを付ける';

  @override
  String get common_more => 'その他';

  @override
  String get segmentation_advanced => '詳細設定';

  @override
  String get segmentation_settings => 'ツール設定';

  @override
  String get segmentation_inputHintDesktop =>
      'ホイール: 拡大縮小、Shift+ホイール: ブラシサイズ、ホイールドラッグ: 移動、右クリックまたはホイールクリック: クイックメニュー';

  @override
  String get segmentation_inputHintTouch => '長押し: クイックメニュー、2本指: 拡大と移動';

  @override
  String get key_wheel => 'ホイール';

  @override
  String get key_rightClick => '右クリック';

  @override
  String get key_middleClick => 'ホイールクリック';

  @override
  String get shortcut_brushWheel => 'ブラシサイズ（塗りつぶし: 許容範囲）';

  @override
  String get shortcut_quickMenu => 'クイックツールメニュー（タッチ: 長押し）';

  @override
  String get itemBrowser_title => '項目';

  @override
  String get itemBrowser_open => '項目を見る';

  @override
  String get itemBrowser_search => 'ファイル名、番号、メモ';

  @override
  String get itemBrowser_all => 'すべて';

  @override
  String get itemBrowser_empty => '一致する項目がありません。';

  @override
  String get itemBrowser_list => 'リスト';

  @override
  String get itemBrowser_grid => 'サムネイル';

  @override
  String itemBrowser_count(int shown, int total) {
    return '$total件中$shown件';
  }

  @override
  String get shortcut_itemBrowser => '項目を見る（検索、絞り込み）';

  @override
  String get activity_title => '作業履歴';

  @override
  String get activity_open => '作業履歴を見る';

  @override
  String get activity_progress => '進捗の推移';

  @override
  String get activity_noProgress => 'まだ進捗の記録がありません。ラベリングすると毎日記録されます。';

  @override
  String get activity_today => '今日';

  @override
  String get activity_yesterday => '昨日';

  @override
  String activity_todayDelta(int n) {
    return '今日 +$n';
  }

  @override
  String get activity_people => '参加者';

  @override
  String get activity_everyone => '全員';

  @override
  String get activity_me => '自分（この端末）';

  @override
  String get activity_agent => 'PCエージェント';

  @override
  String get activity_unknownUser => '不明なユーザー';

  @override
  String get activity_empty => 'まだ作業履歴がありません。';

  @override
  String get activity_loadMore => '以前の履歴を読み込む';

  @override
  String activity_labeled(String name) {
    return '$name にラベルを付けました';
  }

  @override
  String activity_cleared(String name) {
    return '$name のラベルを消去しました';
  }

  @override
  String activity_reviewApproved(String name) {
    return '$name を承認済みにしました';
  }

  @override
  String activity_reviewNeedsFix(String name) {
    return '$name を要修正にしました';
  }

  @override
  String activity_reviewAiSuggested(String name) {
    return '$name をAI下書きにしました';
  }

  @override
  String activity_reviewCleared(String name) {
    return '$name のレビューマークを外しました';
  }

  @override
  String activity_items(int count) {
    return '$count件';
  }

  @override
  String activity_predictionsImported(int count) {
    return '予測を$count件読み込みました';
  }

  @override
  String activity_agentLabeled(int count) {
    return 'エージェントが$count件のラベルを保存しました';
  }

  @override
  String get activity_justNow => 'たった今';

  @override
  String activity_minutesAgo(int n) {
    return '$n分前';
  }

  @override
  String activity_hoursAgo(int n) {
    return '$n時間前';
  }

  @override
  String activity_daysAgo(int n) {
    return '$n日前';
  }

  @override
  String activity_last(String when) {
    return '最終作業 $when';
  }

  @override
  String activity_lastBy(String when, String who) {
    return '最終作業 $when、$who';
  }

  @override
  String get activity_recent => '最近の作業';

  @override
  String get canvas_inputHintDesktop =>
      '右クリック / ホイールクリック: クイックメニュー、ホイール: 拡大縮小、ホイールドラッグ: 移動';

  @override
  String get canvas_inputHintTouch => '長押し: クイックメニュー、2本指: 拡大 / 移動';

  @override
  String get canvas_removeLastPoint => '最後の点を削除';

  @override
  String get canvas_objects => '一覧';

  @override
  String get classify_swipeHint => '左右にスワイプで項目を移動、ピンチで拡大';

  @override
  String get classify_wheelHint => 'ホイール: 拡大縮小、←/→: 前 / 次';

  @override
  String textSpan_tagAs(String name) {
    return '$name としてタグ付け';
  }

  @override
  String get textSpan_inputHintTouch =>
      '語を選んでクラスをタップします（選択メニューからも可）。ハイライトされた範囲をタップで選択します。';

  @override
  String get review_keyboardHint => '↑↓ / J K: 移動、Enter: 開く、A: 承認、F: 要修正';

  @override
  String get review_swipeHint => '右にスワイプで承認、左で要修正';

  @override
  String get configPage_changeMode => '別の種類にする';

  @override
  String get configPage_hideModes => '他の種類を隠す';

  @override
  String get configPage_submitShortcut => 'Ctrl/⌘+Enter';

  @override
  String get agent_heroOff => '接続はオフです';

  @override
  String get agent_heroOffDesc => 'オンにすると、このタブとこのパソコンのエージェントアプリがつながります。';

  @override
  String get agent_heroWaiting => 'エージェントアプリを待っています';

  @override
  String get agent_heroWaitingDesc =>
      'エージェントアプリが動いていれば自動でつながります。すでに開いていた場合は、一度終了して開き直してください。';

  @override
  String get agent_heroConnectedDesc =>
      'エージェントにラベリングを頼むと、結果がレビューにAI下書きとして表示されます。';

  @override
  String get agent_turnOn => 'オンにする';

  @override
  String get agent_turnOff => 'オフにする';

  @override
  String get agent_pickApp => '1. エージェントアプリを選ぶ';

  @override
  String get agent_pickAppHint => 'Node.js がない場合や、1つのアプリだけに追加したい場合に使います。';

  @override
  String get agent_stepsDesktop =>
      '拡張機能をダウンロードしてファイルを開き、Claude アプリで「インストール」を選びます。';

  @override
  String get agent_stepsTerminal => 'これをターミナルに貼り付けて実行します。';

  @override
  String get agent_withSkill => 'ラベリングガイド（スキル）も入れる';

  @override
  String get agent_afterAdd => '追加したら必要に応じてアプリを再起動してください。上の状態が「接続しました」に変わります。';

  @override
  String get agent_noNodeNeeded => '他にインストールは不要です。';

  @override
  String get projectList_searchHint => '名前、ファイル、クラス、作業者、メモ';

  @override
  String projectList_matchClass(String names) {
    return 'クラス: $names';
  }

  @override
  String projectList_matchFile(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ファイル: $name（$count件）',
    );
    return '$_temp0';
  }

  @override
  String projectList_matchActor(String names) {
    return '作業者: $names';
  }

  @override
  String get classSuggest_addDataFirst => '先にデータを追加すると、フォルダ名やファイル名からクラスを提案します。';

  @override
  String get classSuggest_fromFolders => 'フォルダ名から見つかったクラス';

  @override
  String get classSuggest_fromFileNames => 'ファイル名から見つかったクラス';

  @override
  String get classSuggest_useAll => 'すべて使う';

  @override
  String get collab_title => '共同作業';

  @override
  String get collab_roleOwner => '所有者';

  @override
  String get collab_roleEditor => '編集';

  @override
  String get collab_roleViewer => '閲覧';

  @override
  String collab_failed(String error) {
    return '共同作業でエラーが発生しました: $error';
  }

  @override
  String get collab_started => '共同作業を開始しました。招待リンクを作成して送ってください。';

  @override
  String get collab_linkCopied => '招待リンクをコピーしました';

  @override
  String get collab_linksRevoked => 'すべての招待リンクを無効にしました';

  @override
  String get collab_end => '共同作業を終了';

  @override
  String get collab_endConfirm =>
      'メンバーは誰もこのプロジェクトを開けなくなります。この端末のプロジェクトとラベルは個人プロジェクトとして残ります。';

  @override
  String get collab_leave => 'プロジェクトから抜ける';

  @override
  String collab_leaveConfirm(String name) {
    return '「$name」から抜けると、この端末からも削除されます。戻るには新しい招待が必要です。';
  }

  @override
  String get collab_remove => '削除';

  @override
  String collab_removeConfirm(String name) {
    return '$name をこのプロジェクトから削除しますか？';
  }

  @override
  String get collab_needSignIn =>
      '共同作業にはログインが必要です。ラベルはログインに使うクラウドに保存され、別のサーバーは不要です。';

  @override
  String get collab_signIn => 'ログイン';

  @override
  String get collab_introTogether =>
      '1つのプロジェクトのラベリングを複数人で分担します。招待リンクで編集または閲覧の権限を渡せます。';

  @override
  String get collab_introMerge =>
      'ラベルは自動で統合されます。同期の間に2人が同じ項目を変えた場合は競合として表示され、残すラベルを選べます。';

  @override
  String get collab_introData =>
      '所有者はデータファイルを自分の Google ドライブに置いてメンバーと共有します（Web）。URLのデータはそのまま表示されます。';

  @override
  String get collab_start => '共同作業を始める';

  @override
  String collab_members(int count) {
    return 'メンバー$count人';
  }

  @override
  String collab_me(String name) {
    return '$name（自分）';
  }

  @override
  String collab_labelCount(int count) {
    return 'ラベル$count件';
  }

  @override
  String get collab_invite => '招待';

  @override
  String get collab_inviteHint => 'ログインしてリンクを開いた人が、選んだ権限で参加します。リンクは7日間有効です。';

  @override
  String get collab_createLink => '招待リンクを作成';

  @override
  String get collab_copy => 'コピー';

  @override
  String get collab_linkValid => '7日間有効、リンクを持つ人は誰でも参加できるので、必要な人にだけ送ってください。';

  @override
  String get collab_revokeLinks => 'すべての招待リンクを無効にする';

  @override
  String get collab_viewerNote => '閲覧権限です。ラベルは見られますが、この端末での変更は共有されません。';

  @override
  String get collab_joinTitle => 'プロジェクトに参加';

  @override
  String get collab_joinNeedSignIn => '招待を受けるには先にログインしてください。ログイン後すぐに続けられます。';

  @override
  String get collab_joinField => '招待リンクまたはコード';

  @override
  String get collab_inviteInvalid => 'この招待リンクは無効か、取り消されています。';

  @override
  String get collab_inviteExpired => 'この招待リンクは期限切れです。新しいリンクを頼んでください。';

  @override
  String get collab_alreadyMember => 'すでにこのプロジェクトに参加しています。';

  @override
  String collab_joinBody(String inviter, String role) {
    return '$inviter さんが $role 権限で招待しました。参加するとプロジェクトとラベルをダウンロードします。';
  }

  @override
  String get collab_join => '参加';

  @override
  String collab_joined(String name) {
    return '「$name」に参加しました';
  }

  @override
  String get collab_menu => '共同作業';

  @override
  String get collab_joinMenu => '招待で参加';

  @override
  String collab_badge(int count) {
    return '$count';
  }

  @override
  String get collab_viewOnly => '閲覧のみ';

  @override
  String get collab_deleteShared =>
      'すべてのメンバーからプロジェクトが削除されます。この端末だけに残したい場合は「共同作業を終了」を使ってください。';

  @override
  String get data_relink => '同じファイルにつなぎ直す';

  @override
  String get data_relinkHint => '別の端末や共同作業者が追加したファイルを、この端末の同じ名前のファイルと対応付けます。';

  @override
  String data_relinked(int count) {
    return '$count件のファイルをつなぎ直しました';
  }

  @override
  String projectList_matchNote(int count, String note, String item) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'メモ: \"$note\"（$item）など$count件',
    );
    return '$_temp0';
  }

  @override
  String itemBrowser_matchNote(String note) {
    return 'メモ: $note';
  }

  @override
  String get collab_signInRequired => 'ログインが必要';

  @override
  String get collabSetup_title => '共同作業の準備';

  @override
  String get collabSetup_intro => 'この端末で作業できるよう、共有プロジェクトを準備します。';

  @override
  String get collabSetup_ownerIntro =>
      'メンバーが作業できるようデータをアップロードし、この端末で使えるものを確認します。';

  @override
  String get collabSetup_stepProject => 'プロジェクトを受け取りました';

  @override
  String collabSetup_stepLabels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ラベルを$count件受け取りました',
      zero: 'ラベルはまだありません',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_stepData => 'データをつなぐ';

  @override
  String collabSetup_dataReady(int ready, int total) {
    return '$total件中$ready件準備完了';
  }

  @override
  String get collabSetup_scanning => 'データを確認中…';

  @override
  String collabSetup_srcLocal(int count) {
    return 'この端末 $count';
  }

  @override
  String collabSetup_srcUrl(int count) {
    return 'Webアドレス $count';
  }

  @override
  String collabSetup_srcCloud(int count) {
    return 'ダウンロード可能 $count';
  }

  @override
  String collabSetup_srcFolder(int count) {
    return 'フォルダ未リンク $count';
  }

  @override
  String collabSetup_srcMissing(int count) {
    return '未共有 $count';
  }

  @override
  String get collabSetup_downloadAll => 'すべてダウンロード';

  @override
  String get collabSetup_upload => 'データをアップロード';

  @override
  String collabSetup_uploadHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'この端末の$count件がまだアップロードされていません。',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_linkFiles => '同じファイルをつなぐ';

  @override
  String get collabSetup_linkFolder => 'フォルダをリンク';

  @override
  String get collabSetup_missingHint =>
      '所有者がアップロードすると使えるようになります。同じファイルを持っていれば、自分でつなぐこともできます。';

  @override
  String collabSetup_progress(int done, int total) {
    return '$done / $total';
  }

  @override
  String collabSetup_uploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のファイルをアップロードしました',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_uploadSkipped(int tooLarge, int overQuota, int failed) {
    return 'スキップ: 大きすぎ $tooLarge、ドライブ容量不足 $overQuota、読み取り不可 $failed';
  }

  @override
  String collabSetup_downloaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のファイルをダウンロードしました',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_linked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のファイルをつなぎました',
      zero: '一致するファイルはありません',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_storageFailed => 'Google ドライブに接続できませんでした。';

  @override
  String get collabSetup_stepImport => '以前の作業を持ってくる（任意）';

  @override
  String get collabSetup_importHint =>
      '自分のプロジェクトで同じデータにラベルを付けていたら、同じファイル名の項目のラベルを持ってこられます。新しいラベルだけが上書きします。';

  @override
  String get collabSetup_importFrom => '元のプロジェクト';

  @override
  String get collabSetup_import => '読み込む';

  @override
  String collabSetup_imported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のラベルを読み込みました',
      zero: '読み込むものはありません',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_noCandidates => '同じ種類の個人プロジェクトがありません';

  @override
  String get collabSetup_viewerImport => '閲覧のみのメンバーはラベルを持ち込めません。';

  @override
  String get collabSetup_done => '完了';

  @override
  String get collabSetup_later => 'あとで';

  @override
  String get collabSetup_resume => '準備を終える';

  @override
  String get collabSetup_open => 'データと準備';

  @override
  String get itemBrowser_conflict => '意見の相違';

  @override
  String projectList_conflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '相違 $count件',
    );
    return '$_temp0';
  }

  @override
  String get collab_introDataSoon =>
      'Webでは、データファイルは所有者の Google ドライブを通じて共有されます。それ以外ではURLのデータはそのまま表示され、メンバーが同じファイルを自分でつなぎます。';

  @override
  String get featureRequest_button => 'この機能をリクエスト';

  @override
  String get featureRequest_privacy => 'リクエストと一緒に名前とメールアドレスが運営者に送られます。';

  @override
  String get featureRequest_sent => 'リクエストを送りました。ありがとうございます！';

  @override
  String get featureRequest_already => 'リクエスト済み';

  @override
  String get featureRequest_title => '機能リクエスト';

  @override
  String get featureRequest_none => 'リクエストはまだありません。';

  @override
  String get featureRequest_howTo =>
      'ファイル共有をオンにするには: Blaze プランに切り替え、ルールをデプロイしてから、app_config/features の collab_data を true にします。';

  @override
  String get featureRequest_collabData => 'データファイルの共有';

  @override
  String get featureRequest_copyEmail => 'メールアドレスをコピー';

  @override
  String get featureRequest_dismiss => '対応済みにする';

  @override
  String get data_addBucket => 'クラウドストレージ';

  @override
  String get data_addBucketHint =>
      'Amazon S3、Google Cloud Storage、NAS（S3互換）のフォルダをつなぐ';

  @override
  String get data_checkUrls => 'URLデータを確認';

  @override
  String get bucket_title => 'クラウドストレージをつなぐ';

  @override
  String get bucket_checkTitle => 'URLデータを確認';

  @override
  String get bucket_kindS3 => 'Amazon S3';

  @override
  String get bucket_kindGcs => 'Google Cloud';

  @override
  String get bucket_kindNas => 'NAS、その他';

  @override
  String get bucket_inputLabel => 'バケットのアドレスまたはファイルURL';

  @override
  String get bucket_inputHint =>
      'コンソールのアドレスをそのまま貼り付けてください。非公開バケットの場合は署名付きURLの一覧を貼り付けます。';

  @override
  String get bucket_nasHint =>
      'ブラウザは SMB/NFS 共有を直接開けません。NAS のフォルダがこのパソコンにマウントされていればフォルダとしてリンクし、そうでなければ NAS の S3 互換サービスをオンにしてアドレスを入力してください。';

  @override
  String get bucket_paste => '貼り付けて確認';

  @override
  String get bucket_check => '確認';

  @override
  String get bucket_recheck => 'もう一度確認';

  @override
  String bucket_import(int count) {
    return '$count件を読み込む';
  }

  @override
  String bucket_progress(int done, int total) {
    return '$total件中$done件のチェックに合格';
  }

  @override
  String get bucket_step_address => 'アドレス';

  @override
  String get bucket_step_list => 'ファイル一覧';

  @override
  String get bucket_step_files => 'ファイル形式';

  @override
  String get bucket_step_download => 'ブラウザでダウンロード';

  @override
  String get bucket_step_expiry => 'リンクの有効期限';

  @override
  String get bucket_waiting => '前の手順のあとで確認します';

  @override
  String get bucket_running => '確認中…';

  @override
  String bucket_ok_urls(int count) {
    return 'ファイルURL $count件';
  }

  @override
  String bucket_ok_list(int count) {
    return '$count件のファイルが見つかりました';
  }

  @override
  String bucket_ok_files(int count) {
    return '$count件のファイルを読み込めます';
  }

  @override
  String get bucket_ok_download => 'このブラウザでファイルを読み込めます';

  @override
  String bucket_ok_expiry(String date) {
    return '$date まで使えます';
  }

  @override
  String get bucket_skip_list => 'スキップ: ファイルURLを入力しました';

  @override
  String get bucket_skip_expiry => '期限なし（公開URL）';

  @override
  String get bucket_p_badAddress =>
      'このアドレスは読み取れません。s3://bucket/folder、gs://bucket/folder、コンソールのアドレス、またはファイルURLを入力してください。';

  @override
  String get bucket_p_blocked =>
      'サーバーは応答しましたが、ブラウザが読み取りを許可されていません。このアプリ用のCORSがないか、バケット名が間違っています。';

  @override
  String get bucket_p_unreachable =>
      'サーバーに接続できません。アドレスと接続を確認してください。NASはHTTPSで接続できる必要があります。';

  @override
  String get bucket_p_denied => '権限がありません（非公開バケット）。公開にするか、署名付きURLを作成してください。';

  @override
  String get bucket_p_notFound => 'バケットまたはファイルが見つかりません。名前を確認してください。';

  @override
  String get bucket_p_wrongRegion => 'バケットは別のリージョンにあります。そのリージョンを選んでください。';

  @override
  String bucket_p_httpError(int status) {
    return 'サーバーエラー（HTTP $status）';
  }

  @override
  String get bucket_p_badResponse => '一覧を読み取れませんでした。S3互換ストレージか確認してください。';

  @override
  String bucket_p_noFiles(int count) {
    return '$count件の中に対応ファイル（画像、CSV、JSON、テキスト）がありません。';
  }

  @override
  String bucket_p_unsupported(int count, int skipped) {
    return '$count件のファイルを読み込めます、非対応の$skipped件はスキップ';
  }

  @override
  String bucket_p_truncated(int count) {
    return 'ファイルが多すぎます。最初の$count件だけ読み込みます。フォルダを絞ってください。';
  }

  @override
  String get bucket_p_expired => 'リンクの期限が切れています。新しい署名付きURLを作成してください。';

  @override
  String bucket_p_expiresSoon(String date) {
    return '$date に期限切れになります。使い続けるにはフォルダを公開するか、より長いリンクを作成してください。';
  }

  @override
  String get bucket_fix_publicWarn =>
      'リンクを知っている人は誰でもこのバケット（フォルダ）のファイルを見られるようになります。';

  @override
  String get bucket_fix_signedHint =>
      '出力全体をコピーしてから「貼り付けて確認」を押してください。リンクは最大7日間有効です。';

  @override
  String get bucket_fix_gcsSignedHint =>
      'GCSにはサービスアカウントが必要です。コマンドの SERVICE_ACCOUNT_EMAIL を置き換えてください。';

  @override
  String get bucket_fix_corsHint => 'バケットの既存のCORS設定を置き換えます。';

  @override
  String get bucket_fix_region => 'リージョン';

  @override
  String get bucket_fix_folder => 'マウントしたフォルダをリンク';

  @override
  String get bucket_fix_console => 'コンソールで権限を開く';

  @override
  String get bucket_fix_showCommand => 'コマンドを表示';

  @override
  String get bucket_copied =>
      'コピーしました。開いたターミナル（CloudShell）に貼り付けてEnterを押し、「もう一度確認」を押してください。';

  @override
  String get bucket_copiedNas =>
      'コピーしました。aws CLI が NAS に届く場所で実行し、「もう一度確認」を押してください。';

  @override
  String get bucket_emptyClipboard => 'クリップボードが空です。';

  @override
  String get bucket_fixName_cors => 'CORS';

  @override
  String get bucket_fixName_public => '公開読み取り';

  @override
  String get bucket_fixName_signed => '署名付きURL';

  @override
  String bucket_fix_copyShell(String name) {
    return '$name のコマンドをコピーしてターミナルを開く';
  }

  @override
  String bucket_fix_copy(String name) {
    return '$name のコマンドをコピー';
  }

  @override
  String get bucket_importNone => '読み込む';

  @override
  String get bucket_regionAuto => 'リージョン: 自動検出';

  @override
  String get bucket_guideToggle => 'どこで見つけられますか？';

  @override
  String get bucket_guideConsoleS3 => 'S3 コンソールを開く';

  @override
  String get bucket_guideConsoleGcs => 'Cloud Storage コンソールを開く';

  @override
  String get bucket_guideS3_1 => 'AWS コンソールで S3 → 汎用バケット を開きます。';

  @override
  String get bucket_guideS3_2 => 'バケットをクリックし、読み込みたいフォルダを開きます（任意）。';

  @override
  String get bucket_guideS3_3 =>
      'フォルダを選んで「S3 URI をコピー」を押すか、ブラウザのアドレスバーをそのままコピーして、ここに貼り付けます。';

  @override
  String get bucket_guideS3_4 =>
      'リージョンはバケット一覧の「AWS リージョン」列にあります。コンソールのアドレスを貼り付けると自動で入ります。';

  @override
  String get bucket_guideGcs_1 =>
      'Google Cloud コンソールで Cloud Storage → バケット を開きます。上部のプロジェクトを確認してください。';

  @override
  String get bucket_guideGcs_2 => 'バケット名をクリックし、読み込みたいフォルダを開きます。';

  @override
  String get bucket_guideGcs_3 =>
      'フォルダのパス（gs://…）横のコピーボタンを使うか、ブラウザのアドレスバーをそのままコピーして、ここに貼り付けます。';

  @override
  String get bucket_guideNas_1 =>
      'NASの管理画面でS3互換サービス（例: MinIO、QNAP QuObjects）をオンにします。';

  @override
  String get bucket_guideNas_2 =>
      'そのサービスの設定で、アドレス（https://host:port）とバケット名を確認します。';

  @override
  String get bucket_guideNas_3 =>
      'https://host:port/bucket/folder を入力します。このブラウザからHTTPSで開ける必要があります。';

  @override
  String get bucket_regionTip =>
      'S3 バケット一覧の「AWS リージョン」列に表示されています。わからなければ自動のままにしてください。';

  @override
  String get data_addDrive => 'Google ドライブ';

  @override
  String get data_addDriveHint => 'Google ドライブから選んだファイルを読み込む';

  @override
  String get drive_title => 'Google ドライブから読み込む';

  @override
  String get drive_intro =>
      'このアプリは選んだファイルだけを読み取れます（drive.file）。フォルダごと取り込むには、フォルダを開いてファイルをまとめて選択してください（Shift または Ctrl+A）。';

  @override
  String get drive_pick => 'Google ドライブからファイルを選ぶ';

  @override
  String get drive_pickAgain => 'もう一度選ぶ';

  @override
  String drive_import(int count) {
    return '$count件を読み込む';
  }

  @override
  String get drive_step_config => '設定';

  @override
  String get drive_step_load => 'Google コンポーネントの読み込み';

  @override
  String get drive_step_auth => 'Google の権限';

  @override
  String get drive_step_pick => 'ファイルを選ぶ';

  @override
  String get drive_step_download => 'ダウンロード';

  @override
  String get drive_ok_config => '準備完了';

  @override
  String get drive_ok_load => '読み込み完了';

  @override
  String get drive_ok_auth => '選んだファイルの読み取りを許可しました';

  @override
  String drive_ok_pick(int count) {
    return '$count件選択';
  }

  @override
  String drive_ok_download(int count) {
    return '$count件ダウンロード';
  }

  @override
  String drive_downloading(int done, int total) {
    return 'ダウンロード中 $done/$total';
  }

  @override
  String drive_skipped(int count) {
    return '$count件をスキップ（非対応の形式またはサイズ超過）';
  }

  @override
  String drive_failedSome(int count) {
    return '$count件をダウンロードできませんでした';
  }

  @override
  String get drive_p_notConfigured =>
      '運営者の設定が必要です: Google OAuth クライアント ID がまだ設定されていません。';

  @override
  String get drive_p_unsupported => 'Google ドライブからの読み込みはWebブラウザでのみ使えます。';

  @override
  String get drive_p_scriptFailed =>
      'Google コンポーネントを読み込めませんでした。接続と広告ブロッカーを確認してください。';

  @override
  String get drive_p_popupBlocked =>
      'ログインのポップアップがブロックされました。アドレスバー右のアイコンからポップアップを許可して、もう一度選んでください。';

  @override
  String get drive_p_popupClosed => 'ログインウィンドウが閉じられました。「もう一度選ぶ」を押してください。';

  @override
  String get drive_p_consentDenied =>
      '権限が許可されませんでした。権限画面で Google ドライブの項目にチェックを入れてください。';

  @override
  String get drive_p_cancelled => 'ファイルが選ばれませんでした。';

  @override
  String get drive_p_apiDisabled =>
      'このアプリでは Google Drive API がオフです。運営者に知らせてください。';

  @override
  String get drive_p_noPermission => '権限がないか、期限が切れています。もう一度許可してください。';

  @override
  String get drive_p_notFound => 'ファイルが見つかりません。';

  @override
  String get drive_p_network => 'ダウンロード中にネットワークエラーが発生しました。';

  @override
  String drive_p_noUsable(int count) {
    return '選んだ$count件のファイルはどれも読み込めません（100 MB までの画像、CSV、JSON、テキスト）。';
  }

  @override
  String get drive_fix_retry => 'もう一度読み込む';

  @override
  String get drive_fix_consent => 'もう一度許可する';

  @override
  String get drive_fix_enableApi => 'Drive API をオンにする（運営者）';

  @override
  String get drive_fix_enablePicker => 'Picker API をオンにする（運営者）';

  @override
  String get drive_adminHint =>
      '運営者: Google Cloud コンソールで Google Drive API と Google Picker API をオンにし、ブラウザ用APIキーが両方を許可しているか確認してください。';

  @override
  String get admin_title => '運営コンソール';

  @override
  String get admin_menu => '運営コンソール';

  @override
  String get admin_refresh => '更新';

  @override
  String get admin_summary => '概要';

  @override
  String get admin_requests => '機能リクエスト';

  @override
  String get admin_shared => '共有プロジェクト';

  @override
  String admin_sharedActive(int count) {
    return '7日以内に活動 $count件';
  }

  @override
  String get admin_invites => '有効な招待';

  @override
  String get admin_users => 'ユーザー';

  @override
  String get admin_usersHint => 'コンソールまたは日次ダイジェストを参照';

  @override
  String get admin_statsDenied =>
      '件数の表示には最新の Firestore ルールが必要です。デプロイしてください: firebase deploy --only firestore:rules';

  @override
  String admin_statsFailed(String error) {
    return '件数を読み込めませんでした: $error';
  }

  @override
  String get admin_switches => '機能スイッチ';

  @override
  String get admin_switchesHint => 'Firestore の app_config/features で変更します。';

  @override
  String get admin_switchCollab => '共同作業のデータ共有（collab_data）';

  @override
  String get admin_on => 'オン';

  @override
  String get admin_off => 'オフ';

  @override
  String get admin_edit => '編集';

  @override
  String admin_admins(int count) {
    return '運営者 $count人';
  }

  @override
  String get admin_links => 'ショートカット';

  @override
  String get admin_linkUsers => 'ユーザー（Firebase Authentication）';

  @override
  String get admin_linkFirestore => 'データ（Firestore）';

  @override
  String get admin_linkApis => '有効な API（Google Cloud）';

  @override
  String get admin_linkOauth => 'OAuth クライアント、API キー';

  @override
  String get admin_linkUsage => '使用量と請求';

  @override
  String get admin_linkDigest => '日次ダイジェストの Issue（GitHub）';

  @override
  String get admin_linkActions => 'ワークフロー実行（GitHub Actions）';

  @override
  String get drive_p_rateLimited =>
      '現在 Google がリクエストを制限しています。1分待ってからもう一度選んでください。';

  @override
  String drive_overBudget(int count, String limit) {
    return '1回の読み込みで$limit件以内に収めるため$count件をスキップしました。残りは次の回で読み込んでください。';
  }

  @override
  String get drive_fix_pickAgain => 'もう一度選ぶ';

  @override
  String get taxo_kindTitle => '何にラベルを付けますか？';

  @override
  String get taxo_classesTitle => 'ラベルごとのクラス';

  @override
  String get taxo_group_item => 'データ全体';

  @override
  String get taxo_group_region => '画像内の領域';

  @override
  String get taxo_group_span => '範囲';

  @override
  String get taxo_kind_item => '項目ごとに分類';

  @override
  String get taxo_kind_item_desc => '各ファイル（画像、テキスト、時系列）にクラスを付けます。';

  @override
  String get taxo_kind_pair => 'ペアを比較';

  @override
  String get taxo_kind_pair_desc => '2つの項目の関係にラベルを付けます。';

  @override
  String get taxo_kind_mask => '領域を塗る';

  @override
  String get taxo_kind_mask_desc => 'グリッド上のピクセルを塗ります（セグメンテーション）。';

  @override
  String get taxo_kind_box => 'ボックス';

  @override
  String get taxo_kind_box_desc => '物体を箱で囲みます（検出）。';

  @override
  String get taxo_kind_polygon => 'ポリゴン';

  @override
  String get taxo_kind_polygon_desc => '物体の輪郭を囲みます（インスタンスセグメンテーション）。';

  @override
  String get taxo_kind_point => 'キーポイント';

  @override
  String get taxo_kind_point_desc => '関節などの名前付きの点を置きます。';

  @override
  String get taxo_kind_textSpan => 'テキスト範囲';

  @override
  String get taxo_kind_textSpan_desc => '文書の語を選びます（NER、個人情報など）。';

  @override
  String get taxo_kind_timeSpan => '時間範囲';

  @override
  String get taxo_kind_timeSpan_desc => '時系列で開始〜終了の範囲を選びます（イベント、異常）。';

  @override
  String get taxo_classes_exclusive => '1つ選ぶ';

  @override
  String get taxo_classes_multiLabel => '複数選ぶ';

  @override
  String get taxo_classes_binary => 'あり / なし';

  @override
  String get taxo_classes_exclusive_hint => 'ラベルごとにクラスはちょうど1つ。';

  @override
  String get taxo_classes_multiLabel_hint => '一度にいくつでもクラスを付けられます。';

  @override
  String get taxo_classes_binary_hint => 'クラスは1つ。ある場所に印を付けます（2値）。';

  @override
  String get taxo_fixed_attrs => '印ごとにクラス1つ、任意でタグも。';

  @override
  String get taxo_fixed => 'ラベルごとにクラス1つ。';

  @override
  String get mode_timeSeriesSpan => '時間範囲';

  @override
  String get mode_desc_timeSeriesSpan =>
      '.csv の時系列をドラッグして範囲（イベント、異常、行動）にクラスを付けます。';

  @override
  String get timeSpan_notSeries =>
      'この項目は時系列ではありません。時間範囲のラベリングは .csv ファイルで使えます。';

  @override
  String get timeSpan_hint =>
      'グラフをドラッグして、選んだクラスで範囲に印を付けます（1〜9 でクラス選択）。範囲をクリックで選択し、別のクラスで変更、Delete で削除します。';

  @override
  String get timeSpan_inputHintTouch => 'グラフをドラッグして範囲に印を付けます。範囲をタップで選択します。';

  @override
  String get timeSpan_delete => '範囲を削除';

  @override
  String get timeSpan_clear => '範囲を消去';

  @override
  String get timeSpan_clearConfirm => 'この項目の範囲をすべて削除しますか？';

  @override
  String timeSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個の範囲',
      zero: '範囲はまだありません',
    );
    return '$_temp0';
  }

  @override
  String timeSpan_samples(int count) {
    return '$countサンプル';
  }

  @override
  String get timeSpan_zoomIn => '拡大';

  @override
  String get timeSpan_zoomOut => '縮小';

  @override
  String get timeSpan_zoomFit => '全体を表示';

  @override
  String get timeSpan_zoomHintDesktop =>
      'ホイール: 拡大、縮小、Shift+ホイール、横スクロール、ホイールドラッグ: 移動、トラックパッドはピンチ';

  @override
  String get timeSpan_zoomHintTouch => '2本指: 拡大、移動';

  @override
  String get timeSpan_overview => '系列全体 — ドラッグで表示位置を移動';

  @override
  String get tags_title => 'タグ';

  @override
  String get tags_selectMark => 'タグ — 印を選ぶとタグを付けられます';

  @override
  String get tags_sectionTitle => 'タグ（任意）';

  @override
  String get tags_sectionHint =>
      '印ごとの追加のはい/いいえ属性（例: 隠れている、切れている、不確か）。印にはクラスが1つ、タグはいくつでも付けられます。';

  @override
  String get tags_inputHint => 'タグを追加（カンマまたはEnter）';

  @override
  String tags_remove(String name) {
    return 'タグ $name を削除';
  }

  @override
  String get quality_title => '共同作業の品質';

  @override
  String get quality_noConflicts => '意見の相違は記録されていません。';

  @override
  String quality_conflictAgreement(int count, String percent) {
    return '相違 $count件、平均一致度 $percent';
  }

  @override
  String get quality_member => 'メンバー';

  @override
  String get quality_labels => 'ラベル';

  @override
  String get quality_approval => '承認済み';

  @override
  String get quality_approvalHint => 'このメンバーのレビュー済みラベルのうち承認済みになった割合';

  @override
  String get quality_needsFix => '要修正';

  @override
  String get quality_reviews => 'レビュー';

  @override
  String get quality_conflicts => '意見の相違';

  @override
  String get quality_agreementHint => 'このメンバーが関わった相違と、候補ラベルの平均的な近さ（100% = 同じ）';

  @override
  String get quality_me => '自分';

  @override
  String get quality_unknown => '（不明）';

  @override
  String get collab_roleReviewer => 'レビュアー';

  @override
  String get collab_reviewerNote =>
      'あなたはレビュアーです。ラベリングと、メンバー間で意見が分かれた項目の決定ができます。';

  @override
  String get collab_disputeNote =>
      'メンバーが同じ項目に違うラベルを付けると、先にサーバーに届いた値が残り、その項目はレビュー待ちになります。あなたかレビュアーがレビュー画面で決めます。';

  @override
  String get dispute_title => '意見の相違';

  @override
  String get dispute_someone => '別のメンバー';

  @override
  String dispute_openBody(String names) {
    return '$names が違うラベルを付けました、レビュー待ち';
  }

  @override
  String get dispute_serverKept => '決まるまでは、先にサーバーに届いた値が残ります。';

  @override
  String get dispute_review => '比べて決める';

  @override
  String get dispute_view => '候補を見る';

  @override
  String get dispute_intro => '各メンバーのラベルを下に表示しています。1つ選んで決めると、決定とメモが全員に共有されます。';

  @override
  String get dispute_pick => 'これを使う';

  @override
  String get dispute_acceptCurrent => '現在の値で決める';

  @override
  String get dispute_current => 'この端末の現在の値';

  @override
  String get dispute_noteLabel => 'メモ（任意）';

  @override
  String get dispute_noteHint => '全メンバーに表示されます';

  @override
  String get dispute_customHint =>
      '自分で直した値で決めるには、ラベリング画面でラベルを編集してから「現在の値で決める」を選んでください。';

  @override
  String get dispute_onlyResolvers => '所有者またはレビュアーが決められます。';

  @override
  String get dispute_resolved => '決定を保存しました';

  @override
  String dispute_failed(String error) {
    return '決定を保存できませんでした: $error';
  }

  @override
  String dispute_resolvedBy(String name) {
    return '$name が決定';
  }

  @override
  String dispute_chose(String name) {
    return '$name のラベルを選択';
  }

  @override
  String get dispute_choseCustom => '編集したラベルを選択';

  @override
  String dispute_note(String note) {
    return 'メモ: $note';
  }

  @override
  String get dispute_dismiss => 'わかりました';

  @override
  String dispute_marks(int count) {
    return '印 $count個';
  }

  @override
  String get dispute_noPreview => 'プレビューなし — ラベリング画面で開いてください';

  @override
  String get review_disputed => '意見の相違';

  @override
  String export_excludeDisputed(int count) {
    return '相違のある$count件を除く';
  }

  @override
  String get export_excludeDisputedHint => 'メンバー間で意見が分かれた項目は、決まるまで除外されます。';

  @override
  String get collab_doubleCheck => 'ブラインド二重ラベリング';

  @override
  String get collab_doubleCheckHint =>
      'この割合の項目を、お互いのラベルが見えない2人のメンバーがラベリングします。一致は合意として記録され、違いはレビュー待ちになります。本当の一致度（κ）が得られます。';

  @override
  String get collab_doubleCheckOff => 'オフ';

  @override
  String collab_doubleCheckOn(int percent) {
    return '項目の$percent%をブラインドで二重にラベリングします。自分がラベルを付けるまで、他のメンバーのラベルは見えません。';
  }

  @override
  String dispute_checkOpenBody(String names) {
    return '二重ラベリングが $names と異なります、レビュー待ち';
  }

  @override
  String quality_doubleCheck(int count, String percent, String kappa) {
    return 'ブラインド二重ラベリング: $count件、一致度 $percent、κ $kappa';
  }

  @override
  String get quality_kappaHint =>
      'κ（コーエンのカッパ）は偶然を超えた一致度です: 1 = 完全一致、0 = 偶然と同程度。1つ選ぶ分類で表示されます。';

  @override
  String get collab_assign => '項目の割り当て';

  @override
  String get collab_assignHint =>
      '選んだメンバーに項目を分けます。二重チェックのサンプルは次のメンバーにも渡ります。割り当ては目安で、編集できる人はどの項目でもラベリングできます。';

  @override
  String get collab_assignOn => '項目が割り当てられています。項目一覧の「自分」で自分の分を見られます。';

  @override
  String collab_assignedCount(int count) {
    return '$count件割り当て';
  }

  @override
  String get itemBrowser_mine => '自分';

  @override
  String get quality_assigned => '割り当て';

  @override
  String get quality_assignedHint => '項目割り当てでのラベル済み / 割り当て件数';

  @override
  String get agent_setupTitle => 'すべてのアプリに一度に';

  @override
  String get agent_setupDesc =>
      'このパソコンの Claude、Claude Code、Cursor、VS Code、Codex を見つけて、それぞれに zae-labeler を追加します。';

  @override
  String get agent_setupNote =>
      '終わったらエージェントアプリを終了して開き直してください。Webページはパソコンのアプリを調べられないため、このコマンド1つで調べます。';

  @override
  String get agent_manualTitle => 'Claude Code、Codex、その他のアプリ（ターミナル）';

  @override
  String get agent_claudeDesktopPart => 'Claude デスクトップアプリ';

  @override
  String get agent_claudeCodePart => 'Claude Code（ターミナル、デスクトップアプリの Code タブ）';

  @override
  String get agent_copilotDesc =>
      'VS Code では、エージェントモードの GitHub Copilot チャットがこれらのツールを使います。';

  @override
  String get agent_troubleTitle => 'つながりませんか？';

  @override
  String get agent_trouble1 =>
      'エージェントアプリを完全に終了して（トレイ/メニューバーからも）開き直してください。補助プログラムはアプリと一緒に起動します。';

  @override
  String get agent_trouble2 =>
      'Claude の 設定 → 拡張機能 で zae-labeler がオンか確認し、新しいチャットを始めてください。';

  @override
  String get sync_permissionDenied =>
      'アクセス権が変わったため、一部の共有プロジェクトを同期できませんでした。ラベルはこの端末に安全に残っています。';

  @override
  String get agent_addTitle => '1. エージェントアプリに zae-labeler を追加';

  @override
  String get agent_addDesc =>
      '使っているアプリのボタンを押して、アプリで確認してください。つながらない場合はアプリを開き直してください。';

  @override
  String get agent_addClaudeHint => 'ファイルを開いて「インストール」。Node.js は不要です。';

  @override
  String get agent_addAppHint => 'Cursor が開きます。「インストール」を押してください。';

  @override
  String get agent_addCopilotHint => 'GitHub Copilot 用。VS Code が開きます。';

  @override
  String get agent_manualDesc => 'ターミナルのツール用、またはこのパソコンのすべてのアプリに一度に追加する場合。';

  @override
  String get agent_desktopTitle => 'ワンクリックで接続';

  @override
  String get agent_desktopDesc =>
      'このパソコンの Claude、Claude Code、Cursor、VS Code、Codex を見つけて、それぞれに zae-labeler を追加します。元の設定は .bak として残ります。';

  @override
  String get agent_desktopButton => 'エージェントアプリを探して接続';

  @override
  String get agent_desktopScanning => 'アプリを探しています…';

  @override
  String get agent_desktopNoNode =>
      'Node.js がインストールされていないため、下の Claude 拡張機能だけが使えます。他のアプリをつなぐには Node.js 18 以降を入れてもう一度試してください。';

  @override
  String get agent_desktopNone =>
      'このパソコンにエージェントアプリが見つかりません。インストールしてからもう一度試してください。';

  @override
  String get agent_desktopRestart => '接続を完了するには、上のアプリを終了して開き直してください。';

  @override
  String get agent_resultAdded => '追加しました';

  @override
  String get agent_resultUpdated => '更新しました（追加済みでした）';

  @override
  String get agent_resultFailed => '設定ファイルを変更できませんでした';

  @override
  String get agent_addEachTitle => 'または1つのアプリに追加';

  @override
  String get agent_otherTitle => '他のアプリもつなぐ';

  @override
  String get agent_otherDesc =>
      'このパソコンの Claude Code、Cursor、VS Code、Codex を見つけて、それぞれに zae-labeler を追加します。元の設定は .bak として残ります。';

  @override
  String get agent_otherButton => '他のアプリを探して接続';

  @override
  String get agent_setupFailed =>
      '補助プログラムに接続できませんでした。エージェントアプリの zae-labeler を更新（もう一度追加）してから試してください。';

  @override
  String get agent_useNowTitle => 'エージェントに頼む';

  @override
  String get agent_addEachDesc => 'Claude 拡張機能、または Cursor / VS Code のボタン。';

  @override
  String get agent_addDescWeb =>
      '使っているアプリのボタンを押して、アプリで確認してください。1つのアプリがつながれば、残りはここでボタン1つで追加できます。';

  @override
  String get agent_noAgentHint =>
      'エージェントアプリがない場合は、自分の API キーでもラベリングできます: レビュー → AI下書き（✨）。';

  @override
  String get agent_resultExtension => 'Claude 拡張機能で接続済み';

  @override
  String get agent_trouble3 =>
      'できれば Chrome か Edge を使ってください。Cursor、VS Code、Claude Code、Codex には Node.js 18 以降も必要です。';

  @override
  String agent_restartApps(String apps) {
    return '接続を完了するには $apps を終了して開き直してください。';
  }

  @override
  String get agent_pressedHint => 'アプリで確認してください。つながると緑になります。';

  @override
  String get agent_stepPermission => 'ブラウザで許可';

  @override
  String get agent_stepPermissionDone => '許可済み';

  @override
  String get agent_stepPermissionDenied => 'ブロックされています — 続けるには許可してください';

  @override
  String get agent_permissionDeniedHow =>
      'アドレスバー左のアイコン → サイトの設定 →「ローカル ネットワーク アクセス」を許可にしてから戻ってください。';

  @override
  String get agent_checkAgain => 'もう一度確認';

  @override
  String get agent_stepAdd => 'エージェントアプリに追加';

  @override
  String get agent_stepAddTodo => '使っているアプリのボタンを押してください';

  @override
  String get agent_stepAddPressed => 'アプリでの確認を待っています';

  @override
  String get agent_stepAddDone => '追加しました';

  @override
  String get agent_stepConnect => 'アプリに接続';

  @override
  String get agent_stepConnectWaiting => 'エージェントアプリを待っています…';

  @override
  String get agent_stepAsk => 'エージェントに頼む';

  @override
  String get agent_stepAskTodo => 'これをエージェントに貼り付けてください';

  @override
  String get agent_stepAskDone => 'エージェントが作業中です';

  @override
  String get agent_allDone => '準備完了';

  @override
  String get agent_stepPermissionAsk => 'ブラウザに聞かれたら「許可」を押してください';

  @override
  String get splash_featClassify => '項目の分類';

  @override
  String get splash_featBox => 'ボックスを描く';

  @override
  String get splash_featSeg => '領域を塗る';

  @override
  String get splash_featAgent => 'AI下書き';

  @override
  String get splash_or => 'または';

  @override
  String get splash_subline => 'データはサーバーにアップロードされず、端末の中だけに保存されます。';

  @override
  String get splash_featPolygon => 'ポリゴンで囲む';

  @override
  String get splash_featKeypoint => 'キーポイントを打つ';

  @override
  String get splash_featTimeseries => 'テキスト、時間範囲';

  @override
  String get splash_featCollab => 'みんなでラベリング';

  @override
  String get splash_featReview => 'レビューと比較';

  @override
  String get splash_featExport => 'COCO、YOLO で書き出し';

  @override
  String get common_clear => 'クリア';

  @override
  String get projectList_statProjects => 'プロジェクト';

  @override
  String get projectList_statActive => '進行中';

  @override
  String projectList_statDone(int percent) {
    return 'ラベル済み ($percent%)';
  }

  @override
  String data_acceptsTitle(String kind) {
    return '$kind で開けるデータ';
  }

  @override
  String data_skippedByFormat(int count, String kind) {
    return '$kind で開けない$count件のファイルをスキップしました。';
  }

  @override
  String data_incompatible(int count, String kind) {
    return '$count件は $kind で開けません。';
  }

  @override
  String get data_removeIncompatible => 'それらを削除';

  @override
  String data_removedIncompatible(int count) {
    return '$count件を削除しました。';
  }

  @override
  String get data_incompatibleRow => 'この種類のラベリングでは開けません';

  @override
  String labeling_incompatibleTitle(String kind) {
    return '$kind ではこのファイルを開けません';
  }

  @override
  String labeling_incompatibleBody(String type) {
    return '$type ファイルはここではラベリングできません。プロジェクト設定で削除するか、次の項目に進んでください。';
  }

  @override
  String get keypoint_pointsTitle => '点';

  @override
  String get segmentation_toolsTitle => 'ツール';

  @override
  String get status_aiDraft => 'AI下書き';

  @override
  String labeling_aiDraftTitle(String agent) {
    return '$agent による提案';
  }

  @override
  String get labeling_aiDraftBody => '確認してください。正しければ確定、違っていれば直してから確定します。';

  @override
  String get labeling_aiDraftEdited => '編集済み';

  @override
  String get labeling_aiConfirmNext => '確定して次へ';

  @override
  String get review_aiAccuracy => 'AI下書きの正確さ';

  @override
  String review_aiAcceptRate(int percent, int count) {
    return '$percent% がそのまま採用（承認 $count件）';
  }

  @override
  String get review_aiNoneConfirmed => 'まだ承認したものはありません';

  @override
  String get review_aiAsIs => 'そのまま採用';

  @override
  String get review_aiEdited => '人が修正';

  @override
  String get review_aiPending => '待機中';

  @override
  String get agent_disconnectTitle => '接続を解除';

  @override
  String get agent_disconnectDesc =>
      'このパソコンのエージェントアプリ（Claude、Cursor、VS Code、Codex）から zae-labeler を外し、ここでの接続もオフにします。エージェントの契約は解約されません。';

  @override
  String get agent_disconnectButton => 'エージェントアプリとの接続を解除';

  @override
  String get agent_disconnectConfirmTitle => 'エージェントとの接続を解除しますか？';

  @override
  String get agent_disconnectConfirmBody =>
      'エージェントはプロジェクトを読んだりラベルを追加したりできなくなります。プロジェクトとラベルは残り、いつでもまた接続できます。';

  @override
  String get agent_disconnectConfirm => '接続を解除';

  @override
  String get agent_disconnectManual =>
      '補助プログラムがないとブラウザはアプリの設定を変えられません。ターミナルでこれを実行するか、各アプリの MCP 設定から「zae-labeler」を削除してください。';

  @override
  String get agent_disconnectFailed => '補助プログラムに接続できませんでした。下のコマンドを試してください。';

  @override
  String get agent_disconnectNone => 'このパソコンで接続されていたエージェントアプリはありません。';

  @override
  String agent_disconnectRestart(String apps) {
    return '接続解除を完了するには $apps を終了して開き直してください。';
  }

  @override
  String get agent_resultRemoved => '接続を解除しました';

  @override
  String get agent_resultNotRegistered => '接続されていませんでした';

  @override
  String get agent_resultRemoveExtension =>
      'Claude で削除してください: 設定 → 拡張機能 → zae-labeler';

  @override
  String collabSetup_shareRequested(String email) {
    return 'Google アカウント（$email）を保存しました。所有者がアプリを開いてフォルダを共有すると、ダウンロードできます。';
  }

  @override
  String collabSetup_sharedMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ドライブのフォルダをメンバー$count人と共有しました',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_shareMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'メンバー$count人と共有',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_shareMembersHint =>
      'Google ドライブをつないだメンバーが待っています。プロジェクトフォルダの閲覧権限が付与されます。';

  @override
  String get collabSetup_ownerUploads =>
      '所有者がデータファイルを自分の Google ドライブにアップロードして共有します。';

  @override
  String get collabSetup_memberDriveHint =>
      'ダウンロードするには Google アカウントをつなぎます。初回は、ドライブの画面ですべてのファイルを選択してください（アプリは選んだファイルだけを読み取ります）。';

  @override
  String get collabSetup_driveWebOnly =>
      'データファイルはWeb版で Google ドライブを通じて共有されます。ここでは同じファイルを自分でつないでください。';

  @override
  String get collabSetup_linkShare => 'リンクを知っている人は誰でもダウンロード可';

  @override
  String get collabSetup_linkShareHint =>
      'メンバーは Google にログインせずにダウンロードできます。フォルダのリンクを知っている人は誰でもファイルを見られます。';

  @override
  String collabSetup_driveUsage(String size) {
    return '所有者の Google ドライブに $size 保存';
  }

  @override
  String get drive_p_quotaExceeded => 'Google ドライブの容量がいっぱいです。';

  @override
  String get driveBackup_title => 'Google ドライブ保管';

  @override
  String get driveBackup_intro =>
      'このプロジェクトのデータファイルを Google ドライブの「ZAE Labeler」フォルダに保管し、他の端末でダウンロードできます。';

  @override
  String get driveBackup_connect => 'Google ドライブをつなぐ';

  @override
  String driveBackup_status(int here, int drive, int total) {
    return 'この端末 $here、ドライブ $drive、合計 $total';
  }

  @override
  String driveBackup_upload(int count) {
    return 'ドライブにアップロード（$count）';
  }

  @override
  String driveBackup_download(int count) {
    return 'ここにダウンロード（$count）';
  }

  @override
  String get driveBackup_synced => 'すべて同期されています。';

  @override
  String driveBackup_missing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件はこの端末にもドライブにもありません。',
    );
    return '$_temp0';
  }

  @override
  String get driveBackup_webOnly => 'Google ドライブ保管はWeb版で使えます。';

  @override
  String get projectTile_drive => 'Google ドライブ保管';

  @override
  String get projectTile_driveHint => '自分の端末間でデータファイルを受け渡し';

  @override
  String get fmt_vocXml => 'Pascal VOC XML';

  @override
  String get fmt_vocXml_desc =>
      '画像ごとに Annotations/ に XML（ピクセル単位のボックス）。TensorFlow、MMDetection など多くの検出ツールで使えます。';

  @override
  String get fmt_conll => 'CoNLL（BIO）';

  @override
  String get fmt_conll_desc => '1行に1トークンと B-/I-/O タグ、文の間は空行。NERの学習用。';

  @override
  String get fmt_labelStudio => 'Label Studio JSON';

  @override
  String get fmt_labelStudio_desc =>
      'Label Studio が読み込めるタスク一覧。別のラベリングツールで続きを作業できます。';

  @override
  String get fmt_huggingFace => 'Hugging Face データセット';

  @override
  String get fmt_huggingFace_desc =>
      'datasets.load_dataset(\"imagefolder\") 用のファイル + metadata.jsonl。テキスト範囲は tokens と ner_tags。';

  @override
  String get prediction_asConfirmed => '確定ラベルとして保存';

  @override
  String predict_newClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このプロジェクトにないクラスが$count個あります',
    );
    return '$_temp0';
  }

  @override
  String get predict_addClasses => 'プロジェクトのクラスに追加';

  @override
  String predict_skipNewClass(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'それを使う$count件はスキップされます',
    );
    return '$_temp0';
  }

  @override
  String get predict_confirmedKept =>
      '通常のラベルとして保存します（AI下書きの印なし）。承認済みのラベルは変わりません。';

  @override
  String get export_preview => 'プレビュー';

  @override
  String get export_previewEmpty => 'まだラベルがありません — 空の書き出しはこのようになります。';

  @override
  String get export_previewFailed => 'プレビューを作れませんでした。';

  @override
  String export_previewMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ほか$countファイル',
    );
    return '$_temp0';
  }

  @override
  String common_showAllCount(int count) {
    return 'すべて表示（$count）';
  }

  @override
  String get common_collapse => '折りたたむ';

  @override
  String projectImport_withLabels(String name, int count) {
    return '$name をラベル$count件と一緒に読み込みました。';
  }

  @override
  String get bbox_classForNew => '新しいボックス';

  @override
  String get bbox_classForSelected => 'このボックス';

  @override
  String get bbox_nextBox => '次のボックス（Tab）';

  @override
  String get bbox_duplicate => '複製';

  @override
  String get bbox_zoomToBox => 'ボックスに拡大';

  @override
  String get bbox_reviewDone => 'すべてのボックスを確認しました';

  @override
  String get shortcut_nudgeBox => '選択したボックスを少し動かす（Shift: 大きく）';

  @override
  String get shortcut_cycleBoxes => 'ボックスを拡大して順に見る';

  @override
  String get guide_title => 'ラベリングの使い方';

  @override
  String get guide_open => '使い方を見る';

  @override
  String guide_banner(String kind) {
    return '$kind のラベリングは初めてですか？1分でわかる使い方を見ましょう';
  }

  @override
  String get guide_next => '次へ';

  @override
  String get guide_prev => '前へ';

  @override
  String get guide_done => '始める';

  @override
  String get guide_skip => 'スキップ';

  @override
  String get guide_sampleClasses => '車,人,信号';

  @override
  String get guide_box1_t => 'ドラッグで描く';

  @override
  String get guide_box1_b => 'クラスを選び、物体の角から反対の角までドラッグします。';

  @override
  String get guide_box2_t => 'クラスはすぐに直せます';

  @override
  String get guide_box2_b => 'クラスを間違えたら、そのボックスのタグをタップして選び直します。';

  @override
  String get guide_box3_t => 'タップで選択して調整';

  @override
  String get guide_box3_b => 'ボックスをタップするとハンドルが出ます。ドラッグで大きさや位置を変え、チップでクラスを変えます。';

  @override
  String get guide_box4_t => '重なったボックスの選び方';

  @override
  String get guide_box4_b =>
      '重なった場所をタップすると、まず一番小さいボックスが選ばれます。同じ場所をもう一度タップすると順に切り替わります。';

  @override
  String get guide_box5_t => '1つずつ確認';

  @override
  String get guide_box5_b => '「次のボックス」で各ボックスを順に拡大します。AI下書きや他の人の作業を確認するときに便利です。';

  @override
  String get guide_zoom_t => '拡大して正確に';

  @override
  String get guide_zoom_bTouch =>
      '2本指でピンチして拡大、移動します。描いたりサイズを変えたりする間は、ルーペが指の下を見せます。長押しでクイックメニュー。';

  @override
  String get guide_zoom_bDesktop =>
      'スクロールで拡大し、ホイールを押したままドラッグで移動します（トラックパッドはピンチ）。右クリックでクイックメニュー。';

  @override
  String get guide_nav_t => '次の項目へ';

  @override
  String get guide_nav_bTouch =>
      '下の「次へ」を使います。真ん中の番号をタップすると全項目の一覧が開きます。すべて自動で保存されます。';

  @override
  String get guide_nav_bDesktop =>
      '← → で移動、N でラベルのない次の項目へ。? ですべてのショートカットを表示。すべて自動で保存されます。';

  @override
  String get guide_poly1_t => '点をクリックして囲む';

  @override
  String get guide_poly1_b => '物体の輪郭に沿ってタップします。最初の点をもう一度タップすると図形が閉じます。';

  @override
  String get guide_poly2_t => '点と図形を調整';

  @override
  String get guide_poly2_b => '図形をタップして選び、点をドラッグで移動、内側をドラッグで図形全体を移動します。';

  @override
  String get guide_point1_t => '名前付きの点を順に置く';

  @override
  String get guide_point1_b => '点の名前を選んで画像をタップします。次の空いている点が自動で選ばれます。';

  @override
  String get guide_point2_t => '点を動かす';

  @override
  String get guide_point2_b => '置いた点はドラッグで動かせます。見えない点は隠れていると印を付けられます。';

  @override
  String get guide_mask1_t => 'ブラシで塗る';

  @override
  String get guide_mask1_b => 'クラスを選んで物体を塗ります。はみ出したら消しゴムで消します。';

  @override
  String get guide_mask2_t => '塗りつぶしと輪郭トレース';

  @override
  String get guide_mask2_b =>
      '塗りつぶしはタップした場所の似た領域を一度に塗ります。輪郭トレースは点を置くと境界に吸着し、内側を塗ります。';

  @override
  String get guide_cls1_t => 'クラスを選ぶ';

  @override
  String get guide_cls1_b => '合うクラスをタップすると次の項目に進みます（設定でオフにできます）。';

  @override
  String get guide_text1_t => '語をドラッグ';

  @override
  String get guide_text1_b => 'テキストの語をドラッグしてから、クラスをタップします。';

  @override
  String get guide_text2_t => '範囲を編集';

  @override
  String get guide_text2_b => '印の付いた範囲をタップして選びます。別のクラスをタップで変更、または削除します。';

  @override
  String get guide_series1_t => 'グラフで範囲をドラッグ';

  @override
  String get guide_series1_b => 'クラスを選び、グラフをドラッグして範囲に印を付けます。';

  @override
  String get guide_series2_t => '範囲を編集';

  @override
  String get guide_series2_b => '印の付いた範囲をタップして選びます。別のクラスをタップで変更、または削除します。';

  @override
  String get guide_title_project => '新しいプロジェクトの作り方';

  @override
  String get guide_title_review => 'レビュー画面の使い方';

  @override
  String get guide_title_collab => '共同作業の使い方';

  @override
  String get guide_pc1_t => '名前とラベリングの種類';

  @override
  String get guide_pc1_b => '名前を付けて作業の種類を選びます。種類に合うデータだけ受け付けます。';

  @override
  String get guide_pc2_t => 'データを入れる';

  @override
  String get guide_pc2_bTouch =>
      '「ファイルを選択」か「フォルダを選択」を使います。ZIPは展開され、Webアドレスの一覧を貼り付けることもできます。データはこの端末に保存されます。';

  @override
  String get guide_pc2_bDesktop =>
      'ファイル、フォルダ、ZIPをウィンドウにドラッグするか、ボタンを使います。Webアドレスの一覧を貼り付けることもできます。データはこの端末に保存されます。';

  @override
  String get guide_pc3_t => 'クラス（名前）を決める';

  @override
  String get guide_pc3_b =>
      'ファイル名から見つけた候補をタップして追加し、ドラッグで並べ替えます。最初の9個は1〜9キーで選べます。';

  @override
  String get guide_pc4_t => 'ラベリング開始';

  @override
  String get guide_pc4_b => 'プロジェクトカードの「ラベリング」をタップして始めます。保存は自動です。';

  @override
  String get guide_rv1_t => 'ひと目で把握';

  @override
  String get guide_rv1_b => '概要でどれだけラベルが付いたかを見ます。絞り込みで必要な項目だけ表示します。';

  @override
  String get guide_rv2_t => '承認 / 要修正の印';

  @override
  String get guide_rv2_bTouch => '項目を右にスワイプで承認、左で要修正にします。要修正にはメモを残せます。';

  @override
  String get guide_rv2_bDesktop => '↑↓ で移動し、A で承認、F で要修正。Enter で項目を開いてすぐに直せます。';

  @override
  String get guide_rv3_t => 'AI下書き';

  @override
  String get guide_rv3_b =>
      'AIが付けたラベルや他のツールから読み込んだラベルは「AI下書き」と表示されます。一つずつ開いて、合っていれば承認、違えば直します。';

  @override
  String get guide_rv4_t => '書き出し';

  @override
  String get guide_rv4_b => '形式を選ぶとプレビューを見てダウンロードできます。複数選ぶと1つのZIPにまとまります。';

  @override
  String get guide_cb1_t => '招待リンクを送る';

  @override
  String get guide_cb1_b => '権限を選んで招待リンクを作ります。リンクは7日間使えます。';

  @override
  String get guide_cb2_t => '権限';

  @override
  String get guide_cb2_b =>
      '編集：ラベル付けできます。レビュー：意見の相違も決めます。閲覧：見るだけです。メンバー一覧でいつでも変えられます。';

  @override
  String get guide_cb3_t => 'データを共有';

  @override
  String get guide_cb3_b =>
      '所有者がデータを自分の Google ドライブにアップロードし、メンバーがダウンロードします。同じファイルを持つメンバーは直接つなげます。';

  @override
  String get guide_cb4_t => '意見の相違を決める';

  @override
  String get guide_cb4_b =>
      '2人が同じ項目に違うラベルを付けると「レビュー待ち」になります。所有者かレビュアーがレビュー画面で残す方を選びます。';

  @override
  String get guide_sampleProject => '道路の物体検出';

  @override
  String get askAi_title => 'AIに聞く';

  @override
  String get askAi_intro =>
      'このプロジェクト(進み具合、例が足りないクラス、先に見る項目、チームの品質)やアプリの使い方を聞いてください。';

  @override
  String get askAi_privacy =>
      'プロジェクト名、クラス、件数、ファイル名、ラベルがこの端末から Anthropic に送られます。データファイルは送りません。料金はキーのアカウントに請求されます。';

  @override
  String get askAi_hint => '質問を入力';

  @override
  String get askAi_send => '送信';

  @override
  String get askAi_new => '新しい会話';

  @override
  String get askAi_thinking => '考えています…';

  @override
  String askAi_usingTool(String tool) {
    return '$toolを確認しています…';
  }

  @override
  String askAi_usedTools(String tools) {
    return '確認した情報: $tools';
  }

  @override
  String get askAi_toolStatus => '進み具合';

  @override
  String get askAi_toolProject => 'プロジェクト設定';

  @override
  String get askAi_toolQuality => 'チームの品質';

  @override
  String get askAi_toolActivity => '最近の作業';

  @override
  String get askAi_toolItems => '項目一覧';

  @override
  String get askAi_q1 => 'どこまで進んでいて、次に何をすればいい？';

  @override
  String get askAi_q2 => '例が足りないクラスはある？';

  @override
  String get askAi_q3 => '何から確認すればいい？';

  @override
  String get askAi_q4 => 'チームのラベル品質はどう？';

  @override
  String get askAi_truncated => '回答が長いため途中で切れました。';

  @override
  String get askAi_keyNeeded => 'AIに聞くには Anthropic API キーを入力してください。';

  @override
  String get askAi_saveKey => 'キーを保存';

  @override
  String get askAi_errorAuth => 'API キーが拒否されました。キーを確認してください。';

  @override
  String get askAi_errorNetwork => 'Anthropic に接続できませんでした。インターネット接続を確認してください。';

  @override
  String get askAi_errorBusy => 'Anthropic が混み合っています。少し待ってからもう一度お試しください。';

  @override
  String get askAi_errorRefusal => 'Claude はこの質問に答えませんでした。別の聞き方を試してください。';

  @override
  String askAi_error(String error) {
    return '回答を受け取れませんでした: $error';
  }

  @override
  String get driveAuto_switch => '自動で保管';

  @override
  String get driveAuto_switchHint =>
      'Drive に接続中は新しいファイルをすぐにアップロードします。ほかの端末で開くと、足りないファイルのダウンロードを案内します。';

  @override
  String driveAuto_uploading(int done, int total) {
    return 'Drive にアップロード中 $done/$total';
  }

  @override
  String driveAuto_downloading(int done, int total) {
    return 'Drive からダウンロード中 $done/$total';
  }

  @override
  String get driveAuto_failed => 'Drive の同期に失敗しました。';

  @override
  String driveAuto_missingHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'この端末にないファイルが $count 件あります。',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_download => 'Drive からダウンロード';

  @override
  String driveAuto_notUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'まだ Drive にないファイルが $count 件あります。',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_connectUpload => '接続してアップロード';

  @override
  String get myPage_title => 'マイページ';

  @override
  String get myPage_work => '自分の作業';

  @override
  String get myPage_noWork => 'この端末に記録された作業はまだありません。';

  @override
  String get myPage_last7 => '直近 7 日';

  @override
  String get myPage_last30 => '直近 30 日';

  @override
  String get myPage_activeDays => '作業した日(30 日)';

  @override
  String myPage_breakdown(int labels, int reviews, int ai) {
    return '直近 30 日: ラベル $labels、レビュー $reviews、AI、エージェント $ai';
  }

  @override
  String myPage_lastWork(String when) {
    return '最後の作業 $when';
  }

  @override
  String get myPage_workHint => 'この端末に残っている作業履歴から数えます。';

  @override
  String get myPage_twoWeeksAgo => '2 週間前';

  @override
  String get myPage_today => '今日';

  @override
  String myPage_projects(int count) {
    return '自分のプロジェクト ($count)';
  }

  @override
  String get myPage_noProjects => 'まだプロジェクトがありません。';

  @override
  String myPage_progress(int done, int total) {
    return 'ラベル $done/$total';
  }

  @override
  String get myPage_personal => '個人';

  @override
  String get myPage_shared => '共同作業';

  @override
  String myPage_myWork(int count) {
    return '自分の作業 $count 件(30 日)';
  }

  @override
  String get myPage_device => 'この端末';

  @override
  String myPage_deviceCounts(int projects, int items) {
    return 'プロジェクト $projects 件、項目 $items 件';
  }

  @override
  String myPage_storage(String used, String quota) {
    return 'このブラウザーで $quota 中 $used を使用';
  }

  @override
  String get myPage_persisted => '空き容量が少なくなっても、ブラウザーはこのデータを削除しません。';

  @override
  String get myPage_notPersisted =>
      '空き容量が少なくなると、ブラウザーがこのデータを削除することがあります。クラウド同期をオンにするとコピーが残ります。';

  @override
  String get myPage_deviceHint =>
      'データファイル(画像、テキストなど)は、Google Drive に保管しない限りこの端末にだけあります。';

  @override
  String get myPage_persist => 'ブラウザーに保持を依頼';

  @override
  String get myPage_persistDenied =>
      '今回はブラウザーが許可しませんでした。サイトの利用頻度などでブラウザーが判断します。';

  @override
  String get clearDevice_title => 'この端末を空にする';

  @override
  String get clearDevice_confirm =>
      'まず変更をすべてアップロードしてから、この端末のプロジェクト、ラベル、データファイルを削除し、プロジェクトとラベルをクラウドから取り直します。Google Drive に保管していないデータファイルは選び直す必要があります。';

  @override
  String get clearDevice_action => '空にする';

  @override
  String get clearDevice_done => 'この端末を空にして、プロジェクトを取り直しました。';

  @override
  String get clearDevice_failed => '変更をアップロードできなかったため、何も削除していません。';

  @override
  String get clearDevice_hint => '空き容量を増やします。プロジェクトとラベルはクラウドから取り直します。';

  @override
  String get askAi_toolHowTo => '使い方ガイド';

  @override
  String get askAi_q5 => 'このプロジェクトをYOLOで書き出すには?';

  @override
  String get feedback_menu => 'ご意見、機能リクエストを送る';

  @override
  String get feedback_title => 'ご意見、機能リクエスト';

  @override
  String get feedback_intro => 'ほしい機能や不便だった点を教えてください。開発者がすべて読みます。';

  @override
  String get feedback_kindFeature => '機能リクエスト';

  @override
  String get feedback_kindProblem => '不便、問題';

  @override
  String get feedback_kindOther => 'その他';

  @override
  String get feedback_hint =>
      '何があると助かりますか? 例: 「デスクトップアプリでもデータファイルを Google Drive に保管したい」';

  @override
  String get feedback_privacy =>
      '返信できるよう、アカウントのメールアドレスと端末の種類、アプリの言語も送ります。ほかのユーザーには表示されません。';

  @override
  String get feedback_send => '送信';

  @override
  String get feedback_sent => '送っていただきありがとうございます!';

  @override
  String get feedback_failed => '送信できませんでした。接続を確認してもう一度お試しください。';

  @override
  String get feedback_signInNeeded => 'アプリから送るにはログインしてください。返信できます。';

  @override
  String get feedback_github => 'GitHub に投稿する';

  @override
  String get feedback_githubPublic =>
      'GitHub の Issue は公開されます。個人情報やデータは書かないでください。';

  @override
  String get feedback_none => 'まだ届いたご意見はありません。';

  @override
  String get feedback_adminSection => 'ご意見、機能リクエスト';

  @override
  String get feedback_wantDesktopDrive => 'デスクトップアプリでも使いたい';

  @override
  String get feedback_desktopDriveText =>
      'デスクトップアプリでもデータファイルを Google Drive に保管したいです。';

  @override
  String askAi_actApprove(Object count) {
    return '$count件を承認済みにする';
  }

  @override
  String askAi_actNeedsFix(Object count) {
    return '$count件を要修正で差し戻す';
  }

  @override
  String askAi_actClear(Object count) {
    return '$count件の確認マークを消す';
  }

  @override
  String askAi_actOpen(Object name) {
    return 'ラベリング画面で開く: $name';
  }

  @override
  String get askAi_actAutoLabel => 'ラベルのない項目に AI 自動ラベリングを開く';

  @override
  String askAi_actNote(Object note) {
    return 'メモ: $note';
  }

  @override
  String askAi_actMore(Object count) {
    return 'ほか$count件';
  }

  @override
  String askAi_actSkipped(Object count) {
    return '$count件は除きました(見つからない、まだラベルがない、すでにマーク済み)。';
  }

  @override
  String get askAi_actRun => '実行';

  @override
  String get askAi_actOpenButton => '開く';

  @override
  String get askAi_actDismiss => 'やめる';

  @override
  String get askAi_actDone => '完了しました。';

  @override
  String get askAi_actDismissed => '実行しませんでした。';

  @override
  String get askAi_actFailed => '実行できませんでした。確認、統計画面からもう一度お試しください。';

  @override
  String get askAi_toolPropose => '提案';

  @override
  String get projectTile_askAiHint => '進み具合、品質、使い方を質問';

  @override
  String get feedback_respond => '状況、返信';

  @override
  String get feedback_delete => '削除';

  @override
  String get feedback_statusReceived => '受付';

  @override
  String get feedback_statusReviewing => '確認中';

  @override
  String get feedback_statusPlanned => '予定';

  @override
  String get feedback_statusDone => '完了';

  @override
  String get feedback_statusDeclined => '見送り';

  @override
  String get feedback_replyHint => '送信者に表示される一行の返信(任意)';

  @override
  String get feedback_replyVisible => '返信は送信者のマイページに表示されます。メールアドレスは表示されません。';

  @override
  String get feedback_replySave => '保存';

  @override
  String get feedback_requestThis => 'これがほしい';

  @override
  String get feedback_mineTitle => '自分の意見';

  @override
  String get feedback_mineSend => '意見を送る';

  @override
  String get feedback_mineEmpty => 'まだ意見を送っていません。不便な点やほしい機能を教えてください。';

  @override
  String get feedback_mineIntro => '送った意見と対応状況です。';

  @override
  String feedback_mineReply(Object reply) {
    return '返信: $reply';
  }

  @override
  String get feedback_wantFormat => 'ほかの形式も入れたい';

  @override
  String feedback_dataFormatText(Object kind) {
    return '$kindでこんなファイルも入れたい: ';
  }

  @override
  String get feedback_noFormat => 'ほしい形式がありませんか?';

  @override
  String get feedback_exportFormatText => 'この形式でもエクスポートしたい: ';

  @override
  String get feedback_importFormatText => 'この形式の予測結果も取り込みたい: ';

  @override
  String get feedback_wantMode => 'ほしいラベリングがありませんか?';

  @override
  String get feedback_labelingModeText => 'こんなラベリングもしたい: ';

  @override
  String get askAi_actRequest => '機能リクエストを送る';

  @override
  String get feedback_wait => '少し待ってからもう一度送ってください(1分に1回)。';

  @override
  String get feedback_duplicate => '同じ意見はすでに届いています。ありがとうございます!';

  @override
  String get feedback_guestNote => 'ログインしなくても送れます。返信はこの端末のマイページ「自分の意見」で見られます。';

  @override
  String get feedback_report => '報告';

  @override
  String feedback_errorText(Object message) {
    return 'こんな問題がありました: $message';
  }

  @override
  String agentProposal_title(Object count) {
    return 'PCエージェントの提案(待機中 $count件)';
  }

  @override
  String timeSpan_formatColumn(String column, int total) {
    return '$total 列のうち $column 列だけを表示します';
  }

  @override
  String timeSpan_columnNth(int n) {
    return '$n 番目の';
  }

  @override
  String get timeSpan_formatIndex => '時刻、番号らしき列は飛ばしました';

  @override
  String timeSpan_formatSkipped(int count) {
    return '空または数値でないセル $count 個を飛ばしました';
  }

  @override
  String timeSpan_formatRagged(int count) {
    return 'セル数が異なる行が $count 行あります';
  }

  @override
  String get nav_guide => 'ガイド';

  @override
  String get nav_feedback => 'ご意見';

  @override
  String get nav_admin => '運営';

  @override
  String get nav_label => 'メインメニュー';

  @override
  String get projectTile_notStarted => '未着手';

  @override
  String projectTile_members(int count) {
    return 'メンバー $count人';
  }

  @override
  String get nav_agent => 'PC 連携';

  @override
  String get projectList_newMenu => 'ほかの追加方法';

  @override
  String get projectList_createNew => '新規作成';

  @override
  String get nav_todo => 'やること';

  @override
  String get nav_activity => 'アクティビティ';

  @override
  String get todo_attention => '確認が必要';

  @override
  String get todo_continue => '続きから';

  @override
  String todo_conflicts(int count) {
    return 'ラベルの食い違い $count件';
  }

  @override
  String todo_warnings(int count) {
    return '警告 $count件';
  }

  @override
  String get todo_setup => '共同作業の設定を完了';

  @override
  String get todo_empty => '今やることはありません。';

  @override
  String get todo_emptyHint => 'ラベル付けを始めたプロジェクトがここに集まり、続きから作業できます。';

  @override
  String get activityFeed_hint => 'すべてのプロジェクトの最近の作業';

  @override
  String todo_remaining(int count) {
    return '残り $count件';
  }

  @override
  String get todo_resume => '続ける';

  @override
  String get todo_recent => '最近のアクティビティ';

  @override
  String get todo_seeAll => 'すべて見る';

  @override
  String get todo_allClear => '確認事項はありません。';

  @override
  String get todo_noContinue => 'ラベル付けを始めたプロジェクトがここに表示されます。';

  @override
  String get todo_goProjects => 'プロジェクトへ';

  @override
  String get nav_models => 'モデル';

  @override
  String get hub_title => 'AI モデル';

  @override
  String get hub_intro => 'ラベル付けを手伝う AI をつなぎ、プロジェクトにすぐ使えます。';

  @override
  String get hub_connected => 'つないだ AI';

  @override
  String get hub_claudeTitle => 'Claude (Anthropic API)';

  @override
  String get hub_claudeDesc => '画像やテキストを見てラベルを提案します。自分の API キーでこの端末から直接呼び出します。';

  @override
  String get hub_keySet => 'キーを入力';

  @override
  String get hub_keyChange => 'キーを変更';

  @override
  String get hub_agentTitle => 'PC エージェント (MCP)';

  @override
  String get hub_agentDesc =>
      'Claude Desktop や Cursor など、使っているエージェントがデータを見てラベルを提案します。';

  @override
  String get hub_agentOpen => '接続設定';

  @override
  String get hub_importTitle => '自分のモデルの予測';

  @override
  String get hub_importDesc =>
      '自分で動かしたモデルの結果（COCO、YOLO、JSON など）を取り込み、検収画面で確認します。';

  @override
  String get hub_pickProject => 'プロジェクトを選ぶ';

  @override
  String get hub_apply => 'プロジェクトに使う';

  @override
  String get hub_importPredictions => '予測を取り込む';

  @override
  String get hub_unsupportedMode => 'この種類はまだ AI 自動ラベル付けに対応していません';

  @override
  String get hub_noProjects => 'プロジェクトを作るとここで AI を使えます。';

  @override
  String get hub_statusReady => '利用可能';

  @override
  String get hub_statusNeedsKey => 'キーが必要';

  @override
  String get hub_statusOff => '未接続';

  @override
  String get hub_statusUnsupported => 'パソコンのみ';

  @override
  String get local_title => 'オープンモデル';

  @override
  String get local_intro =>
      'Apache、MIT ライセンスのモデルをこのブラウザに取り込んで使います。ファイルは端末の外に出ません。';

  @override
  String get local_runsHere =>
      'この端末で実行し、ファイルはどこにも送りません。初回はモデルのダウンロードに時間がかかります。';

  @override
  String get local_taskClassify => '分類';

  @override
  String get local_taskDetect => 'ボックス';

  @override
  String get local_taskCoco => 'ボックス、80種';

  @override
  String get local_descClassify => '学習なしでクラス名だけで画像を分類します。';

  @override
  String get local_descDetect => 'クラス名で物体を探してボックスを付けます。';

  @override
  String get local_descCoco =>
      'よくある物体80種（person, car, dog…）を探します。クラス名は英語にしてください。';

  @override
  String local_sizeApprox(int mb) {
    return '約 ${mb}MB';
  }

  @override
  String local_size(int mb) {
    return '${mb}MB';
  }

  @override
  String get local_download => 'ダウンロード';

  @override
  String get local_remove => '削除';

  @override
  String local_downloading(int pct) {
    return 'ダウンロード中 $pct%';
  }

  @override
  String get local_ready => 'ダウンロード済み';

  @override
  String get local_failed => 'ダウンロード失敗';

  @override
  String get local_webOnly => 'Web アプリ（Chrome、Edge）で使えます。';

  @override
  String get local_desktopHint =>
      'そこでAIに先にラベルを付けさせると、ラベルはこのアプリとスマホに同期され、Drive保管をオンにするとファイルも届きます。';

  @override
  String get segmentation_toolSmart => 'AI選択';

  @override
  String get segmentation_smartHint => '物体を押すと AI が領域を塗ります。点を追加して調整します。';

  @override
  String segmentation_smartModel(String model) {
    return '$model (CPU)';
  }

  @override
  String get segmentation_smartBusy => '領域を探しています…';

  @override
  String segmentation_smartFailed(String error) {
    return 'AI選択に失敗: $error';
  }

  @override
  String get local_taskSegment => '領域';

  @override
  String get local_descSegment => '「AI 選択」ツール用です。物体を押すと領域を切り出します。';

  @override
  String get segmentation_smartAdd => '追加';

  @override
  String get segmentation_smartSubtract => '除外';

  @override
  String segmentation_smartPoints(int count) {
    return '点 $count 個';
  }

  @override
  String get segmentation_smartDone => '完了';

  @override
  String get segmentation_smartCancel => '取り消し';

  @override
  String segmentation_smartModelGpu(String model) {
    return '$model (GPU)';
  }

  @override
  String get shortcut_smartSubtract => 'AI選択: その部分を除外';

  @override
  String get key_click => 'クリック';

  @override
  String get local_gpuTitle => 'GPU アクセラレーション (WebGPU)';

  @override
  String get local_gpuDesc => '高速ですが、ダウンロードが約4倍になります。失敗時は CPU で実行します。';

  @override
  String get local_gpuUnavailable => 'このブラウザは非対応のため CPU で実行します。';

  @override
  String get local_gpuPhone => 'スマートフォンでは初期設定でオフです。';

  @override
  String get local_deviceTitle => 'この端末:';

  @override
  String local_deviceGpu(String name) {
    return 'GPU $name';
  }

  @override
  String local_deviceMemory(String gb) {
    return 'メモリ ${gb}GB';
  }

  @override
  String local_deviceFree(String size) {
    return '空き $size';
  }

  @override
  String get local_fitOk => 'この端末で動きそう';

  @override
  String get local_fitHard => 'この端末には重そう';

  @override
  String get local_whyNoSpace => '空き容量不足';

  @override
  String get local_whyLowSpace => '空き容量わずか';

  @override
  String get local_whyLowMemory => 'メモリが足りないかも';

  @override
  String get local_whyPhone => 'スマホには重いかも';

  @override
  String get local_whySlowCpu => 'GPUなしでは遅いかも';

  @override
  String get local_test => 'テスト実行';

  @override
  String get local_testRunning => 'テスト実行中…';

  @override
  String local_testOk(String sec, String device) {
    return 'テスト成功、$sec秒、$device';
  }

  @override
  String local_testFailed(String error) {
    return 'テスト失敗: $error';
  }

  @override
  String get projectList_statToday => '今日のラベル';

  @override
  String get projectList_statAttention => '要確認';

  @override
  String todo_todayDone(int count) {
    return '今日 $count 件ラベル';
  }

  @override
  String todo_moreActive(int count) {
    return 'ほかに進行中 $count 件';
  }

  @override
  String get local_groupClassify => '項目ごとに分類';

  @override
  String get local_groupBox => 'ボックス';

  @override
  String get local_groupRegion => '領域を塗る、ポリゴン';

  @override
  String local_groupFits(int count) {
    return 'あなたのプロジェクト $count 件で使えます';
  }

  @override
  String get local_groupNoFit => 'まだ合うプロジェクトはありません';

  @override
  String get local_recommended => 'おすすめ';

  @override
  String hub_lastUse(String project, int count, String when) {
    return '最近の適用: $project、提案 $count 件、$when';
  }

  @override
  String get configPage_defaultName => '新しいプロジェクト';

  @override
  String configPage_classExamples(String examples) {
    return '例: $examples';
  }

  @override
  String get configPage_useExamples => '例を入れる';

  @override
  String get configPage_needClass => 'クラスを1つ以上追加すると作成できます。';

  @override
  String get configPage_noDataTitle => 'データなしで進みますか？';

  @override
  String get configPage_noDataBody =>
      'ラベル付けするファイルがまだありません。あとでプロジェクト設定から追加できます。';

  @override
  String get configPage_addDataNow => 'データを入れる';

  @override
  String get configPage_skipData => 'あとで入れる';

  @override
  String get projectTile_addData => 'データを追加';

  @override
  String get projectTile_noData => 'データなし';

  @override
  String get projectList_trySample => 'サンプルで試す';

  @override
  String get projectList_trySampleHint => '図形画像9枚、1分ほどで終わります。試したあと削除できます。';

  @override
  String get sample_name => 'サンプル: 図形の分類';

  @override
  String get sample_circle => '丸';

  @override
  String get sample_square => '四角';

  @override
  String get sample_triangle => '三角';

  @override
  String get review_changedSinceApproval => '承認後にラベルが変わりました。もう一度レビューしてください。';

  @override
  String get review_changedShort => '承認後に変更';

  @override
  String projectTile_approved(int approved) {
    return '承認 $approved';
  }

  @override
  String projectTile_changed(int count) {
    return '確認後に変更 $count';
  }

  @override
  String projectList_statApproved(int percent) {
    return '承認済み ($percent%)';
  }

  @override
  String get submit_action => '提出';

  @override
  String get submit_title => 'レビューに提出';

  @override
  String get submit_hint => 'レビュアーには提出したラベルだけが表示されます。提出後に直したら、もう一度提出してください。';

  @override
  String get submit_selectAll => 'すべて選択';

  @override
  String submit_button(int count) {
    return '$count件を提出';
  }

  @override
  String get submit_none => '新しく提出するラベルはありません';

  @override
  String submit_done(int count) {
    return '$count件を提出しました';
  }

  @override
  String get submit_failed => '提出できませんでした。接続を確認して、もう一度お試しください。';

  @override
  String get submit_warning => '問題あり';

  @override
  String get submit_resubmit => '提出後に修正';

  @override
  String get submit_submitted => '提出済み';

  @override
  String get submit_withdraw => '提出を取り消す';

  @override
  String get submit_current => 'この項目を提出';

  @override
  String get review_submitted => '提出済み';

  @override
  String review_submittedBy(String name) {
    return '$nameが提出';
  }

  @override
  String get labeling_export => '書き出し';

  @override
  String get projectTile_continue => '続ける';

  @override
  String get activity_trendSoon => '2日以上記録されると推移の線が表示されます。';

  @override
  String get common_undo => '元に戻す';

  @override
  String review_approvedOne(String name) {
    return '承認しました: $name';
  }

  @override
  String review_approvedMany(int count) {
    return '$count件を承認しました';
  }

  @override
  String get review_viewList => 'リスト';

  @override
  String get review_viewGrid => 'グリッド';

  @override
  String get review_viewByClass => 'クラス別';

  @override
  String get review_previewEmpty => '項目を選ぶとここに大きく表示されます';

  @override
  String get review_openInLabeling => 'ラベリング画面で開く';

  @override
  String get review_noPreview => '画像のない項目です。ラベリング画面でデータを確認してください。';

  @override
  String review_position(int index, int total) {
    return '$index / $total';
  }

  @override
  String get dispute_compare => '重ねて表示';

  @override
  String get dispute_compareHint => '人ごとに色を変えて重ねています。名前をタップで表示を切り替え。';

  @override
  String projectTile_submitted(int count) {
    return '提出 $count';
  }

  @override
  String get projectTile_submittedTip => 'レビューに提出され、まだ承認されていないラベル';

  @override
  String get common_save => '保存';

  @override
  String get review_noteTitle => '修正メモ';

  @override
  String get review_noteDelete => 'メモを削除';

  @override
  String get review_reasonClass => 'クラスが違う';

  @override
  String get review_reasonBounds => '境界が不正確';

  @override
  String get review_reasonMissing => '付け漏れあり';

  @override
  String get review_reasonExtra => '不要な印';

  @override
  String get review_reasonUnclear => '判断が難しい';

  @override
  String get review_notePeek => 'メモ';

  @override
  String get local_fitNote =>
      'ブラウザが知らせる端末情報(メモリ、空き容量)からの目安です。確かめるにはテスト実行を押してください。';

  @override
  String get review_addNote => 'メモを追加';

  @override
  String get review_editNote => 'メモを編集';

  @override
  String get firstSteps_title => 'はじめの一歩';

  @override
  String get firstSteps_body => '4つのステップを一度ずつ試すと、全体の流れがわかります。';

  @override
  String get firstSteps_create => 'プロジェクトを作る';

  @override
  String get firstSteps_label => 'ラベルを付ける';

  @override
  String get firstSteps_review => 'レビューしてみる';

  @override
  String get firstSteps_export => '書き出す';

  @override
  String get firstSteps_go => '試す';

  @override
  String get firstSteps_allDone => 'すべてのステップを試しました。自分のデータで始めましょう。';

  @override
  String get firstSteps_showOnList => 'プロジェクト一覧に再表示';

  @override
  String get tip_review => 'ここでラベルを承認したり、修正が必要と印を付けたりします。初めてなら使い方を先に見てください。';

  @override
  String get tip_project =>
      'データを入れて付ける名前（クラス）を決めれば、すぐにラベル付けできます。初めてなら使い方を先に見てください。';

  @override
  String get firstSteps_createHint => 'データと名前をまとめます';

  @override
  String get firstSteps_labelHint => '項目ごとに合う名前を選びます';

  @override
  String get firstSteps_reviewHint => '合っていれば承認、違えば要修正にします';

  @override
  String get firstSteps_exportHint => '学習用のファイル（COCO、YOLOなど）で受け取ります';

  @override
  String get projectList_orOwnData => 'または自分のデータで始める';

  @override
  String get data_pickFolder => 'フォルダを選ぶ';

  @override
  String get data_pickFiles => 'ファイルを選ぶ';

  @override
  String get data_moreSources => 'ほかの場所から';

  @override
  String get data_dropTitle => 'フォルダやファイルをここにドロップ';

  @override
  String get data_addTitle => 'ラベル付けするデータを追加';

  @override
  String get data_sourceBodyFolder =>
      'フォルダはコピーせずその場で読み込みます。選んだファイルはこのブラウザに保存します。ZIPも使えます。';

  @override
  String get data_sourceBodyFiles => '選んだファイルはこのブラウザに保存します。ZIPも使えます。';

  @override
  String get data_dropMore => '追加するには、この画面のどこにでもドロップしてください。';

  @override
  String data_classesFoundFolders(int count) {
    return 'フォルダ名からクラス候補を$count件見つけました。';
  }

  @override
  String data_classesFoundFiles(int count) {
    return 'ファイル名からクラス候補を$count件見つけました。';
  }

  @override
  String data_classesAdded(int count) {
    return '名前から見つけたクラスを$count件設定しました。次のステップで変更できます。';
  }

  @override
  String get data_useAsClasses => 'クラスにする';

  @override
  String quick_ready(int count, int classes) {
    return 'データ$count件と、フォルダ名から見つけたクラス$classes件を追加しました。確認して「作成」を押してください。名前とラベルの種類はステップ1で変更できます。';
  }

  @override
  String quick_readyNoClass(int count) {
    return 'データを$count件追加しました。付けるクラス（名札）を決めて「作成」を押してください。';
  }

  @override
  String get projectList_quickFolder => 'フォルダからすぐ始める';

  @override
  String get projectList_quickFiles => 'ファイルからすぐ始める';

  @override
  String get projectList_quickHint =>
      'フォルダ名がプロジェクト名に、サブフォルダ名がクラスになります。この画面にフォルダをドロップしても始められます。';

  @override
  String get projectList_dropToStart => 'ドロップすると新しいプロジェクトを始めます';

  @override
  String get class_rename => 'クラス名を変更';

  @override
  String class_renamedLabels(int count) {
    return 'ラベル $count 件の名前も変更しました。';
  }

  @override
  String class_deleteTitle(String name) {
    return 'クラス「$name」を削除しますか?';
  }

  @override
  String class_deleteInUse(int count) {
    return 'このクラスを使ったラベルが $count 件あります。削除してもラベルは残りますが、クラス一覧にない名前になります。名前だけ変えるなら、削除せずに名前を変更してください。';
  }

  @override
  String data_showFiles(int count) {
    return 'ファイル一覧を表示 ($count)';
  }

  @override
  String get ai_examplesTitle => '人のラベルを参考にする';

  @override
  String ai_examplesOn(int count) {
    return '人が付けたラベル $count 件を例として一緒に送り、このプロジェクトの基準に合わせます。リクエストは大きくなりますが、2 件目からは例の部分がキャッシュされて費用が下がります。';
  }

  @override
  String ai_examplesLocal(int count) {
    return '人が付けたラベル $count 件から、このプロジェクトで各クラスがどう見えるかの基準を作ります。';
  }

  @override
  String get ai_examplesNone => '人が付けた、または確認したラベルがまだありません。いくつか付けると例として参考にします。';

  @override
  String get ai_examplesNeedAll => 'このモデルで例を使うには、クラスごとに人のラベルが 1 件以上必要です。';

  @override
  String ai_checkButton(int count) {
    return '人のラベル $count 件で先に試す';
  }

  @override
  String get ai_checkHint => '例に使っていない人のラベルで AI を動かして比べます。結果は保存しません。';

  @override
  String get ai_checkRunning => '人のラベルと比べています';

  @override
  String ai_checkResult(int agreed, int total) {
    return '人のラベル $total 件中 $agreed 件が一致しました。';
  }

  @override
  String ai_checkFailed(int count) {
    return '$count 件は確認できませんでした。';
  }

  @override
  String ai_examplesThreshold(int count) {
    return '人がラベルを付けた $count 件でモデルを先に動かし、クラスごとに箱を残す基準スコアを合わせます。';
  }

  @override
  String ai_scopeAiDrafts(int count) {
    return '未確認の AI 下書きをやり直す ($count 件)';
  }

  @override
  String get ai_scopeAllHint => '人が付けた、または直したラベルも AI の答えに置き換えます。';

  @override
  String get ai_overwriteTitle => '人のラベルを置き換えますか?';

  @override
  String ai_overwriteBody(int count) {
    return '人が付けた、または直したラベル $count 件が AI の答えに置き換わります。終わった後で元に戻せます。';
  }

  @override
  String get ai_overwriteConfirm => '置き換える';

  @override
  String get ai_undo => '今回の AI 下書きを元に戻す';

  @override
  String ai_undone(int count) {
    return '$count 件を AI 下書きの前に戻しました。';
  }

  @override
  String ai_undoKept(int count) {
    return '$count 件はその後に人が直したか確認したので、そのままにしました。';
  }

  @override
  String get labeling_aiDraftBodyWorker =>
      '合っていればそのまま、違っていれば直してください。提出すると検収者が確認します。';

  @override
  String get labeling_aiNext => '次へ';

  @override
  String get ai_reviewNow => '今すぐ確認';

  @override
  String get review_discardDrafts => '表示中の AI 下書きを破棄';

  @override
  String review_discardDraftsConfirm(int count) {
    return '誰も直していない AI 下書き $count 件のラベルを消しますか? 人が直した下書きはそのまま残します。';
  }

  @override
  String get review_discard => '破棄';

  @override
  String review_discarded(int count) {
    return 'AI 下書き $count 件を破棄しました。';
  }

  @override
  String get submit_aiDraft => 'AI 下書きのまま(まだ見ていない)';

  @override
  String get stage_empty => '未入力';

  @override
  String get stage_aiDraft => 'AI下書き';

  @override
  String get stage_labeled => 'ラベルあり';

  @override
  String get stage_submitted => '提出済み';

  @override
  String get stage_needsFix => '要修正';

  @override
  String get stage_approved => '承認済み';

  @override
  String get stage_changed => '承認後に変更';

  @override
  String get labeling_changedTitle => '承認後に変更されたラベルです';

  @override
  String get labeling_changedBody => 'このままだとレビュー担当者がもう一度確認します。';

  @override
  String get review_sortLowConfidence => '確信度の低い順';

  @override
  String review_confidence(int percent) {
    return '確信度 $percent%';
  }

  @override
  String get review_noScore => 'スコアなし';

  @override
  String get labeling_needsFixTitle => 'レビュー担当者が修正を依頼しました';

  @override
  String get labeling_needsFixBody => 'ラベルを直すとレビュー担当者がもう一度確認します。';

  @override
  String get labeling_needsFixSubmit => 'ラベルを直してから、もう一度レビューに提出してください。';

  @override
  String get labeling_fixedTitle => '修正済み、レビュー待ちです';

  @override
  String get labeling_fixedBody => 'レビュー担当者が承認すれば完了です。';

  @override
  String get labeling_fixedSubmit => 'もう一度提出すると、レビュー担当者が承認できます。';

  @override
  String get review_fixedSinceFlag => '依頼後に修正';

  @override
  String export_unreviewedWarn(int ai, int fix) {
    return '未確認のAI下書き$ai件と要修正$fix件も含まれます。';
  }

  @override
  String get cycle_review => 'レビュー';

  @override
  String get cycle_byHand => '手でラベル付け';

  @override
  String get cycle_fixAgain => '直して再提出';

  @override
  String get cycle_changed => '承認後に変えると再レビュー';

  @override
  String get guide_cycle_t => 'ラベル付けから承認まで';

  @override
  String get guide_cycle_b => '要修正で戻ったら、直してもう一度レビューを受けます。承認後に変えると再レビューです。';

  @override
  String get firstSteps_cycle => '流れを見る';

  @override
  String get flow_kind => '名前と種類';

  @override
  String get flow_data => 'データ';

  @override
  String get flow_classes => 'クラス';

  @override
  String get flow_labeling => 'ラベル付け';

  @override
  String get flow_suggest => '名前から候補';

  @override
  String get flow_invite => '招待リンク';

  @override
  String get flow_submit => '提出';

  @override
  String get flow_readOnly => '閲覧のみ';

  @override
  String get flow_agent => 'PCエージェント';

  @override
  String get flow_import => '予測の取り込み';

  @override
  String get flow_examples => '人のラベル例';

  @override
  String get flow_checkFix => '確認、修正';

  @override
  String get guide_pc0_t => 'プロジェクトの全体像';

  @override
  String get guide_pc0_b =>
      '作って、ラベルを付け、レビューして書き出します。先にデータを入れると、ファイル名からクラス候補を見つけます。';

  @override
  String get guide_cb0_t => '共同作業の全体像';

  @override
  String get guide_cb0_b =>
      'オーナーが招待リンクでメンバーを呼びます。編集メンバーが提出したラベルを、レビューメンバーが承認するか差し戻します。';

  @override
  String get guide_ai0_t => 'AI下書きの全体像';

  @override
  String get guide_ai0_b =>
      'どの方法で動かしても、結果はAI下書きとして入ります。人が確認か修正をするとラベルになり、人のラベルをいくつか例にするとよく合います。';

  @override
  String get guide_title_ai => 'AI下書きの使い方';
}
