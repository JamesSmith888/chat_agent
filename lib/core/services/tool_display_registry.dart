import 'package:flutter/material.dart';

/// How a tool call should be rendered in the chat UI.
///
/// The rendering strategy is driven by user-perceived value:
/// - [prominent]: user-facing actions (web search, image generation, code
///   execution, device control) that deserve a full card with expand/collapse.
/// - [compact]: routine internal operations (draft read/write, plan management,
///   memory, file listing) shown as a minimal inline indicator.
/// - [hidden]: reserved for future use — tools that should not surface at all.
enum ToolDisplayMode { prominent, compact, hidden }

/// Display metadata for a single tool, resolved by [getToolDisplay].
class ToolDisplayInfo {
  const ToolDisplayInfo({
    required this.labelZh,
    required this.labelEn,
    required this.icon,
    required this.mode,
  });

  /// Human-readable label in Chinese.
  final String labelZh;

  /// Human-readable label in English.
  final String labelEn;

  /// Semantic icon representing this tool's category.
  final IconData icon;

  /// Rendering tier.
  final ToolDisplayMode mode;
}

/// Resolve the display info for a given raw [toolName] from the Python agent.
///
/// Returns a [ToolDisplayInfo] from the built-in registry, or a fallback entry
/// for unknown tools (e.g. MCP servers, user skills not yet registered here).
/// The fallback uses [ToolDisplayMode.compact] so new tools added server-side
/// never crash or fully hide on older clients.
ToolDisplayInfo getToolDisplay(String toolName) {
  return _registry[toolName] ?? _fallbackFor(toolName);
}

ToolDisplayInfo _fallbackFor(String toolName) {
  // Namespace-based heuristics for unregistered tools.
  if (toolName.startsWith('android__')) {
    return ToolDisplayInfo(
      labelZh: _humanize(toolName),
      labelEn: _humanize(toolName),
      icon: Icons.phone_android_rounded,
      mode: ToolDisplayMode.prominent,
    );
  }
  if (toolName.startsWith('desktop__')) {
    return ToolDisplayInfo(
      labelZh: _humanize(toolName),
      labelEn: _humanize(toolName),
      icon: Icons.computer_rounded,
      mode: ToolDisplayMode.compact,
    );
  }
  return ToolDisplayInfo(
    labelZh: _humanize(toolName),
    labelEn: _humanize(toolName),
    icon: Icons.extension_rounded,
    mode: ToolDisplayMode.compact,
  );
}

/// Convert `snake_case` or `namespace__name` to a rough human-readable form.
String _humanize(String name) {
  // Strip namespace prefix for display.
  final stripped = name.contains('__')
      ? name.substring(name.indexOf('__') + 2)
      : name;
  return stripped.replaceAll('_', ' ');
}

// ---------------------------------------------------------------------------
// Built-in registry
// ---------------------------------------------------------------------------

const _p = ToolDisplayMode.prominent;
const _c = ToolDisplayMode.compact;

