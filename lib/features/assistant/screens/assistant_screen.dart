import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../data/knowledge_base.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _controller = TextEditingController();
  final _messages = <({bool mine, String text})>[];
  bool _busy = false;

  Future<void> _ask() async {
    final q = _controller.text.trim();
    if (q.isEmpty || _busy) return;
    setState(() {
      _messages.add((mine: true, text: q));
      _controller.clear();
      _busy = true;
    });
    final kb = KnowledgeBase(AppDatabase());
    final answer = await kb.answer(q);
    setState(() {
      _messages.add((mine: false, text: answer.text));
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المساعد القرآني')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'مساعد استرجاعي: يجيب من النص القرآني الموثق فقط، ويقول «لا أملك إجابة موثقة» عند غياب المصدر. لا يفتي ولا يدّعي العلم.',
              style: TextStyle(fontSize: 12, color: AppColors.mutedGrey),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? const Center(child: Text('اسأل عن آية أو كلمة قرآنية…'))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (context, i) {
                      final m = _messages[i];
                      return Align(
                        alignment: m.mine
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: Card(
                          color: m.mine ? AppColors.cream : AppColors.palePink,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              m.text,
                              style: const TextStyle(height: 1.8),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_busy) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'اكتب سؤالك…',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _ask(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.send_outlined),
                  onPressed: _ask,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
