class Env {
  Env._();

  static const baseUrl = String.fromEnvironment('BASE_URL');
  static const appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Kepitink',
  );
}
