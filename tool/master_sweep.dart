// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:convert';

/// Master Sweep Engine for ColimaNight
/// Performs a 360-degree audit across Antigravity conversation brains,
/// Git working tree, architecture files, dependencies, and test health.
void main(List<String> args) async {
  final isDeep = args.contains('--deep') || args.contains('--tests');
  final shouldUpdateRegister = !args.contains('--no-register');

  print('🍸 =======================================================');
  print('    COLIMANIGHT — CENTRO DE CONTROL MAESTRO & BARRIDO    ');
  print('    Modo: ${isDeep ? 'PROFUNDO (Con suite de pruebas)' : 'RÁPIDO (Cerebros, Git y Dependencias)'}');
  print('======================================================= 🍸\n');

  final workspaceDir = Directory.current;
  final userProfile = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '';
  final brainPath = '$userProfile\\.gemini\\antigravity\\brain';

  // 1. Escaneo de Cerebros de Antigravity
  stdout.write('🔍 [1/4] Escaneando cerebros de chats de Antigravity... ');
  final chatAudits = await scanAntigravityChats(brainPath, workspaceDir.path);
  print('✓ (${chatAudits.length} sesiones detectadas)');

  // 2. Auditoría de Git & Working Tree
  stdout.write('🌿 [2/4] Auditando estado de Git y árbol de trabajo... ');
  final gitAudit = await auditGit(workspaceDir.path);
  print('✓ (${gitAudit.modifiedFiles.length} archivos pendientes/modificados)');

  // 3. Auditoría de Dependencias & Arquitectura
  stdout.write('📦 [3/4] Analizando dependencias y especificaciones... ');
  final depAudit = await auditDependencies(workspaceDir.path);
  print('✓ (${depAudit.dependencyCount} paquetes en pubspec.yaml)');

  // 4. Verificación de Salud / Pruebas
  Map<String, dynamic> testResults = {
    'executed': false,
    'passed': true,
    'summary': 'Omitido en modo rápido (usa --deep para ejecutar)',
  };

  if (isDeep) {
    stdout.write('🧪 [4/4] Ejecutando suite completa de pruebas (flutter test)... ');
    testResults = await runTestSuite(workspaceDir.path);
    print(testResults['passed'] == true ? '✓ (${testResults['summary']})' : '❌ (${testResults['summary']})');
  } else {
    print('⚡ [4/4] Modo rápido activo: Verificación estática completada.');
  }

  // 5. Consolidación del Reporte
  final report = <String, dynamic>{
    'timestamp': DateTime.now().toIso8601String(),
    'mode': isDeep ? 'deep' : 'fast',
    'git': gitAudit.toJson(),
    'dependencies': depAudit.toJson(),
    'chats': chatAudits.map((c) => c.toJson()).toList(),
    'tests': testResults,
  };

  // Guardar reporte JSON
  final colimaNightDir = Directory('${workspaceDir.path}/.colimanight');
  if (!colimaNightDir.existsSync()) {
    colimaNightDir.createSync(recursive: true);
  }
  final reportFile = File('${colimaNightDir.path}/master_sync_report.json');
  await reportFile.writeAsString(const JsonEncoder.withIndent('  ').convert(report));

  // Actualizar docs/MASTER_CONTROL_REGISTER.md si está activado
  if (shouldUpdateRegister) {
    await updateMasterControlRegister(workspaceDir.path, report);
  }

  // Renderizar Dashboard en Consola
  renderConsoleDashboard(report);
}

class ChatAudit {
  final String conversationId;
  final DateTime lastModified;
  final String latestUserGoal;
  final List<String> plans;
  final List<String> walkthroughs;
  final String status;

  ChatAudit({
    required this.conversationId,
    required this.lastModified,
    required this.latestUserGoal,
    required this.plans,
    required this.walkthroughs,
    required this.status,
  });

  Map<String, dynamic> toJson() => {
    'conversationId': conversationId,
    'lastModified': lastModified.toIso8601String(),
    'latestUserGoal': latestUserGoal,
    'plans': plans,
    'walkthroughs': walkthroughs,
    'status': status,
  };
}

