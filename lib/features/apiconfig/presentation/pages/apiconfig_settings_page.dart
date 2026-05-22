import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/notifications/app_notifier.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../apiconfig/domain/model_info.dart';
import '../../../apiconfig/domain/user_api_config.dart';
import '../apiconfig_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';
import '../widgets/capability_badges.dart';

class ApiConfigSettingsPage extends ConsumerStatefulWidget {
  const ApiConfigSettingsPage({super.key});

  @override
  ConsumerState<ApiConfigSettingsPage> createState() =>
      _ApiConfigSettingsPageState();
}

class _ApiConfigSettingsPageState extends ConsumerState<ApiConfigSettingsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(apiConfigNotifierProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(apiConfigNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l10n.apiconfigTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.apiconfigAdd,
            onPressed: () => _openSavePage(context),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: switch (state) {
          ApiConfigLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
          ApiConfigError(:final message) => _ErrorView(
            message: message,
            onRetry: () => ref.read(apiConfigNotifierProvider.notifier).load(),
          ),
          ApiConfigLoaded(:final configs) =>
            configs.isEmpty
                ? _EmptyView(onAdd: () => _openSavePage(context))
                : _ConfigList(configs: configs, onEdit: _openEditPage),
        },
      ),
    );
  }

  // ── Navigation ─────────────────────────────────────────────────────────────

  Future<void> _openSavePage(BuildContext context) async {
    ref.read(apiConfigNotifierProvider.notifier).resetModelList();
    final l10n = AppLocalizations.of(context)!;
    final result = await Navigator.of(context).push<_SavePageResult?>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => const _SavePage(),
      ),
    );
    if (!mounted) return;
    if (result is _SavedAndActivated) {
      ref.notify.success(l10n.apiconfigSavedAndActivated);
    } else if (result is _SavedNeedsActivation) {
      final notifier = ref.read(apiConfigNotifierProvider.notifier);
      ref.notify.info(
        l10n.apiconfigSavedOfferUse,
        duration: const Duration(seconds: 10),
        action: NotificationAction(
          label: l10n.apiconfigUseNow,
          dismissOnPressed: false,
          onPressed: () async {
            final err = await notifier.activate(result.id);
            if (err != null && mounted) {
              ref.notify.error(err);
            }
          },
        ),
      );
    }
  }

  Future<void> _openEditPage(BuildContext context, UserApiConfig config) async {
    ref.read(apiConfigNotifierProvider.notifier).resetModelList();
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => _SavePage(editingConfig: config),
      ),
    );
  }
}

// ── Save / Edit page ──────────────────────────────────────────────────────────────

/// Result returned by [_SavePage] when it pops, so the parent can show
/// contextual feedback without requiring a dialog inside the child route.
sealed class _SavePageResult {}

/// Config was saved AND auto-activated (no prior active config existed).
class _SavedAndActivated extends _SavePageResult {}

/// Config was saved but NOT activated — the new config's [id] is available
/// for the parent to offer a "use now?" prompt.
class _SavedNeedsActivation extends _SavePageResult {
  _SavedNeedsActivation(this.id);
  final String id;
}

class _SavePage extends ConsumerStatefulWidget {
  const _SavePage({this.editingConfig});

  /// When non-null the page is in edit mode; provider is locked to this value.
  final UserApiConfig? editingConfig;

  @override
  ConsumerState<_SavePage> createState() => _SavePageState();
}

class _SavePageState extends ConsumerState<_SavePage> {
  final _formKey = GlobalKey<FormState>();
  final _apiKeyCtrl = TextEditingController();
  final _baseUrlCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();
  final _modelSearchCtrl = TextEditingController();
  final _customModelCtrl = TextEditingController();
  final _contextWindowCtrl = TextEditingController();
  late String _provider;
  String? _selectedModel;
  String? _existingModel; // auto-selected when models load in edit mode
  ModelInfo? _selectedModelInfo; // full info for supportsVision tracking
  String? _visionModel; // dedicated vision model; null = use chat model
  /// User-supplied context-window override.
  ///   - `null` and pristine: defer to the auto-resolved value from the
  ///     selected ModelInfo (or the existing config when editing).
  ///   - non-null int: explicit override the user typed in.
  /// [_contextWindowCleared] disambiguates the "user explicitly cleared an
  /// existing override" case from "never touched" so we can send the clear
  /// sentinel on save.
  int? _contextWindowOverride;
  bool _contextWindowCleared = false;
  bool _saving = false;
  bool _obscureKey = true;
  bool _isKeyEditable =
      true; // false in edit mode until user taps the edit icon
  bool _refreshedModels = false; // briefly true after a successful model fetch
  bool _showAdvanced = false; // advanced options panel (collapsed by default)
  Timer? _debounceTimer;
  Timer? _refreshedTimer;

