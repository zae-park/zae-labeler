// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get app_title => 'Zae-Labeler：数据标注应用';

  @override
  String get common_ok => '确定';

  @override
  String get common_cancel => '取消';

  @override
  String get common_error => '错误';

  @override
  String get common_warning => '警告';

  @override
  String get common_loading => '加载中';

  @override
  String get common_success => '成功';

  @override
  String get splashPage_start => '点击开始';

  @override
  String get splashPage_error => '该邮箱已注册，请尝试其他登录方式。';

  @override
  String get splashPage_google => 'Google 登录';

  @override
  String get splashPage_github => 'GitHub 登录';

  @override
  String get splashPage_guest => '访客登录';

  @override
  String get splashPage_guest_guide => '访客模式';

  @override
  String get splashPage_guest_message =>
      '访客模式会跳转到外部链接（每日构建版）。\n访客模式下的工作保存在浏览器中，可能会被删除。\n要继续吗？';

  @override
  String get splashPage_guest_cancel => '否';

  @override
  String get splashPage_guest_confirm => '是';

  @override
  String get projectList_title => '项目';

  @override
  String get projectList_empty => '暂无项目，请创建一个项目。';

  @override
  String get appbar_refresh => '刷新';

  @override
  String get appbar_language => '选择语言';

  @override
  String get appbar_project_create => '创建项目';

  @override
  String get appbar_project_import => '导入项目';

  @override
  String get projectTile_mode => '模式';

  @override
  String get projectTile_label => '标注';

  @override
  String get projectTile_edit => '编辑';

  @override
  String get projectTile_download => '下载项目文件';

  @override
  String get projectTile_delete => '删除';

  @override
  String get projectTile_deleteEnsure => '确定要删除该项目吗？';

  @override
  String get projectTile_deleteMessage => '项目已删除';

  @override
  String get configPage_title_create => '新建项目';

  @override
  String get configPage_title_edit => '编辑项目';

  @override
  String get configPage_project_name => '项目名称';

  @override
  String get configPage_labeling_mode => '标注类型';

  @override
  String get configPage_classes => '类别';

  @override
  String get configPage_dataList => '数据列表';

  @override
  String get configPage_confirm => '确认';

  @override
  String get progressBar_complete => '已标注';

  @override
  String get progressBar_incomplete => '未标注';

  @override
  String get progressBar_warning => '警告';

  @override
  String labeling_status_summary(
    Object complete,
    Object warning,
    Object incomplete,
  ) {
    return '已标注: $complete  |  警告: $warning  |  未标注: $incomplete';
  }

  @override
  String get navigation_prev => '上一个';

  @override
  String get navigation_next => '下一个';

  @override
  String get project_name => '项目名称';

  @override
  String get labeling_mode => '标注类型';

  @override
  String get add_class => '添加类别';

  @override
  String get class_list => '类别列表';

  @override
  String get save_project => '保存项目';

  @override
  String get select_directory => '选择文件夹';

  @override
  String get upload_file => '上传文件';

  @override
  String get message_import_project_failed => '项目导入失败。';

  @override
  String get message_import_project_success => '项目已导入。';

  @override
  String get common_retry => '重试';

  @override
  String get common_add => '添加';

  @override
  String get app_startFailed => '应用无法启动。';

  @override
  String get appbar_theme => '主题';

  @override
  String get appbar_refreshProgress => '刷新进度';

  @override
  String get theme_system => '跟随系统';

  @override
  String get theme_light => '浅色';

  @override
  String get theme_dark => '深色';

  @override
  String get mode_singleClassification => '逐项分类（单选）';

  @override
  String get mode_multiClassification => '逐项分类（多选）';

  @override
  String get mode_crossClassification => '配对比较';

  @override
  String get mode_singleClassSegmentation => '涂抹区域（二值）';

  @override
  String get mode_multiClassSegmentation => '涂抹区域（多类别）';

  @override
  String projectList_loadFailed(String error) {
    return '无法加载项目：$error';
  }

  @override
  String projectTile_downloadFailed(String error) {
    return '下载失败：$error';
  }

  @override
  String get configPage_className => '类别名称';

  @override
  String get configPage_selectFiles => '选择文件';

  @override
  String get configPage_selectDirectory => '选择数据文件夹';

  @override
  String get configPage_saving => '保存中…';

  @override
  String get configPage_saveFailed => '项目无法保存。';

  @override
  String configPage_created(String name) {
    return '已创建项目“$name”。';
  }

  @override
  String configPage_updated(String name) {
    return '已更新项目“$name”。';
  }

  @override
  String get configPage_nameRequired => '请输入项目名称。';

  @override
  String get labeling_initFailed => '无法打开标注页面。';

  @override
  String get labeling_noData => '没有可标注的数据。';

  @override
  String get labeling_crossNeedsTwo => '交叉分类至少需要两条数据。';

  @override
  String get labeling_exportZip => '下载标注（ZIP）';

  @override
  String get labeling_exportDone => '标注已导出。';

  @override
  String labeling_exportFailed(String error) {
    return '导出失败：$error';
  }

  @override
  String labeling_position(String position, String name) {
    return '第 $position 项、$name';
  }

  @override
  String get segmentation_eraser => '橡皮擦';

  @override
  String get segmentation_clear => '清除标注';

  @override
  String get viewer_noImage => '没有可显示的图片。';

  @override
  String get viewer_noJson => '未加载 JSON。';

  @override
  String get viewer_emptyJson => '该 JSON 为空。';

  @override
  String get viewer_unsupported => '不支持此文件类型。';

  @override
  String get notFound_title => '找不到页面';

  @override
  String get notFound_message => '该页面不存在。\n5 秒后返回首页。';

  @override
  String get notFound_goHome => '立即返回首页';

  @override
  String get common_close => '关闭';

  @override
  String get labeling_classes => '类别';

  @override
  String get labeling_autoAdvance => '标注后跳到下一项';

  @override
  String get labeling_nextIncomplete => '下一个未标注';

  @override
  String get labeling_allComplete => '所有项目均已标注。';

  @override
  String get labeling_saving => '保存中…';

  @override
  String get labeling_saved => '已保存';

  @override
  String get labeling_saveFailed => '保存失败';

  @override
  String get labeling_shortcuts => '键盘快捷键';

  @override
  String get labeling_source => '参照';

  @override
  String get labeling_target => '比较对象';

  @override
  String get shortcut_prevNext => '上一项 / 下一项';

  @override
  String get shortcut_firstLast => '第一项 / 最后一项';

  @override
  String get shortcut_nextIncomplete => '下一个没有标注的项';

  @override
  String get shortcut_selectClass => '选择类别 1–9';

  @override
  String get shortcut_help => '显示快捷键';

  @override
  String get shortcut_zoom => '放大 / 缩小（按住滚轮拖动可平移）';

  @override
  String get shortcut_eraser => '切换橡皮擦';

  @override
  String get shortcut_segTools => '画笔 / 填充 / 边缘描绘';

  @override
  String get shortcut_edgeClose => '边缘描绘：填充 / 取消';

  @override
  String get shortcut_brush => '画笔变小 / 变大';

  @override
  String get shortcut_undoRedo => '撤销 / 重做';

  @override
  String get segmentation_brushSize => '画笔大小';

  @override
  String get segmentation_resolution => '蒙版精细度（每边格数）';

  @override
  String get segmentation_toolBrush => '画笔';

  @override
  String get segmentation_toolFill => '填充';

  @override
  String get segmentation_toolEdge => '边缘描绘';

  @override
  String get segmentation_fillHint => '点击一个点，填充会扩散到相连的相似格子。';

  @override
  String get segmentation_fillByColor => '图片颜色';

  @override
  String get segmentation_fillByMask => '已涂区域';

  @override
  String get segmentation_tolerance => '颜色容差';

  @override
  String get segmentation_edgeHint =>
      '沿物体边缘点击，线条会吸附到边缘。点击第一个点或按 Enter 填充内部。Backspace 删除最后一个点，Esc 取消。';

  @override
  String get segmentation_edgeClose => '填充轮廓';

  @override
  String get segmentation_opacity => '蒙版不透明度';

  @override
  String get segmentation_undo => '撤销';

  @override
  String get segmentation_redo => '重做';

  @override
  String get segmentation_clearConfirm => '要清除此项的所有标注吗？';

  @override
  String get projectList_new => '新建项目';

  @override
  String get projectList_search => '搜索项目';

  @override
  String get projectList_sort => '排序';

  @override
  String get sort_default => '默认顺序';

  @override
  String get sort_name => '名称';

  @override
  String projectList_noMatch(String query) {
    return '没有与“$query”匹配的项目。';
  }

  @override
  String get projectList_emptyTitle => '还没有项目';

  @override
  String get projectList_emptyBody => '项目把要标注的图片或文本和要贴的名称放在一起。第一次使用？先试试示例。';

  @override
  String projectTile_dataCount(int count) {
    return '$count 项';
  }

  @override
  String projectTile_classCount(int count) {
    return '$count 个类别';
  }

  @override
  String get projectTile_more => '更多操作';

  @override
  String get projectTile_files => '导出与备份';

  @override
  String get projectTile_exportHint => 'COCO、YOLO 等训练格式';

  @override
  String get projectTile_downloadHint => '设置和标注合为一个文件，可在其他设备导入';

  @override
  String projectTile_progress(int complete, int total) {
    return '已标注 $complete / $total';
  }

  @override
  String get account_signedOut => '未登录';

  @override
  String get account_localOnly => '项目仅保存在此设备上。';

  @override
  String get account_syncInfo => '登录后，可在任何设备上继续处理项目和标注。\n数据文件分别保存在各台设备上。';

  @override
  String get account_signIn => '登录';

  @override
  String get account_signOut => '退出登录';

  @override
  String get account_signOutConfirm => '要退出登录吗？保存到账号的项目会保留。';

  @override
  String get account_google => '使用 Google 继续';

  @override
  String get account_github => '使用 GitHub 继续';

  @override
  String get account_menu => '账号';

  @override
  String get settings_title => '设置';

  @override
  String get settings_appearance => '外观';

  @override
  String get settings_language => '语言';

  @override
  String get settings_labeling => '标注';

  @override
  String get settings_about => '关于';

  @override
  String get settings_build => '构建版本';

  @override
  String get settings_help => '重新查看入门指南';

  @override
  String get common_back => '返回';

  @override
  String get configPage_stepBasics => '名称和类型';

  @override
  String get configPage_stepData => '数据';

  @override
  String get configPage_create => '创建项目';

  @override
  String get configPage_classHint =>
      '类别就是给每一项贴的名称（如：猫、狗）。输入后按 Enter，或粘贴逗号分隔的列表。';

  @override
  String get configPage_classOrderHint => '点按名称可重命名,拖动可调整顺序。前九个对应快捷键 1–9。';

  @override
  String get configPage_noClasses => '还没有类别。';

  @override
  String get configPage_noData => '还没有数据。请添加要标注的文件。';

  @override
  String get configPage_clearData => '全部移除';

  @override
  String configPage_clearDataConfirm(int count) {
    return '要从此项目中移除全部 $count 项吗？';
  }

  @override
  String get configPage_modeChangeTitle => '要更改标注类型吗？';

  @override
  String configPage_modeChangeBody(int count) {
    return '已保存的 $count 个标注将被删除，且无法恢复。';
  }

  @override
  String get configPage_modeChange => '更改类型';

  @override
  String get mode_desc_singleClassification => '为每项只选一个类别。';

  @override
  String get mode_desc_multiClassification => '为每项选择任意数量的类别。';

  @override
  String get mode_desc_crossClassification => '每次比较两项，并标注它们的关系。';

  @override
  String get mode_desc_singleClassSegmentation => '涂出某一类别所在的区域（二值蒙版）。';

  @override
  String get mode_desc_multiClassSegmentation => '涂抹区域，每个像素属于多个类别之一。';

  @override
  String get fileType_image => '图片';

  @override
  String get fileType_series => '时间序列';

  @override
  String get fileType_object => 'JSON';

  @override
  String get fileType_other => '其他';

  @override
  String get splash_tagline => '在浏览器中直接进行数据标注';

  @override
  String get splash_continueGuest => '不登录继续';

  @override
  String get splash_guestInfo => '不登录时，项目和标注只保存在此浏览器中。';

  @override
  String splash_conflict(String email) {
    return '$email 已通过其他登录方式注册，请先使用该方式登录。';
  }

  @override
  String get common_gotIt => '知道了';

  @override
  String get export_title => '导出标注';

  @override
  String get export_formats => '格式';

  @override
  String get export_formatsHint => '可选一个或多个，多种格式会打包成一个 ZIP。';

  @override
  String get export_options => '选项';

  @override
  String get export_includeData => '包含原始数据文件';

  @override
  String get export_includeDataHint => '放入 ZIP 中的 data/ 文件夹。';

  @override
  String get export_labeledOnly => '仅已标注项';

  @override
  String get export_resultZip => '将得到一个 ZIP 文件。';

  @override
  String get export_resultSingle => '将得到一个文件。';

  @override
  String get export_browserNote => '文件在浏览器中生成，不会上传到任何地方。';

  @override
  String get export_run => '导出';

  @override
  String get export_running => '准备中…';

  @override
  String export_done(String name) {
    return '已导出 $name。';
  }

  @override
  String get export_noFormat => '请至少选择一种格式。';

  @override
  String get fmt_appJson => 'ZAE Labeler JSON';

  @override
  String get fmt_appJson_desc => '包含全部信息的应用格式，可再次导入。';

  @override
  String get fmt_csv => 'CSV';

  @override
  String get fmt_csv_desc => '每项一行（形状模式下每个框、多边形或对象一行）。可用 Excel 打开。';

  @override
  String get fmt_jsonl => 'JSON Lines';

  @override
  String get fmt_jsonl_desc => '每行一项，便于脚本处理。';

  @override
  String get fmt_oneHotCsv => 'One-hot CSV';

  @override
  String get fmt_oneHotCsv_desc => '每个类别一列 0/1，可直接用于训练。';

  @override
  String get fmt_classFolders => '按类别分文件夹';

  @override
  String get fmt_classFolders_desc => '将原始文件按类别放入文件夹，用于图像分类训练。';

  @override
  String get fmt_pairCsv => '配对 CSV';

  @override
  String get fmt_pairCsv_desc => '每行包含参照、比较文件和关系。';

  @override
  String get fmt_maskPng => '蒙版 PNG';

  @override
  String get fmt_maskPng_desc => '与原图同尺寸的蒙版；像素值 = 类别编号（见 classes.csv）。';

  @override
  String get fmt_coco => 'COCO JSON';

  @override
  String get fmt_coco_desc => 'COCO 标注：分割用 RLE 蒙版，以及框、多边形或关键点。';

  @override
  String get sync_title => '云同步';

  @override
  String get sync_desc => '你的工作总是先保存在此浏览器中。开启同步后，在点击“立即同步”、离开标注页面或切换标签页时上传更改。';

  @override
  String get sync_needSignIn => '登录后才能使用云同步。';

  @override
  String get sync_now => '立即同步';

  @override
  String get sync_syncing => '同步中…';

  @override
  String sync_lastSynced(String time) {
    return '上次同步 $time';
  }

  @override
  String get sync_never => '尚未同步';

  @override
  String sync_pending(int count) {
    return '$count 个项目有待上传的更改';
  }

  @override
  String get sync_upToDate => '已是最新';

  @override
  String sync_failed(String error) {
    return '同步失败：$error';
  }

  @override
  String get sync_done => '已同步';

  @override
  String get sync_off => '云同步已关闭';

  @override
  String get session_title => '保持登录';

  @override
  String get session_hint => '超过此时间未使用应用将自动退出登录。';

  @override
  String get session_browser => '直到关闭浏览器';

  @override
  String get session_days1 => '1 天';

  @override
  String get session_days7 => '7 天';

  @override
  String get session_days30 => '30 天';

  @override
  String get session_forever => '直到我退出登录';

  @override
  String get session_clearOnSignOut => '退出登录时清除此设备上的项目';

  @override
  String get session_clearHint => '会先上传更改。数据文件（图片等）不在云端，需要重新选择。';

  @override
  String get session_clearNeedsSync => '请开启云同步后再使用，以免丢失数据。';

  @override
  String get session_signOutSyncFailed => '无法上传更改，因此仍保持登录，未清除任何内容。';

  @override
  String get session_cleared => '已退出登录并清除此设备上的项目。';

  @override
  String get data_linkFolder => '关联文件夹';

  @override
  String get data_linkFolderHint => '直接从文件夹读取文件，不复制（Chrome、Edge）。';

  @override
  String get data_filesHint => '将文件复制到此浏览器中。';

  @override
  String get data_addUrls => '添加 URL';

  @override
  String get data_urlsTitle => '通过 URL 添加数据';

  @override
  String get data_urlsHint => '每行一个 http(s) 地址。服务器必须允许本站访问（CORS）。';

  @override
  String data_added(int count) {
    return '已添加 $count 项。';
  }

  @override
  String get folder_gateTitle => '允许访问已关联的文件夹';

  @override
  String get folder_gateBody => '此项目直接从你电脑上的文件夹读取文件。浏览器重启后会再次请求权限。';

  @override
  String get folder_allow => '允许访问';

  @override
  String get folder_relink => '重新关联文件夹';

  @override
  String get folder_missing => '此浏览器没有关联该文件夹（例如项目是在其他设备上创建的）。请重新选择同一个文件夹。';

  @override
  String get folder_unsupported => '此浏览器无法打开关联文件夹，请在电脑上使用 Chrome 或 Edge。';

  @override
  String get folder_continue => '不使用它们继续';

  @override
  String get folder_ready => '已就绪';

  @override
  String get folder_unknown => '已关联的文件夹';

  @override
  String get mode_boundingBox => '框';

  @override
  String get mode_desc_boundingBox => '用框圈出物体，并为每个框指定类别。';

  @override
  String get fmt_yolo => 'YOLO';

  @override
  String get fmt_yolo_desc =>
      '每张图片一个 .txt（框；多边形为 YOLO-seg；关键点为 YOLO-pose），外加 classes.txt。';

  @override
  String get bbox_boxes => '框';

  @override
  String get bbox_hint => '拖动绘制、点击选中（重叠时再点一次）、拖动手柄或边缘调整大小，拖动内部移动';

  @override
  String get bbox_noBoxes => '还没有框。在图片上拖动即可绘制。';

  @override
  String get bbox_clear => '清除框';

  @override
  String get bbox_clearConfirm => '要删除此项上的所有框吗？';

  @override
  String get shortcut_deleteBox => '删除选中的框';

  @override
  String get shortcut_deselect => '取消选择';

  @override
  String get shortcut_boxClass => '设置类别（同时更改选中的框）';

  @override
  String get review_title => '审核与统计';

  @override
  String get review_needsFix => '需修改';

  @override
  String get review_note => '备注';

  @override
  String get review_noteHint => '需要修改什么？（可选）';

  @override
  String get review_approved => '已确认';

  @override
  String get review_approve => '确认';

  @override
  String get review_markNeedsFix => '需修改';

  @override
  String get review_clear => '清除标记';

  @override
  String get review_markTooltip => '审核标记';

  @override
  String get review_unreviewed => '未审核';

  @override
  String get review_all => '全部';

  @override
  String get review_overview => '概览';

  @override
  String get review_classes => '类别分布';

  @override
  String get review_items => '项目';

  @override
  String review_itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项',
    );
    return '$_temp0';
  }

  @override
  String review_boxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个框',
    );
    return '$_temp0';
  }

  @override
  String review_cellsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个格',
    );
    return '$_temp0';
  }

  @override
  String get review_unknownClass => '不在项目类别中';

  @override
  String get review_allClasses => '所有类别';

  @override
  String get review_search => '按名称搜索';

  @override
  String get review_noMatch => '没有符合筛选条件的项。';

  @override
  String get review_approveShown => '确认显示的项';

  @override
  String review_approveShownConfirm(Object count) {
    return '将列表中 $count 个已标注项标为已确认？';
  }

  @override
  String get review_nothingToApprove => '列表中没有已标注且未审核的项。';

  @override
  String get review_noLabel => '无标注';

  @override
  String review_reviewedOf(Object done, Object total) {
    return '已审核 $done / $total';
  }

  @override
  String get review_status => '状态';

  @override
  String get review_reviewFilter => '审核';

  @override
  String get review_clearFilters => '清除筛选';

  @override
  String get status_complete => '已标注';

  @override
  String get status_warning => '警告';

  @override
  String get status_incomplete => '未标注';

  @override
  String get shortcut_reviewApprove => '标为已确认（再按一次取消）';

  @override
  String get shortcut_reviewNeedsFix => '标为需修改（再按一次取消）';

  @override
  String get review_class => '类别';

  @override
  String get export_approvedOnly => '仅已确认项';

  @override
  String export_approvedOnlyHint(int count) {
    return '审核中已确认 $count 项';
  }

  @override
  String get review_aiSuggested => 'AI 建议';

  @override
  String get agent_title => '连接 AI 智能体';

  @override
  String get agent_intro =>
      '让你已在使用的 AI 智能体（Claude、Cursor、VS Code 等）查看数据并建议标注。智能体通过本机上的小助手直接连接此标签页，中间没有服务器。智能体查看的图片会发送到该智能体的 AI 服务。';

  @override
  String get agent_toggle => '连接此标签页';

  @override
  String get agent_statusOff => '关闭';

  @override
  String get agent_statusSearching =>
      '正在等待智能体应用。请按下方步骤将 zae-labeler 添加到智能体，并保持应用打开。';

  @override
  String agent_statusConnected(String client) {
    return '已连接到 $client';
  }

  @override
  String get agent_statusConnectedUnknown => '已连接';

  @override
  String get agent_statusReplaced => '另一个 zae-labeler 标签页接管了连接。';

  @override
  String get agent_statusUnsupported => '请在电脑上使用：桌面浏览器（Chrome、Edge）或桌面应用。';

  @override
  String get agent_takeBack => '使用此标签页';

  @override
  String get agent_permissionHint =>
      '首次使用时，浏览器可能会请求访问本地网络设备的权限。请选择“允许”——它只与本机上的智能体助手通信。';

  @override
  String get agent_installTitle => '1. 将 zae-labeler 添加到智能体';

  @override
  String get agent_installOnce => '每个应用只需一次。选择你使用的那个。';

  @override
  String get agent_claudeDesktopDesc => '下载扩展并打开文件，Claude Desktop 会自动安装。';

  @override
  String get agent_download => '下载扩展';

  @override
  String get agent_deepLinkDesc => '将打开应用并请求添加 zae-labeler。若无反应，请先安装该应用。';

  @override
  String agent_addTo(String app) {
    return '添加到 $app';
  }

  @override
  String get agent_getApp => '获取应用';

  @override
  String get agent_runInTerminal => '在终端中运行：';

  @override
  String get agent_otherApps => '其他应用';

  @override
  String get agent_otherAppsDesc => '将以下内容添加到应用的 MCP 服务器设置：';

  @override
  String get agent_nodeHint =>
      'Cursor、VS Code 和终端方式需要 Node.js 18 或更高版本（Claude 不需要）。';

  @override
  String get agent_useTitle => '2. 向智能体提出请求';

  @override
  String get agent_reviewHint => '智能体保存的标注会在审核页面标为“AI 建议”，供你检查。';

  @override
  String agent_examplePrompt(String project) {
    return '用 zae-labeler 标注我的项目“$project”中未标注的项。';
  }

  @override
  String get agent_examplePromptAny => '用 zae-labeler 标注我项目中未标注的项。';

  @override
  String get agent_askHint => '也可以询问项目情况：';

  @override
  String agent_exampleQuestion(String project) {
    return '用 zae-labeler 告诉我项目“$project”进展到哪里了，接下来该做什么。';
  }

  @override
  String get agent_exampleQuestionAny => '用 zae-labeler 告诉我我的项目进展到哪里了，接下来该做什么。';

  @override
  String get agent_copy => '复制';

  @override
  String get agent_copied => '已复制';

  @override
  String get agent_activity => '活动';

  @override
  String get agent_activityEmpty => '暂无。';

  @override
  String get agent_clear => '清空';

  @override
  String get data_dropHere => '拖放以添加数据';

  @override
  String get data_dropHint => '也可以将文件、文件夹或 ZIP 拖到这里。';

  @override
  String get predict_import => '导入标注';

  @override
  String get predict_formats =>
      'JSON、JSONL、CSV、COCO、YOLO、Pascal VOC、Label Studio 或它们的 ZIP';

  @override
  String predict_found(int count) {
    return '与数据匹配的标注：$count';
  }

  @override
  String predict_existing(int count) {
    return '已有标注的项：$count';
  }

  @override
  String get predict_overwrite => '替换现有标注';

  @override
  String get predict_approvedKept => '导入的标注会标为“AI 建议”以供审核。已确认的标注永远不会被替换。';

  @override
  String predict_unmatched(int count) {
    return '本项目中找不到的名称：$count';
  }

  @override
  String predict_invalid(int count) {
    return '无法读取的预测：$count';
  }

  @override
  String get predict_notFound => '未找到';

  @override
  String get predict_nothing => '没有与本项目数据匹配的预测。';

  @override
  String predict_importCount(int count) {
    return '导入 $count 项';
  }

  @override
  String predict_done(int count) {
    return '已将 $count 个标注导入为 AI 建议';
  }

  @override
  String predict_failed(String error) {
    return '无法读取文件：$error';
  }

  @override
  String get ai_autoLabel => 'AI 预标注';

  @override
  String get ai_keyLabel => 'Anthropic API 密钥';

  @override
  String get ai_keyHelp =>
      '在 platform.claude.com 创建密钥。密钥只保存在此浏览器中，退出登录时删除。费用计入该密钥的账号。';

  @override
  String get ai_privacy => '文件从此设备直接发送到 Anthropic，不经过我们的服务器。';

  @override
  String get ai_model => '模型';

  @override
  String get ai_modelHint => 'Opus 最准确，Haiku 最便宜。';

  @override
  String get ai_forgetKey => '清除密钥';

  @override
  String ai_scopeUnlabeled(int count) {
    return '未标注的项（$count）';
  }

  @override
  String ai_scopeAll(int count) {
    return '包括人工标签在内的所有未确认项 ($count 项)';
  }

  @override
  String get ai_limit => '数量';

  @override
  String get ai_limitAll => '全部';

  @override
  String get ai_start => '开始';

  @override
  String get ai_stop => '停止';

  @override
  String ai_progress(int done, int total, int saved) {
    return '$done / $total、已保存 $saved';
  }

  @override
  String ai_failedCount(int count) {
    return '$count 项失败';
  }

  @override
  String ai_stopped(String error) {
    return '已停止：$error';
  }

  @override
  String ai_finished(int count) {
    return '已将 $count 个标注保存为 AI 建议，请在本页审核。';
  }

  @override
  String get ai_nothing => '没有需要标注的内容。';

  @override
  String get mode_polygon => '多边形';

  @override
  String get mode_desc_polygon => '用多边形勾勒物体，并为每个指定类别。';

  @override
  String get mode_keypoint => '关键点';

  @override
  String get mode_desc_keypoint => '在每个物体上放置命名点（如关节、特征点）。类别即点的名称。';

  @override
  String get keypoint_nameLabel => '关键点名称';

  @override
  String get keypoint_nameHint =>
      '按顺序添加点名称，例如 nose、left_eye、right_eye。每个物体各有一个。';

  @override
  String review_polygonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个多边形',
    );
    return '$_temp0';
  }

  @override
  String get polygon_polygons => '多边形';

  @override
  String get polygon_hint => '点击添加点、点击第一个点或按 Enter 闭合、点击形状选中、拖动点可移动';

  @override
  String get polygon_noPolygons => '还没有多边形。点击图片开始绘制。';

  @override
  String get polygon_clear => '清除多边形';

  @override
  String get polygon_clearConfirm => '要删除此项上的所有多边形吗？';

  @override
  String get polygon_finish => '闭合形状';

  @override
  String get polygon_cancel => '取消形状';

  @override
  String polygon_points(int count) {
    return '$count 个点';
  }

  @override
  String get shortcut_finishPolygon => '闭合正在绘制的形状';

  @override
  String get shortcut_polygonEsc => '取消正在绘制的形状或取消选择';

  @override
  String get keypoint_hint => '选择点名称后点击图片、会自动选中下一个缺少的点、拖动点可移动';

  @override
  String keypoint_object(int n) {
    return '物体 $n';
  }

  @override
  String get keypoint_addObject => '新物体';

  @override
  String get keypoint_deleteObject => '删除物体';

  @override
  String get keypoint_hidden => '被遮挡';

  @override
  String keypoint_placed(int placed, int total) {
    return '$placed/$total 个点';
  }

  @override
  String get keypoint_clear => '清除物体';

  @override
  String get keypoint_clearConfirm => '要删除此项上的所有物体吗？';

  @override
  String get keypoint_noNames => '请先在项目设置中添加关键点名称。';

  @override
  String get shortcut_deletePoint => '删除选中的点';

  @override
  String get shortcut_toggleHidden => '将选中的点标为遮挡 / 可见';

  @override
  String get shortcut_newObject => '开始新物体';

  @override
  String get shortcut_deletePolygon => '删除选中的多边形';

  @override
  String get ai_defaultModel => 'AI 预标注的默认模型';

  @override
  String get ai_keySaved => 'API 密钥已保存在此浏览器中';

  @override
  String get ai_keyNone => '未保存 API 密钥。在审核页面开始 AI 预标注时输入即可。';

  @override
  String get agent_skillTitle => 'Claude Code 技能（可选）';

  @override
  String get agent_skillDesc =>
      '将标注指南安装为 Claude Code 技能（~/.claude/skills/zae-labeler），让 Claude 每次都遵循相同的步骤和规则。在终端中运行：';

  @override
  String get agent_promptsHint =>
      '支持 MCP 提示的智能体还提供“label_project”“fix_flagged”“project_status”和“review_disputes”（例如 Claude Code 中的 /mcp__zae-labeler__label_project），其中包含完整的指南。';

  @override
  String get fileType_text => '文本';

  @override
  String get mode_textSpan => '文本范围';

  @override
  String get mode_desc_textSpan => '在 .txt / .md 文档中选择词语并标注类别（命名实体、关键词、个人信息等）。';

  @override
  String get textSpan_notText => '此项不是文本文件。文本片段标注适用于 .txt 和 .md 文件。';

  @override
  String get textSpan_hint =>
      '在文本中拖选词语，然后点击类别（或按 1–9 / Enter）。点击已标注片段可选中；点击其他类别可更改，按 Delete 删除。';

  @override
  String get textSpan_delete => '删除片段';

  @override
  String get textSpan_clear => '清除片段';

  @override
  String get textSpan_clearConfirm => '要删除此项上的所有片段吗？';

  @override
  String textSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个片段',
      zero: '还没有片段',
    );
    return '$_temp0';
  }

  @override
  String get shortcut_tagSpan => '为选中的词语加标签';

  @override
  String get common_more => '更多';

  @override
  String get segmentation_advanced => '高级设置';

  @override
  String get segmentation_settings => '工具设置';

  @override
  String get segmentation_inputHintDesktop =>
      '滚轮：缩放、Shift+滚轮：画笔大小、按住滚轮拖动：平移、右键或滚轮单击：快捷菜单';

  @override
  String get segmentation_inputHintTouch => '长按：快捷菜单、双指：缩放和移动';

  @override
  String get key_wheel => '滚轮';

  @override
  String get key_rightClick => '右键';

  @override
  String get key_middleClick => '滚轮单击';

  @override
  String get shortcut_brushWheel => '画笔大小（填充：容差）';

  @override
  String get shortcut_quickMenu => '快捷工具菜单（触屏：长按）';

  @override
  String get itemBrowser_title => '项目';

  @override
  String get itemBrowser_open => '浏览项目';

  @override
  String get itemBrowser_search => '文件名、编号或备注';

  @override
  String get itemBrowser_all => '全部';

  @override
  String get itemBrowser_empty => '没有匹配的项。';

  @override
  String get itemBrowser_list => '列表';

  @override
  String get itemBrowser_grid => '缩略图';

  @override
  String itemBrowser_count(int shown, int total) {
    return '$shown / $total';
  }

  @override
  String get shortcut_itemBrowser => '浏览项目（搜索、筛选）';

  @override
  String get activity_title => '活动记录';

  @override
  String get activity_open => '查看活动记录';

  @override
  String get activity_progress => '进度变化';

  @override
  String get activity_noProgress => '还没有进度记录。标注时会每天记录。';

  @override
  String get activity_today => '今天';

  @override
  String get activity_yesterday => '昨天';

  @override
  String activity_todayDelta(int n) {
    return '今天 +$n';
  }

  @override
  String get activity_people => '参与者';

  @override
  String get activity_everyone => '所有人';

  @override
  String get activity_me => '我（此设备）';

  @override
  String get activity_agent => '电脑智能体';

  @override
  String get activity_unknownUser => '未知用户';

  @override
  String get activity_empty => '还没有活动。';

  @override
  String get activity_loadMore => '加载更早的活动';

  @override
  String activity_labeled(String name) {
    return '标注了 $name';
  }

  @override
  String activity_cleared(String name) {
    return '清除了 $name 的标注';
  }

  @override
  String activity_reviewApproved(String name) {
    return '确认了 $name';
  }

  @override
  String activity_reviewNeedsFix(String name) {
    return '将 $name 标为需修改';
  }

  @override
  String activity_reviewAiSuggested(String name) {
    return '将 $name 标为 AI 建议';
  }

  @override
  String activity_reviewCleared(String name) {
    return '清除了 $name 的审核标记';
  }

  @override
  String activity_items(int count) {
    return '$count 项';
  }

  @override
  String activity_predictionsImported(int count) {
    return '导入了 $count 个预测';
  }

  @override
  String activity_agentLabeled(int count) {
    return '智能体保存了 $count 个标注';
  }

  @override
  String get activity_justNow => '刚刚';

  @override
  String activity_minutesAgo(int n) {
    return '$n 分钟前';
  }

  @override
  String activity_hoursAgo(int n) {
    return '$n 小时前';
  }

  @override
  String activity_daysAgo(int n) {
    return '$n 天前';
  }

  @override
  String activity_last(String when) {
    return '最近活动 $when';
  }

  @override
  String activity_lastBy(String when, String who) {
    return '最近活动 $when、$who';
  }

  @override
  String get activity_recent => '最近活动';

  @override
  String get canvas_inputHintDesktop => '右键 / 滚轮单击：快捷菜单、滚轮：缩放、按住滚轮拖动：平移';

  @override
  String get canvas_inputHintTouch => '长按：快捷菜单、双指：缩放 / 平移';

  @override
  String get canvas_removeLastPoint => '删除最后一个点';

  @override
  String get canvas_objects => '列表';

  @override
  String get classify_swipeHint => '左右滑动切换项目、双指捏合缩放';

  @override
  String get classify_wheelHint => '滚轮：缩放、←/→：上一项 / 下一项';

  @override
  String textSpan_tagAs(String name) {
    return '标为 $name';
  }

  @override
  String get textSpan_inputHintTouch => '选择词语后点击类别（也可在选择菜单中）。点击高亮片段可选中。';

  @override
  String get review_keyboardHint => '↑↓ / J K：移动、Enter：打开、A：确认、F：需修改';

  @override
  String get review_swipeHint => '向右滑动确认，向左滑动标为需修改';

  @override
  String get configPage_changeMode => '切换到其他类型';

  @override
  String get configPage_hideModes => '隐藏其他类型';

  @override
  String get configPage_submitShortcut => 'Ctrl/⌘+Enter';

  @override
  String get agent_heroOff => '连接已关闭';

  @override
  String get agent_heroOffDesc => '开启后，此标签页将连接到本机上的智能体应用。';

  @override
  String get agent_heroWaiting => '正在等待智能体应用';

  @override
  String get agent_heroWaitingDesc => '智能体应用运行时会自动连接。如果之前已打开，请退出后重新打开。';

  @override
  String get agent_heroConnectedDesc => '让智能体进行标注，结果会作为 AI 建议显示在审核中。';

  @override
  String get agent_turnOn => '开启';

  @override
  String get agent_turnOff => '关闭';

  @override
  String get agent_pickApp => '1. 选择你的智能体应用';

  @override
  String get agent_pickAppHint => '如果没有 Node.js，或只想添加一个应用，请使用此方式。';

  @override
  String get agent_stepsDesktop => '下载扩展，打开文件，然后在 Claude 应用中选择“安装”。';

  @override
  String get agent_stepsTerminal => '将此粘贴到终端并运行。';

  @override
  String get agent_withSkill => '同时安装标注指南（技能）';

  @override
  String get agent_afterAdd => '添加后如有需要请重启应用，上方状态会变为“已连接”。';

  @override
  String get agent_noNodeNeeded => '无需安装其他内容。';

  @override
  String get projectList_searchHint => '名称、文件、类别、标注者、备注';

  @override
  String projectList_matchClass(String names) {
    return '类别：$names';
  }

  @override
  String projectList_matchFile(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件：$name …',
      one: '文件：$name',
    );
    return '$_temp0';
  }

  @override
  String projectList_matchActor(String names) {
    return '参与者：$names';
  }

  @override
  String get classSuggest_addDataFirst => '请先添加数据，我们会根据文件夹和文件名建议类别。';

  @override
  String get classSuggest_fromFolders => '从文件夹名中找到的类别';

  @override
  String get classSuggest_fromFileNames => '从文件名中找到的类别';

  @override
  String get classSuggest_useAll => '全部使用';

  @override
  String get collab_title => '协作';

  @override
  String get collab_roleOwner => '所有者';

  @override
  String get collab_roleEditor => '编辑';

  @override
  String get collab_roleViewer => '查看';

  @override
  String collab_failed(String error) {
    return '协作失败：$error';
  }

  @override
  String get collab_started => '协作已开启。创建邀请链接并发送吧。';

  @override
  String get collab_linkCopied => '邀请链接已复制';

  @override
  String get collab_linksRevoked => '已撤销所有邀请链接';

  @override
  String get collab_end => '结束协作';

  @override
  String get collab_endConfirm => '所有成员将无法再打开此项目。此设备上的项目和标注会作为个人项目保留。';

  @override
  String get collab_leave => '退出项目';

  @override
  String collab_leaveConfirm(String name) {
    return '退出“$name”也会将其从此设备移除。需要新的邀请才能回来。';
  }

  @override
  String get collab_remove => '移除';

  @override
  String collab_removeConfirm(String name) {
    return '要将 $name 从此项目中移除吗？';
  }

  @override
  String get collab_needSignIn => '协作需要登录。标注保存在你登录所用的云端，无需额外服务器。';

  @override
  String get collab_signIn => '登录';

  @override
  String get collab_introTogether => '将一个项目的标注分给多人完成。邀请链接可授予编辑或查看权限。';

  @override
  String get collab_introMerge => '标注会自动合并。若两人在同步间隔内修改同一项，会标为冲突，由你选择保留哪个。';

  @override
  String get collab_introData =>
      '所有者将数据文件放在自己的 Google 云端硬盘中并与成员共享（网页版）。URL 数据按原样显示。';

  @override
  String get collab_start => '开始协作';

  @override
  String collab_members(int count) {
    return '$count 名成员';
  }

  @override
  String collab_me(String name) {
    return '$name（我）';
  }

  @override
  String collab_labelCount(int count) {
    return '$count 个标注';
  }

  @override
  String get collab_invite => '邀请';

  @override
  String get collab_inviteHint => '登录后打开链接的人将以你选择的权限加入。链接有效期为 7 天。';

  @override
  String get collab_createLink => '创建邀请链接';

  @override
  String get collab_copy => '复制';

  @override
  String get collab_linkValid => '7 天内有效、任何拿到链接的人都能加入，请只发给需要的人。';

  @override
  String get collab_revokeLinks => '撤销所有邀请链接';

  @override
  String get collab_viewerNote => '你只有查看权限。可以看到标注，但此设备上的更改不会共享。';

  @override
  String get collab_joinTitle => '加入项目';

  @override
  String get collab_joinNeedSignIn => '请先登录以接受邀请，登录后即可继续。';

  @override
  String get collab_joinField => '邀请链接或代码';

  @override
  String get collab_inviteInvalid => '此邀请链接无效或已被撤销。';

  @override
  String get collab_inviteExpired => '此邀请链接已过期，请索取新的链接。';

  @override
  String get collab_alreadyMember => '你已在此项目中。';

  @override
  String collab_joinBody(String inviter, String role) {
    return '$inviter 以$role权限邀请了你。加入后将下载项目及其标注。';
  }

  @override
  String get collab_join => '加入';

  @override
  String collab_joined(String name) {
    return '已加入“$name”';
  }

  @override
  String get collab_menu => '协作';

  @override
  String get collab_joinMenu => '通过邀请加入';

  @override
  String collab_badge(int count) {
    return '$count';
  }

  @override
  String get collab_viewOnly => '仅查看';

  @override
  String get collab_deleteShared => '这会为所有成员删除项目。若只想保留在此设备上，请使用“结束协作”。';

  @override
  String get data_relink => '重新关联相同文件';

  @override
  String get data_relinkHint => '将在其他设备上或由协作者添加的文件与此设备上同名的文件对应起来。';

  @override
  String data_relinked(int count) {
    return '已重新关联 $count 个文件';
  }

  @override
  String projectList_matchNote(int count, String note, String item) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条备注：\"$note\"（$item）等',
      one: '备注：\"$note\"（$item）',
    );
    return '$_temp0';
  }

  @override
  String itemBrowser_matchNote(String note) {
    return '备注：$note';
  }

  @override
  String get collab_signInRequired => '需要登录';

  @override
  String get collabSetup_title => '准备协作';

  @override
  String get collabSetup_intro => '设置此共享项目，以便在此设备上工作。';

  @override
  String get collabSetup_ownerIntro => '上传数据以便成员工作，并检查此设备上可用的内容。';

  @override
  String get collabSetup_stepProject => '已收到项目';

  @override
  String collabSetup_stepLabels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已收到 $count 个标注',
      zero: '还没有标注',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_stepData => '关联数据';

  @override
  String collabSetup_dataReady(int ready, int total) {
    return '$ready / $total 已就绪';
  }

  @override
  String get collabSetup_scanning => '正在检查数据…';

  @override
  String collabSetup_srcLocal(int count) {
    return '此设备 $count';
  }

  @override
  String collabSetup_srcUrl(int count) {
    return '网址 $count';
  }

  @override
  String collabSetup_srcCloud(int count) {
    return '可下载 $count';
  }

  @override
  String collabSetup_srcFolder(int count) {
    return '文件夹未关联 $count';
  }

  @override
  String collabSetup_srcMissing(int count) {
    return '尚未共享 $count';
  }

  @override
  String get collabSetup_downloadAll => '全部下载';

  @override
  String get collabSetup_upload => '上传数据';

  @override
  String collabSetup_uploadHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此设备上有 $count 项尚未上传。',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_linkFiles => '关联相同文件';

  @override
  String get collabSetup_linkFolder => '关联文件夹';

  @override
  String get collabSetup_missingHint => '所有者上传后即可使用。如果你有相同的文件，也可以自己关联。';

  @override
  String collabSetup_progress(int done, int total) {
    return '$done / $total';
  }

  @override
  String collabSetup_uploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已上传 $count 个文件',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_uploadSkipped(int tooLarge, int overQuota, int failed) {
    return '已跳过：过大 $tooLarge，云端硬盘已满 $overQuota，无法读取 $failed';
  }

  @override
  String collabSetup_downloaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已下载 $count 个文件',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_linked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已关联 $count 个文件',
      zero: '没有匹配的文件',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_storageFailed => '无法连接 Google 云端硬盘。';

  @override
  String get collabSetup_stepImport => '导入之前的工作（可选）';

  @override
  String get collabSetup_importHint =>
      '如果你在自己的项目中标注过相同数据，可以导入同名文件的标注。只有较新的标注会覆盖。';

  @override
  String get collabSetup_importFrom => '来源项目';

  @override
  String get collabSetup_import => '导入';

  @override
  String collabSetup_imported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 个标注',
      zero: '没有可导入的内容',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_noCandidates => '没有相同类型的个人项目';

  @override
  String get collabSetup_viewerImport => '仅查看的成员无法导入标注。';

  @override
  String get collabSetup_done => '完成';

  @override
  String get collabSetup_later => '稍后';

  @override
  String get collabSetup_resume => '完成设置';

  @override
  String get collabSetup_open => '数据与设置';

  @override
  String get itemBrowser_conflict => '有分歧';

  @override
  String projectList_conflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项有分歧',
    );
    return '$_temp0';
  }

  @override
  String get collab_introDataSoon =>
      '在网页版中，数据文件通过所有者的 Google 云端硬盘共享。在其他平台，URL 数据按原样显示，成员需自行关联相同文件。';

  @override
  String get featureRequest_button => '申请此功能';

  @override
  String get featureRequest_privacy => '你的姓名和邮箱会随请求发送给运营者。';

  @override
  String get featureRequest_sent => '请求已发送，谢谢！';

  @override
  String get featureRequest_already => '已申请';

  @override
  String get featureRequest_title => '功能请求';

  @override
  String get featureRequest_none => '暂无请求。';

  @override
  String get featureRequest_howTo =>
      '开启文件共享：切换到 Blaze 方案，部署规则，然后在 app_config/features 中将 collab_data 设为 true。';

  @override
  String get featureRequest_collabData => '数据文件共享';

  @override
  String get featureRequest_copyEmail => '复制邮箱';

  @override
  String get featureRequest_dismiss => '标为已处理';

  @override
  String get data_addBucket => '云存储';

  @override
  String get data_addBucketHint =>
      '连接 Amazon S3、Google Cloud Storage 或 NAS（兼容 S3）文件夹';

  @override
  String get data_checkUrls => '检查 URL 数据';

  @override
  String get bucket_title => '连接云存储';

  @override
  String get bucket_checkTitle => '检查 URL 数据';

  @override
  String get bucket_kindS3 => 'Amazon S3';

  @override
  String get bucket_kindGcs => 'Google Cloud';

  @override
  String get bucket_kindNas => 'NAS、其他';

  @override
  String get bucket_inputLabel => '存储桶地址或文件 URL';

  @override
  String get bucket_inputHint => '直接粘贴控制台中的地址。私有存储桶请粘贴签名 URL 列表。';

  @override
  String get bucket_nasHint =>
      '浏览器无法直接打开 SMB/NFS 共享。如果 NAS 文件夹已挂载到此电脑，请作为文件夹关联；否则请开启 NAS 的 S3 兼容服务并输入其地址。';

  @override
  String get bucket_paste => '粘贴并检查';

  @override
  String get bucket_check => '检查';

  @override
  String get bucket_recheck => '重新检查';

  @override
  String bucket_import(int count) {
    return '导入 $count 项';
  }

  @override
  String bucket_progress(int done, int total) {
    return '$total 项检查中通过 $done 项';
  }

  @override
  String get bucket_step_address => '地址';

  @override
  String get bucket_step_list => '文件列表';

  @override
  String get bucket_step_files => '文件类型';

  @override
  String get bucket_step_download => '在浏览器中下载';

  @override
  String get bucket_step_expiry => '链接有效期';

  @override
  String get bucket_waiting => '上一步完成后检查';

  @override
  String get bucket_running => '检查中…';

  @override
  String bucket_ok_urls(int count) {
    return '$count 个文件 URL';
  }

  @override
  String bucket_ok_list(int count) {
    return '找到 $count 个文件';
  }

  @override
  String bucket_ok_files(int count) {
    return '可导入 $count 个文件';
  }

  @override
  String get bucket_ok_download => '此浏览器可以读取这些文件';

  @override
  String bucket_ok_expiry(String date) {
    return '可用至 $date';
  }

  @override
  String get bucket_skip_list => '已跳过：你输入的是文件 URL';

  @override
  String get bucket_skip_expiry => '无有效期（公开 URL）';

  @override
  String get bucket_p_badAddress =>
      '无法识别此地址。请输入 s3://bucket/folder、gs://bucket/folder、控制台地址或文件 URL。';

  @override
  String get bucket_p_blocked => '服务器有响应，但浏览器无权读取。可能缺少本应用的 CORS，或存储桶名称有误。';

  @override
  String get bucket_p_unreachable => '无法连接服务器。请检查地址和网络。NAS 必须可通过 HTTPS 访问。';

  @override
  String get bucket_p_denied => '没有权限（私有存储桶）。请设为公开或创建签名 URL。';

  @override
  String get bucket_p_notFound => '找不到存储桶或文件。请检查名称。';

  @override
  String get bucket_p_wrongRegion => '存储桶位于其他区域。请选择其所在区域。';

  @override
  String bucket_p_httpError(int status) {
    return '服务器错误（HTTP $status）';
  }

  @override
  String get bucket_p_badResponse => '无法读取列表。请确认这是兼容 S3 的存储。';

  @override
  String bucket_p_noFiles(int count) {
    return '$count 个文件中没有支持的文件（图片、CSV、JSON、文本）。';
  }

  @override
  String bucket_p_unsupported(int count, int skipped) {
    return '可导入 $count 个文件、已跳过 $skipped 个不支持的文件';
  }

  @override
  String bucket_p_truncated(int count) {
    return '文件过多：只导入前 $count 个。请缩小文件夹范围。';
  }

  @override
  String get bucket_p_expired => '链接已过期。请创建新的签名 URL。';

  @override
  String bucket_p_expiresSoon(String date) {
    return '将于 $date 过期。如需继续使用，请公开该文件夹或创建更长期的链接。';
  }

  @override
  String get bucket_fix_publicWarn => '之后任何拿到链接的人都能查看此存储桶（文件夹）中的文件。';

  @override
  String get bucket_fix_signedHint => '复制全部输出，然后点击“粘贴并检查”。链接最长有效 7 天。';

  @override
  String get bucket_fix_gcsSignedHint =>
      'GCS 需要服务账号：请替换命令中的 SERVICE_ACCOUNT_EMAIL。';

  @override
  String get bucket_fix_corsHint => '将替换存储桶现有的 CORS 设置。';

  @override
  String get bucket_fix_region => '区域';

  @override
  String get bucket_fix_folder => '关联已挂载的文件夹';

  @override
  String get bucket_fix_console => '在控制台中打开权限';

  @override
  String get bucket_fix_showCommand => '显示命令';

  @override
  String get bucket_copied => '已复制。粘贴到打开的终端（CloudShell）中按 Enter，然后点击“重新检查”。';

  @override
  String get bucket_copiedNas => '已复制。在 aws CLI 可访问 NAS 的地方运行，然后点击“重新检查”。';

  @override
  String get bucket_emptyClipboard => '剪贴板为空。';

  @override
  String get bucket_fixName_cors => 'CORS';

  @override
  String get bucket_fixName_public => '公开读取';

  @override
  String get bucket_fixName_signed => '签名 URL';

  @override
  String bucket_fix_copyShell(String name) {
    return '复制 $name 命令并打开终端';
  }

  @override
  String bucket_fix_copy(String name) {
    return '复制 $name 命令';
  }

  @override
  String get bucket_importNone => '导入';

  @override
  String get bucket_regionAuto => '区域：自动检测';

  @override
  String get bucket_guideToggle => '在哪里可以找到？';

  @override
  String get bucket_guideConsoleS3 => '打开 S3 控制台';

  @override
  String get bucket_guideConsoleGcs => '打开 Cloud Storage 控制台';

  @override
  String get bucket_guideS3_1 => '在 AWS 控制台中打开 S3 → 通用存储桶。';

  @override
  String get bucket_guideS3_2 => '点击存储桶，然后打开要导入的文件夹（可选）。';

  @override
  String get bucket_guideS3_3 => '选中文件夹并点击“复制 S3 URI”，或直接复制浏览器地址栏，然后粘贴到这里。';

  @override
  String get bucket_guideS3_4 => '区域显示在存储桶列表的“AWS 区域”列中。粘贴控制台地址会自动填写。';

  @override
  String get bucket_guideGcs_1 =>
      '在 Google Cloud 控制台中打开 Cloud Storage → 存储桶。请确认顶部的项目。';

  @override
  String get bucket_guideGcs_2 => '点击存储桶名称，打开要导入的文件夹。';

  @override
  String get bucket_guideGcs_3 => '使用文件夹路径（gs://…）旁的复制按钮，或直接复制浏览器地址栏，然后粘贴到这里。';

  @override
  String get bucket_guideNas_1 =>
      '在 NAS 管理页面开启兼容 S3 的服务（如 MinIO、QNAP QuObjects）。';

  @override
  String get bucket_guideNas_2 => '在该服务的设置中找到其地址（https://host:port）和存储桶名称。';

  @override
  String get bucket_guideNas_3 =>
      '输入 https://host:port/bucket/folder。必须能在此浏览器中通过 HTTPS 打开。';

  @override
  String get bucket_regionTip => '显示在 S3 存储桶列表的“AWS 区域”列中。不确定时保持自动即可。';

  @override
  String get data_addDrive => 'Google 云端硬盘';

  @override
  String get data_addDriveHint => '导入从 Google 云端硬盘中选择的文件';

  @override
  String get drive_title => '从 Google 云端硬盘导入';

  @override
  String get drive_intro =>
      '本应用只能读取你选择的文件（drive.file）。要导入整个文件夹，请打开文件夹并一起选中文件（Shift 或 Ctrl+A）。';

  @override
  String get drive_pick => '从 Google 云端硬盘选择文件';

  @override
  String get drive_pickAgain => '重新选择';

  @override
  String drive_import(int count) {
    return '导入 $count 项';
  }

  @override
  String get drive_step_config => '设置';

  @override
  String get drive_step_load => '加载 Google 组件';

  @override
  String get drive_step_auth => 'Google 权限';

  @override
  String get drive_step_pick => '选择文件';

  @override
  String get drive_step_download => '下载';

  @override
  String get drive_ok_config => '已就绪';

  @override
  String get drive_ok_load => '已加载';

  @override
  String get drive_ok_auth => '已允许读取你选择的文件';

  @override
  String drive_ok_pick(int count) {
    return '已选择 $count 项';
  }

  @override
  String drive_ok_download(int count) {
    return '已下载 $count 项';
  }

  @override
  String drive_downloading(int done, int total) {
    return '正在下载 $done/$total';
  }

  @override
  String drive_skipped(int count) {
    return '已跳过 $count 项（类型不支持或文件过大）';
  }

  @override
  String drive_failedSome(int count) {
    return '$count 项无法下载';
  }

  @override
  String get drive_p_notConfigured => '需要运营者设置：尚未配置 Google OAuth 客户端 ID。';

  @override
  String get drive_p_unsupported => 'Google 云端硬盘导入仅在网页浏览器中可用。';

  @override
  String get drive_p_scriptFailed => '无法加载 Google 组件。请检查网络和广告拦截器。';

  @override
  String get drive_p_popupBlocked => '登录弹窗被拦截。请通过地址栏右侧的图标允许弹窗，然后重新选择。';

  @override
  String get drive_p_popupClosed => '登录窗口已关闭。请点击“重新选择”。';

  @override
  String get drive_p_consentDenied => '未授予权限。请在权限页面勾选 Google 云端硬盘项。';

  @override
  String get drive_p_cancelled => '未选择任何文件。';

  @override
  String get drive_p_apiDisabled => '本应用的 Google Drive API 已关闭，请告知运营者。';

  @override
  String get drive_p_noPermission => '没有权限或权限已过期，请重新授权。';

  @override
  String get drive_p_notFound => '找不到文件。';

  @override
  String get drive_p_network => '下载时发生网络错误。';

  @override
  String drive_p_noUsable(int count) {
    return '所选 $count 个文件都无法导入（最大 100 MB 的图片、CSV、JSON、文本）。';
  }

  @override
  String get drive_fix_retry => '重新加载';

  @override
  String get drive_fix_consent => '重新授权';

  @override
  String get drive_fix_enableApi => '开启 Drive API（运营者）';

  @override
  String get drive_fix_enablePicker => '开启 Picker API（运营者）';

  @override
  String get drive_adminHint =>
      '运营者：请在 Google Cloud 控制台开启 Google Drive API 和 Google Picker API，并确认浏览器 API 密钥允许两者。';

  @override
  String get admin_title => '运营控制台';

  @override
  String get admin_menu => '运营控制台';

  @override
  String get admin_refresh => '刷新';

  @override
  String get admin_summary => '概览';

  @override
  String get admin_requests => '功能请求';

  @override
  String get admin_shared => '共享项目';

  @override
  String admin_sharedActive(int count) {
    return '7 天内活跃 $count 个';
  }

  @override
  String get admin_invites => '有效邀请';

  @override
  String get admin_users => '用户';

  @override
  String get admin_usersHint => '请查看控制台或每日摘要';

  @override
  String get admin_statsDenied =>
      '统计需要最新的 Firestore 规则，请部署：firebase deploy --only firestore:rules';

  @override
  String admin_statsFailed(String error) {
    return '无法加载统计：$error';
  }

  @override
  String get admin_switches => '功能开关';

  @override
  String get admin_switchesHint => '在 Firestore 的 app_config/features 中修改。';

  @override
  String get admin_switchCollab => '协作数据共享（collab_data）';

  @override
  String get admin_on => '开';

  @override
  String get admin_off => '关';

  @override
  String get admin_edit => '编辑';

  @override
  String admin_admins(int count) {
    return '$count 名运营者';
  }

  @override
  String get admin_links => '快捷链接';

  @override
  String get admin_linkUsers => '用户（Firebase Authentication）';

  @override
  String get admin_linkFirestore => '数据（Firestore）';

  @override
  String get admin_linkApis => '已启用的 API（Google Cloud）';

  @override
  String get admin_linkOauth => 'OAuth 客户端、API 密钥';

  @override
  String get admin_linkUsage => '用量与结算';

  @override
  String get admin_linkDigest => '每日摘要 Issue（GitHub）';

  @override
  String get admin_linkActions => '工作流运行（GitHub Actions）';

  @override
  String get drive_p_rateLimited => 'Google 目前正在限制请求。请等一分钟后重新选择。';

  @override
  String drive_overBudget(int count, String limit) {
    return '为保持每次导入不超过 $limit 项，已跳过 $count 项。其余请下次导入。';
  }

  @override
  String get drive_fix_pickAgain => '重新选择';

  @override
  String get taxo_kindTitle => '要标注什么？';

  @override
  String get taxo_classesTitle => '每个标注的类别';

  @override
  String get taxo_group_item => '整条数据';

  @override
  String get taxo_group_region => '图片中的区域';

  @override
  String get taxo_group_span => '范围';

  @override
  String get taxo_kind_item => '逐项分类';

  @override
  String get taxo_kind_item_desc => '为每个文件（图片、文本、序列）指定类别。';

  @override
  String get taxo_kind_pair => '配对比较';

  @override
  String get taxo_kind_pair_desc => '标注两项之间的关系。';

  @override
  String get taxo_kind_mask => '涂抹区域';

  @override
  String get taxo_kind_mask_desc => '在网格上涂抹像素（分割）。';

  @override
  String get taxo_kind_box => '框';

  @override
  String get taxo_kind_box_desc => '用框圈出物体（检测）。';

  @override
  String get taxo_kind_polygon => '多边形';

  @override
  String get taxo_kind_polygon_desc => '勾勒物体轮廓（实例分割）。';

  @override
  String get taxo_kind_point => '关键点';

  @override
  String get taxo_kind_point_desc => '放置关节等命名点。';

  @override
  String get taxo_kind_textSpan => '文本范围';

  @override
  String get taxo_kind_textSpan_desc => '在文档中选择词语（NER、个人信息等）。';

  @override
  String get taxo_kind_timeSpan => '时间范围';

  @override
  String get taxo_kind_timeSpan_desc => '在时间序列中选择起止范围（事件、异常）。';

  @override
  String get taxo_classes_exclusive => '单选';

  @override
  String get taxo_classes_multiLabel => '多选';

  @override
  String get taxo_classes_binary => '有 / 无';

  @override
  String get taxo_classes_exclusive_hint => '每个标注恰好一个类别。';

  @override
  String get taxo_classes_multiLabel_hint => '一次可选任意数量的类别。';

  @override
  String get taxo_classes_binary_hint => '只有一个类别，标出其所在位置（二值）。';

  @override
  String get taxo_fixed_attrs => '每个标记一个类别，可另加标签。';

  @override
  String get taxo_fixed => '每个标注一个类别。';

  @override
  String get mode_timeSeriesSpan => '时间范围';

  @override
  String get mode_desc_timeSeriesSpan => '在 .csv 序列上拖动，为范围（事件、异常、活动）标注类别。';

  @override
  String get timeSpan_notSeries => '此项不是时间序列。时间范围标注适用于 .csv 文件。';

  @override
  String get timeSpan_hint =>
      '在图表上拖动，用选中的类别标记范围（1–9 选择类别）。点击范围可选中；点击其他类别可更改，按 Delete 删除。';

  @override
  String get timeSpan_inputHintTouch => '在图表上拖动以标记范围，点击范围可选中。';

  @override
  String get timeSpan_delete => '删除范围';

  @override
  String get timeSpan_clear => '清除范围';

  @override
  String get timeSpan_clearConfirm => '要删除此项上的所有范围吗？';

  @override
  String timeSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个范围',
      zero: '还没有范围',
    );
    return '$_temp0';
  }

  @override
  String timeSpan_samples(int count) {
    return '$count 个样本';
  }

  @override
  String get timeSpan_zoomIn => '放大';

  @override
  String get timeSpan_zoomOut => '缩小';

  @override
  String get timeSpan_zoomFit => '显示全部';

  @override
  String get timeSpan_zoomHintDesktop =>
      '滚轮：缩放、Shift+滚轮、横向滚动或按住滚轮拖动：移动、触控板双指捏合';

  @override
  String get timeSpan_zoomHintTouch => '双指：缩放和移动';

  @override
  String get timeSpan_overview => '完整序列 — 拖动以移动视图';

  @override
  String get tags_title => '标签';

  @override
  String get tags_selectMark => '标签 — 选中一个标记即可添加标签';

  @override
  String get tags_sectionTitle => '标签（可选）';

  @override
  String get tags_sectionHint => '每个标记额外的是/否属性，如遮挡、截断、不确定。一个标记有一个类别和任意数量的标签。';

  @override
  String get tags_inputHint => '添加标签（逗号或 Enter）';

  @override
  String tags_remove(String name) {
    return '移除标签 $name';
  }

  @override
  String get quality_title => '协作质量';

  @override
  String get quality_noConflicts => '没有分歧记录。';

  @override
  String quality_conflictAgreement(int count, String percent) {
    return '$count 处分歧、平均一致度 $percent';
  }

  @override
  String get quality_member => '成员';

  @override
  String get quality_labels => '标注';

  @override
  String get quality_approval => '已确认';

  @override
  String get quality_approvalHint => '该成员已审核标注中被确认的比例';

  @override
  String get quality_needsFix => '需修改';

  @override
  String get quality_reviews => '审核';

  @override
  String get quality_conflicts => '分歧';

  @override
  String get quality_agreementHint => '该成员参与的分歧，以及候选标注的平均接近程度（100% = 相同）';

  @override
  String get quality_me => '我';

  @override
  String get quality_unknown => '（未知）';

  @override
  String get collab_roleReviewer => '审核员';

  @override
  String get collab_reviewerNote => '你是审核员：可以标注，并裁定成员有分歧的项。';

  @override
  String get collab_disputeNote =>
      '成员对同一项标注不同时，保留最先到达服务器的值，该项等待审核。由你或审核员在审核页面裁定。';

  @override
  String get dispute_title => '分歧';

  @override
  String get dispute_someone => '另一名成员';

  @override
  String dispute_openBody(String names) {
    return '$names 的标注不同、等待审核';
  }

  @override
  String get dispute_serverKept => '裁定前保留最先到达服务器的值。';

  @override
  String get dispute_review => '比较并裁定';

  @override
  String get dispute_view => '查看候选';

  @override
  String get dispute_intro => '下方显示各成员的标注。选择一个即可裁定，结果和备注会共享给所有人。';

  @override
  String get dispute_pick => '使用此项';

  @override
  String get dispute_acceptCurrent => '以当前值裁定';

  @override
  String get dispute_current => '此设备上的当前值';

  @override
  String get dispute_noteLabel => '备注（可选）';

  @override
  String get dispute_noteHint => '所有成员可见';

  @override
  String get dispute_customHint => '要以你自己的修改裁定，请先在标注页面编辑标注，然后选择“以当前值裁定”。';

  @override
  String get dispute_onlyResolvers => '由所有者或审核员裁定。';

  @override
  String get dispute_resolved => '裁定已保存';

  @override
  String dispute_failed(String error) {
    return '无法保存裁定：$error';
  }

  @override
  String dispute_resolvedBy(String name) {
    return '由 $name 裁定';
  }

  @override
  String dispute_chose(String name) {
    return '选择了 $name 的标注';
  }

  @override
  String get dispute_choseCustom => '选择了编辑后的标注';

  @override
  String dispute_note(String note) {
    return '备注：$note';
  }

  @override
  String get dispute_dismiss => '知道了';

  @override
  String dispute_marks(int count) {
    return '$count 个标记';
  }

  @override
  String get dispute_noPreview => '无预览 — 请在标注页面打开';

  @override
  String get review_disputed => '有分歧';

  @override
  String export_excludeDisputed(int count) {
    return '排除 $count 个有分歧的项';
  }

  @override
  String get export_excludeDisputedHint => '成员有分歧的项在裁定前不会导出。';

  @override
  String get collab_doubleCheck => '盲审双重标注';

  @override
  String get collab_doubleCheckHint =>
      '这部分项目由两名互相看不到对方标注的成员标注。一致记为同意，不一致等待审核。由此得到真实的一致度（κ）。';

  @override
  String get collab_doubleCheckOff => '关闭';

  @override
  String collab_doubleCheckOn(int percent) {
    return '$percent% 的项目会被盲审双重标注：在你标注之前，其他成员的标注是隐藏的。';
  }

  @override
  String dispute_checkOpenBody(String names) {
    return '与 $names 的双重标注不一致、等待审核';
  }

  @override
  String quality_doubleCheck(int count, String percent, String kappa) {
    return '盲审双重标注：$count、一致度 $percent、κ $kappa';
  }

  @override
  String get quality_kappaHint =>
      'κ（Cohen\'s kappa）是超出偶然的一致度：1 = 完全一致，0 = 与偶然无异。用于单选分类。';

  @override
  String get collab_assign => '项目分配';

  @override
  String get collab_assignHint =>
      '将项目分给选定的成员。双重检查样本也会分给下一名成员。分配只是参考，有编辑权限的人仍可标注任何项。';

  @override
  String get collab_assignOn => '项目已分配。在项目列表中使用“我的”筛选查看你的项。';

  @override
  String collab_assignedCount(int count) {
    return '已分配 $count';
  }

  @override
  String get itemBrowser_mine => '我的';

  @override
  String get quality_assigned => '已分配';

  @override
  String get quality_assignedHint => '项目分配下的已标注 / 已分配';

  @override
  String get agent_setupTitle => '一次添加到所有应用';

  @override
  String get agent_setupDesc =>
      '查找本机上的 Claude、Claude Code、Cursor、VS Code 和 Codex，并分别添加 zae-labeler。';

  @override
  String get agent_setupNote => '完成后请退出并重新打开智能体应用。网页无法查看电脑上的应用，所以由这条命令完成扫描。';

  @override
  String get agent_manualTitle => 'Claude Code、Codex、其他应用（终端）';

  @override
  String get agent_claudeDesktopPart => 'Claude 桌面应用';

  @override
  String get agent_claudeCodePart => 'Claude Code（终端、桌面应用的 Code 标签页）';

  @override
  String get agent_copilotDesc =>
      '在 VS Code 中，Agent 模式下的 GitHub Copilot 聊天会使用这些工具。';

  @override
  String get agent_troubleTitle => '连接不上？';

  @override
  String get agent_trouble1 => '完全退出智能体应用（包括托盘/菜单栏）后重新打开。助手会随应用启动。';

  @override
  String get agent_trouble2 =>
      '在 Claude 中检查 设置 → 扩展 里 zae-labeler 是否已开启，然后开始新的对话。';

  @override
  String get sync_permissionDenied => '由于访问权限变更，部分共享项目无法同步。你的标注仍安全保存在此设备上。';

  @override
  String get agent_addTitle => '1. 将 zae-labeler 添加到智能体应用';

  @override
  String get agent_addDesc => '点击你所用应用的按钮并在应用中确认。若未连接，请重新打开应用。';

  @override
  String get agent_addClaudeHint => '打开文件后点击“安装”。无需 Node.js。';

  @override
  String get agent_addAppHint => '将打开 Cursor，点击“安装”。';

  @override
  String get agent_addCopilotHint => '用于 GitHub Copilot，将打开 VS Code。';

  @override
  String get agent_manualDesc => '适用于终端工具，或一次添加到本机所有应用。';

  @override
  String get agent_desktopTitle => '一键连接';

  @override
  String get agent_desktopDesc =>
      '查找本机上的 Claude、Claude Code、Cursor、VS Code 和 Codex 并分别添加 zae-labeler。原设置会保存为 .bak。';

  @override
  String get agent_desktopButton => '查找并连接智能体应用';

  @override
  String get agent_desktopScanning => '正在查找应用…';

  @override
  String get agent_desktopNoNode =>
      '未安装 Node.js，因此只能使用下方的 Claude 扩展。要连接其他应用，请安装 Node.js 18 或更高版本后重试。';

  @override
  String get agent_desktopNone => '本机上未找到智能体应用。请安装后重试。';

  @override
  String get agent_desktopRestart => '请退出并重新打开上述应用以完成连接。';

  @override
  String get agent_resultAdded => '已添加';

  @override
  String get agent_resultUpdated => '已更新（之前已添加）';

  @override
  String get agent_resultFailed => '无法修改其设置文件';

  @override
  String get agent_addEachTitle => '或添加到单个应用';

  @override
  String get agent_otherTitle => '也连接其他应用';

  @override
  String get agent_otherDesc =>
      '查找本机上的 Claude Code、Cursor、VS Code 和 Codex 并分别添加 zae-labeler。原设置会保存为 .bak。';

  @override
  String get agent_otherButton => '查找并连接其他应用';

  @override
  String get agent_setupFailed => '无法连接助手。请更新智能体应用中的 zae-labeler（重新添加）后重试。';

  @override
  String get agent_useNowTitle => '向智能体提出请求';

  @override
  String get agent_addEachDesc => 'Claude 扩展或 Cursor / VS Code 按钮。';

  @override
  String get agent_addDescWeb => '点击你所用应用的按钮并在应用中确认。连接一个应用后，其余的可在此一键添加。';

  @override
  String get agent_noAgentHint => '没有智能体应用？也可以用你自己的 API 密钥标注：审核 → AI 预标注（✨）。';

  @override
  String get agent_resultExtension => '已通过 Claude 扩展连接';

  @override
  String get agent_trouble3 =>
      '尽量使用 Chrome 或 Edge。Cursor、VS Code、Claude Code 和 Codex 还需要 Node.js 18 或更高版本。';

  @override
  String agent_restartApps(String apps) {
    return '请退出并重新打开 $apps 以完成连接。';
  }

  @override
  String get agent_pressedHint => '请在应用中确认。连接后会变绿。';

  @override
  String get agent_stepPermission => '在浏览器中允许';

  @override
  String get agent_stepPermissionDone => '已允许';

  @override
  String get agent_stepPermissionDenied => '已被阻止 — 请允许后继续';

  @override
  String get agent_permissionDeniedHow =>
      '点击地址栏左侧图标 → 网站设置 → 将“本地网络访问”设为允许，然后返回。';

  @override
  String get agent_checkAgain => '重新检查';

  @override
  String get agent_stepAdd => '添加到智能体应用';

  @override
  String get agent_stepAddTodo => '点击你所用应用的按钮';

  @override
  String get agent_stepAddPressed => '等待你在应用中确认';

  @override
  String get agent_stepAddDone => '已添加';

  @override
  String get agent_stepConnect => '连接到应用';

  @override
  String get agent_stepConnectWaiting => '正在等待智能体应用…';

  @override
  String get agent_stepAsk => '向智能体提出请求';

  @override
  String get agent_stepAskTodo => '将此粘贴到你的智能体';

  @override
  String get agent_stepAskDone => '智能体正在工作';

  @override
  String get agent_allDone => '全部就绪';

  @override
  String get agent_stepPermissionAsk => '浏览器询问时点击“允许”';

  @override
  String get splash_featClassify => '逐项分类';

  @override
  String get splash_featBox => '画框';

  @override
  String get splash_featSeg => '涂抹区域';

  @override
  String get splash_featAgent => 'AI 预标注';

  @override
  String get splash_or => '或';

  @override
  String get splash_subline => '数据不会上传到服务器，只保存在你的设备上。';

  @override
  String get splash_featPolygon => '多边形轮廓';

  @override
  String get splash_featKeypoint => '标关键点';

  @override
  String get splash_featTimeseries => '文本、时间范围';

  @override
  String get splash_featCollab => '多人协作标注';

  @override
  String get splash_featReview => '审核与比较';

  @override
  String get splash_featExport => '导出为 COCO/YOLO';

  @override
  String get common_clear => '清除';

  @override
  String get projectList_statProjects => '个项目';

  @override
  String get projectList_statActive => '进行中';

  @override
  String projectList_statDone(int percent) {
    return '已标注 ($percent%)';
  }

  @override
  String data_acceptsTitle(String kind) {
    return '$kind 可打开的数据';
  }

  @override
  String data_skippedByFormat(int count, String kind) {
    return '已跳过 $count 个 $kind 无法打开的文件。';
  }

  @override
  String data_incompatible(int count, String kind) {
    return '$count 项无法在$kind中打开。';
  }

  @override
  String get data_removeIncompatible => '移除这些项';

  @override
  String data_removedIncompatible(int count) {
    return '已移除 $count 项。';
  }

  @override
  String get data_incompatibleRow => '此标注类型无法打开';

  @override
  String labeling_incompatibleTitle(String kind) {
    return '$kind无法打开此文件';
  }

  @override
  String labeling_incompatibleBody(String type) {
    return '这里无法标注 $type 文件。请在项目设置中移除，或跳到下一项。';
  }

  @override
  String get keypoint_pointsTitle => '点';

  @override
  String get segmentation_toolsTitle => '工具';

  @override
  String get status_aiDraft => 'AI 建议';

  @override
  String labeling_aiDraftTitle(String agent) {
    return '$agent 的建议';
  }

  @override
  String get labeling_aiDraftBody => '请检查。正确就确认；不正确就修改后再确认。';

  @override
  String get labeling_aiDraftEdited => '已编辑';

  @override
  String get labeling_aiConfirmNext => '确认并下一项';

  @override
  String get review_aiAccuracy => 'AI 建议准确率';

  @override
  String review_aiAcceptRate(int percent, int count) {
    return '$percent% 原样保留（已确认 $count）';
  }

  @override
  String get review_aiNoneConfirmed => '尚无确认';

  @override
  String get review_aiAsIs => '原样保留';

  @override
  String get review_aiEdited => '人工修改';

  @override
  String get review_aiPending => '等待中';

  @override
  String get agent_disconnectTitle => '断开连接';

  @override
  String get agent_disconnectDesc =>
      '从本机的智能体应用（Claude、Cursor、VS Code、Codex）中移除 zae-labeler，并关闭此处的连接。你的智能体订阅不会被取消。';

  @override
  String get agent_disconnectButton => '与智能体应用断开连接';

  @override
  String get agent_disconnectConfirmTitle => '要断开智能体吗？';

  @override
  String get agent_disconnectConfirmBody =>
      '智能体将无法再读取你的项目或添加标注。项目和标注会保留，你随时可以重新连接。';

  @override
  String get agent_disconnectConfirm => '断开连接';

  @override
  String get agent_disconnectManual =>
      '没有助手时浏览器无法修改应用设置。请在终端运行此命令，或从各应用的 MCP 设置中删除“zae-labeler”。';

  @override
  String get agent_disconnectFailed => '无法连接助手。请尝试下面的命令。';

  @override
  String get agent_disconnectNone => '本机上没有已连接的智能体应用。';

  @override
  String agent_disconnectRestart(String apps) {
    return '请退出并重新打开 $apps 以完成断开。';
  }

  @override
  String get agent_resultRemoved => '已断开';

  @override
  String get agent_resultNotRegistered => '未连接';

  @override
  String get agent_resultRemoveExtension =>
      '请在 Claude 中移除：设置 → 扩展 → zae-labeler';

  @override
  String collabSetup_shareRequested(String email) {
    return '已保存你的 Google 账号（$email）。所有者打开应用并共享文件夹后即可下载。';
  }

  @override
  String collabSetup_sharedMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已与 $count 名成员共享云端硬盘文件夹',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_shareMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '与 $count 名成员共享',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_shareMembersHint =>
      '已连接 Google 云端硬盘的成员正在等待。他们将获得项目文件夹的查看权限。';

  @override
  String get collabSetup_ownerUploads => '所有者将数据文件上传到自己的 Google 云端硬盘并共享。';

  @override
  String get collabSetup_memberDriveHint =>
      '下载时需要连接你的 Google 账号。首次请在云端硬盘窗口中选中所有文件（应用只读取你选择的文件）。';

  @override
  String get collabSetup_driveWebOnly =>
      '数据文件在网页版中通过 Google 云端硬盘共享。在这里请自行关联相同的文件。';

  @override
  String get collabSetup_linkShare => '任何拿到链接的人都可下载';

  @override
  String get collabSetup_linkShareHint =>
      '成员无需登录 Google 即可下载。知道文件夹链接的任何人都能查看文件。';

  @override
  String collabSetup_driveUsage(String size) {
    return '所有者的 Google 云端硬盘中存储了 $size';
  }

  @override
  String get drive_p_quotaExceeded => '你的 Google 云端硬盘存储空间已满。';

  @override
  String get driveBackup_title => 'Google 云端硬盘备份';

  @override
  String get driveBackup_intro =>
      '将此项目的数据文件保存在 Google 云端硬盘的“ZAE Labeler”文件夹中，并在其他设备上下载。';

  @override
  String get driveBackup_connect => '连接 Google 云端硬盘';

  @override
  String driveBackup_status(int here, int drive, int total) {
    return '此设备 $here、云端硬盘 $drive、共 $total';
  }

  @override
  String driveBackup_upload(int count) {
    return '上传到云端硬盘（$count）';
  }

  @override
  String driveBackup_download(int count) {
    return '下载到这里（$count）';
  }

  @override
  String get driveBackup_synced => '全部已同步。';

  @override
  String driveBackup_missing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项既不在此设备上，也不在云端硬盘中。',
    );
    return '$_temp0';
  }

  @override
  String get driveBackup_webOnly => 'Google 云端硬盘备份仅在网页版中可用。';

  @override
  String get projectTile_drive => 'Google 云端硬盘备份';

  @override
  String get projectTile_driveHint => '在你的设备之间传输数据文件';

  @override
  String get fmt_vocXml => 'Pascal VOC XML';

  @override
  String get fmt_vocXml_desc =>
      '每张图片在 Annotations/ 中一个 XML（像素框）。适用于 TensorFlow、MMDetection 及多数检测工具。';

  @override
  String get fmt_conll => 'CoNLL（BIO）';

  @override
  String get fmt_conll_desc => '每行一个词元及 B-/I-/O 标签，句子之间空一行。用于 NER 训练。';

  @override
  String get fmt_labelStudio => 'Label Studio JSON';

  @override
  String get fmt_labelStudio_desc => 'Label Studio 可导入的任务列表，便于在其他标注工具中继续。';

  @override
  String get fmt_huggingFace => 'Hugging Face 数据集';

  @override
  String get fmt_huggingFace_desc =>
      '用于 datasets.load_dataset(\"imagefolder\") 的文件 + metadata.jsonl；文本片段为 tokens 和 ner_tags。';

  @override
  String get prediction_asConfirmed => '保存为已确认标注';

  @override
  String predict_newClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个类别是本项目没有的',
    );
    return '$_temp0';
  }

  @override
  String get predict_addClasses => '添加到项目类别';

  @override
  String predict_skipNewClass(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '使用这些类别的 $count 项将被跳过',
    );
    return '$_temp0';
  }

  @override
  String get predict_confirmedKept => '保存为普通标注（无 AI 建议标记）。已确认的标注不会改变。';

  @override
  String get export_preview => '预览';

  @override
  String get export_previewEmpty => '还没有标注 — 空导出就是这样。';

  @override
  String get export_previewFailed => '无法生成预览。';

  @override
  String export_previewMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '以及另外 $count 个文件',
    );
    return '$_temp0';
  }

  @override
  String common_showAllCount(int count) {
    return '显示全部（$count）';
  }

  @override
  String get common_collapse => '收起';

  @override
  String projectImport_withLabels(String name, int count) {
    return '已导入 $name，含 $count 个标注。';
  }

  @override
  String get bbox_classForNew => '新框';

  @override
  String get bbox_classForSelected => '此框';

  @override
  String get bbox_nextBox => '下一个框（Tab）';

  @override
  String get bbox_duplicate => '复制';

  @override
  String get bbox_zoomToBox => '放大到框';

  @override
  String get bbox_reviewDone => '已查看所有框';

  @override
  String get shortcut_nudgeBox => '微移选中的框（Shift：大步）';

  @override
  String get shortcut_cycleBoxes => '放大并逐个查看框';

  @override
  String get guide_title => '标注方法';

  @override
  String get guide_open => '查看用法';

  @override
  String guide_banner(String kind) {
    return '第一次使用$kind标注？花一分钟看看用法';
  }

  @override
  String get guide_next => '下一步';

  @override
  String get guide_prev => '上一步';

  @override
  String get guide_done => '开始使用';

  @override
  String get guide_skip => '跳过';

  @override
  String get guide_sampleClasses => '汽车,行人,信号灯';

  @override
  String get guide_box1_t => '拖动绘制';

  @override
  String get guide_box1_b => '选好类别，从物体的一角拖到对角。';

  @override
  String get guide_box2_t => '立即修改类别';

  @override
  String get guide_box2_b => '类别选错了？点击该框上的标签重新选择。';

  @override
  String get guide_box3_t => '点击选中后调整';

  @override
  String get guide_box3_b => '点一下框会出现手柄。拖动可改大小和位置，点标签可改类别。';

  @override
  String get guide_box4_t => '选择重叠的框';

  @override
  String get guide_box4_b => '点击重叠处会先选中最小的框。再次点击同一位置可依次切换。';

  @override
  String get guide_box5_t => '逐个检查';

  @override
  String get guide_box5_b => '“下一个框”会依次放大每个框——便于检查 AI 建议或他人的工作。';

  @override
  String get guide_zoom_t => '放大以求精确';

  @override
  String get guide_zoom_bTouch => '双指捏合可缩放和平移。绘制或调整大小时，放大镜会显示手指下方的内容。长按打开快捷菜单。';

  @override
  String get guide_zoom_bDesktop => '滚动可缩放，按住滚轮拖动可平移（触控板上用双指捏合）。右键打开快捷菜单。';

  @override
  String get guide_nav_t => '前往下一项';

  @override
  String get guide_nav_bTouch => '使用底部的“下一个”。点击中间的计数可打开完整项目列表。所有内容自动保存。';

  @override
  String get guide_nav_bDesktop => '用 ← → 移动，N 跳到下一个未标注项。按 ? 查看全部快捷键。所有内容自动保存。';

  @override
  String get guide_poly1_t => '点击各点勾勒轮廓';

  @override
  String get guide_poly1_b => '沿物体轮廓点击。再次点击第一个点即可闭合形状。';

  @override
  String get guide_poly2_t => '调整点和形状';

  @override
  String get guide_poly2_b => '点击形状选中，然后拖动点移动它，或拖动内部移动整个形状。';

  @override
  String get guide_point1_t => '按顺序放置命名点';

  @override
  String get guide_point1_b => '选择点名称并点击图片，会自动选中下一个空点。';

  @override
  String get guide_point2_t => '移动点';

  @override
  String get guide_point2_b => '拖动已放置的点即可移动。被遮挡的点可标记为遮挡。';

  @override
  String get guide_mask1_t => '用画笔涂抹';

  @override
  String get guide_mask1_b => '选择类别并涂抹物体。涂出界时用橡皮擦擦掉。';

  @override
  String get guide_mask2_t => '填充与边缘描绘';

  @override
  String get guide_mask2_b => '填充会一次涂满你点击处的相似区域。边缘描绘在放置点时吸附到边界，并填充内部。';

  @override
  String get guide_cls1_t => '选择类别';

  @override
  String get guide_cls1_b => '点击匹配的类别就会进入下一项（可在设置中关闭）。';

  @override
  String get guide_text1_t => '拖选词语';

  @override
  String get guide_text1_b => '在文本中拖选词语，然后点击类别。';

  @override
  String get guide_text2_t => '编辑片段';

  @override
  String get guide_text2_b => '点击已标记的片段选中，点击其他类别可更改，或将其删除。';

  @override
  String get guide_series1_t => '在图表上拖出范围';

  @override
  String get guide_series1_b => '选择类别，在图表上拖动以标记范围。';

  @override
  String get guide_series2_t => '编辑范围';

  @override
  String get guide_series2_b => '点击已标记的范围选中，点击其他类别可更改，或将其删除。';

  @override
  String get guide_title_project => '如何创建项目';

  @override
  String get guide_title_review => '审核页面用法';

  @override
  String get guide_title_collab => '协作用法';

  @override
  String get guide_pc1_t => '名称和标注类型';

  @override
  String get guide_pc1_b => '填写名称并选择任务类型。只接受符合该类型的数据。';

  @override
  String get guide_pc2_t => '添加数据';

  @override
  String get guide_pc2_bTouch =>
      '使用“选择文件”或“选择文件夹”。ZIP 会自动解压，也可以粘贴网址列表。数据保存在此设备上。';

  @override
  String get guide_pc2_bDesktop =>
      '将文件、文件夹或 ZIP 拖到窗口中，或使用按钮。也可以粘贴网址列表。数据保存在此设备上。';

  @override
  String get guide_pc3_t => '设置类别（名称）';

  @override
  String get guide_pc3_b => '点击从文件名找到的候选即可添加，拖动可调整顺序。前 9 个可用 1–9 键选择。';

  @override
  String get guide_pc4_t => '开始标注';

  @override
  String get guide_pc4_b => '点击项目卡片上的“标注”即可开始。会自动保存。';

  @override
  String get guide_rv1_t => '一目了然';

  @override
  String get guide_rv1_b => '摘要显示标注了多少。用筛选只看需要的项。';

  @override
  String get guide_rv2_t => '确认或标记需修改';

  @override
  String get guide_rv2_bTouch => '向右滑动项目以确认，向左滑动标为需修改。可为需修改留下备注。';

  @override
  String get guide_rv2_bDesktop => '用 ↑↓ 移动，按 A 确认，按 F 标为需修改。Enter 打开该项即可立即修改。';

  @override
  String get guide_rv3_t => 'AI 建议';

  @override
  String get guide_rv3_b => 'AI 贴的标注或从其他工具导入的标注会显示为“AI 初稿”。逐个打开，对的就确认，不对就修改。';

  @override
  String get guide_rv4_t => '导出';

  @override
  String get guide_rv4_b => '选择格式即可预览并下载。选择多个会打包成一个 ZIP。';

  @override
  String get guide_cb1_t => '发送邀请链接';

  @override
  String get guide_cb1_b => '选择权限并创建邀请链接。链接 7 天内有效。';

  @override
  String get guide_cb2_t => '角色';

  @override
  String get guide_cb2_b => '编辑：可以标注。审核：还能裁定分歧。查看：只读。可随时在成员列表中更改。';

  @override
  String get guide_cb3_t => '共享数据';

  @override
  String get guide_cb3_b => '所有者将数据上传到自己的 Google 云端硬盘，成员下载即可。已有相同文件的成员可直接关联。';

  @override
  String get guide_cb4_t => '裁定分歧';

  @override
  String get guide_cb4_b => '两人对同一项标注不同时会进入“等待审核”。由所有者或审核员在审核页面选择保留哪一个。';

  @override
  String get guide_sampleProject => '道路目标检测';

  @override
  String get askAi_title => '问 AI';

  @override
  String get askAi_intro => '可以问这个项目的情况(进度、样本不足的类别、先检查什么、团队质量),也可以问应用怎么用。';

  @override
  String get askAi_privacy =>
      '项目名称、类别、数量、文件名和标签会从本设备发送到 Anthropic。不会发送数据文件。费用由密钥所属账户支付。';

  @override
  String get askAi_hint => '输入问题';

  @override
  String get askAi_send => '发送';

  @override
  String get askAi_new => '新对话';

  @override
  String get askAi_thinking => '正在思考…';

  @override
  String askAi_usingTool(String tool) {
    return '正在查看$tool…';
  }

  @override
  String askAi_usedTools(String tools) {
    return '查看了: $tools';
  }

  @override
  String get askAi_toolStatus => '进度';

  @override
  String get askAi_toolProject => '项目设置';

  @override
  String get askAi_toolQuality => '团队质量';

  @override
  String get askAi_toolActivity => '最近工作';

  @override
  String get askAi_toolItems => '项目列表';

  @override
  String get askAi_q1 => '项目进展到哪里了，接下来该做什么？';

  @override
  String get askAi_q2 => '有缺少示例的类别吗？';

  @override
  String get askAi_q3 => '应该先审核什么？';

  @override
  String get askAi_q4 => '团队的标注质量怎么样？';

  @override
  String get askAi_truncated => '回答太长，已被截断。';

  @override
  String get askAi_keyNeeded => '要问 AI，请输入 Anthropic API 密钥。';

  @override
  String get askAi_saveKey => '保存密钥';

  @override
  String get askAi_errorAuth => 'API 密钥被拒绝。请检查密钥。';

  @override
  String get askAi_errorNetwork => '无法连接 Anthropic。请检查网络连接。';

  @override
  String get askAi_errorBusy => 'Anthropic 繁忙。请稍后再试。';

  @override
  String get askAi_errorRefusal => 'Claude 没有回答这个问题。请换一种问法。';

  @override
  String askAi_error(String error) {
    return '没有收到回答: $error';
  }

  @override
  String get driveAuto_switch => '自动备份';

  @override
  String get driveAuto_switchHint =>
      '连接 Drive 时，新文件会立即上传。在其他设备上打开时，会提示下载缺少的文件。';

  @override
  String driveAuto_uploading(int done, int total) {
    return '正在上传到 Drive $done/$total';
  }

  @override
  String driveAuto_downloading(int done, int total) {
    return '正在从 Drive 下载 $done/$total';
  }

  @override
  String get driveAuto_failed => 'Drive 同步失败。';

  @override
  String driveAuto_missingHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本设备缺少 $count 个文件。',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_download => '从 Drive 下载';

  @override
  String driveAuto_notUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 个文件未上传到 Drive。',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_connectUpload => '连接并上传';

  @override
  String get myPage_title => '我的页面';

  @override
  String get myPage_work => '我的工作';

  @override
  String get myPage_noWork => '本设备还没有记录任何工作。';

  @override
  String get myPage_last7 => '最近 7 天';

  @override
  String get myPage_last30 => '最近 30 天';

  @override
  String get myPage_activeDays => '工作天数(30 天)';

  @override
  String myPage_breakdown(int labels, int reviews, int ai) {
    return '最近 30 天: 标注 $labels、审核 $reviews、AI 和代理 $ai';
  }

  @override
  String myPage_lastWork(String when) {
    return '上次工作 $when';
  }

  @override
  String get myPage_workHint => '根据本设备保存的工作记录统计。';

  @override
  String get myPage_twoWeeksAgo => '2 周前';

  @override
  String get myPage_today => '今天';

  @override
  String myPage_projects(int count) {
    return '我的项目 ($count)';
  }

  @override
  String get myPage_noProjects => '还没有项目。';

  @override
  String myPage_progress(int done, int total) {
    return '已标注 $done/$total';
  }

  @override
  String get myPage_personal => '个人';

  @override
  String get myPage_shared => '协作';

  @override
  String myPage_myWork(int count) {
    return '我的工作 $count 条(30 天)';
  }

  @override
  String get myPage_device => '本设备';

  @override
  String myPage_deviceCounts(int projects, int items) {
    return '$projects 个项目、$items 个数据项';
  }

  @override
  String myPage_storage(String used, String quota) {
    return '在此浏览器中已用 $used,可用 $quota';
  }

  @override
  String get myPage_persisted => '即使空间不足,浏览器也会保留这些数据。';

  @override
  String get myPage_notPersisted => '空间不足时,浏览器可能会删除这些数据。开启云同步可保留副本。';

  @override
  String get myPage_deviceHint => '数据文件(图片、文本等)如果没有备份到 Google Drive,就只保存在本设备上。';

  @override
  String get myPage_persist => '请求浏览器保留数据';

  @override
  String get myPage_persistDenied => '这次浏览器没有允许。浏览器会根据使用频率等决定。';

  @override
  String get clearDevice_title => '清空本设备';

  @override
  String get clearDevice_confirm =>
      '先上传所有更改,然后删除本设备的项目、标签和数据文件,再从云端重新下载项目和标签。未备份到 Google Drive 的数据文件需要重新选择。';

  @override
  String get clearDevice_action => '清空';

  @override
  String get clearDevice_done => '已清空本设备并重新下载项目。';

  @override
  String get clearDevice_failed => '未能上传更改,因此没有删除任何内容。';

  @override
  String get clearDevice_hint => '释放空间。项目和标签会从云端重新下载。';

  @override
  String get askAi_toolHowTo => '使用指南';

  @override
  String get askAi_q5 => '怎样把这个项目导出为 YOLO?';

  @override
  String get feedback_menu => '发送意见或功能请求';

  @override
  String get feedback_title => '意见与功能请求';

  @override
  String get feedback_intro => '告诉我们你需要的功能或不方便的地方。开发者会阅读每一条。';

  @override
  String get feedback_kindFeature => '功能请求';

  @override
  String get feedback_kindProblem => '问题';

  @override
  String get feedback_kindOther => '其他';

  @override
  String get feedback_hint => '什么会有帮助?例如:“希望桌面应用也能把数据文件保存到 Google Drive。”';

  @override
  String get feedback_privacy => '会附上账号邮箱(便于回复)、设备类型和应用语言。其他用户看不到。';

  @override
  String get feedback_send => '发送';

  @override
  String get feedback_sent => '谢谢!已发送。';

  @override
  String get feedback_failed => '发送失败。请检查网络后重试。';

  @override
  String get feedback_signInNeeded => '登录后即可在应用内发送,我们也能回复你。';

  @override
  String get feedback_github => '改为在 GitHub 上发布';

  @override
  String get feedback_githubPublic => 'GitHub issue 是公开的:请不要写个人信息或数据。';

  @override
  String get feedback_none => '还没有收到意见。';

  @override
  String get feedback_adminSection => '意见与功能请求';

  @override
  String get feedback_wantDesktopDrive => '桌面应用也想用';

  @override
  String get feedback_desktopDriveText => '希望桌面应用也能把数据文件保存到 Google Drive。';

  @override
  String askAi_actApprove(Object count) {
    return '将 $count 个项目标为已确认';
  }

  @override
  String askAi_actNeedsFix(Object count) {
    return '将 $count 个项目退回为需修改';
  }

  @override
  String askAi_actClear(Object count) {
    return '清除 $count 个项目的检查标记';
  }

  @override
  String askAi_actOpen(Object name) {
    return '在标注界面打开:$name';
  }

  @override
  String get askAi_actAutoLabel => '为未标注的项目打开 AI 自动标注';

  @override
  String askAi_actNote(Object note) {
    return '备注:$note';
  }

  @override
  String askAi_actMore(Object count) {
    return '等另外 $count 个';
  }

  @override
  String askAi_actSkipped(Object count) {
    return '有 $count 个被排除(不存在、尚未标注或已标记)。';
  }

  @override
  String get askAi_actRun => '执行';

  @override
  String get askAi_actOpenButton => '打开';

  @override
  String get askAi_actDismiss => '不用了';

  @override
  String get askAi_actDone => '已完成。';

  @override
  String get askAi_actDismissed => '未执行。';

  @override
  String get askAi_actFailed => '执行失败。请在检查与统计页面重试。';

  @override
  String get askAi_toolPropose => '建议';

  @override
  String get projectTile_askAiHint => '询问进度、质量和用法';

  @override
  String get feedback_respond => '状态与回复';

  @override
  String get feedback_delete => '删除';

  @override
  String get feedback_statusReceived => '已收到';

  @override
  String get feedback_statusReviewing => '审核中';

  @override
  String get feedback_statusPlanned => '已计划';

  @override
  String get feedback_statusDone => '已完成';

  @override
  String get feedback_statusDeclined => '暂不考虑';

  @override
  String get feedback_replyHint => '发送者会看到的一句回复(可选)';

  @override
  String get feedback_replyVisible => '回复会显示在发送者的个人页面。不会显示你的邮箱。';

  @override
  String get feedback_replySave => '保存';

  @override
  String get feedback_requestThis => '我需要这个';

  @override
  String get feedback_mineTitle => '我的意见';

  @override
  String get feedback_mineSend => '发送意见';

  @override
  String get feedback_mineEmpty => '你还没有发送过意见。有不方便的地方或需要的功能,请告诉我们。';

  @override
  String get feedback_mineIntro => '你发送的意见和处理状态。';

  @override
  String feedback_mineReply(Object reply) {
    return '回复:$reply';
  }

  @override
  String get feedback_wantFormat => '我想添加其他格式';

  @override
  String feedback_dataFormatText(Object kind) {
    return '我想在$kind中添加这类文件:';
  }

  @override
  String get feedback_noFormat => '没有你想要的格式?';

  @override
  String get feedback_exportFormatText => '我想导出为这种格式:';

  @override
  String get feedback_importFormatText => '我想导入这种格式的预测结果:';

  @override
  String get feedback_wantMode => '没有你需要的标注方式?';

  @override
  String get feedback_labelingModeText => '我想做这种标注:';

  @override
  String get askAi_actRequest => '发送功能请求';

  @override
  String get feedback_wait => '请稍后再发送(每分钟一次)。';

  @override
  String get feedback_duplicate => '我们已经收到这条意见了,谢谢!';

  @override
  String get feedback_guestNote => '不登录也可以发送。回复会显示在本设备个人页面的“我的意见”中。';

  @override
  String get feedback_report => '报告';

  @override
  String feedback_errorText(Object message) {
    return '遇到了这个问题:$message';
  }

  @override
  String agentProposal_title(Object count) {
    return '电脑智能体的建议(待处理 $count 个)';
  }

  @override
  String timeSpan_formatColumn(String column, int total) {
    return '共 $total 列，只显示 $column 列';
  }

  @override
  String timeSpan_columnNth(int n) {
    return '第 $n';
  }

  @override
  String get timeSpan_formatIndex => '已跳过看似时间或序号的列';

  @override
  String timeSpan_formatSkipped(int count) {
    return '已跳过 $count 个空白或非数字单元格';
  }

  @override
  String timeSpan_formatRagged(int count) {
    return '有 $count 行的单元格数量不同';
  }

  @override
  String get nav_guide => '指南';

  @override
  String get nav_feedback => '反馈';

  @override
  String get nav_admin => '运营';

  @override
  String get nav_label => '主菜单';

  @override
  String get projectTile_notStarted => '未开始';

  @override
  String projectTile_members(int count) {
    return '$count 位成员';
  }

  @override
  String get nav_agent => 'PC 连接';

  @override
  String get projectList_newMenu => '更多添加方式';

  @override
  String get projectList_createNew => '新建';

  @override
  String get nav_todo => '待办';

  @override
  String get nav_activity => '动态';

  @override
  String get todo_attention => '需要处理';

  @override
  String get todo_continue => '继续上次的工作';

  @override
  String todo_conflicts(int count) {
    return '$count 处标注冲突';
  }

  @override
  String todo_warnings(int count) {
    return '$count 项有警告';
  }

  @override
  String get todo_setup => '完成协作设置';

  @override
  String get todo_empty => '目前没有待办事项。';

  @override
  String get todo_emptyHint => '开始标注的项目会显示在这里，方便继续工作。';

  @override
  String get activityFeed_hint => '所有项目的最近工作';

  @override
  String todo_remaining(int count) {
    return '剩余 $count 项';
  }

  @override
  String get todo_resume => '继续标注';

  @override
  String get todo_recent => '最近动态';

  @override
  String get todo_seeAll => '查看全部';

  @override
  String get todo_allClear => '没有需要处理的事项。';

  @override
  String get todo_noContinue => '开始标注的项目会显示在这里。';

  @override
  String get todo_goProjects => '前往项目';

  @override
  String get nav_models => '模型';

  @override
  String get hub_title => 'AI 模型';

  @override
  String get hub_intro => '连接帮助标注的 AI，并直接应用到项目。';

  @override
  String get hub_connected => '已连接的 AI';

  @override
  String get hub_claudeTitle => 'Claude (Anthropic API)';

  @override
  String get hub_claudeDesc => '查看图片和文本并建议标注。使用你自己的 API 密钥从本设备直接调用。';

  @override
  String get hub_keySet => '输入密钥';

  @override
  String get hub_keyChange => '更换密钥';

  @override
  String get hub_agentTitle => 'PC 智能体 (MCP)';

  @override
  String get hub_agentDesc => '让你已在用的智能体（Claude Desktop、Cursor 等）查看数据并建议标注。';

  @override
  String get hub_agentOpen => '连接设置';

  @override
  String get hub_importTitle => '导入自己模型的预测';

  @override
  String get hub_importDesc => '导入自己运行的模型结果（COCO、YOLO、JSON 等），在审核页面查看。';

  @override
  String get hub_pickProject => '选择项目';

  @override
  String get hub_apply => '应用到项目';

  @override
  String get hub_importPredictions => '导入预测';

  @override
  String get hub_unsupportedMode => '此类型暂不支持 AI 自动标注';

  @override
  String get hub_noProjects => '创建项目后即可在此应用 AI。';

  @override
  String get hub_statusReady => '可用';

  @override
  String get hub_statusNeedsKey => '需要密钥';

  @override
  String get hub_statusOff => '未连接';

  @override
  String get hub_statusUnsupported => '仅限电脑';

  @override
  String get local_title => '开源模型';

  @override
  String get local_intro => 'Apache、MIT 许可的模型，下载到此浏览器使用。文件不会离开本设备。';

  @override
  String get local_runsHere => '在本设备上运行，文件不会发送到任何地方。首次运行需要时间下载模型。';

  @override
  String get local_taskClassify => '分类';

  @override
  String get local_taskDetect => '边框';

  @override
  String get local_taskCoco => '边框、80 类';

  @override
  String get local_descClassify => '无需训练，仅凭类别名称分类图像。';

  @override
  String get local_descDetect => '按类别名称查找物体并画框。';

  @override
  String get local_descCoco => '查找 80 类常见物体（person, car, dog…）。类别名称请用英文。';

  @override
  String local_sizeApprox(int mb) {
    return '约 ${mb}MB';
  }

  @override
  String local_size(int mb) {
    return '${mb}MB';
  }

  @override
  String get local_download => '下载';

  @override
  String get local_remove => '删除';

  @override
  String local_downloading(int pct) {
    return '下载中 $pct%';
  }

  @override
  String get local_ready => '已下载';

  @override
  String get local_failed => '下载失败';

  @override
  String get local_webOnly => '可在网页版（Chrome、Edge）中使用。';

  @override
  String get local_desktopHint =>
      '先在那里让 AI 标注，标签会同步到此应用和手机；开启 Drive 备份后文件也会同步过来。';

  @override
  String get segmentation_toolSmart => 'AI 选择';

  @override
  String get segmentation_smartHint => '点击物体，AI 会涂出区域。添加更多点来微调。';

  @override
  String segmentation_smartModel(String model) {
    return '$model (CPU)';
  }

  @override
  String get segmentation_smartBusy => '正在查找区域…';

  @override
  String segmentation_smartFailed(String error) {
    return 'AI 选择失败：$error';
  }

  @override
  String get local_taskSegment => '区域';

  @override
  String get local_descSegment => '用于“AI 选择”工具：点击物体即可取出区域。';

  @override
  String get segmentation_smartAdd => '添加';

  @override
  String get segmentation_smartSubtract => '排除';

  @override
  String segmentation_smartPoints(int count) {
    return '$count 个点';
  }

  @override
  String get segmentation_smartDone => '完成';

  @override
  String get segmentation_smartCancel => '取消';

  @override
  String segmentation_smartModelGpu(String model) {
    return '$model (GPU)';
  }

  @override
  String get shortcut_smartSubtract => 'AI 选择：排除该部分';

  @override
  String get key_click => '点击';

  @override
  String get local_gpuTitle => 'GPU 加速 (WebGPU)';

  @override
  String get local_gpuDesc => '更快，但下载约大 4 倍。失败时改用 CPU。';

  @override
  String get local_gpuUnavailable => '此浏览器不支持，改用 CPU 运行。';

  @override
  String get local_gpuPhone => '手机上默认关闭。';

  @override
  String get local_deviceTitle => '本设备：';

  @override
  String local_deviceGpu(String name) {
    return 'GPU $name';
  }

  @override
  String local_deviceMemory(String gb) {
    return '内存 ${gb}GB';
  }

  @override
  String local_deviceFree(String size) {
    return '剩余 $size';
  }

  @override
  String get local_fitOk => '此设备应可运行';

  @override
  String get local_fitHard => '此设备可能带不动';

  @override
  String get local_whyNoSpace => '存储空间不足';

  @override
  String get local_whyLowSpace => '存储空间紧张';

  @override
  String get local_whyLowMemory => '内存可能不足';

  @override
  String get local_whyPhone => '对手机可能偏重';

  @override
  String get local_whySlowCpu => '无GPU时可能较慢';

  @override
  String get local_test => '试运行';

  @override
  String get local_testRunning => '正在试运行…';

  @override
  String local_testOk(String sec, String device) {
    return '测试通过、$sec 秒、$device';
  }

  @override
  String local_testFailed(String error) {
    return '测试失败：$error';
  }

  @override
  String get projectList_statToday => '今日标注';

  @override
  String get projectList_statAttention => '待处理';

  @override
  String todo_todayDone(int count) {
    return '今日标注 $count 个';
  }

  @override
  String todo_moreActive(int count) {
    return '另有 $count 个进行中';
  }

  @override
  String get local_groupClassify => '逐项分类';

  @override
  String get local_groupBox => '框';

  @override
  String get local_groupRegion => '涂抹区域、多边形';

  @override
  String local_groupFits(int count) {
    return '适用于你的 $count 个项目';
  }

  @override
  String get local_groupNoFit => '暂无匹配的项目';

  @override
  String get local_recommended => '推荐';

  @override
  String hub_lastUse(String project, int count, String when) {
    return '最近应用：$project、$count 条建议、$when';
  }

  @override
  String get configPage_defaultName => '新项目';

  @override
  String configPage_classExamples(String examples) {
    return '例如：$examples';
  }

  @override
  String get configPage_useExamples => '填入示例';

  @override
  String get configPage_needClass => '至少添加一个类别后即可创建。';

  @override
  String get configPage_noDataTitle => '不添加数据继续吗？';

  @override
  String get configPage_noDataBody => '还没有要标注的文件。之后可以在项目设置中添加。';

  @override
  String get configPage_addDataNow => '添加数据';

  @override
  String get configPage_skipData => '稍后添加';

  @override
  String get projectTile_addData => '添加数据';

  @override
  String get projectTile_noData => '暂无数据';

  @override
  String get projectList_trySample => '用示例试试';

  @override
  String get projectList_trySampleHint => '9 张图形图片，大约一分钟。试完可以删除。';

  @override
  String get sample_name => '示例：图形分类';

  @override
  String get sample_circle => '圆形';

  @override
  String get sample_square => '方形';

  @override
  String get sample_triangle => '三角形';

  @override
  String get review_changedSinceApproval => '确认后标注已更改，请重新确认。';

  @override
  String get review_changedShort => '确认后已更改';

  @override
  String projectTile_approved(int approved) {
    return '已确认 $approved';
  }

  @override
  String projectTile_changed(int count) {
    return '确认后更改 $count';
  }

  @override
  String projectList_statApproved(int percent) {
    return '已确认 ($percent%)';
  }

  @override
  String get submit_action => '提交';

  @override
  String get submit_title => '提交审核';

  @override
  String get submit_hint => '审核者只能看到你提交的标注。提交后再修改，需要重新提交。';

  @override
  String get submit_selectAll => '全选';

  @override
  String submit_button(int count) {
    return '提交 $count 项';
  }

  @override
  String get submit_none => '没有需要提交的新标注';

  @override
  String submit_done(int count) {
    return '已提交 $count 项';
  }

  @override
  String get submit_failed => '提交失败。请检查网络后重试。';

  @override
  String get submit_warning => '有问题';

  @override
  String get submit_resubmit => '提交后已修改';

  @override
  String get submit_submitted => '已提交';

  @override
  String get submit_withdraw => '撤回提交';

  @override
  String get submit_current => '提交此项';

  @override
  String get review_submitted => '已提交';

  @override
  String review_submittedBy(String name) {
    return '$name 已提交';
  }

  @override
  String get labeling_export => '导出';

  @override
  String get projectTile_continue => '继续';

  @override
  String get activity_trendSoon => '记录满两天后会显示趋势线。';

  @override
  String get common_undo => '撤销';

  @override
  String review_approvedOne(String name) {
    return '已确认：$name';
  }

  @override
  String review_approvedMany(int count) {
    return '已确认 $count 项';
  }

  @override
  String get review_viewList => '列表';

  @override
  String get review_viewGrid => '网格';

  @override
  String get review_viewByClass => '按类别';

  @override
  String get review_previewEmpty => '选择一个项目即可在此放大查看';

  @override
  String get review_openInLabeling => '在标注界面打开';

  @override
  String get review_noPreview => '此项目没有图片。请在标注界面查看数据。';

  @override
  String review_position(int index, int total) {
    return '第 $index / $total 项';
  }

  @override
  String get dispute_compare => '叠加对比';

  @override
  String get dispute_compareHint => '每个人用不同颜色叠加。点按名字可显示或隐藏。';

  @override
  String projectTile_submitted(int count) {
    return '已提交 $count';
  }

  @override
  String get projectTile_submittedTip => '已提交审核但尚未确认的标注';

  @override
  String get common_save => '保存';

  @override
  String get review_noteTitle => '修改备注';

  @override
  String get review_noteDelete => '删除备注';

  @override
  String get review_reasonClass => '类别错误';

  @override
  String get review_reasonBounds => '边界不准';

  @override
  String get review_reasonMissing => '有遗漏';

  @override
  String get review_reasonExtra => '多余标注';

  @override
  String get review_reasonUnclear => '难以判断';

  @override
  String get review_notePeek => '备注';

  @override
  String get local_fitNote => '根据浏览器提供的设备信息(内存、存储)估算。要确认请点“试运行”。';

  @override
  String get review_addNote => '添加备注';

  @override
  String get review_editNote => '编辑备注';

  @override
  String get firstSteps_title => '入门步骤';

  @override
  String get firstSteps_body => '把这四步各做一次，就能掌握整个流程。';

  @override
  String get firstSteps_create => '创建项目';

  @override
  String get firstSteps_label => '添加标签';

  @override
  String get firstSteps_review => '审核标签';

  @override
  String get firstSteps_export => '导出';

  @override
  String get firstSteps_go => '去试试';

  @override
  String get firstSteps_allDone => '所有步骤都试过了。现在用你自己的数据开始吧。';

  @override
  String get firstSteps_showOnList => '在项目列表中重新显示';

  @override
  String get tip_review => '在这里确认标签，或标记需要修改的标签。第一次审核？先看看使用方法。';

  @override
  String get tip_project => '添加数据，再定好要贴的名称（类别），就能开始标注。第一次创建项目？先看看使用方法。';

  @override
  String get firstSteps_createHint => '把数据和名称放在一起';

  @override
  String get firstSteps_labelHint => '为每一项选对名称';

  @override
  String get firstSteps_reviewHint => '对的点确认，错的标为需修改';

  @override
  String get firstSteps_exportHint => '下载训练用文件（COCO、YOLO 等）';

  @override
  String get projectList_orOwnData => '或用自己的数据开始';

  @override
  String get data_pickFolder => '选择文件夹';

  @override
  String get data_pickFiles => '选择文件';

  @override
  String get data_moreSources => '从其他位置';

  @override
  String get data_dropTitle => '把文件夹或文件拖到这里';

  @override
  String get data_addTitle => '添加要标注的数据';

  @override
  String get data_sourceBodyFolder => '文件夹不复制，直接读取原位置。选择的文件保存在此浏览器中。也支持 ZIP。';

  @override
  String get data_sourceBodyFiles => '选择的文件保存在此浏览器中。也支持 ZIP。';

  @override
  String get data_dropMore => '要添加更多，拖到此页面任意位置即可。';

  @override
  String data_classesFoundFolders(int count) {
    return '从文件夹名中找到 $count 个类别候选。';
  }

  @override
  String data_classesFoundFiles(int count) {
    return '从文件名中找到 $count 个类别候选。';
  }

  @override
  String data_classesAdded(int count) {
    return '已设置从名称中找到的 $count 个类别。可在下一步修改。';
  }

  @override
  String get data_useAsClasses => '设为类别';

  @override
  String quick_ready(int count, int classes) {
    return '已添加 $count 条数据和从文件夹名中找到的 $classes 个类别。确认后点“创建”。名称和标注类型可在第 1 步修改。';
  }

  @override
  String quick_readyNoClass(int count) {
    return '已添加 $count 条数据。设置要贴的类别（标签名）后点“创建”。';
  }

  @override
  String get projectList_quickFolder => '从文件夹直接开始';

  @override
  String get projectList_quickFiles => '从文件直接开始';

  @override
  String get projectList_quickHint => '文件夹名会成为项目名，子文件夹名会成为类别。也可以把文件夹拖到此页面。';

  @override
  String get projectList_dropToStart => '松开即可新建项目';

  @override
  String get class_rename => '重命名类别';

  @override
  String class_renamedLabels(int count) {
    return '已同时修改 $count 个标注中的名称。';
  }

  @override
  String class_deleteTitle(String name) {
    return '删除类别“$name”?';
  }

  @override
  String class_deleteInUse(int count) {
    return '有 $count 个标注使用了此类别。删除后标注仍会保留,但名称将不在类别列表中。如只想改名,请使用重命名。';
  }

  @override
  String data_showFiles(int count) {
    return '显示文件列表 ($count)';
  }

  @override
  String get ai_examplesTitle => '参考人工标注';

  @override
  String ai_examplesOn(int count) {
    return '将人工标注的 $count 条标签作为示例一起发送，让 AI 遵循本项目的标准。请求会变大，但从第二项开始示例部分会被缓存，费用随之降低。';
  }

  @override
  String ai_examplesLocal(int count) {
    return '用人工标注的 $count 条标签，为本项目中每个类别建立外观基准。';
  }

  @override
  String get ai_examplesNone => '还没有人工标注或已确认的标签。标注几项之后，AI 就能把它们当作示例参考。';

  @override
  String get ai_examplesNeedAll => '要让此模型使用示例，每个类别至少需要一条人工标签。';

  @override
  String ai_checkButton(int count) {
    return '先用 $count 条人工标签试一试';
  }

  @override
  String get ai_checkHint => '在未用作示例的人工标签上运行 AI 并进行比较，结果不会保存。';

  @override
  String get ai_checkRunning => '正在与人工标签比较';

  @override
  String ai_checkResult(int agreed, int total) {
    return '$total 条人工标签中有 $agreed 条一致。';
  }

  @override
  String ai_checkFailed(int count) {
    return '有 $count 条无法检查。';
  }

  @override
  String ai_examplesThreshold(int count) {
    return '先在人工标注的 $count 项上运行模型，为每个类别调整保留框所需的分数阈值。';
  }

  @override
  String ai_scopeAiDrafts(int count) {
    return '重做未确认的 AI 初稿 ($count 项)';
  }

  @override
  String get ai_scopeAllHint => '人工标注或修改过的标签也会被 AI 的答案替换。';

  @override
  String get ai_overwriteTitle => '要替换人工标签吗？';

  @override
  String ai_overwriteBody(int count) {
    return '人工标注或修改过的 $count 条标签将被 AI 的答案替换。完成后可以撤销。';
  }

  @override
  String get ai_overwriteConfirm => '替换';

  @override
  String get ai_undo => '撤销本次 AI 初稿';

  @override
  String ai_undone(int count) {
    return '已将 $count 项恢复到 AI 初稿之前。';
  }

  @override
  String ai_undoKept(int count) {
    return '有 $count 项之后被人修改或确认过，因此保持不变。';
  }

  @override
  String get labeling_aiDraftBodyWorker => '正确就保留，不对就修改。提交后由审核者确认。';

  @override
  String get labeling_aiNext => '下一个';

  @override
  String get ai_reviewNow => '现在确认';

  @override
  String get review_discardDrafts => '丢弃显示的 AI 初稿';

  @override
  String review_discardDraftsConfirm(int count) {
    return '要清除 $count 个无人修改过的 AI 初稿的标签吗？人工修改过的初稿会保留。';
  }

  @override
  String get review_discard => '丢弃';

  @override
  String review_discarded(int count) {
    return '已丢弃 $count 个 AI 初稿。';
  }

  @override
  String get submit_aiDraft => '仍是 AI 初稿（尚未查看）';

  @override
  String get stage_empty => '空白';

  @override
  String get stage_aiDraft => 'AI 初稿';

  @override
  String get stage_labeled => '已标注';

  @override
  String get stage_submitted => '已提交';

  @override
  String get stage_needsFix => '需修改';

  @override
  String get stage_approved => '已通过';

  @override
  String get stage_changed => '通过后有改动';

  @override
  String get labeling_changedTitle => '这个标注在通过后被改动了';

  @override
  String get labeling_changedBody => '保持现状的话，审核者会再次检查。';

  @override
  String get review_sortLowConfidence => '置信度从低到高';

  @override
  String review_confidence(int percent) {
    return '置信度 $percent%';
  }

  @override
  String get review_noScore => '无分数';

  @override
  String get labeling_needsFixTitle => '审核者要求修改';

  @override
  String get labeling_needsFixBody => '改好标注后，审核者会再次检查。';

  @override
  String get labeling_needsFixSubmit => '改好标注后，请重新提交审核。';

  @override
  String get labeling_fixedTitle => '已修改，等待审核';

  @override
  String get labeling_fixedBody => '审核者通过后即完成。';

  @override
  String get labeling_fixedSubmit => '重新提交后，审核者就可以通过。';

  @override
  String get review_fixedSinceFlag => '要求后已修改';

  @override
  String export_unreviewedWarn(int ai, int fix) {
    return '未确认的 AI 初稿 $ai 个和需修改的 $fix 个也会一并导出。';
  }

  @override
  String get cycle_review => '审核';

  @override
  String get cycle_byHand => '手动标注';

  @override
  String get cycle_fixAgain => '改好再审';

  @override
  String get cycle_changed => '通过后改动需重新审核';

  @override
  String get guide_cycle_t => '从标注到通过';

  @override
  String get guide_cycle_b => '被退回需修改时，改好后再审核。通过后再修改，需要重新审核。';

  @override
  String get firstSteps_cycle => '查看流程';

  @override
  String get flow_kind => '名称和类型';

  @override
  String get flow_data => '数据';

  @override
  String get flow_classes => '类别';

  @override
  String get flow_labeling => '标注';

  @override
  String get flow_suggest => '从名称推荐';

  @override
  String get flow_invite => '邀请链接';

  @override
  String get flow_submit => '提交';

  @override
  String get flow_readOnly => '只读';

  @override
  String get flow_agent => 'PC 代理';

  @override
  String get flow_import => '导入预测';

  @override
  String get flow_examples => '人工标注示例';

  @override
  String get flow_checkFix => '确认或修改';

  @override
  String get guide_pc0_t => '项目一览';

  @override
  String get guide_pc0_b => '创建、标注、审核，然后导出。先添加数据，会从文件名中找出类别候选。';

  @override
  String get guide_cb0_t => '协作一览';

  @override
  String get guide_cb0_b => '所有者用邀请链接邀请成员。编辑成员提交的标注由审核成员通过或退回。';

  @override
  String get guide_ai0_t => 'AI 初稿一览';

  @override
  String get guide_ai0_b =>
      '无论用哪种方式运行，结果都会作为 AI 初稿进入。经人确认或修改后成为标注；给几个人工标注作示例，结果会更准。';

  @override
  String get guide_title_ai => 'AI 初稿使用方法';
}
