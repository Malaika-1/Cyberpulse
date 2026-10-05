import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class ResearchSettingsScreen extends StatefulWidget {
  const ResearchSettingsScreen({super.key});

  @override
  State<ResearchSettingsScreen> createState() =>
      _ResearchSettingsScreenState();
}

class _ResearchSettingsScreenState
    extends State<ResearchSettingsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  bool _saving = false;
  bool _technicalDetails = true;
  bool _rawData = true;
  bool _experimentMetadata = true;
  bool _anomalyDetection = true;

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  bool get _isDark =>
      _theme.brightness == Brightness.dark;

  Color get _background =>
      _theme.scaffoldBackgroundColor;

  Color get _card => _colors.surface;

  Color get _field => _isDark
      ? const Color(0xFF151E31)
      : const Color(0xFFF0F4F5);

  Color get _accent => _colors.primary;

  Color get _text => _colors.onSurface;

  Color get _muted =>
      _colors.onSurface.withValues(alpha: .62);

  Color get _border =>
      _colors.onSurface.withValues(
        alpha: _isDark ? .055 : .10,
      );

  Color get _dividerColor =>
      _colors.onSurface.withValues(
        alpha: _isDark ? .045 : .08,
      );

  Future<void> _save() async {
    final user = _auth.currentUser;

    if (user == null) return;

    try {
      setState(() => _saving = true);

      await _database
          .ref('users/${user.uid}/researchSettings')
          .set({
        'technicalDetails': _technicalDetails,
        'rawData': _rawData,
        'experimentMetadata': _experimentMetadata,
        'anomalyDetection': _anomalyDetection,
        'updatedAt': ServerValue.timestamp,
      });

      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Research settings saved.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _card,
          action: SnackBarAction(
            label: 'OK',
            textColor: _accent,
            onPressed: () {},
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Unable to save research settings.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _isDark
              ? const Color(0xFF7F1D1D)
              : const Color(0xFFD32F2F),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _text,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Research Settings',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          22,
          10,
          22,
          35,
        ),
        children: [
          _hero(),

          const SizedBox(height: 22),

          _section(
            'RESEARCH VIEW',
            [
              _switch(
                Icons.code_outlined,
                'Technical Details',
                'Show detailed protocol and signal information.',
                _technicalDetails,
                (v) => setState(
                  () => _technicalDetails = v,
                ),
              ),

              _divider(),

              _switch(
                Icons.data_object_outlined,
                'Raw Data',
                'Allow detailed raw signal data in research views.',
                _rawData,
                (v) => setState(
                  () => _rawData = v,
                ),
              ),

              _divider(),

              _switch(
                Icons.science_outlined,
                'Experiment Metadata',
                'Include experiment parameters and research notes.',
                _experimentMetadata,
                (v) => setState(
                  () => _experimentMetadata = v,
                ),
              ),

              _divider(),

              _switch(
                Icons.radar_outlined,
                'Anomaly Detection',
                'Enable research-oriented anomaly and pattern analysis.',
                _anomalyDetection,
                (v) => setState(
                  () => _anomalyDetection = v,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor:
                    _isDark
                        ? Colors.black
                        : Colors.white,
                disabledBackgroundColor:
                    _accent.withValues(alpha: .45),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),
              child: _saving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child:
                          CircularProgressIndicator(
                        color: _isDark
                            ? Colors.black
                            : Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Save Research Settings',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: _accent.withValues(alpha: .12),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.science_outlined,
            color: _accent,
            size: 30,
          ),

          const SizedBox(height: 13),

          Text(
            'Research Workspace',
            style: TextStyle(
              color: _text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Configure how much technical and experimental information is displayed in your student/researcher workspace.',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    String title,
    List<Widget> children,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: _muted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),

        const SizedBox(height: 9),

        Container(
          decoration: BoxDecoration(
            color: _card,
            borderRadius:
                BorderRadius.circular(19),
            border: Border.all(
              color: _border,
            ),
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _switch(
    IconData icon,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 5,
      ),

      leading: Icon(
        icon,
        color: _accent,
      ),

      title: Text(
        title,
        style: TextStyle(
          color: _text,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),

      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: _muted,
          fontSize: 10,
        ),
      ),

      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: _accent,
        activeTrackColor:
            _accent.withValues(alpha: .30),
        inactiveThumbColor:
            _muted,
        inactiveTrackColor:
            _muted.withValues(alpha: .18),
      ),
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 55,
      color: _dividerColor,
    );
  }
}