  bool get _isEditing => widget.editingConfig != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final c = widget.editingConfig!;
      _provider = c.provider;
      _existingModel = c.model;
      _selectedModel = c.model;
      _isKeyEditable = false;
      _visionModel = c.visionModel;
      _contextWindowOverride = c.contextWindow;
      if (c.contextWindow != null) {
        _contextWindowCtrl.text = c.contextWindow!.toString();
      }
      _apiKeyCtrl.text =
          c.maskedApiKey; // pre-fill masked key into read-only field
      if (c.baseUrl != null) _baseUrlCtrl.text = c.baseUrl!;
      if (c.label != null) _labelCtrl.text = c.label!;
      // Auto-expand advanced panel when any advanced field has a non-default value.
      _showAdvanced =
          (c.label?.isNotEmpty ?? false) ||
          (c.visionModel?.isNotEmpty ?? false) ||
          (c.contextWindow != null);
      // Auto-fetch model list using the stored API key (no key transmitted to client).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onFetchModels();
      });
    } else {
      _provider = 'deepseek';
    }
    _apiKeyCtrl.addListener(_onApiKeyChanged);
    _baseUrlCtrl.addListener(_onBaseUrlChanged);
    _modelSearchCtrl.addListener(() => setState(() {}));
    _customModelCtrl.addListener(_onCustomModelChanged);
  }

  void _onCustomModelChanged() {
    final text = _customModelCtrl.text.trim();
    setState(() {
      if (text.isNotEmpty) {
        _selectedModel = text;
        _selectedModelInfo = ModelInfo(id: text, displayName: text);
      } else {
        _selectedModel = null;
        _selectedModelInfo = null;
      }
    });
  }

  void _onApiKeyChanged() {
    if (!_isKeyEditable) return; // field is read-only
    setState(() {});
  }

  void _onBaseUrlChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _refreshedTimer?.cancel();
    _apiKeyCtrl.removeListener(_onApiKeyChanged);
    _baseUrlCtrl.removeListener(_onBaseUrlChanged);
    _customModelCtrl.removeListener(_onCustomModelChanged);
    _apiKeyCtrl.dispose();
    _baseUrlCtrl.dispose();
    _labelCtrl.dispose();
    _modelSearchCtrl.dispose();
    _customModelCtrl.dispose();
    _contextWindowCtrl.dispose();
    super.dispose();
  }

  List<ModelInfo> _filteredModels(List<ModelInfo> models) {
    final query = _modelSearchCtrl.text.trim().toLowerCase();
    if (query.isEmpty) return models;
    return models
        .where(
          (m) =>
              m.id.toLowerCase().contains(query) ||
              m.displayName.toLowerCase().contains(query) ||
              (m.upstreamId?.toLowerCase().contains(query) ?? false),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(apiConfigNotifierProvider.notifier);
    final modelListState = notifier.modelListState;
    // Custom provider: show manual model entry when list is empty or on error.
    final emptyCustomModels =
        modelListState is ModelListLoaded && modelListState.models.isEmpty;
    final showCustomModelInput =
        _provider == 'custom' &&
        (modelListState is ModelListError || emptyCustomModels);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.apiconfigEdit : l10n.apiconfigAdd),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Provider ───────────────────────────────────────────────
                  if (_isEditing) ...[
                    _ProviderDisplay(provider: _provider),
                  ] else ...[
                    Text(
                      l10n.apiconfigSelectProvider,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ProviderPicker(
                      selected: _provider,
                      locked: false,
                      onChanged: (v) {
                        setState(() {
                          _provider = v;
                          _selectedModel = null;
                          _existingModel = null;
                        });
                        notifier.resetModelList();
                      },
                    ),
                  ],
                  const SizedBox(height: 20),

                  // ── API Key ────────────────────────────────────────────────
                  TextFormField(
                    controller: _apiKeyCtrl,
                    obscureText: _isKeyEditable && _obscureKey,
                    enabled: _isKeyEditable,
                    decoration: InputDecoration(
                      labelText: !_isEditing
                          ? l10n.apiconfigApiKey
                          : _isKeyEditable
                          ? l10n.apiconfigKeepKeyHint
                          : l10n.apiconfigCurrentKey,
                      hintText: !_isEditing ? l10n.apiconfigApiKeyHint : null,
                      border: const OutlineInputBorder(),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isKeyEditable) ...[
                            IconButton(
                              icon: Icon(
                                _obscureKey
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () =>
                                  setState(() => _obscureKey = !_obscureKey),
                            ),
                            IconButton(
                              icon: const Icon(Icons.content_paste_rounded),
                              tooltip: l10n.apiconfigPasteFromClipboard,
                              onPressed: () async {
                                final data = await Clipboard.getData(
                                  'text/plain',
                                );
                                if (data?.text != null &&
                                    data!.text!.isNotEmpty) {
                                  _apiKeyCtrl.text = data.text!;
                                  _apiKeyCtrl.selection =
                                      TextSelection.collapsed(
                                        offset: _apiKeyCtrl.text.length,
                                      );
                                }
                              },
                            ),
                          ] else
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: l10n.apiconfigEdit,
                              onPressed: () {
                                setState(() {
                                  _isKeyEditable = true;
                                  _apiKeyCtrl.clear();
                                });
                              },
                            ),
                        ],
                      ),
                    ),
                    validator: (v) {
                      if (_isEditing) return null; // key optional in edit mode
                      return (v == null || v.trim().isEmpty)
                          ? l10n.apiconfigApiKeyRequired
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // ── Base URL (custom provider only) ──────────────────────────
                  if (_provider == 'custom') ...[
                    TextFormField(
                      controller: _baseUrlCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.apiconfigBaseUrl,
                        hintText: l10n.apiconfigBaseUrlHint,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (_provider == 'custom' &&
                            (v == null || v.trim().isEmpty)) {
                          return l10n.apiconfigBaseUrlRequired;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── Model section ────────────────────────────────────────
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        l10n.apiconfigSelectModel,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      if (modelListState is ModelListLoading)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        IconButton(
                          icon: Icon(
                            _refreshedModels
                                ? Icons.check_circle_outline_rounded
                                : Icons.refresh_rounded,
                          ),
                          iconSize: 20,
                          color: _refreshedModels
                              ? Theme.of(context).colorScheme.primary
                              : null,
                          tooltip: l10n.apiconfigValidateAndFetch,
                          onPressed:
                              (!_isEditing && _apiKeyCtrl.text.trim().isEmpty)
                              ? null
                              : _onFetchModels,
                        ),
                    ],
                  ),
                  if (modelListState case ModelListError(:final message))
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 4),
                      child: Text(
                        message,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  // Custom provider: show manual model entry when list is
                  // empty (server has no /models endpoint) or on error.
                  if (showCustomModelInput) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.apiconfigCustomModelEmpty,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _customModelCtrl,
                      decoration: InputDecoration(
                        hintText: l10n.apiconfigCustomModelHint,
                        border: const OutlineInputBorder(),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 12,
                        ),
                      ),
                    ),
                  ],
                  if (modelListState case ModelListLoaded(:final models))
                    if (models.isNotEmpty) ...[
                      if (models.length > _kModelSearchThreshold) ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: _modelSearchCtrl,
                          decoration: InputDecoration(
                            hintText: l10n.apiconfigSearchModel,
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 20,
                            ),
                            suffixIcon: _modelSearchCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.clear_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () => _modelSearchCtrl.clear(),
                                  )
                                : null,
                            border: const OutlineInputBorder(),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 12,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      _ModelGrid(
                        models: _filteredModels(models),
                        selectedModel: _selectedModel,
                        forceExpanded: _modelSearchCtrl.text.isNotEmpty,
                        onChanged: (m) => setState(() {
                          _selectedModel = m?.id;
                          _selectedModelInfo = m;
                        }),
                      ),
                    ],
                  // ── Selected model capabilities ───────────────────────────
                  if (_selectedModelInfo != null) ...[
                    const SizedBox(height: 8),
                    CapabilityBadges(model: _selectedModelInfo!, iconSize: 14),
                  ],
                  // ── Advanced options (collapsible) ───────────────────────
                  const SizedBox(height: 16),
                  _AdvancedOptionsPanel(
                    expanded: _showAdvanced,
                    onToggle: () =>
                        setState(() => _showAdvanced = !_showAdvanced),
                    children: [
                      // Label
                      TextFormField(
                        controller: _labelCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.apiconfigLabel,
                          hintText: l10n.apiconfigLabelHint,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      // Vision Model
                      if (_selectedModel != null &&
                          modelListState is ModelListLoaded) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              l10n.apiconfigVisionModel,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 8),
                            if (_visionModel != null)
                              Flexible(
                                child: Text(
                                  _visionModel!,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              )
                            else
                              Text(
                                l10n.apiconfigVisionModelNotSet,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            const Spacer(),
                            if ((_selectedModelInfo?.supportsVision ?? false) &&
                                _visionModel != _selectedModel)
                              TextButton.icon(
                                onPressed: () => setState(
                                  () => _visionModel = _selectedModel,
                                ),
                                icon: const Icon(
                                  Icons.auto_fix_high_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  l10n.apiconfigVisionModelUseCurrent,
                                ),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            if (_visionModel != null)
                              IconButton(
                                onPressed: () =>
                                    setState(() => _visionModel = null),
                                icon: const Icon(Icons.close_rounded, size: 18),
                                tooltip: 'Clear',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                iconSize: 18,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.apiconfigVisionModelHint,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Builder(
                          builder: (context) {
                            final visionModels = modelListState.models
                                .where((m) => m.supportsVision)
                                .toList();
                            if (visionModels.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return _ModelGrid(
                              models: visionModels,
                              selectedModel: _visionModel,
                              onChanged: (m) =>
                                  setState(() => _visionModel = m?.id),
                            );
                          },
                        ),
                      ],
                      // ── Context Window ─────────────────────────────────
                      if (_selectedModel != null) ...[
                        const SizedBox(height: 16),
                        _ContextWindowEditor(
                          controller: _contextWindowCtrl,
                          modelInfo: _selectedModelInfo,
                          existingStoredValue:
                              widget.editingConfig?.contextWindow,
                          manualOverride: _contextWindowOverride,
                          cleared: _contextWindowCleared,
                          onChanged: (value, {bool cleared = false}) {
                            setState(() {
                              _contextWindowOverride = value;
                              _contextWindowCleared = cleared;
                            });
                          },
                        ),
                      ],
                    ],
                  ),
                  // ── Save button ───────────────────────────────────────────
                  // Always visible; disabled until a model is selected.
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: (!_saving && _selectedModel != null)
                          ? _onSave
                          : null,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.apiconfigSave),
                    ),
                  ),
                  // Hint: image generation capability
                  if (_imageGenProviders.contains(_provider))
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.palette_rounded,
                            size: 16,
                            color: Theme.of(context).colorScheme.tertiary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _i2iProviders.contains(_provider)
                                  ? l10n.imageGenConfigHintI2I
                                  : l10n.imageGenConfigHint,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Hint: cross-provider image gen — shown when the current
                  // provider does NOT support image gen, nudging the user to
                  // add an openai/minimax config for image generation.
                  if (!_imageGenProviders.contains(_provider))
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant
                                .withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l10n.imageGenCrossProviderHint,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant
                                        .withValues(alpha: 0.7),
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onFetchModels() async {
    // In create mode require a key; in edit mode with editable field require non-empty.
    final key = _isKeyEditable ? _apiKeyCtrl.text.trim() : null;
    if (!_isEditing && (key == null || key.isEmpty)) return;
    if (_isEditing && _isKeyEditable && key!.isEmpty) return;

    final notifier = ref.read(apiConfigNotifierProvider.notifier);
    _refreshedTimer?.cancel();
    setState(
      () => _refreshedModels = false,
    ); // triggers rebuild → shows spinner
    await notifier.fetchModels(
      provider: _provider,
      apiKey:
          key, // null → Python uses the specific config ID or the active API key
      baseUrl: _baseUrlCtrl.text.trim().isEmpty
          ? null
          : _baseUrlCtrl.text.trim(),
      configId: widget.editingConfig?.id,
    );
    if (mounted) {
      final ms = notifier.modelListState;
      if (ms is ModelListLoaded) {
        if (ms.models.isEmpty && _provider == 'custom') {
          // Server has no model listing endpoint — enable manual entry.
          if (_existingModel != null && _customModelCtrl.text.isEmpty) {
            _customModelCtrl.text = _existingModel!;
          }
          setState(() => _refreshedModels = true);
        } else if (_existingModel != null &&
            ms.models.any((m) => m.id == _existingModel)) {
          final match = ms.models.firstWhere((m) => m.id == _existingModel);
          setState(() {
            _selectedModel = _existingModel;
            _selectedModelInfo = match;
          });
        } else if (_selectedModel == null && ms.models.isNotEmpty) {
          // Auto-select the first model so the save button is immediately actionable.
          setState(() {
            _selectedModel = ms.models.first.id;
            _selectedModelInfo = ms.models.first;
          });
        }
        _refreshedTimer = Timer(const Duration(seconds: 3), () {
          if (mounted) setState(() => _refreshedModels = false);
        });
        setState(() => _refreshedModels = true);
      } else {
        // Error state: for custom provider, pre-fill manual entry field.
        if (_provider == 'custom' &&
            _existingModel != null &&
            _customModelCtrl.text.isEmpty) {
          _customModelCtrl.text = _existingModel!;
        }
        setState(() {});
      }
    }
  }

  Future<void> _onSave() async {
    if (_selectedModel == null) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final notifier = ref.read(apiConfigNotifierProvider.notifier);
    // Only transmit key when user explicitly enabled editing and entered a new value.
    final rawKey = _isKeyEditable ? _apiKeyCtrl.text.trim() : null;
    final label = _labelCtrl.text.trim().isEmpty
        ? null
        : _labelCtrl.text.trim();
    final baseUrl = _baseUrlCtrl.text.trim().isEmpty
        ? null
        : _baseUrlCtrl.text.trim();
    final supportsVision = _selectedModelInfo?.supportsVision ?? true;
    // Thinking mode is auto-inferred by the Python agent from model capabilities.
    // Always send false; the stored value is only a fallback for unknown models.
    const enableThinking = false;
    // ── Resolve context window for the request ──────────────────────────
    // Priority: explicit user override (incl. cleared) > model auto-resolved
    // value (which we cache on save so the value is stable across heuristic
    // table updates the user did NOT explicitly opt into).
    final int? contextWindow;
    final bool clearContextWindow;
    if (_contextWindowCleared) {
      contextWindow = null;
      clearContextWindow = true;
    } else if (_contextWindowOverride != null) {
      contextWindow = _contextWindowOverride;
      clearContextWindow = false;
    } else {
      contextWindow = _selectedModelInfo?.contextWindow;
      clearContextWindow = false;
    }
    // Send empty string to explicitly clear; null means "keep existing".
    final visionModel = _isEditing
        ? (_visionModel ?? '') // empty string clears in update mode
        : _visionModel; // null omits in create mode

    if (_isEditing) {
      final err = await notifier.update(
        id: widget.editingConfig!.id,
        apiKey: (rawKey == null || rawKey.isEmpty) ? null : rawKey,
        model: _selectedModel,
        baseUrl: baseUrl,
        label: label,
        supportsVision: supportsVision,
        enableThinking: enableThinking,
        visionModel: visionModel,
        contextWindow: contextWindow,
        clearContextWindow: clearContextWindow,
      );
      if (mounted) {
        setState(() => _saving = false);
        if (err != null) {
          ProviderScope.containerOf(
            context,
          ).read(appNotifierProvider.notifier).error(err);
        } else {
          Navigator.of(context).pop();
        }
      }
    } else {
      // Capture whether the user currently has any active config BEFORE creating,
      // so we can decide whether to auto-activate the new one.
      final stateSnap = ref.read(apiConfigNotifierProvider);
      final hadActiveConfig =
          stateSnap is ApiConfigLoaded &&
          stateSnap.configs.any((c) => c.active);

      final (createErr, newId) = await notifier.create(
        provider: _provider,
        apiKey: rawKey!,
        model: _selectedModel,
        baseUrl: baseUrl,
        label: label,
        supportsVision: supportsVision,
        enableThinking: enableThinking,
        visionModel: visionModel,
        contextWindow: contextWindow,
      );

      if (!mounted) return;
      setState(() => _saving = false);

      if (createErr != null) {
        ProviderScope.containerOf(
          context,
        ).read(appNotifierProvider.notifier).error(createErr);
        return;
      }

      if (newId == null) {
        // Unexpected: created but no ID returned; just pop normally.
        Navigator.of(context).pop();
        return;
      }

      if (!hadActiveConfig) {
        // First config or no active one — auto-activate so the user can
        // immediately start chatting without an extra manual step.
        await notifier.activate(newId); // non-fatal; ignore error
        if (mounted) {
          Navigator.of(context).pop<_SavePageResult?>(_SavedAndActivated());
        }
      } else {
        // User already has an active config — don't switch without consent.
        // Return the new ID to the parent so it can offer a "use now?" prompt.
        Navigator.of(
          context,
        ).pop<_SavePageResult?>(_SavedNeedsActivation(newId));
      }
    }
  }
}

