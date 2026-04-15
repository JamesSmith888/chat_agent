import re

with open('docs/CODING_STANDARDS.md', 'r') as f:
    text = f.read()

replacement = """## UI 与样式规范

- 页面风格要求现代化，避免使用过时的 `AlertDialog` 作为复杂表单的输入框
- 新增/编辑页（MCP配置、Skills配置、API Key配置等）统一使用满屏效果（`MaterialPageRoute(fullscreenDialog: true)`）
- **大屏及桌面端适配**：表单页面需使用 `Align(alignment: Alignment.topCenter)` + `ConstrainedBox(maxWidth: 600/800)` 限制最大显示宽度，防止在大屏下水平过度拉伸；对于通过鼠标点击交互的桌面端列表项或展开卡片，建议动态取消移动端的点击涟漪动画（`splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent`），使体验贴近原生桌面应用。列表呈现需改用 `SliverGridDelegateWithMaxCrossAxisExtent` 自适应调整列数及卡片高宽比。"""

text = text.replace(
    """## UI 与样式规范

- 页面风格要求现代化，避免使用过时的 `AlertDialog` 作为复杂表单的输入框
- 新增/编辑页（MCP配置、Skills配置、API Key配置等）统一使用满屏效果（`MaterialPageRoute(fullscreenDialog: true)`）""",
    replacement
)

with open('docs/CODING_STANDARDS.md', 'w') as f:
    f.write(text)
