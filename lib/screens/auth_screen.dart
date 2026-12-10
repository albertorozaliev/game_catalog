import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../network/app_exception.dart';
import '../state/auth_controller.dart';

bool strongPassword(String value) =>
    value.length >= 8 &&
    RegExp(r'\d').hasMatch(value) &&
    RegExp(r'[^\w\s]').hasMatch(value);

class AuthScreen extends StatefulWidget {
  final bool registration;
  const AuthScreen({super.key, this.registration = false});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!(form.currentState?.validate() ?? false)) return;
    final from = GoRouterState.of(context).uri.queryParameters['from'];
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final auth = context.read<AuthController>();
      if (widget.registration) {
        await auth.register(name.text, email.text, password.text);
      } else {
        await auth.login(email.text, password.text);
      }
      if (!mounted) return;
      context.go(
        from != null && from.startsWith('/') && !from.startsWith('//')
            ? from
            : '/games',
      );
    } on AppException catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.registration ? 'Регистрация' : 'Вход')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: form,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              if (context.watch<AuthController>().sessionMessage
                  case final message?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(message),
                ),
              if (widget.registration)
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Имя'),
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Укажите имя' : null,
                ),
              TextFormField(
                controller: email,
                decoration: const InputDecoration(labelText: 'Почта'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v?.contains('@') ?? false)
                    ? null
                    : 'Укажите корректную почту',
              ),
              TextFormField(
                controller: password,
                onFieldSubmitted: (_) {
                  if (!busy) submit();
                },
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Пароль',
                  errorMaxLines: 3,
                ),
                autovalidateMode: widget.registration
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                validator: (v) => widget.registration
                    ? (strongPassword(v ?? '')
                          ? null
                          : 'Минимум 8 символов, цифра и специальный символ')
                    : ((v?.isEmpty ?? true) ? 'Укажите пароль' : null),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Text(
                  busy
                      ? 'Подождите...'
                      : widget.registration
                      ? 'Зарегистрироваться'
                      : 'Войти',
                ),
              ),
              TextButton(
                onPressed: () {
                  final from = GoRouterState.of(
                    context,
                  ).uri.queryParameters['from'];
                  context.go(
                    '${widget.registration ? '/login' : '/register'}${from == null ? '' : '?from=${Uri.encodeComponent(from)}'}',
                  );
                },
                child: Text(
                  widget.registration
                      ? 'Уже есть аккаунт? Войти'
                      : 'Создать аккаунт',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
