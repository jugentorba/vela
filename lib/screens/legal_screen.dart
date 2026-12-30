import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/common.dart';

enum LegalDoc { terms, acceptableUse, privacy, copyright }

class LegalSection {
  final String heading;
  final String body;

  const LegalSection(this.heading, this.body);
}

class LegalContent {
  final String title;
  final String updated;
  final List<LegalSection> sections;

  const LegalContent({required this.title, required this.updated, required this.sections});
}

const String kContactEmail = 'support@vela.app';

LegalContent legalContentFor(LegalDoc doc) {
  switch (doc) {
    case LegalDoc.terms:
      return const LegalContent(
        title: 'Terms of Use',
        updated: 'Last updated: 23 December 2026',
        sections: [
          LegalSection('1. What Vela is',
              'Vela is a neutral media player, library organizer, and playback client. Vela does not provide, host, sell, curate, or distribute any films, television episodes, channels, streams, addons, playlists, or credentials. The app is empty when you install it.'),
          LegalSection('2. Your sources, your responsibility',
              'You choose and add every source yourself — for example an addon manifest link, an M3U playlist, or a compatible account. You are solely responsible for making sure you have the right to access and view each source and the content it plays. Only add sources you own or are authorized to use.'),
          LegalSection('3. Acceptable use',
              'You agree not to use Vela to infringe copyrights or other rights, to access unauthorized streams, to break any law, or to harm others. Vela includes no torrent/P2P engine, no code-executing plugin runtime, and no ability to download or record remote streams.'),
          LegalSection('4. Third-party addons and services',
              'Addons and sources are operated by third parties, not by Vela. We do not endorse them and are not responsible for their content, availability, security, or terms. Requests for catalogs, subtitles, and streams are made by your device directly to those third parties.'),
          LegalSection('5. Paid features',
              'Any paid version, unlock, or subscription is sold through the store you downloaded the app from (for example the Apple App Store or Google Play), and that store handles billing, refunds, and taxes under its own terms.'),
          LegalSection('6. No warranty',
              'Vela is provided "as is" and "as available", without warranties of any kind, to the extent permitted by law. Your source hardware, networks, and third-party addons may not always work.'),
          LegalSection('7. Limitation of liability',
              'To the maximum extent permitted by law, Vela and its developers are not liable for indirect, incidental, or consequential damages, or for losses arising from third-party sources, content, or claims relating to material you choose to access.'),
          LegalSection('8. Changes and termination',
              'We may update these Terms as the app evolves. A current version is always available inside the app. You may stop using Vela at any time and delete it.'),
          LegalSection('9. Contact',
              'Questions about these Terms: $kContactEmail'),
        ],
      );
    case LegalDoc.acceptableUse:
      return const LegalContent(
        title: 'Acceptable Use',
        updated: 'Last updated: 23 December 2026',
        sections: [
          LegalSection('The short version',
              'Vela is an empty player and library. What you watch depends on the sources you add. Only add sources you own or are authorized to access.'),
          LegalSection('You must not use Vela to:',
              '• Access, stream, or share copyrighted movies, shows, channels, or live events without the rightsholder\'s permission.\n'
                  '• Break the terms of service of any streaming service, IPTV provider, or website.\n'
                  '• Distribute malware, infringe trademarks, or violate anyone\'s privacy or other rights.\n'
                  '• Circumvent technical protection measures (DRM). Vela does not play DRM-protected commercial streams.'),
          LegalSection('What Vela does not include',
              'No bundled addons, catalogs, channels, or providers; no addon directory; no built-in debrid service; no torrent/P2P streaming; no JavaScript plugin execution; no downloading or recording of remote streams; no DRM circumvention.'),
          LegalSection('Respecting the app',
              'Do not attempt to bypass the app\'s purchase model, misuse store refunds, or resell access to the app or its sync service without permission.'),
          LegalSection('Rights holder requests',
              'If you believe content accessed through a third-party addon infringes your rights, contact $kContactEmail. We do not host or control third-party sources, but we take reports seriously.'),
        ],
      );
    case LegalDoc.privacy:
      return const LegalContent(
        title: 'Privacy Policy',
        updated: 'Last updated: 23 December 2026',
        sections: [
          LegalSection('Local-first by design',
              'Vela stores your addons, playlist links, library, watch history, progress, settings, and progress data locally on your device. Source URLs and any credentials inside them are stored on-device and are never sent to our servers.'),
          LegalSection('Requests to third-party addons',
              'When you add a source, browse a catalog, press Play, or load subtitles, your device contacts the addon or server you added directly. That third party can see your IP address and request details, just as it would in a web browser. Their privacy practices are their own.'),
          LegalSection('Encrypted sync (when enabled)',
              'If you choose to create an account and turn on sync, Vela syncs your addons, library, progress, and settings so they are available on your other devices. Sync data is end-to-end encrypted on your devices: our servers store encrypted data and cannot read your source links, credentials, library, or history.'),
          LegalSection('Password reset emails',
              'If you request a password reset, Vela\'s sync server receives your account email address to look up the account and sends a one-time 6-digit code to that address through our email delivery provider (Brevo). Your email address and the code are shared with that provider only to deliver this message. We do not use your email address for marketing.'),
          LegalSection('What we do not do',
              'We do not sell personal data. We do not show ads. We do not collect telemetry tied to the sources or titles you view. No analytics or crash data is sent unless you explicitly opt in.'),
          LegalSection('Playback and video',
              'Playback traffic goes directly between your device and the source you selected. Vela\'s servers are not involved in streaming, and we never receive or store the videos you watch.'),
          LegalSection('Data retention and deletion',
              'Local data stays until you clear it in the app or uninstall Vela. If you use sync, deleting your account deletes the encrypted sync data from our servers. If you delete the account in-app, local data remains on your device until you clear it or uninstall.'),
          LegalSection('Children',
              'Vela is not directed at children and does not knowingly collect personal information from children.'),
          LegalSection('Contact',
              'Privacy questions: $kContactEmail'),
        ],
      );
    case LegalDoc.copyright:
      return const LegalContent(
        title: 'Copyright & Takedowns',
        updated: 'Last updated: 23 December 2026',
        sections: [
          LegalSection('Vela does not host or provide content',
              'Vela is a neutral software client. It does not host, store, index, provide, or distribute any audio or video content, addons, playlists, channels, or credentials. It ships empty and plays only the sources a user chooses to add.'),
          LegalSection('Where content comes from',
              'Streams, catalogs, and subtitles are supplied by third-party addons or playlists that users install themselves. Vela has no affiliation with, and does not control, those third parties.'),
          LegalSection('Reporting infringing sources',
              'If you are a rights holder and believe a source available through a third-party addon or playlist infringes your copyright, email $kContactEmail with: (1) your name and contact information; (2) the title and the specific source/addon link concerned; (3) a statement that you own the right or are authorized to act for the owner; and (4) a statement that the information is accurate. We do not control third-party sources, but we will investigate reports and block or remove any addon referenced through an official app channel where appropriate.'),
          LegalSection('Counter-notice',
              'If you believe a report was mistaken, contact the same address with your details and the basis for your belief.'),
          LegalSection('Store-level notices',
              'You can also report copyright issues through the Apple App Store or Google Play listing for Vela.'),
        ],
      );
  }
}

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.doc});

  final LegalDoc doc;

  @override
  Widget build(BuildContext context) {
    final content = legalContentFor(doc);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onDark: false,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(content.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 40),
                children: [
                  Text(content.updated, style: TextStyle(fontSize: 11.5, color: VelaColors.faint, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  for (final s in content.sections) ...[
                    Text(s.heading, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: VelaColors.text)),
                    const SizedBox(height: 6),
                    Text(s.body, style: TextStyle(fontSize: 13.5, height: 1.6, color: VelaColors.muted)),
                    const SizedBox(height: 20),
                  ],
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: VelaColors.accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: VelaColors.accent.withValues(alpha: 0.22)),
                    ),
                    child: Text(
                      'Vela ships empty. It does not provide, host, or endorse any content or third-party sources.',
                      style: TextStyle(fontSize: 12.5, height: 1.45, color: VelaColors.accentText),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
