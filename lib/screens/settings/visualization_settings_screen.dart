import 'package:flutter/material.dart';

class VisualizationSettingsScreen extends StatefulWidget {
  const VisualizationSettingsScreen({super.key});

  @override
  State<VisualizationSettingsScreen> createState() =>
      _VisualizationSettingsScreenState();
}

class _VisualizationSettingsScreenState
    extends State<VisualizationSettingsScreen> {
  bool _animations = true;
  bool _liveGraphs = true;
  bool _grid = true;
  bool _labels = true;

  String _chartMode = 'Detailed';

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  bool get _isDark => _theme.brightness == Brightness.dark;

  Color get _background => _theme.scaffoldBackgroundColor;

  Color get _card => _colors.surface;

  Color get _field => _isDark
      ? const Color(0xFF151E31)
      : const Color(0xFFF0F4F5);

  Color get _accent => _colors.primary;

  Color get _text => _colors.onSurface;

  Color get _muted => _colors.onSurface.withValues(alpha: .62);

  Color get _border => _colors.onSurface.withValues(
        alpha: _isDark ? .055 : .10,
      );

  Color get _dividerColor => _colors.onSurface.withValues(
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
          'Visualization',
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
            'DISPLAY',
            [
              _switch(
                'Live Graphs',
                'Update signal visualizations in real time.',
                _liveGraphs,
                (v) => setState(() => _liveGraphs = v),
              ),

              _divider(),

              _switch(
                'Animations',
                'Use smooth transitions in signal visualizations.',
                _animations,
                (v) => setState(() => _animations = v),
              ),

              _divider(),

              _switch(
                'Graph Grid',
                'Display reference grid lines.',
                _grid,
                (v) => setState(() => _grid = v),
              ),

              _divider(),

              _switch(
                'Data Labels',
                'Show values and labels on visualization points.',
                _labels,
                (v) => setState(() => _labels = v),
              ),
            ],
          ),

          const SizedBox(height: 22),

          _section(
            'GRAPH DETAIL',
            [
              RadioListTile<String>(
                value: 'Compact',
                groupValue: _chartMode,
                activeColor: _accent,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                ),
                title: Text(
                  'Compact',
                  style: TextStyle(
                    color: _text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Simplified visualization',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                  ),
                ),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _chartMode = v);
                  }
                },
              ),

              RadioListTile<String>(
                value: 'Detailed',
                groupValue: _chartMode,
                activeColor: _accent,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                ),
                title: Text(
                  'Detailed',
                  style: TextStyle(
                    color: _text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'More information for research analysis',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                  ),
                ),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _chartMode = v);
                  }
                },
              ),
            ],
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
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _accent.withValues(alpha: .12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.bar_chart_outlined,
            color: _accent,
            size: 30,
          ),

          const SizedBox(height: 13),

          Text(
            'Signal Visualization',
            style: TextStyle(
              color: _text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Customize how CyberPulse displays live signal and research data.',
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
      crossAxisAlignment: CrossAxisAlignment.start,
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
            borderRadius: BorderRadius.circular(19),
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
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      activeThumbColor: _accent,
      activeTrackColor: _accent.withValues(
        alpha: _isDark ? .35 : .25,
      ),
      inactiveThumbColor: _isDark
          ? const Color(0xFF9AA5B5)
          : const Color(0xFF7A8794),
      inactiveTrackColor: _isDark
          ? const Color(0xFF263248)
          : const Color(0xFFD7DEE2),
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
      indent: 15,
      endIndent: 15,
      color: _dividerColor,
    );
  }
}