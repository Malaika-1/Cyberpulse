import 'package:flutter/material.dart';

class ExperimentSettingsScreen extends StatefulWidget {
  const ExperimentSettingsScreen({super.key});

  @override
  State<ExperimentSettingsScreen> createState() =>
      _ExperimentSettingsScreenState();
}

class _ExperimentSettingsScreenState
    extends State<ExperimentSettingsScreen> {
  bool _autoMetadata = true;
  bool _timestamp = true;
  bool _saveResults = true;
  bool _confirmActions = true;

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
        title: Text(
          'Experiment Settings',
          style: TextStyle(
            color: _text,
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
            'EXPERIMENT RECORDING',
            [
              _switch(
                Icons.description_outlined,
                'Automatic Metadata',
                'Attach experiment information automatically.',
                _autoMetadata,
                (v) => setState(
                  () => _autoMetadata = v,
                ),
              ),

              _divider(),

              _switch(
                Icons.schedule_outlined,
                'Record Timestamps',
                'Add timestamps to experiment events.',
                _timestamp,
                (v) => setState(
                  () => _timestamp = v,
                ),
              ),

              _divider(),

              _switch(
                Icons.save_outlined,
                'Save Results',
                'Automatically save completed experiment results.',
                _saveResults,
                (v) => setState(
                  () => _saveResults = v,
                ),
              ),

              _divider(),

              _switch(
                Icons.warning_amber_outlined,
                'Confirm Sensitive Actions',
                'Require confirmation before controlled experiment actions.',
                _confirmActions,
                (v) => setState(
                  () => _confirmActions = v,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _field,
              borderRadius:
                  BorderRadius.circular(17),
              border: Border.all(
                color: _accent.withValues(alpha: .08),
              ),
            ),
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.science_outlined,
                  color: _accent,
                ),

                const SizedBox(width: 11),

                Expanded(
                  child: Text(
                    'Experiment settings affect research records and presentation. They do not override device authorization or safety restrictions.',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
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
            Icons.science,
            color: _accent,
            size: 30,
          ),

          const SizedBox(height: 13),

          Text(
            'Experiment Workspace',
            style: TextStyle(
              color: _text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Configure how research experiments are recorded and documented.',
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
    return SwitchListTile(
      activeThumbColor: _accent,
      activeTrackColor:
          _accent.withValues(alpha: .25),
      inactiveThumbColor: _muted,
      inactiveTrackColor: _field,
      secondary: Icon(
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
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 65,
      color: _dividerColor,
    );
  }
}