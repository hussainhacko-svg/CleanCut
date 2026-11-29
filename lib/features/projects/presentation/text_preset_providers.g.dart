// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_preset_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where the app-wide saved text presets are stored.

@ProviderFor(textPresetRepository)
final textPresetRepositoryProvider = TextPresetRepositoryProvider._();

/// Where the app-wide saved text presets are stored.

final class TextPresetRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<TextPresetRepository>,
          TextPresetRepository,
          FutureOr<TextPresetRepository>
        >
    with
        $FutureModifier<TextPresetRepository>,
        $FutureProvider<TextPresetRepository> {
  /// Where the app-wide saved text presets are stored.
  TextPresetRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'textPresetRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$textPresetRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<TextPresetRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TextPresetRepository> create(Ref ref) {
    return textPresetRepository(ref);
  }
}

String _$textPresetRepositoryHash() =>
    r'880e5db529260b44c9590a7aca0b6eae3f3e9efb';

/// User-saved text style presets, newest first (shared by all projects).

@ProviderFor(SavedTextPresets)
final savedTextPresetsProvider = SavedTextPresetsProvider._();

/// User-saved text style presets, newest first (shared by all projects).
final class SavedTextPresetsProvider
    extends $AsyncNotifierProvider<SavedTextPresets, List<TextStylePreset>> {
  /// User-saved text style presets, newest first (shared by all projects).
  SavedTextPresetsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedTextPresetsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedTextPresetsHash();

  @$internal
  @override
  SavedTextPresets create() => SavedTextPresets();
}

String _$savedTextPresetsHash() => r'28f19cfca768c1ebcaecc775c8ec630ca0e67d01';

/// User-saved text style presets, newest first (shared by all projects).

abstract class _$SavedTextPresets
    extends $AsyncNotifier<List<TextStylePreset>> {
  FutureOr<List<TextStylePreset>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<TextStylePreset>>, List<TextStylePreset>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<TextStylePreset>>,
                List<TextStylePreset>
              >,
              AsyncValue<List<TextStylePreset>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
