import 'package:flutter/material.dart';

import '../cloud/cloud_config.dart';
import '../cloud/study_cloud_controller.dart';
import '../design.dart';
import '../study_data.dart';

class CloudAccountPage extends StatefulWidget {
  const CloudAccountPage({
    super.key,
    required this.cloud,
    required this.clock,
  });

  final StudyCloudController cloud;
  final CampusClock clock;

  @override
  State<CloudAccountPage> createState() => _CloudAccountPageState();
}

class _CloudAccountPageState extends State<CloudAccountPage> {
  final _name = TextEditingController(text: 'Mwijay Davie');
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String okMessage) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
      if (mounted) setState(() => _message = okMessage);
    } catch (e) {
      if (mounted) {
        setState(() => _message = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cloud Sync & AI')),
    body: SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: widget.cloud,
        builder: (context, _) {
          final user = widget.cloud.user;
          return DeskPage(
            clock: widget.clock,
            children: [
              DeskHero(
                title: user != null ? 'Cloud synced' : 'StudyDesk Cloud',
                caption: 'FIREBASE · CLOUDINARY · EC2 N8N',
                subtitle: user != null
                    ? 'Signed in as ${user.email ?? user.displayName ?? user.uid}. Notes, study checklist, and Cloudinary files sync with the Web PWA.'
                    : 'Optional sign-in to sync your study progress and Cloudinary documents between your Android APK and Web workspace.',
                meta:
                    'Project ${StudyCloudConfig.firebaseProjectId} · Preset ${StudyCloudConfig.cloudinaryUploadPreset}',
                icon: Icons.cloud_done_outlined,
                background: blue.surface,
                accent: blue.ink,
              ),
              const SizedBox(height: 12),
              if (widget.cloud.initError case final err?) ...[
                DeskCard(
                  color: danger.surface,
                  border: danger.surface,
                  child: Text(err, style: deskType(context, 12, color: danger.ink)),
                ),
                const SizedBox(height: 10),
              ],
              if (_message case final msg?) ...[
                DeskCard(
                  color: sky.surface,
                  border: sky.surface,
                  child: Text(msg, style: deskType(context, 12, color: sky.ink)),
                ),
                const SizedBox(height: 10),
              ],
              if (user != null) ...[
                DeskCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle(
                        'Connected services',
                        'Active on this Android build.',
                      ),
                      const SizedBox(height: 8),
                      MetaLabel(
                        Icons.verified_user_outlined,
                        'Account: ${user.email ?? user.uid}',
                      ),
                      const SizedBox(height: 6),
                      MetaLabel(
                        Icons.cloud_upload_outlined,
                        'Cloudinary vault: ${widget.cloud.documents.length} synced file(s)',
                      ),
                      const SizedBox(height: 6),
                      const MetaLabel(
                        Icons.auto_awesome_outlined,
                        'EC2 n8n AI Hub: Ready (Swanglish & English)',
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _run(
                                widget.cloud.signOut,
                                'Signed out. Offline study materials remain available.',
                              ),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Sign out'),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                DeskCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _run(
                                widget.cloud.signInWithGoogle,
                                'Signed in with Google.',
                              ),
                        icon: const Icon(Icons.login_rounded),
                        label: const Text('Continue with Google'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Sign in'),
                            selected: !_register,
                            onSelected: (_) => setState(() => _register = false),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Create account'),
                            selected: _register,
                            onSelected: (_) => setState(() => _register = true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_register) ...[
                        TextField(
                          controller: _name,
                          decoration: const InputDecoration(
                            labelText: 'Display name',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _password,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password (min 6 chars)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        onPressed: _busy
                            ? null
                            : () => _run(
                                () => _register
                                    ? widget.cloud.registerWithEmail(
                                        _email.text,
                                        _password.text,
                                        displayName: _name.text,
                                      )
                                    : widget.cloud.signInWithEmail(
                                        _email.text,
                                        _password.text,
                                      ),
                                _register
                                    ? 'Account created and synced.'
                                    : 'Signed in to StudyDesk Cloud.',
                              ),
                        child: Text(
                          _busy
                              ? 'Working…'
                              : _register
                              ? 'Create StudyDesk account'
                              : 'Sign in with email',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    ),
  );
}
