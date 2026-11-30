import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../speech/models.dart';
import 'layout.dart';

const repoUrl = 'https://github.com/elgatito/pl-language-prep';

/// Author, license and source of every bundled photo (assets/photos/photos.json).
final photoCreditsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) async => [
    for (final p
        in (jsonDecode(await rootBundle.loadString('assets/photos/photos.json'))
                as Map)['photos']
            as List)
      p as Map<String, dynamic>,
  ],
);

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final photos = ref.watch(photoCreditsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: PageBody(
        children: [
          SectionCard(
            title: l10n.appTitle,
            children: [Text(l10n.aboutPurpose)],
          ),
          SectionCard(
            title: l10n.aboutPrivacyTitle,
            children: [Text(l10n.aboutPrivacy)],
          ),
          SectionCard(
            title: l10n.aboutDisclaimerTitle,
            children: [Text(l10n.aboutDisclaimer)],
          ),
          SectionCard(
            title: l10n.aboutLicenseTitle,
            children: [
              Text(l10n.aboutLicense),
              const SelectableText(repoUrl),
              OutlinedButton(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: l10n.appTitle,
                ),
                child: Text(l10n.aboutPackages),
              ),
            ],
          ),
          SectionCard(
            title: l10n.aboutSpeechTitle,
            children: [
              for (final m in speechModels)
                Text(
                  '${m.label} · ${m.license}',
                  style: theme.textTheme.bodyMedium,
                ),
              Text(l10n.aboutSpeechNote, style: small),
            ],
          ),
          SectionCard(
            title: l10n.aboutPhotosTitle,
            children: [
              Text(l10n.aboutPhotosNote, style: small),
              for (final p in photos)
                SelectableText(
                  '${p['id']} · ${p['author']} · ${p['license']}\n${p['source']}',
                  style: small,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
