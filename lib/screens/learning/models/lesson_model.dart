import 'package:flutter/material.dart';

enum LessonSectionType {
  text,
  keyPoints,
  cyberPulse,
  safety,
}

class LessonSection {
  final String title;
  final String content;
  final LessonSectionType type;
  final List<String> points;

  const LessonSection({
    required this.title,
    required this.content,
    this.type = LessonSectionType.text,
    this.points = const [],
  });
}

class LearningLesson {
  final String id;
  final String moduleId;
  final String title;
  final String subtitle;
  final String description;
  final String duration;
  final IconData icon;
  final List<LessonSection> sections;

  const LearningLesson({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.duration,
    required this.icon,
    required this.sections,
  });
}