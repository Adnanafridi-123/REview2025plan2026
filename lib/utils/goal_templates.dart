import 'constants.dart';

/// Pre-defined goal templates for quick goal creation
/// Users can select these templates and customize them
class GoalTemplates {
  /// Get all available templates organized by category
  static Map<String, List<GoalTemplate>> getAllTemplates() {
    return {
      'Health & Fitness': healthTemplates,
      'Career & Work': careerTemplates,
      'Finance': financeTemplates,
      'Personal Growth': personalTemplates,
      'Learning': learningTemplates,
      'Relationships': relationshipTemplates,
    };
  }

  /// Health & Fitness goal templates
  static final List<GoalTemplate> healthTemplates = [
    GoalTemplate(
      name: 'Lose Weight',
      category: 'Health',
      description: 'Achieve my target weight through healthy eating and exercise',
      icon: '⚖️',
      suggestedMilestones: [
        'Create a meal plan',
        'Start workout routine',
        'Lose first 2kg',
        'Reach halfway point',
        'Achieve target weight',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
    GoalTemplate(
      name: 'Run a Marathon',
      category: 'Fitness',
      description: 'Train and complete a full marathon (42.195 km)',
      icon: '🏃',
      suggestedMilestones: [
        'Run 5km without stopping',
        'Complete a 10km run',
        'Run a half marathon',
        'Complete training plan',
        'Finish the marathon',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
    GoalTemplate(
      name: 'Exercise 3x Per Week',
      category: 'Fitness',
      description: 'Maintain a consistent exercise routine',
      icon: '💪',
      suggestedMilestones: [
        'Complete first week',
        'Complete first month',
        '3 months consistency',
        '6 months streak',
      ],
      suggestedTargetValue: 156, // 3 times per week for 52 weeks
      priority: 'Medium',
    ),
    GoalTemplate(
      name: 'Drink 8 Glasses of Water Daily',
      category: 'Health',
      description: 'Stay hydrated by drinking enough water every day',
      icon: '💧',
      suggestedMilestones: [
        '7 days streak',
        '30 days streak',
        '90 days streak',
      ],
      suggestedTargetValue: 365,
      priority: 'Medium',
    ),
    GoalTemplate(
      name: 'Sleep 8 Hours Every Night',
      category: 'Health',
      description: 'Improve sleep quality and duration',
      icon: '😴',
      suggestedMilestones: [
        'Establish bedtime routine',
        '7 days of good sleep',
        '30 days consistency',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
  ];

  /// Career & Work goal templates
  static final List<GoalTemplate> careerTemplates = [
    GoalTemplate(
      name: 'Get a Promotion',
      category: 'Career',
      description: 'Advance to the next level in my career',
      icon: '📈',
      suggestedMilestones: [
        'Discuss goals with manager',
        'Take on new responsibilities',
        'Complete key project',
        'Apply for promotion',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
    GoalTemplate(
      name: 'Learn a New Skill',
      category: 'Career',
      description: 'Master a new professional skill',
      icon: '🎓',
      suggestedMilestones: [
        'Research and choose skill',
        'Find learning resources',
        'Complete beginner level',
        'Build a project',
        'Achieve proficiency',
      ],
      suggestedTargetValue: 100,
      priority: 'Medium',
    ),
    GoalTemplate(
      name: 'Start a Side Business',
      category: 'Career',
      description: 'Launch and grow a side business',
      icon: '🚀',
      suggestedMilestones: [
        'Validate business idea',
        'Create business plan',
        'Launch MVP',
        'Get first customer',
        'Reach profitability',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
    GoalTemplate(
      name: 'Build Professional Network',
      category: 'Career',
      description: 'Expand my professional connections',
      icon: '🤝',
      suggestedMilestones: [
        'Update LinkedIn profile',
        'Attend 5 networking events',
        'Connect with 50 professionals',
        'Build 10 meaningful relationships',
      ],
      suggestedTargetValue: 50,
      priority: 'Medium',
    ),
  ];

  /// Finance goal templates
  static final List<GoalTemplate> financeTemplates = [
    GoalTemplate(
      name: 'Build Emergency Fund',
      category: 'Finance',
      description: 'Save 6 months of expenses for emergencies',
      icon: '🏦',
      suggestedMilestones: [
        'Calculate target amount',
        'Save 1 month expenses',
        'Save 3 months expenses',
        'Reach 6 months goal',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
    GoalTemplate(
      name: 'Pay Off Debt',
      category: 'Finance',
      description: 'Become debt-free',
      icon: '💳',
      suggestedMilestones: [
        'List all debts',
        'Create payment plan',
        'Pay off smallest debt',
        'Reach 50% paid off',
        'Become debt-free',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
    GoalTemplate(
      name: 'Save for Investment',
      category: 'Finance',
      description: 'Build investment capital',
      icon: '📊',
      suggestedMilestones: [
        'Set savings goal',
        'Reach 25% of goal',
        'Reach 50% of goal',
        'Reach 75% of goal',
        'Complete savings goal',
      ],
      suggestedTargetValue: 100000,
      priority: 'Medium',
    ),
    GoalTemplate(
      name: 'Create Budget & Stick to It',
      category: 'Finance',
      description: 'Master personal budgeting',
      icon: '📝',
      suggestedMilestones: [
        'Track all expenses for a month',
        'Create monthly budget',
        'Follow budget for 3 months',
        'Optimize and refine budget',
      ],
      suggestedTargetValue: 100,
      priority: 'Medium',
    ),
  ];

  /// Personal Growth goal templates
  static final List<GoalTemplate> personalTemplates = [
    GoalTemplate(
      name: 'Read 12 Books',
      category: 'Personal',
      description: 'Read one book per month',
      icon: '📚',
      suggestedMilestones: [
        'Finish first book',
        'Read 3 books',
        'Read 6 books',
        'Read 9 books',
        'Complete 12 books',
      ],
      suggestedTargetValue: 12,
      priority: 'Medium',
    ),
    GoalTemplate(
      name: 'Practice Meditation Daily',
      category: 'Personal',
      description: 'Build a daily meditation habit',
      icon: '🧘',
      suggestedMilestones: [
        '7 days streak',
        '30 days streak',
        '90 days streak',
        '180 days streak',
      ],
      suggestedTargetValue: 365,
      priority: 'Medium',
    ),
    GoalTemplate(
      name: 'Learn a New Language',
      category: 'Personal',
      description: 'Become conversational in a new language',
      icon: '🌍',
      suggestedMilestones: [
        'Complete beginner course',
        'Learn 500 words',
        'Have first conversation',
        'Watch movie without subtitles',
        'Achieve conversational fluency',
      ],
      suggestedTargetValue: 100,
      priority: 'Medium',
    ),
    GoalTemplate(
      name: 'Write a Journal Daily',
      category: 'Personal',
      description: 'Document thoughts and experiences every day',
      icon: '✍️',
      suggestedMilestones: [
        'Write for 7 days',
        'Write for 30 days',
        'Write for 100 days',
        'Complete full year',
      ],
      suggestedTargetValue: 365,
      priority: 'Low',
    ),
  ];

  /// Learning goal templates
  static final List<GoalTemplate> learningTemplates = [
    GoalTemplate(
      name: 'Complete Online Course',
      category: 'Education',
      description: 'Finish a professional online course',
      icon: '🎯',
      suggestedMilestones: [
        'Enroll in course',
        'Complete 25% of content',
        'Complete 50% of content',
        'Complete 75% of content',
        'Earn certificate',
      ],
      suggestedTargetValue: 100,
      priority: 'Medium',
    ),
    GoalTemplate(
      name: 'Learn to Code',
      category: 'Education',
      description: 'Learn programming from scratch',
      icon: '💻',
      suggestedMilestones: [
        'Choose programming language',
        'Complete basics tutorial',
        'Build first project',
        'Contribute to open source',
        'Build portfolio project',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
    GoalTemplate(
      name: 'Get Professional Certification',
      category: 'Education',
      description: 'Earn a recognized professional certification',
      icon: '🏅',
      suggestedMilestones: [
        'Research certification requirements',
        'Create study plan',
        'Complete study materials',
        'Take practice exams',
        'Pass certification exam',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
  ];

  /// Relationship goal templates
  static final List<GoalTemplate> relationshipTemplates = [
    GoalTemplate(
      name: 'Quality Time with Family',
      category: 'Relationships',
      description: 'Spend more meaningful time with family',
      icon: '👨‍👩‍👧‍👦',
      suggestedMilestones: [
        'Plan weekly family dinner',
        'Organize monthly outing',
        'Plan family vacation',
        'Create family traditions',
      ],
      suggestedTargetValue: 52,
      priority: 'High',
    ),
    GoalTemplate(
      name: 'Reconnect with Old Friends',
      category: 'Relationships',
      description: 'Rebuild old friendships',
      icon: '👋',
      suggestedMilestones: [
        'List old friends to contact',
        'Reach out to 5 friends',
        'Schedule 3 meetups',
        'Establish regular contact',
      ],
      suggestedTargetValue: 10,
      priority: 'Medium',
    ),
    GoalTemplate(
      name: 'Be a Better Partner',
      category: 'Relationships',
      description: 'Strengthen romantic relationship',
      icon: '❤️',
      suggestedMilestones: [
        'Plan regular date nights',
        'Improve communication',
        'Learn love languages',
        'Plan special surprise',
      ],
      suggestedTargetValue: 100,
      priority: 'High',
    ),
  ];
}

/// Goal template model
class GoalTemplate {
  final String name;
  final String category;
  final String description;
  final String icon;
  final List<String> suggestedMilestones;
  final double suggestedTargetValue;
  final String priority;

  const GoalTemplate({
    required this.name,
    required this.category,
    required this.description,
    required this.icon,
    required this.suggestedMilestones,
    required this.suggestedTargetValue,
    required this.priority,
  });
}