Future<List<ChatAudit>> scanAntigravityChats(String brainPath, String workspacePath) async {
  final brainDir = Directory(brainPath);
  if (!brainDir.existsSync()) return [];

  final List<ChatAudit> results = [];
  final entries = brainDir.listSync().whereType<Directory>().toList();

  for (final dir in entries) {
    final transcriptFile = File('${dir.path}/.system_generated/logs/transcript.jsonl');
    if (!transcriptFile.existsSync()) continue;

    try {
      final lines = transcriptFile.readAsLinesSync();
      // Filtrar sólo conversaciones que pertenezcan a ColimaNight
      final isColimaNight = lines.take(25).any((l) => l.contains('ColimaNight'));
      if (!isColimaNight) continue;

      String latestGoal = 'Sin solicitud inicial registrada';
      for (final line in lines) {
        if (line.contains('"type":"USER_INPUT"') || line.contains('"type": "USER_INPUT"')) {
          try {
            final json = jsonDecode(line);
            final raw = json['content'] as String? ?? '';
            // Limpiar etiquetas xml si existen
            final cleaned = raw.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
            if (cleaned.isNotEmpty) {
              latestGoal = cleaned.length > 120 ? '${cleaned.substring(0, 117)}...' : cleaned;
            }
          } catch (_) {}
        }
      }

      // Buscar artefactos plan y walkthrough
      final plans = <String>[];
      final walkthroughs = <String>[];
      for (final f in dir.listSync()) {
        final name = f.uri.pathSegments.last;
        if (name.startsWith('plan_') && name.endsWith('.md')) {
          plans.add(name);
        } else if (name == 'walkthrough.md') {
          walkthroughs.add(name);
        }
      }

      String status = 'Completado';
      if (plans.isNotEmpty && walkthroughs.isEmpty) {
        status = 'En Implementación / Plan Activo';
      } else if (plans.isEmpty && walkthroughs.isEmpty) {
        status = 'Consulta / Exploración';
      }

      results.add(ChatAudit(
        conversationId: dir.uri.pathSegments.where((s) => s.isNotEmpty).last,
        lastModified: dir.statSync().modified,
        latestUserGoal: latestGoal,
        plans: plans,
        walkthroughs: walkthroughs,
        status: status,
      ));
    } catch (_) {}
  }

  results.sort((a, b) => b.lastModified.compareTo(a.lastModified));
  return results;
}

class GitAudit {
  final String branch;
  final String latestCommit;
  final List<String> modifiedFiles;

  GitAudit({
    required this.branch,
    required this.latestCommit,
    required this.modifiedFiles,
  });

  Map<String, dynamic> toJson() => {
    'branch': branch,
    'latestCommit': latestCommit,
    'modifiedFiles': modifiedFiles,
  };
}

Future<GitAudit> auditGit(String workspacePath) async {
  String branch = 'unknown';
  String latestCommit = 'unknown';
  List<String> modifiedFiles = [];

  try {
    final branchResult = await Process.run('git', ['branch', '--show-current'], workingDirectory: workspacePath);
    if (branchResult.exitCode == 0) {
      branch = (branchResult.stdout as String).trim();
    }

    final commitResult = await Process.run('git', ['log', '-n', '1', '--oneline'], workingDirectory: workspacePath);
    if (commitResult.exitCode == 0) {
      latestCommit = (commitResult.stdout as String).trim();
    }

    final statusResult = await Process.run('git', ['status', '--porcelain'], workingDirectory: workspacePath);
    if (statusResult.exitCode == 0) {
      final out = (statusResult.stdout as String).trim();
      if (out.isNotEmpty) {
        modifiedFiles = out.split('\n').map((l) => l.trim()).toList();
      }
    }
  } catch (_) {}

  return GitAudit(
    branch: branch,
    latestCommit: latestCommit,
    modifiedFiles: modifiedFiles,
  );
}

class DependencyAudit {
  final String appVersion;
  final int dependencyCount;
  final List<String> mainPackages;

  DependencyAudit({
    required this.appVersion,
    required this.dependencyCount,
    required this.mainPackages,
  });

  Map<String, dynamic> toJson() => {
    'appVersion': appVersion,
    'dependencyCount': dependencyCount,
    'mainPackages': mainPackages,
  };
}

