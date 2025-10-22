import 'dart:async';

import '../models/message.dart';

class MockLearningPlanService {
  static Future<Map<String, dynamic>?> fetchLearningPlan(
    String conversationId,
    Message message,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _mockResponse;
  }

  static Future<String> fetchMockAiReply(Message userMessage) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return 'This is a simulated AI response for demonstration purposes.';
  }
}

extension MockLearningPlanServiceX on MockLearningPlanService {
  Future<Map<String, dynamic>?> fetchLearningPlan(
    String conversationId,
    Message message,
  ) {
    return MockLearningPlanService.fetchLearningPlan(conversationId, message);
  }

  Future<String> fetchMockAiReply(Message message) {
    return MockLearningPlanService.fetchMockAiReply(message);
  }
}

const Map<String, dynamic> _mockResponse = {
  'learning_plan': [
    {
      'day': 1,
      'topic': '向量 (Vectors)',
      'suggestion':
          '学习向量的几何与代数表示、向量加法、标量乘法、点积及其几何意义。建议观看3Blue1Brown第1、2章建立直观认识，然后完成教材课后练习。',
    },
    {
      'day': 2,
      'topic': '矩阵与线性组合 (Matrices and Linear Combinations)',
      'suggestion':
          '学习矩阵-向量乘法，深刻理解 Ax 是 A 的列向量的线性组合。掌握线性组合与生成空间 (Span) 的概念。',
    },
    {
      'day': 3,
      'topic':
          '线性方程组与高斯消元法 (Systems of Linear Equations & Gaussian Elimination)',
      'suggestion':
          '学习将线性方程组表示为增广矩阵，并通过高斯消元法进行行化简，得到行阶梯形。这是核心计算技能，需要大量练习。',
    },
  ],
};
