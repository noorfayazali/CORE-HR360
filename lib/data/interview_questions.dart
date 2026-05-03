class InterviewQuestions {
  static const Map<String, Map<String, List<String>>> staticQuestions = {
    'Software Engineer': {
      'L1': [
        'Tell me about yourself and your background.',
        'What are your greatest strengths and weaknesses?',
        'Why do you want to work in this industry?',
        'Describe a project you are proud of.',
        'How do you handle feedback from peers?',
      ],
      'L2': [
        'Explain the concept of Object-Oriented Programming (OOP).',
        'What is the difference between a process and a thread?',
        'How do you handle error handling in your code?',
        'What is your preferred version control workflow?',
        'Describe a time you refactored legacy code.',
      ],
      'L3': [
        'Describe a challenging technical problem you solved.',
        'How would you design a scalable notification system?',
        'Conflict resolution: What if a teammate disagrees with your design?',
        'How do you ensure code quality in your team?',
        'Explain CAP theorem in distributed systems.',
      ],
      'L4': [
        'Where do you see yourself in 5 years?',
        'Describe a time you demonstrated leadership.',
        'How do you handle tight deadlines and pressure?',
        'How do you mentor junior developers?',
        'What is your strategy for technical debt management?',
      ]
    },
    'Business Analyst': {
      'L1': [
        'Tell me about yourself and your interest in analytics.',
        'What are your greatest strengths as an analyst?',
        'Why do you want to work as a Business Analyst?',
        'What tools have you used for data analysis?',
        'Describe a time you had to present data to non-technical people.',
      ],
      'L2': [
        'What is the difference between a functional and non-functional requirement?',
        'How do you handle changes to requirements late in the project?',
        'Explain what a SWOT analysis is.',
        'How do you validate requirements with stakeholders?',
        'Describe a process improvement you implemented.',
      ],
      'L3': [
        'Describe a time you had to deal with a difficult stakeholder.',
        'How do you prioritize requirements when stakeholders have conflicting needs?',
        'Explain a complex data modeling challenge you solved.',
        'How do you measure the ROI of a feature?',
        'Describe your experience with agile methodologies.',
      ],
      'L4': [
        'How do you measure the success of a project?',
        'Describe a time you led a team through a significant change.',
        'How do you stay updated with the latest industry trends?',
        'What is your approach to risk management?',
        'How do you align business goals with technical constraints?',
      ]
    },
    'HR': {
      'L1': [
        'Tell me about yourself.',
        'Why are you interested in Human Resources?',
        'What are your key strengths in people management?',
        'How do you handle confidential information?',
        'What do you know about our company culture?',
      ],
      'L2': [
        'How would you handle a conflict between two employees?',
        'What is your approach to recruitment and selection?',
        'Explain the importance of company culture.',
        'How do you stay updated with labor laws?',
        'Describe a difficult conversation you had with an employee.',
      ],
      'L3': [
        'How do you handle confidential information at an executive level?',
        'Describe a time you had to implement a difficult policy.',
        'How do you measure employee engagement?',
        'What is your strategy for diversity and inclusion?',
        'How do you handle a underperforming manager?',
      ],
      'L4': [
        'What is your strategy for talent retention?',
        'How do you align HR strategy with business goals?',
        'Describe a time you led a major organizational change.',
        'How do you calculate the cost of turnover?',
        'What is the future of HR?',
      ]
    },
    'General': {
      'L1': [
        'Tell me about yourself.',
        'What are your strengths and weaknesses?',
        'Why do you want this job?',
        'What motivates you?',
        'Where do you see yourself in 3 years?',
      ],
      'L2': [
        'Describe a challenging situation you faced at work.',
        'How do you prioritize your tasks?',
        'Give an example of a time you worked in a team.',
        'How do you handle stress?',
        'Describe a time you failed and what you learned.',
      ],
      'L3': [
        'Describe a time you demonstrated leadership.',
        'How do you handle constructive criticism?',
        'What motivates you to lead others?',
        'How do you delegate tasks?',
        'Describe a complex problem you solved.',
      ],
      'L4': [
        'Where do you see yourself in 5 years?',
        'What are your long-term career goals?',
        'How do you handle high-pressure situations?',
        'What is your leadership style?',
        'How do you drive innovation?',
      ]
    }
  };

  static List<String> getQuestions(String role, String level) {
    return staticQuestions[role]?[level] ?? staticQuestions['General']?[level] ?? [];
  }
}