const Map<String, ToolDisplayInfo> _registry = {
  // ── Research & Web ────────────────────────────────────────────────────────
  'web_search': ToolDisplayInfo(
    labelZh: '搜索网页',
    labelEn: 'Searching the web',
    icon: Icons.travel_explore_rounded,
    mode: _p,
  ),
  'fetch_url': ToolDisplayInfo(
    labelZh: '获取网页内容',
    labelEn: 'Fetching page',
    icon: Icons.language_rounded,
    mode: _p,
  ),
  'spawn_research_subagent': ToolDisplayInfo(
    labelZh: '深度调研',
    labelEn: 'Deep research',
    icon: Icons.psychology_rounded,
    mode: _p,
  ),
  'search_images': ToolDisplayInfo(
    labelZh: '搜索图片',
    labelEn: 'Searching images',
    icon: Icons.image_search_rounded,
    mode: _p,
  ),
  'session_search': ToolDisplayInfo(
    labelZh: '搜索历史会话',
    labelEn: 'Searching history',
    icon: Icons.history_rounded,
    mode: _p,
  ),

  // ── Generation & Code ─────────────────────────────────────────────────────
  'generate_image': ToolDisplayInfo(
    labelZh: '生成图片',
    labelEn: 'Generating image',
    icon: Icons.brush_rounded,
    mode: _p,
  ),
  'run_code': ToolDisplayInfo(
    labelZh: '执行代码',
    labelEn: 'Running code',
    icon: Icons.code_rounded,
    mode: _p,
  ),

  // ── HITL / User interaction ───────────────────────────────────────────────
  'request_authorization': ToolDisplayInfo(
    labelZh: '请求授权',
    labelEn: 'Requesting permission',
    icon: Icons.security_rounded,
    mode: _p,
  ),
  'ask_user': ToolDisplayInfo(
    labelZh: '等待回答',
    labelEn: 'Waiting for answer',
    icon: Icons.chat_bubble_outline_rounded,
    mode: _p,
  ),

  // ── Desktop — prominent ───────────────────────────────────────────────────
  'desktop__export_document': ToolDisplayInfo(
    labelZh: '导出文档',
    labelEn: 'Exporting document',
    icon: Icons.description_rounded,
    mode: _p,
  ),
  'desktop__run_command': ToolDisplayInfo(
    labelZh: '执行命令',
    labelEn: 'Running command',
    icon: Icons.terminal_rounded,
    mode: _p,
  ),
  'desktop__run_script': ToolDisplayInfo(
    labelZh: '执行脚本',
    labelEn: 'Running script',
    icon: Icons.terminal_rounded,
    mode: _p,
  ),
  'desktop__write_file': ToolDisplayInfo(
    labelZh: '写入文件',
    labelEn: 'Writing file',
    icon: Icons.save_rounded,
    mode: _p,
  ),
  'desktop__http_request': ToolDisplayInfo(
    labelZh: '发送 HTTP 请求',
    labelEn: 'HTTP request',
    icon: Icons.http_rounded,
    mode: _p,
  ),

  // ── Android — prominent ───────────────────────────────────────────────────
  'android__screenshot': ToolDisplayInfo(
    labelZh: '截取屏幕',
    labelEn: 'Taking screenshot',
    icon: Icons.screenshot_rounded,
    mode: _p,
  ),
  'android__tap': ToolDisplayInfo(
    labelZh: '点击屏幕',
    labelEn: 'Tapping',
    icon: Icons.touch_app_rounded,
    mode: _p,
  ),
  'android__swipe': ToolDisplayInfo(
    labelZh: '滑动屏幕',
    labelEn: 'Swiping',
    icon: Icons.swipe_rounded,
    mode: _p,
  ),
  'android__type_text': ToolDisplayInfo(
    labelZh: '输入文字',
    labelEn: 'Typing text',
    icon: Icons.keyboard_rounded,
    mode: _p,
  ),
  'android__press_key': ToolDisplayInfo(
    labelZh: '按键',
    labelEn: 'Pressing key',
    icon: Icons.keyboard_return_rounded,
    mode: _p,
  ),
  'android__get_screen_text': ToolDisplayInfo(
    labelZh: '读取屏幕文字',
    labelEn: 'Reading screen',
    icon: Icons.text_fields_rounded,
    mode: _p,
  ),
  'android__find_and_tap': ToolDisplayInfo(
    labelZh: '查找并点击',
    labelEn: 'Finding & tapping',
    icon: Icons.ads_click_rounded,
    mode: _p,
  ),
  'android__launch_app': ToolDisplayInfo(
    labelZh: '打开应用',
    labelEn: 'Launching app',
    icon: Icons.launch_rounded,
    mode: _p,
  ),

  // ── Draft operations — compact ────────────────────────────────────────────
  'save_draft': ToolDisplayInfo(
    labelZh: '保存草稿',
    labelEn: 'Saving draft',
    icon: Icons.edit_note_rounded,
    mode: _c,
  ),
  'get_draft': ToolDisplayInfo(
    labelZh: '读取草稿',
    labelEn: 'Reading draft',
    icon: Icons.article_rounded,
    mode: _c,
  ),
  'count_draft_stats': ToolDisplayInfo(
    labelZh: '统计字数',
    labelEn: 'Counting words',
    icon: Icons.analytics_rounded,
    mode: _c,
  ),
  'verify_draft': ToolDisplayInfo(
    labelZh: '校验草稿',
    labelEn: 'Verifying draft',
    icon: Icons.fact_check_rounded,
    mode: _c,
  ),
  'assemble_draft': ToolDisplayInfo(
    labelZh: '组装草稿',
    labelEn: 'Assembling draft',
    icon: Icons.merge_type_rounded,
    mode: _c,
  ),

  // ── Plan — compact ────────────────────────────────────────────────────────
  'create_plan': ToolDisplayInfo(
    labelZh: '制定计划',
    labelEn: 'Creating plan',
    icon: Icons.playlist_add_rounded,
    mode: _c,
  ),
  'revise_plan': ToolDisplayInfo(
    labelZh: '修改计划',
    labelEn: 'Revising plan',
    icon: Icons.playlist_play_rounded,
    mode: _c,
  ),

  // ── Memory — compact ──────────────────────────────────────────────────────
  'save_memory': ToolDisplayInfo(
    labelZh: '保存记忆',
    labelEn: 'Saving memory',
    icon: Icons.bookmark_add_rounded,
    mode: _c,
  ),
  'delete_memory': ToolDisplayInfo(
    labelZh: '删除记忆',
    labelEn: 'Deleting memory',
    icon: Icons.bookmark_remove_rounded,
    mode: _c,
  ),

  // ── Skills — compact ──────────────────────────────────────────────────────
  'activate_skill': ToolDisplayInfo(
    labelZh: '激活技能',
    labelEn: 'Activating skill',
    icon: Icons.auto_awesome_rounded,
    mode: _c,
  ),
  'create_skill': ToolDisplayInfo(
    labelZh: '创建技能',
    labelEn: 'Creating skill',
    icon: Icons.add_circle_outline_rounded,
    mode: _c,
  ),
  'patch_skill': ToolDisplayInfo(
    labelZh: '更新技能',
    labelEn: 'Updating skill',
    icon: Icons.sync_rounded,
    mode: _c,
  ),
  'install_skill_from_markdown': ToolDisplayInfo(
    labelZh: '安装技能',
    labelEn: 'Installing skill',
    icon: Icons.download_rounded,
    mode: _c,
  ),
  'install_skill_from_marketplace': ToolDisplayInfo(
    labelZh: '安装技能',
    labelEn: 'Installing skill',
    icon: Icons.download_rounded,
    mode: _c,
  ),
  'search_skill_marketplace': ToolDisplayInfo(
    labelZh: '搜索技能商店',
    labelEn: 'Searching marketplace',
    icon: Icons.storefront_rounded,
    mode: _c,
  ),

  // ── Desktop — compact (read-only / housekeeping) ──────────────────────────
  'desktop__list_files': ToolDisplayInfo(
    labelZh: '列出文件',
    labelEn: 'Listing files',
    icon: Icons.folder_open_rounded,
    mode: _c,
  ),
  'desktop__read_file': ToolDisplayInfo(
    labelZh: '读取文件',
    labelEn: 'Reading file',
    icon: Icons.file_open_rounded,
    mode: _p,
  ),
  'desktop__search_files': ToolDisplayInfo(
    labelZh: '搜索文件',
    labelEn: 'Searching files',
    icon: Icons.search_rounded,
    mode: _c,
  ),
  'desktop__move_file': ToolDisplayInfo(
    labelZh: '移动文件',
    labelEn: 'Moving file',
    icon: Icons.drive_file_move_rounded,
    mode: _p,
  ),
  'desktop__create_directory': ToolDisplayInfo(
    labelZh: '创建目录',
    labelEn: 'Creating directory',
    icon: Icons.create_new_folder_rounded,
    mode: _c,
  ),
  'desktop__delete_file': ToolDisplayInfo(
    labelZh: '删除文件',
    labelEn: 'Deleting file',
    icon: Icons.delete_outline_rounded,
    mode: _p,
  ),
  'desktop__file_info': ToolDisplayInfo(
    labelZh: '查看文件信息',
    labelEn: 'File info',
    icon: Icons.info_outline_rounded,
    mode: _c,
  ),
  'desktop__preview_image': ToolDisplayInfo(
    labelZh: '预览图片',
    labelEn: 'Previewing image',
    icon: Icons.image_rounded,
    mode: _c,
  ),
  'desktop__find_images_matching': ToolDisplayInfo(
    labelZh: '查找匹配图片',
    labelEn: 'Finding images',
    icon: Icons.image_search_rounded,
    mode: _c,
  ),
  'desktop__index_images': ToolDisplayInfo(
    labelZh: '索引图片',
    labelEn: 'Indexing images',
    icon: Icons.photo_library_rounded,
    mode: _c,
  ),
  'desktop__check_environment': ToolDisplayInfo(
    labelZh: '检查环境',
    labelEn: 'Checking environment',
    icon: Icons.settings_rounded,
    mode: _c,
  ),
  'desktop__install_skill_directory': ToolDisplayInfo(
    labelZh: '安装技能目录',
    labelEn: 'Installing skill directory',
    icon: Icons.folder_zip_rounded,
    mode: _c,
  ),
  'desktop__run_skill_script': ToolDisplayInfo(
    labelZh: '运行技能脚本',
    labelEn: 'Running skill script',
    icon: Icons.play_circle_outline_rounded,
    mode: _c,
  ),

  // ── Ref-id paging / config — compact ──────────────────────────────────────
  'get_tool_result': ToolDisplayInfo(
    labelZh: '获取结果',
    labelEn: 'Getting result',
    icon: Icons.receipt_long_rounded,
    mode: _c,
  ),
  'peek_tool_result': ToolDisplayInfo(
    labelZh: '预览结果',
    labelEn: 'Peeking result',
    icon: Icons.preview_rounded,
    mode: _c,
  ),
  'get_runtime_config': ToolDisplayInfo(
    labelZh: '读取配置',
    labelEn: 'Reading config',
    icon: Icons.tune_rounded,
    mode: _c,
  ),
};