// ── Advanced options panel ────────────────────────────────────────────────────

class _AdvancedOptionsPanel extends StatelessWidget {
  const _AdvancedOptionsPanel({
    required this.expanded,
    required this.onToggle,
    required this.children,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.apiconfigAdvancedOptions,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 4),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.expand_more_rounded,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Use AnimatedSize + conditional rendering so collapsed state
        // truly removes children from the tree (zero height).
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: children,
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

// ── Context window editor ─────────────────────────────────────────────────────

/// Inline editor for the per-config context-window override.
///
/// Resolution semantics (mirrors the Python agent's three-tier fallback):
///   1. **Manual** — user typed a value (or explicitly cleared an existing
///      override).  `override` is non-null, or `cleared == true`.
///   2. **Auto** — defer to whatever the selected [modelInfo] reports
///      (`api` from the provider's response, or `inferred` from the agent's
///      built-in heuristic table).
///
/// The displayed source badge follows that resolution; the underlying value
/// stays a server-side decision.
class _ContextWindowEditor extends StatefulWidget {
  const _ContextWindowEditor({
    required this.controller,
    required this.modelInfo,
    required this.existingStoredValue,
    required this.manualOverride,
    required this.cleared,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ModelInfo? modelInfo;
  final int? existingStoredValue;
  final int? manualOverride;
  final bool cleared;

  /// Emitted whenever the effective override changes.  When the user clears
  /// an existing stored override, [cleared] is `true` and `value` is `null`.
  final void Function(int? value, {bool cleared}) onChanged;

  @override
  State<_ContextWindowEditor> createState() => _ContextWindowEditorState();
}

class _ContextWindowEditorState extends State<_ContextWindowEditor> {
  String? _validationError;

  void _onSubmit() {
    final raw = widget.controller.text.trim();
    if (raw.isEmpty) {
      // Empty + previously stored value = explicit clear.
      // Empty + nothing stored = no-op (defer to auto).
      setState(() => _validationError = null);
      widget.onChanged(null, cleared: widget.existingStoredValue != null);
      return;
    }
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed <= 0 || parsed > 2_000_000) {
      setState(
        () => _validationError = AppLocalizations.of(
          context,
        )!.apiconfigContextWindowInvalid,
      );
      return;
    }
    setState(() => _validationError = null);
    widget.onChanged(parsed, cleared: false);
  }

  void _onReset() {
    widget.controller.clear();
    setState(() => _validationError = null);
    widget.onChanged(null, cleared: widget.existingStoredValue != null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Effective value (what would actually be sent to the backend).
    final effective = widget.cleared
        ? null
        : (widget.manualOverride ?? widget.modelInfo?.contextWindow);

    // Source label — `manual` wins if user touched the field; otherwise
    // defer to the ModelInfo provenance.
    final String sourceKey;
    if (widget.cleared || widget.manualOverride != null) {
      sourceKey = 'manual';
    } else {
      sourceKey = widget.modelInfo?.contextWindowSource ?? 'unknown';
    }
    final sourceLabel = switch (sourceKey) {
      'api' => l10n.apiconfigContextWindowSourceApi,
      'inferred' => l10n.apiconfigContextWindowSourceInferred,
      'manual' => l10n.apiconfigContextWindowSourceManual,
      _ => l10n.apiconfigContextWindowSourceUnknown,
    };
    final sourceColor = switch (sourceKey) {
      'api' => colorScheme.primary,
      'inferred' => colorScheme.tertiary,
      'manual' => colorScheme.secondary,
      _ => colorScheme.onSurfaceVariant,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              l10n.apiconfigContextWindow,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            if (effective != null)
              Text(
                _formatTokens(effective),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              Text(
                l10n.apiconfigContextWindowSourceUnknown,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: sourceColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: sourceColor.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
              child: Text(
                sourceLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: sourceColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.apiconfigContextWindowHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: widget.controller,
                keyboardType: TextInputType.number,
                onChanged: (_) {
                  // Debounce-free; commit immediately so the source badge
                  // updates as the user types.  Validation errors only
                  // appear on submit / blur.
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
                onFieldSubmitted: (_) => _onSubmit(),
                onTapOutside: (_) => _onSubmit(),
                decoration: InputDecoration(
                  hintText: l10n.apiconfigContextWindowEditHint,
                  errorText: _validationError,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed:
                  (widget.manualOverride != null ||
                      widget.cleared ||
                      widget.controller.text.isNotEmpty)
                  ? _onReset
                  : null,
              icon: const Icon(Icons.restart_alt_rounded, size: 16),
              label: Text(l10n.apiconfigContextWindowReset),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static String _formatTokens(int tokens) {
    if (tokens >= 1_000_000) {
      final m = tokens / 1_000_000;
      return m == m.truncate() ? '${m.toInt()}M' : '${m.toStringAsFixed(1)}M';
    }
    if (tokens >= 1000) {
      final k = tokens / 1000;
      return k == k.truncate() ? '${k.toInt()}K' : '${k.toStringAsFixed(1)}K';
    }
    return tokens.toString();
  }
}

// ── Provider display (edit mode — provider is immutable) ──────────────────────
class _ProviderDisplay extends StatelessWidget {
  const _ProviderDisplay({required this.provider});

  final String provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _providerColor(provider);
    final label = AppColors.providerLabel(provider);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
        color: color.withAlpha(20),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(
              label[0],
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const Spacer(),
          Icon(
            Icons.lock_outline_rounded,
            size: 16,
            color: color.withAlpha(150),
          ),
        ],
      ),
    );
  }
}

// ── Provider metadata ─────────────────────────────────────────────────────────

/// Providers that support AI image generation.
const _imageGenProviders = {'openai', 'minimax'};

/// Providers that additionally support image-to-image (I2I) via reference image.
const _i2iProviders = {'minimax'};

const _kProviderList = [
  ('deepseek', 'DeepSeek'),
  ('openai', 'OpenAI'),
  ('anthropic', 'Anthropic'),
  ('google', 'Google'),
  ('openrouter', 'OpenRouter'),
  ('minimax', 'MiniMax'),
  ('qwen', 'Qwen'),
  ('siliconflow', 'SiliconFlow'),
  ('custom', 'Custom'),
];

Color _providerColor(String provider) => AppColors.provider(provider);

const int _kModelCollapseThreshold = 6;
const int _kModelSearchThreshold = 8;

// ── Provider picker ───────────────────────────────────────────────────────────

class _ProviderPicker extends StatelessWidget {
  const _ProviderPicker({
    required this.selected,
    required this.onChanged,
    this.locked = false,
  });

  final String selected;
  final ValueChanged<String> onChanged;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final cardWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _kProviderList.map((entry) {
            final (key, label) = entry;
            return SizedBox(
              width: cardWidth,
              child: _ProviderCard(
                providerKey: key,
                label: label,
                selected: selected == key,
                locked: locked,
                onTap: () => onChanged(key),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.providerKey,
    required this.label,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final String providerKey;
  final String label;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final color = _providerColor(providerKey);
    final dimmed = locked && !selected;

    return Opacity(
      opacity: dimmed ? 0.4 : 1.0,
      child: InkWell(
        onTap: locked ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : colorScheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
            color: selected
                ? color.withAlpha(20)
                : colorScheme.surfaceContainerLowest,
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  label[0],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    color: selected ? color : null,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Model grid ────────────────────────────────────────────────────────────────

class _ModelGrid extends StatefulWidget {
  const _ModelGrid({
    required this.models,
    required this.selectedModel,
    required this.onChanged,
    this.forceExpanded = false,
  });

  final List<ModelInfo> models;
  final String? selectedModel;
  final ValueChanged<ModelInfo?> onChanged;
  final bool forceExpanded;

  @override
  State<_ModelGrid> createState() => _ModelGridState();
}

class _ModelGridState extends State<_ModelGrid> {
  bool _expanded = false;

  void _copyModelId(BuildContext context, ModelInfo m) {
    final l10n = AppLocalizations.of(context)!;
    Clipboard.setData(ClipboardData(text: m.id));
    ProviderScope.containerOf(
      context,
    ).read(appNotifierProvider.notifier).success(
      l10n.chatMessageCopied,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final total = widget.models.length;
    final showToggle =
        !widget.forceExpanded && total > _kModelCollapseThreshold;
    final visibleModels = (showToggle && !_expanded)
        ? widget.models.sublist(0, _kModelCollapseThreshold)
        : widget.models;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: visibleModels.map((m) {
            final isSelected = widget.selectedModel == m.id;
            final subtitle = m.modelSubtitle;
            return GestureDetector(
              onLongPress: () => _copyModelId(context, m),
              child: FilterChip(
                label: subtitle != null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.displayName),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 10,
                              color: colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Text(m.displayName),
                selected: isSelected,
                onSelected: (_) => widget.onChanged(m),
                showCheckmark: false,
                selectedColor: colorScheme.primaryContainer,
                labelStyle: TextStyle(
                  color: isSelected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
                side: BorderSide(
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
            );
          }).toList(),
        ),
        if (showToggle) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => setState(() => _expanded = !_expanded),
            icon: Icon(
              _expanded ? Icons.expand_less : Icons.expand_more,
              size: 18,
            ),
            label: Text(
              _expanded
                  ? l10n.apiconfigShowLess
                  : l10n.apiconfigShowMore(total - _kModelCollapseThreshold),
            ),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ],
    );
  }
}

// ── Config list ───────────────────────────────────────────────────────────────

class _ConfigList extends ConsumerWidget {
  const _ConfigList({required this.configs, required this.onEdit});

  final List<UserApiConfig> configs;
  final void Function(BuildContext, UserApiConfig) onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: configs.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, i) =>
          _ConfigCard(config: configs[i], onEdit: onEdit),
    );
  }
}

class _ConfigCard extends ConsumerWidget {
  const _ConfigCard({required this.config, required this.onEdit});

  final UserApiConfig config;
  final void Function(BuildContext, UserApiConfig) onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final notifier = ref.read(apiConfigNotifierProvider.notifier);
    final color = _providerColor(config.provider);

    return Card(
      // Active cards get a colored outline to immediately distinguish them.
      shape: config.active
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: color, width: 2),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row: icon + name/model + active chip ───────────────
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _providerLabel(config.provider)[0],
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        config.label?.isNotEmpty == true
                            ? config.label!
                            : _providerLabel(config.provider),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (config.label?.isNotEmpty == true)
                        Text(
                          _providerLabel(config.provider),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      Text(
                        config.model,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (config.active)
                  Chip(
                    avatar: Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    label: Text(l10n.apiconfigActive),
                    backgroundColor: colorScheme.primaryContainer,
                    labelStyle: TextStyle(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // ── Masked API key ─────────────────────────────────────────────
            Row(
              children: [
                Icon(
                  Icons.key_rounded,
                  size: 14,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    config.maskedApiKey,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),

            // ── Base URL (custom only) ──────────────────────────────────────
            if (config.baseUrl != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.link_rounded,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      config.baseUrl!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],

            // ── Vision model indicator ──────────────────────────────────────
            if (config.visionModel != null &&
                config.visionModel!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.visibility_rounded,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    config.visionModel!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],

            // ── Needs-update warning ────────────────────────────────────────
            if (config.needsUpdate)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: colorScheme.error,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        l10n.apiconfigNeedsUpdate,
                        style: TextStyle(
                          color: colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),

            // ── Action buttons ──────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (!config.active)
                  FilledButton.tonal(
                    onPressed: () async {
                      final err = await notifier.activate(config.id);
                      if (err != null && context.mounted) {
                        ProviderScope.containerOf(
                          context,
                        ).read(appNotifierProvider.notifier).error(err);
                      }
                    },
                    child: Text(l10n.apiconfigActivate),
                  ),
                if (config.active)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: colorScheme.onSurfaceVariant,
                    ),
                    onPressed: () => _confirmDeactivate(context, notifier),
                    child: Text(l10n.apiconfigDeactivate),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(l10n.apiconfigEdit),
                  onPressed: () => onEdit(context, config),
                ),
                const SizedBox(width: 4),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.error,
                  ),
                  onPressed: () => _confirmDelete(context, notifier),
                  child: Text(l10n.apiconfigDelete),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeactivate(
    BuildContext context,
    ApiConfigNotifier notifier,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.apiconfigDeactivateConfirm),
        content: Text(l10n.apiconfigDeactivateConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.apiconfigDeactivate),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final err = await notifier.deactivate();
      if (err != null && context.mounted) {
        ProviderScope.containerOf(
          context,
        ).read(appNotifierProvider.notifier).error(err);
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ApiConfigNotifier notifier,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.apiconfigDeleteConfirm),
        content: Text(l10n.apiconfigDeleteConfirmBody(config.provider)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.apiconfigDeleteConfirmYes),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final err = await notifier.delete(config.id);
      if (err != null && context.mounted) {
        ProviderScope.containerOf(
          context,
        ).read(appNotifierProvider.notifier).error(err);
      }
    }
  }

  String _providerLabel(String provider) => switch (provider) {
    'deepseek' => 'DeepSeek',
    'openai' => 'OpenAI',
    'anthropic' => 'Anthropic',
    'google' => 'Google',
    'openrouter' => 'OpenRouter',
    'custom' => 'Custom',
    _ => provider,
  };
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.key_rounded, size: 56, color: colorScheme.outlineVariant),
          const SizedBox(height: 16),
          Text(
            l10n.apiconfigEmptyTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.apiconfigEmptySubtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.apiconfigAdd),
          ),
        ],
      ),
    );
  }
}

// ── Error state ───────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
        ],
      ),
    );
  }
}