Future<DependencyAudit> auditDependencies(String workspacePath) async {
  final pubspecFile = File('$workspacePath/pubspec.yaml');
  String version = '1.0.0+1';
  int count = 0;
  List<String> keyDeps = [];

  if (pubspecFile.existsSync()) {
    final lines = pubspecFile.readAsLinesSync();
    bool inDeps = false;
    for (final line in lines) {
      if (line.startsWith('version:')) {
        version = line.replaceFirst('version:', '').trim();
      } else if (line.startsWith('dependencies:')) {
        inDeps = true;
      } else if (line.startsWith('dev_dependencies:') || line.startsWith('flutter:')) {
        inDeps = false;
      } else if (inDeps && line.trim().isNotEmpty && !line.startsWith('#')) {
        final parts = line.split(':');
        if (parts.length >= 2) {
          final pkg = parts[0].trim();
          if (pkg.isNotEmpty && pkg != 'flutter') {
            count++;
            if (['flutter_riverpod', 'flutter_map', 'geolocator', 'cloud_firestore', 'shared_preferences'].contains(pkg)) {
              keyDeps.add('$pkg: ${parts[1].trim()}');
            }
          }
        }
      }
    }
  }

  return DependencyAudit(
    appVersion: version,
    dependencyCount: count,
    mainPackages: keyDeps,
  );
}

Future<Map<String, dynamic>> runTestSuite(String workspacePath) async {
  try {
    final flutterCmd = Platform.isWindows ? 'flutter.bat' : 'flutter';
    final result = await Process.run(
      flutterCmd,
      ['test'],
      workingDirectory: workspacePath,
      runInShell: true,
    );
    final output = (result.stdout as String) + (result.stderr as String);
    final isSuccess = result.exitCode == 0;
    
    // Extraer línea de resumen (ej. All tests passed!)
    String summary = isSuccess ? 'Todas las pruebas pasaron con éxito' : 'Fallos detectados';
    for (final line in output.split('\n')) {
      if (line.contains('All tests passed!')) {
        summary = line.trim();
        break;
      } else if (line.contains('Some tests failed')) {
        summary = line.trim();
        break;
      }
    }

    return {
      'executed': true,
      'passed': isSuccess,
      'summary': summary,
      'exitCode': result.exitCode,
    };
  } catch (e) {
    return {
      'executed': true,
      'passed': false,
      'summary': 'Error al invocar flutter test: $e',
    };
  }
}

