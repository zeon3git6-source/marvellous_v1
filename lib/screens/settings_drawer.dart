import 'package:flutter/material.dart';

class SettingsDrawer extends StatelessWidget {
  const SettingsDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            Text(
              '设置',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            _SettingsTile(title: '账户管理', icon: Icons.person_outline),
            _SettingsTile(title: '填写资料', icon: Icons.edit_note_outlined),
            _SettingsTile(title: '订阅套餐', icon: Icons.workspace_premium_outlined),
            _SettingsTile(title: '设置语言', icon: Icons.language_outlined),
            _SettingsTile(title: '主题设置', icon: Icons.dark_mode_outlined),
            Divider(),
            _LogoutTile(),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () => _showSettingsSheet(context, title),
    );
  }

  void _showSettingsSheet(BuildContext context, String title) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          maxChildSize: 0.9,
          initialChildSize: 0.5,
          builder: (context, controller) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  const Text('这里是预留的设置内容，占位文本用于后续填充。'),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      controller: controller,
                      itemCount: 8,
                      itemBuilder: (context, index) => ListTile(
                        title: Text('占位项 ${index + 1}'),
                        subtitle: const Text('未来可在此补充详细设置内容。'),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _LogoutTile extends StatelessWidget {
  const _LogoutTile();

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.logout),
      title: const Text('退出登录'),
      onTap: () {
        Navigator.of(context)
          ..pop()
          ..pop();
      },
    );
  }
}