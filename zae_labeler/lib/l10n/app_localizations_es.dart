// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get app_title => 'Zae-Labeler: app de etiquetado de datos';

  @override
  String get common_ok => 'Aceptar';

  @override
  String get common_cancel => 'Cancelar';

  @override
  String get common_error => 'Error';

  @override
  String get common_warning => 'Advertencia';

  @override
  String get common_loading => 'Cargando';

  @override
  String get common_success => 'Listo';

  @override
  String get splashPage_start => 'Haz clic para empezar';

  @override
  String get splashPage_error =>
      'Este correo ya está registrado. Prueba otro método de acceso.';

  @override
  String get splashPage_google => 'Iniciar sesión con Google';

  @override
  String get splashPage_github => 'Iniciar sesión con GitHub';

  @override
  String get splashPage_guest => 'Entrar como invitado';

  @override
  String get splashPage_guest_guide => 'Modo invitado';

  @override
  String get splashPage_guest_message =>
      'El modo invitado abre un enlace externo (versión nightly).\nEn modo invitado tu trabajo se guarda en el navegador y podría borrarse.\n¿Quieres continuar?';

  @override
  String get splashPage_guest_cancel => 'No';

  @override
  String get splashPage_guest_confirm => 'Sí';

  @override
  String get projectList_title => 'Proyectos';

  @override
  String get projectList_empty => 'No hay proyectos. Crea uno.';

  @override
  String get appbar_refresh => 'Actualizar';

  @override
  String get appbar_language => 'Elegir idioma';

  @override
  String get appbar_project_create => 'Crear proyecto';

  @override
  String get appbar_project_import => 'Importar proyecto';

  @override
  String get projectTile_mode => 'MODO';

  @override
  String get projectTile_label => 'Etiquetar';

  @override
  String get projectTile_edit => 'Editar';

  @override
  String get projectTile_download => 'Descargar archivo del proyecto';

  @override
  String get projectTile_delete => 'Eliminar';

  @override
  String get projectTile_deleteEnsure =>
      '¿Seguro que quieres eliminar el proyecto?';

  @override
  String get projectTile_deleteMessage => 'Proyecto eliminado';

  @override
  String get configPage_title_create => 'Nuevo proyecto';

  @override
  String get configPage_title_edit => 'Editar proyecto';

  @override
  String get configPage_project_name => 'Nombre del proyecto';

  @override
  String get configPage_labeling_mode => 'Tipo de etiquetado';

  @override
  String get configPage_classes => 'Clases';

  @override
  String get configPage_dataList => 'Lista de datos';

  @override
  String get configPage_confirm => 'Confirmar';

  @override
  String get progressBar_complete => 'etiquetado';

  @override
  String get progressBar_incomplete => 'sin etiqueta';

  @override
  String get progressBar_warning => 'advertencia';

  @override
  String labeling_status_summary(
    Object complete,
    Object warning,
    Object incomplete,
  ) {
    return 'Etiquetados: $complete  |  Advertencias: $warning  |  Sin etiqueta: $incomplete';
  }

  @override
  String get navigation_prev => 'Anterior';

  @override
  String get navigation_next => 'Siguiente';

  @override
  String get project_name => 'Nombre del proyecto';

  @override
  String get labeling_mode => 'Tipo de etiquetado';

  @override
  String get add_class => 'Añadir clase';

  @override
  String get class_list => 'Lista de clases';

  @override
  String get save_project => 'Guardar proyecto';

  @override
  String get select_directory => 'Elegir carpeta';

  @override
  String get upload_file => 'Subir archivo';

  @override
  String get message_import_project_failed =>
      'No se pudo importar el proyecto.';

  @override
  String get message_import_project_success => 'Proyecto importado.';

  @override
  String get common_retry => 'Reintentar';

  @override
  String get common_add => 'Añadir';

  @override
  String get app_startFailed => 'La app no pudo iniciarse.';

  @override
  String get appbar_theme => 'Tema';

  @override
  String get appbar_refreshProgress => 'Actualizar progreso';

  @override
  String get theme_system => 'Sistema';

  @override
  String get theme_light => 'Claro';

  @override
  String get theme_dark => 'Oscuro';

  @override
  String get mode_singleClassification =>
      'Clasificar cada elemento (una opción)';

  @override
  String get mode_multiClassification => 'Clasificar cada elemento (varias)';

  @override
  String get mode_crossClassification => 'Comparar pares';

  @override
  String get mode_singleClassSegmentation => 'Pintar zonas (sí/no)';

  @override
  String get mode_multiClassSegmentation => 'Pintar zonas (varias clases)';

  @override
  String projectList_loadFailed(String error) {
    return 'No se pudieron cargar los proyectos: $error';
  }

  @override
  String projectTile_downloadFailed(String error) {
    return 'Error al descargar: $error';
  }

  @override
  String get configPage_className => 'Nombre de la clase';

  @override
  String get configPage_selectFiles => 'Elegir archivos';

  @override
  String get configPage_selectDirectory => 'Elegir carpeta de datos';

  @override
  String get configPage_saving => 'Guardando…';

  @override
  String get configPage_saveFailed => 'No se pudo guardar el proyecto.';

  @override
  String configPage_created(String name) {
    return 'Proyecto «$name» creado.';
  }

  @override
  String configPage_updated(String name) {
    return 'Proyecto «$name» actualizado.';
  }

  @override
  String get configPage_nameRequired => 'Escribe un nombre para el proyecto.';

  @override
  String get labeling_initFailed =>
      'No se pudo abrir la pantalla de etiquetado.';

  @override
  String get labeling_noData => 'No hay datos para etiquetar.';

  @override
  String get labeling_crossNeedsTwo =>
      'La clasificación cruzada necesita al menos dos datos.';

  @override
  String get labeling_exportZip => 'Descargar etiquetas (ZIP)';

  @override
  String get labeling_exportDone => 'Etiquetas exportadas.';

  @override
  String labeling_exportFailed(String error) {
    return 'Error al exportar: $error';
  }

  @override
  String labeling_position(String position, String name) {
    return 'Elemento $position, $name';
  }

  @override
  String get segmentation_eraser => 'Borrador';

  @override
  String get segmentation_clear => 'Borrar etiquetas';

  @override
  String get viewer_noImage => 'No hay imagen para mostrar.';

  @override
  String get viewer_noJson => 'No se ha cargado ningún JSON.';

  @override
  String get viewer_emptyJson => 'Este JSON está vacío.';

  @override
  String get viewer_unsupported => 'Este tipo de archivo no es compatible.';

  @override
  String get notFound_title => 'Página no encontrada';

  @override
  String get notFound_message =>
      'Esta página no existe.\nVolviendo al inicio en 5 segundos.';

  @override
  String get notFound_goHome => 'Ir al inicio ahora';

  @override
  String get common_close => 'Cerrar';

  @override
  String get labeling_classes => 'Clases';

  @override
  String get labeling_autoAdvance => 'Pasar al siguiente tras etiquetar';

  @override
  String get labeling_nextIncomplete => 'Siguiente sin etiqueta';

  @override
  String get labeling_allComplete => 'Todos los elementos están etiquetados.';

  @override
  String get labeling_saving => 'Guardando…';

  @override
  String get labeling_saved => 'Guardado';

  @override
  String get labeling_saveFailed => 'Error al guardar';

  @override
  String get labeling_shortcuts => 'Atajos de teclado';

  @override
  String get labeling_source => 'Referencia';

  @override
  String get labeling_target => 'Comparado';

  @override
  String get shortcut_prevNext => 'Elemento anterior / siguiente';

  @override
  String get shortcut_firstLast => 'Primer / último elemento';

  @override
  String get shortcut_nextIncomplete => 'Siguiente elemento sin etiqueta';

  @override
  String get shortcut_selectClass => 'Elegir clase 1–9';

  @override
  String get shortcut_help => 'Ver atajos';

  @override
  String get shortcut_zoom =>
      'Acercar / alejar (arrastra con la rueda para mover)';

  @override
  String get shortcut_eraser => 'Activar / desactivar borrador';

  @override
  String get shortcut_segTools => 'Pincel / relleno / trazado de borde';

  @override
  String get shortcut_edgeClose => 'Trazado de borde: rellenar / cancelar';

  @override
  String get shortcut_brush => 'Pincel más pequeño / más grande';

  @override
  String get shortcut_undoRedo => 'Deshacer / rehacer';

  @override
  String get segmentation_brushSize => 'Tamaño del pincel';

  @override
  String get segmentation_resolution =>
      'Detalle de la máscara (celdas por lado)';

  @override
  String get segmentation_toolBrush => 'Pincel';

  @override
  String get segmentation_toolFill => 'Relleno';

  @override
  String get segmentation_toolEdge => 'Trazado de borde';

  @override
  String get segmentation_fillHint =>
      'Haz clic en un punto: el relleno se extiende a las celdas similares conectadas.';

  @override
  String get segmentation_fillByColor => 'Color de la imagen';

  @override
  String get segmentation_fillByMask => 'Zona pintada';

  @override
  String get segmentation_tolerance => 'Tolerancia de color';

  @override
  String get segmentation_edgeHint =>
      'Haz clic a lo largo del borde de un objeto; la línea se ajusta al borde. Haz clic en el primer punto o pulsa Enter para rellenar el interior. Retroceso quita el último punto, Esc cancela.';

  @override
  String get segmentation_edgeClose => 'Rellenar contorno';

  @override
  String get segmentation_opacity => 'Opacidad de la máscara';

  @override
  String get segmentation_undo => 'Deshacer';

  @override
  String get segmentation_redo => 'Rehacer';

  @override
  String get segmentation_clearConfirm =>
      '¿Borrar todas las etiquetas de este elemento?';

  @override
  String get projectList_new => 'Nuevo proyecto';

  @override
  String get projectList_search => 'Buscar proyectos';

  @override
  String get projectList_sort => 'Ordenar';

  @override
  String get sort_default => 'Orden predeterminado';

  @override
  String get sort_name => 'Nombre';

  @override
  String projectList_noMatch(String query) {
    return 'Ningún proyecto coincide con «$query».';
  }

  @override
  String get projectList_emptyTitle => 'Aún no hay proyectos';

  @override
  String get projectList_emptyBody =>
      'Un proyecto reúne las imágenes o textos que quieres etiquetar y los nombres que les pondrás. ¿Eres nuevo? Prueba primero el ejemplo.';

  @override
  String projectTile_dataCount(int count) {
    return '$count elementos';
  }

  @override
  String projectTile_classCount(int count) {
    return '$count clases';
  }

  @override
  String get projectTile_more => 'Más acciones';

  @override
  String get projectTile_files => 'Exportar y copia de seguridad';

  @override
  String get projectTile_exportHint =>
      'COCO, YOLO y otros formatos de entrenamiento';

  @override
  String get projectTile_downloadHint =>
      'Ajustes y etiquetas en un archivo, para importar en otro dispositivo';

  @override
  String projectTile_progress(int complete, int total) {
    return 'Etiquetados $complete / $total';
  }

  @override
  String get account_signedOut => 'Sin iniciar sesión';

  @override
  String get account_localOnly =>
      'Los proyectos se guardan solo en este dispositivo.';

  @override
  String get account_syncInfo =>
      'Inicia sesión para seguir con tus proyectos y etiquetas en cualquier dispositivo.\nLos archivos de datos se quedan en cada dispositivo.';

  @override
  String get account_signIn => 'Iniciar sesión';

  @override
  String get account_signOut => 'Cerrar sesión';

  @override
  String get account_signOutConfirm =>
      '¿Cerrar sesión? Los proyectos guardados en tu cuenta se conservan.';

  @override
  String get account_google => 'Continuar con Google';

  @override
  String get account_github => 'Continuar con GitHub';

  @override
  String get account_menu => 'Cuenta';

  @override
  String get settings_title => 'Ajustes';

  @override
  String get settings_appearance => 'Apariencia';

  @override
  String get settings_language => 'Idioma';

  @override
  String get settings_labeling => 'Etiquetado';

  @override
  String get settings_about => 'Acerca de';

  @override
  String get settings_build => 'Compilación';

  @override
  String get settings_help => 'Ver de nuevo la guía de bienvenida';

  @override
  String get common_back => 'Atrás';

  @override
  String get configPage_stepBasics => 'Nombre y tipo';

  @override
  String get configPage_stepData => 'Datos';

  @override
  String get configPage_create => 'Crear proyecto';

  @override
  String get configPage_classHint =>
      'Las clases son los nombres que pondrás a cada elemento (p. ej., gato, perro). Escribe una y pulsa Enter, o pega una lista separada por comas.';

  @override
  String get configPage_classOrderHint =>
      'Toca un nombre para cambiarlo y arrastra para reordenar. Las nueve primeras tienen los atajos 1–9.';

  @override
  String get configPage_noClasses => 'Aún no hay clases.';

  @override
  String get configPage_noData =>
      'Aún no hay datos. Añade los archivos que quieras etiquetar.';

  @override
  String get configPage_clearData => 'Quitar todo';

  @override
  String configPage_clearDataConfirm(int count) {
    return '¿Quitar los $count elementos de este proyecto?';
  }

  @override
  String get configPage_modeChangeTitle => '¿Cambiar el tipo de etiquetado?';

  @override
  String configPage_modeChangeBody(int count) {
    return 'Se eliminarán $count etiquetas guardadas. No se puede deshacer.';
  }

  @override
  String get configPage_modeChange => 'Cambiar tipo';

  @override
  String get mode_desc_singleClassification =>
      'Elige exactamente una clase para cada elemento.';

  @override
  String get mode_desc_multiClassification =>
      'Elige cualquier número de clases para cada elemento.';

  @override
  String get mode_desc_crossClassification =>
      'Compara dos elementos a la vez y etiqueta su relación.';

  @override
  String get mode_desc_singleClassSegmentation =>
      'Pinta dónde aparece una clase (máscara binaria).';

  @override
  String get mode_desc_multiClassSegmentation =>
      'Pinta zonas; cada píxel recibe una de varias clases.';

  @override
  String get fileType_image => 'Imágenes';

  @override
  String get fileType_series => 'Series temporales';

  @override
  String get fileType_object => 'JSON';

  @override
  String get fileType_other => 'Otros';

  @override
  String get splash_tagline =>
      'Etiquetado de datos, directamente en tu navegador';

  @override
  String get splash_continueGuest => 'Continuar sin iniciar sesión';

  @override
  String get splash_guestInfo =>
      'Sin iniciar sesión, los proyectos y etiquetas se guardan solo en este navegador.';

  @override
  String splash_conflict(String email) {
    return '$email ya está registrado con otro método de acceso. Inicia sesión primero con ese método.';
  }

  @override
  String get common_gotIt => 'Entendido';

  @override
  String get export_title => 'Exportar etiquetas';

  @override
  String get export_formats => 'Formatos';

  @override
  String get export_formatsHint =>
      'Elige uno o varios. Varios formatos se agrupan en un ZIP.';

  @override
  String get export_options => 'Opciones';

  @override
  String get export_includeData => 'Incluir archivos de datos originales';

  @override
  String get export_includeDataHint =>
      'Se añaden a una carpeta data/ dentro del ZIP.';

  @override
  String get export_labeledOnly => 'Solo elementos etiquetados';

  @override
  String get export_resultZip => 'Recibirás un archivo ZIP.';

  @override
  String get export_resultSingle => 'Recibirás un único archivo.';

  @override
  String get export_browserNote =>
      'Los archivos se crean en tu navegador y no se suben a ningún sitio.';

  @override
  String get export_run => 'Exportar';

  @override
  String get export_running => 'Preparando…';

  @override
  String export_done(String name) {
    return '$name exportado.';
  }

  @override
  String get export_noFormat => 'Elige al menos un formato.';

  @override
  String get fmt_appJson => 'ZAE Labeler JSON';

  @override
  String get fmt_appJson_desc =>
      'Formato de la app con todo; se puede volver a importar.';

  @override
  String get fmt_csv => 'CSV';

  @override
  String get fmt_csv_desc =>
      'Una fila por elemento (por caja, polígono u objeto en los modos de formas). Se abre en Excel.';

  @override
  String get fmt_jsonl => 'JSON Lines';

  @override
  String get fmt_jsonl_desc => 'Un elemento por línea, práctico para scripts.';

  @override
  String get fmt_oneHotCsv => 'CSV one-hot';

  @override
  String get fmt_oneHotCsv_desc =>
      'Una columna 0/1 por clase, lista para entrenar.';

  @override
  String get fmt_classFolders => 'Carpeta por clase';

  @override
  String get fmt_classFolders_desc =>
      'Archivos originales ordenados en carpetas por clase, para entrenar clasificación de imágenes.';

  @override
  String get fmt_pairCsv => 'CSV de pares';

  @override
  String get fmt_pairCsv_desc =>
      'Referencia, archivo comparado y relación por fila.';

  @override
  String get fmt_maskPng => 'Máscara PNG';

  @override
  String get fmt_maskPng_desc =>
      'Máscaras al tamaño original; valor del píxel = número de clase (ver classes.csv).';

  @override
  String get fmt_coco => 'COCO JSON';

  @override
  String get fmt_coco_desc =>
      'Anotaciones COCO: máscaras RLE para segmentación, cajas, polígonos o puntos clave.';

  @override
  String get sync_title => 'Sincronización en la nube';

  @override
  String get sync_desc =>
      'Tu trabajo siempre se guarda primero en este navegador. Con la sincronización activada, los cambios se suben al pulsar Sincronizar ahora, salir de la pantalla de etiquetado o cambiar de pestaña.';

  @override
  String get sync_needSignIn => 'Inicia sesión para usar la sincronización.';

  @override
  String get sync_now => 'Sincronizar ahora';

  @override
  String get sync_syncing => 'Sincronizando…';

  @override
  String sync_lastSynced(String time) {
    return 'Última sincronización $time';
  }

  @override
  String get sync_never => 'Aún no sincronizado';

  @override
  String sync_pending(int count) {
    return '$count proyectos tienen cambios por subir';
  }

  @override
  String get sync_upToDate => 'Al día';

  @override
  String sync_failed(String error) {
    return 'Error de sincronización: $error';
  }

  @override
  String get sync_done => 'Sincronizado';

  @override
  String get sync_off => 'La sincronización está desactivada';

  @override
  String get session_title => 'Mantener la sesión';

  @override
  String get session_hint =>
      'Cierra tu sesión tras este tiempo sin usar la app.';

  @override
  String get session_browser => 'Hasta cerrar el navegador';

  @override
  String get session_days1 => '1 día';

  @override
  String get session_days7 => '7 días';

  @override
  String get session_days30 => '30 días';

  @override
  String get session_forever => 'Hasta que cierre sesión';

  @override
  String get session_clearOnSignOut =>
      'Borrar los proyectos de este dispositivo al cerrar sesión';

  @override
  String get session_clearHint =>
      'Primero se suben los cambios. Los archivos de datos (imágenes, etc.) no están en la nube y habrá que elegirlos de nuevo.';

  @override
  String get session_clearNeedsSync =>
      'Activa la sincronización para usar esto y no perder nada.';

  @override
  String get session_signOutSyncFailed =>
      'No se pudieron subir los cambios, así que sigues con la sesión iniciada y no se borró nada.';

  @override
  String get session_cleared =>
      'Sesión cerrada y proyectos de este dispositivo borrados.';

  @override
  String get data_linkFolder => 'Vincular carpeta';

  @override
  String get data_linkFolderHint =>
      'Lee los archivos directamente de una carpeta sin copiarlos (Chrome, Edge).';

  @override
  String get data_filesHint => 'Copia los archivos en este navegador.';

  @override
  String get data_addUrls => 'Añadir URL';

  @override
  String get data_urlsTitle => 'Añadir datos por URL';

  @override
  String get data_urlsHint =>
      'Una dirección http(s) por línea. El servidor debe permitir el acceso desde este sitio (CORS).';

  @override
  String data_added(int count) {
    return 'Se añadieron $count elementos.';
  }

  @override
  String get folder_gateTitle => 'Permitir acceso a la carpeta vinculada';

  @override
  String get folder_gateBody =>
      'Este proyecto lee archivos directamente de una carpeta de tu ordenador. Tras reiniciar el navegador, vuelve a pedir permiso.';

  @override
  String get folder_allow => 'Permitir acceso';

  @override
  String get folder_relink => 'Vincular la carpeta de nuevo';

  @override
  String get folder_missing =>
      'Este navegador no tiene vínculo con esta carpeta (por ejemplo, el proyecto se creó en otro dispositivo). Elige de nuevo la misma carpeta.';

  @override
  String get folder_unsupported =>
      'Este navegador no puede abrir carpetas vinculadas. Usa Chrome o Edge en un ordenador.';

  @override
  String get folder_continue => 'Continuar sin ellos';

  @override
  String get folder_ready => 'Listo';

  @override
  String get folder_unknown => 'Carpeta vinculada';

  @override
  String get mode_boundingBox => 'Cajas';

  @override
  String get mode_desc_boundingBox =>
      'Dibuja cajas alrededor de los objetos y asigna una clase a cada una.';

  @override
  String get fmt_yolo => 'YOLO';

  @override
  String get fmt_yolo_desc =>
      'Un .txt por imagen (cajas; polígonos como YOLO-seg; puntos clave como YOLO-pose), más classes.txt.';

  @override
  String get bbox_boxes => 'Cajas';

  @override
  String get bbox_hint =>
      'Arrastra para dibujar, Toca para seleccionar (toca otra vez si se solapan), Arrastra asas o bordes para cambiar el tamaño, el interior para mover';

  @override
  String get bbox_noBoxes =>
      'Aún no hay cajas. Arrastra sobre la imagen para dibujar una.';

  @override
  String get bbox_clear => 'Borrar cajas';

  @override
  String get bbox_clearConfirm => '¿Quitar todas las cajas de este elemento?';

  @override
  String get shortcut_deleteBox => 'Eliminar la caja seleccionada';

  @override
  String get shortcut_deselect => 'Quitar selección';

  @override
  String get shortcut_boxClass =>
      'Elegir la clase (también cambia la caja seleccionada)';

  @override
  String get review_title => 'Revisión y estadísticas';

  @override
  String get review_needsFix => 'Por corregir';

  @override
  String get review_note => 'Nota';

  @override
  String get review_noteHint => '¿Qué hay que corregir? (opcional)';

  @override
  String get review_approved => 'Aprobado';

  @override
  String get review_approve => 'Aprobar';

  @override
  String get review_markNeedsFix => 'Por corregir';

  @override
  String get review_clear => 'Quitar marca';

  @override
  String get review_markTooltip => 'Marca de revisión';

  @override
  String get review_unreviewed => 'Sin revisar';

  @override
  String get review_all => 'Todos';

  @override
  String get review_overview => 'Resumen';

  @override
  String get review_classes => 'Distribución de clases';

  @override
  String get review_items => 'Elementos';

  @override
  String review_itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String review_boxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cajas',
      one: '1 caja',
    );
    return '$_temp0';
  }

  @override
  String review_cellsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count celdas',
      one: '1 celda',
    );
    return '$_temp0';
  }

  @override
  String get review_unknownClass => 'No está en las clases del proyecto';

  @override
  String get review_allClasses => 'Todas las clases';

  @override
  String get review_search => 'Buscar por nombre';

  @override
  String get review_noMatch => 'Ningún elemento coincide con los filtros.';

  @override
  String get review_approveShown => 'Aprobar los mostrados';

  @override
  String review_approveShownConfirm(Object count) {
    return '¿Marcar como aprobados los $count elementos etiquetados de esta lista?';
  }

  @override
  String get review_nothingToApprove =>
      'No hay elementos etiquetados sin revisar en esta lista.';

  @override
  String get review_noLabel => 'Sin etiqueta';

  @override
  String review_reviewedOf(Object done, Object total) {
    return '$done / $total revisados';
  }

  @override
  String get review_status => 'Estado';

  @override
  String get review_reviewFilter => 'Revisión';

  @override
  String get review_clearFilters => 'Quitar filtros';

  @override
  String get status_complete => 'Etiquetado';

  @override
  String get status_warning => 'Advertencia';

  @override
  String get status_incomplete => 'Sin etiqueta';

  @override
  String get shortcut_reviewApprove =>
      'Marcar como aprobado (pulsa otra vez para quitar)';

  @override
  String get shortcut_reviewNeedsFix =>
      'Marcar por corregir (pulsa otra vez para quitar)';

  @override
  String get review_class => 'Clase';

  @override
  String get export_approvedOnly => 'Solo elementos aprobados';

  @override
  String export_approvedOnlyHint(int count) {
    return '$count elementos aprobados en la revisión';
  }

  @override
  String get review_aiSuggested => 'Sugerencia de IA';

  @override
  String get agent_title => 'Conectar un agente de IA';

  @override
  String get agent_intro =>
      'Deja que un agente de IA que ya usas (Claude, Cursor, VS Code y otros) vea tus datos y sugiera etiquetas. El agente se conecta a esta pestaña mediante un pequeño ayudante en este ordenador, sin servidores de por medio. Las imágenes que mira el agente se envían a su servicio de IA.';

  @override
  String get agent_toggle => 'Conectar esta pestaña';

  @override
  String get agent_statusOff => 'Desactivado';

  @override
  String get agent_statusSearching =>
      'Esperando una app de agente. Añade zae-labeler a tu agente abajo y deja la app abierta.';

  @override
  String agent_statusConnected(String client) {
    return 'Conectado a $client';
  }

  @override
  String get agent_statusConnectedUnknown => 'Conectado';

  @override
  String get agent_statusReplaced =>
      'Otra pestaña de zae-labeler tomó la conexión.';

  @override
  String get agent_statusUnsupported =>
      'Úsalo en un ordenador: un navegador de escritorio (Chrome, Edge) o la app de escritorio.';

  @override
  String get agent_takeBack => 'Usar esta pestaña';

  @override
  String get agent_permissionHint =>
      'La primera vez, el navegador puede pedir permiso para acceder a dispositivos de tu red local. Elige Permitir: solo habla con el ayudante del agente en este ordenador.';

  @override
  String get agent_installTitle => '1. Añade zae-labeler a tu agente';

  @override
  String get agent_installOnce => 'Una vez por app. Elige la que uses.';

  @override
  String get agent_claudeDesktopDesc =>
      'Descarga la extensión y abre el archivo: Claude Desktop la instala.';

  @override
  String get agent_download => 'Descargar extensión';

  @override
  String get agent_deepLinkDesc =>
      'Abre la app y pide añadir zae-labeler. Si no pasa nada, instala primero la app.';

  @override
  String agent_addTo(String app) {
    return 'Añadir a $app';
  }

  @override
  String get agent_getApp => 'Obtener la app';

  @override
  String get agent_runInTerminal => 'Ejecuta en una terminal:';

  @override
  String get agent_otherApps => 'Otras apps';

  @override
  String get agent_otherAppsDesc =>
      'Añade esto a los ajustes de servidores MCP de la app:';

  @override
  String get agent_nodeHint =>
      'Cursor, VS Code y la terminal necesitan Node.js 18 o posterior (Claude no).';

  @override
  String get agent_useTitle => '2. Pídeselo a tu agente';

  @override
  String get agent_reviewHint =>
      'Las etiquetas que guarda el agente aparecen como «Sugerencia de IA» en la pantalla de revisión para que las compruebes.';

  @override
  String agent_examplePrompt(String project) {
    return 'Usa zae-labeler para etiquetar los elementos sin etiqueta de mi proyecto «$project».';
  }

  @override
  String get agent_examplePromptAny =>
      'Usa zae-labeler para etiquetar los elementos sin etiqueta de mi proyecto.';

  @override
  String get agent_askHint => 'También puedes preguntar por un proyecto:';

  @override
  String agent_exampleQuestion(String project) {
    return 'Pregunta a zae-labeler cómo va mi proyecto «$project» y qué debería hacer después.';
  }

  @override
  String get agent_exampleQuestionAny =>
      'Pregunta a zae-labeler cómo va mi proyecto y qué debería hacer después.';

  @override
  String get agent_copy => 'Copiar';

  @override
  String get agent_copied => 'Copiado';

  @override
  String get agent_activity => 'Actividad';

  @override
  String get agent_activityEmpty => 'Nada todavía.';

  @override
  String get agent_clear => 'Borrar';

  @override
  String get data_dropHere => 'Suelta para añadir datos';

  @override
  String get data_dropHint =>
      'También puedes arrastrar aquí archivos, una carpeta o un ZIP.';

  @override
  String get predict_import => 'Importar etiquetas';

  @override
  String get predict_formats =>
      'JSON, JSONL, CSV, COCO, YOLO, Pascal VOC, Label Studio o un ZIP con ellos';

  @override
  String predict_found(int count) {
    return 'Etiquetas que coinciden con tus datos: $count';
  }

  @override
  String predict_existing(int count) {
    return 'Elementos que ya tienen etiqueta: $count';
  }

  @override
  String get predict_overwrite => 'Reemplazar etiquetas existentes';

  @override
  String get predict_approvedKept =>
      'Las etiquetas importadas se marcan como «Sugerencia de IA» para revisar. Las etiquetas aprobadas nunca se reemplazan.';

  @override
  String predict_unmatched(int count) {
    return 'Nombres que no están en este proyecto: $count';
  }

  @override
  String predict_invalid(int count) {
    return 'Predicciones que no se pudieron leer: $count';
  }

  @override
  String get predict_notFound => 'no encontrado';

  @override
  String get predict_nothing =>
      'Ninguna predicción coincide con los datos de este proyecto.';

  @override
  String predict_importCount(int count) {
    return 'Importar $count';
  }

  @override
  String predict_done(int count) {
    return 'Se importaron $count etiquetas como sugerencias de IA';
  }

  @override
  String predict_failed(String error) {
    return 'No se pudo leer el archivo: $error';
  }

  @override
  String get ai_autoLabel => 'Etiquetado automático con IA';

  @override
  String get ai_keyLabel => 'Clave de API de Anthropic';

  @override
  String get ai_keyHelp =>
      'Crea una clave en platform.claude.com. Solo se guarda en este navegador y se borra al cerrar sesión. El uso se factura a la cuenta de la clave.';

  @override
  String get ai_privacy =>
      'Los archivos se envían desde este dispositivo directamente a Anthropic, sin pasar por nuestros servidores.';

  @override
  String get ai_model => 'Modelo';

  @override
  String get ai_modelHint => 'Opus es el más preciso; Haiku, el más barato.';

  @override
  String get ai_forgetKey => 'Olvidar clave';

  @override
  String ai_scopeUnlabeled(int count) {
    return 'Elementos sin etiqueta ($count)';
  }

  @override
  String ai_scopeAll(int count) {
    return 'Todo lo no aprobado, incluidas las etiquetas humanas ($count)';
  }

  @override
  String get ai_limit => 'Cuántos';

  @override
  String get ai_limitAll => 'Todos';

  @override
  String get ai_start => 'Empezar';

  @override
  String get ai_stop => 'Detener';

  @override
  String ai_progress(int done, int total, int saved) {
    return '$done de $total, $saved guardados';
  }

  @override
  String ai_failedCount(int count) {
    return '$count fallidos';
  }

  @override
  String ai_stopped(String error) {
    return 'Detenido: $error';
  }

  @override
  String ai_finished(int count) {
    return 'Se guardaron $count etiquetas como sugerencias de IA. Revísalas en esta página.';
  }

  @override
  String get ai_nothing => 'No hay nada que etiquetar.';

  @override
  String get mode_polygon => 'Polígonos';

  @override
  String get mode_desc_polygon =>
      'Contornea objetos con polígonos y asigna una clase a cada uno.';

  @override
  String get mode_keypoint => 'Puntos clave';

  @override
  String get mode_desc_keypoint =>
      'Coloca puntos con nombre (p. ej., articulaciones, referencias) en cada objeto. Las clases son los nombres de los puntos.';

  @override
  String get keypoint_nameLabel => 'Nombre del punto clave';

  @override
  String get keypoint_nameHint =>
      'Añade los nombres de los puntos en orden, p. ej., nose, left_eye, right_eye. Cada objeto tiene uno de cada.';

  @override
  String review_polygonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count polígonos',
      one: '1 polígono',
    );
    return '$_temp0';
  }

  @override
  String get polygon_polygons => 'Polígonos';

  @override
  String get polygon_hint =>
      'Haz clic para añadir puntos, clic en el primer punto o Enter para cerrar, clic en una forma para seleccionarla, arrastra un punto para moverlo';

  @override
  String get polygon_noPolygons =>
      'Aún no hay polígonos. Haz clic en la imagen para empezar uno.';

  @override
  String get polygon_clear => 'Borrar polígonos';

  @override
  String get polygon_clearConfirm =>
      '¿Quitar todos los polígonos de este elemento?';

  @override
  String get polygon_finish => 'Cerrar forma';

  @override
  String get polygon_cancel => 'Cancelar forma';

  @override
  String polygon_points(int count) {
    return '$count puntos';
  }

  @override
  String get shortcut_finishPolygon => 'Cerrar la forma que se está dibujando';

  @override
  String get shortcut_polygonEsc =>
      'Cancelar la forma en curso o quitar la selección';

  @override
  String get keypoint_hint =>
      'Elige un nombre de punto y haz clic en la imagen, se elige solo el siguiente que falta, arrastra un punto para moverlo';

  @override
  String keypoint_object(int n) {
    return 'Objeto $n';
  }

  @override
  String get keypoint_addObject => 'Nuevo objeto';

  @override
  String get keypoint_deleteObject => 'Eliminar objeto';

  @override
  String get keypoint_hidden => 'Oculto';

  @override
  String keypoint_placed(int placed, int total) {
    return '$placed/$total puntos';
  }

  @override
  String get keypoint_clear => 'Borrar objetos';

  @override
  String get keypoint_clearConfirm =>
      '¿Quitar todos los objetos de este elemento?';

  @override
  String get keypoint_noNames =>
      'Añade primero los nombres de los puntos clave en los ajustes del proyecto.';

  @override
  String get shortcut_deletePoint => 'Eliminar el punto seleccionado';

  @override
  String get shortcut_toggleHidden =>
      'Marcar el punto seleccionado como oculto / visible';

  @override
  String get shortcut_newObject => 'Empezar un nuevo objeto';

  @override
  String get shortcut_deletePolygon => 'Eliminar el polígono seleccionado';

  @override
  String get ai_defaultModel =>
      'Modelo predeterminado para el etiquetado con IA';

  @override
  String get ai_keySaved => 'Clave de API guardada en este navegador';

  @override
  String get ai_keyNone =>
      'No hay clave de API guardada. Escríbela al iniciar el etiquetado con IA en la página de revisión.';

  @override
  String get agent_skillTitle => 'Skill de Claude Code (opcional)';

  @override
  String get agent_skillDesc =>
      'Instala una guía de etiquetado como skill de Claude Code (~/.claude/skills/zae-labeler) para que Claude siga siempre los mismos pasos y reglas. Ejecuta en una terminal:';

  @override
  String get agent_promptsHint =>
      'Los agentes compatibles con prompts MCP también ofrecen «label_project», «fix_flagged», «project_status» y «review_disputes» (por ejemplo, /mcp__zae-labeler__label_project en Claude Code). Incluyen la guía completa.';

  @override
  String get fileType_text => 'Texto';

  @override
  String get mode_textSpan => 'Rangos de texto';

  @override
  String get mode_desc_textSpan =>
      'Selecciona palabras en documentos .txt / .md y etiquétalas con una clase (entidades, palabras clave, datos personales…).';

  @override
  String get textSpan_notText =>
      'Este elemento no es un archivo de texto. El etiquetado de fragmentos funciona con archivos .txt y .md.';

  @override
  String get textSpan_hint =>
      'Arrastra sobre las palabras y haz clic en una clase (o pulsa 1–9 / Enter). Haz clic en un fragmento etiquetado para seleccionarlo; elige otra clase para cambiarlo o pulsa Supr para quitarlo.';

  @override
  String get textSpan_delete => 'Eliminar fragmento';

  @override
  String get textSpan_clear => 'Borrar fragmentos';

  @override
  String get textSpan_clearConfirm =>
      '¿Quitar todos los fragmentos de este elemento?';

  @override
  String textSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fragmentos',
      one: '1 fragmento',
      zero: 'Aún no hay fragmentos',
    );
    return '$_temp0';
  }

  @override
  String get shortcut_tagSpan => 'Etiquetar las palabras seleccionadas';

  @override
  String get common_more => 'Más';

  @override
  String get segmentation_advanced => 'Ajustes avanzados';

  @override
  String get segmentation_settings => 'Ajustes de la herramienta';

  @override
  String get segmentation_inputHintDesktop =>
      'Rueda: zoom, Mayús+rueda: tamaño del pincel, arrastrar con la rueda: mover, clic derecho o clic de rueda: menú rápido';

  @override
  String get segmentation_inputHintTouch =>
      'Mantén pulsado: menú rápido, dos dedos: zoom y mover';

  @override
  String get key_wheel => 'Rueda';

  @override
  String get key_rightClick => 'Clic derecho';

  @override
  String get key_middleClick => 'Clic de rueda';

  @override
  String get shortcut_brushWheel => 'Tamaño del pincel (relleno: tolerancia)';

  @override
  String get shortcut_quickMenu =>
      'Menú rápido de herramientas (táctil: mantener pulsado)';

  @override
  String get itemBrowser_title => 'Elementos';

  @override
  String get itemBrowser_open => 'Explorar elementos';

  @override
  String get itemBrowser_search => 'Nombre de archivo, número o nota';

  @override
  String get itemBrowser_all => 'Todos';

  @override
  String get itemBrowser_empty => 'No hay elementos que coincidan.';

  @override
  String get itemBrowser_list => 'Lista';

  @override
  String get itemBrowser_grid => 'Miniaturas';

  @override
  String itemBrowser_count(int shown, int total) {
    return '$shown de $total';
  }

  @override
  String get shortcut_itemBrowser => 'Explorar elementos (buscar, filtrar)';

  @override
  String get activity_title => 'Actividad';

  @override
  String get activity_open => 'Ver actividad';

  @override
  String get activity_progress => 'Progreso en el tiempo';

  @override
  String get activity_noProgress =>
      'Aún no hay progreso registrado. Se registra a diario mientras etiquetas.';

  @override
  String get activity_today => 'Hoy';

  @override
  String get activity_yesterday => 'Ayer';

  @override
  String activity_todayDelta(int n) {
    return '+$n hoy';
  }

  @override
  String get activity_people => 'Participantes';

  @override
  String get activity_everyone => 'Todos';

  @override
  String get activity_me => 'Yo (este dispositivo)';

  @override
  String get activity_agent => 'Agente del PC';

  @override
  String get activity_unknownUser => 'Usuario desconocido';

  @override
  String get activity_empty => 'Aún no hay actividad.';

  @override
  String get activity_loadMore => 'Cargar actividad anterior';

  @override
  String activity_labeled(String name) {
    return 'Etiquetó $name';
  }

  @override
  String activity_cleared(String name) {
    return 'Borró la etiqueta de $name';
  }

  @override
  String activity_reviewApproved(String name) {
    return 'Aprobó $name';
  }

  @override
  String activity_reviewNeedsFix(String name) {
    return 'Marcó $name por corregir';
  }

  @override
  String activity_reviewAiSuggested(String name) {
    return 'Marcó $name como sugerencia de IA';
  }

  @override
  String activity_reviewCleared(String name) {
    return 'Quitó la marca de revisión de $name';
  }

  @override
  String activity_items(int count) {
    return '$count elementos';
  }

  @override
  String activity_predictionsImported(int count) {
    return 'Importó $count predicciones';
  }

  @override
  String activity_agentLabeled(int count) {
    return 'El agente guardó $count etiquetas';
  }

  @override
  String get activity_justNow => 'ahora mismo';

  @override
  String activity_minutesAgo(int n) {
    return 'hace $n min';
  }

  @override
  String activity_hoursAgo(int n) {
    return 'hace $n h';
  }

  @override
  String activity_daysAgo(int n) {
    return 'hace $n días';
  }

  @override
  String activity_last(String when) {
    return 'Última actividad $when';
  }

  @override
  String activity_lastBy(String when, String who) {
    return 'Última actividad $when, $who';
  }

  @override
  String get activity_recent => 'Actividad reciente';

  @override
  String get canvas_inputHintDesktop =>
      'Clic derecho / clic de rueda: menú rápido, Rueda: zoom, Arrastrar con la rueda: mover';

  @override
  String get canvas_inputHintTouch =>
      'Mantén pulsado: menú rápido, Dos dedos: zoom / mover';

  @override
  String get canvas_removeLastPoint => 'Quitar el último punto';

  @override
  String get canvas_objects => 'Lista';

  @override
  String get classify_swipeHint =>
      'Desliza a izquierda/derecha para cambiar de elemento, Pellizca para hacer zoom';

  @override
  String get classify_wheelHint => 'Rueda: zoom, ←/→: anterior / siguiente';

  @override
  String textSpan_tagAs(String name) {
    return 'Etiquetar como $name';
  }

  @override
  String get textSpan_inputHintTouch =>
      'Selecciona palabras y toca una clase (también en el menú de selección). Toca un fragmento resaltado para seleccionarlo.';

  @override
  String get review_keyboardHint =>
      '↑↓ / J K: moverse, Enter: abrir, A: aprobar, F: por corregir';

  @override
  String get review_swipeHint =>
      'Desliza a la derecha para aprobar y a la izquierda para marcar por corregir';

  @override
  String get configPage_changeMode => 'Cambiar a otro tipo';

  @override
  String get configPage_hideModes => 'Ocultar otros tipos';

  @override
  String get configPage_submitShortcut => 'Ctrl/⌘+Enter';

  @override
  String get agent_heroOff => 'La conexión está desactivada';

  @override
  String get agent_heroOffDesc =>
      'Actívala para conectar esta pestaña con la app del agente en este ordenador.';

  @override
  String get agent_heroWaiting => 'Esperando a tu app de agente';

  @override
  String get agent_heroWaitingDesc =>
      'Se conecta solo mientras la app del agente esté abierta. Si ya estaba abierta, ciérrala y vuelve a abrirla.';

  @override
  String get agent_heroConnectedDesc =>
      'Pide a tu agente que etiquete: los resultados aparecen en Revisión como sugerencias de IA.';

  @override
  String get agent_turnOn => 'Activar';

  @override
  String get agent_turnOff => 'Desactivar';

  @override
  String get agent_pickApp => '1. Elige tu app de agente';

  @override
  String get agent_pickAppHint =>
      'Úsalo si no tienes Node.js o solo quieres añadir una app.';

  @override
  String get agent_stepsDesktop =>
      'Descarga la extensión, abre el archivo y elige Instalar en la app de Claude.';

  @override
  String get agent_stepsTerminal => 'Pega esto en una terminal y ejecútalo.';

  @override
  String get agent_withSkill =>
      'Instalar también la guía de etiquetado (skill)';

  @override
  String get agent_afterAdd =>
      'Tras añadirlo, reinicia la app si hace falta: el estado de arriba cambiará a «Conectado».';

  @override
  String get agent_noNodeNeeded => 'No hace falta instalar nada más.';

  @override
  String get projectList_searchHint => 'Nombre, archivo, clase, autor, nota';

  @override
  String projectList_matchClass(String names) {
    return 'Clase: $names';
  }

  @override
  String projectList_matchFile(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos: $name …',
      one: 'Archivo: $name',
    );
    return '$_temp0';
  }

  @override
  String projectList_matchActor(String names) {
    return 'Trabajado por $names';
  }

  @override
  String get classSuggest_addDataFirst =>
      'Añade datos primero y te sugeriremos clases a partir de los nombres de carpetas y archivos.';

  @override
  String get classSuggest_fromFolders =>
      'Clases encontradas en los nombres de carpetas';

  @override
  String get classSuggest_fromFileNames =>
      'Clases encontradas en los nombres de archivos';

  @override
  String get classSuggest_useAll => 'Usar todas';

  @override
  String get collab_title => 'Colaboración';

  @override
  String get collab_roleOwner => 'Propietario';

  @override
  String get collab_roleEditor => 'Editar';

  @override
  String get collab_roleViewer => 'Ver';

  @override
  String collab_failed(String error) {
    return 'Error de colaboración: $error';
  }

  @override
  String get collab_started =>
      'La colaboración está activada. Crea un enlace de invitación y envíalo.';

  @override
  String get collab_linkCopied => 'Enlace de invitación copiado';

  @override
  String get collab_linksRevoked =>
      'Se revocaron todos los enlaces de invitación';

  @override
  String get collab_end => 'Terminar colaboración';

  @override
  String get collab_endConfirm =>
      'Ningún miembro podrá volver a abrir este proyecto. El proyecto y las etiquetas de este dispositivo se quedan como proyecto personal.';

  @override
  String get collab_leave => 'Salir del proyecto';

  @override
  String collab_leaveConfirm(String name) {
    return 'Al salir de «$name» también se quita de este dispositivo. Necesitarás una nueva invitación para volver.';
  }

  @override
  String get collab_remove => 'Quitar';

  @override
  String collab_removeConfirm(String name) {
    return '¿Quitar a $name de este proyecto?';
  }

  @override
  String get collab_needSignIn =>
      'Inicia sesión para colaborar. Las etiquetas se guardan en la misma nube con la que inicias sesión, sin servidores extra.';

  @override
  String get collab_signIn => 'Iniciar sesión';

  @override
  String get collab_introTogether =>
      'Reparte el etiquetado de un proyecto entre varias personas. Los enlaces de invitación dan acceso de edición o de lectura.';

  @override
  String get collab_introMerge =>
      'Las etiquetas se combinan solas. Si dos personas cambian el mismo elemento entre sincronizaciones, se marca como conflicto para que elijas cuál conservar.';

  @override
  String get collab_introData =>
      'El propietario guarda los archivos de datos en su Google Drive y los comparte con los miembros (web). Los datos por URL se ven tal cual.';

  @override
  String get collab_start => 'Empezar a colaborar';

  @override
  String collab_members(int count) {
    return '$count miembros';
  }

  @override
  String collab_me(String name) {
    return '$name (tú)';
  }

  @override
  String collab_labelCount(int count) {
    return '$count etiquetas';
  }

  @override
  String get collab_invite => 'Invitar';

  @override
  String get collab_inviteHint =>
      'Quien abra el enlace tras iniciar sesión se une con el rol que elijas. Los enlaces duran 7 días.';

  @override
  String get collab_createLink => 'Crear enlace de invitación';

  @override
  String get collab_copy => 'Copiar';

  @override
  String get collab_linkValid =>
      'Válido 7 días, cualquiera con el enlace puede unirse, así que envíalo solo a quien lo necesite.';

  @override
  String get collab_revokeLinks => 'Revocar todos los enlaces';

  @override
  String get collab_viewerNote =>
      'Tienes acceso de lectura. Puedes ver las etiquetas, pero los cambios en este dispositivo no se comparten.';

  @override
  String get collab_joinTitle => 'Unirse a un proyecto';

  @override
  String get collab_joinNeedSignIn =>
      'Inicia sesión primero para aceptar la invitación. Podrás seguir justo después.';

  @override
  String get collab_joinField => 'Enlace o código de invitación';

  @override
  String get collab_inviteInvalid =>
      'Este enlace de invitación no es válido o se revocó.';

  @override
  String get collab_inviteExpired =>
      'Este enlace de invitación caducó. Pide uno nuevo.';

  @override
  String get collab_alreadyMember => 'Ya formas parte de este proyecto.';

  @override
  String collab_joinBody(String inviter, String role) {
    return '$inviter te invitó con acceso de $role. Al unirte se descargan el proyecto y sus etiquetas.';
  }

  @override
  String get collab_join => 'Unirse';

  @override
  String collab_joined(String name) {
    return 'Te uniste a «$name»';
  }

  @override
  String get collab_menu => 'Colaboración';

  @override
  String get collab_joinMenu => 'Unirse con invitación';

  @override
  String collab_badge(int count) {
    return '$count';
  }

  @override
  String get collab_viewOnly => 'Solo lectura';

  @override
  String get collab_deleteShared =>
      'Esto elimina el proyecto para todos los miembros. Para conservarlo solo en este dispositivo, usa «Terminar colaboración».';

  @override
  String get data_relink => 'Volver a conectar los mismos archivos';

  @override
  String get data_relinkHint =>
      'Empareja archivos añadidos en otro dispositivo o por un colaborador con archivos del mismo nombre en este dispositivo.';

  @override
  String data_relinked(int count) {
    return 'Se volvieron a conectar $count archivos';
  }

  @override
  String projectList_matchNote(int count, String note, String item) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas: \"$note\" ($item) y más',
      one: 'Nota: \"$note\" ($item)',
    );
    return '$_temp0';
  }

  @override
  String itemBrowser_matchNote(String note) {
    return 'Nota: $note';
  }

  @override
  String get collab_signInRequired => 'Hay que iniciar sesión';

  @override
  String get collabSetup_title => 'Preparar la colaboración';

  @override
  String get collabSetup_intro =>
      'Prepara este proyecto compartido para trabajar en este dispositivo.';

  @override
  String get collabSetup_ownerIntro =>
      'Sube los datos para que los miembros puedan trabajar y revisa qué hay disponible en este dispositivo.';

  @override
  String get collabSetup_stepProject => 'Proyecto recibido';

  @override
  String collabSetup_stepLabels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etiquetas recibidas',
      one: '1 etiqueta recibida',
      zero: 'Aún no hay etiquetas',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_stepData => 'Conectar datos';

  @override
  String collabSetup_dataReady(int ready, int total) {
    return '$ready de $total listos';
  }

  @override
  String get collabSetup_scanning => 'Comprobando datos…';

  @override
  String collabSetup_srcLocal(int count) {
    return 'En este dispositivo $count';
  }

  @override
  String collabSetup_srcUrl(int count) {
    return 'Dirección web $count';
  }

  @override
  String collabSetup_srcCloud(int count) {
    return 'Listos para descargar $count';
  }

  @override
  String collabSetup_srcFolder(int count) {
    return 'Carpeta sin vincular $count';
  }

  @override
  String collabSetup_srcMissing(int count) {
    return 'Sin compartir $count';
  }

  @override
  String get collabSetup_downloadAll => 'Descargar todo';

  @override
  String get collabSetup_upload => 'Subir datos';

  @override
  String collabSetup_uploadHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos de este dispositivo aún no se han subido.',
      one: '1 elemento de este dispositivo aún no se ha subido.',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_linkFiles => 'Vincular los mismos archivos';

  @override
  String get collabSetup_linkFolder => 'Vincular carpeta';

  @override
  String get collabSetup_missingHint =>
      'Estarán disponibles cuando el propietario los suba. Si tienes los mismos archivos, vincúlalos tú.';

  @override
  String collabSetup_progress(int done, int total) {
    return '$done / $total';
  }

  @override
  String collabSetup_uploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se subieron $count archivos',
      one: 'Se subió 1 archivo',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_uploadSkipped(int tooLarge, int overQuota, int failed) {
    return 'Omitidos: demasiado grandes $tooLarge, Drive lleno $overQuota, ilegibles $failed';
  }

  @override
  String collabSetup_downloaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se descargaron $count archivos',
      one: 'Se descargó 1 archivo',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_linked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se vincularon $count archivos',
      one: 'Se vinculó 1 archivo',
      zero: 'No hay archivos que coincidan',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_storageFailed =>
      'No se pudo conectar con Google Drive.';

  @override
  String get collabSetup_stepImport => 'Traer trabajo anterior (opcional)';

  @override
  String get collabSetup_importHint =>
      'Si etiquetaste los mismos datos en un proyecto tuyo, trae las etiquetas de los elementos con el mismo nombre de archivo. Solo sobrescriben las más recientes.';

  @override
  String get collabSetup_importFrom => 'Desde el proyecto';

  @override
  String get collabSetup_import => 'Importar';

  @override
  String collabSetup_imported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se importaron $count etiquetas',
      one: 'Se importó 1 etiqueta',
      zero: 'Nada que importar',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_noCandidates =>
      'No hay proyectos personales del mismo tipo';

  @override
  String get collabSetup_viewerImport =>
      'Los miembros de solo lectura no pueden traer etiquetas.';

  @override
  String get collabSetup_done => 'Listo';

  @override
  String get collabSetup_later => 'Más tarde';

  @override
  String get collabSetup_resume => 'Terminar la configuración';

  @override
  String get collabSetup_open => 'Datos y configuración';

  @override
  String get itemBrowser_conflict => 'En disputa';

  @override
  String projectList_conflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en disputa',
      one: '1 en disputa',
    );
    return '$_temp0';
  }

  @override
  String get collab_introDataSoon =>
      'En la web, los archivos de datos se comparten a través del Google Drive del propietario. En otros sitios, los datos por URL se ven tal cual y los miembros vinculan los mismos archivos por su cuenta.';

  @override
  String get featureRequest_button => 'Solicitar esta función';

  @override
  String get featureRequest_privacy =>
      'Tu nombre y correo se envían al operador con la solicitud.';

  @override
  String get featureRequest_sent => 'Solicitud enviada. ¡Gracias!';

  @override
  String get featureRequest_already => 'Solicitado';

  @override
  String get featureRequest_title => 'Solicitudes de funciones';

  @override
  String get featureRequest_none => 'Aún no hay solicitudes.';

  @override
  String get featureRequest_howTo =>
      'Para activar el uso compartido de archivos: cambia al plan Blaze, despliega las reglas y pon collab_data en true en app_config/features.';

  @override
  String get featureRequest_collabData => 'Compartir archivos de datos';

  @override
  String get featureRequest_copyEmail => 'Copiar correo';

  @override
  String get featureRequest_dismiss => 'Marcar como atendida';

  @override
  String get data_addBucket => 'Almacenamiento en la nube';

  @override
  String get data_addBucketHint =>
      'Conecta Amazon S3, Google Cloud Storage o una carpeta de NAS (compatible con S3)';

  @override
  String get data_checkUrls => 'Comprobar datos por URL';

  @override
  String get bucket_title => 'Conectar almacenamiento en la nube';

  @override
  String get bucket_checkTitle => 'Comprobar datos por URL';

  @override
  String get bucket_kindS3 => 'Amazon S3';

  @override
  String get bucket_kindGcs => 'Google Cloud';

  @override
  String get bucket_kindNas => 'NAS, otros';

  @override
  String get bucket_inputLabel => 'Dirección del bucket o URL de archivos';

  @override
  String get bucket_inputHint =>
      'Pega la dirección tal cual desde la consola. Para un bucket privado, pega una lista de URL firmadas.';

  @override
  String get bucket_nasHint =>
      'Los navegadores no pueden abrir recursos SMB/NFS directamente. Si la carpeta del NAS está montada en este ordenador, vincúlala como carpeta. Si no, activa el servicio compatible con S3 del NAS y escribe su dirección.';

  @override
  String get bucket_paste => 'Pegar y comprobar';

  @override
  String get bucket_check => 'Comprobar';

  @override
  String get bucket_recheck => 'Comprobar de nuevo';

  @override
  String bucket_import(int count) {
    return 'Importar $count';
  }

  @override
  String bucket_progress(int done, int total) {
    return '$done de $total comprobaciones superadas';
  }

  @override
  String get bucket_step_address => 'Dirección';

  @override
  String get bucket_step_list => 'Lista de archivos';

  @override
  String get bucket_step_files => 'Tipos de archivo';

  @override
  String get bucket_step_download => 'Descarga en el navegador';

  @override
  String get bucket_step_expiry => 'Caducidad del enlace';

  @override
  String get bucket_waiting => 'Se comprueba tras el paso anterior';

  @override
  String get bucket_running => 'Comprobando…';

  @override
  String bucket_ok_urls(int count) {
    return '$count URL de archivos';
  }

  @override
  String bucket_ok_list(int count) {
    return 'Se encontraron $count archivos';
  }

  @override
  String bucket_ok_files(int count) {
    return 'Se pueden importar $count archivos';
  }

  @override
  String get bucket_ok_download => 'Este navegador puede leer los archivos';

  @override
  String bucket_ok_expiry(String date) {
    return 'Se puede usar hasta $date';
  }

  @override
  String get bucket_skip_list => 'Omitido: escribiste URL de archivos';

  @override
  String get bucket_skip_expiry => 'Sin caducidad (URL públicas)';

  @override
  String get bucket_p_badAddress =>
      'No se puede leer esta dirección. Escribe s3://bucket/carpeta, gs://bucket/carpeta, una dirección de la consola o URL de archivos.';

  @override
  String get bucket_p_blocked =>
      'El servidor respondió, pero el navegador no tiene permiso para leerlo. Falta CORS para esta app o el nombre del bucket es incorrecto.';

  @override
  String get bucket_p_unreachable =>
      'No se puede llegar al servidor. Revisa la dirección y tu conexión. Un NAS debe ser accesible por HTTPS.';

  @override
  String get bucket_p_denied =>
      'Sin permiso (bucket privado). Hazlo público o crea URL firmadas.';

  @override
  String get bucket_p_notFound =>
      'No se encontró el bucket o el archivo. Revisa el nombre.';

  @override
  String get bucket_p_wrongRegion =>
      'El bucket está en otra región. Elige su región.';

  @override
  String bucket_p_httpError(int status) {
    return 'Error del servidor (HTTP $status)';
  }

  @override
  String get bucket_p_badResponse =>
      'No se pudo leer la lista. Comprueba que sea almacenamiento compatible con S3.';

  @override
  String bucket_p_noFiles(int count) {
    return 'No hay archivos compatibles (imágenes, CSV, JSON, texto) entre $count.';
  }

  @override
  String bucket_p_unsupported(int count, int skipped) {
    return 'Se pueden importar $count archivos, se omiten $skipped no compatibles';
  }

  @override
  String bucket_p_truncated(int count) {
    return 'Demasiados archivos: solo se importan los primeros $count. Acota la carpeta.';
  }

  @override
  String get bucket_p_expired =>
      'Los enlaces caducaron. Crea nuevas URL firmadas.';

  @override
  String bucket_p_expiresSoon(String date) {
    return 'Caduca el $date. Para seguir usándolo, haz pública la carpeta o crea enlaces más largos.';
  }

  @override
  String get bucket_fix_publicWarn =>
      'Cualquiera con un enlace podrá ver los archivos de este bucket (carpeta).';

  @override
  String get bucket_fix_signedHint =>
      'Copia toda la salida y pulsa «Pegar y comprobar». Los enlaces duran hasta 7 días.';

  @override
  String get bucket_fix_gcsSignedHint =>
      'GCS necesita una cuenta de servicio: sustituye SERVICE_ACCOUNT_EMAIL en el comando.';

  @override
  String get bucket_fix_corsHint =>
      'Sustituye la configuración CORS actual del bucket.';

  @override
  String get bucket_fix_region => 'Región';

  @override
  String get bucket_fix_folder => 'Vincular una carpeta montada';

  @override
  String get bucket_fix_console => 'Abrir permisos en la consola';

  @override
  String get bucket_fix_showCommand => 'Ver comando';

  @override
  String get bucket_copied =>
      'Copiado. Pégalo en la terminal que se abrió (CloudShell), pulsa Enter y luego «Comprobar de nuevo».';

  @override
  String get bucket_copiedNas =>
      'Copiado. Ejecútalo donde el aws CLI llegue a tu NAS y pulsa «Comprobar de nuevo».';

  @override
  String get bucket_emptyClipboard => 'El portapapeles está vacío.';

  @override
  String get bucket_fixName_cors => 'CORS';

  @override
  String get bucket_fixName_public => 'Lectura pública';

  @override
  String get bucket_fixName_signed => 'URL firmada';

  @override
  String bucket_fix_copyShell(String name) {
    return 'Copiar el comando $name y abrir la terminal';
  }

  @override
  String bucket_fix_copy(String name) {
    return 'Copiar el comando $name';
  }

  @override
  String get bucket_importNone => 'Importar';

  @override
  String get bucket_regionAuto => 'Región: detección automática';

  @override
  String get bucket_guideToggle => '¿Dónde encuentro esto?';

  @override
  String get bucket_guideConsoleS3 => 'Abrir la consola de S3';

  @override
  String get bucket_guideConsoleGcs => 'Abrir la consola de Cloud Storage';

  @override
  String get bucket_guideS3_1 =>
      'En la consola de AWS, abre S3 → Buckets de uso general.';

  @override
  String get bucket_guideS3_2 =>
      'Haz clic en el bucket y abre la carpeta que quieras importar (opcional).';

  @override
  String get bucket_guideS3_3 =>
      'Selecciona la carpeta y pulsa «Copiar URI de S3», o copia tal cual la barra de direcciones del navegador, y pégalo aquí.';

  @override
  String get bucket_guideS3_4 =>
      'La región está en la columna «Región de AWS» de la lista de buckets. Si pegas una dirección de la consola, se rellena sola.';

  @override
  String get bucket_guideGcs_1 =>
      'En la consola de Google Cloud, abre Cloud Storage → Buckets. Comprueba el proyecto arriba.';

  @override
  String get bucket_guideGcs_2 =>
      'Haz clic en el nombre del bucket y abre la carpeta que quieras importar.';

  @override
  String get bucket_guideGcs_3 =>
      'Usa el botón de copiar junto a la ruta de la carpeta (gs://…) o copia tal cual la barra de direcciones, y pégalo aquí.';

  @override
  String get bucket_guideNas_1 =>
      'En la página de administración del NAS, activa un servicio compatible con S3 (p. ej., MinIO, QNAP QuObjects).';

  @override
  String get bucket_guideNas_2 =>
      'En los ajustes de ese servicio, busca su dirección (https://host:puerto) y el nombre del bucket.';

  @override
  String get bucket_guideNas_3 =>
      'Escribe https://host:puerto/bucket/carpeta. Debe abrirse por HTTPS desde este navegador.';

  @override
  String get bucket_regionTip =>
      'Aparece en la columna «Región de AWS» de la lista de buckets de S3. Si no estás seguro, déjalo en automático.';

  @override
  String get data_addDrive => 'Google Drive';

  @override
  String get data_addDriveHint =>
      'Importa los archivos que elijas de Google Drive';

  @override
  String get drive_title => 'Importar desde Google Drive';

  @override
  String get drive_intro =>
      'Esta app solo puede leer los archivos que elijas (drive.file). Para una carpeta entera, ábrela y selecciona los archivos juntos (Mayús o Ctrl+A).';

  @override
  String get drive_pick => 'Elegir archivos de Google Drive';

  @override
  String get drive_pickAgain => 'Elegir de nuevo';

  @override
  String drive_import(int count) {
    return 'Importar $count';
  }

  @override
  String get drive_step_config => 'Configuración';

  @override
  String get drive_step_load => 'Cargar componentes de Google';

  @override
  String get drive_step_auth => 'Permiso de Google';

  @override
  String get drive_step_pick => 'Elegir archivos';

  @override
  String get drive_step_download => 'Descarga';

  @override
  String get drive_ok_config => 'Listo';

  @override
  String get drive_ok_load => 'Cargado';

  @override
  String get drive_ok_auth => 'Permiso para leer los archivos que elijas';

  @override
  String drive_ok_pick(int count) {
    return '$count elegidos';
  }

  @override
  String drive_ok_download(int count) {
    return '$count descargados';
  }

  @override
  String drive_downloading(int done, int total) {
    return 'Descargando $done/$total';
  }

  @override
  String drive_skipped(int count) {
    return '$count omitidos (tipo no compatible o demasiado grande)';
  }

  @override
  String drive_failedSome(int count) {
    return '$count no se pudieron descargar';
  }

  @override
  String get drive_p_notConfigured =>
      'Requiere configuración del operador: aún no se ha definido el ID de cliente OAuth de Google.';

  @override
  String get drive_p_unsupported =>
      'La importación desde Google Drive solo funciona en un navegador web.';

  @override
  String get drive_p_scriptFailed =>
      'No se pudieron cargar los componentes de Google. Revisa tu conexión y el bloqueador de anuncios.';

  @override
  String get drive_p_popupBlocked =>
      'Se bloqueó la ventana emergente de inicio de sesión. Permite las ventanas emergentes desde el icono a la derecha de la barra de direcciones y vuelve a elegir.';

  @override
  String get drive_p_popupClosed =>
      'Se cerró la ventana de inicio de sesión. Pulsa «Elegir de nuevo».';

  @override
  String get drive_p_consentDenied =>
      'No se concedió el permiso. En la pantalla de permisos, marca la opción de Google Drive.';

  @override
  String get drive_p_cancelled => 'No se eligió ningún archivo.';

  @override
  String get drive_p_apiDisabled =>
      'La API de Google Drive está desactivada para esta app. Avisa al operador.';

  @override
  String get drive_p_noPermission =>
      'Sin permiso, o caducó. Vuelve a concederlo.';

  @override
  String get drive_p_notFound => 'Archivo no encontrado.';

  @override
  String get drive_p_network => 'Hubo un error de red durante la descarga.';

  @override
  String drive_p_noUsable(int count) {
    return 'Ninguno de los $count archivos elegidos se puede importar (imágenes, CSV, JSON, texto de hasta 100 MB).';
  }

  @override
  String get drive_fix_retry => 'Cargar de nuevo';

  @override
  String get drive_fix_consent => 'Conceder permiso de nuevo';

  @override
  String get drive_fix_enableApi => 'Activar la API de Drive (operador)';

  @override
  String get drive_fix_enablePicker => 'Activar la API de Picker (operador)';

  @override
  String get drive_adminHint =>
      'Operador: en la consola de Google Cloud, activa la API de Google Drive y la de Google Picker, y comprueba que la clave de API del navegador permita ambas.';

  @override
  String get admin_title => 'Consola del operador';

  @override
  String get admin_menu => 'Consola del operador';

  @override
  String get admin_refresh => 'Actualizar';

  @override
  String get admin_summary => 'Resumen';

  @override
  String get admin_requests => 'Solicitudes de funciones';

  @override
  String get admin_shared => 'Proyectos compartidos';

  @override
  String admin_sharedActive(int count) {
    return '$count activos en 7 días';
  }

  @override
  String get admin_invites => 'Invitaciones activas';

  @override
  String get admin_users => 'Usuarios';

  @override
  String get admin_usersHint => 'Consulta la consola o el resumen diario';

  @override
  String get admin_statsDenied =>
      'Los recuentos necesitan las reglas de Firestore más recientes. Despliégalas: firebase deploy --only firestore:rules';

  @override
  String admin_statsFailed(String error) {
    return 'No se pudieron cargar los recuentos: $error';
  }

  @override
  String get admin_switches => 'Interruptores de funciones';

  @override
  String get admin_switchesHint =>
      'Cámbialos en app_config/features de Firestore.';

  @override
  String get admin_switchCollab =>
      'Compartir datos en colaboración (collab_data)';

  @override
  String get admin_on => 'Activado';

  @override
  String get admin_off => 'Desactivado';

  @override
  String get admin_edit => 'Editar';

  @override
  String admin_admins(int count) {
    return '$count operadores';
  }

  @override
  String get admin_links => 'Accesos directos';

  @override
  String get admin_linkUsers => 'Usuarios (Firebase Authentication)';

  @override
  String get admin_linkFirestore => 'Datos (Firestore)';

  @override
  String get admin_linkApis => 'API habilitadas (Google Cloud)';

  @override
  String get admin_linkOauth => 'Cliente OAuth, claves de API';

  @override
  String get admin_linkUsage => 'Uso y facturación';

  @override
  String get admin_linkDigest => 'Issues del resumen diario (GitHub)';

  @override
  String get admin_linkActions => 'Ejecuciones de flujos (GitHub Actions)';

  @override
  String get drive_p_rateLimited =>
      'Google está limitando las solicitudes ahora. Espera un minuto y vuelve a elegir.';

  @override
  String drive_overBudget(int count, String limit) {
    return 'Se omitieron $count para no pasar de $limit por importación. Importa el resto en otra ronda.';
  }

  @override
  String get drive_fix_pickAgain => 'Elegir de nuevo';

  @override
  String get taxo_kindTitle => '¿Qué vas a etiquetar?';

  @override
  String get taxo_classesTitle => 'Clases por etiqueta';

  @override
  String get taxo_group_item => 'Datos completos';

  @override
  String get taxo_group_region => 'Zonas en imágenes';

  @override
  String get taxo_group_span => 'Rangos';

  @override
  String get taxo_kind_item => 'Clasificar cada elemento';

  @override
  String get taxo_kind_item_desc =>
      'Asigna una clase a cada archivo (imagen, texto, serie).';

  @override
  String get taxo_kind_pair => 'Comparar pares';

  @override
  String get taxo_kind_pair_desc => 'Etiqueta la relación entre dos elementos.';

  @override
  String get taxo_kind_mask => 'Pintar zonas';

  @override
  String get taxo_kind_mask_desc =>
      'Pinta píxeles en una cuadrícula (segmentación).';

  @override
  String get taxo_kind_box => 'Cajas';

  @override
  String get taxo_kind_box_desc =>
      'Dibuja cajas alrededor de objetos (detección).';

  @override
  String get taxo_kind_polygon => 'Polígonos';

  @override
  String get taxo_kind_polygon_desc =>
      'Contornea objetos (segmentación de instancias).';

  @override
  String get taxo_kind_point => 'Puntos clave';

  @override
  String get taxo_kind_point_desc =>
      'Coloca puntos con nombre, como articulaciones.';

  @override
  String get taxo_kind_textSpan => 'Rangos de texto';

  @override
  String get taxo_kind_textSpan_desc =>
      'Selecciona palabras en documentos (NER, datos personales…).';

  @override
  String get taxo_kind_timeSpan => 'Rangos de tiempo';

  @override
  String get taxo_kind_timeSpan_desc =>
      'Selecciona un rango de inicio a fin en una serie temporal (eventos, anomalías).';

  @override
  String get taxo_classes_exclusive => 'Elegir una';

  @override
  String get taxo_classes_multiLabel => 'Elegir varias';

  @override
  String get taxo_classes_binary => 'Presente / ausente';

  @override
  String get taxo_classes_exclusive_hint =>
      'Exactamente una clase por etiqueta.';

  @override
  String get taxo_classes_multiLabel_hint =>
      'Cualquier número de clases a la vez.';

  @override
  String get taxo_classes_binary_hint =>
      'Una clase; marca dónde está (binario).';

  @override
  String get taxo_fixed_attrs =>
      'Una clase por marca, más etiquetas opcionales.';

  @override
  String get taxo_fixed => 'Una clase por etiqueta.';

  @override
  String get mode_timeSeriesSpan => 'Rangos de tiempo';

  @override
  String get mode_desc_timeSeriesSpan =>
      'Arrastra sobre una serie .csv para marcar rangos (eventos, anomalías, actividades) con una clase.';

  @override
  String get timeSpan_notSeries =>
      'Este elemento no es una serie temporal. El etiquetado de rangos de tiempo funciona con archivos .csv.';

  @override
  String get timeSpan_hint =>
      'Arrastra sobre el gráfico para marcar un rango con la clase elegida (1–9 elige clase). Haz clic en un rango para seleccionarlo; elige otra clase para cambiarlo o pulsa Supr para quitarlo.';

  @override
  String get timeSpan_inputHintTouch =>
      'Arrastra sobre el gráfico para marcar un rango. Toca un rango para seleccionarlo.';

  @override
  String get timeSpan_delete => 'Eliminar rango';

  @override
  String get timeSpan_clear => 'Borrar rangos';

  @override
  String get timeSpan_clearConfirm =>
      '¿Quitar todos los rangos de este elemento?';

  @override
  String timeSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rangos',
      one: '1 rango',
      zero: 'Aún no hay rangos',
    );
    return '$_temp0';
  }

  @override
  String timeSpan_samples(int count) {
    return '$count muestras';
  }

  @override
  String get timeSpan_zoomIn => 'Acercar';

  @override
  String get timeSpan_zoomOut => 'Alejar';

  @override
  String get timeSpan_zoomFit => 'Ver toda la serie';

  @override
  String get timeSpan_zoomHintDesktop =>
      'Rueda: zoom, Mayús+rueda, desplazamiento lateral o arrastrar con la rueda: mover, pellizcar en el trackpad';

  @override
  String get timeSpan_zoomHintTouch => 'Dos dedos: zoom y mover';

  @override
  String get timeSpan_overview =>
      'Serie completa — arrastra para mover la vista';

  @override
  String get tags_title => 'Etiquetas extra';

  @override
  String get tags_selectMark =>
      'Etiquetas extra: selecciona una marca para etiquetarla';

  @override
  String get tags_sectionTitle => 'Etiquetas extra (opcional)';

  @override
  String get tags_sectionHint =>
      'Atributos extra de sí/no para cada marca, p. ej., ocluido, cortado, dudoso. Una marca tiene una clase y cualquier número de etiquetas extra.';

  @override
  String get tags_inputHint => 'Añadir etiquetas extra (coma o Enter)';

  @override
  String tags_remove(String name) {
    return 'Quitar la etiqueta $name';
  }

  @override
  String get quality_title => 'Calidad de la colaboración';

  @override
  String get quality_noConflicts => 'No hay desacuerdos registrados.';

  @override
  String quality_conflictAgreement(int count, String percent) {
    return '$count desacuerdos, acuerdo medio $percent';
  }

  @override
  String get quality_member => 'Miembro';

  @override
  String get quality_labels => 'Etiquetas';

  @override
  String get quality_approval => 'Aprobadas';

  @override
  String get quality_approvalHint =>
      'Proporción de las etiquetas revisadas de este miembro que se aprobaron';

  @override
  String get quality_needsFix => 'Por corregir';

  @override
  String get quality_reviews => 'Revisiones';

  @override
  String get quality_conflicts => 'Desacuerdos';

  @override
  String get quality_agreementHint =>
      'Desacuerdos en los que participó este miembro y cuánto se parecían de media las etiquetas candidatas (100 % = iguales)';

  @override
  String get quality_me => 'Yo';

  @override
  String get quality_unknown => '(desconocido)';

  @override
  String get collab_roleReviewer => 'Revisor';

  @override
  String get collab_reviewerNote =>
      'Eres revisor: puedes etiquetar y decidir los elementos en los que los miembros discreparon.';

  @override
  String get collab_disputeNote =>
      'Cuando los miembros etiquetan el mismo elemento de forma distinta, se conserva el valor que llegó antes al servidor y el elemento espera revisión. Tú o un revisor lo decidís en la pantalla de revisión.';

  @override
  String get dispute_title => 'Desacuerdo';

  @override
  String get dispute_someone => 'Otro miembro';

  @override
  String dispute_openBody(String names) {
    return 'Etiquetado distinto por $names, pendiente de revisión';
  }

  @override
  String get dispute_serverKept =>
      'Hasta que se decida, se conserva el valor que llegó antes al servidor.';

  @override
  String get dispute_review => 'Comparar y decidir';

  @override
  String get dispute_view => 'Ver candidatos';

  @override
  String get dispute_intro =>
      'Abajo se muestra la etiqueta de cada miembro. Elige una para decidir; la decisión y tu nota se comparten con todos.';

  @override
  String get dispute_pick => 'Usar esta';

  @override
  String get dispute_acceptCurrent => 'Decidir con la actual';

  @override
  String get dispute_current => 'Valor actual en este dispositivo';

  @override
  String get dispute_noteLabel => 'Nota (opcional)';

  @override
  String get dispute_noteHint => 'Visible para todos los miembros';

  @override
  String get dispute_customHint =>
      'Para decidir con tu propia corrección, edita la etiqueta en la pantalla de etiquetado y luego elige «Decidir con la actual».';

  @override
  String get dispute_onlyResolvers =>
      'Lo puede decidir el propietario o un revisor.';

  @override
  String get dispute_resolved => 'Decisión guardada';

  @override
  String dispute_failed(String error) {
    return 'No se pudo guardar la decisión: $error';
  }

  @override
  String dispute_resolvedBy(String name) {
    return 'Decidido por $name';
  }

  @override
  String dispute_chose(String name) {
    return 'Se eligió la etiqueta de $name';
  }

  @override
  String get dispute_choseCustom => 'Se eligió una etiqueta editada';

  @override
  String dispute_note(String note) {
    return 'Nota: $note';
  }

  @override
  String get dispute_dismiss => 'Entendido';

  @override
  String dispute_marks(int count) {
    return '$count marcas';
  }

  @override
  String get dispute_noPreview =>
      'Sin vista previa: ábrelo en la pantalla de etiquetado';

  @override
  String get review_disputed => 'En disputa';

  @override
  String export_excludeDisputed(int count) {
    return 'Dejar fuera $count elementos en disputa';
  }

  @override
  String get export_excludeDisputedHint =>
      'Los elementos en los que los miembros discrepan quedan fuera hasta que se decidan.';

  @override
  String get collab_doubleCheck => 'Doble etiquetado a ciegas';

  @override
  String get collab_doubleCheckHint =>
      'Esta proporción de elementos la etiquetan dos miembros que no ven la etiqueta del otro. Las coincidencias cuentan como acuerdo; las diferencias esperan revisión. Da un índice de acuerdo real (κ).';

  @override
  String get collab_doubleCheckOff => 'Desactivado';

  @override
  String collab_doubleCheckOn(int percent) {
    return 'El $percent % de los elementos se etiqueta dos veces a ciegas: la etiqueta del otro miembro está oculta hasta que etiquetes tú.';
  }

  @override
  String dispute_checkOpenBody(String names) {
    return 'El doble etiquetado difiere de $names, pendiente de revisión';
  }

  @override
  String quality_doubleCheck(int count, String percent, String kappa) {
    return 'Doble etiquetado a ciegas: $count, acuerdo $percent, κ $kappa';
  }

  @override
  String get quality_kappaHint =>
      'κ (kappa de Cohen) es el acuerdo más allá del azar: 1 = perfecto, 0 = no mejor que el azar. Se muestra en clasificación de una opción.';

  @override
  String get collab_assign => 'Asignación de elementos';

  @override
  String get collab_assignHint =>
      'Reparte los elementos entre los miembros elegidos. Las muestras de doble control también van al siguiente miembro. La asignación es orientativa; quien pueda editar puede etiquetar cualquier elemento.';

  @override
  String get collab_assignOn =>
      'Los elementos están asignados. Usa el filtro «Míos» en la lista para ver los tuyos.';

  @override
  String collab_assignedCount(int count) {
    return '$count asignados';
  }

  @override
  String get itemBrowser_mine => 'Míos';

  @override
  String get quality_assigned => 'Asignados';

  @override
  String get quality_assignedHint =>
      'Etiquetados / asignados con la asignación de elementos';

  @override
  String get agent_setupTitle => 'Todas las apps a la vez';

  @override
  String get agent_setupDesc =>
      'Busca Claude, Claude Code, Cursor, VS Code y Codex en este ordenador y añade zae-labeler a cada uno.';

  @override
  String get agent_setupNote =>
      'Cuando termine, cierra y vuelve a abrir la app del agente. Una página web no puede ver las apps de tu ordenador, así que este comando hace la búsqueda.';

  @override
  String get agent_manualTitle => 'Claude Code, Codex, otras apps (terminal)';

  @override
  String get agent_claudeDesktopPart => 'App de escritorio de Claude';

  @override
  String get agent_claudeCodePart =>
      'Claude Code (terminal, pestaña Code de la app de escritorio)';

  @override
  String get agent_copilotDesc =>
      'En VS Code, el chat de GitHub Copilot en modo Agente usa estas herramientas.';

  @override
  String get agent_troubleTitle => '¿No se conecta?';

  @override
  String get agent_trouble1 =>
      'Cierra por completo la app del agente (también desde la bandeja/barra de menús) y vuelve a abrirla. El ayudante se inicia con la app.';

  @override
  String get agent_trouble2 =>
      'En Claude, comprueba en Ajustes → Extensiones que zae-labeler esté activado y empieza un chat nuevo.';

  @override
  String get sync_permissionDenied =>
      'Algunos proyectos compartidos no se pudieron sincronizar porque cambió el acceso. Tus etiquetas están a salvo en este dispositivo.';

  @override
  String get agent_addTitle => '1. Añade zae-labeler a tu app de agente';

  @override
  String get agent_addDesc =>
      'Pulsa el botón de la app que uses y confirma en la app. Si no se conecta, ciérrala y vuelve a abrirla.';

  @override
  String get agent_addClaudeHint =>
      'Abre el archivo y pulsa Instalar. No hace falta Node.js.';

  @override
  String get agent_addAppHint => 'Se abre Cursor. Pulsa Instalar.';

  @override
  String get agent_addCopilotHint => 'Para GitHub Copilot. Se abre VS Code.';

  @override
  String get agent_manualDesc =>
      'Para herramientas de terminal, o para añadir todas las apps de este ordenador a la vez.';

  @override
  String get agent_desktopTitle => 'Conectar con un clic';

  @override
  String get agent_desktopDesc =>
      'Busca Claude, Claude Code, Cursor, VS Code y Codex en este ordenador y añade zae-labeler a cada uno. Los ajustes originales se guardan como .bak.';

  @override
  String get agent_desktopButton => 'Buscar y conectar apps de agente';

  @override
  String get agent_desktopScanning => 'Buscando apps…';

  @override
  String get agent_desktopNoNode =>
      'Node.js no está instalado, así que solo funciona la extensión de Claude de abajo. Instala Node.js 18 o posterior y vuelve a intentarlo para conectar las demás apps.';

  @override
  String get agent_desktopNone =>
      'No se encontraron apps de agente en este ordenador. Instala una y vuelve a intentarlo.';

  @override
  String get agent_desktopRestart =>
      'Cierra y vuelve a abrir las apps de arriba para terminar de conectar.';

  @override
  String get agent_resultAdded => 'Añadido';

  @override
  String get agent_resultUpdated => 'Actualizado (ya estaba añadido)';

  @override
  String get agent_resultFailed => 'No se pudo cambiar su archivo de ajustes';

  @override
  String get agent_addEachTitle => 'O añádelo a una app';

  @override
  String get agent_otherTitle => 'Conecta también tus otras apps';

  @override
  String get agent_otherDesc =>
      'Busca Claude Code, Cursor, VS Code y Codex en este ordenador y añade zae-labeler a cada uno. Los ajustes originales se guardan como .bak.';

  @override
  String get agent_otherButton => 'Buscar y conectar otras apps';

  @override
  String get agent_setupFailed =>
      'No se pudo contactar con el ayudante. Actualiza zae-labeler en la app del agente (añádelo de nuevo) y vuelve a intentarlo.';

  @override
  String get agent_useNowTitle => 'Pídeselo a tu agente';

  @override
  String get agent_addEachDesc =>
      'Extensión de Claude o botones de Cursor / VS Code.';

  @override
  String get agent_addDescWeb =>
      'Pulsa el botón de la app que uses y confirma en la app. Cuando una esté conectada, puedes añadir el resto aquí con un botón.';

  @override
  String get agent_noAgentHint =>
      '¿Sin app de agente? También puedes etiquetar con tu propia clave de API: Revisión → Etiquetado con IA (✨).';

  @override
  String get agent_resultExtension =>
      'Conectado mediante la extensión de Claude';

  @override
  String get agent_trouble3 =>
      'Usa Chrome o Edge si puedes. Cursor, VS Code, Claude Code y Codex también necesitan Node.js 18 o posterior.';

  @override
  String agent_restartApps(String apps) {
    return 'Cierra y vuelve a abrir $apps para terminar de conectar.';
  }

  @override
  String get agent_pressedHint =>
      'Confirma en la app. Se pondrá verde al conectarse.';

  @override
  String get agent_stepPermission => 'Permitir en el navegador';

  @override
  String get agent_stepPermissionDone => 'Permitido';

  @override
  String get agent_stepPermissionDenied =>
      'Bloqueado: permítelo para continuar';

  @override
  String get agent_permissionDeniedHow =>
      'Haz clic en el icono a la izquierda de la barra de direcciones → Configuración del sitio → pon «Acceso a la red local» en Permitir y vuelve.';

  @override
  String get agent_checkAgain => 'Comprobar de nuevo';

  @override
  String get agent_stepAdd => 'Añadir a tu app de agente';

  @override
  String get agent_stepAddTodo => 'Pulsa el botón de la app que uses';

  @override
  String get agent_stepAddPressed => 'Esperando a que confirmes en la app';

  @override
  String get agent_stepAddDone => 'Añadido';

  @override
  String get agent_stepConnect => 'Conectar con la app';

  @override
  String get agent_stepConnectWaiting => 'Esperando a la app del agente…';

  @override
  String get agent_stepAsk => 'Pídeselo a tu agente';

  @override
  String get agent_stepAskTodo => 'Pega esto en tu agente';

  @override
  String get agent_stepAskDone => 'Tu agente está trabajando';

  @override
  String get agent_allDone => 'Todo listo';

  @override
  String get agent_stepPermissionAsk =>
      'Pulsa Permitir cuando el navegador lo pida';

  @override
  String get splash_featClassify => 'Clasificar elementos';

  @override
  String get splash_featBox => 'Dibujar cajas';

  @override
  String get splash_featSeg => 'Pintar zonas';

  @override
  String get splash_featAgent => 'Etiquetado automático con IA';

  @override
  String get splash_or => 'o';

  @override
  String get splash_subline => 'Tus datos nunca salen de tu dispositivo.';

  @override
  String get splash_featPolygon => 'Contornos con polígonos';

  @override
  String get splash_featKeypoint => 'Marcar puntos clave';

  @override
  String get splash_featTimeseries => 'Rangos de texto y tiempo';

  @override
  String get splash_featCollab => 'Etiquetar en equipo';

  @override
  String get splash_featReview => 'Revisar y comparar';

  @override
  String get splash_featExport => 'Exportar a COCO y YOLO';

  @override
  String get common_clear => 'Borrar';

  @override
  String get projectList_statProjects => 'proyectos';

  @override
  String get projectList_statActive => 'en curso';

  @override
  String projectList_statDone(int percent) {
    return 'etiquetado ($percent%)';
  }

  @override
  String data_acceptsTitle(String kind) {
    return 'Datos que $kind puede abrir';
  }

  @override
  String data_skippedByFormat(int count, String kind) {
    return 'Se omitieron $count archivos que $kind no puede abrir.';
  }

  @override
  String data_incompatible(int count, String kind) {
    return '$count elementos no se pueden abrir en $kind.';
  }

  @override
  String get data_removeIncompatible => 'Quitarlos';

  @override
  String data_removedIncompatible(int count) {
    return 'Se quitaron $count elementos.';
  }

  @override
  String get data_incompatibleRow =>
      'No se puede abrir en este tipo de etiquetado';

  @override
  String labeling_incompatibleTitle(String kind) {
    return '$kind no puede abrir este archivo';
  }

  @override
  String labeling_incompatibleBody(String type) {
    return 'Los archivos $type no se pueden etiquetar aquí. Quítalos en los ajustes del proyecto o pasa al siguiente elemento.';
  }

  @override
  String get keypoint_pointsTitle => 'Puntos';

  @override
  String get segmentation_toolsTitle => 'Herramientas';

  @override
  String get status_aiDraft => 'Sugerencia de IA';

  @override
  String labeling_aiDraftTitle(String agent) {
    return 'Sugerido por $agent';
  }

  @override
  String get labeling_aiDraftBody =>
      'Revísalo. Si está bien, confírmalo; si no, corrígelo y luego confírmalo.';

  @override
  String get labeling_aiDraftEdited => 'Editado';

  @override
  String get labeling_aiConfirmNext => 'Confirmar y seguir';

  @override
  String get review_aiAccuracy => 'Precisión de las sugerencias de IA';

  @override
  String review_aiAcceptRate(int percent, int count) {
    return '$percent % se mantuvo tal cual ($count confirmados)';
  }

  @override
  String get review_aiNoneConfirmed => 'Aún no hay confirmados';

  @override
  String get review_aiAsIs => 'Tal cual';

  @override
  String get review_aiEdited => 'Corregido por una persona';

  @override
  String get review_aiPending => 'Pendiente';

  @override
  String get agent_disconnectTitle => 'Desconectar';

  @override
  String get agent_disconnectDesc =>
      'Quita zae-labeler de las apps de agente de este ordenador (Claude, Cursor, VS Code, Codex) y desactiva aquí la conexión. Tus suscripciones a los agentes no se cancelan.';

  @override
  String get agent_disconnectButton => 'Desconectar de las apps de agente';

  @override
  String get agent_disconnectConfirmTitle => '¿Desconectar tus agentes?';

  @override
  String get agent_disconnectConfirmBody =>
      'Los agentes ya no podrán leer tus proyectos ni añadir etiquetas. Tus proyectos y etiquetas se conservan y puedes volver a conectar cuando quieras.';

  @override
  String get agent_disconnectConfirm => 'Desconectar';

  @override
  String get agent_disconnectManual =>
      'Sin el ayudante, el navegador no puede cambiar los ajustes de las apps. Ejecuta esto en una terminal o borra «zae-labeler» de los ajustes MCP de cada app.';

  @override
  String get agent_disconnectFailed =>
      'No se pudo contactar con el ayudante. Prueba el comando de abajo.';

  @override
  String get agent_disconnectNone =>
      'No había ninguna app de agente conectada en este ordenador.';

  @override
  String agent_disconnectRestart(String apps) {
    return 'Cierra y vuelve a abrir $apps para terminar de desconectar.';
  }

  @override
  String get agent_resultRemoved => 'Desconectado';

  @override
  String get agent_resultNotRegistered => 'No estaba conectado';

  @override
  String get agent_resultRemoveExtension =>
      'Quítalo en Claude: Ajustes → Extensiones → zae-labeler';

  @override
  String collabSetup_shareRequested(String email) {
    return 'Se guardó tu cuenta de Google ($email). Podrás descargar cuando el propietario abra la app y comparta la carpeta.';
  }

  @override
  String collabSetup_sharedMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se compartió la carpeta de Drive con $count miembros',
      one: 'Se compartió la carpeta de Drive con 1 miembro',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_shareMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Compartir con $count miembros',
      one: 'Compartir con 1 miembro',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_shareMembersHint =>
      'Hay miembros que conectaron Google Drive esperando. Obtienen acceso de lectura a la carpeta del proyecto.';

  @override
  String get collabSetup_ownerUploads =>
      'El propietario sube los archivos de datos a su Google Drive y los comparte.';

  @override
  String get collabSetup_memberDriveHint =>
      'Conectarás tu cuenta de Google para descargar. La primera vez, selecciona todos los archivos en la ventana de Drive (la app solo lee los que elijas).';

  @override
  String get collabSetup_driveWebOnly =>
      'Los archivos de datos se comparten mediante Google Drive en la web. Aquí, vincula tú los mismos archivos.';

  @override
  String get collabSetup_linkShare =>
      'Cualquiera con el enlace puede descargar';

  @override
  String get collabSetup_linkShareHint =>
      'Los miembros descargan sin iniciar sesión en Google. Cualquiera que conozca el enlace de la carpeta puede ver los archivos.';

  @override
  String collabSetup_driveUsage(String size) {
    return '$size guardados en el Google Drive del propietario';
  }

  @override
  String get drive_p_quotaExceeded =>
      'Tu almacenamiento de Google Drive está lleno.';

  @override
  String get driveBackup_title => 'Copia en Google Drive';

  @override
  String get driveBackup_intro =>
      'Guarda los archivos de datos de este proyecto en la carpeta «ZAE Labeler» de tu Google Drive y descárgalos en tus otros dispositivos.';

  @override
  String get driveBackup_connect => 'Conectar Google Drive';

  @override
  String driveBackup_status(int here, int drive, int total) {
    return 'Este dispositivo $here, Drive $drive, total $total';
  }

  @override
  String driveBackup_upload(int count) {
    return 'Subir a Drive ($count)';
  }

  @override
  String driveBackup_download(int count) {
    return 'Descargar aquí ($count)';
  }

  @override
  String get driveBackup_synced => 'Todo está sincronizado.';

  @override
  String driveBackup_missing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos no están ni en este dispositivo ni en Drive.',
      one: '1 elemento no está ni en este dispositivo ni en Drive.',
    );
    return '$_temp0';
  }

  @override
  String get driveBackup_webOnly =>
      'La copia en Google Drive está disponible en la web.';

  @override
  String get projectTile_drive => 'Copia en Google Drive';

  @override
  String get projectTile_driveHint =>
      'Pasa archivos de datos entre tus dispositivos';

  @override
  String get fmt_vocXml => 'Pascal VOC XML';

  @override
  String get fmt_vocXml_desc =>
      'Un XML por imagen en Annotations/ (cajas en píxeles). Funciona con TensorFlow, MMDetection y la mayoría de herramientas de detección.';

  @override
  String get fmt_conll => 'CoNLL (BIO)';

  @override
  String get fmt_conll_desc =>
      'Un token por línea con etiqueta B-/I-/O y una línea en blanco entre frases. Para entrenar NER.';

  @override
  String get fmt_labelStudio => 'Label Studio JSON';

  @override
  String get fmt_labelStudio_desc =>
      'Lista de tareas que Label Studio puede importar, para seguir en otra herramienta de etiquetado.';

  @override
  String get fmt_huggingFace => 'Dataset de Hugging Face';

  @override
  String get fmt_huggingFace_desc =>
      'Archivos + metadata.jsonl para datasets.load_dataset(\"imagefolder\"); tokens y ner_tags para fragmentos de texto.';

  @override
  String get prediction_asConfirmed => 'Guardar como etiquetas confirmadas';

  @override
  String predict_newClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clases son nuevas en este proyecto',
      one: '1 clase es nueva en este proyecto',
    );
    return '$_temp0';
  }

  @override
  String get predict_addClasses => 'Añadirlas a las clases del proyecto';

  @override
  String predict_skipNewClass(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se omitirán $count elementos que las usan',
      one: 'Se omitirá 1 elemento que las usa',
    );
    return '$_temp0';
  }

  @override
  String get predict_confirmedKept =>
      'Se guardan como etiquetas normales (sin marca de sugerencia de IA). Las etiquetas aprobadas no cambian.';

  @override
  String get export_preview => 'Vista previa';

  @override
  String get export_previewEmpty =>
      'Aún no hay etiquetas: así se ve una exportación vacía.';

  @override
  String get export_previewFailed => 'No se pudo generar la vista previa.';

  @override
  String export_previewMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'y $count archivos más',
      one: 'y 1 archivo más',
    );
    return '$_temp0';
  }

  @override
  String common_showAllCount(int count) {
    return 'Ver todo ($count)';
  }

  @override
  String get common_collapse => 'Ver menos';

  @override
  String projectImport_withLabels(String name, int count) {
    return 'Se importó $name con $count etiquetas.';
  }

  @override
  String get bbox_classForNew => 'Caja nueva';

  @override
  String get bbox_classForSelected => 'Esta caja';

  @override
  String get bbox_nextBox => 'Siguiente caja (Tab)';

  @override
  String get bbox_duplicate => 'Duplicar';

  @override
  String get bbox_zoomToBox => 'Acercar a la caja';

  @override
  String get bbox_reviewDone => 'Has revisado todas las cajas';

  @override
  String get shortcut_nudgeBox =>
      'Mover un poco la caja seleccionada (Mayús: pasos mayores)';

  @override
  String get shortcut_cycleBoxes => 'Recorrer las cajas con zoom';

  @override
  String get guide_title => 'Cómo etiquetar';

  @override
  String get guide_open => 'Ver cómo se hace';

  @override
  String guide_banner(String kind) {
    return '¿Primera vez con $kind? Haz el recorrido de un minuto';
  }

  @override
  String get guide_next => 'Siguiente';

  @override
  String get guide_prev => 'Atrás';

  @override
  String get guide_done => 'Empezar';

  @override
  String get guide_skip => 'Saltar';

  @override
  String get guide_sampleClasses => 'coche,persona,semáforo';

  @override
  String get guide_box1_t => 'Arrastra para dibujar';

  @override
  String get guide_box1_b =>
      'Elige una clase y arrastra de una esquina del objeto a la opuesta.';

  @override
  String get guide_box2_t => 'Corrige la clase al momento';

  @override
  String get guide_box2_b =>
      '¿Clase equivocada? Toca la etiqueta de esa caja y elige la correcta.';

  @override
  String get guide_box3_t => 'Toca para seleccionar y ajusta';

  @override
  String get guide_box3_b =>
      'Toca una caja para ver sus asas. Arrastra para cambiar tamaño o posición; toca una etiqueta para cambiar su clase.';

  @override
  String get guide_box4_t => 'Elegir cajas superpuestas';

  @override
  String get guide_box4_b =>
      'Al tocar donde se solapan las cajas se elige primero la más pequeña. Toca otra vez el mismo sitio para ir pasando por ellas.';

  @override
  String get guide_box5_t => 'Revísalas una a una';

  @override
  String get guide_box5_b =>
      '«Siguiente caja» acerca cada caja por turno: útil para revisar sugerencias de IA o el trabajo de otra persona.';

  @override
  String get guide_zoom_t => 'Acerca para más precisión';

  @override
  String get guide_zoom_bTouch =>
      'Pellizca con dos dedos para acercar y moverte. Mientras dibujas o cambias el tamaño, una lupa muestra lo que hay bajo tu dedo. Mantén pulsado para el menú rápido.';

  @override
  String get guide_zoom_bDesktop =>
      'Desplaza para hacer zoom y arrastra con la rueda pulsada para moverte (pellizca en un trackpad). Clic derecho para el menú rápido.';

  @override
  String get guide_nav_t => 'Al siguiente elemento';

  @override
  String get guide_nav_bTouch =>
      'Usa «Siguiente» abajo. Toca el contador del centro para abrir la lista completa. Todo se guarda solo.';

  @override
  String get guide_nav_bDesktop =>
      'Usa ← → para moverte y N para el siguiente sin etiqueta. Pulsa ? para ver todos los atajos. Todo se guarda solo.';

  @override
  String get guide_poly1_t => 'Haz clic en puntos para contornear';

  @override
  String get guide_poly1_b =>
      'Toca a lo largo del contorno del objeto. Toca de nuevo el primer punto para cerrar la forma.';

  @override
  String get guide_poly2_t => 'Ajusta puntos y formas';

  @override
  String get guide_poly2_b =>
      'Toca una forma para seleccionarla y arrastra un punto para moverlo, o arrastra el interior para mover toda la forma.';

  @override
  String get guide_point1_t => 'Coloca los puntos con nombre en orden';

  @override
  String get guide_point1_b =>
      'Elige un nombre de punto y toca la imagen. Se elige solo el siguiente punto vacío.';

  @override
  String get guide_point2_t => 'Mueve un punto';

  @override
  String get guide_point2_b =>
      'Arrastra un punto colocado para moverlo. Los puntos que no se ven se pueden marcar como ocultos.';

  @override
  String get guide_mask1_t => 'Pinta con el pincel';

  @override
  String get guide_mask1_b =>
      'Elige una clase y pinta sobre el objeto. Usa el borrador si te sales.';

  @override
  String get guide_mask2_t => 'Relleno y trazado de borde';

  @override
  String get guide_mask2_b =>
      'El relleno pinta de una vez la zona similar que tocas. El trazado de borde se ajusta al límite al colocar puntos y rellena el interior.';

  @override
  String get guide_cls1_t => 'Elige una clase';

  @override
  String get guide_cls1_b =>
      'Toca la clase que corresponda y pasas al siguiente elemento (puedes desactivarlo en los ajustes).';

  @override
  String get guide_text1_t => 'Arrastra sobre las palabras';

  @override
  String get guide_text1_b =>
      'Arrastra sobre las palabras del texto y toca una clase.';

  @override
  String get guide_text2_t => 'Edita un fragmento';

  @override
  String get guide_text2_b =>
      'Toca un fragmento marcado para seleccionarlo. Toca otra clase para cambiarlo o elimínalo.';

  @override
  String get guide_series1_t => 'Arrastra un rango en el gráfico';

  @override
  String get guide_series1_b =>
      'Elige una clase y arrastra sobre el gráfico para marcar un rango.';

  @override
  String get guide_series2_t => 'Edita un rango';

  @override
  String get guide_series2_b =>
      'Toca un rango marcado para seleccionarlo. Toca otra clase para cambiarlo o elimínalo.';

  @override
  String get guide_title_project => 'Crear un proyecto';

  @override
  String get guide_title_review => 'Usar la pantalla de revisión';

  @override
  String get guide_title_collab => 'Trabajar en equipo';

  @override
  String get guide_pc1_t => 'Nombre y tipo de etiquetado';

  @override
  String get guide_pc1_b =>
      'Ponle nombre y elige el tipo de tarea. Solo se aceptan datos que encajen con él.';

  @override
  String get guide_pc2_t => 'Añade datos';

  @override
  String get guide_pc2_bTouch =>
      'Usa «Elegir archivos» o «Elegir carpeta». Los ZIP se descomprimen y también puedes pegar una lista de direcciones web. Los datos se quedan en este dispositivo.';

  @override
  String get guide_pc2_bDesktop =>
      'Arrastra archivos, carpetas o ZIP a la ventana, o usa los botones. También puedes pegar una lista de direcciones web. Los datos se quedan en este dispositivo.';

  @override
  String get guide_pc3_t => 'Define las clases (nombres)';

  @override
  String get guide_pc3_b =>
      'Toca las sugerencias de los nombres de archivo para añadirlas y arrastra para ordenarlas. Las nueve primeras usan las teclas 1–9.';

  @override
  String get guide_pc4_t => 'Empieza a etiquetar';

  @override
  String get guide_pc4_b =>
      'Toca «Etiquetar» en la tarjeta del proyecto para empezar. Se guarda solo.';

  @override
  String get guide_rv1_t => 'Visión de conjunto';

  @override
  String get guide_rv1_b =>
      'El resumen muestra cuánto está etiquetado. Usa los filtros para ver solo lo que necesitas.';

  @override
  String get guide_rv2_t => 'Aprobar o marcar';

  @override
  String get guide_rv2_bTouch =>
      'Desliza un elemento a la derecha para aprobarlo y a la izquierda para marcarlo por corregir. Puedes dejar una nota en la marca.';

  @override
  String get guide_rv2_bDesktop =>
      'Muévete con ↑↓, pulsa A para aprobar y F para marcar. Enter abre el elemento para corregirlo al momento.';

  @override
  String get guide_rv3_t => 'Sugerencias de IA';

  @override
  String get guide_rv3_b =>
      'Las etiquetas hechas por IA o importadas de otra herramienta aparecen como «Borrador de IA». Abre cada una y confírmala o corrígela.';

  @override
  String get guide_rv4_t => 'Exportar';

  @override
  String get guide_rv4_b =>
      'Elige un formato para previsualizarlo y descargarlo. Si eliges varios, van juntos en un ZIP.';

  @override
  String get guide_cb1_t => 'Envía un enlace de invitación';

  @override
  String get guide_cb1_b =>
      'Elige un rol y crea un enlace de invitación. Sirve durante 7 días.';

  @override
  String get guide_cb2_t => 'Roles';

  @override
  String get guide_cb2_b =>
      'Editar: puede etiquetar. Revisar: también resuelve desacuerdos. Ver: solo lectura. Cámbialo cuando quieras en la lista de miembros.';

  @override
  String get guide_cb3_t => 'Comparte los datos';

  @override
  String get guide_cb3_b =>
      'El propietario sube los datos a su Google Drive y los miembros los descargan. Quien ya tenga los archivos puede vincularlos directamente.';

  @override
  String get guide_cb4_t => 'Resuelve desacuerdos';

  @override
  String get guide_cb4_b =>
      'Cuando dos personas etiquetan el mismo elemento de forma distinta, pasa a «Pendiente de revisión». El propietario o un revisor elige cuál conservar en la pantalla de revisión.';

  @override
  String get guide_sampleProject => 'Objetos en la vía';

  @override
  String get askAi_title => 'Preguntar a la IA';

  @override
  String get askAi_intro =>
      'Pregunta por este proyecto (avance, clases con pocos ejemplos, qué revisar, calidad del equipo) o por cómo hacer algo en la app.';

  @override
  String get askAi_privacy =>
      'El nombre del proyecto, las clases, los recuentos, los nombres de archivo y las etiquetas se envían desde este dispositivo a Anthropic. Tus archivos de datos no se envían. El uso se cobra a la cuenta de la clave.';

  @override
  String get askAi_hint => 'Escribe una pregunta';

  @override
  String get askAi_send => 'Enviar';

  @override
  String get askAi_new => 'Nueva conversación';

  @override
  String get askAi_thinking => 'Pensando…';

  @override
  String askAi_usingTool(String tool) {
    return 'Revisando $tool…';
  }

  @override
  String askAi_usedTools(String tools) {
    return 'Consultado: $tools';
  }

  @override
  String get askAi_toolStatus => 'el avance';

  @override
  String get askAi_toolProject => 'la configuración del proyecto';

  @override
  String get askAi_toolQuality => 'la calidad del equipo';

  @override
  String get askAi_toolActivity => 'el trabajo reciente';

  @override
  String get askAi_toolItems => 'la lista de elementos';

  @override
  String get askAi_q1 => '¿Cómo va este proyecto y qué debería hacer después?';

  @override
  String get askAi_q2 => '¿Hay clases con pocos ejemplos?';

  @override
  String get askAi_q3 => '¿Qué debería revisar primero?';

  @override
  String get askAi_q4 => '¿Qué tal la calidad de las etiquetas del equipo?';

  @override
  String get askAi_truncated => 'La respuesta se cortó porque era larga.';

  @override
  String get askAi_keyNeeded =>
      'Para preguntar a la IA, añade tu clave de API de Anthropic.';

  @override
  String get askAi_saveKey => 'Guardar clave';

  @override
  String get askAi_errorAuth => 'La clave de API fue rechazada. Revísala.';

  @override
  String get askAi_errorNetwork =>
      'No se pudo conectar con Anthropic. Revisa tu conexión a internet.';

  @override
  String get askAi_errorBusy =>
      'Anthropic está ocupado. Inténtalo de nuevo en un momento.';

  @override
  String get askAi_errorRefusal =>
      'Claude no respondió a esta pregunta. Prueba a preguntarlo de otra forma.';

  @override
  String askAi_error(String error) {
    return 'Sin respuesta: $error';
  }

  @override
  String get driveAuto_switch => 'Copia automática';

  @override
  String get driveAuto_switchHint =>
      'Los archivos nuevos se suben a Drive mientras está conectado. En otros dispositivos se ofrece descargar lo que falta.';

  @override
  String driveAuto_uploading(int done, int total) {
    return 'Subiendo a Drive $done/$total';
  }

  @override
  String driveAuto_downloading(int done, int total) {
    return 'Descargando de Drive $done/$total';
  }

  @override
  String get driveAuto_failed => 'Falló la sincronización con Drive.';

  @override
  String driveAuto_missingHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faltan $count archivos en este dispositivo.',
      one: 'Falta 1 archivo en este dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_download => 'Descargar de Drive';

  @override
  String driveAuto_notUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos aún no están en Drive.',
      one: '1 archivo aún no está en Drive.',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_connectUpload => 'Conectar y subir';

  @override
  String get myPage_title => 'Mi página';

  @override
  String get myPage_work => 'Mi trabajo';

  @override
  String get myPage_noWork =>
      'Aún no hay trabajo registrado en este dispositivo.';

  @override
  String get myPage_last7 => 'últimos 7 días';

  @override
  String get myPage_last30 => 'últimos 30 días';

  @override
  String get myPage_activeDays => 'días con trabajo (30 días)';

  @override
  String myPage_breakdown(int labels, int reviews, int ai) {
    return 'Últimos 30 días: etiquetas $labels, revisiones $reviews, IA y agente $ai';
  }

  @override
  String myPage_lastWork(String when) {
    return 'Último trabajo $when';
  }

  @override
  String get myPage_workHint =>
      'Se cuenta con el historial de trabajo guardado en este dispositivo.';

  @override
  String get myPage_twoWeeksAgo => 'Hace 2 semanas';

  @override
  String get myPage_today => 'Hoy';

  @override
  String myPage_projects(int count) {
    return 'Mis proyectos ($count)';
  }

  @override
  String get myPage_noProjects => 'Aún no hay proyectos.';

  @override
  String myPage_progress(int done, int total) {
    return 'Etiquetados $done/$total';
  }

  @override
  String get myPage_personal => 'Personal';

  @override
  String get myPage_shared => 'Compartido';

  @override
  String myPage_myWork(int count) {
    return 'mi trabajo $count (30 días)';
  }

  @override
  String get myPage_device => 'Este dispositivo';

  @override
  String myPage_deviceCounts(int projects, int items) {
    return '$projects proyectos, $items elementos';
  }

  @override
  String myPage_storage(String used, String quota) {
    return '$used usados de $quota disponibles en este navegador';
  }

  @override
  String get myPage_persisted =>
      'El navegador conserva estos datos aunque falte espacio.';

  @override
  String get myPage_notPersisted =>
      'El navegador puede borrar estos datos si falta espacio. Activa la sincronización en la nube para guardar una copia.';

  @override
  String get myPage_deviceHint =>
      'Los archivos de datos (imágenes, texto, etc.) solo están en este dispositivo salvo que los guardes en Google Drive.';

  @override
  String get myPage_persist => 'Pedir al navegador que conserve los datos';

  @override
  String get myPage_persistDenied =>
      'El navegador no lo permitió esta vez. Lo decide según la frecuencia de uso del sitio.';

  @override
  String get clearDevice_title => 'Vaciar este dispositivo';

  @override
  String get clearDevice_confirm =>
      'Primero se suben todos los cambios; luego se borran los proyectos, etiquetas y archivos de datos de este dispositivo y se vuelven a descargar proyectos y etiquetas de la nube. Los archivos de datos sin copia en Google Drive tendrán que elegirse de nuevo.';

  @override
  String get clearDevice_action => 'Vaciar';

  @override
  String get clearDevice_done =>
      'Se vació este dispositivo y se volvieron a descargar tus proyectos.';

  @override
  String get clearDevice_failed =>
      'No se pudieron subir los cambios, así que no se borró nada.';

  @override
  String get clearDevice_hint =>
      'Libera espacio. Los proyectos y etiquetas vuelven desde la nube.';

  @override
  String get askAi_toolHowTo => 'guía de uso';

  @override
  String get askAi_q5 => '¿Cómo exporto este proyecto a YOLO?';

  @override
  String get feedback_menu => 'Enviar opinión o solicitud';

  @override
  String get feedback_title => 'Opiniones y solicitudes';

  @override
  String get feedback_intro =>
      'Cuéntanos qué necesitas o qué te resultó incómodo. El desarrollador lee todos los mensajes.';

  @override
  String get feedback_kindFeature => 'Función';

  @override
  String get feedback_kindProblem => 'Problema';

  @override
  String get feedback_kindOther => 'Otro';

  @override
  String get feedback_hint =>
      '¿Qué te ayudaría? Por ejemplo: \"Quiero guardar los archivos de datos en Google Drive desde la app de escritorio.\"';

  @override
  String get feedback_privacy =>
      'Se envía con el correo de tu cuenta para poder responderte, el tipo de dispositivo y el idioma de la app. Otros usuarios no lo ven.';

  @override
  String get feedback_send => 'Enviar';

  @override
  String get feedback_sent => '¡Gracias! Se envió tu mensaje.';

  @override
  String get feedback_failed =>
      'No se pudo enviar. Revisa la conexión e inténtalo de nuevo.';

  @override
  String get feedback_signInNeeded =>
      'Inicia sesión para enviar un mensaje desde la app y que podamos responderte.';

  @override
  String get feedback_github => 'Publicar en GitHub';

  @override
  String get feedback_githubPublic =>
      'Las issues de GitHub son públicas: no incluyas datos personales ni tus datos.';

  @override
  String get feedback_none => 'Aún no hay mensajes.';

  @override
  String get feedback_adminSection => 'Opiniones y solicitudes';

  @override
  String get feedback_wantDesktopDrive =>
      'También lo quiero en la app de escritorio';

  @override
  String get feedback_desktopDriveText =>
      'Me gustaría guardar los archivos de datos en Google Drive desde la app de escritorio.';

  @override
  String askAi_actApprove(Object count) {
    return 'Marcar $count elementos como aprobados';
  }

  @override
  String askAi_actNeedsFix(Object count) {
    return 'Devolver $count elementos como «necesita corrección»';
  }

  @override
  String askAi_actClear(Object count) {
    return 'Quitar las marcas de revisión de $count elementos';
  }

  @override
  String askAi_actOpen(Object name) {
    return 'Abrir en la pantalla de etiquetado: $name';
  }

  @override
  String get askAi_actAutoLabel =>
      'Abrir el etiquetado automático con IA para los elementos sin etiqueta';

  @override
  String askAi_actNote(Object note) {
    return 'Nota: $note';
  }

  @override
  String askAi_actMore(Object count) {
    return 'y $count más';
  }

  @override
  String askAi_actSkipped(Object count) {
    return 'Se dejaron fuera $count elementos (no existen, aún sin etiqueta o ya marcados).';
  }

  @override
  String get askAi_actRun => 'Ejecutar';

  @override
  String get askAi_actOpenButton => 'Abrir';

  @override
  String get askAi_actDismiss => 'Ahora no';

  @override
  String get askAi_actDone => 'Hecho.';

  @override
  String get askAi_actDismissed => 'No se ejecutó.';

  @override
  String get askAi_actFailed =>
      'No se pudo ejecutar. Inténtalo desde la página Revisión y estadísticas.';

  @override
  String get askAi_toolPropose => 'sugerencia';

  @override
  String get projectTile_askAiHint => 'Pregunta por avance, calidad y uso';

  @override
  String get feedback_respond => 'Estado y respuesta';

  @override
  String get feedback_delete => 'Eliminar';

  @override
  String get feedback_statusReceived => 'Recibido';

  @override
  String get feedback_statusReviewing => 'En revisión';

  @override
  String get feedback_statusPlanned => 'Planeado';

  @override
  String get feedback_statusDone => 'Hecho';

  @override
  String get feedback_statusDeclined => 'No previsto';

  @override
  String get feedback_replyHint =>
      'Una respuesta breve que verá quien lo envió (opcional)';

  @override
  String get feedback_replyVisible =>
      'La respuesta aparece en Mi página de quien lo envió. Tu correo no se muestra.';

  @override
  String get feedback_replySave => 'Guardar';

  @override
  String get feedback_requestThis => 'Necesito esto';

  @override
  String get feedback_mineTitle => 'Mis comentarios';

  @override
  String get feedback_mineSend => 'Enviar comentarios';

  @override
  String get feedback_mineEmpty =>
      'Aún no has enviado comentarios. Cuéntanos qué te incomoda o qué necesitas.';

  @override
  String get feedback_mineIntro => 'Lo que enviaste y en qué estado está.';

  @override
  String feedback_mineReply(Object reply) {
    return 'Respuesta: $reply';
  }

  @override
  String get feedback_wantFormat => 'Quiero otros tipos de archivo';

  @override
  String feedback_dataFormatText(Object kind) {
    return 'Me gustaría añadir estos archivos en $kind: ';
  }

  @override
  String get feedback_noFormat => '¿No ves tu formato?';

  @override
  String get feedback_exportFormatText =>
      'Me gustaría exportar en este formato: ';

  @override
  String get feedback_importFormatText =>
      'Me gustaría importar predicciones en este formato: ';

  @override
  String get feedback_wantMode => '¿No ves el etiquetado que necesitas?';

  @override
  String get feedback_labelingModeText =>
      'Me gustaría hacer este tipo de etiquetado: ';

  @override
  String get askAi_actRequest => 'Enviar una solicitud de función';

  @override
  String get feedback_wait =>
      'Espera un momento antes de volver a enviar (una vez por minuto).';

  @override
  String get feedback_duplicate => 'Ya tenemos este comentario. ¡Gracias!';

  @override
  String get feedback_guestNote =>
      'Puedes enviarlo sin iniciar sesión. Las respuestas aparecen en «Mis comentarios» de Mi página en este dispositivo.';

  @override
  String get feedback_report => 'Informar';

  @override
  String feedback_errorText(Object message) {
    return 'Esto falló: $message';
  }

  @override
  String agentProposal_title(Object count) {
    return 'Sugerencias del agente ($count pendientes)';
  }

  @override
  String timeSpan_formatColumn(String column, int total) {
    return 'Se usa la columna $column de $total';
  }

  @override
  String timeSpan_columnNth(int n) {
    return 'n.º $n';
  }

  @override
  String get timeSpan_formatIndex => 'se omitió una columna de tiempo o índice';

  @override
  String timeSpan_formatSkipped(int count) {
    return 'se omitieron $count celdas vacías o no numéricas';
  }

  @override
  String timeSpan_formatRagged(int count) {
    return '$count filas tienen otro número de celdas';
  }

  @override
  String get nav_guide => 'Guía';

  @override
  String get nav_feedback => 'Opinión';

  @override
  String get nav_admin => 'Operador';

  @override
  String get nav_label => 'Menú principal';

  @override
  String get projectTile_notStarted => 'Sin empezar';

  @override
  String projectTile_members(int count) {
    return '$count miembros';
  }

  @override
  String get nav_agent => 'Agente PC';

  @override
  String get projectList_newMenu => 'Más formas de añadir';

  @override
  String get projectList_createNew => 'Crear nuevo';

  @override
  String get nav_todo => 'Pendientes';

  @override
  String get nav_activity => 'Actividad';

  @override
  String get todo_attention => 'Requiere atención';

  @override
  String get todo_continue => 'Continuar donde lo dejaste';

  @override
  String todo_conflicts(int count) {
    return '$count conflictos de etiquetas';
  }

  @override
  String todo_warnings(int count) {
    return '$count elementos con advertencias';
  }

  @override
  String get todo_setup => 'Termina de configurar la colaboración';

  @override
  String get todo_empty => 'No hay nada pendiente.';

  @override
  String get todo_emptyHint =>
      'Los proyectos que empieces a etiquetar aparecerán aquí para continuar.';

  @override
  String get activityFeed_hint => 'Trabajo reciente en todos los proyectos';

  @override
  String todo_remaining(int count) {
    return 'Quedan $count';
  }

  @override
  String get todo_resume => 'Continuar';

  @override
  String get todo_recent => 'Actividad reciente';

  @override
  String get todo_seeAll => 'Ver todo';

  @override
  String get todo_allClear => 'Nada que revisar.';

  @override
  String get todo_noContinue =>
      'Aquí aparecerán los proyectos que empieces a etiquetar.';

  @override
  String get todo_goProjects => 'Ir a proyectos';

  @override
  String get nav_models => 'Modelos';

  @override
  String get hub_title => 'Modelos de IA';

  @override
  String get hub_intro =>
      'Conecta una IA que te ayude a etiquetar y aplícala a un proyecto.';

  @override
  String get hub_connected => 'IA conectada';

  @override
  String get hub_claudeTitle => 'Claude (Anthropic API)';

  @override
  String get hub_claudeDesc =>
      'Mira imágenes y texto y sugiere etiquetas. Se llama desde este dispositivo con tu propia clave de API.';

  @override
  String get hub_keySet => 'Añadir clave';

  @override
  String get hub_keyChange => 'Cambiar clave';

  @override
  String get hub_agentTitle => 'Agente de PC (MCP)';

  @override
  String get hub_agentDesc =>
      'Deja que un agente que ya usas (Claude Desktop, Cursor y más) vea tus datos y sugiera etiquetas.';

  @override
  String get hub_agentOpen => 'Ajustes de conexión';

  @override
  String get hub_importTitle => 'Predicciones de tu modelo';

  @override
  String get hub_importDesc =>
      'Importa resultados de un modelo que ejecutaste (COCO, YOLO, JSON y más) y revísalos en la pantalla de revisión.';

  @override
  String get hub_pickProject => 'Elegir proyecto';

  @override
  String get hub_apply => 'Aplicar a un proyecto';

  @override
  String get hub_importPredictions => 'Importar predicciones';

  @override
  String get hub_unsupportedMode =>
      'Este tipo aún no admite etiquetado automático con IA';

  @override
  String get hub_noProjects => 'Crea un proyecto para aplicar IA aquí.';

  @override
  String get hub_statusReady => 'Listo';

  @override
  String get hub_statusNeedsKey => 'Falta la clave';

  @override
  String get hub_statusOff => 'Sin conectar';

  @override
  String get hub_statusUnsupported => 'Solo en ordenador';

  @override
  String get local_title => 'Modelos abiertos';

  @override
  String get local_intro =>
      'Modelos Apache/MIT que se descargan en este navegador. Tus archivos no salen del dispositivo.';

  @override
  String get local_runsHere =>
      'Se ejecuta en este dispositivo y no envía tus archivos a ningún sitio. La primera vez tarda en descargar el modelo.';

  @override
  String get local_taskClassify => 'Clasificación';

  @override
  String get local_taskDetect => 'Cajas';

  @override
  String get local_taskCoco => 'Cajas, 80 objetos';

  @override
  String get local_descClassify =>
      'Clasifica imágenes solo con los nombres de clase, sin entrenar.';

  @override
  String get local_descDetect =>
      'Busca objetos por nombre de clase y dibuja cajas.';

  @override
  String get local_descCoco =>
      'Busca 80 objetos comunes (person, car, dog…). Usa nombres de clase en inglés.';

  @override
  String local_sizeApprox(int mb) {
    return 'Unos $mb MB';
  }

  @override
  String local_size(int mb) {
    return '$mb MB';
  }

  @override
  String get local_download => 'Descargar';

  @override
  String get local_remove => 'Eliminar';

  @override
  String local_downloading(int pct) {
    return 'Descargando $pct %';
  }

  @override
  String get local_ready => 'Descargado';

  @override
  String get local_failed => 'Error de descarga';

  @override
  String get local_webOnly => 'Disponible en la app web (Chrome, Edge).';

  @override
  String get local_desktopHint =>
      'Deja que la IA etiquete allí primero; las etiquetas se sincronizan con esta app y tu móvil, y la copia en Drive trae también los archivos.';

  @override
  String get segmentation_toolSmart => 'Selección IA';

  @override
  String get segmentation_smartHint =>
      'Toca un objeto y la IA pinta su región. Añade puntos para afinarla.';

  @override
  String segmentation_smartModel(String model) {
    return '$model (CPU)';
  }

  @override
  String get segmentation_smartBusy => 'Buscando el área…';

  @override
  String segmentation_smartFailed(String error) {
    return 'Falló la selección IA: $error';
  }

  @override
  String get local_taskSegment => 'Región';

  @override
  String get local_descSegment =>
      'Para la herramienta Selección IA: toca un objeto para obtener su región.';

  @override
  String get segmentation_smartAdd => 'Añadir';

  @override
  String get segmentation_smartSubtract => 'Quitar';

  @override
  String segmentation_smartPoints(int count) {
    return '$count puntos';
  }

  @override
  String get segmentation_smartDone => 'Listo';

  @override
  String get segmentation_smartCancel => 'Cancelar';

  @override
  String segmentation_smartModelGpu(String model) {
    return '$model (GPU)';
  }

  @override
  String get shortcut_smartSubtract => 'Selección IA: quitar una parte';

  @override
  String get key_click => 'clic';

  @override
  String get local_gpuTitle => 'Aceleración por GPU (WebGPU)';

  @override
  String get local_gpuDesc =>
      'Más rápido, pero las descargas son unas 4 veces mayores. Si falla, usa la CPU.';

  @override
  String get local_gpuUnavailable =>
      'Este navegador no es compatible; se usa la CPU.';

  @override
  String get local_gpuPhone => 'Desactivado por defecto en teléfonos.';

  @override
  String get local_deviceTitle => 'Este dispositivo:';

  @override
  String local_deviceGpu(String name) {
    return 'GPU $name';
  }

  @override
  String local_deviceMemory(String gb) {
    return '$gb GB de memoria';
  }

  @override
  String local_deviceFree(String size) {
    return '$size libres';
  }

  @override
  String get local_fitOk => 'Debería funcionar aquí';

  @override
  String get local_fitHard => 'Probablemente muy pesado aquí';

  @override
  String get local_whyNoSpace => 'Falta espacio';

  @override
  String get local_whyLowSpace => 'Poco espacio';

  @override
  String get local_whyLowMemory => 'Puede faltar memoria';

  @override
  String get local_whyPhone => 'Puede pesar en un móvil';

  @override
  String get local_whySlowCpu => 'Puede ir lento sin GPU';

  @override
  String get local_test => 'Probar';

  @override
  String get local_testRunning => 'Probando…';

  @override
  String local_testOk(String sec, String device) {
    return 'Prueba superada, $sec s, $device';
  }

  @override
  String local_testFailed(String error) {
    return 'La prueba falló: $error';
  }

  @override
  String get projectList_statToday => 'etiquetados hoy';

  @override
  String get projectList_statAttention => 'por revisar';

  @override
  String todo_todayDone(int count) {
    return '$count etiquetados hoy';
  }

  @override
  String todo_moreActive(int count) {
    return '$count más en curso';
  }

  @override
  String get local_groupClassify => 'Clasificar cada elemento';

  @override
  String get local_groupBox => 'Cajas';

  @override
  String get local_groupRegion => 'Pintar zonas y polígonos';

  @override
  String local_groupFits(int count) {
    return 'Sirve para $count de tus proyectos';
  }

  @override
  String get local_groupNoFit => 'Aún no hay proyectos que encajen';

  @override
  String get local_recommended => 'Recomendado';

  @override
  String hub_lastUse(String project, int count, String when) {
    return 'Último uso: $project, $count sugerencias, $when';
  }

  @override
  String get configPage_defaultName => 'Proyecto nuevo';

  @override
  String configPage_classExamples(String examples) {
    return 'p. ej. $examples';
  }

  @override
  String get configPage_useExamples => 'Usar estos ejemplos';

  @override
  String get configPage_needClass =>
      'Añade al menos una clase para crear el proyecto.';

  @override
  String get configPage_noDataTitle => '¿Continuar sin datos?';

  @override
  String get configPage_noDataBody =>
      'Aún no hay archivos para etiquetar. Puedes añadirlos luego en los ajustes del proyecto.';

  @override
  String get configPage_addDataNow => 'Añadir datos';

  @override
  String get configPage_skipData => 'Añadir luego';

  @override
  String get projectTile_addData => 'Añadir datos';

  @override
  String get projectTile_noData => 'Sin datos';

  @override
  String get projectList_trySample => 'Probar un ejemplo';

  @override
  String get projectList_trySampleHint =>
      '9 imágenes de figuras, un minuto más o menos. Luego puedes borrarlo.';

  @override
  String get sample_name => 'Ejemplo: figuras';

  @override
  String get sample_circle => 'círculo';

  @override
  String get sample_square => 'cuadrado';

  @override
  String get sample_triangle => 'triángulo';

  @override
  String get review_changedSinceApproval =>
      'La etiqueta cambió después de aprobarse. Revísala de nuevo.';

  @override
  String get review_changedShort => 'Cambió tras aprobar';

  @override
  String projectTile_approved(int approved) {
    return 'Aprobados $approved';
  }

  @override
  String projectTile_changed(int count) {
    return '$count cambiados tras aprobar';
  }

  @override
  String projectList_statApproved(int percent) {
    return 'aprobado ($percent%)';
  }

  @override
  String get submit_action => 'Enviar';

  @override
  String get submit_title => 'Enviar a revisión';

  @override
  String get submit_hint =>
      'Los revisores solo ven lo que envías. Si editas una etiqueta después de enviarla, vuelve a enviarla.';

  @override
  String get submit_selectAll => 'Seleccionar todo';

  @override
  String submit_button(int count) {
    return 'Enviar $count';
  }

  @override
  String get submit_none => 'No hay nada nuevo que enviar';

  @override
  String submit_done(int count) {
    return 'Enviados: $count';
  }

  @override
  String get submit_failed =>
      'No se pudo enviar. Revisa la conexión e inténtalo de nuevo.';

  @override
  String get submit_warning => 'Con problemas';

  @override
  String get submit_resubmit => 'Editado tras enviar';

  @override
  String get submit_submitted => 'Enviado';

  @override
  String get submit_withdraw => 'Retirar';

  @override
  String get submit_current => 'Enviar este elemento';

  @override
  String get review_submitted => 'Enviados';

  @override
  String review_submittedBy(String name) {
    return 'Enviado por $name';
  }

  @override
  String get labeling_export => 'Exportar';

  @override
  String get projectTile_continue => 'Continuar';

  @override
  String get activity_trendSoon =>
      'La línea de tendencia aparece tras dos días de registros.';

  @override
  String get common_undo => 'Deshacer';

  @override
  String review_approvedOne(String name) {
    return 'Aprobado: $name';
  }

  @override
  String review_approvedMany(int count) {
    return '$count elementos aprobados';
  }

  @override
  String get review_viewList => 'Lista';

  @override
  String get review_viewGrid => 'Cuadrícula';

  @override
  String get review_viewByClass => 'Por clase';

  @override
  String get review_previewEmpty =>
      'Elige un elemento para verlo aquí en grande';

  @override
  String get review_openInLabeling => 'Abrir en etiquetado';

  @override
  String get review_noPreview =>
      'Este elemento no tiene imagen. Ábrelo en etiquetado para ver los datos.';

  @override
  String review_position(int index, int total) {
    return '$index de $total';
  }

  @override
  String get dispute_compare => 'Superponer';

  @override
  String get dispute_compareHint =>
      'Cada persona en un color. Toca un nombre para mostrarlo u ocultarlo.';

  @override
  String projectTile_submitted(int count) {
    return '$count enviados';
  }

  @override
  String get projectTile_submittedTip =>
      'Etiquetas enviadas a revisión que nadie ha aprobado aún';

  @override
  String get common_save => 'Guardar';

  @override
  String get review_noteTitle => 'Nota de corrección';

  @override
  String get review_noteDelete => 'Borrar nota';

  @override
  String get review_reasonClass => 'Clase incorrecta';

  @override
  String get review_reasonBounds => 'Bordes imprecisos';

  @override
  String get review_reasonMissing => 'Falta una marca';

  @override
  String get review_reasonExtra => 'Marca de más';

  @override
  String get review_reasonUnclear => 'Difícil de decidir';

  @override
  String get review_notePeek => 'Nota';

  @override
  String get local_fitNote =>
      'Estimación según lo que el navegador informa (memoria, espacio). Para asegurarte, usa Probar.';

  @override
  String get review_addNote => 'Añadir nota';

  @override
  String get review_editNote => 'Editar nota';

  @override
  String get firstSteps_title => 'Primeros pasos';

  @override
  String get firstSteps_body =>
      'Prueba estos cuatro pasos una vez y conocerás todo el flujo.';

  @override
  String get firstSteps_create => 'Crear un proyecto';

  @override
  String get firstSteps_label => 'Etiquetar';

  @override
  String get firstSteps_review => 'Revisar etiquetas';

  @override
  String get firstSteps_export => 'Exportar';

  @override
  String get firstSteps_go => 'Probar';

  @override
  String get firstSteps_allDone =>
      'Ya probaste todos los pasos. Empieza con tus propios datos.';

  @override
  String get firstSteps_showOnList => 'Mostrar en la lista de proyectos';

  @override
  String get tip_review =>
      'Aquí apruebas etiquetas o marcas las que hay que corregir. ¿Primera vez? Mira primero cómo funciona.';

  @override
  String get tip_project =>
      'Añade los datos y los nombres (clases) que les pondrás, y podrás etiquetar. ¿Primer proyecto? Mira primero cómo funciona.';

  @override
  String get firstSteps_createHint => 'Junta tus datos y los nombres';

  @override
  String get firstSteps_labelHint =>
      'Elige el nombre correcto para cada elemento';

  @override
  String get firstSteps_reviewHint =>
      'Aprueba las correctas y marca las incorrectas';

  @override
  String get firstSteps_exportHint =>
      'Descarga archivos para entrenar (COCO, YOLO…)';

  @override
  String get projectList_orOwnData => 'O empieza con tus propios datos';

  @override
  String get data_pickFolder => 'Elegir carpeta';

  @override
  String get data_pickFiles => 'Elegir archivos';

  @override
  String get data_moreSources => 'Desde otro sitio';

  @override
  String get data_dropTitle => 'Arrastra aquí una carpeta o archivos';

  @override
  String get data_addTitle => 'Añade los datos que vas a etiquetar';

  @override
  String get data_sourceBodyFolder =>
      'Las carpetas se leen donde están, sin copiarlas. Los archivos que elijas se guardan en este navegador. También vale un ZIP.';

  @override
  String get data_sourceBodyFiles =>
      'Los archivos que elijas se guardan en este navegador. También vale un ZIP.';

  @override
  String get data_dropMore =>
      'Para añadir más, arrástralos a cualquier parte de esta pantalla.';

  @override
  String data_classesFoundFolders(int count) {
    return 'Encontramos $count posibles clases en los nombres de carpeta.';
  }

  @override
  String data_classesFoundFiles(int count) {
    return 'Encontramos $count posibles clases en los nombres de archivo.';
  }

  @override
  String data_classesAdded(int count) {
    return 'Ya pusimos $count clases a partir de los nombres. Puedes cambiarlas en el siguiente paso.';
  }

  @override
  String get data_useAsClasses => 'Usar como clases';

  @override
  String quick_ready(int count, int classes) {
    return 'Añadimos $count elementos y $classes clases sacadas de los nombres de carpeta. Revísalas y pulsa Crear. El nombre y el tipo de etiquetado se cambian en el paso 1.';
  }

  @override
  String quick_readyNoClass(int count) {
    return 'Añadimos $count elementos. Define las clases (los nombres que pondrás) y pulsa Crear.';
  }

  @override
  String get projectList_quickFolder => 'Empezar con una carpeta';

  @override
  String get projectList_quickFiles => 'Empezar con archivos';

  @override
  String get projectList_quickHint =>
      'El nombre de la carpeta será el del proyecto y las subcarpetas serán las clases. También puedes arrastrar una carpeta a esta pantalla.';

  @override
  String get projectList_dropToStart => 'Suelta para empezar un proyecto nuevo';

  @override
  String get class_rename => 'Cambiar nombre de la clase';

  @override
  String class_renamedLabels(int count) {
    return 'También se cambió en $count etiquetas.';
  }

  @override
  String class_deleteTitle(String name) {
    return '¿Eliminar la clase \"$name\"?';
  }

  @override
  String class_deleteInUse(int count) {
    return '$count etiquetas usan esta clase. Se conservan, pero con un nombre que ya no está en la lista. Si solo quieres cambiar el nombre, usa Cambiar nombre.';
  }

  @override
  String data_showFiles(int count) {
    return 'Ver archivos ($count)';
  }

  @override
  String get ai_examplesTitle => 'Aprender de etiquetas humanas';

  @override
  String ai_examplesOn(int count) {
    return 'Envía $count etiquetas hechas por personas como ejemplos, para que la IA siga los criterios de este proyecto. Cada solicitud es más grande, pero los ejemplos se guardan en caché desde el segundo elemento.';
  }

  @override
  String ai_examplesLocal(int count) {
    return 'Usa $count etiquetas hechas por personas para aprender cómo se ve cada clase en este proyecto.';
  }

  @override
  String get ai_examplesNone =>
      'Todavía no hay etiquetas hechas o aprobadas por personas. Cuando etiquetes algunos elementos, la IA podrá usarlos como ejemplos.';

  @override
  String get ai_examplesNeedAll =>
      'Para usar ejemplos con este modelo, etiqueta al menos un elemento de cada clase.';

  @override
  String ai_checkButton(int count) {
    return 'Probar primero con $count etiquetas humanas';
  }

  @override
  String get ai_checkHint =>
      'Ejecuta la IA sobre etiquetas que no se usan como ejemplos y compara. No se guarda nada.';

  @override
  String get ai_checkRunning => 'Comparando con etiquetas humanas';

  @override
  String ai_checkResult(int agreed, int total) {
    return 'Coincidió con $agreed de $total etiquetas humanas.';
  }

  @override
  String ai_checkFailed(int count) {
    return '$count no se pudieron comprobar.';
  }

  @override
  String ai_examplesThreshold(int count) {
    return 'Ejecuta el modelo en $count elementos etiquetados por personas y ajusta, para cada clase, la puntuación mínima para conservar una caja.';
  }

  @override
  String ai_scopeAiDrafts(int count) {
    return 'Rehacer borradores de IA sin revisar ($count)';
  }

  @override
  String get ai_scopeAllHint =>
      'Reemplaza las etiquetas que las personas hicieron o corrigieron.';

  @override
  String get ai_overwriteTitle => '¿Reemplazar etiquetas humanas?';

  @override
  String ai_overwriteBody(int count) {
    return '$count etiquetas hechas o corregidas por personas se reemplazarán por respuestas de la IA. Después podrás deshacer esta ejecución.';
  }

  @override
  String get ai_overwriteConfirm => 'Reemplazar';

  @override
  String get ai_undo => 'Deshacer esta ejecución de IA';

  @override
  String ai_undone(int count) {
    return 'Se restauraron $count elementos a como estaban antes de la IA.';
  }

  @override
  String ai_undoKept(int count) {
    return '$count se dejaron como están porque alguien los cambió o aprobó después.';
  }

  @override
  String get labeling_aiDraftBodyWorker =>
      'Si es correcto, déjalo; si no, corrígelo. Un revisor lo aprueba cuando lo envíes.';

  @override
  String get labeling_aiNext => 'Siguiente';

  @override
  String get ai_reviewNow => 'Revisar ahora';

  @override
  String get review_discardDrafts => 'Descartar borradores de IA visibles';

  @override
  String review_discardDraftsConfirm(int count) {
    return '¿Borrar las etiquetas de $count borradores de IA que nadie ha cambiado? Se conservan los que alguien corrigió.';
  }

  @override
  String get review_discard => 'Descartar';

  @override
  String review_discarded(int count) {
    return 'Se descartaron $count borradores de IA.';
  }

  @override
  String get submit_aiDraft => 'Borrador de IA sin revisar';

  @override
  String get stage_empty => 'Vacío';

  @override
  String get stage_aiDraft => 'Borrador de IA';

  @override
  String get stage_labeled => 'Etiquetado';

  @override
  String get stage_submitted => 'Enviado';

  @override
  String get stage_needsFix => 'Necesita corrección';

  @override
  String get stage_approved => 'Aprobado';

  @override
  String get stage_changed => 'Cambiado tras aprobar';

  @override
  String get labeling_changedTitle =>
      'Esta etiqueta cambió después de aprobarse';

  @override
  String get labeling_changedBody =>
      'Si lo dejas así, un revisor lo volverá a comprobar.';

  @override
  String get review_sortLowConfidence => 'Menos confianza primero';

  @override
  String review_confidence(int percent) {
    return 'Confianza $percent %';
  }

  @override
  String get review_noScore => 'Sin puntuación';

  @override
  String get labeling_needsFixTitle => 'El revisor pidió una corrección';

  @override
  String get labeling_needsFixBody =>
      'Corrige la etiqueta y el revisor la volverá a comprobar.';

  @override
  String get labeling_needsFixSubmit =>
      'Corrige la etiqueta y vuelve a enviarla a revisión.';

  @override
  String get labeling_fixedTitle => 'Corregido, a la espera del revisor';

  @override
  String get labeling_fixedBody => 'Termina cuando el revisor lo apruebe.';

  @override
  String get labeling_fixedSubmit =>
      'Vuelve a enviarlo para que el revisor pueda aprobarlo.';

  @override
  String get review_fixedSinceFlag => 'Corregido tras la petición';

  @override
  String export_unreviewedWarn(int ai, int fix) {
    return 'Se incluirán $ai borradores de IA sin revisar y $fix elementos que necesitan corrección.';
  }

  @override
  String get cycle_review => 'Revisión';

  @override
  String get cycle_byHand => 'Etiquetar a mano';

  @override
  String get cycle_fixAgain => 'Corregir y reenviar';

  @override
  String get cycle_changed => 'Si cambia tras aprobar, se revisa otra vez';

  @override
  String get guide_cycle_t => 'Del etiquetado a la aprobación';

  @override
  String get guide_cycle_b =>
      'Lo que vuelve para corregir pasa otra vez a revisión. Si cambias algo aprobado, se revisa de nuevo.';

  @override
  String get firstSteps_cycle => 'Ver el flujo';

  @override
  String get flow_kind => 'Nombre y tipo';

  @override
  String get flow_data => 'Datos';

  @override
  String get flow_classes => 'Clases';

  @override
  String get flow_labeling => 'Etiquetado';

  @override
  String get flow_suggest => 'Ideas de los nombres';

  @override
  String get flow_invite => 'Enlace de invitación';

  @override
  String get flow_submit => 'Enviar';

  @override
  String get flow_readOnly => 'Solo lectura';

  @override
  String get flow_agent => 'Agente de PC';

  @override
  String get flow_import => 'Importar predicciones';

  @override
  String get flow_examples => 'Ejemplos humanos';

  @override
  String get flow_checkFix => 'Revisar o corregir';

  @override
  String get guide_pc0_t => 'El proyecto de un vistazo';

  @override
  String get guide_pc0_b =>
      'Créalo, etiqueta, revisa y exporta. Si añades los datos primero, los nombres de archivo sugieren clases.';

  @override
  String get guide_cb0_t => 'Trabajo en equipo de un vistazo';

  @override
  String get guide_cb0_b =>
      'El propietario invita con un enlace. Quien revisa aprueba lo que envían los editores o lo devuelve.';

  @override
  String get guide_ai0_t => 'Borradores de IA de un vistazo';

  @override
  String get guide_ai0_b =>
      'Lo ejecutes como lo ejecutes, el resultado llega como borrador de IA. Al revisarlo o corregirlo se vuelve etiqueta. Unas pocas etiquetas humanas como ejemplo ayudan a acertar.';

  @override
  String get guide_title_ai => 'Cómo usar los borradores de IA';
}