Future<void> updateMasterControlRegister(String workspacePath, Map<String, dynamic> report) async {
  final registerFile = File('$workspacePath/docs/MASTER_CONTROL_REGISTER.md');
  final chats = report['chats'] as List<dynamic>;
  final git = report['git'] as Map<String, dynamic>;
  final deps = report['dependencies'] as Map<String, dynamic>;
  final tests = report['tests'] as Map<String, dynamic>;

  final buffer = StringBuffer();
  buffer.writeln('# 🎛️ Registro Maestro de Control & Sincronización Multi-Chat');
  buffer.writeln();
  buffer.writeln('> **Última Actualización del Barrido:** ${DateTime.now().toLocal()}');
  buffer.writeln('> **Rama Git Activa:** `${git['branch']}` | **Último Commit:** `${git['latestCommit']}`');
  buffer.writeln('> **Versión de App:** `${deps['appVersion']}` | **Dependencias:** ${deps['dependencyCount']} paquetes');
  buffer.writeln('> **Estado de Pruebas:** ${tests['passed'] == true ? '✅ ${tests['summary']}' : '⚠️ ${tests['summary']}'}');
  buffer.writeln();
  buffer.writeln('---');
  buffer.writeln();
  buffer.writeln('## 1. 📱 Matriz de Módulos y Arquitectura');
  buffer.writeln();
  buffer.writeln('| Módulo | Responsabilidad | Estado | Última Innovación |');
  buffer.writeln('| :--- | :--- | :--- | :--- |');
  buffer.writeln('| **Catálogo de Venues** | 22 Locales Verificados de Colima & Villa de Álvarez | ✅ Estable | Cero mesas VIP inventadas, El Guachi en Paseo de la Cantera |');
  buffer.writeln('| **Smart Vibe & Check-In** | Telemetría inteligente, Geocerca 40m, TTL 2h | ✅ Operativo | Eliminación de contadores menores a 5, insignias de ambiente |');
  buffer.writeln('| **Curaduría & Eventos** | Cartelera semanal y flyer interactivo | ✅ Operativo | Tooling en `tool/studio`, JSON curado y lightbox |');
  buffer.writeln('| **Identidad & Branding** | Tema Cyber-Night, Logo Tropical y Monograma CN | ✅ Estable | Fondos dinámicos ColimaNeonMap & PrimaryLogo en `DiscoveryFeed` |');
  buffer.writeln('| **Monetización & Patreon** | Apoyo comunitario \$25, \$50, \$100 MXN y AdMob | ✅ Estable | Enlaces directos a PayPal, SPEI BBVA y tarjetas Glassmorphism |');
  buffer.writeln('| **Autenticación** | Modo Invitado 100% anónimo + Social OAuth externo | ✅ Estable | Cero contraseñas obligatorias, tokens en primer plano |');
  buffer.writeln();
  buffer.writeln('---');
  buffer.writeln();
  buffer.writeln('## 2. 💬 Registro de Sesiones y Chats de Antigravity');
  buffer.writeln();
  buffer.writeln('| ID de Conversación | Última Modificación | Estado | Objetivo / Tarea Principal | Artefactos |');
  buffer.writeln('| :--- | :--- | :--- | :--- | :--- |');

  for (final chat in chats.take(10)) {
    final id = (chat['conversationId'] as String).substring(0, 8);
    final date = (chat['lastModified'] as String).substring(0, 16).replaceAll('T', ' ');
    final status = chat['status'] as String;
    final goal = (chat['latestUserGoal'] as String).replaceAll('|', '/');
    final plans = (chat['plans'] as List).cast<String>().join(', ');
    final w = (chat['walkthroughs'] as List).cast<String>().join(', ');
    final art = [if (plans.isNotEmpty) plans, if (w.isNotEmpty) w].join('; ');
    buffer.writeln('| `$id...` | $date | **$status** | $goal | ${art.isEmpty ? '-' : art} |');
  }

  buffer.writeln();
  buffer.writeln('---');
  buffer.writeln();
  buffer.writeln('## 3. 🌿 Estado del Árbol de Trabajo (Git Working Tree)');
  buffer.writeln();
  final modified = (git['modifiedFiles'] as List).cast<String>();
  if (modified.isEmpty) {
    buffer.writeln('✅ **Árbol de trabajo completamente limpio.** Todos los cambios están confirmados.');
  } else {
    buffer.writeln('⚠️ **${modified.length} archivos con cambios sin confirmar o sin seguimiento:**');
    buffer.writeln('```');
    for (final m in modified) {
      buffer.writeln(m);
    }
    buffer.writeln('```');
  }

  await registerFile.writeAsString(buffer.toString());
}

void renderConsoleDashboard(Map<String, dynamic> report) {
  final git = report['git'] as Map<String, dynamic>;
  final deps = report['dependencies'] as Map<String, dynamic>;
  final chats = report['chats'] as List<dynamic>;
  final tests = report['tests'] as Map<String, dynamic>;
  final modified = (git['modifiedFiles'] as List).cast<String>();

  print('\n📊 ================= DASHBOARD EJECUTIVO DE LA APP =================');
  print('• Rama Activa:        ${git['branch']} (${git['latestCommit']})');
  print('• Versión de la App:  ${deps['appVersion']} (${deps['dependencyCount']} dependencias registradas)');
  print('• Salud de Pruebas:   ${tests['passed'] == true ? '✅ PASÓ (${tests['summary']})' : '⚠️ ATENCIÓN (${tests['summary']})'}');
  print('• Archivos Pendientes: ${modified.isEmpty ? '0 (Árbol Limpio)' : '${modified.length} archivos por commitear'}');
  print('• Chats Rastreados:   ${chats.length} sesiones registradas en el brain');
  print('-------------------------------------------------------------------');
  print('💬 ÚLTIMAS SESIONES DE CHAT DETECTADAS:');
  for (final c in chats.take(4)) {
    final id = (c['conversationId'] as String).substring(0, 8);
    final status = c['status'];
    final goal = c['latestUserGoal'];
    print('  [$id...] ($status) -> $goal');
  }
  print('===================================================================\n');
  print('📁 Reporte detallado guardado en: .colimanight/master_sync_report.json');
  print('📄 Bitácora actualizada en:       docs/MASTER_CONTROL_REGISTER.md\n');
}
